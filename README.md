# Future-Front-WIP: Concrete Front (Android, Retroid Pocket 6)

First-person shooter: 50 v 50 against bots in a city. Each player has one life per match. Includes a loadout menu
with guns and attachments, player ranks (1-30) that unlock guns, and gun levels (1-15) that unlock attachments and finishes.
Built with Godot 4.4.1 on GitHub Actions.

## Build
Every push builds the game automatically with GitHub Actions (about 5-8 minutes).
- **Releases**: `ConcreteFront.apk` and `ConcreteFront_DataPack.zip` download straight to the Retroid.
- **screenshots/**: fresh screenshots of the current build, captured by CI on a virtual display.
- Every build uses the same signing key, so a new APK installs over the old one and keeps your progress.
- The "Smoke test" step plays a headless bot match to catch script errors.

The project lives in the repo root. The data pack source is in `.datapack/ConcreteFront`, which Godot ignores, so it stays out of the APK.

## Data pack
Unzip `ConcreteFront_DataPack.zip` so that this file exists:
`/storage/emulated/0/ConcreteFront/datapack.json`
(Download/ConcreteFront and a ConcreteFront_DataPack folder also work.)
On first launch, allow "All files access" for Concrete Front, then open DATA PACK > RESCAN.
- `textures/*.png`: replace any texture with your own image of the same name. `_n` files are normal maps.
- `sounds/*.wav|ogg`: replace any sound with your own file of the same name (16-bit WAV or OGG).
- `data/game_data.json`: gun stats, attachments, unlock levels and bot names. You can edit them freely.

## Controls (Retroid)
R2 fire | L2 aim | R1 frag | X reload | Y swap weapon | A jump | B crouch | L3 sprint | Start pause | Select scoreboard
When dead: L1/R1 switch the teammate you're spectating | Y fast-forward x4.
If your triggers don't register, go to Settings > "Fire / aim buttons" and switch to bumpers.
