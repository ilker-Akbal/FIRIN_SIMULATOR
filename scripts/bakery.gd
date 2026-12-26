extends Node3D
## Cutaway bakery, built once. Stock, production and permanent fixtures
## follow the saved simulation. No timers or economic state live here.

const Geometry = preload("res://scripts/interior.gd")
const Balance = preload("res://scripts/balance.gd")
const Looks = preload("res://scripts/looks.gd")
# A complete pastry order occupies one front row while awaiting delivery.
const PRODUCTS := ["pogaca", "loaf", "simit"]
const TEAL := Color("237e78")
const SEA := Color("46a79a")
const PETROL := Color("12545a")
const INK := Color("293845")
const PLUM := Color("512e36")
const CLAY := Color("c14b37")
const RED := Color("ec6444")
const BUTTER := Color("ffeab4")
const IVORY := Color("fff5dc")
const GOLD := Color("ffb341")
const OAK := Color("bd6936")
const HONEY := Color("e79547")
const WOOD := Color("84432c")
const MAPLE := Color("ffc477")
const LEAF := Color("389864")
const LIME := Color("a0c84a")
const OLIVE := Color("6eb346")
const FLAT := Vector3(PI / 2.0, 0, 0)
const BENCH := Vector3(-3.9, 0, 0.1)
const OVEN := Vector3(-1.4, 0, -2.95)
const RACK := Vector3(-1.25, 0, 2.94)
const RACK_BASE := 0.61
const RACK_STEP := 0.296
const ROW_DEPTH := 0.562
const STORE := Vector3(3.45, 0, -3.0)
const TILL := Vector3(2.42, 0, 2.92)
const REGISTER := TILL + Vector3(0.861, 1.048, -0.034)

var g := Geometry.new()
var shade := Geometry.new()
# Only the painted trim has variants. The shared vertex-colour material,
# furniture, oven, food and people are never tinted or rebuilt.
var _trim_builders := {}
var _finishes := {}
var decoration := MeshInstance3D.new()
var displayed_look := ""
var _fire: MeshInstance3D
var oven_trim: MeshInstance3D
var mastery_badge: MeshInstance3D
var keepsakes := {}
var _extra: MeshInstance3D
var _trays: Dictionary
var _stock: Dictionary
var _shown := Vector3i(-1, -1, -1)
static var _tray_meshes := {}

func _ready() -> void:
	for id in Looks.CATALOG:
		_trim_builders[id] = Geometry.new()
	_floor()
	_walls()
	_bench()
	_oven()
	_pantry()
	_display()
	_till()
	_keepsakes()
	_greenery()
	g.build(self, "Shop")
	for id in _trim_builders:
		_finishes[id] = _trim_builders[id].bake()
	_trim_builders.clear()
	decoration.name = "Decoration"
	add_child(decoration)
	show_look(Looks.DEFAULT)
	_grounding()
	_movable()
	shade = null
	g = null

func show_look(id: String) -> void:
	if displayed_look == id: return
	decoration.mesh = _finishes[id]
	displayed_look = id

func _grounding() -> void:
	var tint := Color("69343365")
	var gap := Vector3(0, 0.012, 0)
	shade.shade(Vector3(0.04, -0.567, 0.966), Vector2(11.875, 9.756), 0.935, Color("254d5283"))
	shade.shade(Vector3(-5.825, 0.013, 0.02), Vector2(0.035, 7.422), 0.391, tint)
	shade.shade(Vector3(0, 0.013, -3.825), Vector2(11.65, 0.11), 0.415, tint)
	shade.shade(BENCH + gap, Vector2(2.522, 1.246), 0.453, tint)
	shade.shade(OVEN + gap + Vector3(0, 0, 0.141), Vector2(2.818, 1.595), 0.372, tint)
	shade.shade(RACK + gap, Vector2(3.057, 1.22), 0.338, tint)
	shade.shade(TILL + gap, Vector2(2.878, 1.238), 0.335, tint)
	shade.shade(STORE + gap + Vector3(0, 0, 0.257), Vector2(3.122, 1.225), 0.364, tint)
	shade.shade(BENCH + Vector3(-0.99, 1.028, -0.31), Vector2(0.47, 0.47), 0.239, tint)
	shade.shade(TILL + Vector3(0.856, 1.052, -0.04), Vector2(0.775, 0.713), 0.228, tint)
	shade.shade(TILL + Vector3(-1.283, 1.052, 0.45), Vector2(0.349, 0.349), 0.116, tint)
	shade.build(self, "SoftShadows", true)

func _floor() -> void:
	g.box(Vector3(0, -0.33, 0.89), Vector3(12.08, 0.32, 9.83), WOOD, 0.12)
	g.box(Vector3(0, -0.195, 0.89), Vector3(12.14, 0.1, 9.9), HONEY, 0.045)
	g.box(Vector3(0, -0.1, 0), Vector3(12, 0.16, 8), Color("cd976b"), 0.035)
	var tiles := [Color("ffdc9e"), Color("ffdfa8"), Color("ffe2ac"), Color("ffdfaa")]
	for i in 15:
		for j in 10:
			g.box(Vector3(-5.6 + i * 0.8, -0.035, -3.6 + j * 0.8), Vector3(0.791, 0.07, 0.791), tiles[(3 * i + j) % 4])
	for i in 14:
		for j in 9:
			if i in [0, 13] or j in [0, 8]:
				g.box(Vector3(-5.2 + i * 0.8, 0.001, -3.2 + j * 0.8), Vector3(0.127, 0.008, 0.127), OAK, 0, Vector3(0, PI / 4.0, 0))
	# Recessed blue-grey paving and a stone curb at the shop entrance.
	for j in 3:
		for i in 12:
			var shade := [Color("bed2c7"), Color("acc6bf"), Color("c3d5ce")][(j * 5 + i * 7) % 3] as Color
			g.box(Vector3(-5.5 + i, -0.11, 4.31 + j * 0.477), Vector3(0.983, 0.16, 0.465), shade, 0.018)
	for i in 10:
		g.box(Vector3(-5.4 + i * 1.2, -0.10, 5.635), Vector3(1.19, 0.21, 0.29), Color("eed6b8"), 0.03)
	g.box(Vector3(0, -0.05, 4.0), Vector3(12, 0.14, 0.17), OAK, 0.02)
	g.box(Vector3(0, 0.023, 4.0), Vector3(12, 0.023, 0.10), HONEY)
	g.box(Vector3(5.94, -0.05, 0), Vector3(0.15, 0.14, 8.0), OAK, 0.02)
	g.box(Vector3(5.94, 0.023, 0), Vector3(0.09, 0.023, 8.0), HONEY)

