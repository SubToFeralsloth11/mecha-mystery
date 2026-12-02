class_name SurfaceLib
## World surface materials. color_at() mirrors shaders/surface.gdshader (minus noise)
## so eyedropping and bot vision see the same colours the player sees.

const SHADER := preload("res://shaders/surface.gdshader")

enum { PLAIN, PLANKS, CHECKER, BRICK, STRIPES, HAZARD, PLATES, DAMASK }

static var DEFS := {
	# mansion
	"floor_wood": [PLANKS, "#8a5a3b", "#6b4229", 1.0, 0.6, 0.0, 0.06],
	"floor_marble": [CHECKER, "#e6e1d8", "#2d2c33", 0.8, 0.15, 0.0, 0.04],
	"floor_carpet": [PLAIN, "#7a1f27", "#7a1f27", 1.0, 0.95, 0.0, 0.14],
	"floor_bath": [CHECKER, "#e3ecf1", "#8fb6cf", 0.4, 0.25, 0.0, 0.03],
	"floor_kitchen": [CHECKER, "#efede6", "#a8342b", 0.5, 0.3, 0.0, 0.04],
	"floor_library": [PLANKS, "#5b3a26", "#4a2e1d", 0.8, 0.55, 0.0, 0.06],
	"wall_cream": [PLAIN, "#e6d7b9", "#e6d7b9", 1.0, 0.85, 0.0, 0.04],
	"wall_green": [STRIPES, "#4e6a49", "#5f7d58", 1.0, 0.8, 0.0, 0.05],
	"wall_damask": [DAMASK, "#7a2530", "#a3424a", 1.0, 0.8, 0.0, 0.05],
	"wall_blue": [PLAIN, "#6a8db0", "#6a8db0", 1.0, 0.8, 0.0, 0.05],
	"wall_panel": [PLANKS, "#6b4429", "#59371f", 1.4, 0.55, 0.0, 0.06],
	"wall_bath": [CHECKER, "#f2f3f1", "#d9e4e8", 0.3, 0.2, 0.0, 0.02],
	"wall_kitchen": [PLAIN, "#d8b45e", "#d8b45e", 1.0, 0.7, 0.0, 0.05],
	"wall_lilac": [STRIPES, "#b5a1c8", "#9f89b5", 1.3, 0.8, 0.0, 0.04],
	"ext_brick": [BRICK, "#9b4934", "#cbc2b3", 1.0, 0.9, 0.0, 0.08],
	"ceiling": [PLAIN, "#f1ede4", "#f1ede4", 1.0, 0.9, 0.0, 0.03],
	"grass": [PLAIN, "#4c7a30", "#4c7a30", 1.0, 0.95, 0.0, 0.3],
	"path_stone": [CHECKER, "#aaa398", "#958f85", 1.2, 0.9, 0.0, 0.12],
	"hedge": [PLAIN, "#2e5a25", "#2e5a25", 1.0, 0.95, 0.0, 0.35],
	"stone": [BRICK, "#8f8c86", "#6e6b66", 2.0, 0.9, 0.0, 0.1],
	"fence": [PLAIN, "#26272b", "#26272b", 1.0, 0.4, 0.7, 0.03],
	"water": [PLAIN, "#2f7397", "#2f7397", 1.0, 0.05, 0.1, 0.08],
	"roof": [PLAIN, "#3a3e46", "#3a3e46", 1.0, 0.8, 0.0, 0.05],
	"roof_tiles": [PLANKS, "#7c3a2c", "#5e2a20", 0.9, 0.7, 0.0, 0.1],
	"wood_trim": [PLAIN, "#4a2c1a", "#4a2c1a", 1.0, 0.5, 0.0, 0.05],
	"glass": [PLAIN, "#a8c8d8", "#a8c8d8", 1.0, 0.05, 0.0, 0.0],
	"rug_blue": [DAMASK, "#2d4870", "#c9a548", 1.2, 0.95, 0.0, 0.1],
	"rug_green": [STRIPES, "#3f6b4a", "#c8b78a", 2.0, 0.95, 0.0, 0.1],
	"bark": [PLAIN, "#5a4030", "#5a4030", 1.0, 0.95, 0.0, 0.3],
	"leaves": [PLAIN, "#3d7a2c", "#3d7a2c", 1.0, 0.9, 0.0, 0.4],
	# factory
	"concrete": [PLAIN, "#8c8d8a", "#8c8d8a", 1.0, 0.9, 0.0, 0.16],
	"factory_floor": [PLATES, "#62676a", "#3c3f42", 2.0, 0.6, 0.3, 0.1],
	"hazard": [HAZARD, "#e6b622", "#1c1c1e", 1.0, 0.6, 0.0, 0.05],
	"wall_metal": [STRIPES, "#6b7e8b", "#5c6d79", 0.6, 0.45, 0.5, 0.05],
	"wall_paint_blue": [PLAIN, "#2e5b84", "#2e5b84", 1.0, 0.7, 0.0, 0.05],
	"wall_brick_f": [BRICK, "#87573f", "#b5ab9b", 1.0, 0.9, 0.0, 0.08],
	"office_carpet": [PLAIN, "#43505c", "#43505c", 1.0, 0.95, 0.0, 0.16],
	"office_wall": [PLAIN, "#d6d2c6", "#d6d2c6", 1.0, 0.85, 0.0, 0.04],
	"locker_tile": [CHECKER, "#cdd7d4", "#9db3ae", 0.3, 0.3, 0.0, 0.03],
	"asphalt": [PLAIN, "#3b3c3e", "#3b3c3e", 1.0, 0.9, 0.0, 0.22],
	"container_red": [STRIPES, "#a4342a", "#8c2b23", 0.5, 0.5, 0.3, 0.06],
	"container_blue": [STRIPES, "#2c5f8f", "#244f78", 0.5, 0.5, 0.3, 0.06],
	"container_green": [STRIPES, "#3f7a44", "#336539", 0.5, 0.5, 0.3, 0.06],
	"steel": [PLAIN, "#9aa1a6", "#9aa1a6", 1.0, 0.35, 0.8, 0.04],
	"orange_paint": [PLAIN, "#d9661f", "#d9661f", 1.0, 0.5, 0.0, 0.04],
	"light_panel": [PLAIN, "#fff6e0", "#fff6e0", 1.0, 0.5, 0.0, 0.0],
}

