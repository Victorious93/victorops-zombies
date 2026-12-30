# TASKS.md — VictorOps Zombies Open Backlog

Concrete, self-contained tasks to pick up next. Follow `AGENTS.md` on every PR.

## Visual & UI Polish
- [x] **Right-hand touch cluster clear of the objective banner and points counter** (v10.35)
  - Grenade, swap, knife and gadget moved down with jump and crouch adjusted; covers 16:9, 19.5:9 and 20:9 with and without safe-area insets, across button-size and fire-size settings (tests/test_v10_35.gd).
- [x] **Dual-stick touch controls with a FIRE button on each side** (v10.34, merged in #68)
  - Left stick moves, right stick aims, FIRE above each stick, other actions regrouped clear of both sticks.
  - Next: try it on a phone and tune the aim-stick speed (`TOUCH_STICK_LOOK`) if turning feels too slow or too fast.
- [x] v10.28 sharper faces and outfit marks, larger head read, softer magenta halo/rim (merged in #59).
- [x] **Far-side diner UPSTAIRS sign readability on Low preset** (v10.31 check: clear from the diner's far wall on Low and High, no change needed)
  - Verify whether the v10.26 lowered `UPSTAIRS` signs (`StairLook.UP_Y = 2.05`) remain crisp from the far side of the Victory Diner on the Low preset; adjust outline/font size if needed without reintroducing the mid-distance overlap.
  - **Acceptance criteria:** Low-preset far-diner and mid-distance comparisons both clear, `test_v10_26.gd` passes.
- [x] **HP plate on touch layouts** (v10.31 check: no overlap at 16:9 High and 20:9 Low; the pause button that covered the round tally moved beside the health plate)
  - Capture and inspect the v10.26 `HpLook` plate on `VOZ_TOUCH=1` (phone portrait/landscape safe margins) to verify zero overlap with touch controls or perk chips.
  - **Acceptance criteria:** Touch screenshot verified on High and Low presets; layout tweak + GUT test if any overlap is found.

## Audio
- [x] **Audio variants for crawler and special roster types** (v10.32: `crawl_v1032_*`, `special_v1032_*`; not yet heard on a phone)
  - Synthesize original procedural vocal tells for `crawler` (low raspy drag/hiss) and `special` (subtle resonant neon hum/shriek) in `scripts/game/sfx.gd` / `UndeadEntry`.
  - **Acceptance criteria:** 100% original synthesized audio (no external copyrighted samples), distinct tells audible in gameplay, GUT audio tests pass.

## Docs & Cleanup
- [x] **README release-history paragraph cleanup** (v10.32: one line per tagged v10 pre-release, every tag checked against the Releases list)
  - Clean up the long legacy inline paragraph in `README.md` (including the stale `This source is 10.23.0` sentence and duplicated `v10.14-polish-test` link) into a concise versioned list.
  - **Acceptance criteria:** Accurate version references, valid GitHub release links, no broken tests.

## Roadmap (Larger Milestones)
- [x] **Multiplayer co-op scoping (v11+)** ([`docs/coop_scope.md`](docs/coop_scope.md), approved 2026-12-29 with the six recommended choices)
- [x] **Co-op M1: player list, teammate revive and spectate, 2-bot sim** (v10.33)
- [ ] **Co-op M2: LAN transport (ENet listen server, lobby, join by IP or QR)**
  - Needs the owner's yes to turn on the Android INTERNET permission first.
  - **Acceptance criteria:** two headless instances play 10 bot rounds over localhost in CI; measured bandwidth against `docs/coop_scope.md` section 4.
  - Draft an architecture design doc (`docs/coop_scope.md`) for local LAN / online co-op (lobby, authoritative host vs client sync for wave state, doors, revives, and horde archetype seeds) without blocking single-player polish.
  - **Acceptance criteria:** Written scope doc with network message budget, revive/spectate loop, and milestone breakdown approved by the owner before implementation.