func _wall(at: Vector3, yaw: float, width: int) -> void:
	g.place(at, yaw)
	g.box(Vector3(0, 1.75, 0), Vector3(width + 0.12, 3.6, 0.23), Color("ffe0b3"), 0.05)
	g.box(Vector3(0, 3.47, 0.09), Vector3(width, 0.12, 0.20), OAK, 0.015)
	g.box(Vector3(0, 3.61, 0), Vector3(width + 0.21, 0.2, 0.33), WOOD, 0.05)
	for id in _trim_builders:
		var d: Geometry = _trim_builders[id]
		var p: Dictionary = Looks.CATALOG[id]
		d.frame = g.frame
		d.box(Vector3(0, 0.57, 0.13), Vector3(width, 1.16, 0.07), p.rail)
		for i in width * 2:
			d.box(Vector3(-width * 0.5 + 0.25 + i * 0.5, 0.57, 0.15), Vector3(0.482, 1.16, 0.07), p.boards, 0.02)
		for y in [0.1, 1.10]:
			d.box(Vector3(0, y, 0.18), Vector3(width, 0.14, 0.15), p.rail, 0.03)
		d.box(Vector3(0, 1.20, 0.21), Vector3(width, 0.10, 0.21), p.cap, 0.02)
		d.box(Vector3(0, 3.70, 0), Vector3(width + 0.23, 0.08, 0.35), p.cap, 0.032)

func _walls() -> void:
	_wall(Vector3(0, 0, -4), 0, 12)
	_wall(Vector3(-6, 0, 0), PI / 2.0, 8)
	g.place(Vector3.ZERO)
	for at in [Vector3(-5.96, 1.76, 3.89), Vector3(-5.89, 1.76, -3.91), Vector3(5.91, 1.76, -3.97)]:
		g.box(at, Vector3(0.265, 3.55, 0.29), WOOD, 0.045)
		g.box(at + Vector3(0.1, 0, 0.1), Vector3(0.09, 3.53, 0.13), OAK, 0.02)
		g.box(at + Vector3(0.02, 1.59, 0.02), Vector3(0.31, 0.14, 0.33), HONEY, 0.025)
	_window(Vector3(-4.34, 0, -4), 0, 2.57, 6)
	_window(Vector3(-6, 0, 0.13), PI / 2.0, 3.28, 8)
	_blackboard()
	# Decorative hanging plates and sun motif.
	g.place(Vector3(-6, 0, 2.81), PI / 2.0)
	_plate(Vector3(0, 2.48, 0.145), 0.5)
	_plate(Vector3(0.51, 1.84, 0.145), 0.22)
	_plate(Vector3(-0.5, 1.77, 0.145), 0.30)
	g.place(Vector3(-6, 0, -2.8), PI / 2.0)
	g.box(Vector3(0, 2.08, 0.27), Vector3(1.5, 0.10, 0.42), OAK, 0.02)
	for i in 3:
		_jar(Vector3(-0.45 + 0.46 * i, 2.13, 0.27), [SEA, CLAY, GOLD][i])

func _window(at: Vector3, angle: float, width: float, panels: int) -> void:
	g.place(at, angle)
	g.box(Vector3(0, 2.28, 0.188), Vector3(width - 0.15, 1.80, 0.03), Color("bfeefa"))
	# Soft diagonal reflections on the glass and a bright lower pane.
	g.box(Vector3(0, 1.76, 0.212), Vector3(width - 0.15, 0.79, 0.03), Color("e0fbfa"))
	for sign_f in [-1, 1]:
		for i in 2:
			g.box(Vector3(width * 0.24 * sign_f + i * 0.2, 2.46, 0.221), Vector3(0.14 - 0.09 * i, 0.69, 0.015), IVORY, 0, Vector3(0, 0, -0.54))
	for id in _trim_builders:
		_window_trim(_trim_builders[id], Looks.CATALOG[id], width, panels)

func _window_trim(d: Geometry, p: Dictionary, width: float, panels: int) -> void:
	d.frame = g.frame
	d.box(Vector3(0, 2.28, 0.135), Vector3(width, 1.96, 0.09), p.frame, 0.04)
	for i in [-1, 0, 1]:
		d.box(Vector3(i * (width - 0.18) * 0.5, 2.26, 0.24), Vector3(0.085, 1.86, 0.10), p.bars, 0.01)
	d.box(Vector3(0, 2.14, 0.25), Vector3(width - 0.16, 0.09, 0.085), p.bars, 0.01)
	d.box(Vector3(0, 1.33, 0.26), Vector3(width + 0.19, 0.14, 0.39), p.sill, 0.03)
	d.box(Vector3(0, 1.40, 0.26), Vector3(width + 0.21, 0.05, 0.42), p.ledge, 0.016)
	var step := (width + 0.29) / panels
	for i in panels:
		var x := (i + 0.5 - panels / 2.0) * step
		var col: Color = p.stripe if i % 2 == 0 else p.canvas
		d.box(Vector3(x, 3.21, 0.397), Vector3(step + 0.004, 0.085, 0.69), col, 0.015, Vector3(0.49, 0, 0))
		d.box(Vector3(x, 2.97, 0.685), Vector3(step, 0.18, 0.081), col)
		d.ball(Vector3(x, 2.88, 0.685), Vector3(step * 0.5, 0.124, 0.045), col, Vector3.ZERO, 12)

