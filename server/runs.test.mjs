// W21-6. Run with Node 22.13+ (qa.py scores): run tokens, over HTTP, against the ways a score
// might be made up.
import { test } from "node:test";
import assert from "node:assert/strict";
import { once } from "node:events";
import { createHmac } from "node:crypto";
import { mkdtempSync, readFileSync, rmSync, statSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { DatabaseSync } from "node:sqlite";
import { browserOf, flagsOf, refusalOf, sameDevice, validDevice } from "./devices.mjs";
import { leastSeconds, lifetime, signingKey } from "./runs.mjs";
import { describe, posted, remove } from "./review.mjs";
import { scoreServer } from "./serve.mjs";

const iPhone = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Mobile/15E148 Safari/604.1";
const phone = { ua: iPhone, screen: [390, 844], touch: 5, driven: false };
const league = { version: "RW2", league: "neon", kit: "kit.neon", seed: 123, pool: "0", opens: "7", build: "native" };
const won = [260, 200, 2];
const lost = [199, 350, 2];
const perfect = "1234567890908070605040302010000";

async function open(t, { from, ...options } = {}) {
  const dir = mkdtempSync(join(tmpdir(), "runs-"));
  const clock = { at: Date.UTC(2026, 11, 26), wait(seconds) { this.at += seconds * 1000; } };
  const file = join(dir, "scores.sqlite");
  const server = scoreServer({ db: file, now: () => clock.at, ...options });
  if (from) server.prependListener("request", request => Object.defineProperty(request.socket, "remoteAddress", { value: from, configurable: true }));
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  t.after(() => { server.close(); server.closeAllConnections(); rmSync(dir, { recursive: true, force: true }); });
  const api = `http://127.0.0.1:${server.address().port}/api/scores`;
  const send = async (path, data, agent = iPhone) => {
    const reply = await fetch(api + path, { method: "POST", headers: { "Content-Type": "application/json", "User-Agent": agent }, body: JSON.stringify(data) });
    return { status: reply.status, ...await reply.json() };
  };
  return {
    dir, file, clock, api, send,
    begin: (more = {}) => send("/run", { board: "league", start: league, device: phone, ...more }),
    renew: (token, matches = [], device = phone) => send("/run", { token, progress: { matches }, device }),
    post: (token, matches, more = {}) => send("", { ...league, initials: "ACE", matches, score: matches.reduce((sum, [points]) => sum + points, 0), token, ...more }),
    runs() {
      const db = new DatabaseSync(file, { readOnly: true });
      try { return db.prepare("SELECT * FROM runs ORDER BY begun, rowid").all().map(run => ({ ...run, flags: JSON.parse(run.flags) })); }
      finally { db.close(); }
    },
  };
}
const claims = token => JSON.parse(Buffer.from(token.split(".")[1], "base64url").toString());

test("a run played through its tokens takes its place, and only once", async t => {
  const app = await open(t);
  const first = await app.begin();
  assert.equal(first.status, 200);
  const says = claims(first.token);
  assert.equal(says.exp - says.iat, 120);
  assert.equal(lifetime, 120, "owner, 2026-12-24: two minutes");
  assert.deepEqual([says.board, says.league, says.kit, says.seed, says.ua, says.screen], ["league", "neon", "kit.neon", 123, iPhone, [390, 844]]);
  assert.match(says.run, /^[\w-]{22}$/);
  app.clock.wait(90);
  const second = await app.renew(first.token, [won]);
  assert.equal(second.status, 200);
  assert.equal(claims(second.token).run, says.run, "the same run");
  app.clock.wait(60);
  const placed = await app.post(second.token, [won, lost]);
  assert.deepEqual([placed.status, placed.rank, placed.scores.length], [200, 1, 1]);
  assert.equal(placed.scores[0].token, undefined);
  // Its answer lost, the same score is sent again: the same place, no second row.
  assert.deepEqual(await app.post(second.token, [won, lost]), placed);
  app.clock.wait(600);
  const third = await app.renew(second.token, [won, lost]);
  assert.deepEqual(await app.post(third.token, [won, lost], { initials: "ZZZ" }), placed, "nor under other initials, later");
  assert.equal((await app.post(third.token, [won, [198, 350, 2]])).status, 409, "and no other score with it");
  assert.deepEqual(app.runs().map(run => JSON.parse(run.posted).initials), ["ACE"]);
});

test("a score with no run behind it is refused", async t => {
  const app = await open(t);
  const { token } = await app.begin();
  app.clock.wait(60);
  const [head, body] = token.split(".");
  const forge = (header, claim, key = "guess") => {
    const text = [header, claim].map(part => Buffer.from(JSON.stringify(part)).toString("base64url")).join(".");
    return text + "." + (key === null ? "" : createHmac("sha256", key).update(text).digest("base64url"));
  };
  for (const [why, bad] of [["none", undefined], ["empty", ""], ["not a string", 7], ["another key", forge({ alg: "HS256", typ: "roguewood-run+jwt" }, claims(token))],
    ["no signature", forge({ alg: "none" }, claims(token), null)], ["another header", forge({ alg: "HS512" }, claims(token))],
    ["no signature, right header", `${head}.${body}.`], ["changed claims", [head, Buffer.from(JSON.stringify({ ...claims(token), seed: 5 })).toString("base64url"), token.split(".")[2]].join(".")],
    ["a longer one", token + ".x"], ["junk", "x".repeat(5000)]]) {
    assert.equal((await app.post(bad, [[199, 200, 2]])).status, 401, why);
    if (bad !== undefined) assert.equal((await app.renew(bad)).status, 401, why);
  }
  assert.deepEqual((await (await fetch(app.api)).json()).scores, []);
  assert.equal((await app.post(token, [[199, 200, 2]])).status, 200, "the real one is still good");
});

test("a token lasts two minutes, and an expired one buys only the next, once", async t => {
  const app = await open(t);
  const { token } = await app.begin();
  app.clock.wait(119);
  assert.equal((await app.post(token, [[199, 200, 2]], { score: 5 })).status, 400);
  app.clock.wait(1);
  assert.equal((await app.post(token, [[199, 200, 2]])).status, 401, "expired");
  app.clock.wait(20 * 86400); // back three weeks later
  const second = await app.renew(token);
  assert.equal(second.status, 200, "a run is continued with a new token");
  // The answer lost on the way: the same token asks again, and what it got before is dead.
  const again = await app.renew(token);
  assert.equal(again.status, 200);
  assert.equal((await app.renew(second.token)).status, 409);
  const third = await app.renew(again.token);
  assert.equal(third.status, 200);
  const fourth = await app.renew(third.token);
  assert.equal(fourth.status, 200);
  for (const [why, used] of [["the first", token], ["the lost one", second.token], ["one that was used", again.token]])
    assert.equal((await app.renew(used)).status, 409, why);
  assert.deepEqual(app.runs()[0].flags, ["A used token came back"]);
  assert.equal((await app.post(third.token, [[199, 200, 2]])).status, 401, "only the newest can post");
  assert.equal((await app.post(fourth.token, [[199, 200, 2]])).status, 200, "and the player is not locked out");
});

test("a score must be the run that was begun, and go on from what it reported", async t => {
  const app = await open(t);
  const run = await app.begin();
  app.clock.wait(60);
  const { token } = await app.renew(run.token, [won]);
  for (const [why, matches, more] of [["another seed", [won, lost], { seed: 124 }], ["another kit", [won, lost], { kit: "kit.afterglow" }], ["another League's items", [won, lost], { opens: "3" }],
    ["a match rewritten", [[270, 200, 2], lost]], ["a match missing", [[199, 200, 2]]]])
    assert.equal((await app.post(token, matches, more)).status, 409, why);
  assert.equal((await app.renew(token, [[270, 200, 2]])).status, 409, "nor may a renewal rewrite one");
  assert.deepEqual(app.runs()[0].flags, ["A score from another run", "Progress that could not be"]);
  assert.equal((await app.renew(token, [[100, 200, 2], won])).status, 400, "nor report what no run could have");
  assert.equal((await app.send("/world", { initials: "ACE", trace: perfect, token })).status, 401, "nor another board's");
  assert.equal((await app.post(token, [won, lost], { build: "abcdef1" })).status, 200, "a game updated in mid run is the same run");
});

test("a run takes at least the time it takes to bowl", async t => {
  const app = await open(t);
  // The fastest frame measured took 5.65 s; see runs.mjs.
  assert.deepEqual(leastSeconds, { league: 4, endless: 4, world: 3 });
  const fast = await app.begin();
  const specs = JSON.parse(readFileSync(new URL("../content/leagues/neon.json", import.meta.url), "utf8"));
  // Five matches of two frames: 40 s, less the 30 s a first request may be late.
  const targets = specs.divisions.flatMap(division => division.matches).slice(0, 5).map(match => match.target);
  const matches = targets.map(target => [target, target, 2]);
  app.clock.wait(9);
  assert.equal((await app.renew(fast.token, matches)).status, 409, "too soon");
  app.clock.wait(1);
  assert.equal((await app.renew(fast.token, matches)).status, 200);
  const circuit = await app.begin({ board: "world", start: {} });
  app.clock.wait(62);
  assert.equal((await app.send("/world", { initials: "ACE", trace: perfect, token: circuit.token })).status, 409, "31 throws in a minute");
  app.clock.wait(1);
  assert.equal((await app.send("/world", { initials: "ACE", trace: perfect, token: circuit.token })).status, 200);
});

test("a circuit and a Tour have their own", async t => {
  const app = await open(t);
  const circuit = await app.begin({ board: "world", start: {} });
  app.clock.wait(100);
  const half = await app.send("/run", { token: circuit.token, progress: { trace: perfect.slice(0, 20) }, device: phone });
  assert.equal(half.status, 200);
  app.clock.wait(100);
  assert.equal((await app.send("/world", { initials: "ACE", trace: "0" + perfect, token: half.token })).status, 409, "not the circuit it reported");
  assert.equal((await app.send("/world", { initials: "ACE", trace: perfect, token: half.token })).rank, 1);
  const tour = await app.begin({ board: "endless", start: { seed: 77, kit: "kit.neon" } });
  const legs = (leg, half_points, routes) => ({ leg, half_points, routes });
  app.clock.wait(100);
  const on = await app.send("/run", { token: tour.token, progress: legs(2, 8, [2, 0, 0]), device: phone });
  assert.equal(on.status, 200);
  assert.equal((await app.send("/run", { token: tour.token, progress: legs(2, 7, [2, 0, 0]), device: phone })).status, 400, "points no route pays");
  assert.equal((await app.send("/endless", { initials: "ACE", seed: 77, kit: "kit.neon", ...legs(2, 6, [2, 0, 0]), token: on.token })).status, 409, "fewer points than it reported");
  assert.equal((await app.send("/endless", { initials: "ACE", seed: 77, kit: "kit.neon", ...legs(2, 11, [1, 1, 0]), token: on.token })).status, 409, "a leg moved to another route");
  assert.equal((await app.send("/endless", { initials: "ACE", seed: 77, kit: "kit.neon", ...legs(2, 8, [2, 0, 0]), token: on.token })).rank, 1);
  for (const bad of [{ board: "toString" }, { board: "world", start: { seed: 1 } }, { start: { ...league, seed: 0 } }, { start: null }, { device: null }, { device: { ...phone, more: 1 } }, { start: undefined }])
    assert.equal((await app.begin(bad)).status, 400, JSON.stringify(bad));
});

test("blocked initials leave the run free to choose others", async t => {
  const app = await open(t);
  const { token } = await app.begin();
  assert.equal((await app.post(token, [[199, 200, 2]], { initials: "KKK" })).status, 422);
  assert.equal((await app.post(token, [[199, 200, 2]])).status, 200);
});

// The browsers people play in, and what is neither.
const chrome = version => `Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/${version}.0.0.0 Mobile Safari/537.36`;
const mac = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko)";
const windows = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36";

