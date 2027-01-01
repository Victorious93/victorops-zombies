# Victor Zombies: project guide

Living record of decisions, findings and progress. Update it with every meaningful change.
(`README.md` is the player/developer manual and the status table; this file is for whoever changes the code next.)

## Combat mix (unreleased)

Player shares a fresh heard dictionary across a trigger pull. Hitscan gates sound layers only. ShotSounds keeps the previous sample per player and shifts pitch by family. Sfx.speak uses optional local character WAVs documented in README. Eight seconds between starts, danger bypasses the timer but never interrupts a line. No voice clips shipped here.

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

## v10.6 notes
- Window climb lives in `WindowClimb` (pure, tested): phases grab / haul / perch / drop, path h 0 -> 1 (sill) -> 2 (inside). The perch keeps the crouched body under the 2.3 m window head (a test checks it). `Zombie._climb_cue` plays one-shot cues per phase.
- `WindowBarricade.debris` holds one fallen board per torn slot; `slam_plank` takes the newest and flies it back. `Game.repair_window` now calls `refresh()` after the slams so the pile is still there for the fly-back.
- Voices: `groan_v106_*`, `attack_v106_*`, `sill_grab_v106` from `tools/gen_audio_v106.py`; the v10.5 groan/attack files were removed.
- `--v106shots=<dir>` adds climb, barricade-state and close-barrel captures; the `--v105shots` cameras are kept for before/after pairs.

## v10.6.1 sim finding: Nightcourser pack rounds killed the bot (both main and v10.6)
- Evidence (bot sim `--sim=10`, instrumented `[inst]` lines in `bot_driver.gd`): main da67a00 reached round 11 in only 2 of 9 runs (deaths: 2 on round 5, 7 on round 10, every death with 6-12 Nightcourser coursers within 1.5 m of the player); v10.6.0 as first pushed reached round 11 in 5 of 11 (all but one death on round 10). So the round-10 deaths were NOT caused by the window climb: landing clumps (most undead dropping inside within 3 s: 3-5) and same-window clumps (3-5 in 6 s) are the same on both trees, and the pack round simply overwhelms a stationary bot (coursers run 6.7 m/s, faster than the 6.3 m/s sprint; 12 alive at once, 1.25 s apart).
- Fix: an entry gate (`WindowClimb.can_start`, `WindowBarricade.climbers/gate_cd`, `Game.inside_count`): at most 2 climbers per window with 0.8 s between starts; on pack rounds nobody new starts while 5 undead are already inside (chasing or mid-climb); anyone gated waits at the open window clawing at it and is let in after 14 s regardless. Normal rounds are unchanged apart from the one-at-a-time spacing.
- Result: v10.6.1 reached round 11 in 8 of 10 runs, 0 downs in all 8 (the two deaths were again round 10).
- The sim is noisy (single runs differ a lot); compare batches, not single runs. `--sim` now prints per-round `[inst]` lines (alive/vault/chase peaks, landing clumps, a DOWN snapshot).

## Agent Guides

- [`AGENTS.md`](AGENTS.md) — Repo rules, Android spec, build/test commands, and report-back format for all agents (Claude, ChatGPT, Grok Bot).
- [`TASKS.md`](TASKS.md) — Open backlog with acceptance criteria.
- [`docs/coop_scope.md`](docs/coop_scope.md) — Co-op plan (approved 2026-12-29): LAN listen server over ENet, authority split, message budget, revive/spectate loop, milestones M0-M5. M1 done in v10.33, M2 (Wi-Fi play) in v10.35.

## v10.36 notes

