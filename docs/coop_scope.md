# Co-op scope (v11+): VictorOps Zombies

Status: **approved by the owner on 2026-12-29 with all six recommended choices** (section 9): local Wi-Fi
first, one phone hosts, 2 players first, join by IP or QR code, per-player points, teammate revive plus
spectate. **M1 is done in v10.33** (one process, no network). **M3 is done in v10.36** (buying, doors, the
crate and power-ups from the joining phone; see below). **M2 is done in v10.35**: the owner said yes to
the INTERNET permission on 2026-12-30, and two phones on one Wi-Fi can now play together (join by typing the
host's address; the QR code moves to M4 because scanning needs the camera). **M4 part 1 is done in v10.39**
(reconnect, and QR join with the camera permission the owner approved). Single-player polish continues in
parallel and is never blocked by it.

### M4 part 1 as built (v10.39): reconnect and QR join

The owner said "Build both" on 2026-12-30 (reconnect, and QR join with the camera permission). The phone
pass itself (two real phones) is still the owner's to do.

- **Reconnect.** WELCOME now carries a per-player token and HELLO sends it back (`NetCodec.PROTOCOL` 4). ENet
  drops a silent phone after at most 8 s (`NetSession.PEER_TIMEOUT_MS`, both ends). On the host, a drop
  mid-match keeps that player for 90 s (`REJOIN_WINDOW`): it steps out of play (`Game.net_player_away`, out of
  `players`, hidden, no collision; a downed player counts as bled out and is back next round). The joining
  phone keeps its game on screen, says "Lost the host: reconnecting" and knocks every 2 s for 75 s
  (`CLIENT_REJOIN`). Let back in, it is re-sent every live zombie (same look seed), the world, and its own
  unacked spends and perks; its puppets that the host stopped mentioning were already dropped. After 90 s the
  host gives up and the player leaves as before. Not re-sent: power-up and gear cases dropped while it was
  away (they show only on the host until they expire).
- **QR join.** `QrCode` (scripts/rules/qr_code.gd) is a QR Code Model 2 encoder and decoder written for the game:
  versions 1 to 6, byte mode, levels L/M/Q/H, Reed-Solomon over GF(256). The host shows
  "VictorOps Zombies join <address>" (version 3, level M) under its address. `QrScan` finds the code in a
  picture (local threshold, finder squares, alignment square, perspective fix, mirrored try). `QrScanner` is the
  "Scan code" screen: it asks for the camera on Android, shows the back camera and reads a frame about three
  times a second on a worker thread. The CAMERA permission is on in export_presets.cfg and CI checks that the
  APK asks for exactly CAMERA, INTERNET and VIBRATE.
- Checked: every code the game made (5 texts, 8 masks, versions 1 to 5, all levels) is read by OpenCV 5.1;
  the game's reader read 61 of 64 synthetic camera pictures (codes made by segno, rotated, tilted, blurred,
  noisy, unevenly lit, a quarter mirrored), where OpenCV read 48. `tools/net_sim.sh` adds a run where the
  joining copy goes silent for 12 s in round 2 and must come back and finish. **Not checked:** a real camera.
  Godot has read the Android camera since 4.5, but whether `CameraTexture.get_image()` gives pixels on a given
  phone is untested; if it doesn't, the screen says so and typing the address still works.

### Follow-ups as built (v10.38)

