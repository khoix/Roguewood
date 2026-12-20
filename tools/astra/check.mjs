// Exercise the child scope after the root game has installed its offline worker.
import assert from "node:assert/strict";
import { createRequire } from "node:module";
const { chromium } = createRequire(import.meta.url)("playwright");
const root = new URL(process.argv[2]);
assert.equal(root.hostname, "127.0.0.1");
assert.ok(root.pathname.endsWith("/"));
const astra = new URL("astra/", root);
const browser = await chromium.launch({args:["--use-angle=swiftshader", "--enable-unsafe-swiftshader"]});
try {
  const page = await browser.newPage({viewport:{width:450,height:800}});
  let state;
  page.on("console", msg => {
    if (msg.text().startsWith("ROGUEWOOD_WEB ")) state = JSON.parse(msg.text().slice(14));
  });
  async function visit(url, label) {
    state = null;
    await page.goto(url + "?qa=1");
    assert.equal(await page.evaluate(() => window.rwLabel), label);
    for (let i=0; i<600 && !state?.title?.visible; i++) await page.waitForTimeout(200);
    assert.ok(state?.title?.visible);
    await page.mouse.click(...state.title.at);
    for (let i=0; i<200 && state?.screen !== "menu"; i++) await page.waitForTimeout(200);
    assert.equal(state?.screen,"menu");
    await page.waitForFunction(async scope => {
      const reg = await navigator.serviceWorker.getRegistration();
      return reg?.active && reg.scope === scope;
    }, url.href);
    return page.evaluate(async () => ({
      label:window.rwLabel, main:localStorage.getItem("rw.build"), astra:localStorage.getItem("astra.rw.build"),
      databases:(await indexedDB.databases()).map(d=>d.name), caches:await caches.keys()
    }));
  }
  const original = await visit(root, "Beta");
  console.log(original);
  assert.ok(original.main && original.databases.includes("/userfs"));
  const cache = original.caches.find(k=>k.startsWith("Roguewood-sw-cache-"));
  assert.ok(cache);
  // The root worker can answer navigations from its cache after a second load.
  await visit(root, "Beta");
  await page.waitForFunction(async name => {
    const store = await caches.open(name);
    return (await store.match("index.pck")) && (await store.match("index.wasm")) !== undefined;
  }, cache);
  const preview = await visit(astra, "Astra Preview");
  console.log(preview);
  assert.equal(preview.main, original.main);
  assert.ok(preview.astra && preview.databases.includes("astra:/userfs"));
  assert.ok(preview.caches.includes(cache));
  assert.ok(preview.caches.some(k=>k.startsWith("Roguewood-Astra-assets-")));
  const back = await visit(root,"Beta");
  assert.equal(back.main,original.main);
  assert.equal(back.astra,preview.astra);
  console.log("PASS cached main → Astra → main");
} finally { await browser.close(); }
