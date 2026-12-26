// JW02 (W20-17): the Top 10 and run codes in a real browser, on the Web export that JW01
// has just played (python3 tools/qa.py web). server/serve.mjs serves the game and a
// private board, as the production host does: the board, Copy Code and the menu's Try Seed
// through the browser's clipboard, a refused clipboard's older way and text prompt, and a
// run from the board; that tab is then killed in mid run, and a new one continues it
// (SEED-SAVE). A run of the player's own takes its token from the server and, continued on a
// new page, another (TOP10-TOKEN). Then the same build under a github.io name, as the GitHub preview:
// Try Seed, this device's own Top 10 (TOP10-LOCAL) and no board asked for.
// Usage: node tests/web/scores_journey.mjs <build dir> <artifact dir>
import { createRequire } from "node:module";
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, readFileSync, rmSync } from "node:fs";
import { createServer } from "node:https";
import path from "node:path";
import os from "node:os";
import { scoreServer } from "../../server/serve.mjs";
const { chromium } = createRequire(import.meta.url)("playwright");

const [build, out] = process.argv.slice(2);
mkdirSync(out, { recursive: true });
const scratch = mkdtempSync(path.join(os.tmpdir(), "scores-"));
const LEADER = "RW2-NEON-AFTERGLOW-123-3000000-B-ABCDEF1";
const FRIEND = "RW2-FOUNDRY-FORGE-57063-0-3F-ABCDEF1";
const server = scoreServer({ web: build, db: path.join(scratch, "scores.sqlite"), testing: true }); // this browser is driven by a program
await new Promise(resolve => server.listen(0, "127.0.0.1", resolve));
const port = server.address().port;
const local = `http://127.0.0.1:${port}`;
// A run's token, then its score, as the game sends them. It runs in the page too.
const send = async (root, board, start, entry) => {
  const post = (url, body) => fetch(root + "/api/scores" + url, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body) });
  const device = { ua: globalThis.navigator?.userAgent ?? "", screen: [390, 844], touch: 1, driven: true };
  const { token } = await (await post("/run", { board, start, device })).json();
  return (await post(board === "league" ? "" : "/" + board, { ...entry, ...start, token })).status;
};
const leader = { version: "RW2", league: "neon", kit: "kit.afterglow", seed: 123, pool: "3000000", opens: "b", build: "abcdef1" };
assert.equal(await send(local, "league", leader, { initials: "ABC", score: 199, matches: [[199, 200, 2]] }), 200);

// GitHub Pages is https, which Godot's Web build needs away from this machine: that name leads
// here, to the same files, with a certificate made for this run.
const pages = "https://preview.github.io";
const [key, cert] = ["key.pem", "cert.pem"].map(name => path.join(scratch, name));
execFileSync("openssl", ["req", "-x509", "-newkey", "rsa:2048", "-nodes", "-days", "2", "-subj", "/CN=preview.github.io", "-keyout", key, "-out", cert], { stdio: "ignore" });
const secure = createServer({ key: readFileSync(key), cert: readFileSync(cert) }, (request, response) => server.emit("request", request, response));
await new Promise(resolve => secure.listen(0, "127.0.0.1", resolve));
const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--proxy-server=direct://", "--ignore-certificate-errors",
  `--host-resolver-rules=MAP preview.github.io:443 127.0.0.1:${secure.address().port}`] });

// The game on `origin`, at the Clubhouse, with its status lines read as they come.
// `context`: a browser that has played before, with its saves.
async function play(origin, setUp = () => {}, context = null) {
  if (!context) {
    context = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1, hasTouch: true });
    await context.addInitScript(setUp);
  }
  const page = await context.newPage();
  const game = { context, page, state: null, errors: [], asked: [], tokens: [] };
  page.on("pageerror", error => game.errors.push(String(error)));
  page.on("console", message => {
    const text = message.text();
    if (text.startsWith("ROGUEWOOD_WEB ")) game.state = JSON.parse(text.slice(14));
    else if (/SCRIPT ERROR|^ERROR:/.test(text)) game.errors.push(text);
  });
  page.on("request", request => { if (request.url().includes("/api/scores")) game.asked.push(request.method() + " " + new URL(request.url()).pathname); });
  page.on("response", async reply => {
    if (reply.url().endsWith("/api/scores/run")) game.tokens.push({ status: reply.status(), sent: reply.request().postDataJSON(), got: await reply.json() });
  });
  game.until = async (test, label) => {
    const deadline = Date.now() + 120000;
    while (!game.state || !test(game.state)) {
      if (game.errors.length || Date.now() > deadline) {
        await page.screenshot({ path: path.join(out, "unexpected.png") });
        throw new Error(`${label}: ${JSON.stringify({ errors: game.errors, top10: game.state?.top10, screen: game.state?.screen })}`);
      }
      await page.waitForTimeout(100);
    }
    console.log("PASS", label);
  };
  game.tap = async at => {
    await page.waitForTimeout(400); // the sheet has settled where its state says
    await page.touchscreen.tap(at[0], at[1]);
  };
  await page.goto(origin + "/index.html?qa=1");
  await game.until(s => s.title.visible, "the title");
  await game.tap(game.state.title.at);
  await game.until(s => s.screen === "menu" && s.menu.visible && !s.title.visible, "the Clubhouse");
  return game;
}

