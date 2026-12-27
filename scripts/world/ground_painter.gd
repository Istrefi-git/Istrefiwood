extends RefCounted
## Phase 12: materials for the painted ground of the villages, the wilds and
## the dungeons (assets/shaders/world_ground.gdshader), and the little map
## that tells the shader where the roads run.

const GroundShader := preload("res://assets/shaders/world_ground.gdshader")

## The map stores the distance to the road's edge, clamped to this (metres).
const RANGE := 2.0
const TEXEL := 0.5


static func material(look: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = GroundShader
	for key: String in look:
		mat.set_shader_parameter(key, look[key])
	return mat


## Draws `roads` ([[from, to, width], ...]) on `mat`. `half`: half the size
## of the area the map has to cover (metres). Only the texels near each road
## are visited, so it is quick on phones too.
static func paint_roads(mat: ShaderMaterial, roads: Array, half: Vector2) -> void:
	var w := int(ceil(half.x * 2.0 / TEXEL))
	var h := int(ceil(half.y * 2.0 / TEXEL))
	var dist := PackedByteArray()
	dist.resize(w * h)
	dist.fill(255)
	for r: Array in roads:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var reach := float(r[2]) * 0.5
		var pad := reach + RANGE
		var x0 := clampi(int((minf(a.x, b.x) - pad + half.x) / TEXEL), 0, w - 1)
		var x1 := clampi(int((maxf(a.x, b.x) + pad + half.x) / TEXEL) + 1, 0, w - 1)
		var z0 := clampi(int((minf(a.y, b.y) - pad + half.y) / TEXEL), 0, h - 1)
		var z1 := clampi(int((maxf(a.y, b.y) + pad + half.y) / TEXEL) + 1, 0, h - 1)
		var ab := b - a
		var len2 := maxf(0.001, ab.length_squared())
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				var p := Vector2((x + 0.5) * TEXEL - half.x, (z + 0.5) * TEXEL - half.y)
				var t := clampf((p - a).dot(ab) / len2, 0.0, 1.0)
				var d := p.distance_to(a + ab * t) - reach
				var v := clampi(int(round((d / RANGE * 0.5 + 0.5) * 255.0)), 0, 255)
				var i := z * w + x
				if v < dist[i]:
					dist[i] = v
	var img := Image.create_from_data(w, h, false, Image.FORMAT_R8, dist)
	mat.set_shader_parameter("road_map", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("road_rect", Vector4(-half.x, -half.y, w * TEXEL, h * TEXEL))
	mat.set_shader_parameter("road_range", RANGE)
	mat.set_shader_parameter("roads", true)
