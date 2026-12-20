// Optional PACK-B pilot. Run on a Web export with ROGUEWOOD_NEON_PACK=1.
// Usage: node tests/web/neon_pack.mjs http://localhost:8000/ artifacts/qa/neon-pack
import { createRequire } from "node:module";
import { mkdirSync } from "node:fs";
import assert from "node:assert/strict";
const { chromium } = createRequire(import.meta.url)("playwright");
const [address, dir] = process.argv.slice(2);
mkdirSync(dir, { recursive: true });
const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const page = await browser.newPage({ viewport: { width: 540, height: 960 } });
let snapshot;
const errors = [];
page.on("console", (msg) => {
  const text = msg.text();
  if (text.startsWith("ROGUEWOOD_WEB ")) snapshot = JSON.parse(text.slice(14));
  if (/SCRIPT ERROR|^ERROR:/.test(text)) errors.push(text);
});
page.on("pageerror", (error) => errors.push(String(error)));

const packs = [];
await page.route("**/packs/neon.*.pck", async (route) => {
  packs.push(route.request().url());
  if (packs.length > 1) return route.continue();
  // Keep the length intact to test SHA verification specifically.
  const response = await route.fetch();
  const body = await response.body();
  body[body.length - 1] ^= 1;
  await route.fulfill({ response, body });
});

async function waitFor(test, label) {
  const until = Date.now() + 120000;
  while (Date.now() < until) {
    if (errors.length) throw new Error(errors.join("\n"));
    if (snapshot && test(snapshot)) {
      console.log("PASS", label);
      return snapshot;
    }
    await page.waitForTimeout(100);
  }
  throw new Error(label + " timed out " + JSON.stringify(snapshot));
}

async function openBoard() {
  snapshot = null;
  await page.goto(new URL("?qa=1", address).href);
  const title = await waitFor(s => s.screen === "title" && s.title.visible, "title");
  await page.waitForTimeout(300);
  await page.mouse.click(...title.title.at);
  return waitFor(s => s.screen === "menu" && s.art.previews === 5, "five previews");
}

try {
  const board = await openBoard();
  await page.mouse.click(...board.art.next);
  const neon = await waitFor(s => s.art.league === "neon", "Neon selected");
  assert.equal(packs.length, 0);
  await page.waitForTimeout(750);
  await page.screenshot({ path: dir + "/neon_board.png" });
  await page.mouse.click(...neon.enter.at);
  const failed = await waitFor(s => s.art.retry, "altered pack rejected");
  assert.equal(failed.saved, false);
  await page.waitForTimeout(500);
  await page.screenshot({ path: dir + "/neon_retry.png" });
  await page.mouse.click(...snapshot.art.retry);
  await waitFor(s => s.art.source === "download" && s.saved && s.state === "aim" && !s.loading.shown, "verified pack mounted");
  assert.equal(packs.length, 2);
  assert.match(packs[0], /neon\.[0-9a-f]{64}\.pck$/);
  assert.equal(packs[0], packs[1]);
  // W19-13f: Playwright's interception keeps the service worker from answering an
  // offline launch ("You are offline"), so the route goes once the altered pack has been
  // refused, and any later fetch of the pack is still counted.
  await page.unroute("**/packs/neon.*.pck");
  page.on("request", (request) => { if (/\/packs\/neon\.[0-9a-f]{64}\.pck$/.test(request.url())) packs.push(request.url()); });
  await page.screenshot({ path: dir + "/neon_play.png" });

  // League entry is itself a checkpoint. Wait for IDBFS before unloading.
  // JW01 exercises a committed flick and reloading after that throw.
  await page.waitForTimeout(2000);
  const reloaded = await openBoard();
  assert.ok(reloaded.saved && reloaded.continue.visible);
  // W19-13f: the service worker serves the page offline only once it has stored the
  // engine and the game, as JW01 checks before its own offline launch.
  await page.waitForFunction(async () => {
    for (const name of ["index.html", "index.js", "index.wasm", "index.pck"]) if (!(await caches.match(name))) return false;
    return !!navigator.serviceWorker.controller;
  }, null, { timeout: 120000, polling: 500 });
  await page.context().setOffline(true);
  const offline = await openBoard();
  await page.mouse.click(...offline.continue.at);
  await waitFor(s => s.art.source === "cache" && s.art.league === "neon" && s.state === "aim" && !s.loading.shown,
    "offline Continue mounts cached pack");
  await page.screenshot({ path: dir + "/neon_offline.png" });
  assert.equal(packs.length, 2);
  assert.deepEqual(errors, []);
  console.log("ROGUEWOOD_NEON_PACK_OK");
} finally {
  await browser.close();
}
