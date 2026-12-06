shader_type spatial;
// Stylized grass ground: soft multi-octave colour variation in world space.

uniform vec3 color_dark : source_color = vec3(0.24, 0.45, 0.17);
uniform vec3 color_mid : source_color = vec3(0.34, 0.57, 0.21);
uniform vec3 color_light : source_color = vec3(0.43, 0.62, 0.25);
uniform vec3 color_dry : source_color = vec3(0.6, 0.64, 0.31);

varying vec3 world_pos;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float n = value_noise(p * 0.12) * 0.55 + value_noise(p * 0.5) * 0.3 + value_noise(p * 2.2) * 0.15;
	vec3 col = mix(color_dark, color_mid, smoothstep(0.25, 0.5, n));
	col = mix(col, color_light, smoothstep(0.5, 0.75, n));
	float dry = smoothstep(0.62, 0.8, value_noise(p * 0.07 + 13.0));
	col = mix(col, color_dry, dry * 0.45);
	// Phase 9: fine speckle so the lawn reads as grass, not felt.
	float speck = value_noise(p * 9.0) * 0.6 + value_noise(p * 23.0) * 0.4;
	col *= 0.92 + speck * 0.16;
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