test("a device that could not play is refused, an odd one only flagged", async t => {
  const wide = { screen: [1920, 1080], touch: 0 };
  for (const [why, device] of [
    ["an iPhone", {}],
    ["one opened from its Home Screen", { ua: iPhone.replace("Version/18.5 ", "").replace(" Safari/604.1", "") }],
    ["Chrome on an iPhone", { ua: iPhone.replace("Version/18.5", "CriOS/143.0.7499.38") }],
    ["the oldest system that can", { ua: iPhone.replace("18_5", "16_4") }],
    ["an iPad, which says it is a Mac, from its Home Screen", { ua: mac, screen: [820, 1180] }],
    ["Android", { ua: chrome(143), screen: [412, 915] }],
    ["the oldest Chrome that can", { ua: chrome(91), screen: [360, 640] }],
    ["a folded phone", { ua: chrome(143), screen: [280, 653] }],
    ["a phone held sideways", { screen: [844, 390] }],
    ["Safari", { ua: mac + " Version/18.5 Safari/605.1.15", ...wide }],
    ["Chrome on Windows", { ua: windows, ...wide }],
    ["Edge", { ua: windows + " Edg/143.0.0.0", ...wide }],
    ["Firefox", { ua: "Mozilla/5.0 (X11; Linux x86_64; rv:146.0) Gecko/20100101 Firefox/146.0", ...wide }],
  ]) {
    const whole = { ...phone, ...device };
    assert.ok(validDevice(whole), why);
    assert.equal(refusalOf(whole), "", why);
    assert.deepEqual(flagsOf(whole, whole.ua), [], why);
  }
  for (const [why, device] of [
    ["a program drives it", { driven: true }],
    ["headless", { ua: windows.replace("Chrome/", "HeadlessChrome/"), ...wide }],
    ["a script", { ua: "python-requests/2.32" }], ["curl", { ua: "curl/8.5.0" }], ["nothing", { ua: "" }],
    ["a crawler", { ua: "Mozilla/5.0 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)" }],
    ["an old iPhone", { ua: iPhone.replace("18_5", "16_3") }], ["an old Chrome", { ua: chrome(90) }],
    ["an old Firefox", { ua: "Mozilla/5.0 (X11; Linux x86_64; rv:88.0) Gecko/20100101 Firefox/88.0", ...wide }],
    ["an old Safari", { ua: mac + " Version/15.6 Safari/605.1.15", ...wide }],
    ["Internet Explorer", { ua: "Mozilla/5.0 (Windows NT 10.0; Trident/7.0; rv:11.0) like Gecko", ...wide }],
    ["no screen", { screen: [0, 0] }], ["a watch", { screen: [205, 251] }], ["a sliver", { screen: [100, 900] }], ["a small square", { screen: [300, 300] }],
  ]) assert.notEqual(refusalOf({ ...phone, ...device }), "", why);
  for (const [flag, device, agent] of [
    ["Looks like an emulator", { ua: chrome(143).replace("; K)", "; sdk_gphone64_x86_64)") }],
    ["Browser names no version", { ua: mac, touch: 0, screen: [1440, 900] }],
    ["A phone with no touch screen", { touch: 0 }], ["A phone with a desktop's screen", { screen: [1920, 1080] }],
    ["Another browser sent the request", {}, "curl/8.5.0"],
  ]) {
    const whole = { ...phone, ...device };
    assert.equal(refusalOf(whole), "", flag);
    assert.deepEqual(flagsOf(whole, agent ?? whole.ua), [flag]);
  }
  assert.deepEqual(browserOf(iPhone.replace("18_5", "17_10")), { engine: "safari", version: 17.1 });
  assert.ok(sameDevice(phone, { ...phone, ua: iPhone.replaceAll("18", "26") }) && !sameDevice(phone, { ...phone, ua: windows }));

  const app = await open(t);
  assert.equal((await app.begin({ device: { ...phone, driven: true } })).status, 403);
  const { token } = await app.begin();
  assert.equal((await app.renew(token, [], { ...phone, screen: [0, 0] })).status, 403, "nor at a renewal");
  assert.equal((await app.renew(token, [], { ...phone, ua: windows, screen: [1920, 1080] })).status, 200);
  assert.deepEqual(app.runs()[0].flags, ["Another browser sent the request", "The device changed during the run"]);
  const tests = await open(t, { testing: true });
  assert.equal((await tests.begin({ device: { ...phone, driven: true, screen: [0, 0] } })).status, 200, "a private server for the tests takes them");
});

