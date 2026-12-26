// W20-17 (ported from Astra's branch): the shared boards, and the Web game beside them.
// Run with Node 22.13+ or 24; no packages. server/README.md has the setup.
import { gzipSync } from "node:zlib";
import { createServer } from "node:http";
import { createReadStream, lstatSync, mkdirSync, readFileSync, realpathSync, statSync } from "node:fs";
import { dirname, extname, resolve, sep } from "node:path";
import { DatabaseSync } from "node:sqlite";
import { parseArgs } from "node:util";
import { fileURLToPath, pathToFileURL } from "node:url";
import { runBook, signingKey } from "./runs.mjs";
import { blockedInitials, leagues, makeTourValidator, makeValidator, validateWorld } from "./scores.mjs";

const specs = leagues.map(id =>
  JSON.parse(readFileSync(new URL(`../content/leagues/${id}.json`, import.meta.url), "utf8")));
const validate = makeValidator(specs);
const validateTour = makeTourValidator(specs);

function leaderboard(filename) {
  const db = new DatabaseSync(filename);
  // `scores` and `world_scores` were the branch's tables, under older rules: a file that
  // has them keeps them, unread.
  db.exec(`
    PRAGMA busy_timeout = 3000;
    CREATE TABLE IF NOT EXISTS world_circuits (
      id INTEGER PRIMARY KEY, initials TEXT NOT NULL, throws INTEGER NOT NULL,
      UNIQUE(initials, throws)
    ) STRICT;
    CREATE TABLE IF NOT EXISTS league_scores (
      id INTEGER PRIMARY KEY, initials TEXT NOT NULL, score INTEGER NOT NULL,
      seed INTEGER NOT NULL, league TEXT NOT NULL, kit TEXT NOT NULL, pool TEXT NOT NULL, opens TEXT NOT NULL,
      version TEXT NOT NULL, build TEXT NOT NULL, matches INTEGER NOT NULL,
      UNIQUE(version, league, kit, seed, pool, opens, score)
    ) STRICT;
    CREATE TABLE IF NOT EXISTS endless_tours (
      id INTEGER PRIMARY KEY, initials TEXT NOT NULL, seed INTEGER NOT NULL, kit TEXT NOT NULL,
      leg INTEGER NOT NULL, half_points INTEGER NOT NULL,
      UNIQUE(seed, kit, leg, half_points)
    ) STRICT;
  `);
  const worldOrder = "ORDER BY throws ASC, id ASC LIMIT 10";
  const circuit = db.prepare(`SELECT initials, throws FROM world_circuits ${worldOrder}`);
  const addCircuit = db.prepare("INSERT OR IGNORE INTO world_circuits(initials, throws) VALUES (?, ?)");
  const trimCircuit = db.prepare(`DELETE FROM world_circuits WHERE id NOT IN (SELECT id FROM world_circuits ${worldOrder})`);
  // Owner, 2026-12-23: "Primarily by leg ... Leg ranking tiebreakers settled by points."
  const tourOrder = "ORDER BY leg DESC, half_points DESC, id ASC LIMIT 10";
  const tours = db.prepare(`SELECT initials, seed, kit, leg, half_points FROM endless_tours ${tourOrder}`);
  const addTour = db.prepare("INSERT INTO endless_tours(initials, seed, kit, leg, half_points) VALUES (?, ?, ?, ?, ?) ON CONFLICT DO NOTHING");
  const trimTours = db.prepare(`DELETE FROM endless_tours WHERE id NOT IN (SELECT id FROM endless_tours ${tourOrder})`);
  const order = "ORDER BY score DESC, id ASC LIMIT 10";
  const read = db.prepare(`SELECT initials, score, seed, league, kit, pool, opens, version, build, matches FROM league_scores ${order}`);
  const insert = db.prepare(`INSERT INTO league_scores(initials,score,seed,league,kit,pool,opens,version,build,matches)
    VALUES(?,?,?,?,?,?,?,?,?,?) ON CONFLICT DO NOTHING`);
  const prune = db.prepare(`DELETE FROM league_scores WHERE id NOT IN (SELECT id FROM league_scores ${order})`);
  return {
    db,
    name: "league",
    close: () => db.close(),
    validate,
    world: {
      name: "world",
      validate: validateWorld,
      list: () => ({ scores: circuit.all() }),
      post({ initials, throws }) {
        db.exec("BEGIN IMMEDIATE");
        try {
          addCircuit.run(initials, throws);
          trimCircuit.run();
          const scores = circuit.all();
          db.exec("COMMIT");
          return { scores, rank: scores.findIndex(r => r.initials === initials && r.throws === throws) + 1 };
        } catch (err) {
          db.exec("ROLLBACK");
          throw err;
        }
      },
    },
    endless: {
      name: "endless",
      validate: validateTour,
      list: () => ({ scores: tours.all() }),
      post({ initials, seed, kit, leg, half_points }) {
        db.exec("BEGIN IMMEDIATE");
        try {
          addTour.run(initials, seed, kit, leg, half_points);
          trimTours.run();
          const scores = tours.all();
          db.exec("COMMIT");
          return { scores, rank: scores.findIndex(r => r.seed === seed && r.kit === kit && r.leg === leg && r.half_points === half_points) + 1 };
        } catch (err) {
          db.exec("ROLLBACK");
          throw err;
        }
      },
    },
    list: () => ({ scores: read.all() }),
    post(entry) {
      // Ties favor the earlier entry. Re-sending with other initials or a new
      // build of the same ruleset cannot claim an extra place.
      db.exec("BEGIN IMMEDIATE");
      try {
        const { initials, score, seed, league, kit, pool, opens, version, build, matches } = entry;
        insert.run(initials, score, seed, league, kit, pool, opens, version, build, matches);
        prune.run();
        const scores = read.all();
        db.exec("COMMIT");
        const rank = scores.findIndex(row => row.seed === seed && row.score === score && row.league === league
          && row.kit === kit && row.version === version && row.pool === pool && row.opens === opens) + 1;
        return { scores, rank };
      } catch (error) {
        db.exec("ROLLBACK");
        throw error;
      }
    },
  };
}

