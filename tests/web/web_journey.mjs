// JW01 (E26-W01): the Web export end to end in headless Chromium.
// Loads the exported page with ?qa=1 (src/platform/web_qa.gd prints status lines),
// checks the Roguewood loading screen, favicon and apple-touch-icon (UI-7), taps
// through the title screen, enters the League, throws with a real mouse drag on the ball (touch emulation),
// waits for the roll to settle and the attempt save, reloads the page, and
// exports and imports player data (DATA-1), and continues the saved attempt; checks the
// PWA manifest and service worker, and an offline launch from its cache; then WEB-VER, a stored
// page older than the deploy reloading into the current build; MUSIC-LOAD, the League's loading screen and
// its fetched track. Records load time, frame rate and download size.
// Usage: node tests/web/web_journey.mjs <url> <artifact-dir> [--root=<build dir>] [--inject-failure]
import { createRequire } from "node:module";
import fs from "node:fs";
import path from "node:path";
const require = createRequire(import.meta.url);
const { chromium } = require("playwright");

const [url, outDir] = process.argv.slice(2);
const injectFailure = process.argv.includes("--inject-failure");
fs.mkdirSync(outDir, { recursive: true });
// JW01 briefly simulates newer deployments. The same directory is published
// as the Web artifact, and shared seeds must keep the actual build identity.
const originals = new Map();
const failures = [];
const log = [];
const check = (ok, label) => { log.push(`${ok ? "PASS" : "FAIL"} ${label}`); if (!ok) failures.push(label); };

const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--autoplay-policy=user-gesture-required"] });
const page = await browser.newPage({ viewport: { width: 540, height: 960 }, deviceScaleFactor: 1 });
// Record every AudioContext the page creates, to check the browser's autoplay gate.
await page.addInitScript(() => {
  const Native = window.AudioContext || window.webkitAudioContext;
  window.__audio = [];
  window.AudioContext = window.webkitAudioContext = class extends Native {
    constructor(...args) { super(...args); window.__audio.push(this); }
  };
});
const audioStates = () => page.evaluate(() => (window.__audio || []).map((c) => c.state));
let status = null;
let bytes = 0;
const errors = [];
page.on("console", (msg) => {
  const text = msg.text();
  if (text.startsWith("ROGUEWOOD_WEB_INPUT")) log.push("INPUT " + text.slice(20));
  else if (text.startsWith("ROGUEWOOD_WEB_FILE")) log.push("INFO " + text.slice(19));
  else if (text.startsWith("ROGUEWOOD_WEB ")) status = JSON.parse(text.slice(14));
  else if (msg.type() === "error" || /SCRIPT ERROR|^ERROR:/.test(text)) errors.push(text);
});
page.on("pageerror", (e) => errors.push(String(e)));
// DATA-1: the file picker is intercepted from the start (a listener added at the
// tap can miss it); the latest chooser waits here for the journey.
let chooserSeen = null;
page.on("filechooser", (c) => { chooserSeen = c; });
page.on("response", async (r) => { const len = Number(r.headers()["content-length"] || 0); bytes += len; });
// MUSIC-LOAD (W18-10): the League tracks the page asks for, in order.
const musicAsked = [];
page.on("request", (r) => { const m = r.url().match(/\/music\/([\w.]+)\?v=([0-9a-f]+)/); if (m) musicAsked.push(m[1]); });

async function waitFor(pred, label, ms = 60000) {
  const start = Date.now();
  while (Date.now() - start < ms) {
    if (status && pred(status)) return status;
    await page.waitForTimeout(100);
  }
  check(false, `timed out: ${label} (last status ${JSON.stringify(status)})`);
  throw new Error(label);
}
const click = async (at) => { await page.mouse.click(at[0], at[1]); };

// W19-13f (Astra): browser-reported bytes of completed page requests. Cached responses
// can carry a nonzero body size but transfer no bytes, so both are kept.
const transfers = {};
async function measure(stage) {
  const result = await page.evaluate(() => {
    const entries = [...performance.getEntriesByType("navigation"), ...performance.getEntriesByType("resource")];
    const files = entries.filter(e => e.name.startsWith(location.origin + "/")).map(e => ({
      path: new URL(e.name).pathname, transfer: e.transferSize,
      encoded: e.encodedBodySize, decoded: e.decodedBodySize, endMs: Math.round(e.responseEnd),
    }));
    return { elapsedMs: Math.round(performance.now()), files };
  });
  const total = filter => result.files.filter(filter).reduce((n, file) => n + file.transfer, 0);
  result.transfer = total(() => true);
  result.excludingMusic = total(file => !file.path.includes("/music/"));
  result.engineAndPack = total(file => /\/index\.(wasm|pck)$/.test(file.path));
  transfers[stage] = result;
  fs.writeFileSync(path.join(outDir, "transfers.json"), JSON.stringify(transfers, null, 2));
  log.push(`INFO ${stage} transfer (bytes): ${result.transfer} total, ${result.excludingMusic} excluding music, ${result.engineAndPack} engine and pack`);
}

