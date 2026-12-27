extends Node3D
## Phase 12: the stage every battle backdrop is built on. A theme describes
## its look in one dictionary (sky, silhouettes, floor, light, haze) and then
## adds its own props. The layers, from the back:
##   1. a painted dome (arena_backdrop.gdshader): sky, sun or moon, clouds,
##      mountains and woods as silhouettes, cave roofs,
##   2. landmarks and props between z -14 and -4 (merged into a few meshes),
##   3. the painted floor (arena_ground.gdshader) with the fighting circle,
##   4. dark shapes in the corners nearest the camera, and a soft vignette.
## Light: a neutral key light from the front left, so heroes and monsters keep
## their own colours, and a rim light from behind in the colour of the place.

const PropFactory := preload("res://scripts/world/prop_factory.gd")
const BackdropShader := preload("res://assets/shaders/arena_backdrop.gdshader")
const GroundShader := preload("res://assets/shaders/arena_ground.gdshader")
const FlowShader := preload("res://assets/shaders/arena_flow.gdshader")

## How the camera sees the stage (battle_scene.gd): the dome is painted from here.
const EYE := Vector3(0.0, 2.7, 8.8)

const VIGNETTE := """
shader_type canvas_item;
uniform vec4 tint : source_color = vec4(0.02, 0.02, 0.05, 1.0);
uniform float strength = 0.55;
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.46)) * vec2(1.0, 0.92);
	float edge = smoothstep(0.36, 0.78, length(p));
	float floor_shade = smoothstep(0.66, 1.0, UV.y) * 0.45;
	COLOR = vec4(tint.rgb, clamp(edge * strength + floor_shade, 0.0, 0.85));
}
"""

static var _dot: GradientTexture2D = null

var _rng := RandomNumberGenerator.new()


# -----------------------------------------------------------------------------
# The stage itself
# -----------------------------------------------------------------------------

## look: {
##   "sky": {uniform: value} for arena_backdrop.gdshader,
##   "ground": {uniform: value} for arena_ground.gdshader,
##   "haze": Color, "fog": float,
##   "ambient": Color, "ambient_energy": float,
##   "key": Color, "key_energy": float, "key_angle": Vector2 (pitch, yaw),
##   "rim": Color, "rim_energy": float,
##   "saturation": float, "contrast": float, "vignette": float }
func _stage(look: Dictionary) -> void:
	var haze: Color = look.get("haze", Color("c8d8dc"))
	_build_environment(look, haze)
	_build_lights(look)
	_build_dome(look.get("sky", {}), haze)
	_build_floor(look.get("ground", {}), haze)
	_build_vignette(float(look.get("vignette", 0.5)), haze)


func _build_environment(look: Dictionary, haze: Color) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = haze
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = look.get("ambient", Color("b8c0d0"))
	env.ambient_light_energy = float(look.get("ambient_energy", 0.5))
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = float(look.get("exposure", 0.8))
	env.tonemap_white = 1.5
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.fog_enabled = true
	env.fog_light_color = haze
	env.fog_density = float(look.get("fog", 0.008)) * 0.6
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = float(look.get("saturation", 1.08))
	env.adjustment_contrast = float(look.get("contrast", 1.14))
	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)


func _build_lights(look: Dictionary) -> void:
	var angle: Vector2 = look.get("key_angle", Vector2(-48.0, -34.0))
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(angle.x, angle.y, 0.0)
	sun.light_color = look.get("key", Color("fff0d8"))
	sun.light_energy = float(look.get("key_energy", 1.0))
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 30.0
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.name = "Rim"
	rim.rotation_degrees = Vector3(-24.0, 158.0, 0.0)
	rim.light_color = look.get("rim", Color("cfe0ff"))
	rim.light_energy = float(look.get("rim_energy", 0.5))
	rim.light_specular = 0.6
	add_child(rim)


func _build_dome(sky: Dictionary, haze: Color) -> void:
	var dome := MeshInstance3D.new()
	dome.name = "Backdrop"
	var mesh := SphereMesh.new()
	mesh.radius = 60.0
	mesh.height = 120.0
	mesh.radial_segments = 32
	mesh.rings = 16
	dome.mesh = mesh
	dome.position = EYE
	var mat := ShaderMaterial.new()
	mat.shader = BackdropShader
	mat.render_priority = -10
	mat.set_shader_parameter("eye", EYE)
	mat.set_shader_parameter("haze", haze)
	for key: String in sky:
		mat.set_shader_parameter(key, sky[key])
	dome.material_override = mat
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)


