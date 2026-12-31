shader_type spatial;
// v10.46 Haven Dome: a see-through healing field. Bright at the rim (where you look across it), clear in
// the middle so you can still aim out of it, with a slow band of light climbing it. Unshaded, no shadows.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.35, 1.0, 0.65, 1.0);
uniform float strength = 1.0;
varying vec3 lpos;
void vertex() { lpos = VERTEX; }
void fragment() {
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = pow(1.0 - ndv, 2.5);
	float band = smoothstep(0.9, 1.0, sin(lpos.y * 5.0 - TIME * 2.0));
	ALBEDO = tint.rgb;
	ALPHA = clamp((rim * 0.55 + band * 0.08 + 0.025) * strength, 0.0, 1.0);
}