func _plate(at: Vector3, r: float) -> void:
	g.cyl(at, r, 0.067, IVORY, -1, FLAT, 24)
	g.ring(at + Vector3(0, 0, 0.04), r * 0.86, r * 0.055, TEAL, FLAT, 20, 5)
	g.cyl(at + Vector3(0, 0, 0.05), r * 0.26, 0.03, GOLD, -1, FLAT)
	for i in 8:
		var a := PI * i / 4.0
		g.ball(at + Vector3(cos(a), sin(a), 0) * r * 0.51 + Vector3(0, 0, 0.044), Vector3(0.16, 0.085, 0.053) * r, RED, Vector3(0, 0, a), 6, 4)

func _blackboard() -> void:
	g.place(Vector3(0.97, 2.28, -3.77))
	for id in _trim_builders:
		var d: Geometry = _trim_builders[id]
		d.frame = g.frame
		d.box(Vector3.ZERO, Vector3(1.57, 1.90, 0.14), Looks.CATALOG[id].sill, 0.06)
	g.box(Vector3(0, 0, 0.08), Vector3(1.38, 1.70, 0.06), Color("235155"), 0.045)
	# A sheaf of golden wheat, drawn on the slate.
	for sign_f in [-1, 1]:
		var tip := Vector3(0.34 * sign_f, 0.56, 0.128)
		var bot := Vector3(-0.07 * sign_f, -0.28, 0.128)
		g.rod(bot, tip, 0.018, BUTTER)
		for i in 4:
			var p := bot.lerp(tip, 0.48 + i * 0.14)
			g.ball(p + Vector3(0.09 * sign_f, 0.04, 0), Vector3(0.11, 0.045, 0.023), GOLD, Vector3(0, 0, 0.40 * sign_f), 8, 4)
			g.ball(p + Vector3(-0.035 * sign_f, 0.12, 0), Vector3(0.037, 0.11, 0.023), GOLD, Vector3.ZERO, 8, 4)
	for i in 2:
		g.box(Vector3(0, -0.44 - 0.15 * i, 0.13), Vector3(0.92 - 0.30 * i, 0.04, 0.022), IVORY)
	# A single detachable medal tied at the crossing of the wheat stems.
	var medal := Geometry.new()
	medal.frame = g.frame.translated_local(Vector3(0, -0.22, 0.20))
	for side in [-1, 1]:
		medal.box(Vector3(0.12 * side, -0.26, -0.035), Vector3(0.16, 0.33, 0.035), RED, 0.01, Vector3(0, 0, 0.38 * side))
	medal.cyl(Vector3.ZERO, 0.31, 0.06, GOLD, -1, FLAT, 32)
	medal.cyl(Vector3(0, 0, 0.035), 0.26, 0.02, Color("163c42"), -1, FLAT, 32)
	medal.ring(Vector3(0, 0, 0.047), 0.28, 0.032, Color("ffd653"), FLAT, 32)
	medal.star(Vector3(0, 0, 0.052), 0.245, Color("ffdf57"))
	mastery_badge = medal.build(self, "MasterBaker")
	mastery_badge.hide()

func _jar(at: Vector3, label_color: Color) -> void:
	g.cyl(at + Vector3(0, 0.17, 0), 0.16, 0.34, IVORY, 0.18)
	g.cyl(at + Vector3(0, 0.16, 0), 0.165, 0.165, label_color, 0.179)
	g.cyl(at + Vector3(0, 0.365, 0), 0.18, 0.06, OAK)
	g.cyl(at + Vector3(0, 0.416, 0), 0.055, 0.047, WOOD)

func _bench() -> void:
	g.place(BENCH)
	for x in [-1.22, 1.22]:
		for z in [-0.595, 0.595]:
			g.box(Vector3(x, 0.465, z), Vector3(0.21, 0.91, 0.19), WOOD, 0.035)
			g.box(Vector3(x, 0.18, z), Vector3(0.22, 0.09, 0.20), OAK, 0.02)
	g.box(Vector3(0, 0.25, 0), Vector3(2.56, 0.1, 1.32), OAK, 0.02)
	g.box(Vector3(0, 0.73, 0), Vector3(2.64, 0.31, 1.35), OAK, 0.03)
	for x in [-0.56, 0.56]:
		g.box(Vector3(x, 0.72, 0.68), Vector3(1.08, 0.25, 0.08), HONEY, 0.025)
		g.rod(Vector3(x, 0.72, 0.7), Vector3(x, 0.72, 0.79), 0.068, WOOD)
		g.ball(Vector3(x, 0.72, 0.79), Vector3(0.061, 0.061, 0.04), GOLD)
	g.box(Vector3(0, 0.9, 0), Vector3(2.9, 0.13, 1.6), WOOD, 0.032)
	g.box(Vector3(0, 0.948, 0), Vector3(2.92, 0.146, 1.63), MAPLE, 0.05)
	# Mixing bowl, flour, a rolling pin and a striped tea towel.
	var p := Vector3(-0.995, 1.03, -0.305)
	g.cyl(p + Vector3(0, 0.145, 0), 0.20, 0.31, TEAL, 0.387)
	g.ring(p + Vector3(0, 0.31, 0), 0.367, 0.039, IVORY)
	g.ball(p + Vector3(0, 0.29, 0), Vector3(0.33, 0.125, 0.33), IVORY)
	g.rod(p, p + Vector3(0.285, 0.65, -0.19), 0.034, WOOD)
	g.box(Vector3(-0.94, 1.028, 0.544), Vector3(0.69, 0.032, 0.56), IVORY, 0.012)
	g.box(Vector3(-0.94, 0.82, 0.827), Vector3(0.69, 0.445, 0.045), IVORY, 0.014)
	for x in [-1.16, -0.72]:
		g.box(Vector3(x, 1.047, 0.544), Vector3(0.054, 0.011, 0.56), RED)
		g.box(Vector3(x, 0.82, 0.853), Vector3(0.054, 0.445, 0.011), RED)
	p = Vector3(-0.642, 1.164, 0.389)
	var d := Vector3(0.927, 0, -0.375)
	g.rod(p - d * 0.645, p + d * 0.645, 0.069, WOOD)
	g.rod(p - d * 0.414, p + d * 0.414, 0.119, OAK, 14)
	for i in 18:
		var a := i * 2.4
		p = Vector3(0.615 + 0.68 * sin(a), 1.023, -0.09 + 0.467 * cos(a))
		g.ball(p, Vector3(0.063, 0.008, 0.043), IVORY, Vector3.ZERO, 5, 2)
	g.ball(Vector3(0.59, 1.022, -0.084), Vector3(0.52, 0.009, 0.335), Color("ffeba9"))
	g.ball(Vector3(0.57, 1.024, -0.148), Vector3(0.4, 0.009, 0.274), IVORY)
	g.ball(Vector3(0.81, 1.024, 0.041), Vector3(0.288, 0.012, 0.164), IVORY)