func _build_floor(ground: Dictionary, haze: Color) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(110, 110)
	var mi := MeshInstance3D.new()
	mi.name = "Floor"
	mi.mesh = plane
	mi.position = Vector3(0, 0, -20)
	var mat := ShaderMaterial.new()
	mat.shader = GroundShader
	mat.set_shader_parameter("haze", haze)
	for key: String in ground:
		mat.set_shader_parameter(key, ground[key])
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_vignette(strength: float, haze: Color) -> void:
	var layer := CanvasLayer.new()
	layer.name = "Vignette"
	layer.layer = 1
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = VIGNETTE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("strength", strength)
	mat.set_shader_parameter("tint", haze.darkened(0.88))
	rect.material = mat
	layer.add_child(rect)


# -----------------------------------------------------------------------------
# Light, fire and air
# -----------------------------------------------------------------------------

func _torch_light(pos: Vector3, color: Color, energy: float, light_range: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	add_child(light)
	var tw := light.create_tween().set_loops()
	tw.tween_property(light, "light_energy", energy * 1.12, 0.16)
	tw.tween_property(light, "light_energy", energy * 0.9, 0.13)


## A round soft dot, so sparks and snowflakes are not little squares.
static func _soft_dot() -> GradientTexture2D:
	if _dot == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.85))
		_dot = GradientTexture2D.new()
		_dot.gradient = g
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(0.5, 0.0)
		_dot.width = 32
		_dot.height = 32
	return _dot


static func _dot_quad(size: Vector2, additive: bool, textured: bool = true) -> QuadMesh:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.disable_fog = true
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if textured:
		mat.albedo_texture = _soft_dot()
	var qm := QuadMesh.new()
	qm.size = size
	qm.material = mat
	return qm


static func _fade(color: Color, peak: float = 0.2) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(color, 0.0))
	g.set_color(1, Color(color, 0.0))
	g.add_point(peak, color)
	g.add_point(0.7, color)
	return g


## Things in the air. mode: "drift" (motes, fireflies), "rise" (embers),
## "snow", "leaves".
func _air(mode: String, color: Color, amount: int, size: float = 0.09) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.color_ramp = _fade(color)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match mode:
		"rise":
			p.emission_box_extents = Vector3(11, 0.4, 6)
			p.position = Vector3(0, 0.3, -3.5)
			p.direction = Vector3(0.25, 1, 0)
			p.spread = 25.0
			p.gravity = Vector3(0.05, 0.12, 0)
			p.initial_velocity_min = 0.35
			p.initial_velocity_max = 1.1
			p.mesh = _dot_quad(Vector2.ONE * size, true)
		"snow":
			p.emission_box_extents = Vector3(13, 0.5, 8)
			p.position = Vector3(-2, 7.0, -2)
			p.direction = Vector3(0.45, -1, 0)
			p.spread = 14.0
			p.gravity = Vector3(0.08, -0.1, 0)
			p.initial_velocity_min = 0.8
			p.initial_velocity_max = 1.5
			p.mesh = _dot_quad(Vector2.ONE * size, false)
		"leaves":
			p.emission_box_extents = Vector3(12, 0.6, 6)
			p.position = Vector3(-3, 5.5, -3)
			p.direction = Vector3(0.9, -0.7, 0)
			p.spread = 20.0
			p.gravity = Vector3(0.1, -0.12, 0)
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 1.2
			p.angle_min = 0.0
			p.angle_max = 360.0
			p.angular_velocity_min = -140.0
			p.angular_velocity_max = 140.0
			p.mesh = _dot_quad(Vector2(size * 1.5, size * 0.8), false, false)
		_:
			p.emission_box_extents = Vector3(10, 1.8, 6)
			p.position = Vector3(0, 2.0, -3)
			p.direction = Vector3.UP
			p.spread = 180.0
			p.gravity = Vector3.ZERO
			p.initial_velocity_min = 0.05
			p.initial_velocity_max = 0.25
			p.mesh = _dot_quad(Vector2.ONE * size, true)
	add_child(p)


