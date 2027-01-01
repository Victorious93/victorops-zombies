<div align="center">

<img src="assets/victorops-zombies-logo.jpg" width="260" alt="VICTOR ZOMBIES logo"/>

# VICTOR ZOMBIES

**First-person round-based zombie survival for Android and desktop, solo or two phones on one Wi-Fi (test), by Victorious Framework.**

<p>
  <a href="https://github.com/Victorious93/victorops-zombies/actions/workflows/godot.yml"><img src="https://img.shields.io/github/actions/workflow/status/Victorious93/victorops-zombies/godot.yml?branch=main&style=flat-square&labelColor=0B0F1A&logo=githubactions&logoColor=00E5FF&label=CI" alt="CI"/></a>
  <a href="https://github.com/Victorious93/victorops-zombies/releases"><img src="https://img.shields.io/github/v/release/Victorious93/victorops-zombies?include_prereleases&style=flat-square&labelColor=0B0F1A&color=00E5FF&label=release" alt="Release"/></a>
  <img src="https://img.shields.io/badge/license-GPL--3.0-FF2BD6?style=flat-square&labelColor=0B0F1A" alt="License"/>
  <img src="https://img.shields.io/badge/platform-Android%20%26%20Desktop-00E5FF?style=flat-square&labelColor=0B0F1A" alt="Platform"/>
  <a href="https://victorious-framework.pages.dev"><img src="https://img.shields.io/badge/Victorious-Framework-FF2BD6?style=flat-square&labelColor=0B0F1A" alt="Victorious Framework"/></a>
</p>

<p><a href="https://github.com/Victorious93/victorops-zombies/releases">Releases</a> · <a href="https://victorious-framework.pages.dev">Victorious Framework</a></p>

</div>

---

Original first-person, single-player (plus a Wi-Fi co-op test on the local network), round-based zombie survival for **Android** (first-class) and desktop. Engine: **Godot 4.7.2 stable**, GDScript only, Mobile renderer (GL Compatibility fallback). Version **10.18.0**, package `com.victorious.zombie`.

> This README is also the project's living guide: status, controls, architecture, how to run, export and verify, attribution, and what is left. The game has **never been installed or run on a device or emulator**; see the status table.

## Download

