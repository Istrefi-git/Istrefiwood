shader_type spatial;
// Phase 9: the one material of every merged static mesh (houses, props,
// trees, rocks). The colours come from the vertex colours; this shader adds
// the hand-made feel cheaply, in a single draw call:
//  - soft world-space colour variation so flat faces read as plaster, wood
//    and stone instead of plastic,
//  - a little warmth on surfaces facing the sky and a cool tint underneath,
//  - wind: leaves and grass sway (UV2.x = how much a vertex sways),
//  - glow: windows, lanterns and embers shine (UV2.y = emission strength),
//    so they no longer need meshes of their own,
//  - see-through: whatever stands between the camera and the player (a
//    roof, a wall, a tree top) is cut away in a soft dithered circle, so
//    the player never disappears behind a building. Only in the camera's
//    own pass (shadows keep the full shapes).

uniform float grain = 0.075;
uniform float wind = 1.0;
uniform vec3 sky_tint : source_color = vec3(1.0, 0.97, 0.9);
uniform vec3 under_tint : source_color = vec3(0.86, 0.9, 1.0);
uniform float see_radius = 1.4;
// Phase 11: faceted low-poly shading (each triangle lit as one flat face).
uniform float facet = 1.0;
global uniform vec3 see_cam;
global uniform vec3 see_target;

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
	if (see_target.y > -100.0 && distance(CAMERA_POSITION_WORLD, see_cam) < 0.5 && world_pos.y > see_target.y + 0.3) {
		vec3 aim = see_target + vec3(0.0, 0.9, 0.0);
		vec3 seg = aim - see_cam;
		float len = length(seg);
		vec3 dir = seg / len;
		float along = dot(world_pos - see_cam, dir);
		if (along > 0.0 && along < len - 0.7) {
			float d = length(world_pos - (see_cam + dir * along));
			float cut = smoothstep(see_radius, see_radius - 0.35, d);
			float ign = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
			if (cut > ign) {
				discard;
			}
		}
	}
	// Flat face normals from the screen-space derivatives of the position,
	// turned towards the camera.
	vec3 flat_view = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(flat_view, -VERTEX) < 0.0) {
		flat_view = -flat_view;
	}
	NORMAL = normalize(mix(NORMAL, flat_view, facet));
	vec3 flat_world = normalize(cross(dFdx(world_pos), dFdy(world_pos)));
	if (dot(flat_world, CAMERA_POSITION_WORLD - world_pos) < 0.0) {
		flat_world = -flat_world;
	}
	vec3 wn = normalize(mix(world_normal, flat_world, facet));
	vec3 c = COLOR.rgb;
	// Large soft blotches plus fine grain, so big faces never look flat.
	float n = noise3(world_pos * 0.9) * 0.55 + noise3(world_pos * 4.3) * 0.3 + noise3(world_pos * 13.0) * 0.15;
	c *= 1.0 + (n - 0.5) * 2.0 * grain;
	float up = wn.y;
	c *= mix(under_tint, sky_tint, smoothstep(-0.6, 0.8, up));
	ALBEDO = c;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
	EMISSION = COLOR.rgb * glow;
}