- Co-op stage M3 (`docs/coop_scope.md`, "M3 as built"). `add_interactable` takes `net_kind`: "personal" (default: runs locally, `Game.personal_use` wraps it so a joining phone sends SPEND and INV), "shared" (doors, generator, windows, crate: `Game.player_use` sends USE; the host's `Game.net_use` checks reach and prompt and runs it for that player), "host" (Workbench parts and bench, Pact Stone: hidden on a joining phone).
- Host sends WORLD (`Game.net_world`, resent when its string changes, checked at snapshot rate) and GIVE (crate gun to the player who took it); `Game.net_apply_world` opens doors (`Facility.open_doors` / `open_areas` + `FacilityMap.open_door`), restores power, reveals the annex and mirrors the crate's roll, close and spot. `relocate_crate` does nothing on a joining phone; the Phantom refunds `CrateNode.roller`.
- Points on a joining phone = host's points minus SPENDs the host hasn't acked yet (`NetSession.unacked_spend`, `spend_ack` in the snapshot). Armour value comes from the host's snapshot.
- Power-ups: `_spawn_drop` numbers each drop (`did`), the host sends DROP and PICKUP; a joining phone never picks up on its own. Bass Drop and sentry damage go through `Game._damage` (hits to the host on a joining phone). `NetCodec.PROTOCOL` is 2.
- CI: `VOZ_NET_CLIENT_DOOR=3` makes the joining bot open a door through the host; the joining bot now shops (wrapped in `personal_use`); `VOZ_NET_DOWNS=2:wipe` knocks both down for the game-over run.

## v10.35 notes

- Co-op stage M2, Wi-Fi play (`docs/coop_scope.md`, top section). `NetSession` (in `Main.net`, survives the menu to match switch) runs ENet on UDP `NetCodec.PORT`; `Game.net` is null in solo, so solo paths are unchanged. `Game.net_host()` / `net_client()` gate everything.
- Host: `spawn_zombie` gives each zombie a `nid` and a look seed (`seed()` before `Zombie.new()`, `randomize()` after `add_child`; the brute and warden roars moved after `add_child` so audio can't shift the rolls) and broadcasts SPAWN; `Zombie.die` broadcasts KILL; snapshots go out at 15 Hz per client. A remote player is a `Player` with `net_driven = true` (`Game.add_net_player`), placed from that phone's moves through `NetInterp` and its own clock; it keeps its health, last stand and regen on the host, and `use_held` from the move flags drives revives.
- Joining phone: `auto_rounds` off, `Game._client_process` instead of the host loop, zombies are puppets (`Zombie.puppet`, `_puppet_tick`: position from snapshots 100 ms behind, clip from the host's state, crawl and attack flags), `Game._damage` sends hits instead of applying them, `Player.take_damage` does nothing (host's health wins), `Game.net_local` mirrors points, health, down, revive, spectate and respawn. Round start and end look and sound were split into `_round_start_fx` / `_round_end_banner` / `_round_end_mood` so both phones play them.
- In a Wi-Fi match: no tree pause, no slow motion, no tutorial, no auto-pause; Restart returns to the menu. `_pay` now pops points only for the local player (a teammate's pop was on the wrong screen since M1).
- CI: `tools/net_sim.sh` runs `--sim=10 --net-host --speed=3` and `--sim=10 --net-join=127.0.0.1 --speed=3`, knocks the joining player down in rounds 2 (revived) and 4 (bleeds out, back next round) via `VOZ_NET_DOWNS`, compares every zombie's look and the map seed on both sides (`VOZ_NET_LOOKS`), and checks traffic against section 4. `--speed` keeps the physics step at 1/60 s.

## Last Service (unreleased)

Original haunted Ashgrove scenery. Scenery._last_service uses TownKit batches, with no new colliders, lamps or gameplay randomness. The upstairs and garage clocks face +Z. Wet treads turn from the floor onto the north wall. The bare tree starts inside the existing fountain spout. Keep the crown above the route. DuskLook controls the silver haze, Game.fog_base shifts it toward rust, and AtmosFx uses noise opacity for High ground mist. Check the stairs, counter and checkpoint at both power states when reviewing on a phone.

## v10.49 notes

- Gun sounds (owner, 2026-12-31: "VictorOps needs updated sound effects"; recordings could not be fetched, owner picked "Improve built-in ones" 2027-01-01). `ShotSounds.GENERATION` 49: shots are `shot_<model>_v49_<1..3>.wav` from `tools/gen_audio_v49.py` (Friedlander blast pulse, N-wave crack on rifle/LMG, two-part noise body, falling-sine thump, struck metal modes for the action, asymmetric soft clip + compressor, slap echoes and a three-band diffuse tail). Levels match the old v19 set over the first 150 ms (`TARGET_RMS`, measured before the v19 files were removed). Reload/action keys `mag_release`, `mag_out`, `mag_out_v6`, `mag_in`, `mag_in_v6`, `rack`, `bolt`, `bolt_v6` now come from the Meta pack via `tools/import_meta_sounds.py` (MAP entries can carry a start second); re-running `tools/gen_audio_v6.py` would overwrite them, so run the import after it.

## v10.48 notes

- Static Wisps (owner, 2026-12-30: something other than a pack of dogs on the special rounds; answered "Use your picks" 2026-12-31). `WaveSequence.PACK_TYPE` is now "wisp" ("STATIC STORM" banner); the schedule, counts, entry gate and RESTOCK drop are unchanged. The Nightcourser (`courser`) stays in the code for old tests and captures but no longer spawns. A wisp is a `Zombie` with ztype "wisp" (so windows, navmesh, co-op puppets, points and bots all work as for any zombie) and a code-built `WispModel` (core sphere, two additive billboard shells, three orbiting sparks, jagged bolts from `WispModel.zigzag`, `WispDrift` bob and flicker; no light of its own). Its hit capsule floats around `ZombieTypes.WISP_CORE_Y`; a hit within `WISP_CORE_R` of the core is a headshot. `ZombieTypes.is_beast` covers courser and wisp wherever the code means "not an undead person" (no outfit, no crawl, no jaw). No blood anywhere for a wisp: hits spark, death is `_wisp_burst` (sparks + `emp_burst_v13`) and the node is freed; no footsteps, landing thud or dirt; idle and attack sounds are the `alt_shock_v7` crackle.

## v10.47 notes

- Third gun (owner, 2026-12-30: "can the player hold multiple weapons?", answered "Use your picks" 2026-12-31: two guns plus a tonic for a third). New tonic `holster` ("Holster Brew", 4000, `Perks.HOLSTER_SLOTS` 3). Its machine is upstairs in the Victory Diner on the east wall (8.8, UPPER_Y, -8.4). `Loadout.max_slots` (default `MAX_SLOTS` 2) and `Loadout.set_max_slots(n)`, which drops the newest gun not in hand when it shrinks. `Player.apply_reload_perk` now also applies the slot count, so every place that changes perks (buying, the Pact Stone, a Lazarus self-revive that costs every tonic, bleeding out, the co-op INV message) keeps the slots right; the downed pistol-only loadout is left alone and the saved loadout is updated instead. Also: `Game.USE_REACH_Y` 2.6, so nothing on the upper floor (this machine) can be used from the floor below it; before, prompts ignored height. Bots don't buy it.
- Haven Dome follow-up (CI on this PR, and 1 of 2 local runs on v10.46 itself, ended the two-copy bot game early). Traced with timed logs: the host bot left its dome mid-dome to revive a downed teammate and walked into the ring of zombies waiting at the dome's edge. Now `BotDriver._revive_mate` waits while it stands under a dome that has time left, and the bot holds still until the dome is gone (`dome_left > 0`, was `> FADE`). The dome also got harder to camp around: every `ZAP_EVERY` (1 s) it zaps the undead pressed against it (`ZAP_FRAC` 8% of this round's walker health, a `ZAP_PUSH` shove), and when it ends it throws the crowd within `SHOVE` (now 2.4 m) of its edge outward (`SHOVE_PUSH` 8 m/s, about 2.7 m) as well as freezing it.

## v10.46 notes

- Haven Dome (owner, 2026-12-30: a thrown force field over you that stops the zombies getting to you, one carried at a time, time to heal). It replaces the Aegis Bubble under the same gadget id "aegis" (saves, drops, bots and the co-op EFFECT keep working). `HavenDome` rules: `RADIUS` 2.6 m, `TIME` 10 s, `HEAL` 18 HP/s with no wait after a hit, last `FADE` s flicker. `game.raise_dome` puts it at the player's feet; `_update_domes` (host and solo) pushes chasing zombies to the edge, heals anyone inside, and `aegis_filter` stops all damage under it. `Backpack.STACK_FOR` limits it to one in the bag. Co-op: the joining phone shows its own dome and sends EFFECT AEGIS; the host runs the real one and now also sends EFFECT AEGIS to every joining phone (new client-side handling) so everyone sees every dome; `raise_dome` ignores a second copy of the same dome. A zombie whose target stands in a dome is not counted as stuck. Also in v10.46: a spectator comes back at `game.respawn_spot` (the first of `RESPAWN_RING` that is open navmesh floor on the teammate's level), not 0.8 m along x, which once put a player inside the staircase; and a chaser right above or below its target (`Zombie.STACKED_GIVE_UP` 8 s, flat under 1.2 m, 0.5-2.8 m apart in height) re-enters from a window. When a dome ends it staggers every chaser within `HavenDome.SHOVE` of its edge (`SHOVE_STUN` 2.5 s, slowed for `SHOVE_SLOW`), because in bot games the crowd waiting at the edge downed the player the moment it ended; bots stand still under a dome until it starts to fade (`game.dome_left`). And with `Zombie.LAST_FEW` (3) or fewer zombies left, one that chases for `LAST_GIVE_UP` (25 s) without a swing re-enters from a window (a CI round stalled ten minutes on a walker pacing at the foot of the stairs 4.8 m from its target, inside `CHASE_FAR`, where neither watch fires). The `Backpack.Aegis` class and `Player.net_aegis` stay (unused) for old tests.

## v10.45 notes

- Sounds (owner, 2026-12-30: "I cannot stand the sound effects"). Every sound was synthesized by `tools/gen_audio*.py`. v10.45 replaces the foley and zombie voices with recorded sounds from Meta's "Oculus Audio Pack 01" (CC BY 4.0, from github.com/facebookincubator/meta-open-sound): footsteps, shell casings, bullet / knife / headshot / gore hits, knife swing, reload cloth, the six groans and three attack calls, and a new `lever_pull` for the main breaker. `tools/import_meta_sounds.py <pack>/ogg` makes them (mono 22.05 kHz, cut, faded, levelled to the old sound's loudness, peaks under -1.5 dB); re-run it after any `gen_audio*.py`, which would overwrite them. CC BY needs the credit: it is in ASSETS.md and How to play > Credits (`HelpPanel.SOUND_CREDIT`). Gunshots are still synthesized: the pack has none, and the CC0 sound sites are not reachable from the build sessions.

## v10.44 notes

