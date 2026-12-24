extends RefCounted
## Small mesh builder for the bakery. A whole set of props is drawn as one
## indexed mesh. The palette is stored per vertex so paints share a material.

var frame := Transform3D.IDENTITY
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()
static var _paint: StandardMaterial3D

func place(at: Vector3, yaw := 0.0) -> void:
	frame = Transform3D(Basis(Vector3.UP, yaw), at)

func _point(p: Vector3, n: Vector3, col: Color) -> void:
	_v.append(frame * p)
	_n.append(frame.basis * n)
	_c.append(col)

# For an outward facing normal given by (b - a) x (d - a).
func _quad(a: int, b: int, c: int, d: int) -> void:
	_i.append(a)
	_i.append(c)
	_i.append(b)
	_i.append(a)
	_i.append(d)
	_i.append(c)

func _tile(i: int, row: int) -> void:
	_quad(i, i + 1, i + row + 1, i + row)

func box(at: Vector3, size: Vector3, col: Color, bevel := 0.0, rot := Vector3.ZERO) -> void:
	var t := frame
	frame *= Transform3D(Basis.from_euler(rot), at)
	var h := size * 0.5
	var r := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.95)
	var inner := h - Vector3.ONE * r
	var count := 4 if r else 2
	for i in 3:
		var u := (i + 1) % 3
		var v := (i + 2) % 3
		var xs := [-h[u], -inner[u], inner[u], h[u]] if r else [-h[u], h[u]]
		var ys := [-h[v], -inner[v], inner[v], h[v]] if r else [-h[v], h[v]]
		for sign_f in [-1.0, 1.0]:
			var p := Vector3.ZERO
			var n := Vector3.ZERO
			n[i] = sign_f
			p[i] = h[i] * sign_f
			var first := _v.size()
			for y in count:
				p[v] = ys[y]
				for x in count:
					p[u] = xs[x] * sign_f
					if r:
						var base := p.clamp(-inner, inner)
						n = (p - base).normalized()
						_point(base + n * r, n, col)
					else:
						_point(p, n, col)
					if x < count - 1 and y < count - 1:
						_tile(first + y * count + x, count)
	frame = t

func ball(at: Vector3, radii: Vector3, col: Color, rot := Vector3.ZERO, sides := 10, rings := 6) -> void:
	var t := frame
	frame *= Transform3D(Basis.from_euler(rot), at)
	var stride := sides + 1
	for row in rings + 1:
		var lat := PI * (float(row) / rings - 0.5)
		var base := _v.size()
		for j in stride:
			var a := TAU * j / sides
			var p := Vector3(sin(a) * cos(lat), sin(lat), cos(a) * cos(lat))
			_point(p * radii, (p / radii).normalized(), col)
			if row < rings and j < sides:
				_tile(base + j, stride)
	frame = t

func cyl(at: Vector3, r: float, h: float, col: Color, top := -1.0, rot := Vector3.ZERO, sides := 14) -> void:
	if top < 0.0:
		top = r
	var t := frame
	frame *= Transform3D(Basis.from_euler(rot), at)
	var first := _v.size()
	for j in sides + 1:
		var a := TAU * j / sides
		var p := Vector3(sin(a), 0, cos(a))
		var n := Vector3(p.x, (r - top) / h, p.z).normalized()
		var low := p * r - Vector3.UP * h * 0.5
		var high := p * top + Vector3.UP * h * 0.5
		_point(low, n, col)
		_point(high, n, col)
		_point(low, Vector3.DOWN, col)
		_point(high, Vector3.UP, col)
		var k := first + j * 4
		if j < sides:
			_quad(k, k + 4, k + 5, k + 1)
			if j > 0:
				_i.append(first + 2)
				_i.append(k + 2)
				_i.append(k + 6)
				_i.append(first + 3)
				_i.append(k + 7)
				_i.append(k + 3)
	frame = t

func rod(a: Vector3, b: Vector3, radius: float, col: Color, sides := 8) -> void:
	var rot := Basis(Quaternion(Vector3.UP, (b - a).normalized())).get_euler()
	cyl((a + b) * 0.5, radius, a.distance_to(b), col, -1.0, rot, sides)

