# The Top 10 server

One Node process and one SQLite file hold Roguewood's two shared boards (owner's D12, W20-17):

- **League Runs** (`/api/scores`): the ten best runs across every League. Each row is a run code, so another player can start from the same cards and shops.
- **Around The World** (`/api/scores/world`): the ten circuits with the fewest throws.

On the Web the game asks for them under `/roguewood-scores` on its own site (`/roguewood-scores/api/scores`, and `/world` after it). This server answers at both addresses.

The game asks for a board only when a player opens it, and sends a score only when they press Post. It never sends a save file.

## Run it

Use **Node 24 LTS** (22.13 is the oldest that works). There is nothing to install: the server uses only Node's own modules.

**A host that already serves the game** (the production host): run the boards alone, and pass `/roguewood-scores/api/scores` and everything under it on to them. A host that mounts Node apps under their own prefix can load `scoreServer` from `serve.mjs` in an app at `/roguewood-scores` instead.

```sh
node server/serve.mjs --api-only --port 8080 --db /srv/roguewood/data/scores.sqlite
```

For example, in nginx:

```nginx
location /roguewood-scores/api/scores {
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

**What it needs from the repository**, all from the same revision as the game it serves: `server/serve.mjs`, `server/scores.mjs` and `content/leagues/{house,neon,salvage,royal,spectral,foundry}.json`. Update them and restart it when the game is updated: a League's new targets are refused until then.

## Keep in mind

- **The score file must outlive a deployment.** Keep it outside the export and the checkout. Stop the server before copying it for a backup.
- **The proxy** must forward the `Host` header (a post from the game's own page is recognised by it) and must not cache the boards.
- **Thirty posts a minute** are allowed for each address that connects, refused ones included. Behind a proxy every player shares that allowance, so limit each player at the proxy too if the game gets busy.
- **GitHub Pages cannot run it.** The preview there has run codes and Try Seed and never asks for a board. Any other page can name a server in `window.rwScoresURL` before the game starts (with `--origin` here). A native build takes `-- --score-url=http://127.0.0.1:8080/api/scores`.
- **Without it** the game plays as before: Top 10 says that the board is out of reach, and the codes still work.

## What it accepts

- **A League run:** `POST` with exactly these fields:

  ```json
  {"version":"RW2","league":"neon","kit":"kit.neon","seed":123,"pool":"0","opens":"7","build":"native","initials":"ABC","score":199,"matches":[[199,200,2]]}
  ```

  The run must be over. Each match gives its points, target and frames; they must follow the League's schedule (High Stakes' target too, at the features that offer it) and add up to the score.
- **A circuit:** `{"initials":"ABC","trace":"…"}`, the pins left standing after each throw (`A` for ten). The server replays it by the game's rules and counts the throws itself.
- **Initials** are three letters. A short list is refused on both boards (`blockedInitials` in `scores.mjs`), and the player is asked for others.
- **Scores are self-reported.** The checks refuse what no run could have scored. They cannot show that someone threw the balls.
- Only the ten best rows are kept, and the earlier of two equal scores stays ahead. The same start with the same score takes one place, whoever posts it. No address or save is stored.

## Take a row off a board

Stop the server, then, with the row's initials and its score (or throws, in `world_circuits`):

```sh
node -e '
const { DatabaseSync } = require("node:sqlite");
const db = new DatabaseSync("/srv/roguewood/data/scores.sqlite");
console.log(db.prepare("DELETE FROM league_scores WHERE initials = ? AND score = ?").run("ABC", 199).changes, "removed");
'
```

## Tests

`node --test server/scores.test.mjs` checks the ranking, the rules, the origins and the file. `python3 tools/qa.py scores` adds JTOP10, the whole feature in the real game against a private server. `python3 tools/qa.py web` plays it in a browser (JW02). CI runs all three; none of them reaches a public board.