func _oven() -> void:
	g.place(OVEN)
	g.box(Vector3(0, 0.465, 0.043), Vector3(2.72, 0.938, 1.72), CLAY, 0.081)
	g.box(Vector3(0, 0.12, 0.047), Vector3(2.87, 0.24, 1.82), WOOD, 0.055)
	g.box(Vector3(0, 0.526, 0.912), Vector3(1.692, 0.607, 0.04), PLUM, 0.016)
	for row in 2:
		for col in 6 - row:
			var p := Vector3((col - 2.5 + row * 0.5) * 0.255, 0.377 + row * 0.226, 0.917)
			g.cyl(p, 0.124, 0.14, WOOD, -1, FLAT, 9)
			g.cyl(p + Vector3(0, 0, 0.077), 0.094, 0.033, HONEY, -1, FLAT, 8)
	g.box(Vector3(0, 0.905, 0.114), Vector3(2.92, 0.185, 1.89), Color("743737"), 0.05)
	g.box(Vector3(0, 1.015, 0.143), Vector3(2.99, 0.125, 1.98), Color("ffa153"), 0.04)
	# Flue and rounded terracotta dome.
	g.box(Vector3(-0.18, 2.74, -0.432), Vector3(0.817, 1.476, 0.69), CLAY, 0.08)
	for i in 3:
		g.box(Vector3(-0.18, 2.67 + i * 0.25, -0.432), Vector3(0.868, 0.232, 0.731), RED, 0.021)
		g.box(Vector3(-0.372 + 0.35 * (i % 2), 2.67 + i * 0.25, -0.069), Vector3(0.024, 0.23, 0.04), CLAY)
	g.box(Vector3(-0.18, 3.372, -0.432), Vector3(1.005, 0.18, 0.853), WOOD, 0.035)
	g.box(Vector3(-0.18, 3.51, -0.432), Vector3(1.114, 0.157, 0.921), RED, 0.039)
	g.box(Vector3(-0.18, 3.588, -0.432), Vector3(0.715, 0.016, 0.52), PLUM)
	g.arch(Vector3(0, 1.36, -0.169), 1.362, 1.293, 1.32, RED)
	g.box(Vector3(0, 1.22, -0.169), Vector3(2.72, 0.31, 1.32), RED, 0.027)
	g.arch(Vector3(0, 1.345, 0.529), 1.27, 1.161, 0.118, CLAY)
	g.box(Vector3(0, 1.21, 0.529), Vector3(2.54, 0.29, 0.118), CLAY)
	# The mouth sits behind both rows of bread when a tray is ready.
	g.arch(Vector3(0, 1.22, 0.56), 0.913, 0.866, 0.081, PLUM)
	g.box(Vector3(0, 1.15, 0.56), Vector3(1.823, 0.164, 0.081), PLUM)
	for i in 13:
		var angle := PI * (i + 0.5) / 13.0
		var center := Vector3(cos(angle) * 1.056, 1.208 + sin(angle) * 1.04, 0.744)
		g.box(center, Vector3(0.366, 0.257, 0.459), MAPLE if i % 2 else HONEY, 0.035, Vector3(0, 0, angle))
	g.box(Vector3(0, 2.276, 0.77), Vector3(0.308, 0.467, 0.521), BUTTER, 0.047)
	g.box(Vector3(0, 1.079, 0.838), Vector3(1.932, 0.063, 0.674), INK, 0.018)

