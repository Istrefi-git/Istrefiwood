shader_type spatial;
// Phase 12: the ground of the villages, the wilds and the dungeons. Painted
// in one draw call: the land itself, wide patches of something else (dry
// grass, bare rock, moss), and the roads. The roads come from a small map
// baked when a place is built (ground_painter.gd): each texel holds how far
// it is to the nearest road's edge, so the edges stay smooth and can be
// frayed with noise instead of being straight strips.

#include "res://assets/shaders/ground_paint.gdshaderinc"

uniform int land_kind = 0;
uniform vec3 land_a : source_color = vec3(0.3, 0.45, 0.2);
uniform vec3 land_b : source_color = vec3(0.45, 0.58, 0.27);
uniform vec3 land_line : source_color = vec3(0.22, 0.34, 0.15);
uniform float land_scale = 1.0;
uniform vec3 patch_color : source_color = vec3(0.6, 0.6, 0.34);
uniform float patch_amount = 0.4;
uniform float sparkle = 0.0;
uniform float tone = 1.0;

uniform sampler2D road_map : filter_linear, repeat_disable, hint_default_white;
uniform vec4 road_rect = vec4(0.0, 0.0, 1.0, 1.0); // origin x z, size x z
uniform float road_range = 2.0;
uniform bool roads = false;
uniform int road_kind = 0;
uniform vec3 road_a : source_color = vec3(0.6, 0.48, 0.3);
uniform vec3 road_b : source_color = vec3(0.75, 0.61, 0.4);
uniform vec3 road_line : source_color = vec3(0.42, 0.33, 0.21);
uniform float road_scale = 1.0;
uniform float ruts = 0.0;
uniform vec3 plaza = vec3(0.0); // centre x z, radius (0 = none)
uniform vec3 plaza_a : source_color = vec3(0.6, 0.57, 0.52);
uniform vec3 plaza_b : source_color = vec3(0.75, 0.71, 0.65);
uniform vec3 plaza_line : source_color = vec3(0.42, 0.4, 0.37);

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float d = 10.0;
	if (roads) {
		vec2 uv = (p - road_rect.xy) / road_rect.zw;
		if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
			d = (textureLod(road_map, uv, 0.0).r * 2.0 - 1.0) * road_range;
			d = d > road_range * 0.97 ? 10.0 : d;
		}
	}
	float fray = (noise(p * 1.1 + 9.0) - 0.5) * 0.9 + (noise(p * 4.3) - 0.5) * 0.4;
	float edge = d + fray * smoothstep(-1.2, -0.1, d);
	float m = smoothstep(0.07, -0.07, edge);
	vec3 col = vec3(0.0);
	if (m < 1.0) {
		col = paint(land_kind, p, land_a, land_b, land_line, land_scale).rgb;
		float worn = smoothstep(0.58, 0.7, noise(p * 0.085 + 7.0) * 0.8 + noise(p * 0.6) * 0.2);
		col = mix(col, patch_color * (0.88 + 0.24 * noise(p * 2.3)), worn * patch_amount);
		// Trodden and shaded beside the road.
		col = mix(col, col * mix(road_a * 1.6, vec3(1.0), 0.35), smoothstep(0.9, 0.0, edge) * 0.55);
		if (sparkle > 0.0) {
			col += vec3(step(0.985, hash(floor(p * 9.0))) * 0.2 * sparkle);
		}
	}
	if (m > 0.0) {
		vec3 r = paint(road_kind, p, road_a, road_b, road_line, road_scale).rgb;
		if (ruts > 0.0) {
			// Two wheel tracks following the road's edges.
			float rut = smoothstep(0.16, 0.06, abs(d + 0.72 + (noise(p * 0.7) - 0.5) * 0.25)) * smoothstep(0.3, 0.55, noise(p * 0.45 + 4.0));
			r *= 1.0 - rut * 0.24 * ruts;
		}
		r *= 1.0 - 0.3 * smoothstep(-0.4, -0.02, edge);
		// Small stones along the verge.
		vec2 q = p * 2.2;
		vec2 c = floor(q);
		vec2 f = fract(q) - 0.5 - (hash22(c) - 0.5) * 0.4;
		float s = length(f * vec2(1.0, 1.25)) - 0.12 - 0.14 * hash(c + 2.0);
		float stone = step(0.62, hash(c + 4.0)) * smoothstep(0.03, -0.03, s) * smoothstep(-0.75, -0.25, edge);
		vec3 sc = mix(road_line, road_b * 1.15, 0.55 + 0.35 * hash(c + 6.0)) * (1.0 + 0.35 * clamp(-(f.x + f.y) * 2.0, -0.6, 0.6));
		r = mix(r, sc, stone * (road_kind == 0 ? 1.0 : 0.0));
		col = mix(col, r, m);
	}
	if (plaza.z > 0.0) {
		vec2 q = p - plaza.xy;
		float e = length(q) - plaza.z + (noise(p * 2.6) - 0.5) * 0.12;
		if (e < 0.5) {
			vec3 stone = paint(3, q, plaza_a, plaza_b, plaza_line, 1.15).rgb;
			// A kerb of darker stones round it, and a shadow outside.
			vec3 kerb = paint(3, q, plaza_a * 0.72, plaza_b * 0.76, plaza_line * 0.8, 2.3).rgb;
			stone = mix(stone, kerb, smoothstep(-0.56, -0.52, length(q) - plaza.z));
			col = mix(col * (0.72 + 0.56 * clamp(e, 0.0, 0.5)), stone, smoothstep(0.04, -0.04, e));
		}
	}
	col *= (0.95 + noise(p * 17.0) * 0.1) * tone;
	ALBEDO = col;
	ROUGHNESS = 0.96;
	SPECULAR = 0.12;
}
