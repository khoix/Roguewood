import { test } from "node:test";
import assert from "node:assert/strict";
import { once } from "node:events";
import { mkdtempSync, readFileSync, rmSync, symlinkSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { DatabaseSync } from "node:sqlite";
import { scoreServer } from "./serve.mjs";
import { leagues, makeValidator } from "./scores.mjs";

const sample = {
  version: "RW1", build: "native", league: "neon", kit: "kit.neon", pool: "0000000000",
  initials: "ABC", seed: 123, score: 199, matches: [[199, 200, 2]],
};

function tempDir(t) {
  const dir = mkdtempSync(join(tmpdir(), "roguewood-"));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  return dir;
}

async function start(options) {
  const server = scoreServer(options);
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  const host = "http://127.0.0.1:" + server.address().port;
  const api = host + "/api/scores";
  return {
    host, api,
    post: (data, origin = host) => fetch(api, {
      method: "POST", headers: { "Content-Type": "application/json", Origin: origin },
      body: JSON.stringify(data),
    }),
    close: () => new Promise(resolve => server.close(resolve)),
  };
}

test("one file keeps only the highest ten, in stable order across restarts", async t => {
  const db = join(tempDir(t), "data", "scores.sqlite");
  const app = await start({ db });
  let expected;
  try {
    assert.deepEqual(await (await fetch(app.api)).json(), { scores: [] });
    const first = await (await app.post(sample)).json();
    assert.deepEqual(first, { scores: [{ ...sample, matches: 1 }], rank: 1 });
    const duplicate = await app.post({ ...sample, initials: "XYZ", build: "c34330e" });
    assert.deepEqual(await duplicate.json(), first);
    assert.equal((await (await app.post({ ...sample, seed: 124 })).json()).rank, 2);
    const results = await Promise.all(Array.from({ length: 10 }, (_, i) => app.post(
      { ...sample, seed: i + 1, score: 100 + i, matches: [[100 + i, 200, 2]] })));
    assert.ok(results.every(r => r.status === 200));
    const miss = await (await app.post({ ...sample, seed: 42, score: 11, matches: [[11, 200, 2]] })).json();
    assert.equal(miss.rank, 0);
    expected = miss.scores;
    assert.deepEqual(expected.map(row => row.seed), [123, 124, 10, 9, 8, 7, 6, 5, 4, 3]);
  } finally {
    await app.close();
  }
  const stored = new DatabaseSync(db, { readOnly: true });
  assert.equal(stored.prepare("SELECT COUNT(*) AS n FROM scores").get().n, 10);
  stored.close();
  const restarted = await start({ db });
  try {
    const response = await fetch(restarted.api);
    assert.equal(response.headers.get("Cache-Control"), "no-store");
    assert.deepEqual(await response.json(), { scores: expected });
  } finally {
    await restarted.close();
  }
});

test("blocked initials cannot claim a place or displace a saved score", async t => {
  const app = await start({ db: join(tempDir(t), "scores.sqlite") });
  try {
    const saved = await (await app.post(sample)).json();
    const rejected = await app.post({ ...sample, initials: "KKK", seed: 124 });
    assert.equal(rejected.status, 422);
    assert.deepEqual(await (await fetch(app.api)).json(), { scores: saved.scores });
    assert.equal((await app.post({ ...sample, initials: "KAY", seed: 124 })).status, 200);
  } finally {
    await app.close();
  }
});

test("only completed League scorecards with valid seeds and matching totals can post", () => {
  const specs = leagues.map(id => JSON.parse(readFileSync(new URL(
    "../content/leagues/" + id + ".json", import.meta.url), "utf8")));
  const validate = makeValidator(specs);
  for (const spec of specs) {
    const matches = spec.divisions.flatMap(d => d.matches.map(m => [m.target, m.target, 1]));
    const score = matches.reduce((sum, [points]) => sum + points, 0);
    const win = { ...sample, league: spec.id.split(".")[1], kit: "kit.court", seed: 2147483646,
      pool: "7fffffffff", build: "abcdef0", matches, score };
    assert.equal(validate(win).matches, 24);
    matches[7] = [2750, 2750, 2];
    assert.equal(validate({ ...win, score: score + 550 }).matches, 24);
    matches[7] = [2749, 2750, 2];
    assert.equal(validate({ ...win, score: score + 549 }), null); // continued after a loss
    const loss = matches.slice(0, 8);
    assert.equal(validate({ ...win, matches: loss, score: loss.reduce((sum, [points]) => sum + points, 0) }).matches, 8);
  }
  for (const bad of [
    { seed: 0 }, { seed: 2147483647 }, { seed: 1.2 }, { score: 198 }, { initials: "<b>" },
    { initials: "XYZ\n" }, { version: "RW2" }, { build: "test" }, { league: "tutorial" },
    { kit: "kit.fake" }, { pool: "8000000000" }, { pool: "0" }, { privateData: true },
    { matches: [] }, { matches: [[199, 200, 1]] }, { matches: [[199, 250, 2]] },
    { matches: [[199, 200, 3]] }, { score: 200, matches: [[200, 200, 2]] },
    { score: 201, matches: [[202, 200, 1], [-1, 350, 2]] },
  ]) assert.equal(validate({ ...sample, ...bad }), null, JSON.stringify(bad));
});

test("guard the endpoint, allow only the configured cross-origin game and limit writes", async t => {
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
    assert.equal((await app.post("x".repeat(8192))).status, 413);
    assert.equal((await app.post({ ...sample, seed: null })).status, 400);
    assert.deepEqual(await (await fetch(app.api)).json(), { scores: [] });
    const posted = await app.post(sample, origin);
    assert.equal(posted.status, 200);
    assert.equal(posted.headers.get("Access-Control-Allow-Origin"), origin);
    for (let i = 4; i < 30; i++) assert.equal((await app.post(sample)).status, 200);
    assert.equal((await app.post(sample)).status, 429);
    assert.equal((await fetch(app.api)).status, 200);
  } finally {
    await app.close();
  }
});

