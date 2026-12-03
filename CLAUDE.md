# Victor Zombies: project guide

Living record of decisions, findings and progress. Update it with every meaningful change.
(`README.md` is the player/developer manual; this file is for whoever changes the code next.)

## Goal
An original, offline, first-person round-based zombie game for Android (first-class) and desktop, in the
spirit of the classic zombies modes: points, doors, wall guns, a Mystery Crate, tonics, an upgrade machine.
Sibling project: [boz](https://github.com/Victorious93/boz), a personal tooling repo for a real game's
compatibility build. Ideas that worked there are ported here as original content (v11).

## Ground rules
- Everything in the game is original or CC0/permissively licensed (see `ASSETS.md`). No third-party game files, names or art.
  Weapon names are invented; do not rename them after real guns.
- Never commit keystores or passwords. `.gitignore` enforces the common names, CI checks the tracked files.
- No new Android permissions, exported components or network endpoints. The diagnostics report therefore goes to
  app storage, the clipboard and (if the OS allows it) Downloads, never to a server.
- Distinguish built/verified-here from tested-on-device. Only a phone can test feel, thermals and touch.
- Rules live in `scripts/rules/` as pure classes with unit tests; nodes and UI in `scripts/game/`.

## Status (v11 pass, on top of v10.1.0)
| Item | State |
| --- | --- |
| Unit tests (GUT) | 316 pass headless here, including 21 new ones in `tests/test_v11.gd` |
| Scene self-check (`--check`) | 142 pass (6 consecutive local runs). "three fingers at once" was flaky: an earlier check rolls the Mystery Crate at random and a semi-auto/pump gun fires once while FIRE is held. The check now pins the Buzzsaw SMG first. Flaky before v11 too; the new guns made it likelier |
| Extra guns | Five new guns in the crate and as wall buys (Armory). Built and unit-tested; not played, not balanced on a device |
| Frame limit / resolution / Save log file | Built and unit-tested (rules, report text, file write). Not yet seen on a phone; the settings screen layout was not screenshotted (headless has no renderer) |
| Android APK | CI exports, signs and verifies a release APK (`victor-zombies-apk` artifact); never installed on a device. `scripts/build.sh` mirrors those steps; its test stages ran locally, its own export stage has not been run anywhere |
| Device, audio, touch feel, thermals | Never run on hardware |

Version strings (`project.godot`, `export_presets.cfg`, README) are still 10.1.0; bump them when a release is cut.

## v11: what came from boz and what did not
| boz | Here |
| --- | --- |
| Extra guns the stock box never rolled, plus wall-buy swaps | `Weapons.EXTRA_IDS` (Wasp PDW, Longshot DMR, Hammerhead, Vanguard AR, Double Brace) join `MysteryCrate.DEFAULT_TABLE` (total weight now 160, Nova still rarest) and `WALL_PRICES`. The Armory picks any of 8 wall guns for the spawn room; `GameSettings.wall_order()` fills the other two spots (default layout unchanged) |
| Diagnostic launcher: frame limit, resolution | `GameSettings.frame_limit` (60/30/auto, default auto; first run on a phone sets 60) and `resolution` (preset/100/75/60) applied in `Game.apply_settings()` |
| Diagnostic launcher: save log file | `Diag.save_report()` + `DiagReport` + `FrameStats`; button in the settings panel; file logging enabled in `project.godot` |
| Audio mode (SDL driver) | Not ported. Godot's audio driver is a startup project setting, not switchable at runtime, and nothing here suggests a need |
| CLAUDE.md / AGENTS.md / CI hygiene | This file, `AGENTS.md`, a tracked-files check in CI |
| `scripts/build.sh` | `scripts/build.sh` (tests, export, sign, verify) |

Guns reuse the existing CC0 models (`Weapons.MODELS`), so two guns share a silhouette with an older one; new models are a later job.

## Findings and limits
- The new guns' stats are first-pass numbers pinned only by sanity tests (DPS band, price band, Nova rarest). Real balance needs play and the bot run (`VOZ_SIM_*`, `scripts/game/bot_driver.gd`).
- `OS.get_system_dir(DOWNLOADS)` may be unwritable on Android 10+ without storage access; `Diag.save_report()` then falls back to app storage and always copies to the clipboard.
- `debug/file_logging` must stay enabled or the report has no engine log.

## Next
1. Install a CI-built APK on a phone: check the settings screen layout (Diagnostics block, 8-gun Armory grid), the report, the 60/30 limits and the resolution options.
2. Play the new guns across rounds 1-15; tune crate weights and prices.
3. More wall spots (only 3 exist) so more of the roster is purchasable in one run.
4. Bump the version when releasing.
