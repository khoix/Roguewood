// JW03 (WEB-PIN): the GitHub preview's PIN screen, on a sealed copy of the Web export with a
// PIN of its own. A wrong PIN and a hidden screen start nothing; the right PIN starts the game;
// the device is asked once, also offline, and again after the PIN changes; the export it was
// copied from stays open, so no other build carries the wall.
// Usage: node tests/web/pin_journey.mjs <export dir> <artifact dir>
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import http from "node:http";
import { createRequire } from "node:module";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
const { chromium } = createRequire(import.meta.url)("playwright");

const [build, out] = process.argv.slice(2);
const tool = path.join(path.dirname(fileURLToPath(import.meta.url)), "../../tools/web_gate.mjs");
const PIN = "24680", NEXT_PIN = "13579"; // this test's own
const work = fs.mkdtempSync(path.join(os.tmpdir(), "rw-pin-"));
const site = path.join(work, "site"), gate = path.join(work, "gate.json");
fs.mkdirSync(out, { recursive: true });

function sealWith(pin) {
  fs.rmSync(site, { recursive: true, force: true });
  fs.cpSync(build, site, { recursive: true });
  execFileSync("node", [tool, "set-pin", "--gate=" + gate], { input: pin + "\n" });
  execFileSync("node", [tool, "seal", site, "--gate=" + gate]);
}

const TYPES = { ".html": "text/html", ".js": "text/javascript", ".json": "application/json", ".wasm": "application/wasm", ".png": "image/png" };
const server = http.createServer((request, response) => {
  const file = path.join(site, new URL(request.url, "http://site").pathname);
  if (!fs.existsSync(file) || !fs.statSync(file).isFile()) return response.writeHead(404).end();
  response.writeHead(200, { "Content-Type": TYPES[path.extname(file)] || "application/octet-stream", "Content-Length": fs.statSync(file).size });
  fs.createReadStream(file).pipe(response);
});
await new Promise(ready => server.listen(0, "127.0.0.1", ready));
const url = `http://127.0.0.1:${server.address().port}/index.html?qa=1`;

const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const context = await browser.newContext({ viewport: { width: 390, height: 844 } });
const page = await context.newPage();
let title = false, asked = [];
const errors = [];
page.on("console", msg => {
  if (msg.text().startsWith("ROGUEWOOD_WEB ")) title ||= JSON.parse(msg.text().slice(14)).title.visible;
});
page.on("pageerror", error => errors.push(String(error)));
page.on("request", request => asked.push(new URL(request.url()).pathname));

const pass = label => console.log("PASS", label);
const note = text => page.waitForFunction(t => document.querySelector("#rw-gate p")?.textContent === t, text, { timeout: 30000 });
const load = async () => { title = false; asked = []; await page.goto(url, { waitUntil: "load" }); };
const enter = async pin => { await page.fill("#rw-gate input", pin); await page.click("#rw-gate button"); };
const started = async () => {
  const deadline = Date.now() + 120000;
  while (!title) {
    assert.ok(Date.now() < deadline, "the title screen " + JSON.stringify(errors));
    await page.waitForTimeout(100);
  }
};

let ok = false;
try {
  const open = fs.readFileSync(path.join(build, "index.html"), "utf8");
  assert.ok(open.includes("engine.startGame(") && !open.includes("rw-gate"));
  sealWith(PIN);
  const sealed = fs.readFileSync(path.join(site, "index.html"), "utf8") + fs.readFileSync(path.join(site, "index.js"), "utf8");
  assert.ok(!sealed.includes("startGame(") && !sealed.includes(PIN));
  assert.throws(() => execFileSync("node", [tool, "seal", site, "--gate=" + gate], { stdio: "pipe" }), /sealed already/);
  pass("only the sealed copy has the wall, and it holds neither the start code nor the PIN");

  await load();
  await page.waitForSelector("#rw-gate:not([hidden])");
  await page.screenshot({ path: path.join(out, "pin_portrait.png") });
  await page.setViewportSize({ width: 844, height: 390 });
  await page.screenshot({ path: path.join(out, "pin_landscape.png") });
  for (const size of [{ width: 844, height: 390 }, { width: 320, height: 568 }, { width: 390, height: 844 }]) {
    await page.setViewportSize(size);
    const box = await page.locator("#rw-gate form").boundingBox();
    assert.ok(box.x >= 0 && box.y >= 0 && box.x + box.width <= size.width && box.y + box.height <= size.height, JSON.stringify([size, box]));
  }
  pass("the PIN screen fits a phone upright, sideways and small");

  await enter("00000");
  await note("Wrong PIN. Try Again.");
  await page.screenshot({ path: path.join(out, "pin_wrong.png") });
  await page.evaluate(() => { document.getElementById("rw-gate").style.display = "none"; });
  await page.waitForTimeout(1000);
  assert.equal(await page.evaluate(() => typeof Engine), "undefined");
  assert.ok(!asked.some(p => /\.(pck|wasm)$/.test(p)), asked.join());
  pass("a wrong PIN, or hiding the screen, starts nothing");

  await load();
  const since = Date.now();
  await enter(PIN);
  await page.waitForSelector("#rw-gate", { state: "detached", timeout: 30000 });
  console.log(`INFO the PIN opened it in ${Date.now() - since} ms`);
  await started();
  assert.ok(!(await page.evaluate(() => JSON.stringify(localStorage))).includes(PIN));
  pass("the right PIN starts the game, and is not stored");

  await load();
  await started();
  assert.equal(await page.locator("#rw-gate").count(), 0);
  pass("the device is not asked again");

  await page.waitForFunction(async () => (await navigator.serviceWorker.getRegistration())?.active && navigator.serviceWorker.controller, null, { timeout: 60000 });
  await load(); // through the service worker, which stores the engine and the game
  await started();
  await context.setOffline(true);
  await load();
  await started();
  await context.setOffline(false);
  pass("it still opens offline");

  sealWith(NEXT_PIN);
  await page.evaluate(async () => {
    for (const key of await caches.keys()) await caches.delete(key);
    for (const worker of await navigator.serviceWorker.getRegistrations()) await worker.unregister();
  });
  await load();
  await page.waitForSelector("#rw-gate:not([hidden])");
  await enter(PIN);
  await note("Wrong PIN. Try Again.");
  await enter(NEXT_PIN);
  await started();
  assert.deepEqual(errors, []);
  pass("a changed PIN asks again");
  ok = true;
} catch (error) {
  await page.screenshot({ path: path.join(out, "unexpected.png") }).catch(() => {});
  console.error("FAIL", error);
} finally {
  await browser.close();
  server.close();
  fs.rmSync(work, { recursive: true, force: true });
}
if (ok) console.log("ROGUEWOOD_JW03_OK");
process.exit(ok ? 0 : 1);
