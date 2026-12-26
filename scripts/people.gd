extends Node3D
## Restores the active animation from the simulation's stage and remaining time.
## Idle gestures and short sidesteps are cosmetic and never delay a job.

const Person := preload("res://scripts/person.gd")
const Bakery := preload("res://scripts/bakery.gd")
const Balance := preload("res://scripts/balance.gd")
const PLACES := Balance.POSITIONS
const QUEUE_X := [2.45, 3.80, 5.10]
const BENCH_TOP := Vector3(-2.67, 1.02, 0.12)
const FACING := {"bench": -PI / 2, "oven": PI, "store": PI, "counter": 0.0, "shelf": 0.0, "center": 0.34}
const REST := {"oven": Vector2(0.32, -1.1), "shelf": Vector2(-0.365, 0.60)}
const OVEN_TRAY := Vector3(-1.4, 1.173, -1.909)
const BENCH_TRAY := Vector3(-3.57, 1.097, 0.12)
const CASHIER_SPOT := Vector3(1.97, 0, 1.73)

var baker := Person.new()
var cashier := Person.new()
var assistant := Person.new()
var second_tray := MeshInstance3D.new()
var crate: MeshInstance3D
var parcel: MeshInstance3D
var tray := MeshInstance3D.new()
var dough: MeshInstance3D
var guests: Array[Person] = []
var line := {}
var departing := {}
var last_pose := []
var backstep := Vector2.ZERO


func _ready() -> void:
	baker.name = "Baker"
	add_child(baker)
	baker.build(0)
	baker.rotation.y = FACING.center
	cashier.name = "Cashier"
	add_child(cashier)
	cashier.build(Person.CASHIER)
	cashier.position = CASHIER_SPOT
	cashier.scale = Vector3.ONE * 1.06
	cashier.hide()
	assistant.name = "StockAssistant"
	add_child(assistant)
	assistant.build(2)
	assistant.hide()
	add_child(second_tray)
	second_tray.hide()
	crate = _supply_crate()
	crate.hide()
	parcel = _make_parcel()
	parcel.hide()
	add_child(tray)
	tray.visible = false
	var m := Person.Model.new()
	m.ball(Vector3(0, 0.115, 0), Vector3(0.238, 0.163, 0.292), "ffda92")
	m.ball(Vector3(0.041, 0.235, 0), Vector3(0.128, 0.048, 0.193), "ffedc0")
	dough = m.attach(self)
	dough.position = BENCH_TOP
	dough.visible = false
	for style in range(1, Person.OUTFITS.size()):
		var guest := Person.new()
		guest.name = "Customer%d" % style
		add_child(guest)
		guest.build(style)
		guest.hide()
		guests.append(guest)


func _supply_crate() -> MeshInstance3D:
	var m := Person.Model.new()
	m.shape("box", Vector3.ZERO, Vector3(0.84, 0.27, 0.5), "bf6930")
	for side in [-1.0, 1.0]:
		m.shape("box", Vector3(0, 0.12, side * 0.25), Vector3(0.88, 0.09, 0.05), "ffb55f")
		m.ball(Vector3(side * 0.18, 0.19, 0), Vector3(0.36, 0.45, 0.4), "fff1ce")
		m.shape("box", Vector3(side * 0.18, 0.40, 0), Vector3(0.22, 0.06, 0.12), "19756d")
	return m.attach(self)


func _assistant_pose(s: Dictionary, dt: float) -> void:
	assistant.visible = s.get("assistant", false) and s.phase == "open"
	second_tray.visible = assistant.visible and s.get("transfer",0.0) > 0
	if not assistant.visible: return
	var idle := Vector3(-2.65, 0, -1.15)
	var progress := 1.0 - float(s.get("transfer", 0.0)) / Balance.TRANSFER
	if second_tray.visible:
		var start := Vector3(-1.52, 0, -1.31)
		var finish := Vector3(-1.37, 0, 1.50)
		var approach := smoothstep(0, 0.23, progress)
		var walk := smoothstep(0.23, 0.92, progress)
		assistant.position = idle.lerp(start, approach).lerp(finish, walk)
		assistant.animate(dt, 0.08, 2.0, "carry", progress)
		second_tray.mesh = Bakery.tray_mesh(s.oven.recipe, false)
		second_tray.scale = Vector3.ONE * 0.77
		second_tray.position = OVEN_TRAY.lerp(assistant.position + Vector3(0,1.04,0.62), approach)
	else:
		if dt == 0 or assistant.position == Vector3.ZERO: assistant.position = idle
		assistant.position = assistant.position.move_toward(idle, dt * 2.6)
		var returning := not assistant.position.is_equal_approx(idle)
		assistant.animate(dt, -2.7 if returning else 0.5, 2.6 if returning else 0.0, "idle")


