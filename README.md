<p align="center"><img src="assets/brand/logo.png" alt="Roguewood" width="640"></p>

A mobile-first, single-player bowling roguelike in pixel art. You circle and flick a ball down a lane with real physics, at a rack of pins you have customized. Ball effects, pin effects and collectible Charms then turn a small bowling result into an enormous score.

The core promise: **build a scoring engine that changes how you want to bowl.** Sometimes a strike is best. Sometimes leaving one valuable pin standing is better.

> **Status: in development.** Six Leagues, the Endless Tour and three kinds of puzzle are playable from start to finish. A seventh League is planned. The Web build has been played on a phone, but there are no native iOS, Android or Windows builds yet, and balance is still being tuned.

## The game

- **The throw:** hold the ball, drag to line up, circle to add spin, and flick to throw. Rolls run on deterministic Jolt physics, with hooks, oil patterns and a target ring that grades your accuracy. Mouse and keyboard also work, and Assist Controls replace the gestures.
- **The score:** each frame scores as Value × Mult and plays back step by step, so every effect explains itself.
- **The run:** a League has eight Divisions. Each is an opener, a feature and a boss match, and Division 8 ends in the Championship. Miss a target and the run is over. At the features of Divisions 3 and 6 you choose between the Safe Lane and High Stakes, a harder target that pays more.
- **The Pro Shop:** between matches, spend your winnings on Charms, balls, pins, modifications, tactical cards and shop upgrades. Your rack, your deck and the order of your Charms all matter.
- **The collection:** 261 items (28 balls, 38 pins, 110 Charms, 39 modifications, 29 tactical cards and 17 shop upgrades) and 14 starting kits, two for each League.
- **The Clubhouse:** pick a League, browse the Binder, see your trophies, follow goals and read the Top 10. Titles, first clears and goals unlock new items and kits for later runs.
- **Saves:** the game saves at every step, so you can leave mid-match or mid-shop and carry on later. Player data can be exported to a file and imported elsewhere.

### Leagues

| League | Opens with | What it tests | Rivals (champion in bold) |
|---|---|---|---|
| House | Open from the start | Clean, honest bowling | The Surveyor, **The Custodian**, The Proprietor, Old Lou |
| Neon | Open from the start | Curves and precision on changing lanes | Slick, Laser Lena, **DJ Flicker** |
| Salvage | Open from the start | A build that works when support is taken away | Miser Moll, Grimewell, **Scrapjack** |
| Royal | One title, or Division 8 reached in two Leagues | Meeting strict standards | Lord Tally, The Herald, **The Duchess** |
| Spectral | Two titles | Phasing, echoes and retriggers | The Hush, **The Winter Widow**, Wisp |
| Foundry | Three titles | Heavy, fragile and explosive pins | Gauge, **Iron Mae**, Glassjaw, Foreman Kole |
| Nature | Four titles | Seasons, pins that grow back, and lanes that punish a straight ball | Wren, Queenie, Burl, **Briar** |

Each rival brings a rule that bends the match, and each League has its own items, lanes, look and music.

### Endless Tour

Reach Division 8 in any League, or win a title, to join the Tour. It travels through the Leagues you have opened, three matches to a leg, with harder targets and stranger rules the further you go. Pick a route before each leg. The Tour ends at the first target you miss.

### Puzzle Challenge

- **Last Man Standing:** ten puzzles, one for each pin spot. Knock down everything except the Anchor.
- **Pattern Recognition:** twenty puzzles. Build your own rack, then leave the pins standing in a given shape.
- **Around The World:** leave 1 to 9 pins, strike for 10, convert the spares for 11 to 19, strike for 20, then strike twice for the bulls. The fewest throws wins, and 31 is perfect.

### Run codes and the Top 10

A League run can be shared as a short code. Enter one under **Try Seed** in the Clubhouse menu to start from the same cards and shops. The Top 10 boards for League runs, the Endless Tour and Around The World are shared through the small score server in [server/](server/README.md). A shared board takes only runs that the server saw begin and go on. Without the server, each device keeps its own.

## Getting started

