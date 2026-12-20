# Concrete Front (Android, Retroid Pocket 6)

First-person shooter: 50 v 50 against bots in a city. Each player has one life per match. Includes a loadout menu
with guns and attachments, player ranks (1-30) that unlock guns, and gun levels (1-15) that unlock attachments and finishes.
Built with Godot 4.4.1 on GitHub Actions.

## Build (from your phone)
1. Make a new GitHub repo, for example `ConcreteFront`.
2. **Add file > Upload files**: upload `ConcreteFront_project.zip` to the repo root and commit.
3. **Add file > Create new file**: name it `.github/workflows/build.yml`, paste in the contents of `build.yml`, then commit.
4. Open **Actions**. The build takes about 5-8 minutes. When it finishes, open **Releases**, where
   `ConcreteFront.apk` can be downloaded directly on the Retroid.
5. To update later, replace the zip in the repo. Every push rebuilds the game. All builds use the same signing key,
   so a new APK installs over the old one and keeps your progress.

The last step, "Smoke test", plays a headless bot match to catch script errors. If it shows a red X, the APK is
still published. Copy the error lines from that step and send them to Claude.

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
