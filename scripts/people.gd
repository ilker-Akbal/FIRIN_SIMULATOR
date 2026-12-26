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
const CASHIER_SPOT := Vector3(1.97, 0, 1.65)
const ASSISTANT_SPOT := Vector3(0.48, 0, -1.40)
const PICKUP := Vector3(-1.00, 0, -1.17)
const DROP := Vector3(-0.69, 0, 1.28)
const MIN_SPACING := 1.08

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
var raised_shelf := false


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
	assistant.build(Person.ASSISTANT)
	assistant.position = ASSISTANT_SPOT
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
	# Shallow slatted box with two tied ingredient sacks. Model.ball uses
	# radii, so each bag must fit inside half the crate's width.
	m.shape("box", Vector3.ZERO, Vector3(0.81, 0.24, 0.47), "9f4727")
	for side in [-1.0, 1.0]:
		m.shape("box", Vector3(side * 0.40, 0, 0), Vector3(0.068, 0.28, 0.52), "be6232")
		for y in [-0.069, 0.073]:
			m.shape("box", Vector3(0, y, side * 0.25), Vector3(0.86, 0.115, 0.049), "ffaf53")
		m.ball(Vector3(side * 0.18, 0.215, 0), Vector3(0.178, 0.16, 0.188), "fff1ce" if side < 0 else "ffda80")
		m.shape("tube", Vector3(side * 0.18, 0.343, 0), Vector3(0.08, 0.079, 0.074), "19756d")
		m.ball(Vector3(side * 0.18, 0.39, 0), Vector3(0.104, 0.048, 0.078), "fff1ce")
		m.shape("box", Vector3(side * 0.34, 0, 0.28), Vector3(0.07, 0.275, 0.036), "bf512a")
	m.ball(Vector3(0, 0, 0.282), Vector3(0.13, 0.114, 0.022), Person.TEAL)
	m.ball(Vector3(0, 0, 0.303), Vector3(0.032, 0.079, 0.012), Person.WHITE, Vector3(0,0,-0.5))
	return m.attach(self)


func _assistant_pose(s: Dictionary, dt: float) -> void:
	var on_shift: bool = s.get("assistant", false) and s.phase == "open"
	if on_shift and not assistant.visible:
		assistant.position = ASSISTANT_SPOT
	assistant.visible = on_shift
	second_tray.visible = assistant.visible and s.get("transfer",0.0) > 0
	if not assistant.visible: return
	var progress := 1.0 - float(s.get("transfer", 0.0)) / Balance.shelf_time(s)
	if second_tray.visible:
		var approach := smoothstep(0, 0.25, progress)
		var pickup := smoothstep(0.23, 0.33, progress)
		var turn := smoothstep(0.32, 0.49, progress)
		var walk := smoothstep(0.36, 0.91, progress)
		var place := smoothstep(0.87, 1.0, progress)
		var drop := DROP if raised_shelf else DROP + Vector3(0, 0, 0.28)
		assistant.position = ASSISTANT_SPOT.lerp(PICKUP, approach).lerp(drop, walk)
		# Face the oven before lifting. Turn via the clear side of the aisle,
		# away from the baker's bench. Stop stepping while placing the tray.
		var yaw := lerpf(-1.5, -2.78, approach) if progress < 0.32 else lerpf(3.50, 0.12, turn)
		var speed := 2.45 if progress < 0.25 or (progress > 0.36 and progress < 0.91) else 0.0
		assistant.animate(dt, yaw, speed, "carry" if pickup > 0 else "idle", progress)
		second_tray.mesh = Bakery.tray_mesh(s.oven.recipe, false)
		var lift := 1.073 + 0.022 * absf(sin(assistant.stride))
		if raised_shelf:
			lift += Bakery.RACK_STEP * smoothstep(0.72, 0.94, progress)
		var held := assistant.transform * Transform3D(Basis.from_scale(Vector3.ONE * 0.77), Vector3(0,lift,0.66 + 0.19 * place))
		second_tray.transform = Transform3D(Basis(Vector3.UP, PI), OVEN_TRAY).interpolate_with(held, pickup)
		assistant.grip(second_tray, 0.58, -0.116, -0.20, smoothstep(0.25,0.34,progress))
	else:
		var dest := Vector3(-0.66,0,-1.32) if assistant.position.z > -1.32 else ASSISTANT_SPOT
		var delta := dest - assistant.position
		var returning := not delta.is_zero_approx()
		assistant.position = assistant.position.move_toward(dest, dt * 2.6)
		assistant.animate(dt, atan2(delta.x,delta.z) if returning else -0.2, 2.6 if returning else 0.0, "idle")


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
	raised_shelf = s.upgraded
	_assistant_pose(s, dt)
	if staffed and not cashier.visible:
		cashier.position = CASHIER_SPOT
		if not last_pose.is_empty() and baker.position.distance_to(CASHIER_SPOT) < MIN_SPACING:
			cashier.position.x = 3.62
	cashier.visible = staffed
	parcel.visible = staffed and not service.is_empty()
	if staffed:
		_cashier_pose(service, dt, Balance.checkout_time(s,true))
	_baker_pose(s.player, s.job, dt, s.get("assistant",false))
	_customers(s.queue, dt)
	last_pose = pose