## Low banks of mist drifting behind the fighters.
func _mist(color: Color, amount: int = 9, height: float = 0.5) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(13, 0.25, 2.5)
	p.position = Vector3(0, height, -8.0)
	p.direction = Vector3.RIGHT
	p.spread = 10.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.35
	p.color_ramp = _fade(color, 0.35)
	p.mesh = _dot_quad(Vector2(8.0, 2.2), false)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


## A living flame with its own light (light_range 0: no light).
func _fire(pos: Vector3, size: float = 1.0, color: Color = Color("ff8a2a"), light_range: float = 7.0) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 14
	p.lifetime = 0.75
	p.preprocess = 0.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.12 * size
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0, 0.6, 0)
	p.initial_velocity_min = 0.6 * size
	p.initial_velocity_max = 1.1 * size
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 0.7))
	shrink.add_point(Vector2(0.25, 1.0))
	shrink.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = shrink
	var g := Gradient.new()
	g.set_color(0, Color(color.lerp(Color.WHITE, 0.55), 0.9))
	g.set_color(1, Color(color.darkened(0.5), 0.0))
	g.add_point(0.45, Color(color, 0.75))
	p.color_ramp = g
	p.mesh = _dot_quad(Vector2.ONE * 0.5 * size, true)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	if light_range > 0.0:
		_torch_light(pos + Vector3(0, 0.4 * size, 0.2), color.lerp(Color.WHITE, 0.25), 1.5, light_range)


## A streaming curtain: lava fall, waterfall, frozen fall, magic light.
func _curtain(pos: Vector3, size: Vector2, color_a: Color, color_b: Color, speed: float, glow: float,
		rot_y: float = 0.0, alpha: float = 1.0) -> void:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	mi.mesh = qm
	mi.position = pos
	mi.rotation_degrees.y = rot_y
	var mat := ShaderMaterial.new()
	mat.shader = FlowShader
	mat.set_shader_parameter("color_a", color_a)
	mat.set_shader_parameter("color_b", color_b)
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("glow", glow)
	mat.set_shader_parameter("alpha", alpha)
	mat.set_shader_parameter("stretch", Vector2(size.x * 2.2, size.y * 0.5))
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# -----------------------------------------------------------------------------
# Shapes shared by the themes
# -----------------------------------------------------------------------------

func _place(prop: Node3D, pos: Vector3, rot_y: float = 0.0, size: float = 1.0) -> Node3D:
	prop.position = pos
	prop.rotation_degrees.y = rot_y
	prop.scale = Vector3.ONE * size
	add_child(prop)
	return prop


## A tapered round bar from `a` to `b` (branches, roots, poles, chains).
func _limb(parent: Node3D, a: Vector3, b: Vector3, r_a: float, r_b: float, color: Color, segments: int = 6) -> void:
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var mi := PropFactory.add_cylinder(parent, r_b, r_a, a.distance_to(b) * 1.06, color, (a + b) * 0.5, segments)
	mi.basis = Basis(side, up, side.cross(up))


## An old, crooked tree. `leaves` empty = bare branches.
func _old_tree(height: float, bark: Color, leaves: Array, crown: float = 1.0) -> Node3D:
	var tree := Node3D.new()
	var r := height * 0.085
	var at := Vector3.ZERO
	var tips: Array[Vector3] = []
	for i in 6:
		var a := TAU * i / 6.0 + _rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a)) * r * _rng.randf_range(2.2, 3.4)
		_limb(tree, Vector3(0, r * 1.7, 0), out, r * 0.6, r * 0.12, bark.darkened(0.08), 5)
	for k in 4:
		var next := at + Vector3(_rng.randf_range(-0.1, 0.1) * height, height * 0.2, _rng.randf_range(-0.05, 0.05) * height)
		_limb(tree, at, next, r * (1.25 - k * 0.22), r * (1.03 - k * 0.22), bark.lightened(k * 0.02), 7)
		at = next
		if k >= 1:
			for side: float in [-1.0, 1.0]:
				var elbow := at + Vector3(side * height * _rng.randf_range(0.14, 0.24), height * _rng.randf_range(0.04, 0.12), _rng.randf_range(-0.1, 0.1) * height)
				var tip := elbow + Vector3(side * height * _rng.randf_range(0.04, 0.14), height * _rng.randf_range(0.06, 0.18), _rng.randf_range(-0.06, 0.06) * height)
				_limb(tree, at, elbow, r * (0.55 - k * 0.08), r * 0.28, bark, 5)
				_limb(tree, elbow, tip, r * 0.28, r * 0.06, bark, 5)
				_limb(tree, elbow, elbow + Vector3(side * 0.05, 0.13, 0.05) * height, r * 0.2, r * 0.04, bark, 4)
				tips.append(tip)
	tips.append(at + Vector3(0, height * 0.08, 0))
	if not leaves.is_empty():
		for tip in tips:
			for n in 2:
				PropFactory.add_lumpy(tree, _rng, height * _rng.randf_range(0.11, 0.17) * crown, leaves[_rng.randi() % leaves.size()],
					tip + Vector3(_rng.randf_range(-0.08, 0.08), _rng.randf_range(-0.02, 0.07), _rng.randf_range(-0.07, 0.07)) * height,
					Vector3(1.2, 0.72, 1.05), 8)
	return tree


