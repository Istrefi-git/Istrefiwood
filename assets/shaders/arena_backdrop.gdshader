shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// Phase 12: the painted backdrop of a battle. One big dome round the arena
// with a graded sky, a sun or moon with rays, clouds, stars and up to three
// layers of silhouettes (hills, mountains, woods, columns, spikes) that fade
// into the haze, and a ceiling of hanging rock for caves.

uniform vec3 eye = vec3(0.0, 2.6, 8.6);
uniform vec3 sky_top : source_color = vec3(0.3, 0.55, 0.85);
uniform vec3 sky_low : source_color = vec3(0.8, 0.9, 0.95);
uniform vec3 haze : source_color = vec3(0.8, 0.88, 0.9);
uniform float sky_height = 0.5;
uniform vec3 orb_color : source_color = vec3(1.0, 0.95, 0.8);
uniform vec2 orb_pos = vec2(-0.1, 0.12);
uniform float orb_size = 0.03;
uniform float orb_halo = 0.5;
uniform float rays = 0.0;
uniform vec3 cloud_color : source_color = vec3(1.0);
uniform float clouds = 0.0;
uniform float stars = 0.0;
// kind: 0 none, 1 hills, 2 mountains, 3 conifers, 4 round trees,
//       5 stone steps, 6 columns, 7 volcano, 8 spikes
uniform int kind_a = 0;
uniform int kind_b = 0;
uniform int kind_c = 0;
uniform vec3 color_a : source_color = vec3(0.6);
uniform vec3 color_b : source_color = vec3(0.4);
uniform vec3 color_c : source_color = vec3(0.2);
uniform vec2 size_a = vec2(0.04, 0.12); // base, height
uniform vec2 size_b = vec2(0.02, 0.08);
uniform vec2 size_c = vec2(0.0, 0.06);
uniform vec3 cap_color : source_color = vec3(0.95, 0.97, 1.0);
uniform float caps = 0.0;
uniform vec3 glow_color : source_color = vec3(1.0, 0.45, 0.12);
uniform float ceiling = 0.0; // 0 none, else how far down the roof hangs
uniform vec3 ceiling_color : source_color = vec3(0.08);
uniform float seed = 0.0;

varying vec3 dir;

float h1(float x) {
	return fract(sin(x * 127.1 + seed * 3.7) * 43758.5453);
}

float h2(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float n1(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(h1(i), h1(i + 1.0), f * f * (3.0 - 2.0 * f));
}

float n2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), u.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Piecewise straight ridge line: real peaks instead of soft waves.
float peaks(float x) {
	float i = floor(x);
	return mix(h1(i), h1(i + 1.0), fract(x));
}

float ridge(int kind, float x, float s) {
	x += s * 7.3;
	if (kind == 1) {
		return n1(x * 2.2) * 0.65 + n1(x * 5.7) * 0.28 + n1(x * 31.0) * 0.05;
	}
	if (kind == 2 || kind == 7) {
		float m = peaks(x * 4.2) * 0.62 + peaks(x * 11.0 + 3.0) * 0.26 + peaks(x * 37.0) * 0.1;
		if (kind == 7) {
			float d = abs(x - s * 7.3 - orb_pos.x);
			float cone = max(0.0, 1.45 - d * 4.6);
			m = max(m * 0.5, min(cone, 1.12 + n1(x * 40.0) * 0.05));
		}
		return m;
	}
	if (kind == 3) {
		float best = 0.0;
		for (int k = 0; k < 2; k++) {
			float q = x * (13.0 + float(k) * 6.0) + float(k) * 0.5;
			float i = floor(q);
			float f = abs(fract(q) - 0.5) * 2.0;
			float t = (0.55 + 0.45 * h1(i + float(k) * 31.0)) * (1.0 - f * 0.85);
			t += (fract(f * 5.0) - 0.5) * 0.07;
			best = max(best, t);
		}
		return best * 0.8 + n1(x * 2.0) * 0.25;
	}
	if (kind == 4) {
		float best = 0.0;
		for (int k = 0; k < 2; k++) {
			float q = x * (8.0 + float(k) * 5.0) + float(k) * 0.5;
			float i = floor(q);
			float f = (fract(q) - 0.5) * 2.0;
			best = max(best, (0.5 + 0.4 * h1(i + float(k) * 17.0)) * sqrt(max(0.0, 1.0 - f * f * 0.8)));
		}
		return best * 0.8 + n1(x * 2.0) * 0.22 + n1(x * 60.0) * 0.05;
	}
	if (kind == 5) {
		float q = x * 17.0;
		return 0.25 + 0.6 * h1(floor(q)) * (0.6 + 0.4 * n1(x * 2.0)) + 0.1 * h1(floor(q * 2.6));
	}
	if (kind == 6) {
		float q = x * 7.0;
		float i = floor(q);
		float f = abs(fract(q) - 0.5);
		float col = step(f, 0.17) * (0.45 + 0.55 * h1(i)) + step(f, 0.21) * 0.1;
		float beam = step(0.55, h1(i + 9.0)) * 0.0;
		return max(0.14 + n1(x * 14.0) * 0.08, col + beam);
	}
	if (kind == 8) {
		float best = 0.0;
		for (int k = 0; k < 2; k++) {
			float q = x * (9.0 + float(k) * 7.0) + float(k) * 0.37;
			float i = floor(q);
			float f = fract(q);
			float c = 0.3 + 0.4 * h1(i + 5.0);
			float t = f < c ? f / c : (1.0 - f) / (1.0 - c);
			best = max(best, t * (0.45 + 0.55 * h1(i + float(k) * 23.0)));
		}
		return best;
	}
	return 0.0;
}

