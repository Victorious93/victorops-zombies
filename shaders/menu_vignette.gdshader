shader_type canvas_item;
// v10.37 title screen: dark #0B0F1A wash, heavier on the left behind the menu, plus an edge vignette.
void fragment() {
	float left = 1.0 - smoothstep(0.0, 0.72, UV.x);
	vec2 d = UV - vec2(0.5);
	float vig = smoothstep(0.25, 0.75, length(d * vec2(1.0, 1.2)));
	float a = clamp(0.30 + left * 0.55 + vig * 0.45, 0.0, 0.92);
	COLOR = vec4(0.043, 0.059, 0.102, a);
}