test("serve the Web export with WASM MIME type and keep the data file private", async t => {
  const web = tempDir(t);
  const db = join(tempDir(t), "scores.sqlite");
  writeFileSync(join(web, "index.html"), "Roguewood");
  writeFileSync(join(web, "index.wasm"), "sample");
  assert.throws(() => scoreServer({ web, db: join(web, "private.sqlite") }), /outside/);
  const app = await start({ web, db });
  try {
    assert.equal(await (await fetch(app.host)).text(), "Roguewood");
    const engine = await fetch(app.host + "/index.wasm", { headers: { "Accept-Encoding": "gzip" } });
    assert.equal(engine.headers.get("Content-Type"), "application/wasm");
    assert.equal(engine.headers.get("Content-Encoding"), "gzip");
    assert.equal(await engine.text(), "sample");
    const raw = await fetch(app.host + "/index.wasm", { headers: { "Accept-Encoding": "gzip;q=0, identity" } });
    assert.equal(raw.headers.get("Content-Encoding"), null);
    assert.equal(await raw.text(), "sample");
    if (process.platform !== "win32") {
      symlinkSync(db, join(web, "link"));
      assert.equal((await fetch(app.host + "/link")).status, 404);
    }
    assert.equal((await fetch(app.host + "/..%2fscores.sqlite")).status, 404);
    assert.equal((await app.post(sample)).status, 200);
  } finally {
    await app.close();
  }
});

test("Around The World ranks completed circuits separately, fewest throws first", async t => {
  const db = join(tempDir(t), "scores.sqlite");
  const perfect = "1234567890908070605040302010000";
  let app = await start({ db });
  const post = (trace, initials = "ABC", legacyThrows = 0) => fetch(app.api + "/world", {
    method: "POST", headers: {"Content-Type":"application/json"}, body: JSON.stringify({trace, initials, legacyThrows})
  });
  try {
    for (const bad of [perfect.slice(1), perfect + "0", perfect.slice(0,-1), perfect.slice(0,-1)+"90",
      perfect.replace("9080", "9A80"), perfect.replace("2010", "2310")]) {
      assert.equal((await post(bad)).status, 400);
    }
    assert.equal((await post(perfect,"!?!")).status,400);
    assert.equal((await post(perfect, "KKK")).status, 422);
    // A missed spare needs another leave. Missing the inner bull needs both strikes again.
    const recovered = perfect.replace("9080", "919080").slice(0, -1) + "300";
    const retry = await (await post(recovered)).json();
    assert.deepEqual(retry.scores, [{ initials: "ABC", throws: 35 }]);
    assert.equal((await post("23" + perfect)).status, 400); // A second roll cannot add pins.
    assert.equal((await post("23" + perfect, "ABC", 2)).status, 200); // Pre-update attempts.
    assert.equal((await post("23" + perfect, "ABC", -1)).status, 400);
    const split = await (await post(perfect.replace("78", "798"))).json();
    assert.deepEqual(split.scores[0], { initials: "ABC", throws: 32 });
    for (let i=12; i>=0; i--) assert.equal((await post("A".repeat(i)+perfect)).status,200);
    const saved = await (await post(perfect)).json();
    assert.equal(saved.rank,1);
    assert.deepEqual(saved.scores.map(row=>row.throws),Array.from({length:10},(_,i)=>31+i));
    assert.deepEqual(await (await fetch(app.api)).json(), { scores: [] });
    await app.close();
    app = await start({ db });
    assert.deepEqual((await (await fetch(app.api+"/world")).json()).scores, saved.scores);
  } finally { await app.close(); }
});