static var _cache := {}


static func def(id: String) -> Array:
	return DEFS.get(id, DEFS["concrete"])


static func material(id: String) -> Material:
	if _cache.has(id):
		return _cache[id]
	var d: Array = def(id)
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("pattern", d[0])
	m.set_shader_parameter("color_a", Color(d[1]))
	m.set_shader_parameter("color_b", Color(d[2]))
	m.set_shader_parameter("scale", d[3])
	m.set_shader_parameter("rough", d[4])
	m.set_shader_parameter("metal", d[5])
	m.set_shader_parameter("noise_amt", d[6])
	if id == "light_panel":
		m.set_shader_parameter("emission", 1.3)
	if id == "glass":
		var g := StandardMaterial3D.new()
		g.albedo_color = Color(0.7, 0.85, 0.95, 0.18)
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g.roughness = 0.05
		g.metallic_specular = 0.9
		_cache[id] = g
		return g
	_cache[id] = m
	return m


static func all_materials() -> Array:
	var out := []
	for id in DEFS.keys():
		out.append(material(id))
	return out


static func _hash12(p: Vector2) -> float:
	var p3 := Vector3(p.x, p.y, p.x) * 0.1031
	p3 = Vector3(fposmod(p3.x, 1.0), fposmod(p3.y, 1.0), fposmod(p3.z, 1.0))
	var dd := p3.dot(Vector3(p3.y, p3.z, p3.x) + Vector3(33.33, 33.33, 33.33))
	p3 += Vector3(dd, dd, dd)
	return fposmod((p3.x + p3.y) * p3.z, 1.0)


static func plane_uv(p: Vector3, n: Vector3) -> Vector2:
	var a := n.abs()
	if a.y > a.x and a.y > a.z:
		return Vector2(p.x, p.z)
	if a.x > a.z:
		return Vector2(p.z, p.y)
	return Vector2(p.x, p.y)


