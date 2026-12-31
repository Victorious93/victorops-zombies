shader_type spatial;
// v10.44 first-person arms (owner, 2026-12-30: "the hand holding the gun ... just doesn't look like a hand").
// The arms were one flat olive colour, so hand, fingers and sleeve read as a single grey blob under the
// viewmodel fill light. Now the hands use the rig's own CC0 skin map, toned from pink to a natural, slightly
// grimy skin, and the forearms wear a dark jacket sleeve with a cuff at the wrist. COLOR.r is how much each
// vertex belongs to the hand (its weight on the wrist and finger bones, baked in FpsArms).
render_mode cull_back;
uniform sampler2D skin_tex : source_color, filter_linear_mipmap;
uniform vec3 skin_tone : source_color = vec3(0.42, 0.29, 0.22);   // dark on purpose: the viewmodel fill light sits a hand away
uniform vec3 sleeve : source_color = vec3(0.11, 0.12, 0.10);
uniform vec3 cuff : source_color = vec3(0.05, 0.05, 0.05);
varying float hand_w;
void vertex() { hand_w = COLOR.r; }
void fragment() {
	vec3 s = texture(skin_tex, UV).rgb;
	float l = dot(s, vec3(0.299, 0.587, 0.114));
	// keep the map's knuckles, creases and veins (its light and dark) but not its pink
	float d = clamp((l - 0.55) * 2.2 + 0.5, 0.0, 1.0);   // stretch the map's light and dark: creases, knuckles, veins
	vec3 skin = skin_tone * (0.45 + 0.9 * d) * mix(vec3(1.0), s / max(l, 0.05), 0.15);
	// woven sleeve: a faint cross-hatch so it reads as cloth, not plastic
	float weave = 0.92 + 0.08 * sin(UV.x * 900.0) * sin(UV.y * 900.0);
	vec3 cloth = sleeve * weave;
	float h = smoothstep(0.55, 0.85, hand_w);
	float c = smoothstep(0.2, 0.45, hand_w) * (1.0 - h);   // a dark cuff band where the sleeve meets the wrist
	ALBEDO = mix(mix(cloth, cuff, c), skin, h);
	ROUGHNESS = mix(0.92, 0.55, h);
	SPECULAR = mix(0.15, 0.35, h);
	SSS_STRENGTH = 0.0;
}
