shader_type spatial;
// Phase 12: the floor of a battle arena, painted in one draw call: an outer
// ground and an inner fighting circle (each soft earth, cobbles, slabs,
// ring paving, planks or cracked plates) with a ragged edge between them, a
// path leading away, pools of water or lava, and a ring of glowing runes.

uniform vec3 haze : source_color = vec3(0.8);
uniform vec2 haze_range = vec2(18.0, 52.0);
// kind: 0 soft, 1 cobbles, 2 slabs, 3 ring paving, 4 planks, 5 cracked plates
uniform int outer_kind = 0;
uniform vec3 outer_a : source_color = vec3(0.3, 0.45, 0.2);
uniform vec3 outer_b : source_color = vec3(0.45, 0.6, 0.27);
uniform vec3 outer_line : source_color = vec3(0.2, 0.3, 0.15);
uniform float outer_scale = 1.0;
uniform int inner_kind = 0;
uniform vec3 inner_a : source_color = vec3(0.55, 0.43, 0.28);
uniform vec3 inner_b : source_color = vec3(0.7, 0.57, 0.38);
uniform vec3 inner_line : source_color = vec3(0.35, 0.26, 0.17);
uniform float inner_scale = 1.0;
uniform float radius = 5.0;
uniform float ragged = 1.2;
uniform float path_width = 0.0;
uniform float path_bend = 1.5;
uniform vec3 line_glow : source_color = vec3(1.0, 0.4, 0.1);
uniform float outer_glow = 0.0;
uniform float inner_glow = 0.0;
uniform float liquid = 0.0; // how much of the outer ground is pools
uniform vec3 liquid_a : source_color = vec3(0.9, 0.25, 0.05);
uniform vec3 liquid_b : source_color = vec3(1.0, 0.75, 0.25);
uniform float liquid_glow = 0.0;
uniform vec3 rune_color : source_color = vec3(0.4, 1.0, 0.8);
uniform float rune_radius = 0.0;
uniform float rune_glow = 1.0;
uniform float gloss = 0.0;
uniform float tone = 0.9;

varying vec3 wp;

#include "res://assets/shaders/ground_paint.gdshaderinc"

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float r = length(p * vec2(1.0, 1.1));
	float rag = (noise(p * 0.9 + 20.0) - 0.5) * ragged + (noise(p * 3.4) - 0.5) * ragged * 0.35;
	float inside = r + rag - radius;
	if (path_width > 0.0) {
		float back = max(0.0, -p.y);
		float cx = sin(back * 0.13) * path_bend;
		float path = abs(p.x - cx) + rag * 0.5 - path_width * (1.0 + back * 0.01);
		inside = min(inside, p.y < -2.0 ? path : 100.0);
	}
	float m = smoothstep(0.12, -0.12, inside);
	vec4 o = vec4(0.0);
	vec4 i = vec4(0.0);
	if (m < 1.0) {
		o = paint(outer_kind, p, outer_a, outer_b, outer_line, outer_scale);
	}
	if (m > 0.0) {
		i = paint(inner_kind, p, inner_a, inner_b, inner_line, inner_scale);
	}
	vec3 col = mix(o.rgb, i.rgb, m);
	vec3 emit = line_glow * mix(o.a * outer_glow, i.a * inner_glow, m) * (0.75 + 0.25 * sin(TIME * 1.3 + noise(p * 0.6) * 9.0));
	// The circle's worn edge: dark outside, a light lip inside.
	col *= 1.0 - 0.28 * smoothstep(0.5, 0.05, abs(inside - 0.12)) * (1.0 - m * 0.6);
	float rough = 0.95;
	if (liquid > 0.0) {
		float pool = noise(p * 0.23 + 40.0) * 0.75 + noise(p * 0.8 + 11.0) * 0.25;
		pool = pool + smoothstep(radius + 1.6, radius + 0.2, r) * 0.6 - liquid;
		float wet = smoothstep(0.012, -0.012, pool);
		float shore = smoothstep(0.07, 0.0, pool) * (1.0 - wet);
		col *= 1.0 - shore * 0.45;
		emit += liquid_a * shore * 0.35 * liquid_glow;
		vec2 fl = p * 0.9 + vec2(TIME * 0.07, sin(TIME * 0.2 + p.x) * 0.1);
		float v = noise(fl) * 0.6 + noise(fl * 2.7 + 5.0 - TIME * 0.05) * 0.4;
		vec3 lq = mix(liquid_a, liquid_b, smoothstep(0.42, 0.62, v));
		lq = mix(lq, liquid_a * 0.45, smoothstep(0.42, 0.34, v) * step(0.01, liquid_glow));
		col = mix(col, lq, wet);
		emit = mix(emit, lq * liquid_glow, wet);
		rough = mix(rough, 0.12, wet * (1.0 - step(0.01, liquid_glow)));
	}
	if (rune_radius > 0.0) {
		float rr = length(p);
		float ring = smoothstep(0.05, 0.02, abs(rr - rune_radius)) + smoothstep(0.04, 0.015, abs(rr - rune_radius + 0.62));
		float a = (atan(p.y, p.x) / TAU + 0.5) * 28.0;
		float id = floor(a);
		vec2 g = vec2(fract(a) - 0.5, (rr - rune_radius + 0.31) / 0.42);
		float pick = hash(vec2(id, 7.0));
		float glyph = step(abs(g.x + 0.12), 0.05) * step(abs(g.y), 0.45);
		float slant = pick > 0.5 ? g.y * 0.6 : -g.y * 0.6 + 0.1;
		glyph = max(glyph, step(abs(g.x - 0.1 - slant * 0.4), 0.05) * step(abs(g.y - (pick - 0.5) * 0.3), 0.26));
		if (pick > 0.7) {
			glyph = max(glyph, step(abs(g.y - 0.3), 0.07) * step(abs(g.x), 0.17));
		}
		float on = clamp(ring + glyph, 0.0, 1.0);
		float pulse = 0.65 + 0.35 * sin(TIME * 1.6 - a * 0.45);
		col = mix(col, rune_color * 0.7, on * 0.8);
		emit += rune_color * on * rune_glow * pulse;
		emit += rune_color * 0.09 * rune_glow * smoothstep(0.9, 0.0, abs(rr - rune_radius + 0.3));
	}
	col *= (0.95 + noise(p * 17.0) * 0.1) * tone;
	// Far ground melts into the backdrop's haze.
	float far = smoothstep(haze_range.x, haze_range.y, length(p));
	ALBEDO = col * (1.0 - far);
	EMISSION = emit * (1.0 - far) + haze * far;
	ROUGHNESS = mix(rough, 0.35, gloss * (1.0 - o.a));
	SPECULAR = mix(0.12, 0.5, gloss);
}

// Plain soft light, but the rim light from behind (which outlines the
// fighters) leaves the floor alone, so the floor keeps its own colours. The
// Compatibility renderer ignores cull masks on directional lights.
void light() {
	if (LIGHT_IS_DIRECTIONAL && (INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).z < 0.0) {
		DIFFUSE_LIGHT += vec3(0.0);
	} else {
		float lit = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
		DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * lit / PI;
		float shine = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), mix(90.0, 14.0, ROUGHNESS));
		SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * lit * shine * (1.0 - ROUGHNESS) * 0.35;
	}
}