Pre-release test builds are on the [Releases page](https://github.com/Victorious93/victorops-zombies/releases). The newest source version is the first **Status** section below; versions without a tag here (v10.19 to v10.23 and v10.28 onwards) have no pre-release, but every push builds a release APK in CI and uploads it as the `victor-zombies-apk` artifact on the [Godot CI workflow](https://github.com/Victorious93/victorops-zombies/actions/workflows/godot.yml).

Tagged v10 pre-releases, oldest first (the v4 to v7.14 test builds are on the Releases page too):

- [`v10.1-gfx-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.1-gfx-test): graphics pass
- [`v10.2-gfx-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.2-gfx-test): graphics
- [`v10.3-features-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.3-features-test): features
- [`v10.4-zombies-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.4-zombies-test): undead and wave sequence
- [`v10.5-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.5-polish-test): entry, voices, atmosphere
- [`v10.6-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.6-polish-test): window climb, barricade read, embers, smoother voices
- [`v10.6.1-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.6.1-polish-test): entry gate fix for pack rounds
- [`v10.7-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.7-polish-test): pack balance, rebuild pulse, kill sparks
- [`v10.8-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.8-polish-test): Nightcourser hit height, eye halo
- [`v10.9-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.9-polish-test): rebuild light pop, kill flash, load-tolerant sim
- [`v10.10-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.10-polish-test): power-up pillars, pickup burst
- [`v10.11-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.11-polish-test): coloured pillars, floor ring, wall-gun neon frames
- [`v10.12-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.12-polish-test): power-up timer chips, wall-gun affordability colour
- [`v10.13-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.13-polish-test): bigger timer chips, coloured perk chips
- [`v10.14-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.14-polish-test): prompt plate, low-ammo warning
- [`v10.15-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.15-polish-test): tiered points popups, centre-screen HUD spacing
- [`v10.16-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.16-polish-test): coloured banners, touch prompt margins
- [`v10.17-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.17-polish-test): downed plate
- [`v10.18-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.18-polish-test): neon hit markers, damage arcs, tighter downed plate
- [`v10.24-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.24-polish-test): magenta downed banner, diner stair wayfinding, crate weapon name
- [`v10.25-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.25-polish-test): larger objective line, floor-side DOWNSTAIRS signs
- [`v10.26-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.26-polish-test): separate stair signs, plated health number
- [`v10.27-polish-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.27-polish-test): varied undead horde, crawler and glowing special

## Contributor & Agent Guides

- [`AGENTS.md`](AGENTS.md) — Project rules, Android spec, build/test commands, and report-back format.
- [`TASKS.md`](TASKS.md) — Concrete open tasks with acceptance criteria.

## Combat audio

Automatic fire sits lower in the mix. Consecutive shots alternate samples on the five conventional weapon families. A pellet spread or penetrating shot now plays each impact layer once, so a later headshot or kill still comes through.

For optional character lines, put short, dry, non-looping mono PCM WAV recordings in `audio/voices/rook/` or `audio/voices/hollis/` before Godot import and export. Use `reload.wav` for automatic reload on empty, `danger.wav` for low health and `ability.wav` for the character skill. Aim for 1–2 seconds per take. Missing clips are silent. The existing text remains. No microphone permission is needed.

## Status (v10.49.0 — new gun sounds)

**v10.49:** **Reworked gun sounds.** The pistol, SMG, rifle, shotgun and LMG shots are rebuilt (`tools/gen_audio_v49.py`): each one starts from the pressure shape of a real blast wave instead of a burst of noise, the rifle and LMG add a supersonic crack, the slide or bolt clatters after the shot, a close-microphone overload holds the body up, and the sound rolls back off the buildings of the street in slap echoes that fade darker. Still three variants a gun, as loud as before, and still made in code. The reload and action clicks (mag release, mag out, mag in, rack, bolt) are now cut from the recorded Meta audio pack the game already uses and credits. Not heard on a phone yet. Version **10.49.0** (code 59). Built on v10.48.

## Status (v10.48.0 — Static Wisps)

**v10.48:** The special rounds (round 5, then every 4 to 6 rounds) are now a Static Storm instead of a dog-like pack: Static Wisps, floating knots of crackling blue static, drift in through the windows and shock you up close. Shoot the bright core for a headshot; they burst into sparks with no body left behind. Clearing them still drops a Restock. Not tried on a phone yet. Version **10.48.0** (code 58). Built on v10.47.

## Last Service

The clocks in Victory Diner, the garage and the street checkpoint stopped at 3:17. Look up from the diner floor. Three empty chairs hang from the rafters, and a trail of wet bootprints runs up the plaster. Beyond the gate, a dead tree has split the courtyard fountain.

Ashgrove starts under cold silver fog that turns rusty as the rounds climb. High adds ground mist across the diner, alley, street and courtyard. The new scenery leaves the old routes, objectives and barricades in place.

## Status (v10.47.0 — a third gun)

**v10.47:** You still carry two guns, and a new tonic, Holster Brew (4000 points, needs power), lets you carry a third. Its machine is upstairs in the Victory Diner. Swap goes through all three guns; buying a fourth replaces the one in your hands. If you lose your tonics (getting yourself back up with Lazarus Fizz costs all of them), you drop the extra gun you aren't holding. Not tried on a phone yet. Version **10.47.0** (code 57). Built on v10.46.

## Status (v10.46.0 — Haven Dome)

**v10.46:** The Aegis Bubble is now the Haven Dome. Throw it down and a green force field forms over you for 10 seconds: zombies can't get inside, nothing hurts you while you stand in it, and you heal fast (from nearly dead to full before it ends). You can carry one at a time. In co-op, both phones see every dome and it protects whoever stands in it. Not tried on a phone yet. Version **10.46.0** (code 56). Built on v10.45.

## Status (v10.45.0 — recorded sounds)

**v10.45:** Most sound effects are now real recordings instead of sounds made by code: footsteps, shell casings hitting the floor, bullets and the knife hitting flesh, headshots and gore, the reload, the zombies' groans and attack calls, and a heavy lever for the main breaker. They come from Meta's free "Oculus Audio Pack 01" (CC BY 4.0), credited in How to play > Credits. The gunshots are still made by code for now. Not tried on a phone yet. Version **10.45.0** (code 55). Built on v10.44.

## Status (v10.44.0 — wounds instead of glow, real-looking hands)

**v10.44:** The undead no longer glow. The pink edge light and pink hair are gone (only the special keeps its pink), human zombies have darker corpse skin with no glow of their own, and every zombie shows dried wounds and bruises from the start, getting bloodier as you hurt them. Your first-person hands now look like hands: skin with knuckles and creases, in a dark jacket sleeve, instead of a single grey shape. Not tried on a phone yet. Version **10.44.0** (code 54). Built on v10.43.

## Status (v10.43.0 — Victor-Net terminals)

**v10.43:** The Tech Locker and the three armour racks are now Victor-Net computer terminals in the same spots. Press USE at one and a wheel opens: drag or scroll it to the item you want, then tap it or BUY. Every terminal sells each gadget by name (Sentry Pod, Aegis Bubble, Pulse Charge, 1500 each, so no more random pick), the three armour packs, and the next Vault Plating armour upgrade once the power is on. It closes with X or when you walk away. Not tried on a phone yet. Version **10.43.0** (code 53). Built on v10.42.

## Status (v10.42.0 — upstairs windows and a main breaker)

**v10.42:** Zombies now come in upstairs too: the Victory Diner has two upstairs windows with small balconies, and zombies climb onto the balcony, tear the boards off and vault in. The power switch next to the first room is gone. The alley box now just says the breaker is off, and a cable and signs lead to a main breaker lever in Hollis Auto Repair, which you hold to pull. Not tried on a phone yet. Version **10.42.0** (code 52). Built on v10.41.

## Status (v10.41.0 — health bar and buttons)

**v10.41:** The health bar is bigger, with your health number beside it and armour under it. It glows green while you heal and pulses red when you are low. Health now comes back slowly, about 7 seconds from low to full, once you have gone 3.5 seconds without a hit, so you can see it happen. The buttons for boarding windows, opening doors, buying and turning on power are now a dark card with a coloured icon and white text; the touch USE button shows the same icon. Not tried on a phone yet. Version **10.41.0** (code 51). Built on v10.40.

## Status (v10.40.0 — touch buttons out of the way)

**v10.40:** The grenade, gadget and knife buttons moved to a short column down the right edge, under your points, so the middle of the right side is free for aiming. The grenade and gadget buttons now need a short press and hold (a ring fills) before they go, and a thumb that slides off them turns the view instead, so they no longer go off by accident. The swap button joined the ring around FIRE. The buttons have a plainer look: smoked glass, a thin light edge and white icons, without the neon glow. Not tried on a phone yet. Version **10.40.0** (code 50). Built on v10.39.

## Status (v10.39.0 — Wi-Fi co-op: reconnect, and join by QR code)

**v10.39:** In Wi-Fi co-op, a phone that drops off the Wi-Fi now gets back into the same match: it says "reconnecting" and keeps trying for 75 seconds, and the host keeps its player for 90 seconds. The host phone now shows its address as a QR code, and the joining phone can tap **Scan code** to read it with the camera instead of typing the address. The game now asks for the **camera** permission (only when you tap Scan code). Typing the address still works. Tested with two copies of the game on one computer and with test pictures of codes; **not tried on two phones or a real camera yet**. Version **10.39.0** (code 49). Built on v10.38.

## Status (v10.38.0 — Wi-Fi co-op: nothing is host-only any more)

**v10.38:** In Wi-Fi co-op, the joining phone can now also find the Workbench parts and build and take the Gloam Harp, feed the Pact Stone, and pick up Upgrade Paks and gadget cases. Its Pulse gadget stuns the zombies, its Aegis shield blocks hits, and the Fortify ability boards the windows, all through the host phone. A sealed Pact now rewards every player, not just the host. Each player now has their own Aegis shield. Before, the host's shield also covered the other players. Both phones need version 10.38. Tested with two copies of the game on one computer; **not tried on two phones yet**. Version **10.38.0** (code 48). Built on v10.37.

## Status (v10.37.0 — classic touch controls, a FIRE button on each side, new title screen)

**v10.37:** The classic touch controls are back: a floating move stick on the left half and drag-to-look on the right half, as before v10.34. There is a FIRE button on each side, the big one bottom-right and one on the left, and both fire the current weapon (hold for automatic fire). The touch buttons have a cleaner dark neon look. The start menu is redesigned: a moody foggy backdrop with shambling zombies, the emblem, a cyan-to-magenta title, and a vertical list of large buttons (Play Survival, Co-op Wi-Fi, Settings, How to play, Armory). Shot zombies no longer break into bead-like bits: hits and kills throw a small dark blood spray, and the body falls, lies for a moment and sinks away. Version **10.37.0** (code 47). Built on v10.36.

## Status (v10.36.0 — Wi-Fi co-op: the joining phone can buy and open doors)

**v10.36:** The joining phone in Wi-Fi co-op now plays like the host for the main machines. It can buy wall guns, ammo, perks and armour with its own points, open doors, crank the generator, rebuild windows and use the Mystery Crate. The host phone still decides the shared world, so a door opened on either phone opens on both. Power-ups now show on both phones and work for both players. A Phantom crate refund now goes to whoever paid for the roll. **Still on the host phone only (until v10.38):** the Workbench quest, the Pact Stone, the Pulse gadget's stun, the Aegis shield, the Fortify ability's repairs and Upgrade Pak drops. Both phones need version 10.36. Tested with two copies of the game on one computer; **not tried on two phones yet**. Version **10.36.0** (code 46). Built on v10.35.

## Status (v10.35.0 — Wi-Fi co-op test: two phones, one game)

**v10.35:** **Play with a friend on the same Wi-Fi (test).** (v10.36 lifts most of the limits below.) Tap **Wi-Fi co-op** on the menu. One phone taps **Host** and shows its address (like 192.168.1.20); the other types it and taps **Join**, then the host taps **Start**. Both phones need this same version. The host phone runs the game: zombies, rounds, damage and points are decided there, and the joining phone sees the same zombies, shoots them, earns its own points, can be downed and revived, and watches until the next round if it bleeds out. **Not yet on the joining phone:** buying, doors, the mystery crate, perks, power-ups and repairing windows (the next stage). The app now asks for internet access, which it uses only for this: the host listens on one port on your local network while its co-op screen or match is open. There is no online play and nothing goes to a server. Tested with two copies of the game on one computer (10 bot rounds, about 2 KB/s of traffic); **not tried on two phones yet**. Version **10.35.0** (code 45). Built on v10.34.

## Status (v10.34.0 — dual-stick touch controls, a FIRE button on each side)

**v10.34:** **Touch controls redesign.** The touch HUD now has two virtual sticks and two FIRE buttons. The left stick moves (floating: it appears where the left thumb lands on the left half; Settings can make it fixed). The right stick aims: it appears where the right thumb lands in the lower right half, and the view turns at a speed set by how far the stick is tilted, with a radial dead zone (0.14) and a smooth curve so small tilts aim finely and full tilt turns fast. Before, looking meant dragging anywhere on the right half. A FIRE button sits above each stick, one on the left and one on the right; both fire the current weapon, and holding either keeps firing automatic weapons. Each finger is tracked by its own touch index, so moving, aiming and firing work at the same time, and a FIRE finger that slides still steers. The other actions are kept and regrouped: ADS, reload, jump, crouch, grenade, swap, knife and gadget form a compact cluster above the right FIRE, USE sits at the right edge of that cluster, and sprint and the ability sit above the left FIRE, below the health plate. Both sticks follow the floating/fixed setting, and the layout stays inside the safe area and scales with screen height. The old optional "Left FIRE" switch is gone because the left FIRE is always shown; saved custom button positions still apply. Balance, the window climb and the entry gate are unchanged. Not tried on a phone. Version **10.34.0** (code 44). Built on v10.33.

## Status (v10.33.0 — co-op groundwork, solo unchanged)

**v10.33:** Groundwork for two-phone co-op (the plan in [`docs/coop_scope.md`](docs/coop_scope.md), approved Dec 29). The game now runs with a list of players: zombies go for the nearest player who is still standing, a downed teammate can be revived by holding USE next to them for 4 seconds, and a teammate who bleeds out watches until the next round and comes back with the pistol. There is no way to join a second phone yet (that is the next stage); for now only the bot playtest can add a teammate. Solo play is unchanged. Version **10.33.0** (code 43). Built on v10.32.

## Status (v10.32.0 — crawler and special sounds)

**v10.32:** Crawlers (and any walker that has lost its legs) now rasp and hiss low to the floor with the drag of a body over tile, and Specials hum with a resonant neon drone that breaks into a short shriek, so you can tell both apart by ear. All six sounds are synthesized from scratch (`tools/gen_audio_v1032.py`, no samples). Version **10.32.0** (code 42). Built on v10.31.

## Status (v10.31.0 — touch pause clear of the round tally)

**v10.31:** On a touch screen the pause button now sits just right of the health number instead of on top of the round tally in the top-left corner, and the ability line reads "READY" without the keyboard key. Version **10.31.0** (code 41). Built on v10.30.

## Status (v10.30.0 — human zombies crawl)

**v10.30:** Shoot a human walker or runner in the legs and it now drops to a crawl like the other undead: its legs tear off at the hip and it hauls itself along the floor with its arms. Version **10.30.0** (code 40). Built on v10.29.

## Status (v10.29.0 — sharper zombies, softer glow)

**v10.29:** Sharper undead. Faces gain a brow, dark eye sockets around the bright cyan eyes, a nose, ears, and a jaw with teeth. Each of the eight archetypes gets clearer outfit marks (collars, buttons, belts, apron trim, overall straps, tie knot, mohawk spikes, cardigan panels). Heads are a little larger so bodies read as people at gameplay distance, with one shared subtle skin normal. The magenta head halo on Brutes (the big blob in the v10.27 shots) is smaller and more transparent, and the magenta rim on every zombie, including the special, is softer. Balance, hitboxes, speeds, window climb and the entry gate are unchanged. The human walkers and runners keep their own faces; they get the outfit marks and the softer rim. Version **10.29.0** (code 39). Built on v10.28.

## Status (v10.28.0 — human undead, men and women)

**v10.28:** **Human undead.** Walkers and sprinters are no longer the cartoon low-poly bodies. They are adult men and women (Quaternius Universal Base Characters, CC0) in torn peasant clothes, with corpse-grey bruised skin, veins, open wounds, grime and blood painted into their textures (`tools/gen_human_rot.py`), dusty hair (or bald, for some men) and their own eyeballs glowing in the neon eye colour. They move with real zombie clips (shambling walk, idle sway, two-handed scratch attack) plus a jog, a sprint, a hit flinch and a death fall (Quaternius Universal Animation Libraries, CC0). Women make up a bit under half of each horde and have higher voices. Crawlers, Specials, Brutes, Wardens, Bloaters and Nightcoursers keep their v10.27 bodies. The v10.27 archetypes still vary each human's height, build and hunch, and dye their real clothes (black leather for the punk, pink for the waitress, navy for the mechanic and so on) with the caps, hair, mohawk, badges, ties, aprons and blood stains on top; the cyan eyes and magenta rim stay. The skin hidden under the clothes is removed so it cannot poke through and costs nothing to draw. Toggle `UndeadLook.humans`. Limits: nobody has tried them on a phone yet. Version 10.28.0 (code 38). Built on v10.27.

## Status (v10.27.0 — varied undead horde, crawler & glowing special)

**v10.27:** **Varied undead horde.** Crowds now read as a mixture of different people rather than clones (`HordeLook`): eight distinct townsfolk archetypes — **laborer/dockworker**, **nurse**, **business suit** (loose red tie), **farmer** (denim overalls + trucker cap), **punk** (spiked leather jacket + magenta mohawk), **waitress** (pink dress + apron + frilly cap), **mechanic** (navy jumpsuit + cap), and **elderly** (purple cardigan + grey hair bun) — each with varied height, build, spine hunch, grey-green decayed skin tint, accessories, and dried blood. Wave spawning avoids adjacent duplicate archetypes. **Roster:** adds legless **crawlers** (round 3+) and glowing **specials** (round 5+) alongside **walkers**, **runners/sprinters**, restyled dark-navy **Brutes**, **Bloaters**, and **Nightcoursers** — all unified with glowing cyan (`#00E5FF`) eyes and magenta (`#FF2BD6`) rim light using shared material/mesh caches for mobile low-preset performance. Version **10.27.0** (code 37). Built on v10.26.

| Roster Type | Look & Silhouette | HP | Speed | Scale | Dmg | Bonus Pts | Spawn |
|---|---|---:|---:|---:|---:|---:|---|
| Walker | 8 mixed townsfolk archetypes, varied height/hunch, cyan eyes, magenta rim | 1.0x | 1.0x | 1.0x | 1.0x | 0 | Round 1+ |
| Crawler *(new)* | Legless low-profile crawler in mixed torso/head outfits | 0.55x | 0.65x | 0.95x | 0.65x | +25 | Round 3+ |
| Sprinter / Runner | Leaner, faster, hunched forward in mixed outfits | 0.60x | 1.90x | 0.90x | 0.70x | +20 | Round 3+ |
| Bloater | Swollen toxic carrier, bursts into gas cloud on death | 1.60x | 0.70x | 1.15x | 1.0x | +60 | Round 4+ |
| Brute *(restyled)* | Huge dark-navy armoured mini-boss, glowing magenta weak head, ground slam | 6.0x | 0.75x | 1.45x | 1.4x | +500 | Every 4 rounds |
| Special *(new)* | Glowing anomalous infected, strong cyan/magenta rim + chest/shoulder glow | 1.35x | 1.25x | 1.06x | 1.1x | +80 | Round 5+ |
| Nightcourser | Low four-legged pack runner (special pack rounds) | 0.45x | 1.85x | 0.72x | 0.4x | +30 | Special rounds |

### v10.26.0 — stair signs separated, health number plate

**v10.26:** **Polish.** In the Victory Diner, the larger DOWNSTAIRS signs on the diner-floor side of each stair head are raised, and the UPSTAIRS signs at the foot of each staircase are lowered, so as you walk toward the stairs the right DOWNSTAIRS sign sits above the right UPSTAIRS sign instead of crossing it. The signs stay in the same sideways place. The health number beside the health bar (for example "100 HP") now sits on a small dark fleet-navy plate with a thin cyan edge, so the neon cyan stair-edge strips behind it no longer cut through the number. Visual only: balance, window climb, entry gate, crate price and pool are unchanged. The How to play card mentions both. Version 10.26.0 (code 36).

## Status (v10.25.0 — larger objective line, floor-side DOWNSTAIRS signs)

**v10.25:** **Polish.** The objective line at the top centre of the screen (for example "Restore power · open the Back Alley (750) behind the diner") is larger, 28 px on desktop and 32 px on touch instead of 20 px, and sits on a dark fleet-navy plate with a thin cyan edge, so long objectives stay readable on a phone. In the Victory Diner, each stair head now also has a larger DOWNSTAIRS sign on its diner-floor side, so from the floor you can read where the stairs come down, including on the low preset; the upper-floor DOWNSTAIRS signs now face the upper floor only. Visual only: balance, window climb, entry gate, crate price and pool are unchanged. The How to play card mentions both. Version 10.25.0 (code 35).

**v10.24:** **Polish.** When you go down, the LAST STAND and DOWN banners are now fleet magenta instead of the same red-pink as the BLEEDING OUT plate below them, so the announcement and the timer read as two separate things. The Victory Diner staircases get thin neon cyan strips on the front edge of every tread, a larger UPSTAIRS sign at the foot of each staircase and a DOWNSTAIRS sign at each stair head on the upper floor. When a Mystery Crate roll settles, the revealed weapon's name floats in cyan above the crate sign until you take it or it sinks back. Visual only: balance, window climb, entry gate, crate price and pool are unchanged. The How to play card mentions all three. Version 10.24.0 (code 34).

## Status (v10.23.0 — two-storey diner)

**v10.23:** **Second floor in the starting room.** The Victory Diner is now two storeys (roof at 7.6 m). An upper floor at 3.6 m covers the north part of the room, behind a chrome railing, with two staircases on the west side, so you can run up one and down the other instead of circling one floor. The undead follow you up the stairs (they are on the navmesh); they still come in through the ground-floor windows. A battery lantern keeps the upper floor from being pitch dark before the power is back, and the room's lamps hang on rods from the higher roof. A few diner props moved off the stairs. New scene checks: the upper floor is on the navmesh, undead from both diner windows can path up, the player can climb both staircases, and the railing holds. The bot sim was not re-run. Version 10.23.0 (code 33). Built on v10.22.

### v10.22.0 — cleaner touch controls

**v10.22:** **Touch controls.** The right thumb had FIRE plus ten buttons in two tight rings, with USE down by the ammo counter. Now the four buttons you press mid-fight (ADS, reload, jump, crouch) are bigger, USE is the first and biggest button of the outer ring (upper-left of the cluster, where the thumb rests), and sprint and the ability moved to the left thumb above the stick, so the right thumb has FIRE plus nine. **Stick sprint:** push the stick hard straight ahead, past its ring, to sprint; ease off to stop (a marker shows above the stick). The sprint button still toggles too. Saved custom layouts still apply. The prompt band keeps 24 px from the real buttons (a GUT test measures it from `TouchLayout`). New scene checks cover the stick sprint. Not tried on a phone. Version 10.22.0 (code 32). Built on v10.21.

### v10.21.0 — grim undead

**v10.21:** **Grim undead.** The undead looked like cartoon toys: bright green skin, red-and-orange shirts, rounded hard hats and caps, and oversized chibi heads. Walkers and sprinters now have dead corpse-grey, blue-grey and bruised skin (the skin atlas is desaturated and darkened at load, `UndeadLook.corpse_tex`), heads about a quarter smaller, thinner and slightly taller bodies, no hats, dull dirty clothes with nothing glowing, a lower self-glow so they come out of the dark as silhouettes, and some dried blood from the start. Eyes still glow. Brutes, Wardens, Bloaters and Nightcoursers keep their silhouettes. The models are still the same CC0 low-poly bodies, so the silhouettes are still chunky (see the v10.21 notes in CLAUDE.md). Toggle `UndeadLook.grim`. All original. Version 10.21.0 (code 31). Built on v10.20.

### v10.20.0 — new gunshots

**v10.20:** **New gunshots.** The old shots were 22 kHz bursts with almost all of their energy under 150 Hz (90-97 %), which a phone speaker cannot play, so on a phone they came out as a thin puff, and every gun had the same muffled tail. The pistol, SMG, rifle, shotgun and LMG now have new original sounds (`tools/gen_audio_v19.py`, 44.1 kHz): a sharp crack, a two-band blast, a short boom, slide or bolt clicks, and a darker street-echo tail, with most of the energy in the 150 Hz - 6 kHz range a phone can play. Each gun has three variants picked at random so automatic fire does not repeat one sample (`ShotSounds`). The launcher and energy guns are unchanged. All original. Version 10.20.0 (code 30). Built on v10.19.

### v10.19.0 — the prompt rebuilds windows on touch, rounded prompt chip

**v10.19:** **Boarding fix on touch.** The interact prompt looked like a button, but a finger on it started the move stick, so pressing "Hold to rebuild barricade" did nothing; only the small green hand button near the ammo counter worked. The prompt itself is now a USE touch target (with a little slack around it): press and hold it to rebuild, crank or buy. **Prompt look:** the square bordered box is replaced by a rounded chip with a round badge on the left (the E key on desktop, the hand on touch, matching the USE button) and a thin accent line in the prompt colour; while you hold USE on a hold prompt a ring fills around the badge, once per board. The text no longer starts with "[USE]" or "[E]". Balance and the 0.45 s per-board rebuild are unchanged. A new scene check presses the prompt at a broken window and checks that boards and points come back and stop when the finger lifts. All original. Version 10.19.0 (code 29). Built on v10.18.

### v10.18.0 — hit feedback, damage arcs, downed plate gap, wrapped touch banners

**v10.18:** **Neon hit markers** (`HitLook`): body hits are cyan, headshots gold, armour steel blue, kills magenta (headshot kills hot magenta) on a dark outline, and a kill also sends out an expanding ring and lingers a little longer (0.38 s). The crosshair ticks got a dark outline so they read on bright walls. **Damage arcs** (`DamageLook`): red-pink on a dark under-stroke, snapping in thick from just outside the ring before settling and fading. **Downed plate:** moved up so it clears the info line by 10 px (it was about 2 px), and the LAST STAND / DOWN banners are now short (1.8 s) so they no longer repeat the plate's text. **Touch banners:** a long banner now wraps to two lines at 44 px or more instead of shrinking to 36 px, growing upward so it stays clear of the timer chips. Balance, prices, the window climb and the entry gate are unchanged. New `--v1018shots` capture mode (written, but the box was overloaded this cycle so no old-vs-new images were produced). All original; nothing from Activision or Call of Duty. Version 10.18.0 (code 28). Built on v10.17.

### v10.17.0 — downed plate, explicit banner styles, touch fixes

**v10.17:** **Downed plate.** Going down used to show one line of red text over the gadget slots (and over the ammo block on touch). It is now a plate in the freed prompt slot with a draining bar: red-pink while you bleed out (it blinks in the last 3 s), cyan while Lazarus Fizz gets you up (`LastStandLook`). **Explicit banner styles.** Every banner call now passes its own kind (round, good, danger, info) instead of relying on keyword guessing; round banners for bosses and brutes warn in red-pink (`WaveSequence.banner_kind`), power-ups and paks read as good news, and a GUT test fails if a game banner call has no kind. **Touch banner:** the centre banner is confined to the band between the left HUD and the top-right buttons and its text shrinks to fit. **Long touch hints:** a hint that will not fit at a legible size is shortened (first sentence, then whole words with an ellipsis) instead of shrinking to 14 px. Balance, prices, the window climb and the entry gate are unchanged. New `--v1017shots` capture mode. All original; nothing from Activision or Call of Duty. Version 10.17.0 (code 27). Built on v10.16.

### v10.16.0 — coloured banners, HUD text fitting

**v10.16:** **Coloured banners.** The big centre banners were all the same dark red. They now take a colour by event (`BannerLook`): magenta for rounds, cyan for good news (power restored, round survived, back on your feet), red-pink for danger (last stand, down, brutes), light blue for item and perk names, on a dark fleet-navy band with neon edge lines, and they fade out over the last 0.4 s. **Touch margin:** the prompt plate now keeps at least 24 px from both the stick-side and the button-side clusters (the right edge was about 6 px from the grenade button). **Info line fitting:** a long info line wraps to two lines and shrinks (24 to 20 to 17 to 14 px) so it can no longer reach the gadget slots; a GUT test pins this on desktop and touch. Balance, prices, the window climb and the entry gate are unchanged. New `--v1016shots` capture mode. All original; nothing from Activision or Call of Duty. Version 10.16.0 (code 26). Built on v10.15.

### v10.15.0 — points popups, centre HUD spacing, touch layout

**v10.15:** **Tiered points popups.** World popups when you earn points now scale with the gain (`PopupLook`): small hits are cyan, bigger gains gold, kills and headshots a large magenta pop that grows in and floats up; the HUD points colour follows the same tiers. **Centre-screen HUD spacing.** The v10.14 prompt plate sat only about 8 px above the info line and over the timed power-up chips, and the info line sat on the weapon slots. The stack is now, top to bottom: timer chips (just above the crosshair), prompt plate, info line (22 px clear), weapon slots. **Touch layout checked and fixed:** the prompt and info line wrap into the free centre band between the stick and the button clusters (24 px text, 390 px wide), so the buttons no longer cover them; perk chips fit top-left. Balance, prices, the window climb and the entry gate are unchanged. New `--v1015shots` capture mode (desktop and `VOZ_TOUCH=1`). All original; nothing from Activision or Call of Duty. Version 10.15.0 (code 25). Built on v10.14.

### v10.14.0 — prompt plate, low-ammo warning

**v10.14:** **Interact prompt plate.** The prompt sits on a dark fleet-navy plate bordered in its colour (`PromptLook`): cyan when you can pay, magenta-red when it says you need more points, light blue for plain prompts. It matches the wall-gun frame colours. **Low-ammo warning:** when the magazine is at or under a quarter (at least 1 round) the counter turns magenta-red and pulses; an empty magazine with reserve reads RELOAD; no ammo at all stays solid red (`AmmoLook`). **Perk chips checked with the full set:** the game has five perks, and all five held at once fit in the top-right on High and Low with no overlap. Balance, prices and durations are unchanged. New `--v1014shots` capture mode with a clip (High and Low). All original; nothing from Activision or Call of Duty. Version 10.14.0 (code 24). Built on v10.13.

### v10.13.0 — bigger timer chips, coloured perk chips

**v10.13:** **Bigger timer chips.** The v10.12 power-up bars were thin at 1280x720. The chips are now 300 px wide with a 16 px bar, 30 px text and a coloured border (`PowerBarLook`), and still blink in the last 6 seconds. **Coloured perk chips:** held perks used to be a plain grey text list. Each now shows a colour swatch and its name in the perk's own colour (`PerkChipLook`), right-aligned top-right (left-aligned on touch layouts). Balance, prices and durations are unchanged. New `--v1013shots` capture mode with a timer-chip clip (High and Low). All original; nothing from Activision or Call of Duty. Version 10.13.0 (code 23). Built on v10.12.

### v10.12.0 — power-up timer chips, wall-gun affordability colour

**v10.12:** **Power-up timer chips.** Timed power-ups (One Touch, Double Pay) used to show as one yellow text line. Each now gets a neon chip (`PowerBarLook`): its name and seconds left over a bar that drains in the power-up's own pillar colour, blinking in the last 6 seconds so you know to use it. They sit higher on the screen, clear of the gear slots. **Wall-gun affordability colour:** the v10.11 neon frame is cyan when you can pay for that gun (or its ammo, when you already own it) and magenta-red when you cannot, so buy spots read their state from across a room (`WallBuyLook.tint`). Prices, durations and balance are unchanged. New `--v1012shots` capture mode with a frame-pulse clip (High and Low). All original; nothing from Activision or Call of Duty. Version 10.12.0 (code 22). Built on v10.11.

### v10.11.0 — coloured pillars, floor ring, wall-gun neon frames

**v10.11:** **Pillar colour fix.** The v10.10 pillar washed out to near-white because the drop colour was multiplied above 1.0 in an additive material, and One Touch's own colour is near-white. Each power-up now has its own saturated pillar hue (`DropLook.PILLARS`: green Restock, magenta One Touch, gold Double Pay, red Blackout, blue Handyman), kept at or below 0.95 per channel with no HDR boost, drawn as a thin coloured core inside a wide soft glow, with a pulsing ring on the floor. It reads on High and Low. **Wall-gun neon frames:** every wall gun is framed in a slim cyan neon outline that breathes gently (`WallBuyLook`), so buy spots read from across a room on every tier. Gameplay values are unchanged. New `--v1011shots` capture mode (off vs on, High and Low). All original; nothing from Activision or Call of Duty. Version 10.11.0 (code 21). Built on v10.10.

### v10.10.0 — power-up pillars, pickup burst, isolated captures

**v10.10:** **Power-up pillars.** Every power-up drop sends up a tall neon pillar of light (`DropLook`: 6 m, rises out of the floor in 0.5 s) so a drop reads across the street, and collecting one throws a ring burst of sparks and a bloom (`Fx.pickup_burst`). Gameplay values are unchanged. **Captures:** the kill-flash shots now start from a cleared effects stage (`Fx.clear_transients`), which removes the leftover magenta in the headshot frame. New `--v1010shots` mode takes same-camera before/after pairs (effect off vs on) for the rebuild light pop, kill flash (body and headshot) and the power-up pillar, a front-facing Nightcourser eye shot and the pickup burst, on both the High and Low presets. All original; nothing from Activision or Call of Duty. Version 10.10.0 (code 20). Built on v10.9.

### v10.9.0 — rebuild light pop, kill flash, load-tolerant sim

**v10.9:** **Rebuild light pop.** Each nailed board now also throws a short cyan light onto the wall around it (`WindowBarricade.FLASH_LIGHT`), on top of the v10.7 overlay pulse, so a rebuild reads at a glance. **Kill flash:** every kill blooms in a quick neon flash where the undead falls. It is cyan and bigger for a headshot, magenta for a body kill, and comes on top of the kill sparks. **Load-tolerant sim:** the bot sim already runs on the fixed 60 Hz physics step (`--fixed-fps 60`), so rounds cost game time, not wall time. It now prints a heartbeat every 30 s of game time and stops with exit 3 if one round passes 600 s of game time. The run script kills a run only when it stops making progress, not on a fixed 400 s timer. Captures wait on the barricade's flash counter, so the shot lands on the peak of the pulse (`--v109shots`). All original; nothing from Activision or Call of Duty. Version 10.9.0 (code 19). Built on v10.8.

### v10.8.0 — Nightcourser hit height, eye halo

**v10.8:** **Nightcourser hit-height fix.** The round-5 (first pack round) death in the v10.7 sim happened with only 3 coursers in reach and the bot at full health. The cause: a courser's aim/head height was 1.04 m (the standing height scaled down) while its body capsule is only 0.7 m tall, so shots aimed at its head flew over it and nobody could land a courser headshot. The head height now matches the knee-high model (0.32 m, `ZombieTypes.head_height` / `hit_part`). Toughness, speed and pack size are unchanged. **Eye halo:** every Nightcourser now has an original glowing magenta eye halo, so the low runners read in the dark and warn you a pack is coming. The in-game manual says to aim low. All original; nothing from Activision or Call of Duty. Version 10.8.0 (code 18). Built on v10.7.

### v10.7.0 — pack balance, rebuild pulse, kill sparks

**v10.7:** **Nightcourser pack balance.** The bot sim showed the remaining round-10 deaths in v10.6.1 came from the entry gate's 14 s safety release letting 7+ coursers stack on the player late in a long pack round. Pack rounds now also have a hard cap (`WindowClimb.INSIDE_HARD_CAP_PACK` = 6 inside) that the release cannot pass; normal rounds are unchanged. Bot sim: incomplete because the shared box was overloaded (load average 85-121 from other jobs): 3 of 3 completed runs before the death reached round 11 with 0 downs, 1 run died on round 5 (first pack round), 2 runs hit the 400 s timeout in rounds 9 and 8 (non-pack rounds) and 4 were not run; the 9-of-10 target is not yet shown. **Rebuild pulse:** each nailed board flashes a brighter HDR cyan for longer (0.12 s hold + 0.7 s fade) and throws a short line of cyan sparks, so a rebuild reads from across the room on every tier. **Kill sparks:** every kill throws an original neon spark burst, magenta for a body kill and cyan for a headshot. All original; nothing from Activision or Call of Duty. Version 10.7.0 (code 17). Built on v10.6.

## Status (v10.6.0 — window climb, barricade read, embers, smoother voices)

**v10.6:** with the last board gone the undead now **climb over the sill**: they grab it hands-first (a wood-slap cue), haul themselves up, crouch on the sill for a beat (a good moment to shoot) and tip over to drop inside with a thud and dust (`scripts/rules/window_climb.gd`, about 2.4 s for shamblers, 1.5 s for runners). **Barricades read at a glance:** every torn board lands and stays on the ground outside, splintered stubs are paler with a jagged tip, and rebuilding makes each board **fly back up off the pile**, slam in and pulse fleet cyan. **Embers** are twice the size, hotter, rise higher and wander; barrels get glowing rust holes, a hot rim and a warm ground glow, and the neon strips spill colour onto the pavement (all unshaded quads, so **Low** still adds no lights and only 14 embers per barrel). The undead **voices** were rebuilt (`tools/gen_audio_v106.py`): smooth formant motion, five formants, period-doubling fry instead of hard modulation, breath tied to each pitch cycle, softer top end and a short room tail; still procedural, no samples. All original work; nothing from Activision or Call of Duty. **Entry gate:** undead enter a window one at a time, and on Nightcourser pack rounds the pack is metered in (nobody new starts climbing while 5 are already inside), so a stationary bot now survives round 10 in 8 of 10 sim runs (it was 5 of 11). Version 10.6.0 (code 16). Built on v10.5.

## Status (v10.5.0 — classic entry, original voices, atmosphere)

**v10.5:** the undead now claw up **hands-first** out of a churned-dirt grave scar, and at a boarded window they **reach through the gap** while they rip the boards off; every torn board leaves **splintered stubs** on the frame, boards carry nail heads, and rebuilding nails each board back with a hot glint and a hammer strike. Six new **original zombie voices** and three attack snarls are synthesized from scratch (`tools/gen_audio_v105.py`: a jittery glottal pulse through moving vocal-tract formants plus breath and growl, no samples or recordings), with new board-crack, hammer, ground-rise and fire-crackle sounds. **Atmosphere:** burning barrels with rising embers and flickering fire light on Main Street and in the courtyard, neon accent strips in the fleet palette (#00E5FF / #FF2BD6) on the shop fronts, and drifting ground-fog sheets. Quality tiers stay cheap: **Low** adds no lights (glowing cards only, a thin ember stream), **Medium** adds the fire and neon lights, **High** adds the fog sheets and more embers. Review captures (`--v105shots`) now use free capture cameras with the gun, arms and HUD hidden so nothing covers the zombies. All original work; nothing from Activision or Call of Duty. Version 10.5.0 (code 15). Built on v10.4.

### v10.4.0 — classic-style undead look and wave sequence

**v10.4:** original shambling undead (torn soldier and Ashgrove townsfolk outfits, grey-green rotting skin, neon eyes, per-limb gore, crawlers when the legs go) and a classic wave sequence: a big neon round slam, original start/end stingers, a 10-second intermission, trickle spawns with a max-alive cap, more sprinters later, and a **Nightcourser pack** every 4–6 rounds (never on a Brute or Warden round) that leaves a guaranteed RESTOCK drop. All zombie and pack assets are original procedural work; nothing is copied from Activision or Call of Duty. Version 10.4.0 (code 14). Built on v10.3.

**v10.2 graphics:** warmer street-lamp pools with a sodium flicker, a bigger crossed muzzle flash, bullet impacts with sparks, dust and crater decals, more zombie skin and wound variety with a clearer hit flash, and a breathing glow on the Mystery Crate and Overcharge Forge. These still read on the Low quality preset (no post-process glow). Version 10.2.0 (code 12). Built on the v10.1 dusk pass (wet streets, generator payoff, Brute shockwave, round vignette).


| Area | State | Evidence |
|---|---|---|
| Main menu → How to play → match → pause → results → restart / menu | Done | scene check (headless) + desktop screenshots |
| Three districts, seven buyable doors, two closed loops | Done | scene check: navigation before and after every door, both loops walked by the player capsule |
| **Power objective** (crank the generator) with signs, cable, beacon and an on-screen objective line | Done (new in v10) | scene check + screenshots |
| Wall weapons, ammunition, Mystery Crate, three tonics, Overcharge Forge, timed pickups | Done; purchase-safety fixes in v10; Extra Guns and wall loadouts in v10.3 | scene check + unit tests |
| Shambler, jogger / sprinter, Bloater, **Brute elite with a telegraphed slam** (new behaviour in v10), Warden boss, **Nightcourser pack** (v10.4 special rounds) | Done | scene check + unit tests + 10-round bot run |
| Settings (graphics, audio, sensitivity, invert look, shake, touch layout, Extra guns, wall loadout, frame limit, resolution scale, audio mode, Save log file) saved to disk | Done (new options in v10.3) | unit tests (round trip) + scene check |
| Best round, best score, **lifetime kills / headshots / matches / Brutes** (new in v10) | Done | scene check + unit tests |
| Restart clears match state and keeps settings and records | Done | scene check (15 assertions on the new match) |
| Touch (three simultaneous fingers), keyboard + mouse, gamepad | Implemented | touch: synthetic events in the scene check. **No hardware test.** Gamepad: not exercised by any automated check |
| Android APK | See *Export an Android APK* | built and inspected with `aapt` / `apksigner`; **never installed or run on a device or emulator** |
| Frame rate, thermals, audio output, touch feel on a phone | **Not measured** | needs a device |
| Co-op, more maps | Deferred (out of scope) | — |

Not production-ready: nothing in this repository has been run on Android hardware.

## The game loop

Menu → **START MATCH** → a 4 s countdown → round 1. Kill zombies for points (+10 hit, +60 kill, +100 headshot kill, +130 knife kill), spend them, survive the 10 s break (health refills, countdown on screen), repeat until you bleed out. The results screen shows the run (rounds, kills, headshots, points, districts opened, power, Brutes), **best round**, **best score** and **lifetime totals** (all in `user://highscore.cfg`), then *Play again* or *Main menu*.

**Map — Ashgrove, Main Street.** An abandoned town at blue-gray dusk. Six rooms form **three districts** (`Facility.DISTRICTS`); the first time you enter a room its name and district are called out on screen, and every door label names the district behind it.

| District | Rooms | Landmarks | How it opens |
|---|---|---|---|
| **Diner Block** (start) | Victory Diner, Back Alley | red-banded diner, generator trailer with the strobing beacon | Back Alley door 750 |
| **Workshop Row** | Mercer's General Store, Hollis Auto Repair | store mezzanine and Mystery Crate, the Overcharge Forge's spinning rings | Store 1000, Garage shutter 1250, Service Door 1000 |
| **Main Street** | Main Street, Courtyard | army container blockade, evacuation tent | Street 1250, Side Alley 1000, Courtyard gate 1250 |

```
        Sealed Annex (hidden)                         army container blockade
              |                                              |
   Back Alley ──(Garage 1250)── Hollis Auto Repair      MAIN STREET ── storefronts
   GENERATOR (power objective)  Overcharge Forge             |   (pharmacy, barber, hotel)
     750 |                          | Service Door 1000      |
   Victory Diner ──(1000)── Mercer's General Store ──(1250)──┘
     start                  mezzanine, Mystery Crate         |
                                    | Side Alley 1000    (Courtyard gate 1250)
                                    └────────────── COURTYARD (Evacuation Point B)
```

Two closed loops: Diner → Back Alley → Garage → Store → Diner, and Store → Main Street → Courtyard → Side Alley → Store. Each loop crosses two districts, so opening a district always opens a second way out. Zombies enter only through the boarded windows of rooms you have opened.

**Power objective.** The amber line at the top of the screen is the current objective. It starts as *Restore power · open the Back Alley (750) behind the diner*. A sign over the diner's back door reads *NO POWER — GENERATOR ▸ BACK ALLEY*, a cable with amber marker lamps runs down the alley to the generator, and a beacon strobes over it. At the generator, **hold USE**: each tick is one crank (4 needed, about 1.5 s, and you are exposed while you do it). Power switches on the room lights, the **Overcharge Forge** and all five **tonic machines**; the signs, lamps and beacon turn green and the objective moves on to the districts still closed. Unpowered machines say so in their prompt and sell nothing.

**Weapons** (tuning in `scripts/rules/weapons.gd`):

| Weapon | Damage | Fire | Mag / reserve | Reload | Spread | Cost |
|---|---|---|---|---|---|---|
| Volt Sidearm (starter pistol) | 80 | semi, 0.28 s | 8 / 80 | 1.3 s magazine | 0.5° | — |
| Buzzsaw SMG | 70 | auto, 0.07 s | 32 / 224 | 1.8 s magazine | 2.2° | 1000 |
| Scatterbolt (pump-action shotgun) | 6 × 60 | pump, 0.75 s | 6 / 54 | 0.4 s per shell | 5.0° | 1200 |
| Pulse Rifle (automatic) | 110 | auto, 0.11 s | 30 / 180 | 2.0 s magazine | 1.0° | 1400 |

Those three are the **Classic** wall-buy loadout. Settings can switch the walls to a **Swapped** loadout (signs and models update on the next match). The Armory still picks which of the current three hangs in the diner.

| Weapon (Swapped walls / Extra pack) | Damage | Fire | Mag / reserve | Reload | Spread | Cost |
|---|---|---|---|---|---|---|
| Staccato Carbine | 95 | auto, 0.09 s | 24 / 168 | 1.9 s magazine | 0.8° | 1100 (Swapped wall) |
| Breach Slugger (single slug) | 220 | pump, 0.85 s | 5 / 40 | 0.45 s per shell | 1.2° | 1400 (Swapped wall) |
| Twinbit SMG | 65 | auto, 0.06 s | 24 / 192 | 1.6 s magazine | 2.6° | 1000 (Swapped wall) |
| Prism Veil (rare wonder-style) | 850, pierce 3, splash | semi, 0.40 s | 8 / 40 | 2.3 s magazine | 0.15° | crate only |

Headshots ×2. Walls stop bullets. Ammunition refills at the wall for half the gun's price (only when not full). Two weapon slots; a third gun replaces the one in hand. All of these names and stats are original; nothing is copied from other games.

**Mystery Crate** (950, price shown on its sign and in the prompt): a random weapon from a weighted table (Scatterbolt, SMG, Pulse Rifle, Grinder LMG, Rail Lancer, Nova Disruptor). v10: it never rolls a weapon you already carry, so it cannot overwrite an upgraded gun with a stock one. v10.3: Settings ▸ Extra guns adds the Staccato Carbine, Breach Slugger, Twinbit SMG and the rare Prism Veil to that pool. The crate still never offers the quest-only Gloam Harp or the Annex-only Hive Reaper.

**Enhancements (tonics, need power, bought once each):**

| Tonic | Cost | Effect |
|---|---|---|
| Iron Hide Tonic | 2500 | maximum health ×2 |
| Quickhand Draught | 3000 | reload time ×0.5 |
| Fleetfoot Phial | 2000 | sprint lasts 60% longer, move 15% faster |
| Marksman Mist | 2500 | headshots ×3, steadier aim |
| Lazarus Fizz | 2000 | get back up once when downed (costs every tonic) |

Owned tonics are listed top-right on the HUD, and the pause screen lists each one with its effect.

**Overcharge Forge** (garage, needs power, 5000): Mk.2 = ×2 damage, ×2 magazine, 20% faster fire, 15% faster reload, +2 pellets on the shotgun, a new name, a purple camouflage skin on the gun and a purple tracer. The gun is inside the machine for 5 s and cannot be fired, swapped out or traded during that time.

**Temporary pickups** (kill drops, a glowing ring with an icon; blink before they vanish after 25 s): RESTOCK (all ammunition), DOUBLE PAY (points ×2, 30 s), ONE TOUCH (every hit kills, 30 s), BLACKOUT (kills everything alive), HANDYMAN (all windows rebuilt). Each shows a banner with its effect when taken, and timed ones count down at the bottom of the screen.

**Enemies.**

| Type | From | Role |
|---|---|---|
| Shambler | round 1 | slow, 150 HP on round 1 |
| Jogger / sprinter gaits | rounds 3 / 6 | the same zombie, faster; a growing share each round |
| Sprinter | round 3 | lean, fast, 60% health |
| Bloater | round 4 | bursts into a damaging gas cloud |
| **Brute (elite)** | rounds 4, 8, 12, … (two from round 12) | 6× health, armour halves body shots |
| Warden (boss) | round 15, 30 | boss bar, same slam |

The **Brute** is larger and wider than anything else, plated, with a hot orange halo around its unarmoured head (the weak point, ×2 damage), heavy footsteps that shake the camera and a name bar at the top of the screen. Its ordinary swing takes 0.5 s to wind up (a walker's takes 0.22 s). Its **slam**: inside 4.2 m it plants its feet, roars, and a red ring 3.2 m in radius flashes on the floor for 1.1 s; it stops tracking you halfway through, so walking out of the ring avoids it. Inside the ring you take 70 damage. After the slam it is **winded for 2 s**: it stands bent over and its armour does nothing, so body shots count in full. Killing it pays 500 points on top of the kill and always drops RESTOCK. The first Brute round and the first slam each show a one-line hint.

Difficulty comes from several dials, not only health: zombies per round (6 → 39 by round 8), spawn pace (2.0 s → 0.4 s), gait mix, special types, the Brute schedule and Frenzy rounds every fifth round (fewer, all sprinting). Health rises 100 per round to round 9, then 10% per round. At most 24 are alive at once; the last one of a round crawls and glows so the round always ends.

## Controls

| Action | Touch | Keyboard + mouse | Gamepad |
|---|---|---|---|
| Move | left stick (floating or fixed) | WASD | left stick |
| Look | right stick (tilt to turn; a FIRE finger that slides also steers) | mouse | right stick |
| Fire / Aim | FIRE button on each side (hold for automatic fire) / ADS toggle | LMB / RMB | RT / LT |
| Reload / Switch | buttons | R / 1, 2, X, wheel | RB / Y |
| Use, buy (hold to rebuild) | contextual USE button | E | X |
| Sprint / Jump / Crouch-slide | buttons | Shift / Space / C or Ctrl | L3 / A / B |
| Knife / Grenade / Ability / Gadget | buttons | V / G / Q / F | R3 / LB / D-pad up / D-pad right |
| Pause | pause button, Android back, or leaving the app | Esc, or the window losing focus | Start |

The same table, plus the loop and every price, is in the game under **How to play** (main menu and pause screen); a four-step tutorial runs on the first match and can be skipped.

Settings (menu and pause, saved to `user://settings.cfg`): look sensitivity, invert vertical look, look curve, camera shake, graphics Low / Medium / High, **frame limit** (30 / 60 / Unlimited with vsync), **resolution scale** (Preset keeps the Low / Medium / High 3D scale; 100% / 75% / 50% override it), music and effects volume, music style, **audio driver** (saved and applied on the next launch when the OS allows it; Android usually keeps the engine's built-in driver) plus mix presets and an output-device list when the OS provides one, **Extra guns** and **wall-buy loadout** (Classic or Swapped), aim assist, auto-fire, gyro, stick mode, button size and opacity, a drag-to-place touch layout editor (safe-area aware), and **Save log file** (writes a timestamped report with the game log, FPS and frame times, device and renderer info and current settings to `user://logs`, and tries a copy in Downloads or Documents; no INTERNET permission is added). The pause screen also shows the objective, both weapons with their stats, owned tonics and running timed effects, and has Resume / How to play / Restart match / Main menu.

## Run

```bash
godot --path . --import            # first time: import assets (Godot 4.7.2)
godot --path .                     # play on desktop
godot --path . -- --touch          # desktop with the touch HUD forced on
```
In the Android Godot editor: open the folder, let it import, press Play.

## Verify

```bash
godot --headless -s addons/gut/gut_cmdln.gd -gexit      # 305 rule tests (pure logic)
godot --headless --fixed-fps 60 -- --check              # 142 scene checks, exit code 0 = all passed
godot --headless --fixed-fps 60 -- --sim=10             # a bot plays rounds 1-10 and prints a report
xvfb-run -a godot --rendering-driver opengl3 -- --v10shots=<dir>   # 12 v10 review screenshots (needs a display)
xvfb-run -a godot --rendering-driver opengl3 -- --v103shots=<dir>  # v10.3 Settings and new-gun screenshots
```

Results of this pass (Godot 4.7.2, Linux, 2026-11-30): 305 / 305 tests, 142 / 142 scene checks, bot reached round 11 with 245 kills, 0 downs and 0 stuck zombies (it met Brutes on rounds 4 and 8; same result as the v10.0.0 run).

`--check` (`scripts/game/self_check.gd`) drives the real scene without a renderer. It covers the complete flow in order: countdown and three rounds; exact damage, headshots, walls, shotgun, reload and switch rules; an unaffordable door, a door charged once, navigation after every door, both loops; wall weapon and ammunition; **the power objective through the real interaction** (prompt, one crank per press, power on, signs switch, tonics refused before power); the Forge (charged once, gun locked, stats doubled); pickups and expiry; **each tonic charged once and its effect on the player; the pause status text; the crate's price sign, refusal when short, one charge per roll, never a carried weapon; no weapon trade while the gun is in the Forge; a knock-down during an upgrade still returns the upgraded gun; self-revive removes tonic effects; the Brute's health, armour, weak point, slam telegraph, dodge, hit, winded window, bounty and drop**; hit grace and regeneration; pause, the pause menu and the focus-loss rule; three simultaneous touches; death, results text, records and **lifetime totals; then restart: power off, objective reset, no tonics, stock weapons, no enemies, no timed effects or pickups, normal time scale, zeroed statistics, settings unchanged, records kept; back to the menu and into a third fresh match**.

What the automated checks do **not** show: rendering on a phone GPU, real audio output, frame rate, how the touch controls feel, a real Android pause/resume cycle (only the pause rule and the notification handler's logic are tested), gamepad input, and the Low preset on real hardware (it was only applied in desktop software rendering).

Screenshots were reviewed by eye for the menu, How to play, the power signs and cable, the crank prompt, power on, the crate sign, the Brute (walking, slam ring, winded), the pause status and the results screen. Review sheets: `docs/v10_flow.jpg` (High preset: menu, How to play, power sign, cable and generator, crank prompt, power on, crate sign, pause status, results) and `docs/v10_low_touch_brute.jpg` (Low preset with the touch HUD: Brute, slam ring, winded, crank prompt, power on, results). Both are desktop software OpenGL at 1280 × 720, not a phone.

## Export an Android APK

Needs: Godot 4.7.2 export templates, JDK 17 or 21, Android SDK (`platform-tools`, `platforms;android-35`, `build-tools;35.0.0`).

```bash
# 1. tell Godot where the SDK and JDK are (editor: Editor Settings > Export > Android)
# 2. install the Gradle build template once
mkdir -p android/build && unzip -q ~/.local/share/godot/export_templates/4.7.2.stable/android_source.zip -d android/build
printf '4.7.2.stable' > android/.build_version && touch android/build/.gdignore
# 3. debug APK (any debug keystore)
GODOT_ANDROID_KEYSTORE_DEBUG_PATH=debug.keystore GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey \
GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android godot --headless --export-debug Android build/victor-zombies-debug.apk
```
**Built in v10.1:** the prerelease [`v10.1-gfx-test`](https://github.com/Victorious93/victorops-zombies/releases/tag/v10.1-gfx-test) (`victor-zombies-v10.1-gfx-test.apk`, about 214 MB), package `com.victorious.zombie`, versionCode 11, versionName 10.1.0, minSdk 24, targetSdk 35, `arm64-v8a` + `armeabi-v7a`, signed v2 + v3 with the fixed VictorOps Zombies debug key. It was **not installed or launched** on a device. v10 dropped the INTERNET, network-state and Wi-Fi permissions (left over from the co-op plan); only VIBRATE remains. The APK is **not committed** (it is over GitHub's 100 MB file limit and `*.apk` is git-ignored). A v10.3 feature test APK is built the same way (versionCode 13, versionName 10.3.0) when this branch is published.

Release: `--export-release` with `GODOT_ANDROID_KEYSTORE_RELEASE_*`, then `tools/sign_apk.sh`. CI (`.github/workflows/godot.yml`) runs the tests and the scene check, exports a release APK and uploads it as the `victor-zombies-apk` artifact on every push. Signing keys are never committed. minSdk 24, targetSdk 35, arm64-v8a + armeabi-v7a, landscape, immersive.

## Architecture

- `scripts/rules/` — pure, unit-tested rules and **all tuning values**: `rounds.gd` (counts, health, speed, spawn pace, cap), `weapons.gd` / `weapon_def.gd`, `economy.gd`, `facility.gd` (doors, areas, windows), `forge.gd`, `power_ups.gd`, `ammo.gd`, `loadout.gd`, `high_score.gd`, `game_settings.gd` (quality presets), `zombie_types.gd`, `gait.gd`.
- `scripts/game/` — the 3D game: `game.gd` (match, round director, purchases, pause), `player.gd` (movement, input, guns), `zombie.gd` (navmesh AI, attacks, death), `facility_map.gd` (town shell: walls, roofs, facades, lamps, machines; navmesh rebaked when a door opens) + `town_kit.gd` (mesh batcher and building / furniture pieces) + `scenery.gd` (dressing, vehicles, signage, skyline), `hud.gd`, `touch_controls.gd`, `viewmodel.gd` / `fps_arms.gd`, `fx.gd`, `sfx.gd`, `self_check.gd`.
- `scripts/main.gd` — menu and command-line modes (`--check`, `--sim`, `--shots`, `--clip`, `--views`, `--hud`, `--v8shots`, `--town`, `--v10shots`, `--v103shots`, `--v104shots`, `--v105shots` (capture cameras, viewmodel and HUD hidden)). `scripts/game/help_panel.gd` — the How to play card, including the v10.3 Settings section built from the rule tables.
- `tests/` — GUT tests. `tools/` — audio generators and APK signing. `legacy/libgdx/` — the earlier 2D Kotlin/libGDX version, kept as the backup of the original project.

Decisions in v10 (final run):
- **Three districts by grouping, not by rebuilding.** The six rooms and seven doors of v9 are kept exactly (collision, navigation and spawn lanes were already verified); districts are a rules-level grouping that drives the door labels, the room call-outs, the objective line and the results screen. Cost: a district is two rooms with a door between them, not one open space.
- **Power is a hold interaction, not a button.** Four cranks reuse the existing hold-to-repair input, so it works identically on touch, keyboard and pad and needed no new control.
- **Elite = the existing Brute, given a real attack.** It previously hit for 99 damage after a 0.22 s wind-up, which one-shot a 100 HP player with no warning. Now: 63 on a 0.5 s swing, 70 on a 1.1 s slam with a floor ring, a winded window that rewards dodging, first appearance on round 4 instead of 8, health 6× instead of 8×.
- **Silhouettes survive being shot.** The hit flash reset every zombie's model scale to 1, so Brutes, Bloaters and Sprinters lost their shape (and Brutes their head height) on the first bullet; and the Brute's plates kept an absolute size, so they sat hidden inside the enlarged body. Both fixed; found by looking at screenshots, not by the tests.
- **Purchase safety.** Nothing can be bought from the floor (downed); a gun inside the Forge cannot be replaced by a wall gun, crate gun or bench gun; the Forge returns the gun to the loadout it left even if a last stand swapped loadouts in between (before v10 that gun stayed locked for the rest of the match); the crate excludes every carried weapon.
- **Nothing leaks between matches.** Each match is a new `Game` node; `Engine.time_scale` (the only engine-global the match touches) is reset when a match ends, exits the tree, restarts or returns to the menu.
- **Totals live beside the records** in the same file under their own section, so v8 / v9 save files load unchanged.

Decisions in v9 (town rebuild):
- **Same coordinates, new town.** Every wall line, door gap, window and station keeps its v8 position, so collision, navigation, spawn safety, purchases and progression were preserved by construction rather than re-tuned. The cost: room proportions are inherited (the diner is 20 × 20 m).
- **Batched architecture.** `TownKit` merges static boxes into one mesh per material per 10 m cell (structure) or 20 m cell (small detail, distance-culled at 36 m). 10 m cells keep every lit surface under the renderer's 8-lights-per-object limit. Collision is separate invisible boxes, so visuals never change the navmesh.
- **Indoor render layer.** Roofed geometry is on render layer 3 and the dusk directional light skips it, so the skylight cannot leak indoors when shadows are off (the Low and Medium presets).
- **Occlusion culling** is on (`rendering/occlusion_culling`): every solid wall run and roof is a `BoxOccluder3D`.
- **Atmosphere without murk.** Fog density went from 0.055 to 0.008 (thin aerial haze), ambient is a readable blue-gray, the sky is a procedural gradient instead of the night HDRI, and the ground-mist and fog cards were removed. Mood comes from warm lanterns, red emergency lamps, firelight and the skyline.
- **Original art, generated.** `tools/gen_town_art.py` draws the facades, skyline, signs, broken glass, road paint, corrugated steel and booth vinyl deterministically; no new third-party assets were added (the sandbox has no access to asset sites).
- GL Compatibility only: shadowed omni lamps directly overhead rendered the first-person arms black through the viewmodel overlay; omni shadows are now off on that renderer (the dusk light keeps its shadow).

Decisions in v8: the loop was closed with one extra door rather than re-cutting rooms; the per-shell reload keeps the old 2.4 s full-reload time (6 × 0.4 s); hit grace lives in the player so every damage source obeys it; records are stored beside the existing best run so old save files still load.

## Maintenance

- Balance: edit `scripts/rules/*.gd`, run the three commands under *Verify*.
- New door or room: add it to `Facility.DOORS` / `WINDOWS` / `DISTRICTS` / `AREA_RECTS`, cut the gap in `facility_map.gd`, extend `_t_purchases_and_nav` in `self_check.gd`.
- Elite tuning: `ZombieTypes.SLAM_*`, `BRUTE_EVERY`, `ALL.brute`; behaviour in `zombie.gd` (`_slam_start`, `_slam_land`).
- Help text: `scripts/game/help_panel.gd` builds itself from the rule tables; change the rules, not the text.
- New weapon: `Weapons.make`, a model name in `Weapons.MODELS`, optionally `WALL_PRICES`. Extra crate guns go in `Weapons.EXTRA_IDS` / `MysteryCrate.EXTRA_TABLE`. Wall layouts live in `WallBuys.LOADOUTS`.
- After any gameplay change: bump `config/version` in `project.godot` and `version/*` in `export_presets.cfg`, update this file.

## Remaining work and limits

- Not yet run on a physical phone: frame rate, thermals, touch feel, gyro, safe-area insets, focus-loss pause and gamepad mapping are untested on hardware.
- **Draw calls are over the project's own 300 budget in the widest views.** Measured on desktop software OpenGL at the Low preset (no shadows), 16 first-person views: 130–550 per frame, median about 270; the worst are looking the length of the Back Alley or across the diner with doors open. At High (shadows on) the same views are 330–1340. Occlusion culling and detail batching brought Low down from 160–730. Next steps if a phone shows a problem: merge the small Quaternius props per area, and atlas the kit materials.
- Occlusion culling needs the engine's Embree module, which Godot ships for arm64 and x86_64; on a 32-bit ARM phone it silently does nothing and the draw-call numbers are the higher ones.
- The town's room proportions are inherited from the v8 layout (see *Decisions in v9*).
- The main-menu backdrop still shows the old concrete bay.
- The Brute's weak point is a translucent orange bubble around the stock head model rather than a bespoke model: unmistakable, but crude. It was judged in screenshots at about 5 m only.
- One-line hints share the screen position of the backpack slots and can overlap them for a few seconds.
- Menus are not navigable by gamepad (buttons need touch or mouse).
- Side content from earlier passes (Sealed Annex, Pact Stone, Gloam Harp, gadgets, Upgrade Paks, armour) is still in the game and was only regression-tested in this run, not re-balanced against the new Brute schedule.
- APK size: about 203 MB with both ABIs because the engine libraries are stored uncompressed; an arm64-only build with `gradle_build/compress_native_libraries=true` is about 80 MB. Texture and audio trimming is open.
- Lighting is real-time with fake light pools, not baked.
- Later: co-op (design in `docs/VICTORLINK64.md`), a second map, more controller polish (rebinding, menu navigation by pad).

## Assets

All third-party assets are CC0; sources and licences are listed file by file in `ASSETS.md` (Quaternius and Kenney models, ambientCG textures). The town art in `assets/town/` is original, generated by `tools/gen_town_art.py`. Sounds and music are original and synthesised by the scripts in `tools/`. Game code is under the licence in `LICENSE`.

---

# History (earlier passes)

## How it plays (feel pass, v3)
- Round 1: 6 slow shamblers at 150 HP (2 sidearm body shots or 1 knife). +100 HP per round to round 9, then ×1.1 per round. Runners from round 5, max 24 alive, 10 s break with sting + tally marks. The last zombie of a round crawls.
- Points: +10 hit, +60 kill, +100 headshot kill, +130 knife kill, plank repairs (capped 500/round). Doors 750–1250, wall guns 1000–1400 (ammo half price), crate 950, perks 2000–2500, Forge 5000 (~5 s, renamed gun, ×2 damage/mag).
- Zombies come through windows: rip planks, reach in and swipe (2–3 hits downs you). Health regenerates after ~4 s. Downed = last stand with the sidearm and a 10 s bleed-out; solo game over unless you hold Lazarus Fizz.
- Power-ups (30 s, max 4/round): RESTOCK (ammo), ONE TOUCH (insta-kill), DOUBLE PAY, BLACKOUT (kill all), HANDYMAN (rebuild windows).
- Mystery Crate: slowing roll, 9 s take timer, and sometimes **The Phantom** takes the crate (refund) and it moves.

## Roadmap
- **Legacy scaffold (v0, `legacy/libgdx/`)** already had Wi-Fi/LAN co-op (host-authoritative) + Bluetooth via VictorLink64 `NetLink` (not device-tested), hardened TCP networking and the Fortify cooldown fix (#4). Co-op *was* built there — just not yet in the Godot version.
- **Next (Godot):** port co-op (ENet LAN, host-authoritative, revive) and the VictorLink64 hook-up (see `docs/VICTORLINK64.md`).
- **Later:** more maps, special enemy types, high scores, settings, controller support, release build. Assets & licenses: see `ASSETS.md`.

## Single-player feel (v4)
- Zombies: wind-up swings, lunges, stagger/knockback, head and leg pops with blood, fling-and-topple deaths (animated, not physics ragdoll), varied groans, rise-from-ground and drop-over-wall spawns; a progress watchdog unsticks blocked zombies.
- Guns: weight per weapon (move speed, kick, impact force), first-shot punch, muzzle light, heavy impacts with sparks and dust, layered reload.
- Camera: sprint FOV kick, landing bob, damage direction arcs, heartbeat + desaturation at low HP.
- Mobile: auto-fire, aim slowdown + magnetism, gyro (off/ADS/always), look curve, fixed/floating stick, fire-button size (Settings).
- Performance/lighting: Medium preset at 0.75 render scale, prop visibility ranges (LOD), darker scene with rim light, gun flashlight, red alarm beacons from round 6.
- `-- --clip=DIR` runs a scripted 30 s trailer route (use with `--fixed-fps 30 --write-movie out.avi`) and saves 6 stills.

## v7 single-player polish

- **Scenery:** CC0 ambientCG PBR materials (concrete, brick, asphalt, plaster, rust, wood), CC0 Quaternius props (wrecked cars, dumpsters, debris, dead trees, barriers, street lights), Poly Haven night HDRI sky, layered depth fog + mist cards, fire barrels, procedural blood/grime decals.
- **Viewmodel:** CC0 rigged WRAD arms on a separate viewmodel layer/camera (no wall clipping, fixed 60° FOV), two-bone IK to grip and fore-end, sway/bob/sprint/ADS/reload/swap motion.
- **Zombies:** rotting skin with wounds and blood runs, glowing eyes, procedural hunch/limp/head-twitch, reaching arms when close, arm dismemberment on heavy hits; distinct silhouettes per type.
- **Touch HUD:** floating left stick, right-half look, big FIRE (+ optional left FIRE), thumb arc (ADS, reload, jump, crouch, grenade, swap, knife, skill), contextual Use/Buy, neon icons, safe-area aware. **Settings → Controls…** has size/opacity/fire-size sliders and a drag layout editor (saved locally; overlapping or off-screen drops are rejected).
- **Movement:** jump (Space / touch), crouch toggle (C / Ctrl / touch); crouch while sprinting still slides.
- Also in v7: Pact Stone quest, alt-ammo, boss round, run stats + high score, announcer.

## v6 single-player polish (classic round-based feel)
- **Gunfeel** (`scripts/rules/gun_feel.gd`): per-weapon ADS zoom (Rail Lancer zooms hardest, Scatterbolt least) with zoom-matched aim sensitivity, extra camera kick scaled by weight (softer when aiming) and weight-based recovery, coloured hitmarkers (body / head / armor / kill / head-kill) with a hit tick, two-frame muzzle flash flicker, flesh/metal/wall impact and ricochet sounds, heavier reload beats.
- **Zombies**: gait tiers by round (`scripts/rules/gait.gd`: walkers only on rounds 1-2, joggers from round 3, sprinters from round 6, mostly sprinters by round 12), planks visibly yanked off windows one by one, a two-stage climb-in over the sill, directional hit reactions (`scripts/rules/hit_react.gd`: head snap, left/right twist, leg stumble, knockback).
- **Map flow**: buyable doors now judder, slide down with dust, rumble and a chain rattle; new atmospheric round-start and round-end stings with the music ducked underneath.
- **Mobile**: touch buttons re-laid on two thumb arcs around FIRE (`scripts/rules/touch_layout.gd`, tested for no overlaps from 4:3 to 20:9); AIM on touch snaps toward the nearest zombie in a 12 degree cone when aim assist is on.

## v5 single-player polish
- Special zombies (`scripts/rules/zombie_types.gd`): **Sprinter** (lean, shriek), **Brute** every 8 rounds (armor plates, body-shot armor, guaranteed RESTOCK), **Bloater** (glowing pustules, bursts into a damaging gas cloud).
- PhysicalBone3D ragdolls (capped by quality preset) and gibs on explosive kills.
- Neon cyan->magenta HUD with a painted tally, points tick-up, screen blood; round-start rumble, last-kill slow-mo, crate/forge jingles.
- 30 s skippable first-run tutorial (move, shoot, rebuild, buy) - replay it from the menu Armory.
- **Pump Station** expansion south of the Loading Yard (1250) with the new **Marksman Mist** perk (2500: headshots x3 instead of x2, tighter ADS).
- Menu **Armory**: choose which wall gun hangs in the spawn room.

---

## Victorious fleet

VICTOR ZOMBIES is part of the [Victorious Framework](https://victorious-framework.pages.dev), a family of Android and PC tools by Victorious. **Every app works standalone; fleet integrations are optional** and never required.

Related: [droidcommand-AI](https://github.com/Victorious93/droidcommand-AI) (fleet controller), [victorious-fleet](https://github.com/Victorious93/victorious-fleet) (index of all fleet apps), [fleet-manifest](https://github.com/Victorious93/fleet-manifest) (fleet status feed). The full roster lives in [victorious-fleet](https://github.com/Victorious93/victorious-fleet), and live status is in [fleet-manifest](https://github.com/Victorious93/fleet-manifest).

## Contributing

Issues and pull requests are welcome. Keep changes focused, match the existing code style, never commit secrets or release keys, and keep any fleet integration optional so the app still works on its own. Open a PR against the default branch and wait for CI to pass.

## License

Game code is licensed under the GNU GPL v3; see [LICENSE](LICENSE). Third-party assets are CC0 with sources listed in [ASSETS.md](ASSETS.md); the town art, sounds and music are original.

## Security checks

`.github/workflows/security-scan.yml` scans for committed secrets (gitleaks, full git history) and known-vulnerable dependencies (osv-scanner, plus direct Gradle dependencies) on every pull request, on pushes to `main` and weekly. It is report-only: findings show as warnings and in the run summary, with secret values redacted, and never block a merge.
