# Roguewood P2 implementation and verification

**DONE** on `astra53/roguewood`. All six jobs in [GitHub Actions #888](https://github.com/khoix/Roguewood/actions/runs/50080148198) passed on [dcb68f6](https://github.com/khoix/Roguewood/commit/dcb68f6e7032bac03e3b73ad7d0323b508baf4f0).

The branch includes [the phone fixes from W19-13a](W19-13a.md) through `22d3cd0`. This covers [review items 7–9](../../astra35-REVIEW.md) with the requested Top 10 in place of a practice rematch. Music loading is unchanged.

## D12 follow-up for the W20-17 port

The Node service checks a short list of disallowed initials before writing to
either board. Both clients allow a corrected submission of the same result on
HTTP 422. GitHub Pages skips the implicit API request and keeps offline run
codes. Production still uses the same-origin route or an explicit endpoint.

All six Node tests passed locally. The rendered League and Around The World
journeys rejected blocked initials and accepted a retry. In Chromium, a
second client copied and played Neon seed 123 after a Node restart.

Port this feature separately as requested in the Wave 20 checkpoint. Astra's
RW1 validator covers five Leagues and the original Division 3 schedule.
Before deploying against main, account for Foundry, the revised Division 3
and 6 choices and any new unlock bits. Keep old codes unambiguous. The
W20-17 screen redesign and main integration belong to that port.

## 7. Leave One Standing

Choose **Puzzle** in the Clubhouse menu. One frame, a House Ball on House Oil, nine Wood pins, an Anchor in slot 10 and Lone Survivor. The target is 1,000. A failed try reveals a hint button and the player can retry immediately. The bronze, silver and gold thresholds are 1,000, 1,200 and 1,500. This pilot has one verified puzzle. Its best score resets on a new local date and lives in `anchor_puzzle.cfg` beside the saves. Resetting player data clears it.

JPUZZLE tests a 600-point strike followed by a retry with two actual Jolt throws. Starts of −0.60 and +0.11 at 0.7 power with zero angle and spin leave only pin 10 and score 1,200. The slip excludes the prior strike. The test also covers the hint, daily rollover, unchanged ordinary Practice and byte-identical League and Career saves.

## 8. Web download

The Web exporter bakes the five room and trophy previews and reduces 512-pixel rival cells to 320 pixels. Native assets are unchanged. The regular build still bundles every League. The Neon pilot moves five exclusive textures to a separate file named by its SHA-256. The first Neon start verifies it before mounting or changing a save. A failed fetch offers a retry or a return to the Clubhouse. Only a valid replacement retires the old cached pack.

For the optional pilot use a fresh export directory and the same environment flag for both steps. Serve the entire directory including `packs/`.

```sh
export ROGUEWOOD_NEON_PACK=1
mkdir -p build/neon
"$GODOT_BIN" --headless --path . --export-release Web build/neon/index.html
python3 tools/web_post.py build/neon
node server/serve.mjs --web build/neon --port 8080
```

Run `node tests/web/neon_pack.mjs http://127.0.0.1:8080/ artifacts/qa/neon-pack` from another terminal. Unset the flag for ordinary exports. JW01 records browser Resource Timing in `artifacts/e26-w01/headless/transfers.json` at the first throw, a subsequent Clubhouse load and offline launch. The transfer count covers completed same-origin requests from the page. Cache hits and requests made separately by a service worker can differ from network-wide totals.

### Measurements

The reviewed beta pack was 43.49 MB. This branch also includes newer art, so the beta is a historical reference. On Godot 4.5.2 with the current content, the all-League pack was 41,230,412 bytes. The pilot base was 39,959,596 bytes plus a deferred 2,262,848-byte pack. The split saves 1.27 MB at startup and increases the eventual combined size because the optional pack keeps original imported Neon portraits. Keep it opt-in pending phone testing.

Chromium with SwiftShader on loopback reported the following decimal MB through the first committed throw using the included server. The server gzips the engine once at startup. The uncompressed local QA server separately measured 80.19 MB through that throw.

| Engine | WASM on disk | WASM gzip body | Engine and game pack transfer | Page transfer excluding music |
| --- | ---: | ---: | ---: | ---: |
| Stock Godot 4.5.2 | 38.05 | 9.37 | 50.60 | 51.51 |
| Same binary after Binaryen 123 `wasm-opt -Oz --all-features` | 34.80 | 9.14 | 50.37 | 51.28 |

Time to title was 6.6 seconds for stock and 6.2 seconds for the experiment, one run each. The first throw is a checkpoint after scripted title and input checks. The elapsed time includes the script. Both builds reached the second roll, but the off-center test shot left all ten pins standing. This is a smoke test of Jolt and rendering, insufficient to establish physics equivalence. The experiment saved 0.23 MB in transit. Keep the standard template. A smaller source-built engine and physical iOS Safari and Android Chrome tests remain unverified. The stock cached Clubhouse transferred 0.12 MB, its offline launch transferred zero, and neither transferred the pack or engine again. The under-40 MB goal for the full cold start remains open.

## 9. Route, scoring breakdown and shared Top 10

- The shop after the Division 3 opener offers **Safe Lane** (2,200 points, $3 base) and **High Stakes** (2,750 points, $6 base) in the five live Leagues. The choice locks on selection. Trading, rerolling or playing without a pick keeps Safe Lane. The bonus pays only on a win. Unused-frame pay and the boss schedule are unchanged. Older saves without a choice keep their normal target.
- On the result sheet, **Breakdown** shows the three largest gains in the running score. Repeats count toward the source that scored. When a flat Mult and a multiplier interact, the recap replays the calculation with their slots swapped and shows the largest observed difference. The Wood strike test scores 3,360 as played and 2,240 swapped. Resuming older saves labels the first tracked frame.
- **Top 10** on a League result lets a player post with three initials. Every row in the Clubhouse board supports **Copy code** and **Try seed**. A code carries the RW1 rules version, League, kit, seed, starting shop prerequisites and source build. It recreates the start on the installed build. Subsequent throws, decisions and changes between game versions can change the outcome.
- Shared runs use a disposable Career with saving and posting disabled. The player can restart with the same hand and then return to the original save. Codes can be entered while offline.
- The [server](../../server/README.md) serves the game and reads and writes one persistent `data/scores.sqlite` file. Clients use `GET /api/scores` and explicit `POST /api/scores`. The game never sends save files. The server checks the submitted match schedule, totals and seed, keeps only ten entries, and favors earlier ties. It cannot verify the throws. Treat scores as self-reported.
- The production host is managed outside this repo. To enable shared scores there, run the included Node service with a writable directory that survives deployments and route `/api/scores` to it. GitHub Pages alone cannot accept updates. No production credentials or endpoint are embedded.

## Verification

The playable implementation is [cf2450d](https://github.com/khoix/Roguewood/commit/cf2450d3ee5d2274fb86b01436c6e50f85c4e1b3). The follow-up fixes browser test isolation and leaves gameplay unchanged. See [branch checks](https://github.com/khoix/Roguewood/actions/workflows/bootstrap.yml?query=branch%3Aastra53%2Froguewood) for the current CI result.

- Godot 4.5.2 passed the 12-command batch below. The rendered puzzle was rerun after adapting its slip to W19-13a. Rendered J22L01 also passed with the Division 3 route, save, target and payout in portrait and landscape.
- `scores --rendered` passed four Node service tests and JTOP10. With a saved House attempt, the test copies Neon seed 123, restarts it with the same hand, verifies the original saves, continues House, posts 70 points in seventh place and restarts the server. No fixture scores ship.
- The 390 × 844 Chromium test posts from one client, restarts the service with its temporary file and loads the board in a second client. Copying the code and playing seed 123 both worked. The unlabelled server package also passed these checks.
- JW01 passed the real flick, second roll, save and reload, player data, offline launch and update tests. The browser test now restores the original HTML and version JSON after simulating an update. The files matched their pretest SHA-256 hashes. The optional Neon test rejects a deliberately altered pack, retries, then continues the saved League offline from the verified cache. It removes Playwright request interception before the online reload because interception disables normal caching.
- The server archive was checked with Node 24, including an empty initial board, matching page and version stamps, the complete game pack and lossless gzip delivery of the engine. No public deployment was made.

```sh
python3 tools/qa.py batch unit integration content JPUZZLE:rendered J06:rendered J22L01 JUI86 JSEED JTUT JKIT1 J05 J02:rendered --workers 2
xvfb-run -a python3 tools/qa.py scores --rendered
python3 tools/qa.py web
node tests/web/scores_journey.mjs
```

**Next evaluation, medium effort.** Compare route picks, survival into Division 4 and spending by kit in human sessions. Check that new players can explain the puzzle solution from the score breakdown. Measure cold and offline starts on real phones before enabling split packs by default.