- Undead look (owner, 2026-12-30: "they still just have like an off shade of color to them. It looks like they're glowing instead of wounds"). The cause was the horde's hot pink (`RIM_MAGENTA`) unshaded edge overlay on every zombie, glowing pink punk hair, and pale mint human skin with self-fill. Now `HordeLook.rim_color` is a dull `RIM_DUSK` grey-blue (pink stays on the special only), punk hair is matted dark red (`MATTED`, no glow), human skin is darker (`HUMAN_TINT_MIX`, `HUMAN_SKIN_DIM`) with no emission, humans show wound level 1 from spawn like the others, and the wound patches in `zombie_rim.gdshader` are drier and darker with a bruised edge.
- First-person hands (owner: "the hand holding the gun is just ugly. It just doesn't look like a hand"). `FpsArms.hand_marked` copies the arms mesh with COLOR.r = weight on wrist and finger bones; `shaders/fps_arms.gdshader` draws those parts with the rig's own CC0 skin map toned to natural skin (creases and knuckles kept) and the rest as a dark woven jacket sleeve with a cuff. The skin tone is dark on purpose because the viewmodel fill light sits very close.

## v10.43 notes

- Victor-Net terminal (owner, 2026-12-30: replace the Tech Locker and that kind of machine with a computer and a roll dial; also armour upgrades). `FacilityMap._terminal` builds a kiosk where the Tech Locker and the three armour racks stood (`map.terminals`, 4). USE opens `TerminalMenu` (a Control on the HUD, this phone only): a wheel of `Terminal.items` (each gadget by name at the old locker price, the three armour packs, the next Vault Plating tier, which needs power). Drag or mouse-wheel turns it, tap the middle row or BUY to buy, X / Esc or walking `WALK_AWAY` m closes it. Buys go through `game.terminal_buy` -> `personal_use`, so a joining phone pays the host as before. While it is open the use prompt is hidden and `player_use` does nothing. The Annex Vault Plating station is unchanged. Bots buy gadgets with `terminal_buy` too.

## v10.42 notes

- Upstairs windows (owner, 2026-12-30: no zombies coming in upstairs). Wall gap kind `upper_window` in `FacilityMap`: diner `w_up_w` (west) and `w_up_n` (north), both in Facility.WINDOWS area "intake" so they are live from round 1. Each has a `BALCONY_D` 2.8 m deck with railings; zombies spawn on the deck (`WindowBarricade.spawn_out` / `spawn_spread`) and tear and vault in like downstairs. The self-check's spawn-lane test uses the narrower balcony spread.
- Power (owner: the switch is too close to the first room; wants a lever or some method). The alley box is now dead ("BREAKER OFF"); the real switch is the main breaker lever at `BREAKER_AT` in Hollis Auto Repair (behind the "cold" door). Same `Facility.POWER_CRANKS` hold ticks, new prompt "Hold to pull the main breaker". A cable, cue blocks, a beacon and signs lead from the alley to it.

## v10.41 notes

- Health (owner, 2026-12-30: no health bar to see, health should come back slowly once you get away). `Player.REGEN_DELAY` 3.5 s, `REGEN_RATE` 14 HP/s (was 4 s and 60, too fast to notice). HUD health bar 300x26 with the number beside it, armour 300x10 under it; `HUD.health_colour` pulses green while healing and red when low (`LOW_HEALTH` 0.35).
- Buttons (owner: the board-windows / tech locker / door buttons look bad). The use prompt is an action card: dark rounded card, square coloured tile with an `ActionIcons` icon, white label on two lines (`PromptLook.split`), pink when you can't afford it. `PromptLook.kind` picks the icon (board, power, revive, door, pick, buy, use) and the touch USE button shows the same icon.

## v10.40 notes

- Touch controls (owner, 2026-12-30: buttons in the way while moving, the grenade kept going off, the controller looked ugly). `TouchLayout`: swap moved into ring 1 (ads, reload, jump, swap, crouch), ring 2 is USE only, and grenade / gadget / knife are `SIDE`, a column down the right safe edge under the points (`POINTS_BOTTOM`). `TouchControls`: grenade and gadget fire after `HOLD_TIME` 0.22 s held (a ring fills); a finger that drifts `HOLD_SLIP` px first becomes the look finger. Discs are plain smoked glass with a thin light rim and light icons (no neon glow).
- tests/test_v7.gd's reach test now checks the side column instead of the old arc for grenade / knife.

## v10.39 notes

- Co-op M4 part 1 (`docs/coop_scope.md`, "M4 part 1 as built"). Reconnect: tokens in HELLO/WELCOME (PROTOCOL 4), host keeps a dropped player `away` for 90 s (`Game.net_player_away` / `net_player_back`, `away_players`), client knocks every 2 s for 75 s; on rejoin the host re-sends SPAWN for every live zombie (`Zombie.net_window_id`, `net_look_seed`). ENet timeouts set to 3 to 8 s per link. Never close or drop the peer inside `peer.poll()` signal handlers: `_on_peer_disconnected` defers (`call_deferred`), because freeing the peer there crashed the engine.
- QR: `QrCode` (encode/decode grids, v1-6), `QrScan` (picture -> text), `QrScanner` (camera screen). Payload "VictorOps Zombies join <ip>" (`QrScanner.payload` / `address_in`). `VOZ_FAKE_LAN=<ip>` shows a code on a box with no Wi-Fi (screen captures only). CI checks the APK asks for exactly CAMERA, INTERNET, VIBRATE.
- CI: `VOZ_NET_BLACKOUT=<round>:<secs>` makes the joining bot go silent; net_sim's third run checks "dropped 1 · came back 1" on both sides.

## v10.38 notes

- Co-op follow-ups (`docs/coop_scope.md`, "Follow-ups as built"). Workbench parts, bench and Pact Stone interactables are "shared" (the "host" kind is unused now but still hides a machine on a joining phone). `Game.net_world` adds `quest_found`, `quest_built`, `quest_taken`, `pact_step`, `pact_done`; `net_apply_world` replays them through `QuestNodes`. GIVE also carries `*refill` and `*perk:<id>` (`NetCodec.valid_give`) for the Pact reward, which `_seal_pact` now gives every player in play.
- EFFECT (`NetCodec.Fx`): a joining phone's Pulse, Fortify (`Game._fortify`) and Aegis run on the host via `Game.net_effect` (must be within 8 m of that player). `aegis_filter(d, p)`: the local player uses `Game.aegis`, a net player uses `Player.net_aegis` (ticked in `_update_gear`), bot teammates get none.
- Gear drops are numbered (`gid`) like power-ups: GEAR_DROP / GEAR_PICKUP; a joining phone never picks one up itself, and `_client_process` now runs `_update_gear` (sentries, paks, aegis tick there too). Client kills call `paks.on_kill`.
- CI: `VOZ_NET_CLIENT_GEAR=6` makes the joining bot use an Aegis and a Pulse; the host's report counts them as "effects".

## v10.37 notes

- Classic touch controls restored at the owner's request: floating move stick on the left half, drag-to-look on the right half (same feel as v10.33), no right aim stick. A FIRE button on each side, always shown; both fire and both steer when dragged.
- Touch buttons use dark #0B0F1A glass discs with cyan rings, magenta FIRE rings, and a brighter glow while pressed.
- New title screen: foggy diorama with camera drift, dark wash, emblem, title text in a cyan-to-magenta gradient with a subtle flicker, vertical list PLAY · SURVIVAL, CO-OP · WI-FI, SETTINGS, HOW TO PLAY, ARMORY (QUIT on desktop), survivor pick and records on the right, safe-area margins, staggered entrance.
- Game name: drawn from the single `TITLE` constant in `scripts/main.gd`. The owner plans a rename later, so keep the name in that one constant and never bake it into art. Package id `com.victorious.zombie` stays locked.
- Death look: box gibs, the neon kill spark burst and the kill bloom are removed. Hits and kills show a small dark red-black blood spray; the body falls, lies, and sinks in its last second.

