# TASKS.md — VictorOps Zombies Open Backlog

Concrete, self-contained tasks any contributor or agent (Claude, ChatGPT, Grok Bot) can pick up. Follow `AGENTS.md` and `docs/ZOMBIE_ART_GUIDE.md` on every PR.

## Undead Horde & Visual Polish
- [ ] **More townsfolk walker archetypes (expand beyond 8)**
  - Add 2–4 additional original archetypes to `HordeLook.ARCHETYPES` (e.g., cowboy/fedora townsfolk, night-shift paramedic, letterman-jacket teen, diner cook) using shared unit meshes and cached materials.
  - **Acceptance criteria:** `HordeLook.ARCHETYPES.size() >= 10`, every new archetype renders cleanly on `zombie_a` and `zombie_b`, no per-zombie unique materials, GUT tests updated and green, lineup screenshot reviewed on High & Low.
- [ ] **Zombie animation & idle/lurch variety**
  - Expand `ZombiePose` with per-archetype arm posture/limp asymmetry and staggered attack windup variations so mixed crowds move as unevenly as they look.
  - **Acceptance criteria:** Distinct gait/arm profiles per archetype, no skating or navmesh regressions in 20-game `--sim=10`, GUT tests pass.
- [ ] **Death & dismemberment visual effects**
  - Add dark-neon hit/death burst tuning per roster type (e.g., cyan-magenta rift dissipation burst when a `special` dies, heavier dust/sparks when a `brute` falls) while keeping mobile low-preset draw calls within budget.
  - **Acceptance criteria:** Shared particle/material pool, zero FPS/draw-call regressions on low preset, before/after clip verified.
- [ ] **Far-side diner UPSTAIRS sign readability on Low preset**
  - Verify whether the v10.26 lowered `UPSTAIRS` signs (`StairLook.UP_Y = 2.05`) remain crisp from the far side of the Victory Diner on the Low preset; adjust outline/font size if needed without reintroducing the mid-distance overlap.
  - **Acceptance criteria:** Low-preset far-diner and mid-distance comparisons both clear, `test_v10_26.gd` passes.
- [ ] **HP plate on touch layouts**
  - Capture and inspect the v10.26 `HpLook` plate on `VOZ_TOUCH=1` (phone portrait/landscape safe margins) to verify zero overlap with touch controls or perk chips.
  - **Acceptance criteria:** Touch screenshot verified on High and Low presets; layout tweak + GUT test if any overlap is found.

## Audio
- [ ] **Voice & audio variants for new roster types and archetypes**
  - Synthesize original procedural vocal tells for `crawler` (low raspy drag/hiss), `special` (subtle resonant neon hum/shriek), and higher/lower throat variants across townsfolk archetypes in `scripts/game/sfx.gd` / `UndeadEntry`.
  - **Acceptance criteria:** 100% original synthesized audio (no external copyrighted samples), distinct tells audible in gameplay, GUT audio tests pass.

## Docs & Cleanup
- [ ] **README release-history paragraph cleanup**
  - Clean up the long legacy inline paragraph in `README.md` (including the stale `This source is 10.23.0` sentence and duplicated `v10.14-polish-test` link) into a concise versioned list.
  - **Acceptance criteria:** Accurate version references, valid GitHub release links, no broken tests.

## Roadmap (Larger Milestones)
- [ ] **Multiplayer co-op scoping (v11+)**
  - Draft an architecture design doc (`docs/coop_scope.md`) for local LAN / online co-op (lobby, authoritative host vs client sync for wave state, doors, revives, and horde archetype seeds) without blocking single-player polish.
  - **Acceptance criteria:** Written scope doc with network message budget, revive/spectate loop, and milestone breakdown approved by Don before implementation.
