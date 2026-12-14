class_name PerkChipLook
## v10.13: held perks show as neon chips (a colour swatch plus the name in the perk's own colour) instead of a plain
## grey text list, so what you own reads at a glance. Numbers only here; Hud draws them.

const ROW_H := 34.0
const SWATCH_W := 16.0
const SWATCH_H := 22.0
const TEXT_SIZE := 24
const TEXT_LIGHTEN := 0.4    ## how far the name colour is pulled toward light so dark perk colours stay readable
static var enabled := true   ## capture toggle (off = the old grey text list)

static func text_color(c: Color) -> Color:
	return c.lerp(Color(1, 1, 1), TEXT_LIGHTEN)

## Top edge of row i.
static func row_y(top: float, i: int) -> float:
	return top + i * ROW_H

## Perceived brightness (0..1) used to check that every name stays readable on the dark HUD.
static func luma(c: Color) -> float:
	return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