func _oven_trim() -> void:
	# Fit a single enamel and brass surround over the existing masonry.
	# Leave the opening, baking stone and the log recess clear.
	g = Geometry.new()
	g.place(OVEN)
	var brass := Color("ffc453")
	var bronze := Color("bb6325")
	for i in 13:
		var a := PI * (i + 0.5) / 13.0
		var radial := Vector3(cos(a), sin(a), 0)
		var center := Vector3(0, 1.208, 0.779) + radial * 1.061
		var rot := Vector3(0, 0, a)
		g.box(center, Vector3(0.412, 0.278, 0.528), TEAL if i % 2 else PETROL, 0.03, rot)
		g.box(center + radial * 0.181, Vector3(0.068, 0.3, 0.556), brass, 0.017, rot)
		g.box(center - radial * 0.185, Vector3(0.042, 0.215, 0.556), bronze, 0.012, rot)
		if i != 6:
			g.ball(center + Vector3(0, 0, 0.265), Vector3(0.053, 0.053, 0.041), brass, Vector3.ZERO, 8, 4)
	# A banded flue and a pair of matching feet framing the wood store.
	g.box(Vector3(-0.18, 3.116, -0.432), Vector3(0.908, 0.566, 0.792), PETROL, 0.049)
	g.box(Vector3(-0.18, 2.885, -0.432), Vector3(0.948, 0.098, 0.836), brass, 0.024)
	g.box(Vector3(-0.18, 3.38, -0.432), Vector3(1.046, 0.155, 0.894), brass, 0.031)
	g.box(Vector3(-0.18, 3.511, -0.432), Vector3(1.146, 0.184, 0.956), TEAL, 0.041)
	g.box(Vector3(-0.18, 3.605, -0.432), Vector3(0.726, 0.018, 0.537), INK)
	g.box(Vector3(0, 0.922, 0.114), Vector3(3.035, 0.214, 1.992), PETROL, 0.043)
	g.box(Vector3(0, 1.02, 0.143), Vector3(3.065, 0.131, 2.026), brass, 0.036)
	for side in [-1.0, 1.0]:
		var foot := Vector3(side * 1.118, 0.519, 0.905)
		g.box(foot, Vector3(0.353, 0.66, 0.137), TEAL, 0.031)
		g.box(foot + Vector3(0, -0.252, 0), Vector3(0.406, 0.104, 0.185), brass, 0.018)
		g.ball(foot + Vector3(0, 0.065, 0.077), Vector3(0.081, 0.081, 0.04), brass)
	# Tilt the enamel dial toward the player, just above the oven mouth.
	g.frame *= Transform3D(Basis(Vector3.RIGHT, -0.34), Vector3(0, 2.326, 1.064))
	g.cyl(Vector3.ZERO, 0.256, 0.162, INK, -1, FLAT, 24)
	g.cyl(Vector3(0, 0, 0.086), 0.226, 0.066, brass, -1, FLAT, 24)
	g.cyl(Vector3(0, 0, 0.121), 0.178, 0.026, IVORY, -1, FLAT, 24)
	for i in 5:
		var a := (i - 2) * 0.706
		g.box(Vector3(sin(a) * 0.14, cos(a) * 0.14, 0.141), Vector3(0.023, 0.042, 0.016), INK, 0, Vector3(0, 0, -a))
	g.rod(Vector3(0, -0.032, 0.15), Vector3(0.077, 0.091, 0.15), 0.019, CLAY)
	g.cyl(Vector3(0, -0.032, 0.166), 0.035, 0.018, INK, -1, FLAT, 10)
	oven_trim = g.build(self, "OvenTrim")
	oven_trim.hide()

func _pantry() -> void:
	g.place(STORE)
	g.box(Vector3(0, 1.1, -0.56), Vector3(3.12, 2.19, 0.13), WOOD, 0.035)
	for i in 7:
		g.box(Vector3((i - 3) * 0.425, 1.1, -0.493), Vector3(0.41, 2.08, 0.04), OAK)
	for x in [-1.474, 1.474]:
		g.box(Vector3(x, 1.1, -0.11), Vector3(0.174, 2.21, 1.05), OAK, 0.028)
		g.box(Vector3(x, 1.1, 0.43), Vector3(0.162, 2.21, 0.061), HONEY, 0.019)
	for y in [0.146, 1.01, 1.63, 2.22]:
		g.box(Vector3(0, y, -0.108), Vector3(3.113, 0.127, 1.146), WOOD, 0.029)
		g.box(Vector3(0, y, 0.461), Vector3(3.135, 0.119, 0.114), HONEY, 0.027)
	g.box(Vector3(0, 2.322, -0.084), Vector3(3.239, 0.113, 1.151), HONEY, 0.044)
	for i in 6:
		_jar(Vector3(-1.099 + 0.44 * i, 1.696, 0.061), [TEAL, TEAL, CLAY, CLAY, GOLD, GOLD][i])
	for i in 3:
		var x := 0.173 + 0.459 * i
		g.box(Vector3(x, 1.305, 0.03), Vector3(0.398, 0.452, 0.563), BUTTER, 0.062)
		g.box(Vector3(x, 1.288, 0.286), Vector3(0.38, 0.147, 0.064), TEAL, 0.015)
		g.box(Vector3(x, 1.512, 0.022), Vector3(0.356, 0.108, 0.155), MAPLE, 0.03)
	# Wooden lidded flour tins in one cubby.
	for i in 2:
		var x := -1.08 + 0.581 * i
		g.cyl(Vector3(x, 1.291, -0.018), 0.229, 0.435, SEA, 0.25)
		g.cyl(Vector3(x, 1.522, -0.018), 0.266, 0.073, OAK)
		g.ball(Vector3(x, 1.367, 0.212), Vector3(0.1, 0.102, 0.015), IVORY)
	for i in 3:
		g.box(Vector3(0.616, 0.332 + i * 0.213, 0.295), Vector3(1.46, 0.187, 0.154), HONEY, 0.035)
	for x in [-0.026, 1.254]:
		g.box(Vector3(x, 0.534, 0.357), Vector3(0.146, 0.657, 0.147), OAK)
	for i in 3:
		var p := Vector3(-1.082 + i * 0.783, 0, 0.531 + 0.184 * sin(i * 2.2))
		shade.shade(STORE + p + Vector3(0, 0.014, 0), Vector2(0.587, 0.516), 0.352, Color("632b246c"))
		var sack := Color("ffe0a4") if i % 2 == 0 else Color("f3bd74")
		g.ball(p + Vector3(0, 0.498, 0), Vector3(0.41, 0.56, 0.369), sack, Vector3.ZERO, 13, 8)
		g.cyl(p + Vector3(0, 0.849, 0), 0.271, 0.224, sack, 0.344)
		g.ring(p + Vector3(0, 0.961, 0), 0.309, 0.067, OAK)
		g.ball(p + Vector3(0, 0.945, 0), Vector3(0.277, 0.167, 0.274), IVORY if i < 2 else GOLD)
		g.ball(p + Vector3(0, 0.514, 0.344), Vector3(0.204, 0.188, 0.036), TEAL if i < 2 else CLAY)
		g.ball(p + Vector3(0, 0.514, 0.382), Vector3(0.051, 0.124, 0.018), BUTTER, Vector3(0, 0, -0.4))

