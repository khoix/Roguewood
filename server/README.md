# The Top 10 server

One Node process and one SQLite file hold Roguewood's three shared boards (owner's D12, W20-17; the Tour's, TOP10-TOUR):

- **League Runs** (`/api/scores`): the ten best runs across every League. Each row is a run code, so another player can start from the same cards and shops.
- **Endless Tour** (`/api/scores/endless`): the ten furthest Tours, by the leg reached, then by Tour Points.
- **Around The World** (`/api/scores/world`): the ten circuits with the fewest throws.

The game asks for a board when a player opens it or finishes a run that could be posted, and sends a score only when they press Post. While such a run is played it tells the server how far it has come, about once a minute (Run tokens, below). It never sends a save file.

## Run it

Use **Node 24 LTS** (22.13 is the oldest that works). There is nothing to install: the server uses only Node's own modules.

The game asks beside its own page: a game at `/roguewood/` asks at `/roguewood/api/scores`.

**A host whose own Node app serves the game** (the production host): add the boards to that app, before its static files. There is no second process and no port; an Express app needs one line:

```js
app.use(require("./server/mount.cjs"));
```

The scores are then in `~/.local/share/roguewood/scores.sqlite`, or in the file that `ROGUEWOOD_SCORES_DB` names. The key that signs run tokens is made beside them on the first start. If the boards cannot load, the log says why and the game plays on. Restart the app when the game is updated.

**A host that serves the game's files some other way:** run the boards alone, and pass `api/scores` in the game's folder, and everything under it, on to them as `/api/scores`.

```sh
node server/serve.mjs --api-only --port 8080 --db /srv/roguewood/data/scores.sqlite
```

For example, in nginx, for a game at the root of its site:

```nginx
location /api/scores {
    proxy_pass http://127.0.0.1:8080;
    proxy_set_header Host $host;
}
```