## Albedo of surface `id` at world point p with normal n (noise excluded).
static func color_at(id: String, p: Vector3, n: Vector3) -> Color:
	var d: Array = def(id)
	var a := Color(d[1])
	var b := Color(d[2])
	var s: float = max(d[3], 0.01)
	var uv := plane_uv(p, n)
	var edge := 0.0
	var c := a
	match int(d[0]):
		PLANKS:
			var pw := 0.2 * s
			var pl := 1.2 * s
			var row := floorf(uv.y / pw)
			var off := _hash12(Vector2(row, 7.0)) * pl
			var col := floorf((uv.x + off) / pl)
			var fy := fposmod(uv.y / pw, 1.0)
			var fx := fposmod((uv.x + off) / pl, 1.0)
			if fy < 0.05 or fx < 0.01:
				edge = 1.0
			c = a.lerp(b, _hash12(Vector2(row, col)))
		CHECKER:
			var k := fposmod(floorf(uv.x / s) + floorf(uv.y / s), 2.0)
			var f := Vector2(fposmod(uv.x / s, 1.0), fposmod(uv.y / s, 1.0))
			if f.x < 0.03 or f.y < 0.03:
				edge = 1.0
			c = a if k < 0.5 else b
		BRICK:
			var bh := 0.15 * s
			var bw := 0.4 * s
			var row := floorf(uv.y / bh)
			var u := uv.x + fposmod(row, 2.0) * bw * 0.5
			var col := floorf(u / bw)
			var fx := fposmod(u / bw, 1.0)
			var fy := fposmod(uv.y / bh, 1.0)
			if fx < 0.04 or fy < 0.1:
				return b
			var h := _hash12(Vector2(col, row))
			c = a * (0.86 + 0.28 * h)
		STRIPES:
			c = a if fposmod(floorf(uv.x / (0.15 * s)), 2.0) < 0.5 else b
		HAZARD:
			c = a if fposmod(floorf((uv.x + uv.y) / (0.3 * s)), 2.0) < 0.5 else b
		PLATES:
			var fx := fposmod(uv.x / s, 1.0)
			var fy := fposmod(uv.y / s, 1.0)
			c = b if (fx < 0.015 or fy < 0.015) else a
		DAMASK:
			var g := uv / (0.3 * s)
			var f := Vector2(fposmod(g.x, 1.0), fposmod(g.y, 1.0)) - Vector2(0.5, 0.5)
			c = b if f.length() < 0.2 else a
	c = c * (1.0 - edge * 0.35)
	c.a = 1.0
	return c


## Average colour of a surface patch around p (for "what does this area look like overall").
static func avg_color_at(id: String, p: Vector3, n: Vector3, radius := 0.4) -> Color:
	var t1 := n.cross(Vector3.UP)
	if t1.length() < 0.1:
		t1 = n.cross(Vector3.RIGHT)
	t1 = t1.normalized()
	var t2 := n.cross(t1).normalized()
	var acc := Color(0, 0, 0)
	var k := 0
	for i in 3:
		for j in 3:
			var q := p + t1 * (i - 1) * radius + t2 * (j - 1) * radius
			acc += color_at(id, q, n)
			k += 1
	return acc / float(k)


## Colour seen at a physics ray hit (surface pattern, prop albedo, or robot paint).
static func hit_color(hit: Dictionary) -> Color:
	var col: Object = hit.get("collider")
	if col == null:
		return Color(0.5, 0.5, 0.5)
	if col.has_meta("surf"):
		return color_at(col.get_meta("surf"), hit.position, hit.normal)
	if col.has_meta("shape_colors"):
		var arr: Array = col.get_meta("shape_colors")
		var si: int = hit.get("shape", 0)
		if si >= 0 and si < arr.size():
			return arr[si]
	if col.has_meta("color"):
		return col.get_meta("color")
	if col.has_meta("rig"):
		var rig = col.get_meta("rig")
		if is_instance_valid(rig):
			return rig.color_at_world(hit.position, col)
	return Color(0.5, 0.5, 0.5)


## Perceptual-ish colour distance 0..~1.7
static func color_dist(a: Color, b: Color) -> float:
	var dr := a.r - b.r
	var dg := a.g - b.g
	var db := a.b - b.b
	var rm := (a.r + b.r) * 0.5
	return sqrt((2.0 + rm) * dr * dr + 4.0 * dg * dg + (3.0 - rm) * db * db) / 3.0
