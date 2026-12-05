extends Node3D
## 3D backdrop shared by the main menu and the character creation screen:
## a stone pedestal in a twilight forest clearing, with torches, a glowing
## rune ring and magic particles. Shows a hero model on a turntable.
## The player can drag (mouse or finger) to rotate the hero.

const PropFactory := preload("res://scripts/world/prop_factory.gd")
const Heartstone := preload("res://scripts/world/heartstone.gd")
const CharacterModel := preload("res://scripts/characters/character_model.gd")
const GrassShader := preload("res://assets/shaders/grass_ground.gdshader")

const AUTO_ROTATE_SPEED := 0.35
const MODEL_Y := 0.62

## Horizontal offset of the hero in the camera view (-1 = left edge, 1 = right edge).
var view_offset := 0.0:
	set(value):
		view_offset = value
		_update_camera()
## Distance from the camera to the hero (bigger = hero appears smaller).
var camera_distance := 6.0:
	set(value):
		camera_distance = value
		_update_camera()
## World height the camera centres on (higher = hero appears lower on screen).
var focus_height := 1.47:
	set(value):
		focus_height = value
		_update_camera()

var _turntable: Node3D
var _model: Node3D
var _camera: Camera3D
var _rune_material: StandardMaterial3D
var _rim_light: OmniLight3D
var _aura: CPUParticles3D
var _dragging := false
var _idle_time := 10.0
var _spin_velocity := 0.0


func _ready() -> void:
	_build_environment()
	_build_ground()
	_build_pedestal()
	_build_backdrop()
	_build_particles()
	_turntable = Node3D.new()
	_turntable.position = Vector3(0, MODEL_Y, 0)
	_turntable.rotation.y = deg_to_rad(-20)
	add_child(_turntable)
	_camera = Camera3D.new()
	_camera.fov = 32.0
	_camera.current = true
	add_child(_camera)
	_update_camera()
	get_viewport().size_changed.connect(_update_camera)


func _process(delta: float) -> void:
	if _model:
		_model.call("animate", delta, 0.0)
	_idle_time += delta
	if not _dragging:
		if _idle_time > 2.5:
			_turntable.rotation.y += AUTO_ROTATE_SPEED * delta
		_turntable.rotation.y += _spin_velocity * delta
		_spin_velocity = lerpf(_spin_velocity, 0.0, 1.0 - exp(-4.0 * delta))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			_idle_time = 0.0
	elif event is InputEventMouseMotion and _dragging:
		var dx: float = event.relative.x * 0.012
		_turntable.rotation.y += dx
		_spin_velocity = dx * 30.0
		_idle_time = 0.0


## Replaces the displayed hero with the given class, with a small "pop".
func show_class(cls: Resource, pop: bool = true) -> void:
	if _model:
		_model.queue_free()
	_model = Node3D.new()
	_model.set_script(CharacterModel)
	_turntable.add_child(_model)
	_model.call("apply_class", cls)
	_rune_material.albedo_color = cls.aura_color
	_rune_material.emission = cls.aura_color
	_rim_light.light_color = cls.aura_color
	_aura.color = cls.aura_color
	if pop:
		_model.scale = Vector3(0.85, 0.85, 0.85)
		var tween := create_tween()
		tween.tween_property(_model, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_spin_velocity = 6.0
		_idle_time = 2.5


func _update_camera() -> void:
	if _camera == null:
		return
	var focus := Vector3(0, focus_height, 0)
	var dist := camera_distance
	_camera.position = focus + Vector3(0, 0.5, dist)
	_camera.look_at(focus, Vector3.UP)
	# Shift the view so the hero sits at the requested horizontal screen position.
	var half_width := tan(deg_to_rad(_camera.fov * 0.5)) * dist * _aspect()
	_camera.position.x = -view_offset * half_width
	_camera.look_at(focus + Vector3(_camera.position.x, 0, 0), Vector3.UP)


func _aspect() -> float:
	var size := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16, 9)
	return size.x / maxf(size.y, 1.0)


# -----------------------------------------------------------------------------
# Scenery
# -----------------------------------------------------------------------------

func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("1d1f4a")
	sky_mat.sky_horizon_color = Color("e08a6a")
	sky_mat.ground_horizon_color = Color("5a3d4a")
	sky_mat.ground_bottom_color = Color("1a1a24")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7d7fb8")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color("3b3560")
	env.fog_density = 0.035
	env.fog_sky_affect = 0.3
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 30, 0)
	key.light_color = Color("ffd9b0")
	key.light_energy = 1.15
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 20.0
	add_child(key)

	_rim_light = OmniLight3D.new()
	_rim_light.position = Vector3(0, 2.6, -1.6)
	_rim_light.omni_range = 5.0
	_rim_light.light_energy = 2.2
	add_child(_rim_light)


func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	ground.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = GrassShader
	mat.set_shader_parameter("color_dark", Color("23402a"))
	mat.set_shader_parameter("color_mid", Color("2f5534"))
	mat.set_shader_parameter("color_light", Color("3e6b3c"))
	mat.set_shader_parameter("color_dry", Color("4a5a34"))
	ground.material_override = mat
	add_child(ground)