func _cashier_pose(service: Dictionary, dt: float, duration: float) -> void:
	# The gesture follows the very same countdown on load and after pausing.
	# This decorative parcel represents no additional inventory.
	if not cashier.position.is_equal_approx(CASHIER_SPOT):
		cashier.position = cashier.position.move_toward(CASHIER_SPOT, dt * 2.1)
		cashier.animate(dt, -PI / 2, 2.1, "walk")
		parcel.hide()
		return
	if service.is_empty():
		cashier.animate(dt, 0.17, 0, "idle")
		return
	var t := clampf(1.0 - service.left / duration, 0, 1)
	cashier.animate(dt, 0.09, 0, "checkout", t)
	var slide := smoothstep(0.49, 0.95, t)
	parcel.position = Vector3(1.99, 1.079, 2.47 + slide * 0.53)
	parcel.scale = Vector3(1.15, 0.91, 1.1) * maxf(0.001, smoothstep(0.06, 0.26, t))
	parcel.rotation.y = 0.17 * (1.0 - slide)
	cashier.grip(parcel, 0.286, 0.151, -0.14, smoothstep(0.10,0.27,t) * (1 - smoothstep(0.60,0.82,t)))


# Both workers use the same narrow aisle. Slide the baker around the
# assistant, preserving the target station and the original simulation clock.
func _clear_aisle(at: Vector2, dt: float) -> Vector2:
	var pos := Vector2(baker.position.x,baker.position.z)
	var goal := at
	if not last_pose.is_empty():
		at = pos.move_toward(at, 4.8 * dt)
	if not assistant.visible: return at
	var obstacle := Vector2(assistant.position.x,assistant.position.z)
	var offset := at - obstacle
	if second_tray.visible:
		var edge := Vector2(second_tray.position.x, second_tray.position.z)
		var nearest := Geometry2D.get_closest_point_to_segment(at, obstacle, edge)
		if at.distance_to(nearest) < 0.94:
			at = nearest + (at - nearest).normalized() * 0.94
			offset = at - obstacle
	if offset.length_squared() >= MIN_SPACING * MIN_SPACING: return at
	if offset.is_zero_approx(): offset = Vector2.RIGHT
	# When crossing lanes, pass behind the moving worker instead of
	# sliding along in front and getting pinned at the display or oven.
	var target := goal - obstacle
	if target.x * offset.x < 0 and absf(target.x) > 0.60 and absf(target.y) < 1.1:
		var side := -1.0 if second_tray.visible else 1.0
		offset = offset.rotated(side * signf(offset.x) * minf(3.4 * dt,0.32))
	at = obstacle + offset.normalized() * MIN_SPACING
	# The bench, oven and raised display bound this side of the aisle.
	var limit := clampf(at.y,-1.39,1.34)
	if limit != at.y:
		at.y = limit
		var side := -1.0 if offset.x < 0 else 1.0
		at.x = obstacle.x + side * sqrt(maxf(0.0,MIN_SPACING * MIN_SPACING - pow(limit-obstacle.y,2)))
	return at