func ring(at: Vector3, r: float, tube: float, col: Color, rot := Vector3.ZERO, sides := 18, steps := 8) -> void:
	var t := frame
	frame *= Transform3D(Basis.from_euler(rot), at)
	for j in sides + 1:
		var a := TAU * j / sides
		var p := Vector3(sin(a), 0, cos(a))
		var base := _v.size()
		for k in steps + 1:
			var b := TAU * k / steps
			var n := p * cos(b) + Vector3.UP * sin(b)
			_point(p * r + n * tube, n, col)
			if j < sides and k < steps:
				_quad(base + k, base + k + steps + 1, base + k + steps + 2, base + k + 1)
	frame = t

# A prism whose curved rim runs from +x to -x. Also used for the oven's mouth.
func arch(at: Vector3, r: float, h: float, depth: float, col: Color, sides := 20) -> void:
	var first := _v.size()
	for j in sides + 1:
		var a := PI * j / sides
		var n := Vector3(cos(a), sin(a), 0)
		var p := at + Vector3(n.x * r, n.y * h, 0)
		var q := Vector3.BACK * depth * 0.5
		_point(p + q, n, col)
		_point(p - q, n, col)
		_point(p + q, Vector3.BACK, col)
		_point(p - q, Vector3.FORWARD, col)
		var i := first + j * 4
		if j < sides:
			_quad(i, i + 1, i + 5, i + 4)
			if j > 0:
				_i.append(first + 2)
				_i.append(i + 6)
				_i.append(i + 2)
				_i.append(first + 3)
				_i.append(i + 3)
				_i.append(i + 7)

## Rounded contact patch with two soft edges. The three rings are blended in
## vertex color so the floor pattern stays visible beneath the props.
func shade(at: Vector3, size: Vector2, softness: float, color: Color) -> void:
	var radius := minf(minf(size.x, size.y) * 0.49, softness * 0.602)
	var half := size * 0.5 - Vector2.ONE * radius
	var center := _v.size()
	_point(at, Vector3.UP, color)
	for row in 3:
		var col := color
		var r := radius
		if row == 1:
			r += softness * 0.42
			col.a *= 0.331
		elif row == 2:
			r += softness
			col.a = 0
		var start := _v.size()
		for j in 24:
			var sector := floorf(j / 6.0)
			var a := (sector + (j % 6) * 0.2) * PI * 0.5
			var corner := Vector3(half.x if j < 12 else -half.x, 0, half.y if j < 6 or j >= 18 else -half.y)
			var p := at + corner + Vector3(sin(a), 0, cos(a)) * r
			_point(p, Vector3.UP, col)
			var current := start + j
			var next := start + (j + 1) % 24
			if not row:
				_i.append(center)
				_i.append(next)
				_i.append(current)
			else:
				_quad(current - 24, current, next, next - 24)

func star(at: Vector3, radius: float, col: Color) -> void:
	var center := _v.size()
	_point(at, Vector3.BACK, col)
	for j in 10:
		var a := j * PI / 5.0
		var r := radius if j % 2 == 0 else radius * 0.5
		_point(at + Vector3(sin(a), cos(a), 0) * r, Vector3.BACK, col)
		_i.append(center)
		_i.append(center + 1 + j)
		_i.append(center + 1 + (j + 1) % 10)

func bake() -> ArrayMesh:
	if not _paint:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.roughness = 0.88
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_INDEX] = _i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _paint)
	return mesh

func build(parent: Node, title: String, contact := false) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.name = title
	var mesh := bake()
	if contact:
		var matte := StandardMaterial3D.new()
		matte.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		matte.vertex_color_use_as_albedo = true
		matte.vertex_color_is_srgb = true
		matte.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		matte.cull_mode = BaseMaterial3D.CULL_DISABLED
		obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.surface_set_material(0, matte)
	obj.mesh = mesh
	parent.add_child(obj)
	return obj
