class_name PromptLook
## v10.14: the interact prompt gets a dark neon plate and a colour that says whether you can pay. Cyan = affordable
## (or free), magenta-red = "need N more", light blue-white for plain prompts. Same cyan/magenta-red pair as the wall-gun
## frames from v10.11/v10.12. Pure functions; Hud draws the plate.

const PROMPT_Y := 100.0       ## v10.15: prompt centre, px below screen centre (was 120; it crowded the info line)
const INFO_TOP_Y := 150.0     ## top of the info line box, px below screen centre
const PLATE_HALF_H := 26.0    ## about half the plate height at 28 px text
const AFFORD := Color(0.0, 0.9, 1.0)
const COLD := Color(0.95, 0.2, 0.55)
const PLAIN := Color(0.78, 0.9, 1.0)
const PLATE_BG := Color(0.043, 0.059, 0.102, 0.78)   ## fleet #0B0F1A
const PAD := Vector2(22.0, 8.0)
const BORDER := 2.0
static var enabled := true    ## capture toggle (off = the old plain white text)

static func is_unaffordable(prompt: String) -> bool:
	return prompt.contains("(need ") and prompt.contains(" more)")

static func is_priced(prompt: String) -> bool:
	return prompt.contains(" points")

static func color_for(prompt: String) -> Color:
	if is_unaffordable(prompt): return COLD
	if is_priced(prompt): return AFFORD
	return PLAIN