test("many runs from one address are flagged, not refused", async t => {
  const app = await open(t, { from: "203.0.113.5" });
  for (let i = 0; i < 41; i++) assert.equal((await app.begin()).status, 200);
  assert.deepEqual(app.runs().map(run => run.flags.length), [...Array(40).fill(0), 1]);
  app.clock.wait(3600);
  await app.begin();
  assert.deepEqual(app.runs().at(-1).flags, []);
  for (const from of ["127.0.0.1", "::1", "::ffff:127.0.0.1"]) { // a proxy that names no player
    const proxied = await open(t, { from });
    for (let i = 0; i < 41; i++) await proxied.begin();
    assert.deepEqual(proxied.runs().flatMap(run => run.flags), [], from);
  }
});

test("tokens have a limit of their own", async t => {
  const app = await open(t);
  for (let i = 0; i < 240; i++) assert.equal((await app.renew("x")).status, 401);
  assert.equal((await app.begin()).status, 429);
  assert.equal((await app.post("x", [[199, 200, 2]])).status, 401, "posts are counted apart");
  assert.equal((await fetch(app.api + "/run")).status, 405, "there is nothing to read");
});

test("a run is kept for ninety days after it was last played", async t => {
  const app = await open(t);
  const old = await app.begin();
  const kept = await app.begin();
  app.clock.wait(60 * 86400);
  const { token } = await app.renew(kept.token);
  app.clock.wait(31 * 86400);
  await app.begin();
  assert.equal(app.runs().length, 2);
  assert.equal((await app.renew(old.token)).status, 401);
  assert.equal((await app.renew(token)).status, 200);
});

