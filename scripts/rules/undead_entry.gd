class_name UndeadEntry
## v10.5 classic entry staging (original): undead claw up out of the ground hands-first, and reach
## through boarded windows while they tear planks off. Barricade frames keep splintered stubs where a
## plank was ripped away, so a half-torn window reads at a glance. Pure rules, no scene access.

const VOICES := 6               ## groan_v106_1..6 (tools/gen_audio_v106.py; smoother rebuild of the v10.5 throats)
const ATTACKS := 3              ## attack_v106_1..3
const TELLS := 3                ## v10.32 crawl_v1032_1..3 and special_v1032_1..3 (tools/gen_audio_v1032.py)
const SCAR_LIFE := 9.0          ## seconds the churned-dirt grave scar stays after a rise
const STUB_LEN := 0.42          ## splintered plank stub length left on each side (about 0.25 m shows inside the opening)

## Arms during the rise: up and clawing for the first two thirds, then lowering as the body clears.
static func rise_reach(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	if k < 0.66: return 1.0
	return clampf(1.0 - (k - 0.66) / 0.34, 0.0, 1.0) * 0.8 + 0.2

## Extra overhead lift while rising: arms straight up out of the dirt at first, level by 80 % of the climb.
static func rise_lift(k: float) -> float:
	return clampf(1.0 - clampf(k, 0.0, 1.0) / 0.8, 0.0, 1.0)

## Reach through the gap while tearing: full when planks are gone, half while the frame is still boarded.
static func tear_reach(planks_left: int, max_planks: int) -> float:
	if max_planks <= 0: return 1.0
	return lerpf(1.0, 0.55, clampf(float(planks_left) / float(max_planks), 0.0, 1.0))

## A plank slot shows splintered stubs once that plank has been torn off (slots >= planks_left).
static func stub_visible(slot: int, planks_left: int) -> bool:
	return slot >= planks_left

## Which original voice a zombie uses: heavy types share the deepest throats, the rest spread out.
static func voice_for(type: String, roll: int) -> int:
	if type == "brute" or type == "warden": return 4 if posmod(roll, 2) == 0 else 2
	if type == "sprinter" or type == "courser" or type == "wisp": return [3, 5][posmod(roll, 2)]
	return posmod(roll, VOICES) + 1

static func groan_sound(voice: int) -> String:
	return "groan_v106_%d" % clampi(voice, 1, VOICES)

## v10.32: the idle voice a zombie uses. Anything crawling (the Crawler type, or a walker after a leg shot)
## rasps and drags across the floor; a Special hums and shrieks; everyone else groans in their own voice.
static func idle_sound(type: String, crawling: bool, voice: int, roll: int) -> String:
	if type == "wisp": return "alt_shock_v7"   # v10.48: a crackle, not a voice
	if type == "special": return "special_v1032_%d" % (posmod(roll, TELLS) + 1)
	if crawling: return "crawl_v1032_%d" % (posmod(roll, TELLS) + 1)
	return groan_sound(voice)

static func attack_sound(roll: int) -> String:
	return "attack_v106_%d" % (posmod(roll, ATTACKS) + 1)

## Grave scar fade: solid for most of its life, then fades out over the last 30%.
static func scar_alpha(age: float) -> float:
	if age <= 0.0: return 1.0
	var k := age / SCAR_LIFE
	if k >= 1.0: return 0.0
	return 1.0 if k < 0.7 else 1.0 - (k - 0.7) / 0.3
