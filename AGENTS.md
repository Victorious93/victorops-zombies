# Agent instructions
Read `CLAUDE.md` first; it holds the project state and rules.
- Never commit keystores, passwords, built APKs/AABs, or the `android/` build template.
- Change the game only through `scripts/` and `scenes/`, then prove it with `scripts/build.sh` (or at least the unit tests and the scene self-check).
- Report what was built and verified separately from what was tested on a phone. Nothing here has run on a device yet.
- Keep `CLAUDE.md` current after each meaningful change.