vec3 layer(vec3 under, int kind, vec3 col, vec2 size, float x, float y, float s, float fade) {
	if (kind == 0) {
		return under;
	}
	float top = size.x + size.y * ridge(kind, x, s);
	float px = fwidth(y) * 1.2 + 0.0004;
	float inside = smoothstep(top + px, top - px, y);
	if (inside <= 0.0) {
		return under;
	}
	float depth = clamp((top - y) / max(size.y, 0.001), 0.0, 1.0);
	vec3 c = col;
	if (kind == 2 || kind == 7) {
		// Lit and shaded faces running down from every peak.
		float face = peaks(x * 11.0 + s * 80.3 + depth * 2.2) - peaks(x * 11.0 + s * 80.3 + depth * 2.2 + 0.35);
		c *= 1.0 + clamp(face, -0.5, 0.5) * 0.55;
		float snow = smoothstep(0.34, 0.24, depth + (n1(x * 46.0 + s) - 0.5) * 0.3) * caps;
		c = mix(c, cap_color * (1.0 + clamp(face, -0.4, 0.4) * 0.35), snow);
		if (kind == 7) {
			float d = abs(x - orb_pos.x);
			float run = smoothstep(0.55, 0.9, n1((x - orb_pos.x) * 60.0 + depth * 3.0)) * smoothstep(0.16, 0.02, d) * smoothstep(1.0, 0.0, depth);
			c += glow_color * run * 1.4;
			c += glow_color * smoothstep(0.1, 0.0, depth) * smoothstep(0.12, 0.05, d) * 1.6;
		}
	} else {
		float dabs = n2(vec2(x * 42.0, y * 95.0) + s * 9.0) * 0.6 + n2(vec2(x * 110.0, y * 210.0)) * 0.4;
		c *= 0.9 + 0.2 * smoothstep(0.42, 0.6, dabs);
		// A thin edge of light along the top.
		c *= 1.0 + 0.28 * smoothstep(0.14, 0.0, depth);
	}
	c = mix(c, haze, clamp(fade + depth * (1.0 - fade) * 0.42, 0.0, 1.0));
	return mix(under, c, inside);
}

void vertex() {
	dir = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - eye;
}

void fragment() {
	float x = atan(dir.x, -dir.z);
	float y = dir.y / max(length(dir.xz), 0.001);
	vec3 col = mix(sky_low, sky_top, smoothstep(0.0, sky_height, y));
	vec2 to_orb = vec2(x, y) - orb_pos;
	float od = length(to_orb);
	if (stars > 0.0) {
		vec2 sp = vec2(x, y) * 70.0;
		vec2 cell = floor(sp);
		float st = h2(cell + 3.0);
		float tw = 0.6 + 0.4 * sin(TIME * (1.0 + st * 2.0) + st * 40.0);
		col += vec3(step(0.955, st) * smoothstep(0.16, 0.05, length(fract(sp) - 0.5)) * tw * stars * smoothstep(0.02, 0.2, y));
	}
	col += orb_color * orb_halo * (exp(-od * 5.0) * 0.55 + exp(-od * 16.0) * 0.5);
	if (rays > 0.0) {
		float a = atan(to_orb.x, to_orb.y);
		float r = n1(a * 3.0 + TIME * 0.04) * 0.7 + n1(a * 8.0 - TIME * 0.03) * 0.3;
		col += orb_color * smoothstep(0.35, 0.9, r) * rays * 0.6 * exp(-od * 3.2);
	}
	if (orb_size > 0.0) {
		col = mix(col, orb_color * 1.15, smoothstep(orb_size, orb_size - 0.003, od));
	}
	if (clouds > 0.0) {
		vec2 cp = vec2(x * 3.2 + TIME * 0.006, y * 11.0);
		float c = n2(cp) * 0.5 + n2(cp * 2.3 + 4.0) * 0.3 + n2(cp * 5.1) * 0.2;
		float body = smoothstep(0.62 - clouds * 0.3, 0.68 - clouds * 0.3, c) * smoothstep(0.03, 0.12, y);
		float lit = smoothstep(0.0, 0.14, c - n2((cp + vec2(0.0, 0.35)) * 2.3 + 4.0) * 0.55);
		col = mix(col, mix(mix(cloud_color, sky_low, 0.45), cloud_color, lit), body * 0.85);
	}
	col = layer(col, kind_a, color_a, size_a, x, y, 1.0, 0.22);
	col = layer(col, kind_b, color_b, size_b, x, y, 2.0, 0.08);
	col = layer(col, kind_c, color_c, size_c, x, y, 3.0, 0.0);
	if (ceiling > 0.0) {
		float drop = 0.5 - ceiling * (0.45 + 0.55 * ridge(8, x, 5.0));
		float near_drop = 0.5 - ceiling * (0.2 + 0.6 * ridge(8, x * 0.6, 9.0));
		float px = fwidth(y) * 1.2;
		col = mix(col, mix(ceiling_color, haze, 0.35), smoothstep(drop - px, drop + px, y));
		col = mix(col, ceiling_color, smoothstep(near_drop - px, near_drop + px, y));
	}
	col = mix(haze, col, smoothstep(-0.012, 0.016, y));
	ALBEDO = col;
}