func _display() -> void:
	g.place(RACK)
	g.box(Vector3(0, 0.143, 0), Vector3(3.10, 0.276, 1.248), WOOD, 0.034)
	g.box(Vector3(0, 0.359, 0), Vector3(3.252, 0.43, 1.33), OAK, 0.04)
	for i in 8:
		g.box(Vector3((i - 3.5) * 0.39, 0.353, 0.658), Vector3(0.366, 0.349, 0.067), HONEY, 0.018)
	# Two stepped display boards slope toward the pavement.
	for i in 2:
		_shelf_row(i)

func _shelf_row(i: int) -> void:
	var y := RACK_BASE + i * RACK_STEP
	var z := 0.391 - i * ROW_DEPTH
	g.box(Vector3(0, y - 0.244, z), Vector3(3.205, 0.366, 0.54), WOOD, 0.021)
	g.box(Vector3(0, y, z), Vector3(3.391, 0.162, 0.664), HONEY, 0.033, Vector3(0.112, 0, 0))
	g.box(Vector3(0, y + 0.081, z), Vector3(3.157, 0.034, 0.565), BUTTER, 0.008, Vector3(0.112, 0, 0))
	for x in [-1.634, 1.634]:
		g.box(Vector3(x, y + 0.094, z), Vector3(0.121, 0.114, 0.652), OAK, 0.024, Vector3(0.112, 0, 0))
	g.box(Vector3(0, y + 0.043, z + 0.31), Vector3(3.39, 0.163, 0.084), OAK, 0.016)
	g.box(Vector3(0, y + 0.054, z + 0.354), Vector3(3.277, 0.06, 0.034), MAPLE)
	if i == 2:
		g.box(Vector3(0, y + 0.125, z - 0.289), Vector3(3.364, 0.201, 0.111), TEAL, 0.027)
		for x in [-1.577, 1.577]:
			g.box(Vector3(x, 0.569, z), Vector3(0.104, 1.125, 0.245), TEAL, 0.019)
			g.ball(Vector3(x, y + 0.264, z - 0.274), Vector3(0.083, 0.083, 0.083), GOLD)

func _till() -> void:
	g.place(TILL)
	g.box(Vector3(0, 0.168, 0), Vector3(2.88, 0.321, 1.266), PETROL, 0.044)
	g.box(Vector3(0, 0.532, 0), Vector3(2.94, 0.764, 1.29), TEAL, 0.04)
	for i in 8:
		g.box(Vector3((i - 3.5) * 0.35, 0.508, 0.656), Vector3(0.33, 0.595, 0.073), SEA, 0.014)
	g.box(Vector3(0, 0.833, 0), Vector3(3.083, 0.151, 1.397), PETROL, 0.03)
	g.box(Vector3(0, 0.954, 0), Vector3(3.127, 0.147, 1.465), HONEY, 0.061)
	g.box(Vector3(0, 1.02, 0), Vector3(3.067, 0.051, 1.398), MAPLE, 0.022)
	# A service mat, striped napkins and brass bell.
	g.box(Vector3(-0.507, 1.053, -0.088), Vector3(1.408, 0.024, 0.844), CLAY, 0.011)
	g.box(Vector3(-0.507, 1.066, -0.088), Vector3(1.304, 0.014, 0.772), IVORY)
	for x in [-1.056, 0.035]:
		g.box(Vector3(x, 1.078, -0.088), Vector3(0.049, 0.012, 0.772), RED)
	g.cyl(Vector3(-1.282, 1.098, 0.45), 0.19, 0.08, PLUM)
	g.ball(Vector3(-1.282, 1.139, 0.45), Vector3(0.177, 0.137, 0.177), GOLD)
	g.cyl(Vector3(-1.282, 1.292, 0.45), 0.051, 0.07, WOOD)
	# Vintage register with large keyboard and customer-facing display.
	g.place(REGISTER, -0.296)
	g.box(Vector3(0, 0.074, 0), Vector3(0.887, 0.139, 0.765), INK, 0.044)
	g.box(Vector3(0, 0.188, 0.052), Vector3(0.847, 0.176, 0.631), TEAL, 0.059)
	g.box(Vector3(0, 0.325, -0.174), Vector3(0.834, 0.351, 0.354), SEA, 0.078)
	g.box(Vector3(0, 0.404, 0.015), Vector3(0.585, 0.156, 0.049), INK, 0.021)
	for j in 3:
		g.box(Vector3(0.037 + 0.084 * j, 0.404, 0.042), Vector3(0.045, 0.068, 0.014), GOLD)
	for i in 5:
		for j in 2:
			g.box(Vector3(-0.269 + i * 0.14, 0.286, 0.124 + j * 0.125), Vector3(0.107, 0.076, 0.094), IVORY if i < 4 else RED, 0.017)
	g.box(Vector3(0, 0.109, 0.393), Vector3(0.374, 0.058, 0.045), GOLD)
	g.box(Vector3(-0.134, 0.561, -0.17), Vector3(0.258, 0.154, 0.027), IVORY, 0, Vector3(0.139, 0, 0))