You need the [Godot 4.5.2](https://godotengine.org/download/archive/4.5.2-stable/) **standard** editor (not .NET) and Python 3.10 or newer. The Web build and the score server's tests also need Node 22.13 or newer.

1. Check that `godot --version` begins with `4.5.2.stable.` If the executable is not on your `PATH` as `godot` or `godot4`, set `GODOT_BIN` to its path.
2. From the repository root:

   ```sh
   python3 tools/qa.py doctor   # checks the engine, Python and project
   python3 tools/qa.py import   # imports assets
   ```

3. Open `project.godot` in the editor and press **F5**, or run `"$GODOT_BIN" --path .`

New to the game? Open the Clubhouse menu and choose **How to Play** for a guided tutorial and a practice lane. **Game Settings → Throw Settings** holds sensitivity, Reduced Motion, Reduced Flash, Larger Touch Targets and Assist Controls.

To build the Web version, install Godot's 4.5.2 export templates and Playwright, then run `python3 tools/qa.py web`. It exports to `build/web/` and plays the result in a headless browser. [server/README.md](server/README.md) explains how to serve it.

## Tech stack

- Godot 4.5.2, GDScript, the Compatibility renderer and Jolt physics.
- Python for the test and asset tools, and Node with SQLite for the score server.
- The Web and Linux x86-64 builds are exported and tested in CI. iOS, Android and Windows are the intended native targets ([ADR 001](docs/decisions/001-foundation.md)).

## Testing

Every check goes through `tools/qa.py`:

| Command | What it checks |
|---|---|
| `unit`, `content`, `integration` | Rules, scoring, economy, saves, unlocks, the catalogue and how they work together |
| `physics` | Fixture throws through real Jolt worlds, with a repeatability digest |
| `e2e --journey <ID>` | The real game, driven by touch, mouse and keyboard |
| `balance` | Every League's targets and prices, against simulated novice, average and accurate players |
| `web` | The Web export, played in headless Chromium |
| `scores` | The score server and the Top 10 screens |
| `smoke`, `export` | The project starts, and a Linux build exports and starts |
| `batch <checks…>` | Several checks in parallel, such as `batch unit content J05 J06:rendered` |
| `matrix` | CI's full list |

Add `--rendered` to an `e2e` run to save screenshots. On Linux, run it under `xvfb-run -a`. Logs and captures go to the git-ignored `artifacts/` folder and are never committed. CI runs the full list on every push that changes more than documentation.

## Repository layout

```
src/
  rules/          scoring, inventory, shop, Divisions, Leagues, Tour and puzzles
  simulation/     lane, ball and pin physics
  input/          the held ball, throw mapping and target ring
  persistence/    run saves, the Career and player data
  career/         unlocks and kits
  clubhouse/      Clubhouse screens
  procedural/     seeded generation
  presentation/   the lane, HUD, shop, art, effects and sound
  platform/       graphics settings, Web support and the score client
  content/        League and batch checks
  contracts/      JSON schema checks
  bootstrap/      application shell and title screen
content/          catalogue, Leagues, puzzles, Endless Tour, unlocks and schemas
assets/           pixel art, effects and audio
server/           the Top 10 score server
tests/            unit suites and end-to-end journeys
tools/            qa.py, balance simulations and asset scripts
docs/             plans, decisions, hand-offs and art briefs
```

## Documentation

- [Roguewood-Game-Plan.md](Roguewood-Game-Plan.md): the original game design.
- [docs/ROADMAP.md](docs/ROADMAP.md): the plan to release.
- [docs/AI-HANDOFF.md](docs/AI-HANDOFF.md): current status, wave by wave.
- [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md): setup, commands and test journeys.
- [docs/CONTRACTS.md](docs/CONTRACTS.md): data and rule contracts.
- [docs/LEAGUE-CHECKLIST.md](docs/LEAGUE-CHECKLIST.md): everything a new League needs.
- [docs/decisions/](docs/decisions/): architecture decision records.
- [docs/art/](docs/art/): the art bible, briefs and asset ledger.
- [docs/handoffs/](docs/handoffs/): what each change did and how it was checked.

## License

No license has been published. All rights are reserved by the repository owner until one is added.
