#!/usr/bin/env node
// WEB-PIN: a PIN screen for the GitHub preview, and only there.
//
// Owner, 2026-12-24: "I need an auth wall for the Web Preview. [...] Do not hardcode that pin in
// plain text. And do not put this into anything but the Web Preview version."
//
// GitHub Pages serves files and runs nothing, so the page itself holds the wall. `seal` takes the
// two scripts that start the game (Godot's index.js and the start script in index.html), encrypts
// them together and puts the PIN screen (tools/web_gate.html) in their place. Without the PIN
// there is no code to run: hiding the screen starts nothing.
//
// The deploy never knows the PIN. tools/web_gate.json holds a public key, which seals, and its
// private key encrypted with a key derived from the PIN (PBKDF2), which opens. Each deploy is
// sealed with a new content key. The page keeps the derived key on the device, so it asks once,
// and again when the PIN changes.
//
// What it does not do: a short PIN can be found by trying them all against the published page, and
// the game's data files (index.pck, index.wasm, music/) are not encrypted. The repository is
// public, so they are no secret. It keeps visitors out, not an attacker.
//
// Only .github/workflows/web-preview.yml runs `seal`, after tools/web_post.py; production and
// `qa.py web`'s build/web never do. Test: tests/web/pin_journey.mjs (JW03).
//
// Usage: node tools/web_gate.mjs seal <export dir> [--gate=<gate file>]
//        node tools/web_gate.mjs set-pin [--gate=<gate file>]   (asks for the PIN on standard input)
import { webcrypto } from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const { subtle } = webcrypto;
const TOOLS = path.dirname(fileURLToPath(import.meta.url));
const ITERATIONS = 1000000; // a few seconds at most on a slow device, once
const RSA = { name: "RSA-OAEP", hash: "SHA-256" };
const base64 = data => Buffer.from(data).toString("base64");
const random = length => webcrypto.getRandomValues(new Uint8Array(length));

async function makeGate(pin) {
  if (!/^\d{4,12}$/.test(pin)) throw new Error("a PIN is 4 to 12 digits");
  const salt = random(16), privateKeyIv = random(12);
  const base = await subtle.importKey("raw", new TextEncoder().encode(pin), "PBKDF2", false, ["deriveKey"]);
  const key = await subtle.deriveKey({ name: "PBKDF2", hash: "SHA-256", salt, iterations: ITERATIONS }, base,
    { name: "AES-GCM", length: 256 }, false, ["wrapKey"]);
  const pair = await subtle.generateKey({ ...RSA, modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]) }, true, ["encrypt", "decrypt"]);
  return {
    iterations: ITERATIONS,
    salt: base64(salt),
    publicKey: base64(await subtle.exportKey("spki", pair.publicKey)),
    privateKeyIv: base64(privateKeyIv),
    privateKey: base64(await subtle.wrapKey("pkcs8", pair.privateKey, key, { name: "AES-GCM", iv: privateKeyIv })),
  };
}

async function seal(build, gate) {
  const pagePath = path.join(build, "index.html"), enginePath = path.join(build, "index.js");
  const page = fs.readFileSync(pagePath, "utf8"), engine = fs.readFileSync(enginePath, "utf8");
  // Godot's page ends with the engine's script tag and the script that starts it.
  const parts = page.split(/<script src="index\.js"><\/script>\s*<script>([\s\S]*?)<\/script>/);
  if (parts.length !== 3 || !parts[1].includes("engine.startGame(") || !engine.includes("Engine")) {
    throw new Error("the export's start scripts are not where they were (sealed already, or Godot's page changed): review tools/web_gate.mjs");
  }
  const codeIv = random(12), contentKey = random(32);
  const key = await subtle.importKey("raw", contentKey, "AES-GCM", false, ["encrypt"]);
  const code = await subtle.encrypt({ name: "AES-GCM", iv: codeIv }, key, new TextEncoder().encode(engine + "\n;\n" + parts[1]));
  const publicKey = await subtle.importKey("spki", Buffer.from(gate.publicKey, "base64"), RSA, false, ["encrypt"]);
  const sealed = JSON.stringify({
    iterations: gate.iterations, salt: gate.salt, privateKeyIv: gate.privateKeyIv, privateKey: gate.privateKey,
    contentKey: base64(await subtle.encrypt("RSA-OAEP", publicKey, contentKey)), codeIv: base64(codeIv), code: base64(code),
  });
  const screen = fs.readFileSync(path.join(TOOLS, "web_gate.html"), "utf8").replace("__RW_SEALED__", () => sealed);
  const out = parts[0] + screen + parts[2];
  if (!out.includes('"privateKey"') || out.includes("startGame(") || out.includes('src="index.js"')) {
    throw new Error("the page is not sealed");
  }
  fs.writeFileSync(pagePath, out);
  // The service worker and the launch check still fetch this file.
  fs.writeFileSync(enginePath, "// WEB-PIN: sealed in index.html (tools/web_gate.mjs)\n");
  console.log("WEB-PIN: sealed", pagePath);
}

const args = process.argv.slice(2).filter(a => !a.startsWith("--"));
const gatePath = (process.argv.find(a => a.startsWith("--gate=")) || "").slice(7) || path.join(TOOLS, "web_gate.json");
if (args[0] === "seal" && args.length === 2) {
  await seal(args[1], JSON.parse(fs.readFileSync(gatePath, "utf8")));
} else if (args[0] === "set-pin" && args.length === 1) {
  if (process.stdin.isTTY) console.error("PIN:");
  let typed = "";
  for await (const chunk of process.stdin) {
    typed += chunk;
    if (typed.includes("\n")) break;
  }
  fs.writeFileSync(gatePath, JSON.stringify(await makeGate(typed.trim()), null, 2) + "\n");
  console.log("WEB-PIN: wrote", gatePath);
} else {
  console.error("Usage: node tools/web_gate.mjs seal <export dir> | set-pin  [--gate=<gate file>]");
  process.exit(2);
}