func _keepsakes() -> void:
	for chapter in ["S","W","G"]:
		var display := Geometry.new()
		# Keep the central wrapping mat free for the cashier's hands.
		display.place(TILL + Vector3(-1.20,1.048,-0.34),-0.15)
		display.cyl(Vector3(0,0.04,0),0.31,0.08,WOOD)
		display.cyl(Vector3(0,0.097,0),0.28,0.034,GOLD)
		match chapter:
			"S":
				display.cyl(Vector3(0,0.28,0),0.255,0.33,GOLD,0.14)
				display.ball(Vector3(0,0.43,0),Vector3(0.145,0.106,0.145),GOLD)
				display.cyl(Vector3(0,0.6,0),0.062,0.21,PLUM)
				display.ring(Vector3(0,0.15,0),0.25,0.026,HONEY)
			"W":
				display.ring(Vector3(0.23,0.31,0),0.13,0.04,TEAL,Vector3(PI/2,0,0))
				display.cyl(Vector3(0,0.3,0),0.17,0.38,TEAL,0.22)
				display.ring(Vector3(0,0.49,0),0.21,0.023,IVORY)
				display.cyl(Vector3(0,0.488,0),0.19,0.013,PLUM)
				display.ball(Vector3(0,0.32,0.193),Vector3(0.08,0.08,0.02),GOLD)
			"G":
				display.ring(Vector3(0,0.72,0),0.12,0.028,INK,Vector3(PI/2,0,0))
				display.ball(Vector3(0,0.38,0),Vector3(0.255,0.276,0.255),RED)
				for y in [0.17,0.59]: display.cyl(Vector3(0,y,0),0.19,0.07,PLUM)
				for y in [0.29,0.38,0.47]: display.ring(Vector3(0,y,0),0.25,0.016,GOLD)
		keepsakes[chapter] = display.build(self,"Keepsake"+chapter)
		keepsakes[chapter].visible = false

func _greenery() -> void:
	_planter(Vector3(-5.024, 0.0, -2.288), 1.18, false)
	_planter(Vector3(-4.834, 0.0, 3.061), 1.08, true)
	_planter(Vector3(-4.026, 0.0, 3.576), 0.52, false)
	_planter(Vector3(5.324, 0.0, -1.562), 0.881, true)
	_planter(Vector3(5.325, 0, 3.044), 0.70, false)
	_planter(Vector3(-4.86, 1.432, -3.657), 0.452, true)
	for i in 4:
		_planter(Vector3(-5.166 + 0.826 * i, -0.027, 4.895), 0.61, i % 2 == 0)

func _planter(at: Vector3, k: float, flowers: bool) -> void:
	g.place(at)
	if at.y < 1.0:
		shade.shade(at + Vector3(0, 0.012, 0), Vector2(0.515, 0.515) * k, 0.407 * k, Color("70343082"))
	for id in _trim_builders:
		var d: Geometry = _trim_builders[id]
		var palette: Dictionary = Looks.CATALOG[id]
		d.frame = g.frame
		d.cyl(Vector3(0, 0.305, 0) * k, 0.311 * k, 0.594 * k, palette.pot, 0.43 * k)
		d.cyl(Vector3(0, 0.431, 0) * k, 0.412 * k, 0.066 * k, palette.band, 0.424 * k)
		d.cyl(Vector3(0, 0.587, 0) * k, 0.473 * k, 0.129 * k, palette.rim)
	g.cyl(Vector3(0, 0.656, 0) * k, 0.398 * k, 0.023 * k, WOOD)
	for i in 13:
		var a := 2.399 * i
		var tilt := 1.09 - i * 0.068
		var p := Vector3(sin(a) * sin(tilt), cos(tilt), cos(a) * sin(tilt))
		var len := (0.464 if flowers else 0.544) - i * 0.007
		g.ball((Vector3(0, 0.57, 0) + p * len) * k, Vector3(0.128, len, 0.074) * k, [LEAF, OLIVE, LIME][i % 3], Vector3(tilt, a, 0), 7, 4)
	if flowers:
		for i in 4:
			var p := Vector3(sin(i * 2.3) * 0.333, 1.20 + 0.239 * sin(i * 1.67), cos(i * 2.3) * 0.36) * k
			g.rod(Vector3(0, 0.682, 0) * k, p, 0.026 * k, LEAF, 5)
			g.ball(p, Vector3(0.157, 0.127, 0.157) * k, IVORY if i % 2 else GOLD)
			g.ball(p + Vector3(0, 0.088, 0.072) * k, Vector3(0.086, 0.066, 0.064) * k, RED)

func _movable() -> void:
	_oven_trim()
	g = Geometry.new()
	g.place(RACK)
	_shelf_row(2)
	_extra = g.build(self, "Extension")
	g = Geometry.new()
	g.arch(Vector3(0, 0.04, 0.005), 0.828, 0.811, 0.037, Color("df4630"))
	for i in 7:
		var x := (i - 3) * 0.211
		var h := 0.28 - absf(x) * 0.202 + 0.084 * cos(i * 2.4)
		g.ball(Vector3(x, h * 0.72, 0.091), Vector3(0.14, h * 0.86, 0.109), GOLD)
		g.cyl(Vector3(x + 0.029, h * 1.596, 0.091), 0.129, 1.291 * h, GOLD, 0.003, Vector3(0, 0, -0.163), 8)
		g.ball(Vector3(x, h * 0.505, 0.184), Vector3(0.094, h * 0.651, 0.058), Color("fff373"))
	_fire = g.build(self, "Heat")
	_fire.position = OVEN + Vector3(0, 1.128, 0.683)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff8423")
	glow.omni_range = 2.56
	glow.light_energy = 1.68
	glow.position = Vector3(0, 0.437, 0.546)
	_fire.add_child(glow)
	for kind in PRODUCTS:
		_make_stock(kind)
		_make_tray(kind, true)
		_make_tray(kind, false)

func _make_stock(kind: String) -> void:
	# One mesh per recipe, repeated in shelf order.
	var product := Geometry.new()
	_product(product, Vector3.ZERO, kind, false)
	var pieces := MultiMesh.new()
	pieces.transform_format = MultiMesh.TRANSFORM_3D
	pieces.mesh = product.bake()
	pieces.instance_count = Balance.NEW_CAPACITY
	pieces.custom_aabb = AABB(RACK + Vector3(-1.70, 0.34, -1.06), Vector3(3.40, 1.30, 1.93))
	pieces.visible_instance_count = 0
	var display := MultiMeshInstance3D.new()
	display.name = kind.capitalize()
	display.multimesh = pieces
	add_child(display)
	_stock[kind] = pieces

