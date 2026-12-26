// W20-17. Run with Node 22.13+ (qa.py scores): the two boards, over HTTP, on throwaway files.
import { test } from "node:test";
import assert from "node:assert/strict";
import { once } from "node:events";
import { createServer } from "node:http";
import { createRequire } from "node:module";
import { mkdtempSync, readFileSync, rmSync, symlinkSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { DatabaseSync } from "node:sqlite";
import { scoreServer } from "./serve.mjs";
import { blockedInitials, gateCount, leagues, makeTourValidator, makeValidator, tourPay, validateWorld } from "./scores.mjs";

const read = path => readFileSync(new URL("../" + path, import.meta.url), "utf8");
const specs = leagues.map(id => JSON.parse(read(`content/leagues/${id}.json`)));
const sample = {
  version: "RW2", build: "native", league: "neon", kit: "kit.neon", pool: "0", opens: "7",
  initials: "ABC", seed: 123, score: 199, matches: [[199, 200, 2]],
};

function tempDir(t) {
  const dir = mkdtempSync(join(tmpdir(), "scores-"));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  return dir;
}

const starts = {
  league: ({ version, league, kit, seed, pool, opens, build }) => ({ version, league, kit, seed, pool, opens, build }),
  endless: ({ seed, kit }) => ({ seed, kit }),
  world: () => ({}),
};
// A phone's own words, so that the host's app, which runs as a public one does, takes it too.
const device = { ua: "Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Mobile/15E148 Safari/604.1",
  screen: [390, 844], touch: 5, driven: false };
async function withToken(api, board, data, headers = {}) {
  if (data === null || typeof data !== "object") return data;
  const begun = await fetch(api + "/run", { method: "POST", headers: { "Content-Type": "application/json", ...headers },
    body: JSON.stringify({ board, start: starts[board](data), device }) });
  return { ...data, token: (await begun.json()).token };
}

async function start(options) {
  const server = scoreServer({ testing: true, ...options });
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  const host = "http://127.0.0.1:" + server.address().port;
  const api = host + "/api/scores";
  const send = (url, data, origin) => fetch(url, {
    method: "POST", headers: { "Content-Type": "application/json", Origin: origin },
    body: JSON.stringify(data),
  });
  // Each score with a run of its own behind it (W21-6; runs.test.mjs has the tokens' rules).
  const signed = async (board, path, data, origin) => send(api + path, await withToken(api, board, data), origin);
  return {
    host, api,
    post: (data, origin = host) => signed("league", "", data, origin),
    circuit: data => signed("world", "/world", data, host),
    tour: data => signed("endless", "/endless", data, host),
    board: async (path = "") => (await fetch(api + path)).json(),
    close: () => new Promise(resolve => server.close(resolve)),
  };
}

test("the server and the game agree on Leagues, gates and the code's version", () => {
  const code = read("src/rules/run_code.gd");
  const list = name => [...code.split(`const ${name} := [`)[1].split("]")[0].matchAll(/^[^#\n]*/gm)]
    .flatMap(line => [...line[0].matchAll(/"([^"]+)"/g)].map(m => m[1]));
  assert.deepEqual(leagues, list("LEAGUES"));
  assert.equal(gateCount, list("GATES").length);
  assert.deepEqual(specs.flatMap(s => s.kits.map(k => k.id)).sort(), list("KITS").sort());
  assert.match(code, /const VERSION := "RW2"/);
  assert.equal(JSON.parse(read("content/endless/endless.json")).high_stakes.half_points, tourPay[1].at(-1));
  assert.match(read("src/presentation/throw_lab.gd"), new RegExp(`tour\\.half_points \\+= \\[${tourPay[0][0]},.*half_points\\),${tourPay[2][0]}\\]`));
});

test("the board keeps the highest ten, ties to the earlier, across restarts", async t => {
  const db = join(tempDir(t), "data", "scores.sqlite");
  const app = await start({ db });
  let expected;
  try {
    assert.deepEqual(await app.board(), { scores: [] });
    const first = await (await app.post(sample)).json();
    assert.deepEqual(first, { scores: [{ ...sample, matches: 1 }], rank: 1 });
    // The same run sent again, under another name or build, takes no second place.
    const again = await app.post({ ...sample, initials: "XYZ", build: "c34330e" });
    assert.deepEqual(await again.json(), first);
    assert.equal((await (await app.post({ ...sample, seed: 124 })).json()).rank, 2);
    const results = await Promise.all(Array.from({ length: 10 }, (_, i) => app.post(
      { ...sample, seed: i + 1, score: 100 + i, matches: [[100 + i, 200, 2]] })));
    assert.ok(results.every(r => r.status === 200));
    const miss = await (await app.post({ ...sample, seed: 42, score: 11, matches: [[11, 200, 2]] })).json();
    assert.equal(miss.rank, 0);
    expected = miss.scores;
    assert.deepEqual(expected.map(row => row.seed), [123, 124, 10, 9, 8, 7, 6, 5, 4, 3]);
  } finally { await app.close(); }
  const stored = new DatabaseSync(db, { readOnly: true });
  assert.equal(stored.prepare("SELECT COUNT(*) AS n FROM league_scores").get().n, 10);
  stored.close();
  const restarted = await start({ db });
  try {
    const response = await fetch(restarted.api);
    assert.equal(response.headers.get("Cache-Control"), "no-store");
    assert.deepEqual(await response.json(), { scores: expected });
  } finally { await restarted.close(); }
});

test("a file from the first version of the board is left alone", async t => {
  const db = join(tempDir(t), "scores.sqlite");
  const old = new DatabaseSync(db);
  old.exec("CREATE TABLE scores (id INTEGER PRIMARY KEY, initials TEXT) STRICT; INSERT INTO scores(initials) VALUES('OLD');"
    + "CREATE TABLE world_scores (id INTEGER PRIMARY KEY, initials TEXT, throws INTEGER) STRICT; INSERT INTO world_scores(initials, throws) VALUES('OLD', 31)");
  old.close();
  const app = await start({ db });
  try {
    assert.equal((await app.post(sample)).status, 200);
    assert.equal((await app.board()).scores.length, 1);
    assert.deepEqual(await app.board("/world"), { scores: [] });
  } finally { await app.close(); }
  const after = new DatabaseSync(db, { readOnly: true });
  assert.equal(after.prepare("SELECT initials FROM scores").get().initials, "OLD");
  after.close();
});

test("blocked initials take no place on any board", async t => {
  const app = await start({ db: join(tempDir(t), "scores.sqlite") });
  try {
    const saved = await (await app.post(sample)).json();
    for (const initials of ["KKK", "ASS"]) {
      const refused = await app.post({ ...sample, initials, seed: 124 });
      assert.equal(refused.status, 422);
      assert.equal((await app.circuit({ initials, trace: perfect })).status, 422);
      assert.equal((await app.tour({ ...tour, initials })).status, 422);
    }
    assert.deepEqual(await app.board(), { scores: saved.scores });
    assert.deepEqual(await app.board("/world"), { scores: [] });
    assert.deepEqual(await app.board("/endless"), { scores: [] });
    assert.equal((await app.post({ ...sample, initials: "KAY", seed: 124 })).status, 200);
  } finally { await app.close(); }
  assert.ok(blockedInitials.size >= 10 && [...blockedInitials].every(tag => /^[A-Z]{3}$/.test(tag)));
});

test("only a finished run on a League's schedule can post, on either lane", () => {
  const validate = makeValidator(specs);
  for (const spec of specs) {
    const schedule = spec.divisions.flatMap(d => d.matches);
    const matches = schedule.map(m => [m.target, m.target, 1]);
    const total = rows => rows.reduce((sum, [points]) => sum + points, 0);
    const card = rows => validate({ ...sample, league: spec.id.split(".")[1], kit: "kit.court", seed: 2147483646,
      pool: "1ffffffffffffff", opens: "7f", build: "abcdef0", matches: rows, score: total(rows) });
    assert.equal(card(matches).matches, 24, spec.id);
    const stakes = schedule.flatMap((m, i) => m.high_stakes ? [i] : []);
    assert.deepEqual(stakes, [7, 16], spec.id + ": High Stakes at the Division 3 and 6 features");
    for (const i of stakes) {
      const { target } = schedule[i].high_stakes;
      const won = matches.with(i, [target, target, 2]);
      assert.equal(card(won).matches, 24, spec.id + ": won at High Stakes");
      const missed = matches.with(i, [target - 1, target, 2]);
      assert.equal(card(missed), null, spec.id + ": played on after a missed High Stakes");
      assert.equal(card(missed.slice(0, i + 1)).matches, i + 1, spec.id + ": ended by a missed High Stakes");
      assert.equal(card(matches.with(i, [target, target - 1, 2])), null, spec.id + ": a target of neither lane");
    }
    assert.equal(card(matches.with(6, [9999, schedule[7].high_stakes.target, 2])), null, spec.id + ": High Stakes on an opener");
    assert.equal(card(matches.slice(0, 5)), null, spec.id + ": stopped after a win");
  }
  for (const bad of [
    { seed: 0 }, { seed: 2147483647 }, { seed: 1.2 }, { seed: "123" }, { score: 198 }, { initials: "<b>" }, { initials: "abc" }, { initials: "A1C" },
    { initials: "XYZ\n" }, { version: "RW1" }, { version: "RW3" }, { build: "test" }, { league: "tutorial" }, { league: "lunar" }, { league: "__proto__" },
    { kit: "kit.fake" }, { pool: "200000000000000" }, { pool: "00" }, { pool: "" }, { pool: 0 }, { pool: "F" }, { opens: "80" }, { opens: "07" }, { opens: null }, { privateData: true },
    { matches: [] }, { matches: [[199, 200, 1]] }, { matches: [[199, 250, 2]] }, { matches: [[199, 200]] }, { matches: {} },
    { matches: [[199, 200, 3]] }, { matches: [[199, 200, 0]] }, { score: 200, matches: [[200, 200, 2]] },
    { score: 201, matches: [[202, 200, 1], [-1, 350, 2]] },
  ]) assert.equal(validate({ ...sample, ...bad }), null, JSON.stringify(bad));
  for (const bad of [null, [], "x", 3, {}]) assert.equal(validate(bad), null);
});

test("the endpoint takes only the game's own origin, small JSON posts, and thirty a minute", async t => {
  const origin = "https://game.example";
  const app = await start({ db: join(tempDir(t), "board.sqlite"), origin });
  try {
    assert.equal((await fetch(app.host)).status, 404);
    const preflight = await fetch(app.api, { method: "OPTIONS", headers: { Origin: origin } });
    assert.equal(preflight.status, 204);
    assert.equal(preflight.headers.get("Access-Control-Allow-Origin"), origin);
    assert.equal((await app.post(sample, "https://game.example.evil")).status, 403);
    assert.equal((await fetch(app.api, { method: "DELETE" })).status, 405);
    assert.equal((await fetch(app.api, { method: "POST", body: "{}" })).status, 415);
    assert.equal((await app.post("x".repeat(16384))).status, 413);
    assert.equal((await app.post({ ...sample, seed: null })).status, 400);
    assert.deepEqual(await app.board(), { scores: [] });
    const posted = await app.post(sample, origin);
    assert.equal(posted.status, 200);
    assert.equal(posted.headers.get("Access-Control-Allow-Origin"), origin);
    for (let i = 4; i < 30; i++) assert.equal((await app.post(sample)).status, 200);
    assert.equal((await app.post(sample)).status, 429);
    assert.equal((await fetch(app.api)).status, 200);
  } finally { await app.close(); }
});

// TOP10-HOST: the production host serves the game from an app of its own under /roguewood, with
// every JSON body already read by the time the app sees a request.
test("a host's own app answers the address the game asks at", async t => {
  const db = join(tempDir(t), "data", "scores.sqlite");
  process.env.ROGUEWOOD_SCORES_DB = db;
  const mount = createRequire(import.meta.url)("./mount.cjs");
  delete process.env.ROGUEWOOD_SCORES_DB;
  let parses = true;
  const host = createServer(async (request, response) => {
    if (!request.url.startsWith("/roguewood/")) return response.writeHead(404).end();
    request.url = request.url.slice("/roguewood".length);
    request.ip = request.headers["x-player"];
    if (parses) {
      let text = "";
      for await (const part of request) text += part;
      request.body = text ? JSON.parse(text) : {};
    }
    if (request.headers["x-broken"]) request.body = { score: 1n };
    mount(request, response, error => response.end(error ? "refused" : "the game"));
  });
  host.listen(0, "127.0.0.1");
  await once(host, "listening");
  t.after(() => { host.close(); host.closeAllConnections(); });
  const site = "http://127.0.0.1:" + host.address().port;
  const asked = read("src/platform/score_service.gd").match(/new URL\('([^']+)', location\.href\)/)[1];
  for (const page of ["/roguewood/", "/roguewood/index.html"])
    assert.equal(new URL(asked, site + page).href, site + "/roguewood/api/scores");
  const api = new URL(asked, site + "/roguewood/").href;
  const post = async (url, entry, player = "one", origin = site) => fetch(url, { method: "POST",
    headers: { "Content-Type": "application/json", Origin: origin, "X-Player": player },
    body: JSON.stringify(await withToken(api, url === api ? "league" : url.split("/").at(-1), entry, { "X-Player": player })) });

  assert.equal(await (await fetch(site + "/roguewood/index.html")).text(), "the game");
  assert.deepEqual(await (await fetch(api)).json(), { scores: [] });
  assert.equal((await (await post(api, sample)).json()).rank, 1);
  parses = false;
  assert.equal((await (await post(api, { ...sample, seed: 124 })).json()).rank, 2, "a body the host has not read");
  parses = true;
  assert.equal(await (await fetch(api, { headers: { "X-Broken": "1" } })).text(), "refused", "the host lives on");
  assert.equal((await post(api + "/world", { initials: "ZOE", trace: "1234567890908070605040302010000" })).status, 409, "31 throws in no time (W21-6)");
  assert.equal((await (await fetch(api + "/world")).json()).scores.length, 0);
  assert.equal((await post(api + "/endless", tour)).status, 200);
  assert.equal((await (await fetch(api + "/endless")).json()).scores.length, 1);
  assert.equal((await post(api, sample, "one", "https://game.example")).status, 403);
  for (let i = 4; i < 30; i++) assert.equal((await post(api, sample)).status, 200);
  assert.equal((await post(api, sample)).status, 429);
  assert.equal((await post(api, sample, "two")).status, 200, "the limit is each player's");
});

test("the Web game is served beside the boards, the data file never", async t => {
  const web = tempDir(t);
  const db = join(tempDir(t), "scores.sqlite");
  writeFileSync(join(web, "index.html"), "the game");
  writeFileSync(join(web, "index.wasm"), "sample");
  assert.throws(() => scoreServer({ web, db: join(web, "private.sqlite") }), /outside/);
  const app = await start({ web, db });
  try {
    assert.equal(await (await fetch(app.host)).text(), "the game");
    const engine = await fetch(app.host + "/index.wasm", { headers: { "Accept-Encoding": "gzip" } });
    assert.equal(engine.headers.get("Content-Type"), "application/wasm");
    assert.equal(engine.headers.get("Content-Encoding"), "gzip");
    assert.equal(await engine.text(), "sample");
    const raw = await fetch(app.host + "/index.wasm", { headers: { "Accept-Encoding": "gzip;q=0, identity" } });
    assert.equal(raw.headers.get("Content-Encoding"), null);
    if (process.platform !== "win32") {
      symlinkSync(db, join(web, "link"));
      assert.equal((await fetch(app.host + "/link")).status, 404);
    }
    assert.equal((await fetch(app.host + "/..%2fscores.sqlite")).status, 404);
    assert.equal((await app.post(sample)).status, 200);
  } finally { await app.close(); }
});

// Around The World: one character per throw, the pins left standing (A for ten).
const perfect = "1234567890908070605040302010000";

test("a circuit is replayed by the game's rules before it counts", () => {
  const throws = trace => validateWorld({ initials: "ABC", trace })?.throws ?? null;
  assert.equal(perfect.length, 31);
  assert.equal(throws(perfect), 31);
  for (const [why, trace, count] of [
    ["not finished", perfect.slice(1), null],
    ["a throw after the end", perfect + "0", null],
    ["a pin more than was left standing", perfect.replace("9080", "9A80"), null],
    ["a second roll cannot add pins", "23" + perfect, null],
    ["a leave rolls on, as long as it takes", "998765432" + perfect, 40],
    ["a leave may miss every pin", "99" + perfect, 33],
    ["one pin too many down: a fresh rack", "0" + perfect, 32],
    ["past the leave on the same rack: a fresh rack", "50" + perfect, 33],
    ["a missed spare needs the leave again", perfect.replace("9080", "919080"), 33],
    ["a spare is one roll", perfect.replace("9080", "91080"), null],
    ["a spare that misses every pin is spent too", perfect.replace("9080", "99080"), null],
    ["a leave in the teens rolls on too", perfect.replace("8070", "A98070"), 33],
    ["ten is a strike, tried again on a fresh rack", perfect.replace("9090", "93090"), 32],
    ["the inner bull missed: both bulls again", perfect.slice(0, -1) + "300", 33],
  ]) assert.equal(throws(trace), count, why);
  for (const bad of [null, {}, { initials: "ABC" }, { initials: "A1C", trace: perfect }, { initials: "!?!", trace: perfect },
    { initials: "ABC", trace: "A".repeat(8000) + perfect }, { initials: "ABC", trace: perfect.split("") }, { initials: "ABC", trace: perfect, legacyThrows: 2 }]) {
    assert.equal(validateWorld(bad), null, JSON.stringify(bad)?.slice(0, 80));
  }
});

test("Around The World has its own board, fewest throws first", async t => {
  const db = join(tempDir(t), "scores.sqlite");
  let app = await start({ db });
  try {
    assert.equal((await app.circuit({ initials: "ABC", trace: perfect.slice(1) })).status, 400);
    for (let i = 12; i >= 0; i--)
      assert.equal((await app.circuit({ initials: "ABC", trace: "0".repeat(i) + perfect })).status, 200);
    const saved = await (await app.circuit({ initials: "ABC", trace: perfect })).json();
    assert.equal(saved.rank, 1);
    assert.deepEqual(saved.scores.map(row => row.throws), Array.from({ length: 10 }, (_, i) => 31 + i));
    assert.equal((await (await app.circuit({ initials: "TIE", trace: perfect })).json()).rank, 2);
    assert.equal((await (await app.circuit({ initials: "FAR", trace: "0".repeat(50) + perfect })).json()).rank, 0);
    assert.deepEqual(await app.board(), { scores: [] });
    const before = await app.board("/world");
    await app.close();
    app = await start({ db });
    assert.deepEqual(await app.board("/world"), before);
  } finally { await app.close(); }
});

// The Endless Tour (TOP10-TOUR). Points are kept in halves, as the game keeps them: a match
// cleared on Safe Lane is 2, on High Stakes 6 and on the Gauntlet 4.
const tour = { initials: "ABC", seed: 77, kit: "kit.neon", leg: 3, half_points: 18, routes: [2, 1, 0] };

test("a Tour's legs, routes and points must be ones a Tour can have", () => {
  const validate = makeTourValidator(specs);
  assert.deepEqual(validate(tour), { initials: "ABC", seed: 77, kit: "kit.neon", leg: 3, half_points: 18 });
  const points = (routes, half_points) => validate({ ...tour, routes, leg: routes[0] + routes[1] + routes[2], half_points }) !== null;
  for (const [why, routes, right, wrong] of [
    ["the first leg, lost at its Feature or its Checkpoint", [1, 0, 0], [2, 4], [0, 1, 3, 6]],
    ["the first leg on High Stakes, before and after TOUR-SCALE's pay", [0, 1, 0], [3, 6, 9, 12], [2, 4, 15, 18]],
    ["two Safe Lanes and a High Stakes, lost on either", [2, 1, 0], [12, 18, 20, 22, 24, 28], [10, 14, 16, 27, 30]],
    ["the Gauntlet's first leg", [8, 0, 1], [48, 52, 56, 54, 58], [46, 50, 60]],
  ]) {
    for (const half of right) assert.ok(points(routes, half), `${why}: ${half}`);
    for (const half of wrong) assert.ok(!points(routes, half), `${why}: ${half}`);
  }
  assert.ok(!points([7, 0, 1], 46), "a Gauntlet before leg 9");
  assert.ok(points([8, 0, 2], 60) && !points([7, 0, 3], 66), "at most two Gauntlets by leg 10");
  for (const bad of [
    { leg: 2 }, { leg: 4 }, { leg: "3" }, { leg: 0, routes: [0, 0, 0], half_points: 0 }, { half_points: 18.5 }, { half_points: "18" },
    { routes: [2, 1] }, { routes: [3, 1, -1] }, { routes: [2.5, 0.5, 0] }, { routes: { length: 3 } }, { routes: null }, { seed: 0 }, { seed: 2147483647 },
    { kit: "kit.fake" }, { kit: null }, { initials: "abc" }, { initials: "AB" }, { privateData: true },
    { leg: 1000001, routes: [1000001, 0, 0], half_points: 6000002 },
  ]) assert.equal(validate({ ...tour, ...bad }), null, JSON.stringify(bad));
  for (const bad of [null, [], "x", 3, {}]) assert.equal(validate(bad), null);
});

test("the Endless Tour's board ranks by leg, then by Tour Points, then by who was first", async t => {
  const db = join(tempDir(t), "scores.sqlite");
  let app = await start({ db });
  try {
    assert.deepEqual(await app.board("/endless"), { scores: [] });
    assert.equal((await app.tour({ ...tour, half_points: 11 })).status, 400);
    const first = await (await app.tour(tour)).json();
    assert.deepEqual(first, { scores: [{ initials: "ABC", seed: 77, kit: "kit.neon", leg: 3, half_points: 18 }], rank: 1 });
    // The same Tour sent again, under another name, takes no second place.
    assert.deepEqual(await (await app.tour({ ...tour, initials: "XYZ" })).json(), first);
    const rank = async entry => (await (await app.tour({ ...tour, ...entry })).json()).rank;
    assert.equal(await rank({ initials: "FAR", seed: 1, leg: 4, routes: [4, 0, 0], half_points: 18 }), 1, "a leg further");
    assert.equal(await rank({ initials: "RSK", seed: 2, leg: 3, routes: [0, 3, 0], half_points: 48 }), 2, "more points never pass a leg");
    assert.equal(await rank({ initials: "TIE", seed: 3 }), 4, "a tie is the earlier Tour's");
    for (let seed = 10; seed < 16; seed++) assert.equal(await rank({ seed, leg: 2, routes: [2, 0, 0], half_points: 8 }), seed - 5);
    assert.equal(await rank({ initials: "LOW", seed: 20, leg: 2, routes: [2, 0, 0], half_points: 8 }), 0, "a tie with the tenth");
    assert.equal(await rank({ initials: "TOP", seed: 21, leg: 2, routes: [2, 0, 0], half_points: 10 }), 5);
    const saved = await app.board("/endless");
    assert.deepEqual(saved.scores.map(row => row.initials), ["FAR", "RSK", "ABC", "TIE", "TOP", "ABC", "ABC", "ABC", "ABC", "ABC"]);
    assert.deepEqual(await app.board(), { scores: [] });
    assert.deepEqual(await app.board("/world"), { scores: [] });
    await app.close();
    app = await start({ db });
    assert.deepEqual(await app.board("/endless"), saved);
  } finally { await app.close(); }
});
