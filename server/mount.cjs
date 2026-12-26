// TOP10-HOST: the boards for a host that already serves the game from a Node app, such as
// the production host's server.cjs. In that app, before its static files:
//
//   app.use(require("./server/mount.cjs"));
//
// It answers /api/scores, and world, endless and run under it, at the app's own
// address and passes every other request on. Works before or after a JSON body parser. The
// scores are kept in ~/.local/share/roguewood/scores.sqlite, or the file ROGUEWOOD_SCORES_DB
// names, and the key that signs run tokens beside them (runs.mjs).
const { homedir } = require("node:os");
const { join } = require("node:path");
const { Readable } = require("node:stream");

const paths = ["/api/scores", "/api/scores/world", "/api/scores/endless", "/api/scores/run"];
const file = process.env.ROGUEWOOD_SCORES_DB || join(homedir(), ".local", "share", "roguewood", "scores.sqlite");

// A failure here (an old Node, a folder it cannot write) must not take the host down with it:
// the boards answer 503, the game plays on, and the log says why.
const ready = import("./serve.mjs").then(({ scoreServer }) => {
  const server = scoreServer({ db: file });
  console.log(`Roguewood Top 10: scores in ${file}`);
  return server;
}).catch(error => {
  console.error(`Roguewood Top 10 is not available (it needs Node 22.13 or newer; this is ${process.version}): ${error.message}`);
  return null;
});

// The request as the score server reads it. A body that the host has parsed is written out
// again, and the player's own address (Express's req.ip) stands in for the proxy's, so that
// the limit on posts is each player's.
function replay(request, url) {
  const body = request.body === undefined ? request : [Buffer.from(JSON.stringify(request.body))];
  return Object.defineProperties(Readable.from(body), {
    method: { value: request.method },
    url: { value: url },
    headers: { value: request.headers },
    socket: { value: { remoteAddress: request.ip || request.socket.remoteAddress } },
  });
}

module.exports = async function topTen(request, response, next) {
  const path = request.url.split("?")[0];
  if (!paths.includes(path)) return next();
  const server = await ready;
  try {
    if (server) return server.emit("request", replay(request, path), response);
  } catch (error) {
    return next(error); // never a rejection nobody handles, which would stop the host
  }
  response.writeHead(503, { "Content-Type": "application/json", "Cache-Control": "no-store" });
  response.end('{"error":"Scores temporarily unavailable"}');
};
