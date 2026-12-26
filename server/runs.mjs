// W21-6: signed run tokens (owner, 2026-12-24), so that a score needs a run behind it.
//
// The threat: a script that posts a scorecard nobody bowled. The defence is the usual one for
// a client that cannot be trusted: the server issues a short-lived signed token when a run
// starts, keeps the run's record itself, and takes a score only with that run's own token.
//
//   begin   the run's League, kit and seed, and the device  -> a first token
//   renew   the last token and how far the run has come     -> the next one
//   claim   a finished run's score and its live token       -> the board
//
// A token is a JWT (HS256) that lasts two minutes, whatever the player does. One that has
// expired can only be exchanged for the next, by the run it belongs to, and only while it is
// the newest that run holds. Anyone can read a token's contents, so nothing in one is secret.
// The figures still come from the player's device: this makes a false score slow and
// laborious, not impossible.
import { createHash, createHmac, randomBytes, timingSafeEqual } from "node:crypto";
import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { flagsOf, refusalOf, sameDevice, validDevice } from "./devices.mjs";

export const lifetime = 120; // seconds; owner: "regardless of if the game is paused"
// The fastest frame the game can play took 5.65 s (a full-power strike, every pause tapped
// through). Less than this a frame, or a throw Around The World, was not bowled.
export const leastSeconds = { league: 4, endless: 4, world: 3 };
const slack = 30; // seconds a first request may have taken to arrive
const keepDays = 90; // a run can be put down and picked up again
const keepRuns = 20_000;
const startsAnHour = 40; // from one address, before its runs are flagged

const encode = data => Buffer.from(data).toString("base64url");
const header = encode(JSON.stringify({ alg: "HS256", typ: "roguewood-run+jwt" }));

// The signing key: ROGUEWOOD_TOKEN_KEY, or a file beside the scores, made on the first start.
// It is never in the repository or the game. A new key only ends the tokens now in use.
export function signingKey(database, given = process.env.ROGUEWOOD_TOKEN_KEY) {
  if (given) {
    if (given.length < 32) throw new Error("ROGUEWOOD_TOKEN_KEY needs 32 characters or more");
    return given;
  }
  const file = join(dirname(database), "token.key");
  try { writeFileSync(file, randomBytes(32).toString("hex"), { flag: "wx", mode: 0o600 }); }
  catch (error) { if (error.code !== "EEXIST") throw error; }
  const key = readFileSync(file, "utf8").trim();
  if (key.length < 32) throw new Error(`${file} is not a signing key`);
  return key;
}

