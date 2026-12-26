extends Node3D
## A small articulated figure. Each rigid part is one mesh, with its colours
## baked into the vertices so details like buttons need no extra draw calls.

class Model:
	static var shapes := {}
	static var paint: StandardMaterial3D
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()

	static func source(kind: String) -> Array:
		if not shapes.has(kind):
			var mesh: PrimitiveMesh
			match kind:
				"box":
					mesh = BoxMesh.new()
				"tube", "cone":
					var tube := CylinderMesh.new()
					tube.top_radius = 0.8 if kind == "cone" else 1.0
					tube.bottom_radius = 1.0
					tube.radial_segments = 16
					tube.rings = 0
					tube.height = 1.0
					mesh = tube
				"ring":
					var torus := TorusMesh.new()
					torus.inner_radius = 0.39
					torus.outer_radius = 1.0
					torus.rings = 14
					torus.ring_segments = 6
					mesh = torus
				_:
					var sphere := SphereMesh.new()
					sphere.radius = 1.0
					sphere.height = 2.0
					sphere.radial_segments = 16 if kind == "round" else 10
					sphere.rings = 9 if kind == "round" else 5
					mesh = sphere
			shapes[kind] = mesh.get_mesh_arrays()
		return shapes[kind]

	func shape(kind: String, at: Vector3, size: Vector3, colour: String, angle := Vector3.ZERO) -> void:
		var src := source(kind)
		var points: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var tris: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		var basis := Basis.from_euler(angle) * Basis.from_scale(size)
		var normal_basis := basis.inverse().transposed()
		var tint := Color(colour)
		var offset := vertices.size()
		for i in points.size():
			vertices.append(at + basis * points[i])
			normals.append((normal_basis * ns[i]).normalized())
			colours.append(tint)
		for i in tris:
			indices.append(offset + i)

	func ball(at: Vector3, size: Vector3, colour: String, angle := Vector3.ZERO) -> void:
		shape("round" if size.x >= 0.22 else "small", at, size, colour, angle)

	func bake() -> ArrayMesh:
		if not paint:
			paint = StandardMaterial3D.new()
			paint.vertex_color_use_as_albedo = true
			paint.vertex_color_is_srgb = true
			paint.roughness = 0.83
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = vertices
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_COLOR] = colours
		data[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		mesh.surface_set_material(0, paint)
		return mesh

	func attach(parent: Node3D) -> MeshInstance3D:
		var part := MeshInstance3D.new()
		part.mesh = bake()
		parent.add_child(part)
		return part


const WHITE := "fff8e9"
const TEAL := "087e79"
const SCARF := "e14a32"
const GOLD := "ffbf45"
const CASHIER := -1
const ASSISTANT := -2
const BLUE := "22518f"
const ASSISTANT_OUTFIT := ["b9724c", "331d24", "488ad2", "243d61", GOLD]
const CLARET := "9e2640"
const CHERRY := "d83e49"
const CASHIER_OUTFIT := ["ed9e69", "48242b", WHITE, "3b3443", CLARET]
const OUTFITS := [
	# skin, hair, jacket, trousers, accent
	["ffb77f", "532a20", WHITE, "244457", TEAL],
	["fba86d", "733b23", "c94947", "423654", "ffba3a"],
	["ba7049", "382222", "3685b5", "224b61", "f4dec0"],
	["ffd2a4", "913523", "519460", "564459", "ffb846"],
	["e8a16d", "38202c", "875594", "21394c", "ff9062"],
	["ffbf90", "c1aea4", "e47a35", "8a3650", "57bba7"]
]

var baker := false
var cashier := false
var apprentice := false
var body: Node3D
var head: Node3D
var legs: Array[Node3D] = []
var sleeves: Array[Node3D] = []
var forearms: Array[Node3D] = []
var hands: Array[Node3D] = []
var stride := 0.0
var gait := 0.0
var clock := 0.0
static var shadow_mesh: ArrayMesh


func build(style: int) -> void:
	baker = style == 0
	cashier = style == CASHIER
	apprentice = style == ASSISTANT
	clock = style * 1.7
	var outfit: Array = CASHIER_OUTFIT if cashier else (ASSISTANT_OUTFIT if apprentice else OUTFITS[style])
	var skin: String = outfit[0]
	var hair: String = outfit[1]
	var coat: String = outfit[2]
	var trousers: String = outfit[3]
	var accent: String = outfit[4]
	var shadow := MeshInstance3D.new()
	if not shadow_mesh:
		shadow_mesh = _contact_shadow()
	shadow.mesh = shadow_mesh
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)

	var m := Model.new()
	m.ball(Vector3(0, 0.11, 0), Vector3(0.285, 0.18, 0.21), trousers)
	m.shape("cone", Vector3(0, 0.3, 0), Vector3(0.32, 0.42, 0.23), coat)
	m.ball(Vector3(0, 0.47, 0), Vector3(0.325, 0.153, 0.22), coat)
	m.ball(Vector3(0, 0.6, 0), Vector3(0.158, 0.125, 0.153), skin)
	if baker:
		m.shape("cone", Vector3(0, 0.093, 0.012), Vector3(0.363, 0.365, 0.253), TEAL)
		m.shape("box", Vector3(0, 0.35, 0.192), Vector3(0.39, 0.27, 0.067), TEAL)
		m.shape("box", Vector3(0, 0.115, 0.252), Vector3(0.247, 0.112, 0.025), "56b9a6")
		m.shape("box", Vector3(0, 0.172, 0.263), Vector3(0.253, 0.025, 0.021), WHITE)
		for side in [-1.0, 1.0]:
			m.shape("box", Vector3(side * 0.147, 0.533, 0.133), Vector3(0.07, 0.219, 0.06), "ac6642", Vector3(-0.82, 0, 0))
			m.ball(Vector3(side * 0.146, 0.45, 0.23), Vector3.ONE * 0.03, GOLD)
			m.ball(Vector3(side * 0.069, 0.49, 0.231), Vector3(0.045, 0.12, 0.036), SCARF, Vector3(0, 0, side * 0.45))
		m.ball(Vector3(0, 0.6, 0.024), Vector3(0.24, 0.07, 0.212), SCARF)
		m.ball(Vector3(0, 0.55, 0.24), Vector3.ONE * 0.067, "bd332d")
	elif cashier:
		# Pinstriped waistcoat, bow tie and name badge.
		m.shape("cone", Vector3(0, 0.247, 0), Vector3(0.345, 0.50, 0.252), CLARET)
		m.shape("box", Vector3(0, 0.307, 0.20), Vector3(0.414, 0.409, 0.077), CLARET)
		for i in range(-2, 3):
			m.shape("box", Vector3(i * 0.086, 0.296, 0.241), Vector3(0.02, 0.366, 0.018), "f58b71")
		for side in [-1.0, 1.0]:
			m.ball(Vector3(side * 0.102, 0.558, 0.226), Vector3(0.096, 0.077, 0.049), CHERRY)
		m.ball(Vector3(0, 0.554, 0.258), Vector3.ONE * 0.06, GOLD)
		m.shape("box", Vector3(0.117, 0.401, 0.26), Vector3(0.166, 0.09, 0.031), WHITE)
		m.shape("box", Vector3(0.117, 0.401, 0.278), Vector3(0.102, 0.026, 0.01), CLARET)
	elif apprentice:
		# Blue apron, brass snaps and a yellow kerchief distinguish the
		# stock assistant even when their arms and chest are behind a tray.
		m.shape("cone", Vector3(0, 0.12, 0.01), Vector3(0.34, 0.33, 0.248), BLUE)
		m.shape("box", Vector3(0, 0.34, 0.204), Vector3(0.40, 0.28, 0.067), BLUE)
		for side in [-1.0, 1.0]:
			m.shape("box", Vector3(side * 0.16, 0.49, 0.125), Vector3(0.07, 0.26, 0.064), BLUE, Vector3(-0.81, 0, 0))
			m.ball(Vector3(side * 0.16, 0.427, 0.235), Vector3.ONE * 0.034, GOLD)
		m.ball(Vector3(0, 0.58, 0), Vector3(0.252, 0.083, 0.243), GOLD)
		m.ball(Vector3(0.09, 0.57, 0.231), Vector3(0.106, 0.06, 0.058), "fb7626")
	else:
		# The customer line is viewed from behind, so give coats and bags
		# as much colour and detail as the faces.
		m.shape("tube", Vector3(0, 0.092, 0), Vector3(0.321, 0.071, 0.234), accent)
		m.ball(Vector3(0, 0.59, 0), Vector3(0.26, 0.088, 0.238), accent)
		if style % 2 == 1:
			for side in [-1.0, 1.0]:
				m.shape("box", Vector3(side * 0.174, 0.46, -0.113), Vector3(0.054, 0.365, 0.058), "703727", Vector3(0.68, 0, 0))
			m.ball(Vector3(0, 0.303, -0.233), Vector3(0.199, 0.23, 0.127), "824128")
			m.ball(Vector3(0, 0.4, -0.267), Vector3(0.19, 0.122, 0.116), "b76337")
			m.ball(Vector3(0, 0.323, -0.375), Vector3.ONE * 0.036, GOLD)
		else:
			m.ball(Vector3(-0.144, 0.475, -0.204), Vector3(0.059, 0.162, 0.032), accent, Vector3(0, 0, -0.26))
	body = m.attach(self)
	head = _make_head(style, skin, hair, accent).attach(body)
	head.position = Vector3(0, 0.978, 0.017)

	for side in [-1.0, 1.0]:
		m = Model.new()
		m.shape("tube", Vector3(0, -0.16, 0), Vector3(0.117, 0.307, 0.113), trousers)
		m.ball(Vector3(0, -0.309, 0.038), Vector3(0.129, 0.116, 0.178), "603422")
		m.ball(Vector3(0, -0.377, 0.035), Vector3(0.135, 0.049, 0.189), "391f24")
		var leg := m.attach(body)
		leg.position = Vector3(side * 0.151, 0.022, 0)
		legs.append(leg)
		m = Model.new()
		m.ball(Vector3(0, 0.45, 0), Vector3(0.13, 0.91, 0.13), coat)
		if cashier:
			m.shape("tube", Vector3(0, 0.63, 0), Vector3(0.133, 0.33, 0.133), CLARET)
		sleeves.append(m.attach(body))
		m = Model.new()
		m.shape("tube", Vector3(0, 0.47, 0), Vector3(0.091, 0.995, 0.096), skin if baker else coat)
		m.shape("tube", Vector3(0, 0.165 if baker else 0.89, 0), Vector3(0.108, 0.32, 0.108), "e3e5d9" if baker else accent)
		forearms.append(m.attach(body))
		m = Model.new()
		m.ball(Vector3.ZERO, Vector3(0.106, 0.124, 0.111), skin)
		m.ball(Vector3(-side * 0.066, 0.041, 0.042), Vector3.ONE * 0.056, skin)
		hands.append(m.attach(body))
	animate(0.0, 0.0, 0.0, "idle")


