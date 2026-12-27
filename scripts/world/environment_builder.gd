extends RefCounted
## Creates the sky, sun and post-processing for a warm, sunny fantasy afternoon.
## Phase 9: a lower, warmer sun (longer soft shadows), cooler fill light in
## the shadows, less washed-out exposure and a little haze for depth.
## Uses only features supported by the Compatibility renderer (web + mobile).


static func build(parent: Node) -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("4f93d8")
	sky_mat.sky_horizon_color = Color("cfe8f2")
	sky_mat.ground_horizon_color = Color("cfe8f2")
	sky_mat.ground_bottom_color = Color("5f8a4c")
	sky_mat.sun_angle_max = 25.0
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.45
	env.ambient_light_color = Color("c4d4ff")
	env.ambient_light_energy = 0.48
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.66
	env.tonemap_white = 1.45
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_strength = 0.9
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.fog_enabled = true
	env.fog_light_color = Color("d8e4dc")
	env.fog_density = 0.0032
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.16
	env.adjustment_brightness = 1.0

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	parent.add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-44.0, -38.0, 0.0)
	sun.light_color = Color("ffe6bf")
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 64.0
	parent.add_child(sun)