## A heap of boulders in one stone colour.
func _boulders(pos: Vector3, count: int, size: float, stone: Color, cap: Color = Color(0, 0, 0, 0), tall: float = 1.0) -> void:
	for i in count:
		var s := size * _rng.randf_range(0.55, 1.0)
		var at := pos + Vector3(_rng.randf_range(-0.8, 0.8) * size * sqrt(count), 0, _rng.randf_range(-0.6, 0.6) * size)
		var h := _rng.randf_range(0.75, 1.1) * tall
		PropFactory.add_lumpy(self, _rng, s, stone.darkened(_rng.randf_range(0.0, 0.16)), at + Vector3(0, s * h * 0.45, 0),
			Vector3(1.1, h, 0.95), 6, 0.22)
		if cap.a > 0.0:
			PropFactory.add_lumpy(self, _rng, s * 0.8, cap, at + Vector3(0, s * h * 1.12, 0), Vector3(1.05, 0.34, 0.9), 7, 0.1)


## A tall weathered stone, leaning a little, with an optional glowing rune.
func _standing_stone(pos: Vector3, height: float, stone: Color, moss: Color, rune: Color = Color(0, 0, 0, 0), lean: float = 0.0) -> void:
	var s := Node3D.new()
	var w := height * 0.34
	PropFactory.add_cylinder(s, w * 0.42, w * 0.62, height, stone, Vector3(0, height * 0.5, 0), 6)
	PropFactory.add_lumpy(s, _rng, w * 0.44, stone.lightened(0.04), Vector3(0, height, 0), Vector3(1, 0.6, 1), 6)
	PropFactory.add_lumpy(s, _rng, w * 0.42, moss, Vector3(-w * 0.1, height * 1.04, 0), Vector3(1.05, 0.42, 1.05), 7, 0.12)
	PropFactory.add_lumpy(s, _rng, w * 0.6, moss, Vector3(w * 0.3, 0.06, w * 0.35), Vector3(1.2, 0.3, 0.8), 7, 0.12)
	if rune.a > 0.0:
		var z := w * 0.56
		PropFactory.add_box(s, Vector3(0.07, height * 0.34, 0.05), rune, Vector3(0, height * 0.56, z), Vector3(-4, 0, 0), 1.6)
		PropFactory.add_box(s, Vector3(0.07, height * 0.17, 0.05), rune, Vector3(0.1, height * 0.64, z), Vector3(-4, 0, 42), 1.6)
		PropFactory.add_box(s, Vector3(0.07, height * 0.17, 0.05), rune, Vector3(0.1, height * 0.52, z), Vector3(-4, 0, -42), 1.6)
	s.position = pos
	s.rotation_degrees = Vector3(_rng.randf_range(-4, 4), _rng.randf_range(-20, 20), lean)
	add_child(s)


## A cluster of pointed crystals (or icicles standing up).
func _spikes(pos: Vector3, count: int, height: float, color: Color, emission: float = 0.0) -> void:
	for k in count:
		var h := height * _rng.randf_range(0.45, 1.0) if k > 0 else height
		var r := h * _rng.randf_range(0.11, 0.17)
		var a := _rng.randf() * TAU
		var out := 0.0 if k == 0 else height * _rng.randf_range(0.14, 0.32)
		var tilt := 0.0 if k == 0 else _rng.randf_range(10.0, 30.0)
		var c := Node3D.new()
		var tone := color.lightened(_rng.randf_range(0.0, 0.15)) if emission > 0.0 else color.darkened(_rng.randf_range(0.0, 0.14))
		PropFactory.add_cylinder(c, r, r * 0.8, h * 0.68, tone, Vector3(0, h * 0.34, 0), 6, Vector3.ZERO, emission)
		PropFactory.add_cylinder(c, 0.0, r, h * 0.32, tone.lightened(0.1), Vector3(0, h * 0.84, 0), 6, Vector3.ZERO, emission)
		c.position = pos + Vector3(cos(a) * out, -0.05, sin(a) * out * 0.7)
		c.rotation_degrees = Vector3(sin(a) * tilt, _rng.randf() * 60.0, -cos(a) * tilt)
		add_child(c)