func _make_parcel() -> MeshInstance3D:
	var m := Person.Model.new()
	m.shape("box", Vector3(0, 0.161, 0), Vector3(0.41, 0.322, 0.297), "d68a48")
	m.shape("box", Vector3(0, 0.338, 0), Vector3(0.435, 0.085, 0.307), "ffbd72")
	m.shape("box", Vector3(0, 0.192, 0), Vector3(0.108, 0.389, 0.312), Person.CLARET)
	m.ball(Vector3(0, 0.173, 0.157), Vector3(0.086, 0.088, 0.021), Person.WHITE)
	for side in [-1.0, 1.0]:
		m.ball(Vector3(0.062 * side, 0.411, 0), Vector3(0.079, 0.042, 0.045), Person.CHERRY, Vector3(0, 0, 0.41 * side))
	return m.attach(self)


func sync(s: Dictionary, dt: float) -> void:
	var staffed: bool = s.get("cashier", false) and s.phase == "open"
	var service: Dictionary = s.get("service", {})
	var pose := [s.player, s.job.get("stage"), s.job.get("left"), s.arrived, s.queue.size(),
		staffed, s.get("transfer"), s.get("assistant"), service.get("id"), service.get("left")]
	if dt == 0 and pose == last_pose:
		return
	_assistant_pose(s, dt)
	cashier.visible = staffed
	parcel.visible = staffed and not service.is_empty()
	if staffed:
		_cashier_pose(service, dt)
	_baker_pose(s.player, s.job, dt)
	_customers(s.queue, dt)
	last_pose = pose


func _cashier_pose(service: Dictionary, dt: float) -> void:
	# The gesture follows the very same countdown on load and after pausing.
	# This decorative parcel represents no additional inventory.
	if service.is_empty():
		cashier.animate(dt, 0.17, 0, "idle")
		return
	var t := clampf(1.0 - service.left / Balance.SERVICE, 0, 1)
	cashier.animate(dt, 0.09, 0, "checkout", t)
	var slide := smoothstep(0.49, 0.95, t)
	parcel.position = Vector3(1.99, 1.079, 2.63 + slide * 0.431)
	parcel.scale = Vector3(1.0, 0.79, 1.0) * maxf(0.001, smoothstep(0.06, 0.26, t))
	parcel.rotation.y = 0.17 * (1.0 - slide)


func _baker_pose(station: String, job: Dictionary, dt: float) -> void:
	var at: Vector2 = PLACES[station]
	var yaw: float = FACING.center
	var speed := 0.0
	var motion := "idle"
	var progress := 0.0
	var beat := 0.0
	var stage: String = job.get("stage", "")
	# Leave the oven and display unobstructed while waiting. The walk back
	# joins the simulation's route before picking up the next tray.
	if last_pose.is_empty() or last_pose[0] != station:
		backstep = Vector2.ZERO
	if station == "counter" and cashier.visible:
		# A previous day's last manual sale may leave the baker at the till.
		# Start the new shift in the aisle, rejoining the existing walk path.
		backstep = Vector2(0.24, 0.13) - at
		if stage == "":
			at += backstep
	elif REST.has(station) and stage == "":
		var previous := backstep
		var offset: Vector2 = REST[station] - at
		backstep = offset if dt == 0 else backstep.move_toward(offset, 2.6 * dt)
		at += backstep
		if previous != backstep and dt > 0.0:
			speed = 2.6
			if station == "oven":
				yaw = 1.31
	elif stage == "work":
		backstep = backstep.move_toward(Vector2.ZERO, 3.1 * dt)
		at += backstep
		speed = 3.1 if not backstep.is_zero_approx() else 0.0
	crate.visible = stage == "carry" and job.action == "buy"
	tray.visible = stage == "carry" and not crate.visible
	dough.visible = stage == "work" and job.action == "prepare"
	if stage != "":
		progress = clampf(1.0 - job.left / job.duration, 0, 1)
	var pickup := 0.0
	if stage == "walk":
		var end: Vector2 = PLACES[job.to]
		speed = (at.distance_to(PLACES.center) + end.distance_to(PLACES.center)) / job.duration
		var distance: float = progress * speed * job.duration
		var first := at.distance_to(PLACES.center)
		if distance < first:
			end = PLACES.center
			at += backstep
			var ratio := at.distance_to(end) / first
			distance *= ratio
			speed *= ratio
		else:
			at = PLACES.center
			distance -= first
		var delta := end - at
		yaw = atan2(delta.x, delta.y)
		at = at.move_toward(end, distance)
	elif stage == "carry":
		var end: Vector2 = PLACES[job.to]
		var delta := end - at
		pickup = minf(0.45, backstep.length() / (3.8 * job.duration))
		if progress < pickup:
			at += backstep * (1.0 - progress / pickup)
			yaw = lerpf(-1.7, -PI, smoothstep(pickup * 0.55, pickup, progress))
			speed = 3.8
		else:
			motion = "carry"
			yaw = atan2(delta.x, delta.y)
			speed = delta.length() / (job.duration * (1.0 - pickup))
			at = at.lerp(end, (progress - pickup) / (1.0 - pickup))
	elif stage == "work":
		yaw = FACING[station]
		if dough.visible:
			motion = "knead" if progress < 0.4 else ("proof" if progress < 0.67 else "shape")
			beat = sin((job.duration - job.left) * 8.65)
			var rise := smoothstep(0.4, 0.67, progress)
			var stretch := smoothstep(0.67, 1.0, progress)
			var press := 0.0 if motion == "proof" else 0.14 * beat
			dough.scale = Vector3(1.0 + press, 0.85 + 0.46 * rise - 0.47 * stretch - press, 1.0 + stretch * 0.36 + press)
		else:
			motion = "serve"
	baker.position = Vector3(at.x, 0, at.y)
	baker.animate(dt, yaw, speed, motion, progress, beat)
	if crate.visible:
		var hand := baker.transform * Transform3D(Basis.IDENTITY, Vector3(0,1.09 + 0.03 * sin(baker.stride),0.58))
		crate.transform = hand
		crate.position.y -= 0.14 * (1.0 - sin(PI * progress))
	if tray.visible:
		_transfer(job, progress, pickup)


