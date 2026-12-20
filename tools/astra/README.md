# Side-by-side Pages previews

The site serves the Beta build from main at /Roguewood/ and Astra at /Roguewood/astra/. They share one Pages deployment. Only main can publish. No second repository, token or deploy key is needed.

- A push to astra53/roguewood runs **Astra preview**. It exports the branch with its own label, IndexedDB name, settings keys, manifest scope and caches. The workflow uploads a static artifact and has no Pages permission.
- **Web preview** on main runs after a successful Astra build and on pushes to main. It assembles a single site using the latest successful Astra artifact. A failed Astra build never triggers publication. If no usable artifact remains, main can still ship by itself. The artifact expires after 90 days. Run **Astra preview** again on astra53/roguewood to refresh it.
- Keep the github-pages environment limited to main. Only the workflow changes and the service worker route exclusion need to land on main. The game and the Astra exporter stay on the branch. Both pages share a browser origin, so publish trusted builds only. The static site cannot persist shared leaderboard scores.

To test locally, run the normal Beta Web export on main, and run `python3 tools/astra/export.py` in a clean Astra checkout with GODOT_BIN and its Web template installed. Place the Beta files under a temporary server root at Roguewood/ and the contents of build/astra under Roguewood/astra/. Serve that root with `python3 -m http.server 8351 --bind 127.0.0.1`. Run `node tools/astra/check.mjs http://127.0.0.1:8351/Roguewood/` with Playwright Chromium installed. The test warms the root service worker before opening Astra and returning to main.