let failed = true;
try {
  const game = await play(local);
  assert.equal(game.state.top10.entry.text, "Top 10");
  await game.tap(game.state.top10.entry.at);
  await game.until(s => s.top10.open && s.top10.rows === 1, "the board, from the game's own server");
  await game.tap(game.state.top10.first);
  await game.until(s => s.top10.code === LEADER, "the leader's code");
  await game.page.screenshot({ path: path.join(out, "top10.png") });

  await game.context.grantPermissions(["clipboard-read", "clipboard-write"], { origin: local });
  await game.tap(game.state.top10.copy.at);
  await game.until(s => s.top10.copy.text === "Copied", "Copy Code");
  assert.equal(await game.page.evaluate(() => navigator.clipboard.readText()), LEADER);

  // With the menu or its Try Seed open over the page, a tap where Copy Code is is not the page's.
  const listening = () => game.page.evaluate(() => [window.rwClip.copyAt.length, window.rwClip.pasteAt.length]);
  assert.deepEqual(await listening(), [4, 0]);
  await game.tap(game.state.menu.at);
  await game.until(s => s.try_seed.entry.visible, "the menu over the page");
  assert.deepEqual(await listening(), [0, 0]);
  await game.tap(game.state.try_seed.entry.at);
  await game.until(s => s.try_seed.open && s.try_seed.paste.visible, "Try Seed");
  assert.deepEqual(await listening(), [0, 4]);
  await game.page.evaluate(text => navigator.clipboard.writeText(text), "  " + FRIEND.toLowerCase() + "\n");
  await game.page.waitForTimeout(2200); // a second press within 2 s of a tap is the same one
  await game.tap(game.state.try_seed.paste.at);
  await game.until(s => s.try_seed.code === FRIEND, "Paste Code");

  // A browser that refuses the clipboard asks in its own prompt.
  await game.context.clearPermissions();
  await game.page.evaluate(() => { navigator.clipboard.readText = navigator.clipboard.writeText = () => Promise.reject(new Error("refused")); });
  let prompts = 0;
  game.page.on("dialog", dialog => { prompts++; dialog.accept(LEADER); });
  await game.page.waitForTimeout(2200);
  await game.tap(game.state.try_seed.paste.at);
  await game.until(s => s.try_seed.code === LEADER, "a refused paste, typed in the browser's prompt");
  assert.equal(prompts, 1);
  await game.tap(game.state.try_seed.back.at);
  await game.until(s => !s.try_seed.open && s.try_seed.entry.visible, "back at the menu");
  await game.tap([195, 838]);
  await game.until(s => !s.try_seed.entry.visible && s.top10.open && s.top10.code === LEADER, "the menu is closed, the run still chosen");
  assert.deepEqual(await listening(), [4, 0]);
  await game.tap(game.state.top10.copy.at);
  await game.until(s => s.top10.copy.text === "Copied", "a refused copy, done the older way");

  // Browser QA cannot post, so the page itself does: the server knows its own game's page.
  assert.equal(await game.page.evaluate(`(${send})("", "world", {}, { initials: "ZOE", trace: "1234567890908070605040302010000" })`), 200);
  await game.tap(game.state.top10.world.at);
  await game.until(s => s.top10.board === "world" && s.top10.rows === 1, "Around The World's board");
  assert.equal(await game.page.evaluate(`(${send})("", "endless", { seed: 77, kit: "kit.neon" }, { initials: "ZOE", leg: 1, half_points: 4, routes: [1, 0, 0] })`), 200);
  await game.tap(game.state.top10.endless.at);
  await game.until(s => s.top10.board === "endless" && s.top10.rows === 1, "the Endless Tour's board");
  await game.tap(game.state.top10.leagues.at);
  await game.until(s => s.top10.board === "league" && s.top10.rows === 1, "back to the Leagues");
  await game.tap(game.state.top10.first);
  await game.until(s => s.top10.code === LEADER, "chosen again");
  await game.tap(game.state.top10.try.at);
  await game.until(s => s.screen === "session" && s.state === "aim" && !s.loading.shown, "Try Seed starts the run");
  assert.deepEqual(game.state.shared, { seed: 123, kit: "kit.afterglow", league: "neon" });
  assert.equal(game.state.saved, false);
  await game.page.screenshot({ path: path.join(out, "try_seed.png") });
  assert.deepEqual(game.asked, ["GET /api/scores", "POST /api/scores/run", "POST /api/scores/world", "GET /api/scores/world",
    "POST /api/scores/run", "POST /api/scores/endless", "GET /api/scores/endless", "GET /api/scores"]); // a shared seed takes no token

  // Owner, 2026-12-24: "A game crashed while I was trying a seed, and I was given no
  // opportunity to resume the game after restart."
  const crashed = game.page.waitForEvent("crash");
  await game.page.waitForTimeout(1000); // the browser's own storage has the save
  await game.page.goto("chrome://crash").catch(() => {});
  await crashed;
  await game.page.close();
  const again = await play(local, () => {}, game.context);
  assert.equal(again.state.continue.visible, false);
  await again.until(s => s.continue_seed.visible, "the seed run is offered after the crash");
  await again.page.screenshot({ path: path.join(out, "continue_seed.png") });
  await again.tap(again.state.continue_seed.at);
  await again.until(s => s.screen === "session" && s.state === "aim" && !s.loading.shown, "and goes on");
  assert.deepEqual(again.state.shared, { seed: 123, kit: "kit.afterglow", league: "neon" });
  assert.deepEqual([again.errors, again.tokens], [[], []]);
  await game.context.close();

  // TOP10-TOKEN (owner, 2026-12-24): "If they come back to continue a run, a new token should
  // be generated."
  const token = async (game, label) => {
    const deadline = Date.now() + 60000;
    while (!game.tokens.length && Date.now() < deadline) await game.page.waitForTimeout(100);
    const [{ status, sent, got }] = game.tokens;
    assert.equal(status, 200, label);
    const claims = JSON.parse(Buffer.from(got.token.split(".")[1], "base64url"));
    assert.equal(claims.exp - claims.iat, 120);
    assert.deepEqual([claims.ua, claims.screen], await game.page.evaluate(() => [navigator.userAgent, [screen.width, screen.height]]));
    assert.deepEqual(sent.device, { ua: claims.ua, screen: claims.screen, touch: 1, driven: true });
    console.log("PASS", label);
    return { sent, token: got.token, claims };
  };
  const own = await play(local);
  await own.tap(own.state.enter.at);
  await own.until(s => s.screen === "session" && s.state === "aim" && !s.loading.shown, "a run of the player's own");
  const first = await token(own, "takes a token");
  assert.equal(first.sent.start.league, "house");
  await own.page.waitForTimeout(1000);
  await own.page.close();
  const back = await play(local, () => {}, own.context);
  await back.tap(back.state.continue.at);
  await back.until(s => s.screen === "session" && s.state === "aim" && !s.loading.shown, "continued on a new page");
  const second = await token(back, "takes another");
  assert.equal(second.sent.token, first.token);
  assert.deepEqual([second.claims.run, second.claims.n, second.claims.seed], [first.claims.run, 2, first.sent.start.seed]);
  assert.deepEqual([...own.errors, ...back.errors], []);
  await own.context.close();

  // An older browser there: no clipboard API at all.
  const preview = await play(pages, () => Object.defineProperty(Navigator.prototype, "clipboard", { value: undefined }));
  await preview.tap(preview.state.top10.entry.at);
  await preview.until(s => s.top10.open && s.top10.note === "These scores are kept on this device.", "the preview's own Top 10");
  assert.equal(preview.state.top10.rows, 0);
  await preview.page.screenshot({ path: path.join(out, "top10_device.png") });
  preview.page.on("dialog", dialog => dialog.accept(FRIEND));
  await preview.tap(preview.state.menu.at);
  await preview.until(s => s.try_seed.entry.visible, "the menu over it");
  await preview.tap(preview.state.try_seed.entry.at);
  await preview.until(s => s.try_seed.open && s.try_seed.paste.visible, "Try Seed without a board");
  await preview.tap(preview.state.try_seed.paste.at);
  await preview.until(s => s.try_seed.code === FRIEND, "a code without the clipboard API");
  await preview.page.screenshot({ path: path.join(out, "try_seed_prompt.png") });
  assert.deepEqual(preview.asked, []);
  assert.deepEqual([...game.errors, ...preview.errors], []);
  failed = false;
} finally {
  await browser.close();
  for (const open of [secure, server]) await new Promise(resolve => { open.close(resolve); open.closeAllConnections(); });
  rmSync(scratch, { recursive: true, force: true });
}
if (!failed) console.log("ROGUEWOOD_JW02_OK");