func _build_pedestal() -> void:
	var stone := PropFactory.STONE
	PropFactory.add_cylinder(self, 1.55, 1.7, 0.3, stone.darkened(0.2), Vector3(0, 0.15, 0), 16)
	PropFactory.add_cylinder(self, 1.25, 1.35, 0.32, stone, Vector3(0, 0.46, 0), 16)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.05
	torus.outer_radius = 1.15
	torus.rings = 48
	torus.ring_segments = 6
	ring.mesh = torus
	_rune_material = StandardMaterial3D.new()
	_rune_material.emission_enabled = true
	_rune_material.emission_energy_multiplier = 2.5
	ring.material_override = _rune_material
	ring.scale = Vector3(1, 0.3, 1)
	ring.position = Vector3(0, 0.62, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	# Rune stones around the ring.
	for i in 8:
		var a := float(i) / 8.0 * TAU
		PropFactory.add_box(self, Vector3(0.18, 0.06, 0.1), stone.lightened(0.15),
			Vector3(cos(a) * 1.4, 0.33, sin(a) * 1.4), Vector3(0, -rad_to_deg(a), 0))


func _build_backdrop() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	# Two stone pillars with torches.
	for sx: float in [-1.0, 1.0]:
		var base := Vector3(sx * 2.6, 0, -1.4)
		PropFactory.add_box(self, Vector3(0.7, 0.3, 0.7), PropFactory.STONE_DARK, base + Vector3(0, 0.15, 0))
		PropFactory.add_box(self, Vector3(0.5, 2.6, 0.5), PropFactory.STONE, base + Vector3(0, 1.5, 0))
		PropFactory.add_box(self, Vector3(0.65, 0.2, 0.65), PropFactory.STONE_DARK, base + Vector3(0, 2.9, 0))
		PropFactory.add_cylinder(self, 0.16, 0.1, 0.2, Color("3e3b40"), base + Vector3(0, 3.1, 0), 8)
		var flame := PropFactory.add_sphere(self, 0.14, Color("ffb347"), base + Vector3(0, 3.28, 0), Vector3(1, 1.5, 1), 8, 3.0)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var light := OmniLight3D.new()
		light.light_color = Color("ffae5c")
		light.light_energy = 1.6
		light.omni_range = 5.5
		light.position = base + Vector3(0, 3.3, 0.3)
		add_child(light)
	# Forest behind the clearing.
	for i in 26:
		var a := deg_to_rad(rng.randf_range(200, 340))
		var r := rng.randf_range(5.5, 11.0)
		var tree := PropFactory.create_pine_tree(rng) if rng.randf() < 0.6 else PropFactory.create_round_tree(rng)
		tree.position = Vector3(cos(a) * r, 0, sin(a) * r)
		tree.scale = Vector3.ONE * rng.randf_range(1.1, 1.6)
		add_child(tree)
	for i in 8:
		var rock := PropFactory.create_rock(rng, rng.randf_range(0.4, 0.9), false)
		var a := deg_to_rad(rng.randf_range(190, 350))
		rock.position = Vector3(cos(a), 0, sin(a)) * rng.randf_range(2.4, 4.5)
		add_child(rock)
	for i in 10:
		var bush := PropFactory.create_bush(rng)
		var a := deg_to_rad(rng.randf_range(185, 355))
		bush.position = Vector3(cos(a), 0, sin(a)) * rng.randf_range(3.0, 5.0)
		add_child(bush)
	PropFactory.merge_static_meshes(self)


func _build_particles() -> void:
	_aura = CPUParticles3D.new()
	_aura.position = Vector3(0, 0.7, 0)
	_aura.amount = 40
	_aura.lifetime = 3.0
	_aura.preprocess = 3.0
	_aura.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_aura.emission_ring_axis = Vector3.UP
	_aura.emission_ring_radius = 1.1
	_aura.emission_ring_inner_radius = 0.9
	_aura.emission_ring_height = 0.05
	_aura.direction = Vector3.UP
	_aura.spread = 10.0
	_aura.gravity = Vector3(0, 0.4, 0)
	_aura.initial_velocity_min = 0.2
	_aura.initial_velocity_max = 0.6
	_aura.scale_amount_min = 0.6
	_aura.scale_amount_max = 1.2
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.add_point(0.3, Color(1, 1, 1, 1))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	_aura.color_ramp = ramp
	_aura.mesh = Heartstone.create_glow_quad(0.12)
	_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_aura)

	var motes := CPUParticles3D.new()
	motes.position = Vector3(0, 1.5, -2)
	motes.amount = 30
	motes.lifetime = 6.0
	motes.preprocess = 6.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(6, 1.5, 3)
	motes.direction = Vector3.UP
	motes.spread = 180.0
	motes.gravity = Vector3(0, 0.05, 0)
	motes.initial_velocity_min = 0.05
	motes.initial_velocity_max = 0.2
	var mote_ramp := Gradient.new()
	mote_ramp.set_color(0, Color(1, 0.9, 0.6, 0))
	mote_ramp.add_point(0.5, Color(1, 0.9, 0.6, 0.9))
	mote_ramp.set_color(mote_ramp.get_point_count() - 1, Color(1, 0.9, 0.6, 0))
	motes.color_ramp = mote_ramp
	motes.mesh = Heartstone.create_glow_quad(0.1)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)
