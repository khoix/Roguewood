# WEB-PIN: a PIN screen on the GitHub preview

The owner asked on 2026-12-24: "I need an auth wall for the Web Preview. [...] Do not hardcode that pin in plain text. And do not put this into anything but the Web Preview version." The PIN itself is written nowhere in the repository.

## What changed
- **`tools/web_gate.mjs seal <export dir>`** runs in web-preview.yml, after `web_post.py`. It encrypts the two scripts that start the game (Godot's `index.js` and the start script in `index.html`) and puts the PIN screen (`tools/web_gate.html`) in their place. Without the PIN there is no start code in the page, so hiding the screen starts nothing. If Godot's page changes shape the step fails and the previous deploy stays.
- **The deploy never knows the PIN**, so there is no repository secret to set. `tools/web_gate.json` holds a public key, which seals, and its private key encrypted with a key derived from the PIN (PBKDF2, a million rounds), which opens.
- **Asked once per device.** The page keeps the derived key, never the PIN, in the browser's storage (`rw.gate`). It works offline, and a changed PIN asks again. An iPhone's Home Screen app has its own storage, so it asks separately from Safari.
- **Nowhere else.** `web_post.py`, the production host and `qa.py web`'s `build/web` (CI's `web-build` artifact) have no wall.

## To change the PIN
`node tools/web_gate.mjs set-pin`, type 4 to 12 digits, and commit `tools/web_gate.json`. The next deploy uses it.

To remove the wall, delete the `seal` line from web-preview.yml.

## Limits
- GitHub Pages runs no code, so the page must carry what checks the PIN. Someone who copies it can try every five-digit PIN on their own computer: hours at most, much less with a graphics card. Do not use this PIN for anything else.
- The game's data (`index.pck`, `index.wasm`, `music/`) is served unencrypted. The repository is public, so encrypting it would hide nothing.
- A device that already stored the open preview keeps it until its next launch online, when WEB-VER's check loads the new page.

## Tests
- **JW03** (`tests/web/pin_journey.mjs`, run by `qa.py web` after JW02) seals a copy of the export with its own PINs: the export it copies has no wall; the sealed page holds neither the start code nor the PIN; the screen fits a phone upright, sideways and small; a wrong PIN or a hidden screen starts nothing and fetches neither the engine nor the game; the right PIN starts the game; no second ask, also offline; a changed PIN asks again. Captures: pin_portrait, pin_landscape, pin_wrong.
- **Not tested:** a real phone, and the Pages deploy itself, which runs after the merge.