## v10.34 notes (dual stick, removed in v10.37)

- Dual-stick touch layout: left stick moves, right stick aims (rate control, dead zone 0.14, curve 1.6), FIRE on each side above its stick. Right-half touches only start the aim stick below 22 % of the height, so stray taps near the top do nothing. Floating sticks keep their landing point as the base (no follow), so pushing the move stick past its ring still sprints.
- Layout in `TouchLayout.RIGHT` / `LEFT`; both FIRE buttons always shown (the Left FIRE toggle was removed from the controls editor).

## v10.33 notes

- Co-op stage M1 (`docs/coop_scope.md`, approved 2026-12-29). No networking and nothing new for a solo player: with one player every path is the old one. `Game.players` holds every player, the local one first (`Game.player` stays the local player for camera, HUD and input). `Game.add_teammate()` adds a non-`local` `Player`: no camera, no viewmodel overlay, no device input, no HUD calls or screen shake, sounds via `Player._sfx` at its position, and a simple capsule body others can see.
- Rules are in `scripts/rules/coop.gd` (`Coop`): zombies per round +50 % per extra player (`zombie_count`, alive cap unchanged), bleed-out 30 s while a teammate stands (`bleed_out`, solo keeps 10 s), revive by a standing teammate within 1.5 m holding USE for 4 s (`Game._update_revives`, a hit on the helper restarts it), bleed-out to spectate (`Player.start_spectating`, perks and guns lost) and back at the next round start with the pistol (`Game._respawn_spectators`), team out when nobody stands and no self-revive is coming (`all_out` -> `Game._game_over`).
- Zombies chase `Game.target_player()` (nearest standing, else nearest downed, never spectators), re-picked every 2 s (`Zombie._chase_target`); window swipes and the Bloater burst use the nearest / every player; gas clouds, power-up drops, armour and gear pickups work for every player; Restock, Blackout and Handyman reach every player; points stay per player (kills pay the shooter).
- Sim: `--sim=10 --players=2` adds bot teammates (`BotDriver.lead = false`, own shopping, revives downed teammates). Self-check `_t_coop` covers join, targeting, down, revive, bleed-out, spectate, respawn, and back to solo.
- Checked: GUT, `--check` 197/0, `--sim=10` solo round 11 / 0 downs, `--sim=10 --players=2` round 11 / 0 downs / 371 kills (solo 245). The revive path is covered by the self-check only, because the bots never went down in the sims run.

## v10.32 notes

- Crawler and special tells (TASKS.md audio item). `UndeadEntry.idle_sound(type, crawling, voice, roll)` picks the idle voice: a Special plays `special_v1032_1..3` (a resonant hum of beating partials 1/2/3/5 with a slow tremolo, torn by a short rising shriek); anything crawling, the Crawler type or a walker after a leg shot, plays `crawl_v1032_1..3` (a deep fry-heavy rattle, a hiss on the out-breath and a floor drag per arm pull), emitted at 0.4 m instead of head height; everyone else keeps `groan_v106_*`. `zombie.gd` uses it for the periodic idle voice only (sprint calls, attacks and rises are unchanged).
- `tools/gen_audio_v1032.py` writes them. It reuses the v10.6 voice helpers but carries numpy-only `lfilter`/`butter` (RBJ biquads) so it runs without scipy. Measured here: RMS 0.15, peaks 0.70-0.87, spectral centroid about 1.2 kHz (crawl) and 1.0 kHz (special) against 0.55-0.65 kHz for the walker groans. Not listened to by a person yet.

## v10.31 notes

- Touch pause button: `TouchLayout.PAUSE_AT` (470, 157 in 720p HUD units) puts it just right of the touch health plate, clamped into the safe area. It used to sit in the top-left corner on top of the painted round tally (`hud._draw_deco`, x 24-250, y 14-100). A position the player dragged in Settings > Controls still wins.
- Touch ability line reads "READY" (no "[Q]" key hint) when `hud.touch_layout` is on.
- TASKS.md checks done: the far-side UPSTAIRS signs read clearly from the south wall of the diner on Low and High (temporary capture from x -3.5, z 9.4; seen from the east side the Pact Stone and the stair rails hide them, which is geometry, not the sign). The touch HP plate (16:9 High and 20:9 Low, `VOZ_TOUCH=1 --v1025shots`) overlaps no button; perk chips start at y 196, below the armour bar.

## v10.30 notes

- Human walkers and sprinters now crawl after a leg shot. `Zombie.can_crawl()` is true for `human_m`/`human_f`; `_become_crawler` uses the procedural crawl (no Crawl clip on the human rig): both `UpperLeg` bones are popped (torn off at the hip, as `Leg.L/R` on zombie_b), `proc_crawl` lays the model prone with `_crawl_pose`, and `ZombiePose.crawl` lifts the head. Because the human Walk clip already holds the arms forward (`arms_baked`), the pose only adds an alternating claw on `UpperArm.L/R` (`CRAWL_ARM_AXIS` / `CRAWL_ARM_BASE` / `CRAWL_ARM_SWING`, 0.45 rad) and a small `Torso` roll.
- Capture: `--v1030shots=<dir>` lays two men, a woman and a cartoon crawler prone in the diner (front and side shots, then a 20-frame live clip).
- Checked: GUT 550/550, `--check` 185/0, `--sim=10` 4 runs all reached round 11 with 0 downs (stuck respawns 0/0/2/0). Not tried on a phone. The crawl was judged from renders only; the claw axis on the UE-style arm is a first guess and may need tuning once someone sees it move in play.

## v10.29 notes

Sharper zombies, softer glow (10.29.0 / code 39). `HordeLook.sharp` (default on) adds procedural face parts (brow, sockets, nose, ears, jaw, teeth), extra outfit marks per archetype, a larger head bone scale (0.94 vs 0.76), and one shared subtle skin normal. The Brute magenta head halo is smaller and lower alpha, and rim strength drops for everyone including the special. Cyan eyes stay bright. `HordeLook.sharp = false` restores the v10.27 look for captures. No balance, hitbox, speed, window-climb or entry-gate changes. No zombie guide file. Human bodies (v10.28) skip `_face_detail` (their faces are in the mesh) and the head lift (`ZombiePose.head_lift` false: their clips already hold the head up); they do get the `sharp_details` outfit marks, which pass through `_human_dye`, and the softer rim. The capture is `--v1029shots=<dir>` (cartoon bodies only, `variant = "zombie_a"`).

## v10.28 notes

