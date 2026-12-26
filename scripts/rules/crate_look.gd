class_name CrateLook
## v10.24: the Mystery Crate reveal showed only the spinning gun model; its name was readable only in the interact
## prompt. The revealed weapon's name now floats above the gun in neon cyan while it waits to be taken, and goes
## away with it. Presentation only: roll, price, take timer and pool are unchanged. "enabled" is the capture toggle.

static var enabled := true
const NAME_Y := 3.3    ## above the two-line MYSTERY CRATE sign (y 2.3)
const NAME_COLOR := Color(0.0, 0.9, 1.0)   ## fleet #00E5FF
