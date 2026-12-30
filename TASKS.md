# TASKS.md — VictorOps Zombies Open Backlog

Concrete, self-contained tasks to pick up next. Follow `AGENTS.md` on every PR.

## Visual & UI Polish
- [x] **Classic touch controls back, a FIRE button on each side, cleaner touch HUD, new title screen, no bead death effect** (v10.37)
  - Owner request (2026-12-30): drop the two joysticks, restore the pre-v10.34 controls, keep two shooting buttons, improve the UI, redesign the start menu, and stop zombies breaking into bead/pixel bits when shot.
  - Title screen: the game name is drawn as text from the single `TITLE` constant in `scripts/main.gd`. The owner plans to rename the game later, so a rename is a one-line change there (plus `config/name`). Do not bake the name into image art. The package id `com.victorious.zombie` stays locked.
  - Next: try the build on a phone.
- [x] **Dual-stick touch controls with a FIRE button on each side** (v10.34, PR #68, merged 2026-12-30)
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
- [x] **Co-op M2: LAN transport (ENet listen server, lobby, join by IP)** (v10.35; INTERNET approved by the owner 2026-12-30; `tools/net_sim.sh` runs in CI: 10 bot rounds over localhost, about 2.1 KB/s down, 0.5 KB/s up)
- [x] **Co-op M3: gameplay sync** (v10.36: buying, doors, the generator, windows, the crate and power-ups from the joining phone; `tools/net_sim.sh` covers a buy, a door, a revive, a bleed-out and game over)
- [x] **Co-op follow-ups** (v10.38): the Workbench quest, the Pact Stone, the Pulse stun, the Aegis shield, Fortify repairs and Upgrade Pak / gadget floor drops work from the joining phone; `tools/net_sim.sh` covers the Aegis, the Pulse and gear drops.
- [x] **Co-op M4 part 1** (v10.39): reconnect after a Wi-Fi drop, and join by QR code (camera permission approved by the owner)
- [ ] **Co-op M4: phone pass** (two real phones, frame rate, latency smoothing; try Scan code on a real camera): the owner's
  - **Acceptance criteria:** the owner plays a full match on two phones.
  - Draft an architecture design doc (`docs/coop_scope.md`) for local LAN / online co-op (lobby, authoritative host vs client sync for wave state, doors, revives, and horde archetype seeds) without blocking single-player polish.
  - **Acceptance criteria:** Written scope doc with network message budget, revive/spectate loop, and milestone breakdown approved by the owner before implementation.