test("the signing key is made once, beside the scores, for the host's eyes only", t => {
  const dir = mkdtempSync(join(tmpdir(), "key-"));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  const key = signingKey(join(dir, "scores.sqlite"), "");
  assert.match(key, /^[0-9a-f]{64}$/);
  assert.equal(statSync(join(dir, "token.key")).mode & 0o777, 0o600);
  assert.equal(signingKey(join(dir, "scores.sqlite"), ""), key, "a restart keeps the runs in progress");
  assert.equal(signingKey(join(dir, "scores.sqlite"), "k".repeat(32)), "k".repeat(32));
  assert.throws(() => signingKey(join(dir, "scores.sqlite"), "short"));
  writeFileSync(join(dir, "token.key"), "");
  assert.throws(() => signingKey(join(dir, "scores.sqlite"), ""));
});

test("the owner reads the odd scores and can take one off for good", async t => {
  const app = await open(t);
  const matches = [[199, 200, 2]];
  const plain = await app.begin();
  assert.equal((await app.post(plain.token, matches)).rank, 1);
  const odd = await app.begin({ start: { ...league, seed: 9 }, device: { ...phone, touch: 0 } });
  assert.equal((await app.post(odd.token, matches, { seed: 9 })).rank, 2, "it shows like any other");
  const world = await app.begin({ board: "world", start: {}, device: { ...phone, touch: 0 } });
  const tour = await app.begin({ board: "endless", start: { seed: 77, kit: "kit.neon" }, device: { ...phone, touch: 0 } });
  app.clock.wait(100);
  const [circuit, legs] = [await app.send("/run", { token: world.token, progress: { trace: perfect }, device: phone }), await app.send("/run", { token: tour.token, progress: { leg: 1, half_points: 2, routes: [1, 0, 0] }, device: phone })];
  assert.equal((await app.send("/world", { initials: "ACE", trace: perfect, token: circuit.token })).status, 200);
  assert.equal((await app.send("/endless", { initials: "ACE", seed: 77, kit: "kit.neon", leg: 1, half_points: 2, routes: [1, 0, 0], token: legs.token })).status, 200);
  const db = new DatabaseSync(app.file);
  t.after(() => db.close());
  assert.equal(posted(db, true).length, 4);
  const found = posted(db);
  assert.deepEqual(found.map(run => [run.board, run.shown]).sort(), [["endless", true], ["league", true], ["world", true]]);
  const mine = found.find(run => run.board === "league");
  assert.match(describe(mine), /ACE {2}199 points, neon League, seed 9\n.*0 minutes after.*\n.*390 by 844.*iPhone.*\n {2}! A phone with no touch screen$/);
  for (const run of found) assert.equal(remove(db, run.id), 1, run.board);
  assert.equal(remove(db, "nobody"), null);
  assert.deepEqual((await (await fetch(app.api)).json()).scores.map(row => row.seed), [123]);
  assert.equal((await app.post(odd.token, matches, { seed: 9 })).status, 401, "and it cannot be sent again");
});
