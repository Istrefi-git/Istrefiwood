// Phase 12: painted grounds shared by the battle arenas (arena_ground) and
// the world (world_ground). paint() returns the colour, and in w how much of
// it is seam (the gap between stones, planks or plates).
// kind: 0 soft, 1 cobbles, 2 slabs, 3 ring paving, 4 planks, 5 cracked plates

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec2 hash22(vec2 p) {
	return vec2(hash(p), hash(p + 17.7));
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// x = distance to the nearest edge between two cells, y = the cell's number
vec2 cells(vec2 p) {
	vec2 i = floor(p);
	float f1 = 9.0;
	float f2 = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			float d = length(c + 0.15 + 0.7 * hash22(c) - p);
			if (d < f1) {
				f2 = f1;
				f1 = d;
				id = hash(c + 5.0);
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	return vec2(f2 - f1, id);
}

// A block in a grid of size `b`: x = distance to its edge, y = number,
// z = +1 near the upper left edge, -1 near the lower right (a chiselled bevel).
vec3 block(vec2 p, vec2 b, float shift) {
	float row = floor(p.y / b.y);
	p.x += row * shift * b.x + hash(vec2(row, 3.0)) * b.x * 0.3;
	vec2 c = floor(p / b);
	vec2 f = p - c * b;
	vec2 e = min(f, b - f);
	float bev = (f.x < b.x - f.x && e.x < e.y) || (f.y < b.y - f.y && e.y <= e.x) ? 1.0 : -1.0;
	return vec3(min(e.x, e.y), hash(c + 1.3), bev);
}

vec4 paint(int kind, vec2 p, vec3 a, vec3 b, vec3 line, float scale) {
	float big = noise(p * 0.35 + 3.0) * 0.6 + noise(p * 1.1) * 0.4;
	vec3 col;
	float seam = 0.0;
	if (kind == 1 || kind == 5) {
		vec2 c = cells(p * scale + (noise(p * 1.7) - 0.5) * (kind == 5 ? 0.5 : 0.15));
		float w = kind == 5 ? 0.07 : 0.16;
		seam = 1.0 - smoothstep(w * 0.45, w, c.x);
		col = mix(a, b, clamp(c.y * 0.75 + big * 0.35, 0.0, 1.0));
		col *= 0.88 + 0.2 * smoothstep(0.1, 0.6, c.x);
	} else if (kind == 2 || kind == 3 || kind == 4) {
		vec3 k;
		if (kind == 3) {
			float r = length(p);
			float w = 1.25 / scale;
			float ring = floor(r / w);
			float count = max(5.0, floor(ring * 5.0 + 5.0));
			float ang = (atan(p.y, p.x) / TAU + 0.5) * count + ring * 0.37;
			float around = TAU * (ring + 0.5) * w / count;
			vec2 f = vec2(fract(ang) * around, fract(r / w) * w);
			vec2 e = min(f, vec2(around, w) - f);
			k = vec3(min(e.x, e.y), hash(vec2(mod(floor(ang), count), ring)), f.y > w * 0.5 == p.y < 0.0 ? 1.0 : -1.0);
		} else if (kind == 4) {
			k = block(p.yx * scale, vec2(4.5, 0.62), 0.37);
		} else {
			k = block(p * scale, vec2(1.7, 1.25), 0.5);
		}
		float wob = (noise(p * 3.0) - 0.5) * 0.05;
		seam = 1.0 - smoothstep(0.02, 0.06, k.x + wob);
		col = mix(a, b, clamp(k.y * 0.8 + big * 0.3, 0.0, 1.0));
		col *= 1.0 + k.z * 0.16 * (1.0 - smoothstep(0.05, 0.13, k.x + wob));
		if (kind == 4) {
			col *= 0.9 + 0.2 * noise(vec2(p.x * 16.0, p.y * 1.1) + k.y * 30.0);
		} else {
			// chips and hairline cracks in some of the stones
			float crack = abs(noise(p * 2.1 + k.y * 9.0) - 0.5);
			col *= 1.0 - 0.3 * step(0.62, k.y) * (1.0 - smoothstep(0.0, 0.022, crack));
		}
	} else {
		// Soft ground in painted patches with small brush dabs.
		float n = big + (noise(p * 4.0) - 0.5) * 0.22;
		float step_n = smoothstep(0.34, 0.4, n) * 0.45 + smoothstep(0.55, 0.6, n) * 0.55;
		col = mix(a, b, step_n);
		vec2 q = p * 2.6 * scale;
		vec2 c = floor(q);
		vec2 f = fract(q) - 0.5 - (hash22(c) - 0.5) * 0.5;
		float dab = smoothstep(0.17, 0.12, length(f * vec2(0.55, 1.5)));
		float pick = hash(c + 8.0);
		col = mix(col, pick > 0.5 ? mix(col, b * 1.12, 0.6) : mix(col, line, 0.55), dab * step(0.45, abs(pick - 0.5) * 2.0));
	}
	col = mix(col, line, seam);
	return vec4(col, seam);
}