export function runBook({ db, key, boards, testing = false, now = Date.now }) {
  db.exec(`
    CREATE TABLE IF NOT EXISTS runs (
      id TEXT PRIMARY KEY, board TEXT NOT NULL, start TEXT NOT NULL, serial INTEGER NOT NULL, token TEXT NOT NULL, prior TEXT NOT NULL,
      progress TEXT NOT NULL, begun INTEGER NOT NULL, seen INTEGER NOT NULL, device TEXT NOT NULL,
      flags TEXT NOT NULL, card TEXT, posted TEXT
    ) STRICT;
    CREATE INDEX IF NOT EXISTS runs_seen ON runs(seen);
  `);
  const find = db.prepare("SELECT * FROM runs WHERE id = ?");
  const add = db.prepare("INSERT INTO runs(id, board, start, serial, token, prior, progress, begun, seen, device, flags) VALUES (?, ?, ?, 1, ?, '', ?, ?, ?, ?, ?)");
  const turn = db.prepare("UPDATE runs SET serial = ?, token = ?, prior = ?, progress = ?, seen = ?, flags = ? WHERE id = ?");
  const mark = db.prepare("UPDATE runs SET flags = ? WHERE id = ?");
  const finish = db.prepare("UPDATE runs SET progress = ?, card = ?, posted = ?, seen = ? WHERE id = ?");
  const forget = db.prepare("DELETE FROM runs WHERE seen < ?");
  const crowd = db.prepare(`DELETE FROM runs WHERE id IN (SELECT id FROM runs ORDER BY seen DESC LIMIT -1 OFFSET ${keepRuns})`);
  const starts = new Map();
  let hour = 0;

  const sign = text => createHmac("sha256", key).update(text).digest("base64url");
  const seconds = () => Math.floor(now() / 1000);

  function issue(id, board, serial, start, device) {
    const jti = randomBytes(12).toString("base64url");
    const claims = { jti, run: id, n: serial, board, ...start, ua: device.ua, screen: device.screen, iat: seconds(), exp: seconds() + lifetime };
    const text = header + "." + encode(JSON.stringify(claims));
    return { jti, token: text + "." + sign(text) };
  }

  // The claims of a token this server signed, expired or not, else null. The header must be
  // the one this server writes, so a token cannot choose how it is checked.
  function read(token) {
    if (typeof token !== "string" || token.length > 4096) return null;
    const [head, body, mac, ...rest] = token.split(".");
    if (rest.length || head !== header || !body || !mac) return null;
    const [given, wanted] = [mac, sign(head + "." + body)].map(text => createHash("sha256").update(text).digest());
    if (!timingSafeEqual(given, wanted)) return null;
    return JSON.parse(Buffer.from(body, "base64url").toString("utf8"));
  }

  const flagged = (run, more) => JSON.stringify([...new Set([...JSON.parse(run.flags), ...more])]);
  const refuse = (status, error) => ({ status, body: { error } });

  // One start too many from an address says little by itself, so it is only flagged. Counted
  // in memory: no address is kept. This machine's own is a proxy that does not say whose
  // request it brings.
  function crowded(peer) {
    if (/^(?:::1$|(?:::ffff:)?127\.)/.test(peer)) return false;
    if (now() - hour >= 3_600_000 || starts.size >= 4096) {
      starts.clear();
      hour = now();
    }
    starts.set(peer, (starts.get(peer) || 0) + 1);
    return starts.get(peer) > startsAnHour;
  }

  // Whether a run could have come from what is on record to `next` by now.
  function reachable(run, next) {
    return boards[run.board].follows(JSON.parse(run.progress), next.at)
      && (testing || next.least * leastSeconds[run.board] <= (now() - run.begun) / 1000 + slack);
  }

  return {
    begin({ board, start, device }, { agent, peer }) {
      const rules = Object.hasOwn(boards, board) ? boards[board] : null;
      if (!rules?.start(start) || !validDevice(device)) return refuse(400, "Invalid run");
      if (!testing && refusalOf(device)) return refuse(403, "This device cannot play for the board");
      const id = randomBytes(16).toString("base64url");
      const facts = rules.startOf(start);
      const { jti, token } = issue(id, board, 1, facts, device);
      const flags = [...flagsOf(device, agent), ...(crowded(peer) ? ["Many runs from one address"] : [])];
      forget.run(now() - keepDays * 86_400_000);
      crowd.run();
      add.run(id, board, JSON.stringify(facts), jti, JSON.stringify(rules.begun), now(), now(), JSON.stringify(device), JSON.stringify(flags));
      return { status: 200, body: { token } };
    },

    // The newest token buys the next. The one before it buys a fresh copy of the newest, as
    // long as nobody has used that: its answer may have been lost on the way to the player.
    // Any older token, or a second copy, has been used already.
    renew({ token, progress, device }, { agent }) {
      const claims = read(token);
      const run = claims && find.get(claims.run);
      if (!run) return refuse(401, "Unknown run");
      const next = boards[run.board].progress(progress, JSON.parse(run.start));
      if (!next || !validDevice(device)) return refuse(400, "Invalid progress");
      if (!testing && refusalOf(device)) return refuse(403, "This device cannot play for the board");
      const newest = claims.n === run.serial && claims.jti === run.token;
      if (!newest && claims.jti !== run.prior) {
        mark.run(flagged(run, ["A used token came back"]), run.id);
        return refuse(409, "This token has been used");
      }
      if (!run.card && !reachable(run, next)) {
        mark.run(flagged(run, ["Progress that could not be"]), run.id);
        return refuse(409, "This is not how the run went");
      }
      const serial = newest ? run.serial + 1 : run.serial;
      const { jti, token: fresh } = issue(run.id, run.board, serial, JSON.parse(run.start), device);
      const flags = [...flagsOf(device, agent), ...(sameDevice(JSON.parse(run.device), device) ? [] : ["The device changed during the run"])];
      turn.run(serial, jti, newest ? run.token : run.prior, run.card ? run.progress : JSON.stringify(next.at), now(), flagged(run, flags), run.id);
      return { status: 200, body: { token: fresh } };
    },

    // Whether a finished run's `card` may go on `board` with this token: {run}, or a refusal.
    // A card sent again after its answer was lost is the same card, and may.
    claim(board, card, token) {
      const claims = read(token);
      const run = claims && find.get(claims.run);
      if (!run || run.board !== board) return refuse(401, "Unknown run");
      if (claims.exp <= seconds() || claims.n !== run.serial || claims.jti !== run.token) return refuse(401, "Renew the token");
      const rules = boards[board];
      const facts = JSON.stringify(rules.startOf(card));
      const { at, least } = rules.progress(rules.progressOf(card), rules.startOf(card));
      if (facts !== run.start || (run.card ? run.card !== JSON.stringify(at) : !reachable(run, { at, least }))) {
        mark.run(flagged(run, ["A score from another run"]), run.id);
        return refuse(409, "This is not how the run went");
      }
      return { run };
    },

    // The board has the score: the run is over, and its token is good for nothing else.
    close(run, card, row) {
      if (run.card) return; // sent again: the first one stands
      const at = JSON.stringify(boards[run.board].progressOf(card));
      finish.run(at, at, JSON.stringify(row), now(), run.id);
    },
  };
}
