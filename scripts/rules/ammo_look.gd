class_name AmmoLook
## v10.14: the ammo counter warns before you run dry. Magazine at or under a quarter (min 1 round) turns fleet
## magenta-red and pulses, an empty magazine with reserve says RELOAD, and no ammo at all stays solid red.

const LOW_FRACTION := 0.25
const COLD := Color(0.95, 0.2, 0.55)
const DRY := Color(1.0, 0.3, 0.25)
static var enabled := true    ## capture toggle (off = the old yellow/white counter)

enum S { OK, LOW, EMPTY_MAG, DRY }

static func state(rounds: int, reserve: int, mag_size: int) -> int:
	if rounds <= 0 and reserve <= 0: return S.DRY
	if rounds <= 0: return S.EMPTY_MAG
	if rounds <= maxi(1, int(ceil(mag_size * LOW_FRACTION))): return S.LOW
	return S.OK

static func text_for(st: int, rounds: int, reserve: int) -> String:
	return "RELOAD  %d / %d" % [rounds, reserve] if st == S.EMPTY_MAG else "%d / %d" % [rounds, reserve]

## 0.55..1.0 pulse for LOW / EMPTY_MAG, steady 1.0 otherwise.
static func pulse(st: int, t: float) -> float:
	if st == S.LOW or st == S.EMPTY_MAG: return 0.775 + 0.225 * sin(t * (7.0 if st == S.LOW else 11.0))
	return 1.0
