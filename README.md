# Trix — Offline Card Game for Linux

**English** | [العربية](README.ar.md)

A complete **Trix** card game that runs as a native Linux desktop application — **no browser, no Electron, no internet**.
Built with **Godot 4** and shipped as a single self-contained executable.

[![CI](https://github.com/AsemShahen/Triks/actions/workflows/ci.yml/badge.svg)](https://github.com/AsemShahen/Triks/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/AsemShahen/Triks)](https://github.com/AsemShahen/Triks/releases)

- 4 players, 52 cards, 13 cards each.
- 5 contracts: **King of Hearts, Queens, Diamonds, Eltoosh, Trix**.
- 4 kingdoms = 20 deals; the five contracts of each kingdom sum to zero (apart from the extra doubling penalty).
- Two modes: **against the computer** (3 bots) or **local hot-seat** (4 players on one machine).
- Bilingual UI: **English (default)** and Arabic with full RTL support, switchable instantly from Settings or the language button on the main menu.
- Cards drawn entirely in code, so they stay sharp at any resolution: traditional pip layouts for the number cards and a separate portrait for the Jack, Queen and King.
- Trix cards shown in vertical suit columns, from the Ace at the top down to the 2.
- Confirmation before closing the game (Yes / No).

![Card faces drawn in code](docs/cards.png)

---

## Quick install

Download the latest release from the **[Releases](https://github.com/AsemShahen/Triks/releases)** page.

### `.deb` package (Kubuntu / Ubuntu / Debian)

```bash
sudo apt install ./trix_1.2.0_amd64.deb
```

Then look for **Trix** in your application menu, or run:

```bash
trix
```

To remove it:

```bash
sudo apt remove trix
```

### Portable AppImage

```bash
chmod +x Trix-1.2.0-x86_64.AppImage
./Trix-1.2.0-x86_64.AppImage
```

It runs on most Linux distributions without installation. If FUSE is unavailable:

```bash
APPIMAGE_EXTRACT_AND_RUN=1 ./Trix-1.2.0-x86_64.AppImage
```

Once installed, the game never needs an internet connection.

---

## Run from source

You need **Godot 4.7.2 (the standard build, not .NET)**. No extra libraries are required.

```bash
cd ~/Downloads
wget https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip
unzip Godot_v4.7.2-stable_linux.x86_64.zip
chmod +x Godot_v4.7.2-stable_linux.x86_64

# Run the game directly
./Godot_v4.7.2-stable_linux.x86_64 --path ~/Documents/Triks
```

Alternatively, open Godot, choose **Import**, select `project.godot`, and press `F5`.

---

## Build the executable and packages

1. In the Godot editor: **Editor → Manage Export Templates → Download and Install**
   (one time only; needs internet while downloading).
2. Export the executable:

```bash
cd ~/Documents/Triks
GODOT=~/Downloads/Godot_v4.7.2-stable_linux.x86_64 ./packaging/export.sh
```

3. Build the packages:

```bash
# .deb package
VERSION=1.2.0 python3 packaging/deb.py

# AppImage (requires appimagetool)
APPIMAGETOOL=/path/to/squashfs-root/AppRun VERSION=1.2.0 ./packaging/appimage.sh
```

The outputs land in `dist/`:

- `trix_1.2.0_amd64.deb`
- `Trix-1.2.0-x86_64.AppImage`

4. Or install into your home directory only (no administrator rights):

```bash
./packaging/install.sh
```

This installs to `~/.local/bin/trix/` with an icon and a `.desktop` file, so the game appears as **Trix** in the KDE menu.

To remove it:

```bash
./packaging/uninstall.sh
```

---

## Controls

| Action | How |
|---|---|
| Play a card | Click it (only legal cards are highlighted) |
| Menu | The **Menu** button in the top bar, or `Esc` |
| Start a game | From the main menu |
| Close the game | The window close button or **Quit**, then choose **Yes** |
| Switch language | The language button on the main menu, or Settings → Language |

---

## Card faces

Every card is drawn at runtime — no image assets are shipped. Number cards use the
traditional pip layouts, so the 10 really shows ten pips, the 7 has its centre pip and
the bottom-half pips are turned upside down. The face cards each have their own portrait:
a feathered cap for the Jack, a jewelled tiara for the Queen, and a crown and beard for
the King. The artwork is tinted with the suit colour and scales cleanly from the small
Trix columns up to a full window.

---

## Rules implemented

The widely played version (Jawaker / Pagat):

| Contract | Goal | Score |
|---|---|---|
| **King of Hearts** | Avoid taking K♥ | −75 to whoever takes it |
| **Queens** | Avoid taking any Q | −25 per queen |
| **Diamonds** | Avoid taking ♦ | −10 per diamond |
| **Eltoosh** | Avoid taking any trick | −15 per trick |
| **Trix** | Get rid of your cards first | +200 / +150 / +100 / +50 |

Additional details implemented:

- **Kingdom**: the holder of 7♥ in the first deal becomes the kingdom owner and chooses all five contracts of that kingdom, one per deal; the kingdom then passes to the next player.
- **Doubling**: in King of Hearts and Queens, a card may be exposed before the first trick. Whoever takes it loses double, and the doubler gains its value.
- **No leading hearts** in King of Hearts while the player still holds another suit (can be disabled in Settings).
- **Trix**: groups start at the J and extend towards the A and the 2; a player with no matching card passes.
- **Following suit is mandatory** in the four trick contracts.

All of these values live in one place: `core/trix_rules.gd`.

---

## Project layout

```
core/                   Pure game logic (no UI)
  trix_cards.gd           Card, suit and rank model
  trix_rules.gd           Rules, scoring and settings
  trix_deal.gd            One-deal engine (the five contracts)
  trix_session.gd         Kingdoms, the 20 deals and running scores
ai/
  trix_bot.gd             Bots: contract choice, card play, doubling
ui/
  main.tscn / main.gd     Screens and the turn loop
  card_view.gd            Card drawing in code
  i18n.gd                 English and Arabic game text
  ui_kit.gd               Colours and widget builders
  table_background.gd     Table background
tests/
  run_tests.gd            Engine tests (headless)
  ui_smoke.gd             Full UI flow test
  layout_check.gd         Ensures cards never overlap the seat panels
packaging/
  export.sh               Build the executable
  deb.py                  Build the .deb package
  appimage.sh             Build the AppImage
  install.sh              Install into the user's home directory
  uninstall.sh            Remove the per-user installation
.github/workflows/
  ci.yml                  Run the tests on every push
  release.yml             Build and publish packages on v* tags
```

---

## Tests

```bash
GODOT=~/Downloads/Godot_v4.7.2-stable_linux.x86_64 ./tests/run_tests.sh
```

They cover card encoding, trick winner, scoring for every contract, doubling in all its cases,
the hearts-lead restriction, following suit, Trix legality and scoring, kingdom flow, the zero-sum
result of a full game, and English/Arabic localisation (including English being the default),
plus a full UI flow test and layout checks at several window sizes (cards never overlap the panels).

---

## Automatic releases

Pushing a tag starting with `v` (for example `v1.2.0`):

1. GitHub Actions runs the full test suite.
2. It exports the Linux executable.
3. It builds `trix_<version>_amd64.deb` and `Trix-<version>-x86_64.AppImage`.
4. It creates a GitHub Release and attaches both files automatically.

```bash
git tag v1.2.0
git push origin v1.2.0
```

You can also start the build manually from **Actions → Release → Run workflow**.

---

## Customising the game

- **Change scoring or rules**: `core/trix_rules.gd`.
- **Strengthen the bot**: `ai/trix_bot.gd` — `_choose_trick_card` and `_choose_trix_card`.
- **Add sound or animations**: `ui/main.gd` (start at `_run_turns`).
- **Add network play later**: the engine in `core/` knows nothing about the UI, so it can be reused as-is.

---

## License

This project is released under the **MIT License** — see [LICENSE](LICENSE).