// Width and height of a PNG served at `href` (from its IHDR chunk).
async function pngSize(href) {
  const response = await page.request.get(new URL(href, page.url()).href);
  const body = await response.body();
  if (!response.ok() || body.length < 24 || body.toString("latin1", 1, 4) !== "PNG") return null;
  return [body.readUInt32BE(16), body.readUInt32BE(20)];
}

// The page loads with the Roguewood splash; the title screen comes up, and a tap on
// it opens the Clubhouse. `tap` is false only to look at the title first.
async function load(label, tap = true) {
  status = null;
  const start = Date.now();
  await page.goto(url, { waitUntil: "load" });
  // While the engine loads, the page shows its own loading screen (gone once the
  // engine starts, so it is read now).
  // WEB-VER's launch check may reload the page while this reads it: read the new page then.
  const read = async (fn) => {
    for (let i = 0; ; i++) {
      try { return await page.evaluate(fn); } catch (e) {
        if (i >= 3 || !/context was destroyed|navigation/i.test(String(e))) throw e;
        await page.waitForLoadState("load");
      }
    }
  };
  const head = await read(() => {
    const splash = document.querySelector("#status-splash");
    const overlay = document.querySelector("#status");
    return {
      icon: document.querySelector('link[rel="icon"]')?.getAttribute("href"),
      touch: document.querySelector('link[rel="apple-touch-icon"]')?.getAttribute("href"),
      splash: splash?.getAttribute("src"), splashClass: splash?.className || "",
      statusColor: overlay ? getComputedStyle(overlay).backgroundColor : "",
      theme: document.querySelector('meta[name="theme-color"]')?.getAttribute("content"),
      homeName: document.querySelector('meta[name="apple-mobile-web-app-title"]')?.getAttribute("content"),
      title: document.title,
      cap: window.rwDensity ? window.rwDensity.cap : null, // PERF-1: the density cap while the engine loads
    };
  });
  if (!tap) {
    // BETA-1: a labelled build (the GitHub preview's "Beta") shows it under the splash's D.
    await page.waitForFunction(() => { const b = document.getElementById("rw-label"); return !b || getComputedStyle(b).visibility === "visible"; }, null, { timeout: 5000 }).catch(() => {});
    head.label = await read(() => {
      const b = document.getElementById("rw-label"), im = document.getElementById("status-splash");
      if (!b || !im) return { found: false, rwLabel: window.rwLabel };
      const r = b.getBoundingClientRect(), s = im.getBoundingClientRect(), k = s.width / 720;
      return { found: true, text: b.textContent, visible: getComputedStyle(b).visibility, right: r.right, top: r.top, height: r.height, dRight: s.left + 685 * k, dBottom: s.top + 318 * k };
    });
    await page.screenshot({ path: path.join(outDir, "web_loading.png") });
  }
  let s = await waitFor((s) => s.screen === "title" && s.title.visible, `${label}: title screen`, 120000);
  const seconds = (Date.now() - start) / 1000;
  log.push(`INFO ${label}: title after ${seconds.toFixed(1)} s`);
  if (tap) {
    await page.waitForTimeout(300);
    await click(s.title.at);
    s = await waitFor((s) => s.screen === "menu", `${label}: the tap opens the Clubhouse`, 15000);
  }
  return { s, seconds, head };
}

