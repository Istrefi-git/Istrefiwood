extends Node
## Inventory icons for gear, made from the very same 3D parts the hero wears
## (character_model.gd with gear_only: body, hair, cape and class weapon are
## left out). Each item is photographed once in a small SubViewport and
## cached, so a helmet in the bag looks like the helmet on the head.
##
## Use GearIcons.texture_for(item): returns the icon, or null while it is
## being made (item_icon.gd draws its simple shape meanwhile and redraws on
## `icon_ready`). Without a real renderer (headless tests) it stays null.

signal icon_ready(key: String)

const CharacterModel := preload("res://scripts/characters/character_model.gd")
const GearLook := preload("res://scripts/characters/gear_look.gd")
const ClassRegistry := preload("res://scripts/data/class_registry.gd")

const SIZE := 128
## Frames to wait after building a model before reading the picture.
const SETTLE_FRAMES := 2
const VAPEN_YAW := 0.0

## Which way the camera looks at each slot (yaw, pitch in degrees).
const VIEW := {
	"hjelm": Vector2(28, 8), "brystpanser": Vector2(22, 6), "bukser": Vector2(18, 4),
	"stovler": Vector2(35, 12), "hansker": Vector2(30, 6), "skjold": Vector2(-70, 4),
	"tilbehor": Vector2(10, 6), "vapen": Vector2(VAPEN_YAW, 4),
}

## Rings are drawn by the accessory model.
static func _model_slot(item: RefCounted) -> String:
	return "tilbehor" if str(item.category) == "ring" else str(item.category)


static var _instance: Node = null
static var _cache: Dictionary = {}

var _queue: Array = []
var _viewport: SubViewport
var _camera: Camera3D
var _model: Node3D
var _current := ""
var _wait := 0
var _failed := false


## The icon of a gear item (null while it is being made, or if unsupported).
static func texture_for(item: RefCounted) -> Texture2D:
	if item == null or not item.is_equipment() or not VIEW.has(_model_slot(item)):
		return null
	var key := key_of(item)
	if _cache.has(key):
		return _cache[key]
	var inst := instance()
	if inst != null:
		inst.call("_request", item, key)
	return null


static func key_of(item: RefCounted) -> String:
	return str(item.id)


## The renderer node (created on first use under the scene tree's root).
static func instance() -> Node:
	if is_instance_valid(_instance):
		return _instance
	if DisplayServer.get_name() == "headless":
		return null
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	_instance = (load("res://scripts/ui/gear_icons.gd") as GDScript).new()
	_instance.name = "GearIcons"
	tree.root.add_child.call_deferred(_instance)
	return _instance


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(SIZE, SIZE)
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.82, 0.78)
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	_viewport.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, 32, 0)
	key.light_energy = 1.25
	_viewport.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 200, 0)
	rim.light_energy = 0.55
	rim.light_color = Color(0.8, 0.88, 1.0)
	_viewport.add_child(rim)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.01
	_camera.far = 20.0
	_viewport.add_child(_camera)


func _request(item: RefCounted, key: String) -> void:
	if key == _current or _failed:
		return
	for q: Array in _queue:
		if q[1] == key:
			return
	_queue.append([item, key])


func _process(_delta: float) -> void:
	if _viewport == null:
		return
	if _current != "":
		_wait -= 1
		if _wait > 0:
			return
		_capture()
		return
	if _queue.is_empty():
		return
	var next: Array = _queue.pop_front()
	_build(next[0], next[1])


func _build(item: RefCounted, key: String) -> void:
	_current = key
	if _model != null:
		_model.queue_free()
	var cls: Resource = _class_for(item)
	if cls == null:
		_finish(null)
		return
	var look: Resource = cls.duplicate()
	look.has_cape = false
	look.set_meta("gear", {_model_slot(item): GearLook._entry(item)})
	_model = Node3D.new()
	_model.set_script(CharacterModel)
	_model.set("gear_only", true)
	_viewport.add_child(_model)
	_model.call("apply_class", look, true)
	# Gloves and boots come in pairs; gloves sit far apart on the hands, so
	# only the right one is shown (big enough to see).
	if str(item.category) == "hansker":
		var left: Node3D = _model.get("_left_elbow")
		if left != null:
			left.visible = false
	_frame(_model_slot(item), _view(item, cls), int(cls.weapon) == 1, int(cls.weapon) == 2)  # STAFF, BOW
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_wait = SETTLE_FRAMES


## A class that can wear the item (the hero's own when possible).
func _class_for(item: RefCounted) -> Resource:
	var class_id := ""
	var hero: RefCounted = GameState.character if GameState != null else null
	if hero != null and (item.classes.is_empty() or str(hero.class_id) in item.classes):
		class_id = str(hero.class_id)
	elif not item.classes.is_empty():
		class_id = str(item.classes[0])
	else:
		class_id = "kriger"
	return ClassRegistry.find_or_default(class_id)


