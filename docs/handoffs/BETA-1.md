# BETA-1: "Beta" on the GitHub preview

The owner asked on 2026-12-10 for "Beta" under the Roguewood title on the GitHub Web preview, on the loading screen, the title screen and the Clubhouse, placed at "bottom right, near the D".

## What changed
- **A build label, set at post-export.** `tools/web_post.py <dir> --label=Beta` passes the label to `web_version.py`, which writes it into the page in place of `__RW_LABEL__` (`window.rwLabel`).
  - web-preview.yml (GitHub Pages) passes `--label=Beta`.
  - The production host's exporter passes none, so khoix.net shows nothing.
  - A label is letters, digits and spaces, at most 16 characters; anything else is refused.
  - `web_post.py`'s self-check fails if either placeholder is left in the page.
- **Loading screen:** the head include's `rw-label-js` script puts `#rw-label` inside Godot's `#status` overlay. Its right edge sits at the splash title's right end (x 685 of 720) and its top just under the lettering (y 318), scaled with the splash. It goes when the overlay goes. Its style is in `tools/author_loader.py`'s STYLE, so a rerun keeps it.
- **Title screen and Clubhouse:** `src/presentation/beta_badge.gd` adds the label as a child of the logo. It is right-aligned to the lettering's end (x 2150, y 521 of logo.png's 2172 × 724), so it moves and scales with the logo, at a minimum of 16 px. `BuildInfo.label()` reads it; native and unlabelled builds get no badge.

## Tests
- **Unit (`about_test`):** an unlabelled build shows no badge; a labelled one puts it on the logo.
- **JABOUT:** starts the game labelled "Beta" and checks the Clubhouse's and the title's badges. Each must be under the D, at the lettering's right end, on screen and smaller than the lettering. Captures: beta_clubhouse, beta_title.
- **JW01:** `qa.py web` now builds with `--label=Beta`, as the preview does. The loading screen shows "Beta" under the splash title's D (right edge within 3 px), and the title's and the Clubhouse's logos carry it.
- **Unlabelled export, checked by hand:** `L=''` and no placeholder left. `clean_label` refuses a quote.
