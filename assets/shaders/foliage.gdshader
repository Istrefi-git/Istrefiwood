shader_type spatial;
render_mode cull_disabled;
// Phase 9: instanced ground plants (grass tufts, flowers, ferns, clover).
// COLOR = vertex colour x instance colour. UV.x = how much of that is used
// (petals 1); the rest takes `stem_color` (stems, stalks) when use_stem = 1.
// The top of every plant sways in the wind; normals point up so the plants
// are lit like the ground they grow on.

uniform float wind = 1.0;
uniform float height = 0.45;
uniform vec3 stem_color : source_color = vec3(0.31, 0.56, 0.21);
uniform float use_stem = 0.0;

varying vec3 tint;

void vertex() {
	tint = mix(COLOR.rgb, mix(stem_color, COLOR.rgb, UV.x), use_stem);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = clamp(VERTEX.y / height, 0.0, 1.0) * wind;
	float t = TIME * 1.4 + wp.x * 0.37 + wp.z * 0.29;
	VERTEX.x += (sin(t) * 0.07 + sin(TIME * 4.3 + wp.z * 3.0) * 0.015) * w;
	VERTEX.z += cos(t * 0.8 + 0.9) * 0.05 * w;
	NORMAL = normalize(mix(NORMAL, normalize((vec4(0.0, 1.0, 0.0, 0.0) * MODEL_MATRIX).xyz), 0.75));
}

void fragment() {
	// Both sides of a blade are lit like its front.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = tint;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
