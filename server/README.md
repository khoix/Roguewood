# The Top 10 server

One Node process and one SQLite file hold Roguewood's three shared boards (owner's D12, W20-17; the Tour's, TOP10-TOUR):

- **League Runs** (`/api/scores`): the ten best runs across every League. Each row is a run code, so another player can start from the same cards and shops.
- **Endless Tour** (`/api/scores/endless`): the ten furthest Tours, by the leg reached, then by Tour Points.
- **Around The World** (`/api/scores/world`): the ten circuits with the fewest throws.

The game asks for a board when a player opens it or finishes a run that could be posted, and sends a score only when they press Post. It never sends a save file.

## Run it

Use **Node 24 LTS** (22.13 is the oldest that works). There is nothing to install: the server uses only Node's own modules.

The game asks beside its own page: a game at `/roguewood/` asks at `/roguewood/api/scores`.

**A host whose own Node app serves the game** (the production host): add the boards to that app, before its static files. There is no second process and no port; an Express app needs one line:

```js
app.use(require("./server/mount.cjs"));
```

The scores are then in `~/.local/share/roguewood/scores.sqlite`, or in the file that `ROGUEWOOD_SCORES_DB` names. If the boards cannot load, the log says why and the game plays on. Restart the app when the game is updated.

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

**What it needs from the repository**, all from the same revision as the game it serves: `server/serve.mjs`, `server/scores.mjs`, `server/mount.cjs` (for a host's own app) and `content/leagues/{house,neon,salvage,royal,spectral,foundry,nature}.json`. Update them and restart it when the game is updated: a League's new targets are refused until then.

## Keep in mind

- **The score file must outlive a deployment.** Keep it outside the export and the checkout. Stop the server before copying it for a backup.
- **The proxy** must forward the `Host` header (a post from the game's own page is recognised by it) and must not cache `/api/scores`.
- **Thirty posts a minute** are allowed for each address that connects, refused ones included. Behind a proxy every player shares that allowance, so limit each player at the proxy too if the game gets busy.
- **GitHub Pages cannot run it.** The game there keeps a Top 10 of its own on each device and never asks for a board; the same goes for itch.io. Any other page can name a server in `window.rwScoresURL` before the game starts (with `--origin` here). A native build takes `-- --score-url=http://127.0.0.1:8080/api/scores`.
- **Without it** the game plays as before: a run's score is kept on the player's device, Top 10 shows those and says that the shared board is out of reach, and Try Seed still works.

## What it accepts

- **A League run:** `POST` with exactly these fields:

  ```json
  {"version":"RW2","league":"neon","kit":"kit.neon","seed":123,"pool":"0","opens":"7","build":"native","initials":"ABC","score":199,"matches":[[199,200,2]]}
  ```

  The run must be over. Each match gives its points, target and frames; they must follow the League's schedule (High Stakes' target too, at the features that offer it) and add up to the score.
- **A circuit:** `{"initials":"ABC","trace":"…"}`, the pins left standing after each throw (`A` for ten). The server replays it by the game's rules and counts the throws itself.
- **A Tour:** `{"initials":"ABC","seed":77,"kit":"kit.neon","leg":3,"half_points":18,"routes":[2,1,0]}`: the leg it ended on, its Tour Points in halves, and how many legs took Safe Lane, High Stakes and the Gauntlet. The routes must add up to the leg, and the points must be ones those routes can pay.
- **Initials** are three letters. A short list is refused on every board (`blockedInitials` in `scores.mjs`), and the player is asked for others.
- **Scores are self-reported.** The checks refuse what no run could have scored. They cannot show that someone threw the balls.
- Only the ten best rows are kept, and the earlier of two equal scores stays ahead. The same start with the same score takes one place, whoever posts it. No address or save is stored.

## Take a row off a board

Stop the server, then, with the row's initials and its score (or throws, in `world_circuits`; or leg, in `endless_tours`):

```sh
node -e '
const { DatabaseSync } = require("node:sqlite");
const db = new DatabaseSync("/srv/roguewood/data/scores.sqlite");
console.log(db.prepare("DELETE FROM league_scores WHERE initials = ? AND score = ?").run("ABC", 199).changes, "removed");
'
```

## Tests

`node --test server/scores.test.mjs` checks the ranking, the rules, the origins and the file. `python3 tools/qa.py scores` adds JTOP10, the whole feature in the real game against a private server. `python3 tools/qa.py web` plays it in a browser (JW02). CI runs all three; none of them reaches a public board.