## Six-sided columns of basalt standing shoulder to shoulder.
func _basalt(pos: Vector3, columns: int, height: float, stone: Color, glow: Color = Color(0, 0, 0, 0)) -> void:
	var w := 0.62
	for i in columns:
		var ring := 0 if i == 0 else (1 if i < 7 else 2)
		var a := i * TAU / 6.0 + (0.5 if ring == 2 else 0.0)
		var at := pos + Vector3(cos(a), 0, sin(a) * 0.8) * w * 1.6 * ring
		var h := height * (1.0 - ring * 0.24) * _rng.randf_range(0.72, 1.0)
		PropFactory.add_cylinder(self, w * 0.94, w, h, stone.darkened(_rng.randf_range(0.0, 0.22)), at + Vector3(0, h * 0.5, 0), 6)
		PropFactory.add_cylinder(self, w * 0.8, w * 0.92, 0.06, stone.lightened(0.14), at + Vector3(0, h + 0.03, 0), 6)
	if glow.a > 0.0:
		PropFactory.add_cylinder(self, w * 3.4, w * 3.7, 0.05, glow, pos + Vector3(0, 0.03, 0), 9, Vector3(0, 10, 0), 1.3)


## A fluted column. broken: snapped off with rubble at its foot.
func _pillar(pos: Vector3, height: float, stone: Color, broken: bool, trim: Color = Color(0, 0, 0, 0), size: float = 1.0) -> void:
	var c := Node3D.new()
	var r := 0.5 * size
	PropFactory.add_box(c, Vector3(r * 3.0, 0.28, r * 3.0), stone.darkened(0.14), Vector3(0, 0.14, 0))
	PropFactory.add_cylinder(c, r * 1.12, r * 1.36, 0.28, stone.darkened(0.04), Vector3(0, 0.42, 0), 12)
	var drums := maxi(2, int(height / 1.1))
	var dh := height / drums
	for k in drums:
		var off := 0.0 if not broken else _rng.randf_range(-0.05, 0.05)
		PropFactory.add_cylinder(c, r * (0.97 - k * 0.02), r * (1.0 - k * 0.02), dh - 0.04, stone.darkened(_rng.randf_range(0.0, 0.1)),
			Vector3(off, 0.56 + dh * (k + 0.5), 0), 12, Vector3(0, k * 11.0, 0))
	var top := 0.56 + height
	if broken:
		PropFactory.add_cylinder(c, r * 0.15, r * 0.88, 0.42, stone.darkened(0.1), Vector3(r * 0.12, top + 0.14, 0), 6, Vector3(0, 0, 16))
		for k in 4:
			var s := _rng.randf_range(0.22, 0.46) * size
			PropFactory.add_box(c, Vector3(s * 1.4, s, s), stone.darkened(_rng.randf_range(0.0, 0.2)),
				Vector3(_rng.randf_range(-1.5, 1.5) * size, s * 0.4, _rng.randf_range(0.6, 1.4) * size),
				Vector3(_rng.randf_range(-20, 20), _rng.randf() * 90.0, _rng.randf_range(-20, 20)))
	else:
		PropFactory.add_cylinder(c, r * 1.35, r * 0.95, 0.34, stone.lightened(0.04), Vector3(0, top + 0.15, 0), 12)
		PropFactory.add_box(c, Vector3(r * 3.1, 0.3, r * 3.1), stone.darkened(0.06), Vector3(0, top + 0.46, 0))
	if trim.a > 0.0:
		for y: float in [0.62, top - 0.1]:
			if not broken or y < 1.0:
				PropFactory.add_cylinder(c, r * 1.08, r * 1.08, 0.12, trim, Vector3(0, y, 0), 12)
	c.position = pos
	c.rotation_degrees.y = _rng.randf() * 30.0
	add_child(c)


