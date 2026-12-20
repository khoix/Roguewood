// Run against build/astra on localhost in a disposable Chromium profile.
import assert from "node:assert/strict";
import { createRequire } from "node:module";
const { chromium } = createRequire(import.meta.url)("playwright");
const browser = await chromium.launch({args:["--use-angle=swiftshader", "--enable-unsafe-swiftshader"]});
try {
  const page = await browser.newPage({viewport:{width:450,height:800}});
  let state;
  page.on("console", msg => {
    if (msg.text().startsWith("ROGUEWOOD_WEB ")) state = JSON.parse(msg.text().slice(14));
  });
  const url = process.argv[2];
  assert.equal(new URL(url).hostname, "127.0.0.1");
  await page.goto(new URL("source.txt", url).href);
  await page.evaluate(async () => {
    localStorage.setItem("rw.build", "original");
    await caches.open("Roguewood-sw-cache-original");
  });
  await page.goto(url + "?qa=1");
  async function wait(screen) {
    for (let i=0; i<600 && state?.screen !== screen; i++) await page.waitForTimeout(200);
    assert.equal(state?.screen, screen);
  }
  await wait("title");
  await page.mouse.click(...state.title.at);
  await wait("menu");
  const info = await page.evaluate(async () => ({
    label:window.rwLabel, main:localStorage.getItem("rw.build"), astra:localStorage.getItem("astra.rw.build"),
    databases:(await indexedDB.databases()).map(d=>d.name), caches:await caches.keys()
  }));
  console.log(info);
  assert.equal(info.label,"Astra Preview");
  assert.equal(info.main,"original");
  assert.ok(info.astra);
  assert.ok(info.databases.includes("astra:/userfs") && !info.databases.includes("/userfs"));
  assert.ok(info.caches.includes("Roguewood-sw-cache-original"));
  assert.ok(info.caches.some(k=>k.startsWith("Roguewood-Astra-assets-")));
} finally { await browser.close(); }