- Walkers and sprinters use `HumanModel` (crawlers and specials stay on zombie_a: the Crawl clip and the special accents are fitted to it) (variants `human_m`, `human_f`; `UndeadLook.pick_variant`, `WOMEN_SHARE` 0.45, toggle `UndeadLook.humans`). `ModelLib.character` hands human variants to `HumanModel.build`, which instances `assets/models/humans/human_{m,f}.scn`, keeps one hairstyle (`HAIR`, men can be bald) and adds an AnimationPlayer with `human_anims.res`.
- Those files are generated by `tools/build_humans.gd` (run: `godot --headless -s tools/build_humans.gd -- <dir with UAL1.glb and UAL2.glb>`). It merges body, outfit and hair onto the base skeleton, renames the UE-style bones to the game's rig names (`RENAME`: pelvis->Hips, spine_01->Abdomen, spine_03->Torso, neck_01->Neck, clavicle/upperarm/lowerarm/thigh/calf/foot -> Shoulder/UpperArm/LowerArm/UpperLeg/LowerLeg/Foot.L/R; spine_02 and hands keep their names) in the skeleton and every Skin, so gibs, ragdolls, gore and ZombiePose need no changes. It also removes body triangles under the clothes: a vertex is covered when a ray along its normal hits the rest-pose outfit within 9 cm outward or 5 cm inward (the outfits were cut for the slimmer Regular bodies, so tight cloth can sit just inside the Superhero skin). About half the body triangles go (m 6149 of 12566 kept, f 6318 of 12812). Covered vertices of kept triangles are tucked 3 cm in. LODs are regenerated.
- Clips (`CLIPS`): Walk Zombie_Walk_Fwd, Idle Zombie_Idle, Punch and Idle_Attack Zombie_Scratch, Rise LayToIdle (unused so far), HitReact Hit_Chest, Death Death01, Run Jog_Fwd, Run_Arms Sprint, Run_Attack Punch_Cross. Only rotation tracks are kept, plus the pelvis position, so each body keeps its own proportions.
- Rot is baked into the albedo maps by `tools/gen_human_rot.py` (Pillow + numpy, deterministic seeds). `Zombie._human_mat` only nudges skin with half of the grim palette (`human_tint`), adds the grime detail and the faint fill, and tints the light-grey hair maps with `HUMAN_HAIR`. The real Eyes mesh takes the eye material (no floating spheres). `ZombiePose.arms_baked` skips the arm reach layer (the clips already hold the arms out) and the hunch is halved (`HUMAN_HUNCH`). Heads are not shrunk (`UndeadLook.head_scale_for`). The rim overlay gets `wound_scale` 2.6 (`HUMAN_WOUND_SCALE`) because the human meshes are in metres, and human bodies start at wound level 0 (their textures already carry dried blood).
- Not done (fixed in v10.30: humans now use the procedural crawl): no Crawl clip, so `can_crawl()` was false for humans. Rise from the ground still uses Idle plus the pose lift (LayToIdle is in the library for later). Not tried on a phone: each body is about 6k skin + 13k cloth + 1-3k hair triangles before LOD, more than the cartoon bodies (8k / 3.5k), so watch the frame rate on big rounds.
- Renders used to tune it: xvfb + opengl3, diner light. The menu diorama shows humans too when `UndeadLook.humans` is on.
- With `HordeLook` on, a human still gets its archetype (height/build `archetype_scale`, `archetype_hunch` times `HUMAN_HUNCH`), the cyan eye material on its own eyeballs and the magenta rim. `Zombie.FIT` has `human_m`/`human_f` entries (measured from the rest pose), so `HordeLook.archetype_parts` fits them. `Zombie._human_dye` then drops the big coat/skirt shells (height >= `HUMAN_SHELL_MAX_H` 0.1: they read as humps over the real clothes) and dyes the real shirt/arms and trousers with those shells' colours (`dye_mat`, `human_dye_color` lifts the brightest channel to 0.7 so the cloth folds stay visible). Caps, hair domes, the mohawk, spikes, belts, badges, ties, aprons and blood patches stay; hip patches sit 5 cm further in (`HUMAN_HIP_INSET`). The undyed material is kept in the mesh meta `undyed_<surface>` so a later `set_archetype("")` restores it.
- Capture mode: `--v1028shots=<dir>` runs the v10.27 review with walkers/sprinters as humans (men and women alternate by skin index) and adds two close shots.
- Bot sim (`--sim=10`, 6 runs each, branch vs main 0d294ca): all runs reached round 11 with 245 kills and 0 downs on both. Stuck respawns branch 3/0/2/3/0/0, main 0/0/0/2/0/0 (one of the branch ones was a zombie_b bloater, so the unstick logic itself is shared; worth watching). Points vary a lot run to run on both (branch 5580-18795, main 1660-19545).

## v10.27 notes

- Varied horde (`HordeLook`): 8 distinct townsfolk walker archetypes (`laborer`, `nurse`, `business`, `farmer`, `punk`, `waitress`, `mechanic`, `elderly`) with varied height/build/hunch, grey-green decayed skin tints, hats/hair/accessories (magenta mohawk, trucker cap, nurse cap, waitress apron/cap, grey hair bun, loose red tie, shoulder spikes), and dried blood stains. `Game.spawn_zombie` tracks `_last_archetype` via `HordeLook.pick_archetype` so consecutive spawns in a wave do not duplicate archetypes.
- Roster additions (`ZombieTypes`): added `crawler` (spawns legless/low from round 3, hp 0.55x, speed 0.65x, dmg 0.65x, +25 pts) and `special` (glowing anomalous infected from round 5, hp 1.35x, speed 1.25x, dmg 1.1x, +80 pts, boosted cyan/magenta rim + emissive chest/shoulder accents). `brute` restyled into dark navy-steel plates with cyan eyes and magenta weak-head glow.
- Consistent neon horror palette across all types: cyan `#00E5FF` eyes + magenta `#FF2BD6` rim overlay (`zombie_rim.gdshader`), shared material/mesh caches for mobile low-preset performance. `HordeLook.enabled = false` restores the v10.26 look for before/after captures.
- Capture mode: `--v1027shots=<dir>` (lineup, before/after crowd on high, crowd on low, 45-frame clip).

## v10.26 notes