function json(response, status, body) {
  response.writeHead(status, { "Content-Type": "application/json", "Cache-Control": "no-store" });
  response.end(JSON.stringify(body));
}

function error(response, status, message) {
  json(response, status, { error: message });
}

// One fixed one-minute window per peer, for posts and for tokens apart. No IP addresses on disk. Bound the
// table as well, even if the service is reached from many different peers.
function rateLimit(most) {
  const counts = new Map();
  let expires = 0;
  return peer => {
    const now = Date.now();
    if (now >= expires) {
      counts.clear();
      expires = now + 60_000;
    }
    if (!counts.has(peer) && counts.size >= 4096) return false;
    const count = (counts.get(peer) || 0) + 1;
    counts.set(peer, count);
    return count <= most;
  };
}

const maxBody = 16384; // a circuit's 8,000 throws and its token
async function scoresAPI(request, response, board, allowed, origin, runs) {
  const client = request.headers.origin;
  if (origin && client === origin) {
    response.setHeader("Access-Control-Allow-Origin", origin);
    response.setHeader("Vary", "Origin");
  } else if (client) {
    // A same-origin Web request, or a reverse proxy preserving the Host.
    if (client !== "http://" + request.headers.host && client !== "https://" + request.headers.host)
      return error(response, 403, "Origin not allowed");
  }
  if (request.method === "OPTIONS") {
    response.writeHead(204, { "Access-Control-Allow-Methods": "GET, POST", "Access-Control-Allow-Headers": "Content-Type" });
    return response.end();
  }
  if (request.method === "GET" && board.list) return json(response, 200, board.list());
  if (request.method !== "POST") {
    response.setHeader("Allow", board.list ? "GET, POST, OPTIONS" : "POST, OPTIONS");
    return error(response, 405, "Method not allowed");
  }
  if (!allowed(request.socket.remoteAddress)) {
    response.setHeader("Retry-After", "60");
    return error(response, 429, "Try again in a minute");
  }
  if (request.headers["content-type"]?.split(";")[0].trim().toLowerCase() !== "application/json")
    return error(response, 415, "Expected JSON");
  if (Number(request.headers["content-length"]) > maxBody) return error(response, 413, "Scorecard too large");
  const parts = [];
  let size = 0;
  for await (const part of request.iterator({ destroyOnReturn: false })) {
    size += part.length;
    if (size > maxBody) {
      response.setHeader("Connection", "close");
      return error(response, 413, "Scorecard too large");
    }
    parts.push(part);
  }
  let data;
  try { data = JSON.parse(Buffer.concat(parts).toString("utf8")); }
  catch { return error(response, 400, "Invalid JSON"); }
  if (data === null || typeof data !== "object") return error(response, 400, "Invalid JSON");
  if (!board.validate) { // a token to begin or renew
    const client = { agent: request.headers["user-agent"], peer: request.socket.remoteAddress };
    const { status, body } = "token" in data ? runs.renew(data, client) : runs.begin(data, client);
    return json(response, status, body);
  }
  const { token, ...card } = data;
  const entry = board.validate(card);
  if (!entry) return error(response, 400, "Invalid scorecard");
  if (blockedInitials.has(entry.initials)) return error(response, 422, "Choose different initials");
  const { run, status, body } = runs.claim(board.name, card, token);
  if (!run) return json(response, status, body);
  const answer = board.post(entry);
  runs.close(run, card, entry);
  json(response, 200, answer);
}

const types = {
  ".html": "text/html; charset=utf-8", ".js": "text/javascript", ".json": "application/json",
  ".wasm": "application/wasm", ".png": "image/png", ".ogg": "audio/ogg", ".webp": "image/webp",
};

