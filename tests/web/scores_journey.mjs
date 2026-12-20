// Run after exporting the Web game. The only database used here is a new,
// private file. The first context posts a fixture. The second plays its seed.
import { createRequire } from "node:module";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import os from "node:os";
import { scoreServer } from "../../server/serve.mjs";

const { chromium } = createRequire(import.meta.url)("playwright");
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "roguewood-"));
const output = "artifacts/top-scores/browser";
fs.mkdirSync(output, { recursive: true });
const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const options = { web: "build/web", db: path.join(tmp, "scores.sqlite") };
const launch = async port => {
  const server = scoreServer(options);
  await new Promise(resolve => server.listen(port, "127.0.0.1", resolve));
  return server;
};
let server;
try {
  server = await launch(0);
  const port = server.address().port;
  const url = "http://127.0.0.1:" + port;
  const player = await browser.newPage();
  await player.goto(url + "/api/scores");
  const posted = await player.evaluate(async () => {
    const response = await fetch("/api/scores", {
      method: "POST", headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ version: "RW1", league: "neon", kit: "kit.neon", seed: 123, build: "native",
        initials: "ABC", score: 199, pool: "0000000000", matches: [[199, 200, 2]] }),
    });
    return response.json();
  });
  assert.equal(posted.rank, 1);
  await player.close();
  await new Promise(resolve => server.close(resolve));
  server = await launch(port);
  const page = await browser.newPage({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1 });
  let state;
  const errors = [];
  page.on("pageerror", e => errors.push(String(e)));
  page.on("console", msg => {
    const line = msg.text();
    if (line.startsWith("ROGUEWOOD_WEB ")) state = JSON.parse(line.slice(14));
    if (/SCRIPT ERROR|^ERROR:/.test(line)) errors.push(line);
  });
  const waitFor = async check => {
    const deadline = Date.now() + 120000;
    while (!state || !check(state)) {
      if (errors.length || Date.now() > deadline) {
        await page.screenshot({ path: path.join(output, "unexpected.png") });
        throw Error(JSON.stringify({ state, errors }));
      }
      await page.waitForTimeout(100);
    }
  };
  const tap = async ([x, y]) => {
    await page.waitForTimeout(300);
    await page.mouse.click(x, y);
  };
  await page.goto(url + "/index.html?qa=1");
  await waitFor(s => s.title.visible);
  await tap(state.title.at);
  await waitFor(s => s.screen === "menu");
  await tap(state.menu.at);
  await waitFor(s => s.data.settings.visible);
  await tap(state.data.settings.at);
  await waitFor(s => s.board.offered);
  await tap(state.board.entry);
  await waitFor(s => s.board.open && s.board.first);
  await tap(state.board.first);
  await waitFor(s => s.board.code === "RW1-NEON-NEON-123-0000000000-NATIVE");
  await page.screenshot({ path: path.join(output, "top10.png") });
  // Copy and Try seed occupy equal halves of this action row.
  await page.context().grantPermissions(["clipboard-read", "clipboard-write"], { origin: url });
  const [x, y] = state.board.play;
  await tap([page.viewportSize().width - x, y]);
  await page.waitForFunction(async code => (await navigator.clipboard.readText()) === code,
    state.board.code, { timeout: 10000, polling: 250 });
  await tap(state.board.play);
  await waitFor(s => s.screen === "session" && s.state === "aim" && !s.loading.shown);
  assert.ok(state.shared && !state.saved);
  assert.equal(state.seed, 123);
  assert.equal(state.kit, "kit.neon");
  await page.screenshot({ path: path.join(output, "try-seed.png") });
  assert.deepEqual(errors, []);
  console.log("PASS Web Top 10 · separate clients, persisted score and playable seed");
} finally {
  await browser.close();
  if (server?.listening) await new Promise(resolve => server.close(resolve));
  fs.rmSync(tmp, { recursive: true, force: true });
}