func _make_head(style: int, skin: String, hair: String, accent: String) -> Model:
	var m := Model.new()
	m.ball(Vector3.ZERO, Vector3(0.42, 0.387, 0.394), skin)
	m.ball(Vector3(0, 0.088, -0.113), Vector3(0.445, 0.392, 0.375), hair)
	for side in [-1.0, 1.0]:
		m.ball(Vector3(0.399 * side, -0.055, -0.002), Vector3(0.084, 0.113, 0.072), skin)
		m.ball(Vector3(0.362 * side, 0.121, 0.081), Vector3(0.094, 0.18, 0.164), hair)
		m.ball(Vector3(0.164 * side, 0.013, 0.36), Vector3(0.049, 0.079, 0.032), "301c25")
		m.ball(Vector3(0.164 * side - 0.008, 0.043, 0.387), Vector3.ONE * 0.016, WHITE)
		m.ball(Vector3(0.163 * side, 0.135, 0.337), Vector3(0.067, 0.025, 0.022), hair, Vector3(0, side * 0.28, -side * 0.13))
		m.ball(Vector3(0.25 * side, -0.087, 0.298), Vector3(0.065, 0.033, 0.016), "ec785d", Vector3(0, side * 0.68, 0))
	m.ball(Vector3(0, -0.064, 0.388), Vector3(0.055, 0.045, 0.047), skin)
	m.ball(Vector3(0, -0.157, 0.354), Vector3(0.069, 0.037, 0.02), "722d2c")
	m.ball(Vector3(0, -0.127, 0.364), Vector3(0.075, 0.026, 0.02), skin)
	if not cashier:
		for i in 5:
			var a := (i - 2) * 0.42
			m.ball(Vector3(sin(a) * 0.37, 0.272 - 0.031 * sin(a * 4), cos(a) * 0.299), Vector3(0.136, 0.112, 0.106), hair, Vector3(0, a, 0.28))
	if baker:
		m.shape("tube", Vector3(0, 0.354, -0.053), Vector3(0.439, 0.17, 0.419), WHITE)
		m.shape("tube", Vector3(0, 0.288, -0.053), Vector3(0.445, 0.033, 0.425), "ece1cc")
		m.ball(Vector3(0, 0.54, -0.053), Vector3(0.42, 0.191, 0.417), WHITE)
		for i in 7:
			var a := i * TAU / 7.0
			m.ball(Vector3(sin(a) * 0.306, 0.515 + 0.023 * cos(3 * a), cos(a) * 0.291 - 0.059), Vector3(0.222, 0.19, 0.221), WHITE)
	elif cashier:
		# Low visor and twin hair buns keep the silhouette distinct from the chef.
		for side in [-1.0, 1.0]:
			m.ball(Vector3(0.399 * side, 0.027, -0.16), Vector3(0.156, 0.109, 0.162), CHERRY)
			m.ball(Vector3(0.468 * side, -0.041, -0.201), Vector3(0.181, 0.211, 0.175), hair)
			m.ball(Vector3(0.437 * side, -0.136, 0.043), Vector3.ONE * 0.045, GOLD)
		m.ball(Vector3(0, 0.315, -0.059), Vector3(0.465, 0.191, 0.456), CHERRY)
		m.ball(Vector3(0, 0.507, -0.059), Vector3(0.066, 0.03, 0.066), CLARET)
		m.shape("tube", Vector3(0, 0.263, -0.04), Vector3(0.475, 0.144, 0.475), CLARET)
		m.shape("tube", Vector3(0, 0.315, -0.04), Vector3(0.478, 0.028, 0.478), WHITE)
		m.ball(Vector3(0, 0.21, 0.345), Vector3(0.447, 0.045, 0.304), CHERRY, Vector3(-0.035, 0, 0))
		m.ball(Vector3(0, 0.275, 0.435), Vector3(0.112, 0.087, 0.023), GOLD)
		m.ball(Vector3(0, 0.275, 0.452), Vector3(0.078, 0.052, 0.02), WHITE)
	elif apprentice:
		m.ball(Vector3(0, 0.331, -0.05), Vector3(0.475, 0.236, 0.465), BLUE)
		m.shape("tube", Vector3(0, 0.277, -0.043), Vector3(0.479, 0.121, 0.475), "3379c5")
		m.shape("tube", Vector3(0, 0.265, -0.043), Vector3(0.483, 0.032, 0.478), GOLD)
		m.ball(Vector3(0, 0.224, 0.35), Vector3(0.445, 0.049, 0.257), BLUE)
		m.ball(Vector3(0, 0.564, -0.05), Vector3(0.064, 0.028, 0.063), GOLD)
		for i in range(-1, 2):
			m.ball(Vector3(i * 0.056, 0.355, 0.409), Vector3(0.025, 0.049, 0.019), WHITE, Vector3(0,0,-0.41))
	elif style == 1 or style == 4:
		m.ball(Vector3(0, 0.248, -0.073), Vector3(0.484, 0.303, 0.481), accent)
		m.shape("tube", Vector3(0, 0.222, -0.063), Vector3(0.49, 0.117, 0.49), accent)
		if style == 1:
			m.ball(Vector3(0, 0.562, -0.121), Vector3.ONE * 0.127, WHITE)
		else:
			m.ball(Vector3(0, 0.178, 0.36), Vector3(0.383, 0.049, 0.252), accent)
	elif style == 2:
		for i in 9:
			var a := TAU * i / 9.0
			m.ball(Vector3(sin(a) * 0.329, 0.218 + cos(a) * 0.118, cos(a) * 0.326 - 0.06), Vector3.ONE * 0.162, hair)
	else:
		m.ball(Vector3(0, 0.268, -0.407), Vector3(0.23, 0.245, 0.236), hair)
		m.ball(Vector3(0, 0.212, -0.458), Vector3(0.238, 0.062, 0.19), accent, Vector3(0.33, 0, 0))
	return m


