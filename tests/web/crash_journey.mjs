// JW04 (CRASH-1, W21-1): the crash record in a real browser, on the Web export that JW01 has
// just played (python3 tools/qa.py web). Pages end in every way the record tells apart, in one
// browser with one storage: a tab killed in play, one killed while the engine loads, one killed
// in the background, one closed by the player, a lost WebGL context, an engine trap, and a tab
// still open beside the next. The next start must find each as what it was.
// Usage: node tests/web/crash_journey.mjs <build dir> <artifact dir>
import { createRequire } from "node:module";
import assert from "node:assert/strict";
import { mkdirSync, mkdtempSync, rmSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { scoreServer } from "../../server/serve.mjs";
const { chromium } = createRequire(import.meta.url)("playwright");

const [build, out] = process.argv.slice(2);
mkdirSync(out, { recursive: true });
const scratch = mkdtempSync(path.join(os.tmpdir(), "crash-"));
const server = scoreServer({ web: build, db: path.join(scratch, "scores.sqlite") });
await new Promise(resolve => server.listen(0, "127.0.0.1", resolve));
const address = `http://127.0.0.1:${server.address().port}/index.html?qa=1`;
const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const context = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1, hasTouch: true });

// A tab: `engine` waits for the title screen; without it the page is left while it loads.
async function open(engine = true) {
  const page = await context.newPage();
  const game = { page, state: null };
  page.on("console", message => { if (message.text().startsWith("ROGUEWOOD_WEB ")) game.state = JSON.parse(message.text().slice(14)); });
  game.until = async (test, label) => {
    const deadline = Date.now() + 120000;
    while (!(game.state && test(game.state))) {
      if (Date.now() > deadline) throw new Error(`timed out: ${label} (${JSON.stringify(game.state)})`);
      await page.waitForTimeout(100);
    }
    return game.state;
  };
  game.title = () => game.until(s => s.screen === "title" && s.crash, "the title screen");
  await page.goto(address, { waitUntil: "commit" });
  await page.waitForFunction(() => window.rwSession);
  if (engine) await game.title();
  return game;
}
const kill = async game => {
  const crashed = game.page.waitForEvent("crash");
  await game.page.goto("chrome://crash").catch(() => {});
  await crashed;
  await game.page.close();
};
const kinds = state => state.crash.entries.map(entry => entry.kind);

try {
  // Killed in play, at a known place.
  const played = await open();
  assert.deepEqual(played.state.crash.entries, []);
  await played.page.waitForTimeout(300);
  await played.page.touchscreen.tap(...played.state.title.at);
  await played.until(s => s.screen === "menu" && s.crash.where === "Clubhouse · Lanes", "the Clubhouse is the place");
  await played.page.touchscreen.tap(...played.state.enter.at);
  await played.until(s => s.state === "aim" && !s.loading.shown && /^House League · Division 1 · Match 1 · Frame 1 · Roll 1 · Aim$/.test(s.crash.where), "the first aim is the place");
  const cost = played.state.crash;
  await kill(played);
  // Killed while the engine loads, in view and in the background; then closed by the player.
  await kill(await open(false));
  const hidden = await open(false);
  await hidden.page.evaluate(() => {
    Object.defineProperty(document, "hidden", { configurable: true, get: () => true });
    document.dispatchEvent(new Event("visibilitychange"));
  });
  await kill(hidden);
  const closed = await open(false);
  await Promise.all([closed.page.waitForEvent("close"), closed.page.close({ runBeforeUnload: true })]);

  const second = await open();
  assert.deepEqual(kinds(second.state), ["view", "view", "background"]);
  const [inPlay, inLoading] = second.state.crash.entries;
  assert.match(inPlay.game.where, /^House League · Division 1 · Match 1 · Frame 1 · Roll 1 · Aim$/);
  assert.ok(inPlay.game.vram > 10 && inPlay.game.peak >= inPlay.game.vram && inPlay.game.heap > 10, JSON.stringify(inPlay.game));
  assert.ok(inPlay.page.build && inPlay.game.settings.resolution === "normal");
  assert.equal(inLoading.game.where, undefined);
  assert.match(second.state.crash.text, /· 2 crashes ·|record · 2 crashes/);
  assert.match(second.state.crash.text, /Mozilla/);

  // A lost WebGL context, through the reload screen. The Performance Log, off, names the place.
  await second.page.waitForTimeout(300);
  await second.page.touchscreen.tap(...second.state.title.at);
  await second.until(s => s.crash.where === "Clubhouse · Lanes", "the Clubhouse");
  await second.page.evaluate(() => document.querySelector("canvas").getContext("webgl2").getExtension("WEBGL_lose_context").loseContext());
  await second.page.waitForSelector("#rw-lost button");
  second.state = null;
  await second.page.click("#rw-lost button");
  await second.title();
  assert.deepEqual(kinds(second.state), ["view", "view", "background", "lost"]);
  assert.equal(second.state.crash.entries[3].game.where, "Clubhouse · Lanes");
  assert.equal(second.state.crash.log.where, "Clubhouse · Lanes");

  // An engine trap leaves the page standing; the player reloads it.
  await second.page.evaluate(() => new Promise(resolve => setTimeout(() => {
    setTimeout(resolve, 100);
    const trap = new Uint8Array([0, 97, 115, 109, 1, 0, 0, 0, 1, 4, 1, 96, 0, 0, 3, 2, 1, 0, 7, 5, 1, 1, 102, 0, 0, 10, 5, 1, 3, 0, 0, 11]);
    new WebAssembly.Instance(new WebAssembly.Module(trap)).exports.f();
  })));
  second.state = null;
  await second.page.reload({ waitUntil: "commit" });
  await second.title();
  assert.deepEqual(kinds(second.state), ["view", "view", "background", "lost", "stopped"]);
  assert.match(second.state.crash.entries[4].page.error, /unreachable/);

  // A tab still open is no crash to the next one; nor is either, closed by the player.
  const beside = await open();
  assert.equal(beside.state.crash.entries.length, 5);
  await Promise.all([second.page.waitForEvent("close"), second.page.close({ runBeforeUnload: true })]);
  beside.state = null;
  await beside.page.reload({ waitUntil: "commit" });
  await beside.title();
  assert.equal(beside.state.crash.entries.length, 5);
  console.log(`INFO a note took ${cost.usec} us, at worst ${cost.worst} us (headless Chromium, not a device)`);
  console.log("ROGUEWOOD_JW04_OK");
} finally {
  await browser.close();
  server.close();
  rmSync(scratch, { recursive: true, force: true });
}