// The engine is the largest compressible asset. Keep one gzip copy in RAM
// per server, so a new browser never has to pay for another compression pass.
function compressedEngine(root) {
  if (!root) return null;
  const file = resolve(root, "index.wasm");
  const stat = lstatSync(file, { throwIfNoEntry: false });
  if (!stat?.isFile()) return null;
  return { file, mtime: stat.mtimeMs, size: stat.size, bytes: gzipSync(readFileSync(file)) };
}

function staticFile(request, response, root, path, engine) {
  if (!root || !["GET", "HEAD"].includes(request.method)) return error(response, 404, "Not found");
  try {
    const name = path === "/" ? "index.html" : decodeURIComponent(path.slice(1));
    if (name.split(/[\\/]/).some(part => part.startsWith("."))) throw new Error();
    const file = realpathSync(resolve(root, name));
    if (!file.startsWith(root + sep)) throw new Error();
    const stat = statSync(file);
    if (!stat.isFile()) throw new Error();
    let encoded;
    if (file === engine?.file && stat.size === engine.size && stat.mtimeMs === engine.mtime) {
      response.setHeader("Vary", "Accept-Encoding");
      const accepts = (request.headers["accept-encoding"] || "").split(",");
      if (accepts.some(value => /^\s*gzip\s*(?:;\s*q=([01](?:\.\d+)?))?\s*$/i.test(value)
          && !/;\s*q=0(?:\.0*)?\s*$/.test(value))) {
        encoded = engine.bytes;
        response.setHeader("Content-Encoding", "gzip");
      }
    }
    response.setHeader("Content-Length", encoded?.length ?? stat.size);
    response.setHeader("Content-Type", types[extname(file)] || "application/octet-stream");
    response.setHeader("Cache-Control", "no-cache");
    if (request.method === "HEAD") return response.end();
    if (encoded) return response.end(encoded);
    createReadStream(file).on("error", () => response.destroy()).pipe(response);
  } catch {
    error(response, 404, "Not found");
  }
}

// `testing`: a private server for the tests, whose browser is driven by a program and whose
// game runs faster than a player can. Never on a public board.
export function scoreServer({ web, db, origin, testing = false, now }) {
  const root = web && realpathSync(web);
  if (root && !statSync(resolve(root, "index.html")).isFile()) throw new Error("Missing game export");
  if (origin && (!/^https?:\/\//.test(origin) || new URL(origin).origin !== origin))
    throw new Error("Use an exact HTTP(S) origin without a path");
  const file = resolve(db);
  mkdirSync(dirname(file), { recursive: true, mode: 0o700 });
  if (root && (realpathSync(dirname(file)) + sep).startsWith(root + sep)) throw new Error("Store the database outside the Web root");
  const existing = lstatSync(file, { throwIfNoEntry: false });
  if (existing && !existing.isFile()) throw new Error("Use a regular database file");
  const engine = compressedEngine(root);
  const board = leaderboard(file);
  const runs = runBook({ db: board.db, key: signingKey(file), testing, now,
    boards: { league: validate, world: validateWorld, endless: validateTour } });
  const posts = rateLimit(30);
  const tokens = rateLimit(240);
  const server = createServer({ requestTimeout: 15_000, headersTimeout: 10_000 }, async (req, res) => {
    res.setHeader("X-Content-Type-Options", "nosniff");
    const path = req.url.split("?")[0];
    const asked = { "/api/scores": board, "/api/scores/world": board.world, "/api/scores/endless": board.endless, "/api/scores/run": {} }[path];
    if (!asked) return staticFile(req, res, root, path, engine);
    try { await scoresAPI(req, res, asked, asked.validate ? posts : tokens, origin, runs); }
    catch { error(res, 503, "Scores temporarily unavailable"); }
  });
  server.on("close", board.close);
  return server;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const { values } = parseArgs({ options: {
    host: { type: "string", default: "127.0.0.1" }, port: { type: "string", default: "8080" },
    web: { type: "string" }, db: { type: "string", default: fileURLToPath(new URL("../data/scores.sqlite", import.meta.url)) },
    origin: { type: "string" }, "api-only": { type: "boolean" }, testing: { type: "boolean" },
  } });
  if (!values.db || (values.web && values["api-only"]) || !/^\d+$/.test(values.port))
    throw new Error("Usage: node server/serve.mjs [--db FILE] [--web DIR | --api-only] [--host HOST] [--port PORT] [--origin URL] [--testing]");
  const web = values["api-only"] ? null : values.web || fileURLToPath(new URL("../build/web", import.meta.url));
  const server = scoreServer({ ...values, web });
  server.listen(Number(values.port), values.host, () => {
    const { address, port } = server.address();
    console.log(`http://${address.includes(":") ? "[" + address + "]" : address}:${port}`);
  });
}
