shader_type spatial;
// Stylized snow ground: soft drifts in world space with a faint sparkle.
// Colours are uniforms so the same shader can paint dark forest floor or
// old ruin stone too (region_builder.gd sets them per theme).

uniform vec3 color_dark : source_color = vec3(0.74, 0.8, 0.88);
uniform vec3 color_mid : source_color = vec3(0.86, 0.9, 0.95);
uniform vec3 color_light : source_color = vec3(0.96, 0.97, 1.0);
uniform vec3 color_patch : source_color = vec3(0.62, 0.68, 0.74);
uniform float patch_amount = 0.35;
uniform float sparkle = 1.0;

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
	float n = value_noise(p * 0.1) * 0.55 + value_noise(p * 0.45) * 0.3 + value_noise(p * 2.0) * 0.15;
	vec3 col = mix(color_dark, color_mid, smoothstep(0.25, 0.5, n));
	col = mix(col, color_light, smoothstep(0.5, 0.75, n));
	float worn = smoothstep(0.62, 0.82, value_noise(p * 0.06 + 7.0));
	col = mix(col, color_patch, worn * patch_amount);
	float s = step(0.985, hash(floor(p * 9.0)));
	col += vec3(s * 0.25 * sparkle);
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