## Points the camera at the gear: a fixed angle per slot, zoomed to fit.
## The camera angle for an item: staffs and bows are held pointing forward,
## so they are seen from the side; rings from above.
func _view(item: RefCounted, cls: Resource) -> Vector2:
	var slot := _model_slot(item)
	if slot == "vapen":
		# Weapons are held with their flat to the side (weapon_model.gd).
		return Vector2(90, 4)
	if slot == "tilbehor" and str(item.icon) == "ring":
		return Vector2(15, 60)
	return VIEW.get(slot, Vector2(25, 6))


func _frame(slot: String, view: Vector2, staff: bool = false, bow: bool = false) -> void:
	var yaw := deg_to_rad(view.x)
	var pitch := deg_to_rad(view.y)
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)).normalized()
	var points: Array[Vector3] = []
	_collect(_model, points)
	if points.is_empty():
		_camera.size = 1.0
		_camera.look_at_from_position(Vector3(0, 1, 3), Vector3(0, 1, 0))
		return
	var centre := _box_centre(points)
	_camera.look_at_from_position(centre + dir * 5.0, centre, Vector3.UP)
	# Weapons lie diagonally across the square, head up to the right, like
	# on a weapon rack. Staffs show their head and the top of the shaft.
	if slot == "vapen":
		var basis := _camera.global_transform.basis
		# The hand holds the grip: the head is the part farthest from it.
		var hand := centre
		var elbow: Node3D = _model.get("_left_elbow") if bow else _model.get("_right_elbow")
		if elbow != null:
			hand = elbow.global_position
		var far := centre
		var best := -1.0
		for p in points:
			var d := p - hand
			var l := d.dot(basis.x) * d.dot(basis.x) + d.dot(basis.y) * d.dot(basis.y)
			if staff:
				l = p.y  # the head is the top of the staff, not its far foot
			if l > best:
				best = l
				far = p
		var axis := far - hand
		axis -= basis.z * axis.dot(basis.z)
		axis = axis.normalized()
		if staff:
			var lo_t := INF
			var hi_t := -INF
			for p in points:
				var t := (p - centre).dot(axis)
				lo_t = minf(lo_t, t)
				hi_t = maxf(hi_t, t)
			var cut := lerpf(lo_t, hi_t, 0.6)
			var kept: Array[Vector3] = []
			for p in points:
				if (p - centre).dot(axis) >= cut:
					kept.append(p)
			if kept.size() >= 8:
				points = kept
				centre = _box_centre(points)
				_camera.look_at_from_position(centre + dir * 5.0, centre, Vector3.UP)
		var ang := atan2(axis.dot(basis.y), axis.dot(basis.x))
		_camera.rotate_object_local(Vector3(0, 0, 1), ang - deg_to_rad(45.0))
	# Fit every corner in the square picture (in camera space).
	var cam_basis := _camera.global_transform.basis
	var ext := 0.0
	for p in points:
		var d := p - centre
		ext = maxf(ext, maxf(absf(d.dot(cam_basis.x)), absf(d.dot(cam_basis.y))))
	_camera.size = maxf(0.05, ext * 2.0 * 1.08)


static func _box_centre(points: Array[Vector3]) -> Vector3:
	var lo := points[0]
	var hi := points[0]
	for p in points:
		lo = lo.min(p)
		hi = hi.max(p)
	return (lo + hi) * 0.5


## Corners of every visible mesh of the model, in world space.
func _collect(node: Node, out: Array[Vector3]) -> void:
	for child in node.get_children():
		if child is Node3D and not (child as Node3D).visible:
			continue
		if child is MeshInstance3D and (child as MeshInstance3D).mesh != null:
			var mi := child as MeshInstance3D
			var xf := mi.global_transform
			# Real vertices (not box corners), so long merged parts like a
			# staff do not stretch the frame around empty space.
			for si in mi.mesh.get_surface_count():
				var verts: PackedVector3Array = mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
				var step := maxi(1, verts.size() / 400)
				for i in range(0, verts.size(), step):
					out.append(xf * verts[i])
		_collect(child, out)


func _capture() -> void:
	var img: Image = _viewport.get_texture().get_image()
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if img == null or img.is_empty():
		# No real renderer: give up quietly, the drawn shapes stay.
		_failed = true
		_queue.clear()
		_finish(null)
		return
	_finish(ImageTexture.create_from_image(img))


func _finish(tex: Texture2D) -> void:
	var key := _current
	_current = ""
	if tex != null:
		_cache[key] = tex
		icon_ready.emit(key)
	if _model != null:
		_model.queue_free()
		_model = null