## A hanging or standing cloth with a pointed foot and a simple emblem.
func _banner(pos: Vector3, height: float, cloth: Color, trim: Color, pole: bool = true) -> void:
	var b := Node3D.new()
	var w := height * 0.36
	if pole:
		PropFactory.add_cylinder(b, 0.06, 0.08, height * 1.45, Color("4a3324"), Vector3(-w * 0.62, height * 0.72, 0), 6)
		PropFactory.add_cylinder(b, 0.0, 0.1, 0.28, trim, Vector3(-w * 0.62, height * 1.52, 0), 6)
	var top := height * 1.38
	PropFactory.add_cylinder(b, 0.045, 0.045, w * 1.3, Color("4a3324"), Vector3(0, top, 0.04), 6, Vector3(0, 0, 90))
	PropFactory.add_box(b, Vector3(w, height * 0.78, 0.05), cloth, Vector3(0, top - height * 0.39, 0.05))
	PropFactory.add_prism(b, Vector3(w, height * 0.2, 0.05), cloth, Vector3(0, top - height * 0.88, 0.05), Vector3(0, 0, 180))
	for sx: float in [-0.45, 0.45]:
		PropFactory.add_box(b, Vector3(w * 0.07, height * 0.76, 0.06), trim, Vector3(sx * w, top - height * 0.39, 0.055))
	PropFactory.add_box(b, Vector3(w * 0.36, w * 0.36, 0.06), trim, Vector3(0, top - height * 0.38, 0.06), Vector3(0, 0, 45))
	PropFactory.add_box(b, Vector3(w * 0.18, w * 0.18, 0.07), cloth.darkened(0.3), Vector3(0, top - height * 0.38, 0.065), Vector3(0, 0, 45))
	b.position = pos
	add_child(b)


## Grass or reeds: many small blades in one draw call, thickest at the rim
## of the fighting circle.
func _tufts(colors: Array, count: int, inner: float, outer: float, height: float = 0.36) -> void:
	var blade := CylinderMesh.new()
	blade.top_radius = 0.0
	blade.bottom_radius = 0.05
	blade.height = height
	blade.radial_segments = 4
	blade.rings = 1
	blade.cap_top = false
	blade.cap_bottom = false
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	blade.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade
	mm.instance_count = count * 4
	for i in count:
		var near := _rng.randf() < 0.45
		var p := _ring_point(inner, inner + 1.4 if near else outer)
		var col: Color = colors[_rng.randi() % colors.size()]
		var s := _rng.randf_range(0.7, 1.5)
		for k in 4:
			var basis := Basis.from_euler(Vector3(_rng.randf_range(-0.45, 0.45), _rng.randf() * TAU, _rng.randf_range(-0.45, 0.45)))
			basis = basis.scaled(Vector3(s, s, s))
			mm.set_instance_transform(i * 4 + k, Transform3D(basis, p + Vector3(_rng.randf_range(-0.12, 0.12), height * 0.42 * s, _rng.randf_range(-0.12, 0.12))))
			mm.set_instance_color(i * 4 + k, col.lightened(k * 0.03))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _ring_point(inner: float, outer: float) -> Vector3:
	for i in 40:
		var p := Vector3(_rng.randf_range(-outer, outer), 0, _rng.randf_range(-outer * 0.9, outer * 0.42))
		var d := Vector2(p.x, p.z * 1.1).length()
		if d >= inner and d <= outer:
			return p
	return Vector3(outer, 0, 0)


## Spots for trees and rocks: two wings beside the stage, so the middle stays
## open and the painted distance shows between them.
func _wing_point(side: float, near: float = -3.0, deep: float = -15.0) -> Vector3:
	var z := _rng.randf_range(deep, near)
	var open := 5.6 + maxf(0.0, -z - 5.0) * 0.32
	return Vector3(side * (open + _rng.randf_range(0.0, 7.5)), 0, z)


## Dark shapes in the corners closest to the camera frame the picture.
func _frame_rocks(stone: Color, cap: Color = Color(0, 0, 0, 0)) -> void:
	_boulders(Vector3(-7.2, 0, 2.4), 3, 0.95, stone, cap)
	_boulders(Vector3(7.4, 0, 2.0), 3, 0.9, stone, cap)