static func _contact_shadow() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		for v in [i, i + 1, -1]:
			var angle: float = v * TAU / 20
			st.set_color(Color(0.17, 0.055, 0.0, 0.37 if v == -1 else 0.0))
			st.add_vertex(Vector3(0, 0.015, 0) if v == -1 else Vector3(0.61 * cos(angle), 0.015, 0.47 * sin(angle)))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	return st.commit()


func _link(node: Node3D, a: Vector3, b: Vector3) -> void:
	var offset := b - a
	node.transform = Transform3D(Basis(Quaternion(Vector3.UP, offset.normalized())).scaled_local(Vector3(1, offset.length(), 1)), a)


func _arm(index: int, side: float, target: Vector3, bend: float) -> void:
	var shoulder := Vector3(0.302 * side, 0.465, 0)
	var offset := target - shoulder
	var plane := Vector3(side * 0.48, -0.4, -1).slide(offset.normalized()).normalized()
	var elbow := shoulder + offset * 0.5 + plane * bend
	_link(sleeves[index], shoulder, elbow)
	_link(forearms[index], elbow, target)
	hands[index].position = target


## Visual time only. No animation completes or charges an economic action.
func animate(dt: float, yaw: float, speed: float, action: String, progress := 0.0, beat := 0.0) -> void:
	clock += dt
	gait = move_toward(gait, minf(1, speed * 0.55), 9.0 * dt)
	stride += speed * dt * 5.7
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-17.0 * dt)) if dt > 0 else yaw
	var swing := sin(stride) * gait
	var pulse := sin(clock * 2.9)
	var working := action == "knead" or action == "shape"
	var lean := 0.055 * gait
	if working:
		lean = 0.145 + 0.093 * beat
	elif action == "serve":
		lean = 0.16 * sin(progress * PI)
	elif action == "checkout":
		lean = 0.13 * sin(progress * PI)
	body.position.y = 0.409 + 0.059 * absf(swing) + 0.009 * pulse - lean * 0.098
	body.rotation = Vector3(lean, swing * 0.087, swing * 0.056)
	head.rotation.x = (-0.36 if baker else -0.21) + 0.026 * pulse + (0.4 if working else 0.0)
	head.rotation.y = sin(clock * 1.37) * (0.06 if working else 0.155)
	head.rotation.z = 0.047 * sin(clock * 2.3)
	if action == "proof":
		head.rotation.x = -0.02
		head.rotation.z = -0.113
	elif action == "carry":
		head.rotation.x = -0.18
	elif cashier:
		head.rotation.x = -0.34 + 0.03 * pulse + lean * 0.34
		head.rotation.y += 0.25 * sin(progress * TAU)
	for i in 2:
		var side := 2.0 * i - 1
		var step := swing * side
		legs[i].rotation.x = step * 0.67 - lean
		legs[i].position.y = 0.022 + maxf(0.0, side * cos(stride)) * gait * 0.085
		var hand := Vector3((0.387 + pulse * 0.009) * side, 0.031 + 0.115 * absf(step), 0.091 + step * 0.36)
		var bend := 0.107
		if action == "carry":
			hand = Vector3(side * 0.407, 0.484, 0.48)
		elif working:
			var reach := 0.668 + 0.046 * beat
			if action == "shape":
				reach += side * cos(progress * TAU * 10) * 0.064
			hand = body.transform.affine_inverse() * Vector3(side * (0.125 + 0.027 * beat), 1.293 - 0.096 * beat, reach)
			bend = 0.083
		elif action == "proof":
			hand = Vector3(0.259 * side, 0.179, 0.31)
			bend = 0.21
		elif action == "serve":
			hand = hand.lerp(Vector3(0.205 * side, 0.717, 0.666), sin(progress * PI))
		elif action == "checkout":
			# Reach over the service mat, wrap the order and slide it forward.
			var reach := smoothstep(0.0, 0.24, progress) * (1.0 - smoothstep(0.8, 1.0, progress))
			var tuck := side * 0.047 * sin(progress * TAU * 3.0)
			hand = hand.lerp(Vector3(side * 0.267, 0.889 + tuck, 0.675 + progress * 0.16), reach)
		_arm(i, side, hand, bend)


# Apply the grip after walking and leaning so both palms contact the same
# rigid prop, including through a turn, lift or the final hand-off.
func grip(prop: Node3D, half_span: float, height: float, depth: float, amount := 1.0) -> void:
	var local := body.global_transform.affine_inverse() * prop.global_transform
	for i in 2:
		var side := 2.0 * i - 1
		var target := local * Vector3(side * half_span, height, depth)
		_arm(i, side, hands[i].position.lerp(target, amount), 0.115)