- The Workbench parts, the bench and the Pact Stone are shared machines now (the host runs them for the
  joining phone's player); WORLD also carries the parts found, built and taken, and the Pact step. The Gloam
  Harp goes to whoever takes it (GIVE). A sealed Pact now rewards every player in play (points, full ammo and
  the first missing perk); it used to reward only the host's player.
- A joining phone's Pulse, Fortify and Aegis are sent as EFFECT and done on the host: the Pulse stuns the
  host's zombies, Fortify boards every window and pays that player, the Aegis shields the host's copy of
  that player (`Player.net_aegis`). The Aegis is now per player: before, the host's shield also covered bot
  teammates.
- Upgrade Pak and gadget cases appear on both phones (GEAR_DROP / GEAR_PICKUP). The host decides who takes
  one; a pak boosts everyone, a gadget goes to the taker's bag. Kills keep a pak running on both phones.
- `NetCodec.PROTOCOL` is 3. Nothing is host-only any more. Not tested by the bots: the Workbench quest and the
  Pact Stone from the joining phone, and Fortify (the bots' character has a different ability).

### M3 as built (v10.36)

- Every machine is marked in `Game.add_interactable(..., net_kind)`. **Personal** ones (wall guns and ammo,
  perks, armour, the Tech Locker, the Forge, the Rift Bench) run on the phone that uses them; a joining phone
  sends the points it spent (SPEND, acked in the snapshot so its shown points never jump back) and its perks
  and armour (INV), which the host needs for health cap, self-revive and damage soak. **Shared** ones (doors,
  the generator, windows, the Mystery Crate) run on the host for that player (USE, checked for reach and
  for something to offer); the host sends the shared world back (WORLD: open doors, power, the Sealed Annex,
  the crate's state and spot) and the crate's gun to whoever took it (GIVE). Power-ups appear on both phones
  (DROP / PICKUP); the host decides who picks one up and both play its effect.
- **Still host-only in v10.36** (moved over in v10.38, below): the Workbench quest, the Pact Stone, the Pulse
  stun, the Aegis shield, Fortify repairs, and the Upgrade Pak and gadget floor drops.
- A Phantom crate refund now goes to whoever paid for the roll (it always went to the host before).
- Checked by `tools/net_sim.sh`: the joining bot opens a door through the host and buys its own rifle (the
  host takes the points), and a second short run knocks both players down so both phones end the match.

### M2 as built (v10.35)

- `scripts/rules/net_codec.gd` (`NetCodec`): the message format. Every decoder checks lengths, ranges and
  positions and drops anything malformed. `scripts/rules/net_interp.gd` (`NetInterp`): 100 ms interpolation
  plus the joining phone's estimate of the host's clock. `scripts/game/net_session.gd` (`NetSession`): ENet
  host or client, lobby, snapshots, moves, hits, spawns, kills, leave and end.
- The host opens UDP 27741 only while its lobby or match is open, takes one friend (2 players, the owner's pick),
  refuses joins once the match starts, and turns away a different game version.
- Both phones build the same map, quest spots and crate spots from the host's seed, and every zombie from its
  SPAWN message's look seed (the CI test compares every zombie's look on both sides).
- On the joining phone zombies are puppets (no AI, no health of their own); its hits go to the host, which
  checks them and pays that player. The host decides downs, revives, bleed-outs, spectating and game over.
- **Not in M2 (stage M3):** buying, doors, the crate, perks, power-ups and repairing windows on the joining
  phone. That phone shows a line saying so. Pausing on either phone opens the menu but the match keeps running.
- **Measured** (two headless copies on one machine, 10 bot rounds, 371 zombies): about **2.1 KB/s** down and
  **0.5 KB/s** up of payload per game second (ENet adds about 0.2 KB/s), largest snapshot 300 bytes. That is
  well inside the section 4 budget. Real Wi-Fi with loss and jitter is untested (M4). [Certain for the run,
  Guessing for phones]

Confidence labels: **[Certain]** read in the repo or a Godot fact I'm sure of, **[Likely]** strong inference,
**[Guessing]** an estimate to be measured.

## 1. Where the game is today

- **One player is wired in everywhere.** `Game.player` is a single `Player`; about 75 lines across the game read
  `game.player` or `.player` (zombie chase and swipe targeting in `zombie.gd`, the Bloater burst, HUD, gear HUD,
  crate, bot driver, self-check). [Certain]
- **The game runs one authoritative loop.** `Game._process` drives rounds (`round`, `to_spawn`, `spawn_cd`,
  `Rounds.zombie_count/health/speed`, `Rounds.MAX_ALIVE` = 24), spawns (`spawn_zombie`), purchases
  (`buy_door`, `buy_perk`, `buy_wall`, `buy_armor`), the mystery crate, power-ups, the quest and the Pact Stone. [Certain]
- **Downed state is solo-shaped.** `Player.is_downed` with `LastStand` (`BLEED_OUT` 10 s, `SELF_REVIVE` 6 s with
  Lazarus Fizz); without the perk a down ends the run. [Certain]
- **No networking exists.** No `MultiplayerPeer`, `@rpc` or ENet use in `scripts/`. The Android export has
  `permissions/internet=false`, `access_network_state=false` and `access_wifi_state=false`. [Certain]
- Zombie looks are random per spawn (variant, archetype, skin, hair roll); clients would see different zombies
  unless the host sends those picks. [Certain]

## 2. Recommended shape

| Decision | Recommendation | Why |
|---|---|---|
| Network | **Local Wi-Fi first** (same network), online later as its own decision | No server to run or pay for, no accounts, no personal data leaves the phones, lowest latency. |
| Transport | Godot **`ENetMultiplayerPeer`** (UDP) | Built into Godot 4 on Android with no plugin. WebRTC on Android needs the separate webrtc-native extension and a signalling server. [Certain] |
| Host model | **Listen server**: one phone hosts and runs the authoritative game; others join it | Reuses today's single authoritative loop; no dedicated server. Cost: the host phone does more work and its battery drains faster. [Likely] |
| Players | **2 at first**, design for up to 4 | Two phones are the realistic test set; 4 doubles bandwidth and the human-zombie draw load, which is untested on phones. [Guessing] |
| Joining | **Type the host's IP or scan a QR code** shown on the host | Needs only the INTERNET permission. Automatic discovery needs UDP broadcast, which on Android also needs `CHANGE_WIFI_MULTICAST_STATE` and a multicast lock. [Likely] |
| Points | **Each player earns and spends their own points** (classic round-based feel) | Doors are shared once bought; perks, guns and crate rolls are personal. |
| Down / revive | Teammate holds USE for 4 s to revive; bleeding out (30 s in co-op) puts you in **spectate** until the next round, then you respawn with the starting pistol; everyone down = game over | Classic co-op loop; Lazarus Fizz keeps its self-revive. |

## 3. Who owns what (authority)

- **Host owns:** round state and timers, zombie spawns, zombie AI and health, damage to players, doors and
  barricades, the crate roll, power-up drops, the quest and Pact Stone, each player's points (the host is the
  bank so purchases can't double-spend), revive and bleed-out timers, game over.
- **Each client owns:** its own movement and camera (sent to the host and relayed to others, with a host
  speed sanity check), its own input, its own HUD, sound and effects.
- **Shooting:** the client does its hit test locally (responsive aim on a phone) and sends
  `hit(zombie_id, part, damage)`; the host applies it if the zombie is alive and within range of the shooter.
  Co-op between friends, so this trusts clients a little in exchange for feel. [Likely the right trade]
- **Looks:** the host sends each spawn's variant, archetype, skin and hair roll, so every phone builds the same zombie.

## 4. Message budget (per client, 2 to 4 players)

Snapshots from host to each client, unreliable, 15 Hz:

| Item | Size | Count | Per snapshot |
|---|---|---|---|
| Zombie: id u16, position 3 x f32, yaw f16, state/anim u8, hp u16 | 19 B | up to 24 alive | 456 B |
| Remote player: id u8, position 3 x f32, yaw/pitch 2 x f16, flags u8, hp u8 | 19 B | up to 3 | 57 B |
| Header (tick, round, zombies left) | 8 B | 1 | 8 B |

About **520 B x 15 Hz = 7.8 KB/s** down per client at the worst case, plus reliable events (spawn, kill,
purchase, door, power-up, revive, about 50 to 200 B each, a few per second): **under 12 KB/s down**. Client to
host: movement at 20 Hz (about 20 B) plus hits and buys, **under 2 KB/s up**. ENet packet overhead is extra.
These are estimates from the field sizes. Measured in M2: about 2.1 KB/s down and 0.5 KB/s up (see the top of this file).

Clients interpolate zombies about 100 ms behind the newest snapshot, so motion stays smooth on Wi-Fi jitter.

## 5. Revive and spectate loop

1. Player goes down: crawls slowly (as today), can still fire the starting pistol, 30 s bleed-out bar
   (10 s stays for solo).
2. A teammate within 1.5 m holds USE for 4 s; taking damage cancels it. Lazarus Fizz still self-revives in 6 s.
3. Bleed-out: the player drops their perks (classic), switches to a follow camera on a living teammate, and
   rejoins at the next round start with the starting pistol and the points they had.
4. Every player down or spectating at once: game over for everyone, shared results screen.

## 6. Rules that scale with players

- Zombies per round: `Rounds.zombie_count(round) * (1 + 0.5 * (players - 1))`, still capped at
  `MAX_ALIVE` 24 alive at once. [Guessing, to tune with the bot sim]
- Zombie health unchanged; Brute every `ZombieTypes.BRUTE_EVERY` rounds as today.
- Zombies chase the nearest living player (by path), re-picking every 2 s so they don't flip-flop.

## 7. Milestones

| Milestone | Work | Done when |
|---|---|---|
| **M0** | This plan | Done 2026-12-29: approved with the six recommended choices. |
| **M1** (done, v10.33) | Refactor to `Game.players` with a local player, no network. Zombie targeting, Bloater burst, HUD and bot driver use the player list. Bot sim runs 2 bot players in one game. | GUT and `--check` pass; `--sim=10` with 1 player matches today; `--sim=10 --players=2` clears 10 rounds. |
| **M2** | LAN transport: ENet listen server, lobby screen (Host / Join by IP or QR), join and leave, player and zombie snapshots, spawn-look sync. Adds the Android INTERNET permission (owner's yes needed, it is off today). | Two headless instances on one machine play 10 bot rounds over localhost in CI; measured bandwidth logged against section 4. |
| **M3** | Gameplay sync: purchases and per-player points, doors, crate, perks, power-ups, round state, revive and spectate. | Two-instance CI test covers buy, door, revive, bleed-out, game over. |
| **M4** | Phone pass: two real phones on one Wi-Fi network, frame rate with human zombies, latency smoothing, reconnect after a short drop. Optional automatic discovery (needs the multicast permission). | Owner plays a full match on two phones. |
| **M5 (separate decision)** | Online play: a relay or dedicated server (hosting cost, privacy notice, accounts or room codes). | Only if the owner wants it after M4. |

## 8. Risks

- **Phone performance.** Human zombies are heavier than the cartoon bodies and nobody has measured them on a
  phone yet; co-op adds players and more zombies. M1 should measure frame rate on the host first. [Likely risk]
- **Refactor reach.** About 75 single-player references; M1 is the largest change and must keep solo identical.
- **Android networking.** Some routers isolate Wi-Fi clients (guest networks), which blocks LAN play; the lobby
  should say so when a join times out. [Likely]
- **Permissions.** INTERNET was added in M2 with the owner's yes (2026-12-30). Nothing else was added; automatic discovery would need the multicast permission and a new yes.

## 9. Choices for the owner

1. **Network:** local Wi-Fi only first (recommended), or plan online play from the start?
2. **Host:** one phone hosts (recommended), or a dedicated server (costs money and upkeep)?
3. **Players:** start at 2 (recommended) or go straight to 4?
4. **Points:** each player has their own points (recommended), or one shared pool?
5. **Downed teammates:** teammate revive plus spectate until the next round (recommended), or keep solo rules?
6. **Joining:** type the host's IP or scan a QR code (recommended, fewer permissions), or automatic discovery?
