shader_type spatial;
// v7.14 zombie rim + wound sheen overlay. Unshaded and lamp-independent, so warm lamps can never
// tint the skin orange (the v7.13 rim experiment). Cool moonlight edge + a few wet dark-red wound
// patches placed in object space (they stay put on the body as it animates). One cheap pass.
// v10.2: a second noise octave and a per-instance seed so two zombies at the same health don't
// share the exact same scabs, without breaking material batching.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 rim_color : source_color = vec4(0.55, 0.66, 0.78, 1.0);
uniform float rim_strength = 0.22;
uniform float wound = 0.0;          // 0 healthy .. 1 near death
uniform float wound_seed = 0.0;
instance uniform float wound_id = 0.0;
instance uniform float wound_scale = 1.0;   // v10.28: the human bodies are in metres, so their patches need a finer noise
varying vec3 opos;
void vertex() { opos = VERTEX * wound_scale; }
float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float vnoise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y);
	float b = mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y);
	return mix(a, b, f.z);
}
void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 3.0) * rim_strength;
	vec3 seed = vec3(wound_seed + wound_id * 1.7);
	float n = vnoise(opos * 5.5 + seed);
	float n2 = vnoise(opos * 11.0 + seed * 2.1);
	float patch = max(
		smoothstep(0.76 - wound * 0.22, 0.86 - wound * 0.18, n),
		smoothstep(0.84 - wound * 0.16, 0.93 - wound * 0.10, n2) * 0.9
	) * step(0.01, wound);
	// v10.44: darker, drier wounds (the owner read the old bright glint as glowing), with a bruised rim round
	// each patch so it reads as torn flesh, not paint: dried blood core, purple-brown bruise edge, faint wet glint
	float wet = pow(ndv, 8.0) * 0.18;
	float edge = clamp(patch * (1.0 - patch) * 4.0, 0.0, 1.0);
	vec3 blood = vec3(0.13, 0.012, 0.01) + vec3(0.22, 0.03, 0.02) * wet;
	vec3 bruise = vec3(0.16, 0.07, 0.10);
	blood = mix(blood, bruise, edge * 0.6);
	ALBEDO = mix(rim_color.rgb, blood, patch);
	ALPHA = clamp(max(rim, patch * (0.62 + wound * 0.32)), 0.0, 0.9);
}
