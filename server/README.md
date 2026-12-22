# Roguewood Top 10

The game server keeps one SQLite file. Browsers read the same ten scores from
`GET /api/scores`. The game only submits a score when the player chooses to post
from League results. Each entry includes a seed, League, starting kit, shop
unlock set, rules version and build so another player can try that start.

## Run the game and board

Use Node 24 LTS. The server uses built-in modules and requires no install.
Place the post-processed Web export in `build/web/` (the CI `web-build` artifact,
or a local `python3 tools/qa.py web` build). Run from the package root.

```sh
node server/serve.mjs
```

Open <http://127.0.0.1:8080/>. When serving the game, the server compresses the
WebAssembly engine once at startup and serves that copy to gzip clients.
The first launch creates `data/scores.sqlite`.
Restarting with that file restores the board. Leave the file outside the Web
export and keep the same writable directory across releases. SQLite may create
a temporary journal there while writing. Stop the server before copying a
backup, or use SQLite's online backup command. A fresh file starts an empty board.

For a public site, run one service behind an HTTPS reverse proxy on the same
game origin. Forward the Host header, do not cache `/api/scores`, and put the
database on persistent local storage. For example, with a writable volume at
`/srv/roguewood/data` and the game export in the default location, run

```sh
node server/serve.mjs --db /srv/roguewood/data/scores.sqlite --port 8080
```

The runtime package contains `server/serve.mjs`, `server/scores.mjs`,
`content/leagues/{house,neon,salvage,royal,spectral}.json` from the same game
revision, and `build/web/`. Use `--web DIR` to change the export path and
`--host ADDRESS` to change the loopback bind address.

## Existing game hosts

If another server already serves the game, pass `--api-only` and proxy
`/api/scores` to this process. No client configuration is needed on the same
origin. A static file service such as GitHub Pages cannot accept new scores
by itself. On `*.github.io` the client skips score requests by default. Copy code
and Try seed still work. To use a separate service, set `window.rwScoresURL` to its full HTTPS
endpoint before the game starts and pass the exact page origin, for example
`--origin https://game.example`, to the server. Native clients can use
`-- --score-url=http://127.0.0.1:8080/api/scores` after the Godot arguments.

## What the board stores and checks

- `POST /api/scores` accepts up to 8 KiB of JSON. A valid example for a player
  who lost the opening match in two frames follows.

  ```json
  {"version":"RW1","build":"native","league":"neon","kit":"kit.neon","pool":"0000000000","seed":123,"initials":"ABC","score":199,"matches":[[199,200,2]]}
  ```

- The server checks the public fields, sums each match's points, checks the
  target and frame count against the League schedule, and rejects unfinished
  runs. It accepts both Division 3 routes. The response contains `scores` plus
  the submitted `rank`, with zero for a score outside the Top 10.
- Both boards apply the short `blockedInitials` list in `server/serve.mjs` to
  new posts. HTTP 422 asks the player to choose different initials. Rejection
  leaves the existing rankings and the player's result intact.
- Only the ten highest rows persist. The earliest submission wins ties. The
  same score on the same version, League, kit, seed and unlock set claims one
  place even if the initials or build change. The file stores the match count
  in place of the full match list. It contains no player saves or IP addresses.
- Scores are self-reported. Validation cannot prove that someone played the
  throws. Treat the board as a community challenge. The process limits each
  connecting address to 30 submissions per minute, including failed attempts.
  Behind a proxy this allowance is shared by clients of that proxy. Use
  appropriate per-client rate limits at the proxy as well.

Run `node --test server/*.test.mjs` from the repository to check ranking,
persistence, validation, origin handling and Web file isolation with throwaway
score files.

For the complete native journey, use `python3 tools/qa.py scores`. To test the
Web UI after a Web export, run `node tests/web/scores_journey.mjs` with Playwright
installed as for JW01. The tests run locally and use throwaway databases.

## Around The World

Serve the updated Web export and restart the Node process with the same database.
Forward `/api/scores/world` through any proxy with the same origin, rate limits
and no caching as `/api/scores`. The server creates a separate table in the
existing SQLite file. Local play, resume and personal bests work offline.

GET returns the ten lowest throw counts with initials. Earlier posts win ties.
POST accepts three uppercase letters or digits in `initials` and a `trace` of
31 to 8,000 throws within the 8 KiB body limit. Each character records pins
standing after a roll, with A for ten. On targets 1–9 a first count above the target carries into a second roll. For migrated saves, `legacyThrows` specifies how many initial throws used the one-roll leave rules. The server checks the full sequence
against the fixed targets, derives the count and stores only initials and throws.
The same initials and count take one spot. Rank zero means outside the Top 10.
These scores are self-reported. The server does not simulate the shots.