**A host of its own:** put the finished Web export in `build/web/` (`python3 tools/qa.py web`, or CI's `web-build` artifact) and run `node server/serve.mjs`. It serves the game and the boards at <http://127.0.0.1:8080/>. Put HTTPS in front of it for a public site.

| Option | What it sets | Default |
|---|---|---|
| `--db FILE` | the score file; it and its folder are made on the first start | `data/scores.sqlite` |
| `--port`, `--host` | where it listens | `8080` on `127.0.0.1` |
| `--api-only` | the boards alone, without the game | off |
| `--web DIR` | the export to serve | `build/web` |
| `--origin URL` | a page on another address that may use the boards, e.g. `https://game.example` | none |
| `--testing` | for the tests' private servers only: takes runs from automated browsers and at any speed | off |

**What it needs from the repository**, all from the same revision as the game it serves: `server/serve.mjs`, `server/scores.mjs`, `server/runs.mjs`, `server/devices.mjs`, `server/mount.cjs` (for a host's own app), `server/review.mjs` (for you) and `content/leagues/{house,neon,salvage,royal,spectral,foundry,nature}.json`. Update them and restart it when the game is updated: a League's new targets are refused until then.

## Keep in mind

- **The score file must outlive a deployment.** Keep it outside the export and the checkout. Stop the server before copying it for a backup.
- **`token.key`,** in the same folder, signs the run tokens. Keep it to yourself: whoever has it can make tokens. It is never in the repository or the game. Delete it and restart for a new one: runs then under way can no longer post. `ROGUEWOOD_TOKEN_KEY` (32 characters or more) is used instead when it is set.
- **The proxy** must forward the `Host` header (a post from the game's own page is recognised by it) and must not cache `/api/scores`.
- **Thirty posts and 240 token requests a minute** are allowed for each address that connects, refused ones included. Behind a proxy every player shares that allowance, so limit each player at the proxy too if the game gets busy.
- **GitHub Pages cannot run it.** The game there keeps a Top 10 of its own on each device and never asks for a board; the same goes for itch.io. Any other page can name a server in `window.rwScoresURL` before the game starts (with `--origin` here). A native build takes `-- --score-url=http://127.0.0.1:8080/api/scores`.
- **While it is down,** a run that began with it saves its score on the player's device, and the game sends it when the server is back. A score that arrives twice is one score.
- **A run it never heard of,** such as one begun while it was down, is kept on the player's device.
- **Without it** the game plays as before: a run's score is kept on the player's device, Top 10 shows those and says that the shared board is out of reach, and Try Seed still works.

## Run tokens

Without them, a script could post a scorecard nobody bowled (W21-6). With them, a score needs a run behind it:

1. **A run begins:** `POST /api/scores/run` with `{"board":"league","start":{…},"device":{…}}`. `start` is a League run's `version`, `league`, `kit`, `seed`, `pool`, `opens` and `build`, a Tour's `seed` and `kit`, or `{}` for a circuit. The server opens a record and answers `{"token":"…"}`.
2. **It is played:** `{"token":"…","progress":{…},"device":{…}}` buys the next token. `progress` is the `matches`, the `trace`, or the Tour's `leg`, `half_points` and `routes` so far. The server refuses progress that contradicts what it was told before, or that came faster than anyone can bowl.
3. **It is posted:** the score carries the run's newest token as `token`, and must be the run that was begun.

A token is a signed JWT (HS256) that lasts **two minutes**, whether or not the game is paused. An expired one does nothing but buy the next, for its own run, once. The one before the newest buys a fresh copy of the newest, in case an answer was lost; anything older is refused and flagged. Anyone can read a token's contents, so nothing secret is in one.

| Answer | What it means |
|---|---|
| 400 | not a request the game makes |
| 401 | no such run, or a token that must be renewed first |
| 403 | this device cannot play the game |
| 409 | a used token, or not how the run went |
| 422 | other initials, please |
| 429 | too many requests; try again in a minute |

**The device** is `{"ua":"…","screen":[390,844],"touch":5,"driven":false}`: the browser's user agent, the screen, touch points and whether a program drives it. The server refuses what could not play: an automated browser, one too old to start the game (before Chrome 91, Firefox 89 or Safari 16.4), no screen, or one under 240 by 400. It only flags what is odd.

**What this does not do:** the figures still come from the player's device. It makes a false score slow and laborious, not impossible.

## Read the flags, and take a score off

A flagged score shows on the board like any other. On the host, in the game's folder:

```sh
node server/review.mjs                # posted scores with something odd about them
node server/review.mjs --all          # every posted score with a run on record
node server/review.mjs --remove ID    # takes that run's score off its board
```

`--db FILE` names the score file when it is not the default. The server can stay up. The flags are: a used token that came back, progress or a score that does not fit the run, a device that changed, signs of an emulator, a phone with no touch or a desktop's screen, a browser that names no version or is not the one that sent the request, and more than 40 runs an hour from one address.

A row from before run tokens has no run on record. Take it off with the server stopped, by its initials and its score (or throws, in `world_circuits`; or leg, in `endless_tours`):

```sh
node -e '
const { DatabaseSync } = require("node:sqlite");
const db = new DatabaseSync("/srv/roguewood/data/scores.sqlite");
console.log(db.prepare("DELETE FROM league_scores WHERE initials = ? AND score = ?").run("ABC", 199).changes, "removed");
'
```

## What it accepts

Every score also carries its run's `token`.

- **A League run:** `POST` with exactly these fields and the token:

  ```json
  {"version":"RW2","league":"neon","kit":"kit.neon","seed":123,"pool":"0","opens":"7","build":"native","initials":"ABC","score":199,"matches":[[199,200,2]]}
  ```

  The run must be over. Each match gives its points, target and frames; they must follow the League's schedule (High Stakes' target too, at the features that offer it) and add up to the score.
- **A circuit:** `{"initials":"ABC","trace":"…"}`, the pins left standing after each throw (`A` for ten). The server replays it by the game's rules and counts the throws itself.
- **A Tour:** `{"initials":"ABC","seed":77,"kit":"kit.neon","leg":3,"half_points":18,"routes":[2,1,0]}`: the leg it ended on, its Tour Points in halves, and how many legs took Safe Lane, High Stakes and the Gauntlet. The routes must add up to the leg, and the points must be ones those routes can pay.
- **Initials** are three letters. A short list is refused on every board (`blockedInitials` in `scores.mjs`), and the player is asked for others.
- **Scores are self-reported.** The checks refuse what no run could have scored, or not in that time.
- Only the ten best rows are kept, and the earlier of two equal scores stays ahead. The same start with the same score takes one place, whoever posts it.
- **What is stored:** the rows, and for each run its start, progress, device (user agent, screen, touch points), flags and posted score, for 90 days after it was last played (the newest 20,000 runs). No address and no save is stored.

## Tests

`node --test server/scores.test.mjs server/runs.test.mjs` checks the ranking, the rules, the origins, the file, and the tokens against made-up scores. `python3 tools/qa.py scores` adds JTOP10, the whole feature in the real game against a private server. `python3 tools/qa.py web` plays it in a browser (JW02). CI runs all three; none of them reaches a public board.