func _transfer(job: Dictionary, progress: float, pickup: float) -> void:
	var cooked: bool = job.action == "shelve"
	tray.mesh = Bakery.tray_mesh(job.recipe, not cooked)
	var hand := Vector3(0, 1.018 + 0.025 * absf(sin(baker.stride)), 0.68)
	var held := baker.transform * Transform3D(Basis.from_scale(Vector3.ONE * 0.807), hand)
	# Trays sitting at a station are wider and level with the work surface.
	var oven := Transform3D(Basis.IDENTITY, OVEN_TRAY)
	var origin := oven if cooked else Transform3D(Basis.IDENTITY, BENCH_TRAY)
	var lift := smoothstep(maxf(0, pickup - 0.07), maxf(0.14, pickup + 0.025), progress)
	tray.transform = origin.interpolate_with(held, lift)
	if not cooked:
		tray.transform = tray.transform.interpolate_with(oven, smoothstep(0.76, 1.0, progress))


func customer_position(id: int) -> Vector3:
	return line[id].global_position if line.has(id) else Vector3(2.45, -0.03, 4.85)


func _customers(queue: Array, dt: float) -> void:
	# Reuse a small pool, leaving room for customers walking away.
	var remaining := line.keys()
	for customer in queue:
		remaining.erase(int(customer.id))
	for id in remaining:
		departing[line[id]] = 0.0
		line.erase(id)
	for person: Person in departing.keys():
		var t: float = departing[person] + dt
		if t >= 0.82:
			person.hide()
			departing.erase(person)
		else:
			departing[person] = t
			person.position += Vector3(-2.65, 0, 0.46) * dt
			person.scale = Vector3.ONE * 0.915 * (1.0 - smoothstep(0.59, 0.83, t))
			person.animate(dt, -1.4, 2.65, "walk")
	for i in queue.size():
		var id := int(queue[i].id)
		var dest := Vector3(QUEUE_X[i], -0.03, 4.85)
		if not line.has(id):
			var guest := guests[(id - 1) % guests.size()]
			departing.erase(guest)
			guest.position = Vector3(5.81, -0.03, 4.85) if dt > 0 and not last_pose.is_empty() else dest
			guest.rotation.y = -PI * 0.5
			guest.scale = Vector3.ONE * 0.915
			guest.show()
			line[id] = guest
		var person: Person = line[id]
		var moving := person.position.distance_squared_to(dest) > 0.001
		person.position = person.position.move_toward(dest, dt * 3.25)
		var yaw := -PI * 0.5 if moving else (-2.9 if i == 0 else -1.72)
		person.animate(dt, yaw, 3.25 if moving else 0.0, "idle")
