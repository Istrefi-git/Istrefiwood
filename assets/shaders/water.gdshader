shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque;
// Simple animated stylized water for ponds and wells.

uniform vec3 deep_color : source_color = vec3(0.16, 0.48, 0.66);
uniform vec3 shallow_color : source_color = vec3(0.42, 0.8, 0.86);
uniform float alpha = 0.85;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float w1 = sin(p.x * 1.7 + TIME * 1.3) * sin(p.y * 2.1 - TIME * 1.1);
	float w2 = sin((p.x + p.y) * 3.3 + TIME * 2.0) * 0.5;
	float w = (w1 + w2) * 0.5 + 0.5;
	vec3 col = mix(deep_color, shallow_color, w * 0.6);
	float sparkle = smoothstep(0.93, 1.0, w);
	ALBEDO = col + vec3(sparkle * 0.35);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	ALPHA = alpha;
}
