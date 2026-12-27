shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Phase 12: a curtain that streams downwards: lava falls, waterfalls,
// frozen falls (speed 0) and hanging magic light. UV.y runs downwards.

uniform vec3 color_a : source_color = vec3(0.8, 0.2, 0.05);
uniform vec3 color_b : source_color = vec3(1.0, 0.8, 0.35);
uniform float speed = 0.5;
uniform float glow = 1.5;
uniform vec2 stretch = vec2(5.0, 1.6);
uniform float alpha = 1.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = UV * stretch - vec2(0.0, TIME * speed);
	float n = noise(p) * 0.6 + noise(p * vec2(2.6, 1.7) + 7.0) * 0.4;
	float edge = min(UV.x, 1.0 - UV.x) * 2.0 + (noise(vec2(UV.x * 3.0, UV.y * 6.0 - TIME * speed)) - 0.5) * 0.3;
	vec3 c = mix(color_a, color_b, smoothstep(0.38, 0.62, n));
	ALBEDO = c * glow;
	ALPHA = smoothstep(0.02, 0.16, edge) * alpha;
}
