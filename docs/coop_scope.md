# Co-op scope (v11+): VictorOps Zombies

Status: **approved by the owner on 2026-12-29 with all six recommended choices** (section 9): local Wi-Fi
first, one phone hosts, 2 players first, join by IP or QR code, per-player points, teammate revive plus
spectate. **M1 is done in v10.33** (one process, no network). M2 adds the Android INTERNET permission, which
waits for the owner's separate yes. Single-player polish continues in parallel and is never blocked by it.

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
These are estimates from the field sizes, not measurements. [Guessing until measured in M2]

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
- **Permissions.** Adding INTERNET changes the app's permission list; the owner should approve it in M2.

## 9. Choices for the owner

1. **Network:** local Wi-Fi only first (recommended), or plan online play from the start?
2. **Host:** one phone hosts (recommended), or a dedicated server (costs money and upkeep)?
3. **Players:** start at 2 (recommended) or go straight to 4?
4. **Points:** each player has their own points (recommended), or one shared pool?
5. **Downed teammates:** teammate revive plus spectate until the next round (recommended), or keep solo rules?
6. **Joining:** type the host's IP or scan a QR code (recommended, fewer permissions), or automatic discovery?
