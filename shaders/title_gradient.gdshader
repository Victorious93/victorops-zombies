shader_type canvas_item;
// v10.37 title screen: cyan (#00E5FF) -> magenta (#FF2BD6) across the title text, with a subtle flicker.
uniform float flicker = 1.0;
void fragment() {
	vec3 c = mix(vec3(0.0, 0.898, 1.0), vec3(1.0, 0.169, 0.839), smoothstep(0.05, 0.95, UV.x));
	COLOR = vec4(c * flicker, COLOR.a);
}
