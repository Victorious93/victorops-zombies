# AGENTS.md — VictorOps Zombies

Read `CLAUDE.md` and this file first before making any change to `Victorious93/victorops-zombies`; `CLAUDE.md` holds the project state and history.

## Project Summary
- **Name:** Victor Zombies (repo: `Victorious93/victorops-zombies`, package ID: `com.victorious.zombie`)
- **Attribution:** Victorious / Victorious93.
- **Genre:** Original first-person, single-player (plus a two-phone Wi-Fi co-op test, local network only), round-based zombie survival for Android (round-based survival, barricades, wall buys, mystery crate, perks, Overcharge Forge upgrades, Victory Diner two-storey map + districts).
- **Stack:** Godot 4.7.2 (GDScript, Mobile / GL Compatibility renderer) exported to Android APK.
- **Android Spec (locked):** `minSdk 24`, `targetSdk 35`, 64-bit + 32-bit native ABIs (`arm64-v8a` + `armeabi-v7a`), APK Signature Scheme `v2` and `v3` enabled (`v1` off), own fixed debug signing key in CI (`65ddb24bef1ef8e8d7191fe82916561ae71ab77b4a00ba7204c5941332dd0766`). Never commit release keys or secrets.

## Key Docs
- [`TASKS.md`](TASKS.md) — Open backlog with concrete tasks and acceptance criteria.
- [`CLAUDE.md`](CLAUDE.md) — Historical version notes and architecture context.

## Hard Rules
1. **100% Original IP:** Clean-room original assets, audio, maps, names, and code only. NEVER copy, decompile, re-sign, or reuse any Activision / Call of Duty assets, audio, maps, or trademarked names.
2. **Visual Brand & Theme:** Dark neon horror palette — base fleet navy `#0B0F1A`, neon cyan `#00E5FF` (zombie eyes / UI accents), neon magenta `#FF2BD6` (zombie rim light / threat / brand accents), grey-green decayed skin. **No white backgrounds. English only.**
3. **Review Recent Commits First:** Always `git fetch origin` and inspect `git log --oneline -10 origin/main` before starting work (multiple agents and the owner may commit).
4. **Merge Policy:** Open a PR against `main`. **NEVER merge to `main` unless CI is green AND the owner has explicitly approved the merge in chat.**
5. **Docs & Fleet Guide:** Update `README.md` (and in-game `scripts/game/help_panel.gd` when player-facing behavior changes) and notify the Fleet Guide bot on every change.
6. **Secrets & Build Artifacts:** Never commit release keys, keystores, passwords, PATs, secrets, built APKs/AABs, or the `android/` build template. Never print secret values in logs.
7. **Game Edits & Verification:** Change the game only through `scripts/` and `scenes/`, then prove it with `scripts/build.sh` (or at least the GUT unit tests and the `--check` scene self-check). Report what was built and verified separately from what was tested on a phone (state clearly if a build has not run on a device yet). Keep `CLAUDE.md` current after each meaningful change.
8. **Evidence & Epistemic Labels:** Back every status claim with evidence (PR links, CI run IDs, test counts, APK size/sha256, screenshots) and label claims `[Certain]`, `[Likely]`, or `[Guessing]`.
9. **Shared Box Hygiene:** Run only one heavy Godot process at a time. Watch `df -h /workspace`, `free -m`, and `uptime`.

## Build & Test Commands
```bash
# Import assets headless (once per clean tree or after adding scripts/assets)
godot --headless --import --quit

# Unit tests (GUT)
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit

# Scene self-check
godot --headless -- --check

# 10-round automated bot simulation
godot --headless --fixed-fps 60 -- --sim=10

# Visual review captures (example: v10.27 horde lineup + crowd + clip)
VOZ_PRESET=high godot --rendering-driver opengl3 -- --v1027shots=/tmp/voz-v1027/high
VOZ_PRESET=low  godot --rendering-driver opengl3 -- --v1027shots=/tmp/voz-v1027/low
```

## Report-Back Format
Every completed PR / milestone report must include:
1. **Summary of changes** (files changed, key behavior/visual deltas).
2. **PR link** (number, URL, head SHA, `mergeStateStatus`, merge commit if merged with the owner's OK).
3. **CI run IDs & conclusions** (push, `pull_request`, and tag runs if a prerelease was published).
4. **Local test counts** (GUT passed/total, script count, assert count, `--check` passed/failed).
5. **Prerelease & APK verification** (URL, tag, filename, exact byte size, sha256, cert SHA-256, v2/v3/v1 flags, `minSdk`, `targetSdk`, `versionName`, `versionCode`, native ABIs).
6. **Visual evidence** (screenshot & clip paths, plus what was verified visually).
7. **Bot sim comparison** (branch vs baseline if gameplay/roster/performance could be affected).
8. **Labelled claims** (`[Certain]` / `[Likely]` / `[Guessing]`) and **open questions / next tasks**.

## v10.37 classic touch controls, title screen and death look
- Touch: the pre-v10.34 scheme is back. Left half = floating move stick (`stick_idx`, `move`); right half = drag-to-look (`look_idx`, drag deltas go to `consume_look()`). There is no right aim stick.
- FIRE buttons `fire` (bottom-right) and `fire_l` (left) are both always shown and both set `fire`; a finger on either FIRE that drags still steers the look. The old `left_fire` setting is kept only so saved settings load.
- `scripts/rules/touch_layout.gd`: the v10.22 thumb arc (`ARC`) around the right FIRE plus `LEFT` (sprint, skill) and the always-on left FIRE.
- Title screen (`show_menu` in `scripts/main.gd`, styles in `scripts/game/menu_look.gd`): the game name is rendered as text from the single `TITLE` constant. The owner will rename the game later; change `TITLE` (and `config/name`) only, never bake the name into art. Package id `com.victorious.zombie` stays locked.
- Hits and kills: no box gibs, no neon kill burst or bloom. `Fx.gibs` and `Fx.kill_burst` are dark red-black blood sprays; corpses fall, lie, then sink in the last `Zombie.DEATH_SINK_TIME` seconds.
- Tests: `tests/test_v10_37.gd`, `tests/test_v10_37_menu.gd`, `tests/test_v10_37_death.gd`.

## v10.34 touch controls (dual stick, removed in v10.37)
- `scripts/game/touch_controls.gd`: left stick = move (`stick_idx`, `move`), right stick = aim (`look_idx`, `look_stick`, shaped by `TouchControls.aim_shape`). FIRE buttons `fire` (right) and `fire_l` (left) both set `fire`; both are always present.
- `scripts/rules/touch_layout.gd`: button positions (`RIGHT`, `LEFT`), stick homes (`stick_home`), `stick_overlaps`. Keep buttons clear of both stick rings and of the centre prompt band.
- `scripts/game/player.gd`: turns from `touch.look_stick` at `TOUCH_STICK_LOOK` rad/s, plus any FIRE-finger drag from `consume_look()`.
- Tests: `tests/test_v10_34.gd`; scene self-check touch section uses the aim stick.
