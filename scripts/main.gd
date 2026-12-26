extends Node

const Sim = preload("res://scripts/sim.gd")
const Saver = preload("res://scripts/save.gd")
const Words = preload("res://scripts/words.gd")
const Pause = preload("res://scripts/pause.gd")
const Chimes = preload("res://scripts/chimes.gd")
const B = preload("res://scripts/balance.gd")
const Bakery = preload("res://scripts/bakery.gd")
const People = preload("res://scripts/people.gd")
const HUD = preload("res://scripts/hud.gd")

var sim = Sim.new()
var store
var w = Words.new()
var pause = Pause.new()
var commerce = preload("res://scripts/commerce.gd").new()
var test_provider
var sounds = Chimes.new()
var bakery = Bakery.new()
var people = People.new()
var hud = HUD.new()
var camera := Camera3D.new()
var autosave := 0.0
var skip_step := true
var testing := false
var realtime_test := false
var active_seconds := 0.0
var loaded := false
var save_error := false
var back_cooldown := 0

func _ready():
	store = Saver.new("integration_test_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()] if testing else "bakery")
	store.load_game(sim)
	w.lang = store.settings.lang
	sounds.enabled = store.settings.sound and not testing
	add_child(sounds)
	_scene()
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.game = self
	layer.add_child(hud)
	get_viewport().size_changed.connect(_resize)
	_resize()
	sim.changed.connect(save_game)
	sim.event.connect(_notice)
	loaded = true
	commerce.start(self,test_provider)
	sync(0)
	if store.status == "" and sim.s.day == 1 and sim.s.tutorial == 0 and not sim.s.skipped and sim.s.phase == "prep":
		hud.show_card("welcome")
	if store.status != "":
		hud.show_message(w.notice(store.status), true)

func _scene():
	var behind := CanvasLayer.new()
	behind.layer = -1
	add_child(behind)
	var sky := ColorRect.new()
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	behind.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://scripts/backdrop.gdshader")
	sky.material = shader
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f2f5ff")
	env.ambient_light_energy = 0.36
	camera.near = 10
	camera.far = 40
	var atmosphere := WorldEnvironment.new()
	atmosphere.environment = env
	add_child(atmosphere)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(camera)
	camera.current = true
	var sunlight := DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-51, -32, 0)
	sunlight.light_color = Color("fff2da")
	sunlight.light_energy = 0.29
	sunlight.shadow_enabled = true
	sunlight.shadow_opacity = 0.72
	sunlight.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sunlight.directional_shadow_max_distance = 40
	sunlight.shadow_normal_bias = 1.0
	sunlight.shadow_bias = 0.12
	add_child(sunlight)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-32,110,0)
	fill.light_energy = 0.11
	fill.light_color = Color("c5e4ff")
	add_child(fill)
	add_child(bakery)
	add_child(people)

var floor_slot := 0.0
var last_tick := 0

func _resize():
	fit_floor(floor_slot)
	hud.layout()
	if loaded: commerce._banner()

func fit_floor(slot: float):
	floor_slot = slot
	var vs := get_viewport().get_visible_rect().size
	var target := Vector3(0,1.46,0.9)
	# Reduce empty corners on wide phones without cropping workstations on tablets.
	var wide := smoothstep(1.4, 2.1, vs.x / vs.y)
	target.y += 0.19 * wide
	camera.look_at_from_position(target + Vector3(6.5 - 2.5 * wide,13.0 - 2.2 * wide,19.5),target,Vector3.UP)
	camera.size = maxf(11.5 - 1.55 * wide, 16.2*vs.y/vs.x)
	var available := maxf(vs.y*0.6,vs.y-slot)
	camera.size *= vs.y / available
	camera.v_offset = -slot * camera.size / (2.0 * vs.y)

func _process(delta: float):
	var now := Time.get_ticks_usec()
	var elapsed := delta if testing or not last_tick else (now-last_tick)/1000000.0
	last_tick = now
	if pause.active() or skip_step or (testing and not realtime_test): elapsed = 0.0
	var real_dt := minf(elapsed,0.25)
	skip_step = false
	# Frame stalls cannot extend a paid boost. Keep the simulation's catch-up cap.
	var metered: bool = commerce.bridge != null
	var boosted: bool = sim.speed == 2 and metered
	var dt: float = minf(sim.scaled_time(elapsed,metered)-elapsed,real_dt) + real_dt
	if boosted and sim.speed == 1:
		save_game()
		hud.show_message(w.t("2× süren bitti. Hız 1× oldu.","2× time ran out. Back to 1×."))
	if dt > 0:
		if testing: active_seconds += dt
		sim.step(dt)
		if boosted or sim.s.phase == "open" or not sim.s.job.is_empty() or not sim.s.oven.is_empty():
			autosave += real_dt
			if autosave > 5.0:
				save_game()
	sync(dt,real_dt)

func sync(dt: float, real_dt: float = dt):
	bakery.sync(sim.s,hud.look_preview)
	people.sync(sim.s,dt)
	hud.sync(real_dt)

func _notice(code: String):
	var message: String = w.notice(code)
	match code:
		"sale":
			sounds.play("sale")
			message = w.t("Satıldı", "Sold") + "   +" + str(hud.last_price)
		"baked": sounds.play("baked")
		"delivered","order_delivered","order_completed": sounds.play("sale")
		"memory_earned","book_stamp": sounds.play("unlock")
		"paid","unlocked","upgraded","cashier_unlocked","oven_upgraded": sounds.play("unlock")
		"bought","dough_ready","shelved": sounds.play("ok")
	if not message.is_empty():
		hud.show_message(message)

func save_game():
	if not loaded or store.blocked:
		return
	autosave = 0
	save_error = not store.save(sim)
	if save_error:
		hud.show_message(w.notice("save_error"), true)

func _unhandled_input(event: InputEvent):
	if event.is_action_pressed("ui_cancel"):
		_back_request()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		hud.tap_world(event.position)

func _back_request():
	# On Android a single gesture can arrive as both ui_cancel and WM_GO_BACK.
	if OS.has_feature("android"):
		if Time.get_ticks_msec() < back_cooldown: return
		back_cooldown = Time.get_ticks_msec()+300
	hud.back()

func _notification(what):
	if not loaded:
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			pause.background = true
			commerce.lifecycle(true)
			save_game()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			# Multiple independent render tests can run in desktop windows side by side.
			if testing and realtime_test and not OS.has_feature("mobile"): return
			pause.unfocused = true
			commerce.lifecycle(true)
			save_game()
		NOTIFICATION_APPLICATION_RESUMED:
			pause.background = false
			if not pause.unfocused: commerce.lifecycle(false)
			skip_step = true
		NOTIFICATION_APPLICATION_FOCUS_IN:
			pause.unfocused = false
			if not pause.background: commerce.lifecycle(false)
			skip_step = true
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_back_request()
		NOTIFICATION_WM_CLOSE_REQUEST:
			save_game()

func _exit_tree():
	if loaded and not testing:
		save_game()
	loaded = false
	commerce.shutdown()
