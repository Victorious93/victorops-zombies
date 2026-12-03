# Victor Zombies: project guide

Living record of decisions, findings and progress. Update it with every meaningful change.
(`README.md` is the player/developer manual and the status table; this file is for whoever changes the code next.)

## Goal
An original, offline, first-person round-based zombie game for Android (first-class) and desktop, in the
spirit of the classic zombies modes: points, doors, wall guns, a Mystery Crate, tonics, an upgrade machine.
Sibling project: [boz](https://github.com/Victorious93/boz), a personal tooling repo for a real game's
compatibility build. Its ideas are ported here as original content.

## Ground rules
- Everything in the game is original or CC0/permissively licensed (see `ASSETS.md`). No third-party game files, names or art.
  Weapon names are invented; do not rename them after real guns.
- Never commit keystores or passwords. `.gitignore` enforces the common names, CI checks the tracked files.
- No new Android permissions, exported components or network endpoints. Bug reports stay on the device.
- Distinguish built/verified-here from tested-on-device. Only a phone can test feel, thermals and touch.
- Rules live in `scripts/rules/` as pure classes with unit tests; nodes and UI in `scripts/game/`.
- Scene checks that depend on a held weapon must pin one (the Mystery Crate rolls at random earlier in the run).

## Where the boz ideas live (shipped in v10.3)
| boz | Here |
| --- | --- |
| Extra guns the stock box never rolls, plus wall-buy swaps | "Extra guns" setting (`GameSettings.extra_guns`, pool in the Mystery Crate) and the Classic/Swapped wall loadouts (`scripts/rules/wall_buys.gd`) |
| Diagnostic launcher: frame limit, resolution, audio mode | `GameSettings.frame_limit`, `resolution_scale`, `audio_driver`, `audio_mix`, `audio_device` and their Settings rows |
| Save log file | `scripts/rules/log_dumper.gd` and the Settings button |
| CLAUDE.md / AGENTS.md / CI hygiene / `build.sh` | This file, `AGENTS.md`, the "Repo hygiene" CI step, `scripts/build.sh` |

## Verification (last run on the merge of v10.5.0 with these repo files)
- Unit tests (GUT): 339 pass headless.
- Scene self-check (`--check`): 159 pass, 0 fail (3 consecutive runs).
- `scripts/build.sh`: syntax-checked; its test stages mirror CI. Its own export stage has not been run anywhere (CI runs the equivalent steps inline and uploads the `victor-zombies-apk` artifact).
- Never installed or run on a device. Frame rate, audio output, thermals and touch feel are unmeasured.

## Next
1. Install a CI-built APK on a phone and check the Settings screen, Save log file output and the frame/resolution options.
2. Play the Extra guns pool across rounds 1-15 and tune weights and prices.
3. Run `scripts/build.sh` end to end once on a machine with the Android SDK and export templates.