func _baker_pose(station: String, job: Dictionary, dt: float, has_assistant: bool) -> void:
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
		if station == "oven" and has_assistant:
			offset = Vector2(0.25,-0.10) - at
		backstep = offset if last_pose.is_empty() else backstep.move_toward(offset, 2.6 * dt)
		at += backstep
		if previous != backstep and dt > 0.0:
			speed = 2.6
			if station == "oven":
				yaw = 1.31
	elif stage == "work":
		backstep = backstep.move_toward(Vector2.ZERO, 3.1 * dt)
		at += backstep
		speed = 3.1 if not backstep.is_zero_approx() else 0.0
	# Finish the last stride if a sidestep held up the delivery animation.
	var delivering := crate.visible and station == "bench" and stage in ["","work"] and baker.position.distance_to(Vector3(at.x,0,at.y)) > 0.24
	crate.visible = delivering or (stage in ["work","carry"] and job.action == "buy")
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
			if crate.visible:
				# Step around the oven apron and meet the bench square-on.
				at.y += 0.36 * sin(PI * progress)
				yaw = lerpf(yaw, -PI/2, smoothstep(0.55,1.0,progress))
			elif job.action == "shelve":
				# Pick up facing the oven, then swing out into the open aisle.
				yaw = lerpf(PI, yaw, smoothstep(pickup + 0.055, pickup + 0.31, progress))
				if raised_shelf: at.y = minf(at.y,1.32)
			else:
				yaw = lerp_angle(-PI / 2, yaw, smoothstep(0.12,0.48,progress))
				yaw = lerp_angle(yaw, PI, smoothstep(0.61,0.94,progress))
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
	if station == "shelf" and raised_shelf: at.y = minf(at.y,1.32)
	var planned := at
	at = _clear_aisle(at,dt)
	if not at.is_equal_approx(planned) and dt > 0 and not last_pose.is_empty():
		var step := at - Vector2(baker.position.x,baker.position.z)
		speed = step.length()/dt
		if speed > 0.3 and (stage != "work" or at.distance_to(planned) > 0.20):
			yaw = atan2(step.x, step.y)
			if stage == "work":
				motion = "walk"
				dough.hide()
	if delivering: motion = "carry"
	baker.position = Vector3(at.x, 0, at.y)
	baker.animate(dt, yaw, speed, motion, progress, beat)
	if crate.visible:
		var collecting := stage == "work" and not delivering
		var collect := smoothstep(0.55,0.93,progress) if collecting else 1.0
		var hold := Vector3(0,1.077 + 0.025 * absf(sin(baker.stride)),0.683)
		var held := baker.transform * Transform3D(Basis.IDENTITY, hold)
		crate.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(3.42,1.22,-2.24)).interpolate_with(held, collect)
		if collecting:
			crate.scale = Vector3.ONE * maxf(0.001, smoothstep(0.27,0.57,progress))
		baker.grip(crate,0.45,-0.048,-0.13,smoothstep(0.42,0.65,progress) if collecting else 1.0)
	if tray.visible:
		_transfer(job, progress, pickup)


func _transfer(job: Dictionary, progress: float, pickup: float) -> void:
	var cooked: bool = job.action == "shelve"
	tray.mesh = Bakery.tray_mesh(job.recipe, not cooked)
	var hand := Vector3(0, 1.09 + 0.025 * absf(sin(baker.stride)), 0.68)
	if cooked:
		if raised_shelf: hand.y += Bakery.RACK_STEP * smoothstep(0.68,0.90,progress)
		hand.z += 0.15 * smoothstep(0.87,1.0,progress)
	var held := baker.transform * Transform3D(Basis.from_scale(Vector3.ONE * 0.807), hand)
	# Trays sitting at a station are wider and level with the work surface.
	var oven := Transform3D(Basis(Vector3.UP, PI), OVEN_TRAY)
	var origin := oven if cooked else Transform3D(Basis.IDENTITY, BENCH_TRAY)
	var lift := smoothstep(maxf(0, pickup - 0.07), maxf(0.14, pickup + 0.025), progress)
	tray.transform = origin.interpolate_with(held, lift)
	if not cooked:
		tray.transform = tray.transform.interpolate_with(oven, smoothstep(0.76, 1.0, progress))
	baker.grip(tray,0.58,-0.116,-0.20, lift * (1.0 if cooked else 1 - smoothstep(0.76,0.91,progress)))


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
