# Future-Front-WIP: Future Front (Android, Retroid Pocket 6)

First-person shooter: 100 v 100 against bots in a city, with jetpacks (double-jump, hold to fly) and wall running. Bots play five styles: rushers, riflemen, flankers, anchors and rooftop snipers. Each player has one life per match. Includes a loadout menu
with guns and attachments, player ranks (1-30) that unlock guns, and gun levels (1-15) that unlock attachments and finishes.
Built with Godot 4.4.1 on GitHub Actions.

## Build
Every push builds the game automatically with GitHub Actions (about 5-8 minutes).
- **Releases**: `FutureFront.apk` and `FutureFront_DataPack.zip` download straight to the Retroid.
- **screenshots/**: fresh screenshots of the current build, captured by CI on a virtual display.
- Every build uses the same signing key, so a new APK installs over the old one and keeps your progress.
- The "Smoke test" step plays a headless bot match to catch script errors.

The project lives in the repo root. The data pack source is in `.datapack/FutureFront`, which Godot ignores, so it stays out of the APK.

## Models
Guns, attachments and the soldier are modelled from real-world dimensions by `tools/gunsmith.py`, which writes the `.glb` files in `models/`.
Regenerate them with `python3 tools/gunsmith.py models --preview /tmp/prev`.

## Data pack
Unzip `FutureFront_DataPack.zip` so that this file exists:
`/storage/emulated/0/FutureFront/datapack.json`
(Download/FutureFront and a FutureFront_DataPack folder also work.)
On first launch, allow "All files access" for Future Front, then open DATA PACK > RESCAN.
- `textures/*.png`: replace any texture with your own image of the same name. `_n` files are normal maps.
- `sounds/*.wav|ogg`: replace any sound with your own file of the same name (16-bit WAV or OGG).
- `data/game_data.json`: gun stats, attachments, unlock levels and bot names. You can edit them freely.

## Controls (Retroid)
R2 fire | L2 aim | R1 frag | X reload | Y swap weapon | A jump (A again in the air = jetpack boost, hold to fly) | B crouch | L3 sprint | Start pause | Select scoreboard
Wall run: jump at a wall while pushing forward, then press A to kick off.
When dead: L1/R1 switch the teammate you're spectating | Y fast-forward x4.
If your triggers don't register, go to Settings > "Fire / aim buttons" and switch to bumpers.