try {
  // UI-7: the loading screen, the favicon and the apple-touch-icon are Roguewood's.
  const titled = await load("first load", false);
  const before = await audioStates();
  const head = titled.head;
  const favicon = head.icon ? await pngSize(head.icon) : null;
  const touch = head.touch ? await pngSize(head.touch) : null;
  const splash = head.splash ? await pngSize(head.splash) : null;
  check(favicon && favicon[0] === favicon[1] && favicon[0] >= 192 && head.icon === "index.icon.png", `the favicon is the project icon, square (${head.icon} ${favicon})`);
  check(touch && touch[0] === 180 && touch[1] === 180, `the apple-touch-icon is 180 x 180 (${head.touch} ${touch})`);
  check(splash && splash[0] === 720 && splash[1] === 560 && head.splashClass.includes("fullsize--false") && head.statusColor === "rgb(11, 17, 22)",
    `the loading screen is the Roguewood splash on the night background (${head.splash} ${splash}, ${head.splashClass}, ${head.statusColor})`);
  check(head.theme === "#0b1116" && head.homeName === "Roguewood" && head.title === "Roguewood", `theme colour, home-screen name and page title (${JSON.stringify(head)})`);
  const label = head.label || {};
  check(label.found && label.text === "Beta" && label.visible === "visible" && Math.abs(label.right - label.dRight) < 3 && label.top >= label.dBottom - 2 && label.top <= label.dBottom + 12,
    `BETA-1: the loading screen shows "Beta" under the title's D, at its right end (${JSON.stringify(label)})`);
  check(titled.s.beta && titled.s.beta.title === "Beta" && titled.s.beta.clubhouse === "Beta", `BETA-1: the title's and the Clubhouse's logos carry "Beta" (${JSON.stringify(titled.s.beta)})`);
  // UI-10: the loading progress is a pixel ball rolling down a short lane toward a pin,
  // driven by the engine's own progress element (kept, invisible); the pin tips at 100%.
  // UI-36: the spin, bob and roll are CSS animations and transitions (they keep playing
  // while a phone's main thread starts the game), an unknown download size loops the
  // roll and knockdown, and when the engine removes its overlay the knockdown plays out
  // before the overlay fades. The engine removes its overlay once it starts, so the
  // loader is run again on a stand-in overlay with the same ids.
  const loader = await page.evaluate(async () => {
    if (!document.querySelector("#rw-loader-js") || typeof window.rwLoaderStart !== "function") return { found: false };
    const wait = (ms) => new Promise((r) => setTimeout(r, ms));
    const stand = document.createElement("div");
    stand.id = "status";
    stand.style.cssText = "position:absolute;inset:0;width:600px;height:400px;";
    stand.innerHTML = '<progress id="status-progress"></progress>';
    document.body.appendChild(stand);
    window.rwLoaderStart(stand);
    await new Promise((r) => requestAnimationFrame(r));
    const lane = stand.querySelector("#rw-loader"), pr = stand.querySelector("#status-progress");
    if (!lane) return { found: false, started: true };
    const roll = lane.querySelector("#rw-roll"), pin = lane.querySelector("#rw-pin");
    const css = (el) => el.getAnimations().map((a) => a.animationName || a.transitionProperty).filter(Boolean);
    const shown = pr.style.display, opacity = getComputedStyle(pr).opacity;
    const at = async (value) => {
      pr.style.display = "block"; pr.max = 1; pr.value = value;
      await wait(700);
      const m = new DOMMatrixReadOnly(getComputedStyle(roll).transform);
      return { x: m.m41, shown: getComputedStyle(lane).display, progress: lane.dataset.progress, pinDown: pin.classList.contains("down") };
    };
    const quarter = await at(0.25);
    const moving = { ball: css(lane.querySelector("#rw-ball")), bob: css(lane.querySelector("#rw-bob")) };
    const most = await at(0.9);
    // UI-38: at 100% the pin waits for the ball to reach it.
    pr.value = 1;
    await new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)));
    const arriving = { progress: lane.dataset.progress, pinDown: pin.classList.contains("down") };
    const done = await at(1.0);
    // No total from the server: the roll and the knockdown loop.
    pr.removeAttribute("value");
    await wait(100);
    const idle = { progress: lane.dataset.progress, idle: lane.classList.contains("idle"), roll: css(roll), pin: css(pin) };
    // The engine removes the overlay: it comes back for the knockdown, then fades and goes.
    stand.remove();
    await wait(200);
    const finale = { back: stand.isConnected, pinDown: pin.classList.contains("down"), progress: lane.dataset.progress, taps: getComputedStyle(stand).pointerEvents };
    await wait(1500);
    finale.gone = !stand.isConnected;
    pr.style.display = shown;
    return { found: true, opacity, ball: lane.querySelector("#rw-ball").getAttribute("src").startsWith("data:image/svg+xml"), quarter, moving, most, arriving, done, idle, finale };
  });
  check(loader.found && loader.opacity === "0" && loader.ball && loader.quarter.shown === "block" && loader.most.x > loader.quarter.x + 40
    && !loader.most.pinDown && loader.done.pinDown && loader.done.progress === "1.000", `the loader rolls a pixel ball toward a pin that tips at 100% (${JSON.stringify(loader)})`);
  check(loader.found && loader.arriving.progress === "1.000" && !loader.arriving.pinDown && loader.done.pinDown,
    `at 100% the pin falls only once the ball reaches it (${JSON.stringify(loader.arriving)})`);
  check(loader.found && loader.moving.ball.includes("rw-spin") && loader.moving.bob.includes("rw-bob"),
    `the ball's spin and bob are CSS animations (${JSON.stringify(loader.moving)})`);
  check(loader.found && loader.idle.idle && loader.idle.progress === "idle" && loader.idle.roll.includes("rw-run") && loader.idle.pin.includes("rw-knock"),
    `with no known download size the ball rolls and knocks the pin over in a loop (${JSON.stringify(loader.idle)})`);
  check(loader.found && loader.finale.back && loader.finale.pinDown && loader.finale.progress === "1.000" && loader.finale.taps === "none" && loader.finale.gone,
    `when the engine removes its overlay, the knockdown plays out, taps pass through, then it goes (${JSON.stringify(loader.finale)})`);
  // PERF-1: the page caps the canvas's pixel density for the Resolution setting, and
  // the engine follows it live (here a cap of 0.5 halves the canvas, then is lifted).
  const density = await page.evaluate(async () => {
    const canvas = document.querySelector("canvas");
    const frames = (n) => new Promise((r) => { let i = 0; const f = () => (++i >= n ? r() : requestAnimationFrame(f)); requestAnimationFrame(f); });
    const before = { dpr: window.devicePixelRatio, width: canvas.width, cap: window.rwDensity ? window.rwDensity.cap : null };
    if (!window.rwDensity) return { before };
    window.rwDensity.cap = 0.5;
    await frames(20);
    const capped = { dpr: window.devicePixelRatio, width: canvas.width };
    window.rwDensity.cap = 0;
    await frames(20);
    return { before, capped, after: { dpr: window.devicePixelRatio, width: canvas.width }, inner: window.innerWidth };
  });
  check(density.before.cap === 0 && density.capped && density.capped.dpr === 0.5 && Math.abs(density.capped.width - density.inner * 0.5) <= 1
    && density.after.width === density.before.width, `PERF-1: the canvas follows the density cap live (${JSON.stringify(density)})`);
  check(titled.s.graphics && titled.s.graphics.resolution === "normal" && titled.s.graphics.textures === "normal", `PERF-1: Graphics starts at Normal (${JSON.stringify(titled.s.graphics)})`);
  // UI-87: a browser tab offers the install guide; headless Chromium is not an Apple device.
  check(titled.s.title.install === true && titled.s.title.install_platform === "android",
    `UI-87: the title's install icon shows in a browser tab, guide on Android (${titled.s.title.install}, ${titled.s.title.install_platform})`);
  await page.screenshot({ path: path.join(outDir, "web_title.png") });
  // The browser's first tap, on the title, is the user gesture that lets audio start.
  await click(titled.s.title.at);
  const first = { s: await waitFor((s) => s.screen === "menu", "first load: the tap opens the Clubhouse", 15000) };
  check(first.s.enter.visible && !first.s.saved, "first load: a tap on the title opens a fresh menu with Enter League and no saved attempt");
  // W19-13f (Astra's Web trims): the export bakes each live League's room and trophy for the
  // carousel, and the rival sheets at 320-pixel cells, read at the source's size.
  const baked = first.s.art && first.s.art.baked;
  check(baked && baked.previews === 2 * first.s.art.previews && baked.previews >= 10 && baked.rival[0] === 1536 && baked.rival[1] === 960,
    `W19-13f: the Web build uses the baked carousel previews and the 960-pixel rival sheets (${JSON.stringify(first.s.art)})`);
  log.push(`INFO downloaded ${(bytes / 1048576).toFixed(1)} MB (uncompressed transfer as served)`);
  const touchAction = await page.$eval("canvas", (c) => getComputedStyle(c).touchAction);
  check(touchAction === "none", `the canvas blocks browser scrolling and zooming (touch-action ${touchAction})`);

  await click(first.s.enter.at);
  await page.waitForTimeout(500);
  const after = await audioStates();
  // Headless Chromium does not enforce the autoplay block, so only "running after the
  // first tap" is asserted; real browsers start suspended and Godot resumes on input.
  log.push(`INFO audio contexts before the first tap: ${before.join(",") || "none"}`);
  check(after.some((st) => st === "running"), `audio is running after the first taps (${after.join(",")})`);
  // MUSIC-LOAD (W18-10; owner, 2026-12-09): the pack keeps only the Clubhouse track. Enter
  // League opens the House League's screen over the run; the House track is fetched from beside
  // the page, and the screen lifts once the stage has drawn behind it and the track plays.
  let s = await waitFor((s) => s.screen === "session" && s.loading && (s.loading.shown || s.loading.log.revealed), "the League's loading screen", 30000);
  const screenSeen = s.loading.shown;
  if (screenSeen) await page.screenshot({ path: path.join(outDir, "web_league_loading.png") });
  s = await waitFor((s) => s.screen === "session" && s.state === "aim" && !s.loading.shown, "lab ready to aim", 60000);
  const lift = s.loading.log;
  check(screenSeen && lift.revealed === "ready" && lift.drawn >= 3 && lift.music_at_reveal && musicAsked[0] === "house.ogg",
    `MUSIC-LOAD: the House League's screen stays up while the stage draws and the House track is fetched (${JSON.stringify(lift)}, asked ${musicAsked.join(",")})`);
  check(s.music && s.music.playing && s.music.track === "league.house", `MUSIC-LOAD: the fetched House track plays (${JSON.stringify(s.music)})`);
  log.push(`INFO MUSIC-LOAD: the screen lifted after ${lift.seconds.toFixed(2)} s, ${lift.drawn} frames drawn`);
  await page.screenshot({ path: path.join(outDir, "web_aim.png") });

  // Move the reticle before the first throw. Hold until the game reports the
  // magnified target, then release back at the starting spot.
  const initial = s.reticle;
  const [tx, ty] = initial.at;
  await page.mouse.move(tx, ty);
  await page.mouse.down();
  await page.mouse.move(tx - 18, ty, { steps: 6 });
  await waitFor((s) => s.reticle?.magnified && s.reticle.x < initial.x - 0.1, "magnifier follows the reticle", 15000);
  await page.mouse.move(tx, ty);
  await page.mouse.up();
  s = await waitFor((s) => s.reticle && !s.reticle.magnified, "magnifier closes after release", 15000);
  check(s.history === 0 && s.cancels === 0 && Math.abs(s.reticle.x - initial.x) < 0.05,
    `reticle drag returns to the starting spot without throwing or cancelling (${initial.x} to ${s.reticle.x})`);

  // Flick off-center to exercise a second roll even when a centered throw would strike.
  const [bx, by] = s.ball;
  await page.mouse.move(bx, by);
  await page.mouse.down();
  await page.waitForTimeout(120);
  // Software rendering in headless Chromium runs at 5-13 fps and delivers each move a
  // frame or more apart. The game measures a flick over its release window (the last
  // frame or so), so the long stroke must land in the final step: a short lift, then
  // the rest of the flick with the release. Three equal steps left only 150 px in the
  // window and read as "slow" at 5-6 fps on CI (E24a, 2026-12-01).
  await page.mouse.move(bx, by - 60);
  // A flick lifts off while still moving: the last move and the release arrive in
  // the same browser task (separate Playwright calls would land a frame apart).
  await page.evaluate(([x, y]) => {
    const canvas = document.querySelector("canvas");
    const opts = { clientX: x, clientY: y, bubbles: true, cancelable: true, view: window };
    canvas.dispatchEvent(new MouseEvent("mousemove", { ...opts, buttons: 1 }));
    canvas.dispatchEvent(new MouseEvent("mouseup", { ...opts, button: 0, buttons: 0 }));
  }, [bx + 84, Math.max(8, by - 480)]);
  s = await waitFor((s) => s.state === "rolling" || s.history >= 1, "the flick commits a throw", 10000);
  check(true, "a mouse flick on the ball commits a throw");
  await measure("firstThrow");
  const fps = [];
  const rollStart = Date.now();
  while (Date.now() - rollStart < 20000 && !(status.history >= 1)) { fps.push(status.fps); await page.waitForTimeout(500); }
  s = await waitFor((s) => s.history >= 1, "the roll settles", 30000);
  const rolled = fps.filter((f) => f > 0);
  log.push(`INFO frame rate while rolling (headless SwiftShader, not a device): ${rolled.join(", ")}`);
  await page.screenshot({ path: path.join(outDir, "web_rolled.png") });
  s = await waitFor((s) => s.saved, "the attempt save exists", 15000);
  check(true, `roll 1 settled (state ${s.state}) and the attempt is saved`);
  // Check the roll-two decision at the phone size from the original review.
  await waitFor((s) => s.state === "aim" && s.slip, "roll two is ready", 30000);
  await page.setViewportSize({ width: 390, height: 844 });
  s = await waitFor((s) => s.slip && s.window[1] > 2 * s.window[0], "phone layout for roll two", 15000);
  const leave = s.slip;
  check(leave.visible && leave.standing.length === leave.pins && leave.pins > 0 && Number.isFinite(leave.leave.score),
    `the second-roll slip shows the standing rack and estimates the open frame (${JSON.stringify(leave)})`);
  await page.screenshot({ path: path.join(outDir, "web_leave.png") });
  const beforeReview = [s.history, s.score, s.reticle.x];
  await click(leave.at);
  s = await waitFor((s) => s.slip?.open, "the second-roll breakdown opens", 15000);
  await page.screenshot({ path: path.join(outDir, "web_leave_details.png") });
  await click(s.slip.back);
  s = await waitFor((s) => s.slip && !s.slip.open, "return from the breakdown", 15000);
  check(beforeReview[0] === s.history && beforeReview[1] === s.score && beforeReview[2] === s.reticle.x,
    "reviewing roll two keeps the throw, score and target intact");
  await page.setViewportSize({ width: 540, height: 960 });
  await page.waitForTimeout(1500); // let the browser flush user:// to IndexedDB

  // PERF-1: a saved Low resolution caps the density while the engine loads (the
  // game's own saved setting, Normal here, then takes over once it starts).
  await page.evaluate(() => localStorage.setItem("rw.resolution", "low"));
  const second = await load("reload");
  await measure("cachedClubhouse");
  const cap = await page.evaluate(() => window.rwDensity && window.rwDensity.cap);
  check(second.head.cap === 2 && cap === 0 && second.s.graphics.resolution === "normal",
    `PERF-1: a saved Low resolution caps the density at 2x while the engine loads; the game's setting then rules (${second.head.cap} → ${cap})`);
  check(second.s.saved && second.s.continue.visible, "after a reload the menu offers Continue Attempt from IndexedDB");
  // PWA (owner, 2026-12-06): the page is installable (a manifest with Roguewood's name,
  // standalone display and icons) and its service worker, installed on the first load,
  // now serves the page and has cached the engine and the game for playing offline.
  const pwa = await page.evaluate(async () => {
    const link = document.querySelector('link[rel="manifest"]')?.getAttribute("href");
    const manifest = link ? await (await fetch(link)).json() : null;
    const reg = await navigator.serviceWorker.getRegistration();
    const cache = {};
    for (const name of ["index.html", "index.js", "index.wasm", "index.pck"]) cache[name] = !!(await caches.match(name));
    return { link, manifest, controlled: !!navigator.serviceWorker.controller, active: !!(reg && reg.active), cache };
  });
  const icons = {};
  for (const icon of pwa.manifest?.icons || []) icons[icon.sizes] = await pngSize(icon.src);
  check(pwa.manifest && pwa.manifest.name === "Roguewood" && pwa.manifest.display === "standalone" && pwa.manifest.background_color === "#0b1116"
    && ["144x144", "180x180", "512x512"].every((k) => icons[k] && `${icons[k][0]}x${icons[k][1]}` === k),
    `PWA: the manifest names Roguewood, opens standalone, with 144, 180 and 512 px icons (${JSON.stringify({ link: pwa.link, manifest: pwa.manifest, icons })})`);
  check(pwa.controlled && pwa.active && Object.values(pwa.cache).every(Boolean),
    `PWA: the service worker serves the page and has cached the engine and the game (${JSON.stringify(pwa)})`);
  // MUSIC-LOAD: the Championship and Awards tracks followed in the background, and the service
  // worker keeps the fetched tracks in their own store, which a new deploy leaves alone.
  const stored = await page.evaluate(async () => {
    const cache = await caches.open("Roguewood-music");
    return (await cache.keys()).map((k) => new URL(k.url).pathname.split("/").pop()).sort();
  });
  check(["awards.ogg", "championship.ogg"].every((f) => musicAsked.includes(f)) && ["awards.ogg", "championship.ogg", "house.ogg"].every((f) => stored.includes(f)),
    `MUSIC-LOAD: the Championship and Awards tracks follow, and the service worker keeps all three (asked ${musicAsked.join(",")}; stored ${stored.join(",")})`);
  // DATA-1 (owner, 2026-12-04): Menu > Player Data. Export is a browser download;
  // Import opens the browser's file picker, says what the file holds, and Replace
  // My Data makes it this game's (here a copy with its run count changed to 7).
  // W19-13h: Manage Data (was Player Data) is on the menu's Game Settings page.
  await click(second.s.menu.at);
  s = await waitFor((s) => s.data && s.data.settings.visible, "the Clubhouse menu lists Game Settings", 15000);
  await click(s.data.settings.at);
  s = await waitFor((s) => s.data.entry.visible && s.data.entry.text === "Manage Data", "Game Settings lists Manage Data", 15000);
  await click(s.data.entry.at);
  s = await waitFor((s) => s.data.export.visible, "the Player Data page", 15000);
  await page.screenshot({ path: path.join(outDir, "web_player_data.png") });
  const [download] = await Promise.all([page.waitForEvent("download", { timeout: 15000 }), click(s.data.export.at)]);
  const exported = path.join(outDir, "player-data.json");
  await download.saveAs(exported);
  const data = JSON.parse(fs.readFileSync(exported, "utf8"));
  check(/^roguewood-player-data-\d{4}-\d{2}-\d{2}\.json$/.test(download.suggestedFilename()) && data.format === "roguewood-player-data" && data.career.payload.attempts >= 1 && data.attempt,
    `DATA-1: Export downloads the Career and the saved run (${download.suggestedFilename()})`);
  data.career.payload.attempts = 7;
  const edited = path.join(outDir, "player-data-7.json");
  fs.writeFileSync(edited, JSON.stringify(data));
  await click(s.data.import.at);
  for (let i = 0; i < 100 && !chooserSeen; i++) await page.waitForTimeout(100);
  check(!!chooserSeen, "DATA-1: a tap on Import from File opens the browser's file picker");
  const chooser = chooserSeen;
  await chooser.setFiles(edited);
  s = await waitFor((s) => s.data.import.text === "Replace My Data", "the page says what the file holds", 15000);
  check(s.data.status.includes("7 runs") && s.runs !== 7, `DATA-1: Import reads the chosen file and waits (${s.data.status.split("\n")[0]})`);
  await page.screenshot({ path: path.join(outDir, "web_player_data_confirm.png") });
  await click(s.data.import.at);
  s = await waitFor((s) => s.screen === "menu" && s.runs === 7 && s.continue.visible, "Replace My Data", 15000);
  check(true, "DATA-1: Replace My Data makes the file's Career and run this game's");
  await page.waitForTimeout(1500); // let the browser flush user:// to IndexedDB
  await click(s.continue.at);
  const askedBefore = musicAsked.length;
  s = await waitFor((s) => s.screen === "session" && s.history >= 1 && s.loading && !s.loading.shown && s.loading.log.revealed, "the attempt resumes with its roll", 60000);
  check(s.slip?.visible && !s.slip.open && JSON.stringify(s.slip.standing) === JSON.stringify(leave.standing)
    && s.slip.leave.score === leave.leave.score, "the restored attempt reconstructs the leave and its score");
  check(s.history >= 1, `the resumed attempt keeps its committed roll (history ${s.history}, state ${s.state})`);
  check(s.loading.log.revealed === "ready" && s.loading.log.music_at_reveal && s.music && s.music.playing,
    `MUSIC-LOAD: Continue opens the League's screen too, and the stored track plays at once (${JSON.stringify(s.loading.log)}; ${musicAsked.length - askedBefore} asked)`);
  await page.screenshot({ path: path.join(outDir, "web_resumed.png") });
  check(errors.length === 0, `no script errors (${errors.slice(0, 3).join(" | ")})`);
  // PERF-1: a lost WebGL context (forced here) shows the reload screen, not the
  // engine's alert; a tap reloads, and the Performance log records the loss.
  let dialogs = 0;
  page.on("dialog", (d) => { dialogs++; d.dismiss().catch(() => {}); });
  const lost = await page.evaluate(async () => {
    const gl = document.querySelector("canvas").getContext("webgl2");
    const ext = gl && gl.getExtension("WEBGL_lose_context");
    if (!ext) return { ext: false };
    ext.loseContext();
    for (let i = 0; i < 50 && !document.getElementById("rw-lost"); i++) await new Promise((r) => setTimeout(r, 100));
    const o = document.getElementById("rw-lost");
    return { ext: true, shown: !!o && getComputedStyle(o).display === "flex", text: o ? o.innerText.split("\n")[0] : "", noted: !!localStorage.getItem("rw.contextLost") };
  });
  await page.screenshot({ path: path.join(outDir, "web_context_lost.png") });
  check(lost.ext && lost.shown && lost.text === "The lane lost its picture" && lost.noted && dialogs === 0,
    `PERF-1: a lost WebGL context shows the reload screen, no alert (${JSON.stringify(lost)}, ${dialogs} dialogs)`);
  status = null;
  await Promise.all([page.waitForNavigation({ waitUntil: "load" }), page.click("#rw-lost button")]);
  s = await waitFor((s) => s.screen === "title" && s.graphics, "PERF-1: the reload starts the game again", 120000);
  check(s.graphics.lost, `PERF-1: after the reload the Performance log records the lost context (${JSON.stringify(s.graphics)})`);
  // PWA: with no network, the launch address starts the game from the cache.
  await page.context().setOffline(true);
  await page.goto(page.url().split("?")[0], { waitUntil: "load" });
  const started = await page.waitForFunction(() => !document.getElementById("status") && document.querySelector("canvas")?.width > 0, null, { timeout: 120000 })
    .then(() => true, () => false);
  const offlineTitle = await page.title();
  await measure("offlineLaunch");
  await page.screenshot({ path: path.join(outDir, "web_offline.png") });
  await page.context().setOffline(false);
  check(started && offlineTitle === "Roguewood", `PWA: offline, the game starts from the service worker's cache (started ${started}, page "${offlineTitle}")`);
  // WEB-SW1 (owner, 2026-12-07: intermittent "FetchEvent.respondWith received an error: TypeError:
  // Load failed"): the site's folder and an address with a query also start the stored game with no
  // network, where Godot's own worker went to the network and failed.
  await page.context().setOffline(true);
  for (const address of [page.url().split("?")[0].replace(/index\.html$/, ""), page.url().split("?")[0] + "?from=home"]) {
    let opened = true;
    await page.goto(address, { waitUntil: "load" }).catch(() => { opened = false; });
    const ok = opened && await page.waitForFunction(() => !document.getElementById("status") && document.querySelector("canvas")?.width > 0, null, { timeout: 120000 })
      .then(() => true, () => false);
    check(ok && (await page.title()) === "Roguewood", `WEB-SW1: offline, ${address.replace(/^https?:\/\/[^/]+/, "")} starts the stored game (opened ${opened}, started ${ok})`);
  }
  await page.context().setOffline(false);
  // WEB-VER (owner's play note, 2026-12-09: the game came back as a stored build from
  // before 2026-12-05): the page knows its build, and a page older than the deploy
  // (here the stored one, after a new build is put on the server) clears the stored
  // copies and reloads once into the current build, keeping the player's data.
  const root = (process.argv.find((a) => a.startsWith("--root=")) || "").slice(7);
  const built = await page.evaluate(() => window.rwBuild);
  const served = root ? JSON.parse(fs.readFileSync(path.join(root, "version.json"), "utf8")).build : "";
  check(root && built && built === served && !built.startsWith("_"), `WEB-VER: the page knows its build, as version.json does (${built} / ${served})`);
  // Later builds keep the stamp's shape ("<commit>-<UTC time>"), as the About page reads it.
  const next = built.replace(/\d{14}$/, "20991231235959");
  const indexFile = path.join(root, "index.html");
  for (const file of [indexFile, path.join(root, "version.json")]) originals.set(file, fs.readFileSync(file));
  fs.writeFileSync(indexFile, originals.get(indexFile).toString("utf8").replace(built, next));
  fs.writeFileSync(path.join(root, "version.json"), JSON.stringify({ build: next }));
  let navigations = 0;
  page.on("framenavigated", (f) => { if (f === page.mainFrame()) navigations++; });
  const updated = await load("after a deploy");
  const seen = await page.evaluate(() => ({ build: window.rwBuild, stale: localStorage.getItem("rw.staleSeen") }));
  await page.screenshot({ path: path.join(outDir, "web_updated.png") });
  check(seen.build === next && seen.stale === `${built} -> ${next}` && navigations === 2,
    `WEB-VER: the stored page, older than the deploy, reloads once into the current build (${JSON.stringify(seen)}, ${navigations} loads)`);
  check(updated.s.continue.visible && updated.s.runs === 7, `WEB-VER: the reload keeps the player's data (Continue ${updated.s.continue.visible}, ${updated.s.runs} runs)`);
  // A server whose page still lags its version.json reloads once, then plays on: no loop.
  const ahead = built.replace(/^[^-]+/, "abc1234").replace(/\d{14}$/, "21000101000000");
  fs.writeFileSync(path.join(root, "version.json"), JSON.stringify({ build: ahead }));
  navigations = 0;
  const steady = await load("a lagging server");
  const lagging = await page.evaluate(() => window.rwBuild);
  check(steady.s.screen === "menu" && lagging === next && navigations === 2, `WEB-VER: a lagging server gets one reload, never a loop (${navigations} loads, build ${lagging})`);
  // ABOUT-1 (owner, 2026-12-10: "add a build version check. Also an about page to the
  // hamburger menu where I can see version details"): the menu's About page gives this
  // build and checks the server as it opens; Update Now reloads into the server's build.
  const short = (stamp) => stamp.split("-").slice(0, -1).join("-");
  await click(steady.s.menu.at);
  s = await waitFor((s) => s.about && s.about.settings.visible, "the Clubhouse menu lists Game Settings", 15000);
  await click(s.about.settings.at);
  s = await waitFor((s) => s.about.entry.visible, "Game Settings lists About", 15000);
  await click(s.about.entry.at);
  s = await waitFor((s) => s.about.shown && s.about.action.text === "Update Now", "About finds the newer build", 15000);
  await page.screenshot({ path: path.join(outDir, "web_about_update.png") });
  check(s.about.version === short(next) && s.about.built === "31 Dec 2099, 23:59 UTC" && s.about.last === "" && s.about.platform === "Web · Browser tab",
    `ABOUT-1: About gives this build, when it was built, and the platform; the lagging server's reload, which did not land, is no update (${JSON.stringify([s.about.version, s.about.built, s.about.last, s.about.platform])})`);
  check(s.about.status === "A newer version is ready (abc1234).", `ABOUT-1: opening About checks the server and names its newer build (${s.about.status})`);
  // The server catches up; Update Now reloads once into its build, keeping the data.
  fs.writeFileSync(indexFile, fs.readFileSync(indexFile, "utf8").replace(next, ahead));
  navigations = 0;
  status = null;
  await click(s.about.action.at);
  s = await waitFor((s) => s.screen === "title" && s.title.visible, "Update Now reloads into the new build", 120000);
  await page.waitForTimeout(300);
  await click(s.title.at);
  s = await waitFor((s) => s.screen === "menu", "the updated game's Clubhouse", 15000);
  const updatedTo = await page.evaluate(() => ({ build: window.rwBuild, stale: localStorage.getItem("rw.staleSeen") }));
  check(updatedTo.build === ahead && updatedTo.stale === `${next} -> ${ahead}` && navigations === 1 && s.runs === 7,
    `ABOUT-1: Update Now reloads once into the server's build, keeping the player's data (${JSON.stringify(updatedTo)}, ${navigations} loads, ${s.runs} runs)`);
  await click(s.menu.at);
  s = await waitFor((s) => s.about && s.about.settings.visible, "the menu again", 15000);
  await click(s.about.settings.at);
  s = await waitFor((s) => s.about.entry.visible, "Game Settings again", 15000);
  await click(s.about.entry.at);
  s = await waitFor((s) => s.about.shown && s.about.status === "You have the latest version.", "About after the update", 15000);
  check(s.about.version === "abc1234" && s.about.action.text === "Check Again" && s.about.last === `${short(next)} → abc1234`,
    `ABOUT-1: the updated build is the latest, and names the update (${s.about.version}, ${s.about.status}, ${s.about.last})`);
  // Offline, Check Again says it could not reach the server.
  await page.context().setOffline(true);
  await click(s.about.action.at);
  s = await waitFor((s) => s.about.status.startsWith("Couldn't reach the server"), "About offline", 15000);
  await page.screenshot({ path: path.join(outDir, "web_about_offline.png") });
  check(s.about.action.text === "Check Again", `ABOUT-1: offline, the check says so (${s.about.status})`);
  await page.context().setOffline(false);
  if (injectFailure) check(false, "Injected diagnostic failure");
} catch (e) {
  if (!failures.length) check(false, String(e));
  await page.screenshot({ path: path.join(outDir, "web_failure.png") }).catch(() => {});
} finally {
  for (const [file, contents] of originals) fs.writeFileSync(file, contents);
}
await browser.close();
fs.writeFileSync(path.join(outDir, "journey.log"), log.join("\n") + "\n" + errors.map((e) => "CONSOLE " + e).join("\n") + "\n");
console.log(log.join("\n"));
if (failures.length === 0) console.log("ROGUEWOOD_JW01_OK");
process.exit(failures.length ? 1 : 0);