func _make_tray(kind: String, raw: bool) -> void:
	var tray := MeshInstance3D.new()
	tray.name = ("bench_" if raw else "oven_") + kind
	tray.mesh = tray_mesh(kind, raw)
	tray.position = (BENCH + Vector3(0.33, 1.097, 0.02)) if raw else (OVEN + Vector3(0, 1.173, 1.041))
	add_child(tray)
	_trays[String(tray.name)] = tray

# The baker picks up the same mesh that was visible at the station.
static func tray_mesh(kind: String, raw: bool) -> ArrayMesh:
	var key := ("bench_" if raw else "oven_") + kind
	if _tray_meshes.has(key):
		return _tray_meshes[key]
	var model := Geometry.new()
	var sz := Vector3(1.586, 0.077, 1.079)
	model.box(Vector3.ZERO, sz, INK, 0.034)
	model.box(Vector3(0, 0.042, 0), sz - Vector3(0.07, 0.049, 0.08), Color("8b9191"), 0.013)
	for i in Balance.BATCH:
		var p := Vector3((i % 3 - 1) * 0.493, 0.151, (floorf(i / 3.0) - 0.5) * 0.47)
		_product(model, p, kind, raw)
	_tray_meshes[key] = model.bake()
	return _tray_meshes[key]

static func _product(model: Geometry, at: Vector3, kind: String, raw: bool) -> void:
	if kind == "loaf":
		model.ball(at, Vector3(0.235, 0.143, 0.146), IVORY if raw else Color("da7422"), Vector3.ZERO, 12, 7)
		for i in [-1, 0, 1]:
			var center := at + Vector3(i * 0.106, 0.119 - absf(i) * 0.014, 0)
			model.ball(center, Vector3(0.034, 0.029, 0.097), MAPLE if raw else BUTTER, Vector3(0, -0.373, i * -0.285), 7, 4)
	elif kind == "pogaca":
		_pogaca(model, at, raw)
	else:
		model.ring(at, 0.158, 0.066, IVORY if raw else Color("b04a1b"))
		for i in 12:
			var a := i * PI / 6.0
			var p := Vector3(sin(a), 0, cos(a)) * (0.148 + 0.026 * (i % 2))
			model.ball(at + p + Vector3(0, 0.061, 0), Vector3(0.018, 0.012, 0.029), MAPLE if raw else IVORY, Vector3(0, a + i * 0.67, 0), 5, 3)

static func _pogaca(model: Geometry, at: Vector3, raw: bool) -> void:
	# Folded rim, golden egg wash and a dark scatter of nigella seeds.
	var crown := at + Vector3(0, 0.016, -0.015)
	var radii := Vector3(0.211, 0.151 if not raw else 0.117, 0.18)
	model.ball(at - Vector3.UP * 0.038, Vector3(0.218, 0.079, 0.188), BUTTER if raw else Color("b55722"), Vector3.ZERO, 14, 6)
	for i in 9:
		var a := (i - 4) * 0.355
		var fold := at + Vector3(sin(a) * 0.184, -0.008, cos(a) * 0.166)
		model.ball(fold, Vector3(0.051, 0.044, 0.055), IVORY if raw else Color("ffda81"), Vector3(0, a, 0), 7, 4)
	model.ball(crown, radii, BUTTER if raw else Color("f79c26"), Vector3.ZERO, 16, 10)
	for seed in [Vector3(-0.072, 0.041, 0.5), Vector3(-0.031, -0.042, -0.81),
			Vector3(0.015, 0.064, 1.18), Vector3(0.07, -0.02, 0.35), Vector3(0.004, 0.0, -0.54)]:
		var height := radii.y * sqrt(1.0 - pow(seed.x / radii.x, 2) - pow(seed.y / radii.z, 2))
		var offset := Vector3(seed.x, height, seed.y)
		var normal := (offset / radii / radii).normalized()
		var angle := (Basis(Quaternion(Vector3.UP, normal)) * Basis(Vector3.UP, seed.z)).get_euler()
		model.ball(crown + offset, Vector3(0.017, 0.015, 0.032), Color("33202b"), angle, 6, 4)

func sync(s: Dictionary, preview := "") -> void:
	show_look(preview if preview != "" else s.look)
	mastery_badge.visible = s.mastery_day > 0
	for chapter in keepsakes:
		keepsakes[chapter].visible = chapter == s.get("memory","")
	oven_trim.visible = s.get("oven_upgraded", false)
	_extra.visible = s.upgraded
	var left: float = s.oven.get("left", 0)
	_fire.visible = left > 0.0
	if _fire.visible:
		_fire.scale.y = 0.945 + 0.061 * sin(left * 12.6)
	var hidden: String = s.job.from if s.job.get("stage") == "carry" else ""
	if s.get("transfer",0.0) > 0: hidden = "oven"
	for station in ["bench", "oven"]:
		var batch: Dictionary = s[station]
		var show_batch: bool = batch.get("left", 1.0) <= 0.0 and hidden != station
		for recipe in PRODUCTS:
			_trays[station + "_" + recipe].visible = show_batch and batch.recipe == recipe
	var counts := Vector3i(s.shelf.loaf, s.shelf.simit, s.shelf.get("pogaca", 0))
	if counts == _shown:
		return
	_shown = counts
	var index := 0
	for recipe in PRODUCTS:
		var mm: MultiMesh = _stock[recipe]
		mm.visible_instance_count = s.shelf.get(recipe, 0)
		for i in mm.visible_instance_count:
			var row := floorf(index / 6.0)
			var p := RACK + Vector3((index % 6 - 2.5) * 0.521, RACK_BASE + 0.213 + row * RACK_STEP, 0.381 - row * ROW_DEPTH)
			if recipe == "simit":
				p.y -= 0.044
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, 0.113), p))
			index += 1
