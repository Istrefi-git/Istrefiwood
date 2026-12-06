shader_type spatial;
// Phase 9: the one material of every merged static mesh (houses, props,
// trees, rocks). The colours come from the vertex colours; this shader adds
// the hand-made feel cheaply, in a single draw call:
//  - soft world-space colour variation so flat faces read as plaster, wood
//    and stone instead of plastic,
//  - a little warmth on surfaces facing the sky and a cool tint underneath,
//  - wind: leaves and grass sway (UV2.x = how much a vertex sways),
//  - glow: windows, lanterns and embers shine (UV2.y = emission strength),
//    so they no longer need meshes of their own.

uniform float grain = 0.075;
uniform float wind = 1.0;
uniform vec3 sky_tint : source_color = vec3(1.0, 0.97, 0.9);
uniform vec3 under_tint : source_color = vec3(0.86, 0.9, 1.0);

varying vec3 world_pos;
varying vec3 world_normal;
varying float glow;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), u.x),
			mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), u.x), u.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), u.x),
			mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), u.x), u.y), u.z);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = UV2.x * wind;
	if (sway > 0.0) {
		float t = TIME * 1.1 + wp.x * 0.23 + wp.z * 0.17;
		vec3 off = vec3(sin(t) + 0.35 * sin(t * 2.7 + wp.y), 0.0, cos(t * 0.83 + 1.7) * 0.6);
		off += vec3(sin(TIME * 5.3 + wp.x * 3.1 + wp.y * 2.3), 0.0, cos(TIME * 4.7 + wp.z * 2.9)) * 0.18;
		wp += off * 0.07 * sway;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	}
	world_pos = wp;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	glow = UV2.y;
}

void fragment() {
	vec3 c = COLOR.rgb;
	// Large soft blotches plus fine grain, so big faces never look flat.
	float n = noise3(world_pos * 0.9) * 0.55 + noise3(world_pos * 4.3) * 0.3 + noise3(world_pos * 13.0) * 0.15;
	c *= 1.0 + (n - 0.5) * 2.0 * grain;
	float up = world_normal.y;
	c *= mix(under_tint, sky_tint, smoothstep(-0.6, 0.8, up));
	ALBEDO = c;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
	EMISSION = COLOR.rgb * glow;
}
