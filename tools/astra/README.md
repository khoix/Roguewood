# Astra GitHub Pages preview

From a current checkout of `astra53/roguewood`, run `bash tools/astra/setup.sh` once as khoix with Git and an authenticated GitHub CLI (repository creation, Pages administration and workflow write access). The script creates the public, dedicated khoix/Roguewood-Astra repository or uses an empty one. It enables Pages via Actions there and pushes only to astra53/roguewood. It refuses unrelated existing content.

The first workflow deploys to https://khoix.github.io/Roguewood-Astra/ and publishes the source commit in source.txt. The workflow reads the public game branch, checks for changes every 20 minutes and skips unchanged builds. GitHub can delay scheduled jobs and disables schedules after 60 days of repository inactivity. Run **Astra Pages** manually to refresh immediately. No server is available for shared scores.

For immediate builds on push, create a fine-grained GitHub token restricted to **Roguewood-Astra only** with Actions read/write. In the source repository set the Actions secret `ASTRA_PREVIEW_DISPATCH` using `gh secret set ASTRA_PREVIEW_DISPATCH --repo khoix/Roguewood` at the interactive prompt. Never commit the token. Without the secret the scheduled check still works.

The two sites share a browser origin. Separate IndexedDB names, storage keys and caches prevent accidental overlap. They do not create a security boundary. Only deploy trusted revisions. Neither the main Pages project nor the main workflow needs configuration changes.

For local verification use a clean checkout with the pinned Godot and Web template installed and GODOT_BIN set. Run `python3 tools/astra/export.py`. Serve `build` with `python3 -m http.server 8351 --bind 127.0.0.1 --directory build` and run `node tools/astra/check.mjs http://127.0.0.1:8351/astra/` with Playwright Chromium installed.