- Diner stairs: the floor-side DOWNSTAIRS signs moved up from `UPPER_Y + 1.2` to `UPPER_Y + StairLook.DOWN_FLOOR_Y` (1.45). Same x and z, so the separation from the UPSTAIRS signs is vertical. Lowering them (tried 0.55) drops them onto the stair opening and makes the overlap worse. Raising them to 2.05 clears the mid-distance overlap but pushes them into the objective plate at spawn. 1.45 alone still leaves the right UPSTAIRS sign crossing the bottom of the right DOWNSTAIRS sign at mid distance, so the UPSTAIRS signs also moved down from y 2.75 to `StairLook.UP_Y` (2.05). Together they leave a clear vertical gap on the walk-up, and the spawn DOWNSTAIRS signs stay readable just under the objective plate.
- Health number: `HpLook` draws a dark plate (#0B0F1A, alpha 0.82, cyan edge) as the `normal` stylebox of `hp_lbl`. `hud.gd` `_apply_hp_look()` applies it once. `HpLook.enabled = false` restores the v10.25 look.
- Capture mode is still `--v1025shots=<dir>` (VOZ_PRESET, VOZ_TOUCH).

## v10.25 notes

- Objective line: `ObjectiveLook` (sizes 28 desktop / 32 touch, old 20; plate #0B0F1A at 0.74 alpha, cyan edge). `hud.gd` `_apply_objective_look()` runs each frame from `_process`; the plate is drawn by a separate full-rect `obj_plate` Control placed just before `obj_lbl`, so it stays behind the text. `ObjectiveLook.enabled = false` restores the v10.24 look (capture toggle).
- Diner stairs: each stair head gets a second DOWNSTAIRS Label3D on the diner-floor side (`Vector3(x, UPPER_Y + 1.2, UPPER_Z1 + 0.12)`, rotation 0, size `StairLook.DOWN_SIZE` 110). It is not a billboard, so it is only seen from the floor. The original upper-floor sign is no longer a billboard when `StairLook.far_readable` is on, so its back is not drawn toward the floor. `StairLook.apply_far()` flips both for captures. The floor-side sign is only built when far_readable is true at map build (default).
- Capture mode `--v1025shots=<dir>` (VOZ_PRESET, VOZ_TOUCH).

## v10.24 notes

- Downed announcement: new `BannerLook.Kind.STAND` (magenta; `stand_split = false` restores the old red-pink). `game.gd` sends LAST STAND / DOWN with it. The BLEEDING OUT plate stays `BannerLook.DANGER`.
- Diner stairs: `StairLook` (nosing material, sign size/colour). Nosings are batched through `kit.box` (returns void). Signs are billboard Label3Ds. `StairLook.enabled` only applies at map build.
- Crate: `CrateLook` + `CrateNode.name_lbl` at y 3.3, above the two-line MYSTERY CRATE sign (y 2.3); shown by `_show_name()` on reveal, hidden in `close()`.
- Capture mode `--v1024shots=<dir>` (VOZ_PRESET, VOZ_TOUCH).

## v10.23 notes

- Diner second floor: constants in `FacilityMap` (DINER_H 7.6, UPPER_Y 3.6, UPPER_Z1 -3, STAIR_Z0 3, STAIRS [-5.5, -1.4], STAIR_W 1.5); built in `_build_diner_upper()`. Each stair is one smooth ramp collider (31 deg) with visual treads and stepped colliders below it (never above the ramp), so walking is smooth and nobody walks into the underside. The railing is a collider with gaps at the stair heads.
- Both stairs are west of x = -0.65 on purpose: the self-check capsule routes (east door -> centre at z 0, centre -> north door at x 0) must stay clear. Moving a stair east of the centre line breaks "both escape loops are clear".
- `roof(..., top)` takes a height now; `ceiling_y(x, z, upstairs)` and `lamp_y` place lamps (hung 2.4 m below a > 5 m ceiling on a rod, `_drop`). `UPPER_LAMPS` add two upstairs. Scenery: the overturned table and a chair moved to the south half, the counter banner dropped to 2.75 m (under the deck), rooftop plant uses DINER_H.
- Bot sim (`--sim`) not re-run: the bot may now path upstairs and behave differently.
- Verification on feat/v10.23-diner-upper: GUT 498/498, --check 185 passed 0 failed. Rendered (xvfb + opengl3). Not tried on a phone.

## v10.22 notes

- Touch layout: `TouchLayout.ARC` (ring 1 ads/reload/jump/crouch, bigger; ring 2 use 160 deg r56, grenade, knife, swap, gadget) and the new `TouchLayout.LEFT` (sprint, skill: x from the safe left, y up from the safe bottom, at 720p). At 1280x720: USE at (765, 476), left edge 700; skill right edge 232. `PromptLook.TOUCH_BTN_RIGHT_X` is now 700; `test_v10_22` measures the prompt-band margins from the real layout at 1280 and 1600 wide, so re-run it after any layout change.
- Stick sprint: `TouchControls.stick_sprint_state` (pure): starts at >= 1.25 stick radii and within ~37 deg of straight ahead, holds while forward deflection >= 0.55; cleared on release and `reset()`. Player ORs it into `sprint_key`.
- test_v7 thumb-reach test now checks USE instead of the ability (which moved left).
- Verification on feat/v10.22-touch-layout: GUT 494/494, --check 179 passed 0 failed. Rendered at 1600x720 (xvfb + opengl3). Not tried on a phone: thumb reach is the open question.

## v10.21 notes

- Grim undead: everything is in `UndeadLook` behind `UndeadLook.grim` (static toggle, default on). `Zombie._skin_mat` swaps `albedo_texture` for `UndeadLook.corpse_tex(src)` (Image.adjust_bcs: brightness -0.2, contrast 1.08, saturation -0.72; cached per texture; returns the source if the image cannot be read) and uses `GRIM_SKINS` for walkers/sprinters/coursers. Brutes/Wardens/Bloaters keep the old tints because their type tint would push them under the v7.1 0.42 luminance floor (GUT test_v7_1 pins it).
- Head size: `ZombiePose.head_scale` (from `UndeadLook.head_scale`, 0.76 for walkers and sprinters) scales the Head bone after the clip each frame. The hit zone (`ZombieTypes.STANDING_HEAD_Y` 1.45, the neck) is unchanged, so headshots still count from the neck up.
- Hats: `UndeadLook.keeps_part` skips "dome" and "brim" parts in `_outfit`; `has_hat()` follows. Cloth: `grim_cloth` (sat x0.55, value x0.62), no emissive stripes. Bodies: `body_scale` (walkers 0.9/1.03/0.9, sprinters 0.78/1.05/0.78). Fill 0.06 (was 0.12). Rim starts at wound level 1.
- Old tests updated: test_v7_14 rim level, and the hat test runs with grim off.
- Renders (xvfb + opengl3, neutral light and game light) were used to tune it; `docs/v10_21_undead_after.jpg` is one (neutral light). Not checked on a phone.
- Limit: the meshes are still the Quaternius CC0 low-poly bodies (one rounded cartoon, one blocky). A real change of silhouette needs different models (rigged, with Walk/Run/Attack/Death clips and the same bone names, or a remap of `FIT`, `ZombiePose` bones and gib bones).

## v10.20 notes

- Gunshots: `ShotSounds` (scripts/rules/shot_sounds.gd) maps a viewmodel model to sound ids; `Player.try_fire` plays `ShotSounds.pick(model, randi())` (the old `Player.SHOT_SOUND` const is gone). Files: `shot_<gun>_v49_<1..3>.wav` from `tools/gen_audio_v49.py` since v10.49 (was v19) (deterministic seeds; re-run to regenerate). Toggle `ShotSounds.enabled` for old-vs-new.
- Measured with an FFT (power share by band, <150 / 150-600 / 600-2k / 2-6k / >6k Hz): old pistol 90/4/5/1/0, new pistol about 15/31/21/24/9; old rifle 93 % under 150 Hz, new 12 %. Shotgun keeps the most low end (about 36 %). Nobody has listened to them on a phone yet; tune `GUNS` in the generator if they are too bright or too loud.
- Sfx.MAX_VOICES (4) is per id, so three variants allow up to 12 overlapping shots of one gun; the SMG tail is short (0.32 s) to keep bursts clean.

## v10.19 notes

- Boarding on touch: the reported "board button doesn't work" was the prompt. The v10.14 plate looked like a button, but a touch there fell through to the move stick (the plate is in the left half). `TouchControls.prompt_rect` (set by `Hud._draw_deco` from `Hud.prompt_chip_rect()`) makes the chip a USE target in `_button_at`, grown by `PromptLook.TOUCH_HIT_PAD`; ignored in the layout editor and when no prompt is shown. Not reproduced on a phone: the headless probe showed the USE button itself works.
- Prompt chip: `PromptLook.pill` (toggle; off = the v10.14 box and "[USE]/[E]" text). `chip_rect` adds `BADGE_W` on the left; the touch label wraps `TOUCH_W - BADGE_W` wide and is shifted right so the chip keeps the v10.16 span (GUT pins it). The desktop label is offset `BADGE_W / 2` so the chip stays centred. Hold ring uses `Player.USE_REPEAT` (0.45 s, was a literal).
- Headless input note: a headless window is tiny, so `Input.parse_input_event` positions are scaled ~20x by the stretch transform. Use `get_viewport().push_input(e, true)` (as the self-check does) to send viewport coordinates.
- Verification on fix/v10.19-boarding-prompt: GUT 471/471, --check 177 passed 0 failed. Renders (xvfb + opengl3) of the chip on desktop 1280x720 and touch 1600x720 looked right; not run on a phone.

## v10.18 notes

- Hit markers: `HitLook` (scripts/rules/hit_look.gd) colours by `GunFeel.Mark`; `Hud._draw_center` draws outline + marker + kill ring; `Hud.hitmarker` sets the duration from `HitLook.duration`. Toggle `HitLook.enabled`.
- Damage arcs: `DamageLook` (radius snap-in, width, colour); `Hud._draw_center` draws the under-stroke and arc. Toggle `DamageLook.enabled`.
- Downed plate geometry: `LastStandLook.LABEL_Y` 34, `BAR_DY` 32, `PAD` 6 (plate 2..84 px from centre; info line top at 94). A GUT test keeps an 8 px gap. The downed banners are short ("LAST STAND", "DOWN", 1.8 s) because the plate carries the status text.
- Touch banners: `BannerLook.touch_fit` returns size + lines (one line at 64/52/44, else two lines at 44/40); `band_height` and `centre_y` grow the band upward so it stays above the timer chips. Toggle `BannerLook.touch_wrap`.
- Captures: `--v1018shots=<dir>` exists (VOZ_TOUCH=1 for touch) but was not run this cycle: the shared box had a load average of 150-220 and under 1 GB free, so every capture timed out. Run it before relying on the visuals.
- Verification on feat/v10.18-polish: GUT 464/464, --check 170 passed 0 failed.

## v10.17 notes

- Banners take an explicit kind: `hud.banner(text, dur, BannerLook.Kind.X)`. AUTO (the default) still guesses from keywords, but a GUT test fails if `game.gd` or `crate_node.gd` has a banner call without a kind. Round banners use `WaveSequence.banner_kind(round)`.
- Touch banner: `Hud._place_banner` confines it to `BannerLook.TOUCH_X0..TOUCH_X1` (300..870 on the 1280x720 design; the knife button starts at ~891, the perk chips end at ~285) and fits the font with `BannerLook.fit_line`. Toggle `BannerLook.touch_confine` for old-vs-new captures.
- Info line: `PromptLook.fit_text` tries the sizes, then the first sentence (+ ellipsis), then whole words (+ ellipsis) at the smallest size. Sizes are `INFO_SIZES` [24, 20, 17] and `TOUCH_INFO_SIZES` [22, 19, 16]; nothing renders under 16 px.
- Downed: `LastStandLook` + `Hud._place_stand` / `_draw_stand_plate`. It reuses the prompt slot (+40 from centre) because `Game._update_prompt` clears the prompt while downed; on touch it uses the centre band. Plate stays between the timer chips and the info line (GUT pins it). Toggle `LastStandLook.enabled`.
- Captures: `--v1017shots=<dir>` (VOZ_TOUCH=1 for the touch banners, hint and downed).
- Verification on feat/v10.17-polish: GUT 451/451, --check 170 passed 0 failed. Sims: /workspace/voz-shots/v10_17/inst/status.txt.

## v10.16 notes

- Banners: `BannerLook` (scripts/rules/banner_look.gd) picks a kind from the banner text (GOOD words first, then DANGER words, then "round", else INFO). `Hud.banner` sets the colour; `Hud._draw_banner_band` draws the band in `banner_band` (added before `banner_lbl`). When you add a banner string, check which kind it lands in. Toggle `BannerLook.enabled` for old-vs-new captures.
- Info line: `Hud.info` calls `_fit_info`, which picks the first size in `PromptLook.INFO_SIZES` (touch: `TOUCH_INFO_SIZES`) whose wrapped height fits `PromptLook.info_avail` (gap to the gadget slots at `SLOTS_TOP_Y` = 155). Desktop box is `INFO_W` 1100 px wide. Toggle `PromptLook.fit_enabled`.
- Touch: plate band is `TOUCH_W` 330 px centred `TOUCH_DX` -158; `touch_plate_span()` is pinned by a test to keep `TOUCH_MARGIN` 24 px from `TOUCH_BTN_LEFT_X` / `TOUCH_BTN_RIGHT_X` (measured on a 1280x720 capture; if TouchLayout moves buttons, re-measure). The touch prompt font also fits (22 / 19 / 17).
- Captures: `--v1016shots=<dir>` (VOZ_TOUCH=1 for touch). A stale `.godot` cache in a baseline tree needs `godot --headless --import` before captures, or scripts fail to parse.
- Verification on feat/v10.16-polish: GUT 437/437, --check 170 passed 0 failed. Sims: /workspace/voz-shots/v10_16/inst/status.txt.

## v10.15 notes

- Points popups: `PopupLook` (scripts/rules/popup_look.gd) tiers by gain (50 / 100 thresholds); `Fx.points_popup` builds the Label3D (pop-in + rise); `Game._pay` calls it. `Hud.pop_color` shares the colours. Toggle `PopupLook.enabled` for old-vs-new captures.
- Centre-screen stack (720 px design height, offsets from screen centre): timer chips bottom `PowerBarLook.bars_bottom_y()` ~ -26, prompt plate centre `PromptLook.PROMPT_Y` 46, info line top `PromptLook.INFO_TOP_Y` 94, weapon slots from ~152. GUT tests pin the gaps; keep them if you move anything.
- Touch: `Hud.set_touch_layout` wraps prompt + info line into `PromptLook.TOUCH_W` (390 px) centred `TOUCH_DX` left of centre so the right-hand button cluster does not cover them; the plate measures wrapped text.
- Captures: `--v1015shots=<dir>` (desktop) or with `VOZ_TOUCH=1` (touch; sets args["touch"] before start_game). Popup clip frames in <dir>/clip.
- Verification on feat/v10.15-polish: GUT 426/426, --check 170 passed 0 failed. Sims: /workspace/voz-shots/v10_15/inst/status.txt.

## v10.14 notes

- Prompt plate: `PromptLook` (scripts/rules/prompt_look.gd) colours by the text from `Game.price_text` ("(need N more)" = unaffordable, " points" = affordable); `Hud._draw_prompt_plate` draws the dark plate in the `prompt_plate` Control added before `prompt_lbl`. If you change price_text wording, update PromptLook (a GUT test pins it).
- Ammo warning: `AmmoLook` states OK / LOW / EMPTY_MAG / DRY; Hud applies colour and a modulate pulse. The sidearm auto-reloads at 0 rounds, so EMPTY_MAG ("RELOAD") is only briefly visible in practice.
- The game has five perks (Perks.ALL); a GUT test keeps the full chip list inside the top-right quarter.
- Capture toggles: `PromptLook.enabled`, `AmmoLook.enabled`. Captures: `--v1014shots=<dir>` (stands the player at the first wall gun; clip frames in <dir>/clip).
- Verification on feat/v10.14-polish: GUT 413/413, --check 170 passed 0 failed. Sims: /workspace/voz-shots/v10_14/inst/status.txt.

## v10.13 notes

- Timer chips are bigger: `PowerBarLook` SLOT_W 300, BAR_H 16, TEXT_SIZE 30, CHIP_W/H 760x64 (the `pu_bars` Control). Keep two chips inside CHIP_W (a GUT test checks it).
- Perk chips: `PerkChipLook` numbers, `Hud._draw_perk_chips` draws in the `perk_chips` full-rect Control using `perks_lbl`'s position, size and alignment (so the touch layout still works). The label text is blanked while `PerkChipLook.enabled`.
- Captures: `--v1013shots=<dir>` (same Double Pay / One Touch setup as `--v1012shots`, so main-tree vs branch shots pair up; clip frames in <dir>/clip).
- Verification on feat/v10.13-polish: GUT 402/402, --check 170 passed 0 failed. Sims: /workspace/voz-shots/v10_13/inst/status.txt.

## v10.12 notes

- Timer chips: `PowerBarLook` (scripts/rules/power_bar_look.gd) numbers; `Hud._draw_pu_bars` draws them in the `pu_bars` Control (the old `pu_lbl` text stays as the fallback when `PowerBarLook.enabled` is false). Bar colour comes from `DropLook.pillar_color`.
- Wall-frame colour: `WallBuyLook.tint(points, price)`; `FacilityMap.wall_frames` entries are now [material, phase, weapon id] and the per-frame loop prices the gun (ammo price when owned).
- Capture toggles: `PowerBarLook.enabled`, `WallBuyLook.affordance`. Captures: `--v1012shots=<dir>` also writes clip frames to <dir>/clip (ffmpeg them into a GIF/MP4).
- Verification on feat/v10.12-polish: GUT 394/394, --check 170 passed 0 failed. Sims: /workspace/voz-shots/v10_12/inst/status.txt.

## v10.11 notes

- Pillar colour: `DropLook.pillar_color(id)` (per-id saturated hues, <= 0.95 per channel). Never multiply a colour above 1.0 for an additive material or it clips to white; One Touch's own drop colour is near-white, so pillars do not use it. Core (`DropBeam`) plus soft glow (`DropGlow`) plus floor ring (`DropRing`); `_update_drops` animates them.
- Wall-gun frames: `WallBuyLook` numbers, `FacilityMap._wall_buy` builds four "WallFrame" bars, `wall_frames` breathes their alpha each frame. Godot renames duplicate node names (@WallFrame@N), so find them with the pattern "*WallFrame*".
- Capture toggles: `DropLook.enabled`, `WallBuyLook.enabled`. Captures: `--v1011shots=<dir>` (run with `--fixed-fps 30`).
- Verification on feat/v10.11-polish: GUT 385/385, --check 170 passed 0 failed. Sims: /workspace/voz-shots/v10_11/inst/status.txt.

## v10.10 notes

- Power-up pillar: `DropLook` (scripts/rules/drop_look.gd) numbers; `Game._spawn_drop` adds a "DropBeam" additive cylinder, `_update_drops` grows and fades it in. Collect calls `Fx.pickup_burst`.
- `Fx.pop(at, color, end_scale)` is the generic neon bloom (group "fx_pop"); `kill_pop` uses it. `Fx.clear_transients()` frees pops, spark emitters and gibs; captures call it between shots so effects never carry over.
- Capture toggles (static, default on, never changed by gameplay): `Fx.kill_flash_on`, `WindowBarricade.light_pop_on`, `DropLook.enabled`.
- Captures: `--v1010shots=<dir>` (run with `--fixed-fps 30`, VOZ_PRESET=high|low). Outputs /workspace/voz-shots/v10_10/after/<preset>; pair images in compare/.
- Verification on feat/v10.10-polish: GUT 376/376, --check 170 passed 0 failed. Sims: /workspace/voz-shots/v10_10/inst/status.txt (alternating main/branch via alt.sh, progress watchdog simrun.sh).

## v10.9 notes

- Sim is game-time based: `bot_driver.gd` advances on the physics dt under `--fixed-fps 60`. `ROUND_STALL` = 600 s of game time per round (exit 3, "[sim] STALL"). `[hb]` heartbeat every 30 game-seconds. Run with a progress watchdog (kill only when the log stops growing), not a fixed timeout. Example: /workspace/voz-shots/v10_9/simrun.sh. Under load, SIGSTOP/SIGCONT a running sim to free the CPU for GUT; game-time results are unaffected.
- Rebuild flash: `flash_plank` adds an OmniLight pop (`FLASH_LIGHT` 2.6, range 2.4) that fades with the overlay. It increments `flash_count` and emits `plank_flashed`. Captures set `WindowBarricade.capture_hold` and wait on `flash_count` (main.gd `_flash_peak`). Gameplay keeps hold 0.
- Kill flash: `Fx.kill_pop`, an additive billboard bloom, called from `kill_burst`.
- Captures: `--v109shots=<dir>`, run with `--fixed-fps 30` so tweens advance per frame.
- Verification on feat/v10.9-polish: GUT 368/368, --check 170 passed 0 failed. Sim: see the PR body; the box load average was 95-170.

## v10.8 notes

- Nightcourser head height: `ZombieTypes.COURSER_HEAD_Y` = 0.32 m, inside its 0.7 m capsule (`COURSER_BODY_H`). Before this, `head_y()` returned 1.45 x scale_y (1.04 m) for coursers, so the bot's aimed shots and player headshots went over them. This was the likely cause of round-5 deaths with only 3 coursers nearby. Hit zones: courser head above 0.22 m, body below.
- `CourserModel` adds an additive billboard "EyeHalo" (magenta) for readability.
- Self-check: "a shot at a courser's head lands". GUT tests: tests/test_v10_8.gd.
- Verification on feat/v10.8-polish: GUT 363/363, --check 170 passed 0 failed. Bot sim batch NOT run: the shared box load average stayed 39-55 (other agents), so runs would only time out. Run `--sim=10` x10 on main and on the branch when the load is under ~10.

## v10.7 notes
- Pack rounds: the v10.6.1 deaths (2 of 10 sims, both round 10) showed 6-7 coursers within 1.1 m with the room over the cap of 5; those were MAX_WAIT releases late in an 80 s pack round. `WindowClimb.INSIDE_HARD_CAP_PACK` (6) now blocks even the MAX_WAIT release on pack rounds. Bot sim after: incomplete because the shared box was overloaded (load average 85-121 from other jobs): 3 of 3 completed runs before the death reached round 11 with 0 downs, 1 run died on round 5 (first pack round), 2 runs hit the 400 s timeout in rounds 9 and 8 (non-pack rounds) and 4 were not run; the 9-of-10 target is not yet shown.
- Rebuild pulse: `WindowBarricade.FLASH_ALPHA/HOLD/FADE` + `Fx.rebuild_burst`. Kill sparks: `Fx.kill_burst` (counter `kills_burst` for the self-check).

## Verification (last run on v10.7.0, branch feat/v10.7-polish)
- Unit tests (GUT): 357 pass headless.
- Scene self-check (`--check`): 169 pass, 0 fail.
- Bot sim `--sim=10`: incomplete because the shared box was overloaded (load average 85-121 from other jobs): 3 of 3 completed runs before the death reached round 11 with 0 downs, 1 run died on round 5 (first pack round), 2 runs hit the 400 s timeout in rounds 9 and 8 (non-pack rounds) and 4 were not run; the 9-of-10 target is not yet shown.
- Never installed or run on a device.

## Verification (previous: v10.6.1, branch feat/v10.6-polish)
- Unit tests (GUT): 352 pass headless.
- Scene self-check (`--check`): 168 pass, 0 fail.
- Bot sim `--sim=10`: 8 of 10 runs reach round 11 (245 kills, 0 downs); 2 die on round 10.
- Never installed or run on a device.

## Verification (previous: the merge of v10.5.0 with these repo files)
- Unit tests (GUT): 339 pass headless.
- Scene self-check (`--check`): 159 pass, 0 fail (3 consecutive runs).
- `scripts/build.sh`: syntax-checked; its test stages mirror CI. Its own export stage has not been run anywhere (CI runs the equivalent steps inline and uploads the `victor-zombies-apk` artifact).
- Never installed or run on a device. Frame rate, audio output, thermals and touch feel are unmeasured.

## Next
1. Install a CI-built APK on a phone and check the Settings screen, Save log file output and the frame/resolution options.
2. Play the Extra guns pool across rounds 1-15 and tune weights and prices.
3. Run `scripts/build.sh` end to end once on a machine with the Android SDK and export templates.
