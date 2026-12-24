extends SceneTree
## Normal-speed rendered playthrough B. All play after the fixture is driven
## by mouse events on the viewport. The game owns its clock and save writes.

const Game = preload("res://scripts/main.gd")
const CAPTURE := "res://artifacts/screens/011-mixed.png"
var game
var h
var s: Dictionary
var started: int
var clicks := 0
var panels := 0
var actions := 0
var choices := 0
var produced := {"loaf": 0, "simit": 0}
var oven_wait := 0.0
var arrival_wait := 0.0
var longest_arrival := 0.0

func _initialize():
	started = Time.get_ticks_usec()
	call_deferred("_run")

func mark(label: String):
	print("wall=%.3fs active=%.3fs shelf=%d+%d sold=%d+%d cash=%d | %s" % [
		(Time.get_ticks_usec() - started) / 1000000.0, game.active_seconds,
		s.shelf.loaf, s.shelf.simit, s.daily.loaf, s.daily.simit, s.cash, label])

func check(ok: bool, message: String):
	if not ok:
		mark("FAIL " + message)
		push_error(message)
		quit(1)

func click(point: Vector2):
	if clicks == 0:
		mark("First mouse input")
	clicks += 1
	for pressed in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.position = point
		mouse.global_position = point
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		mouse.pressed = pressed
		root.push_input(mouse, true)
		await process_frame
	for i in 4:
		await process_frame

func station(id: String):
	while Time.get_ticks_msec() < h.blocked_until:
		await process_frame
	await click(h.pins[id].pin.get_global_rect().get_center())
	check(h.modal == id, "Expected station %s, opened %s" % [id, h.modal])
	panels += 1

func press(id: String):
	check(h.buttons.has(id), "Missing button " + id)
	var button: Button = h.buttons[id]
	check(button.is_visible_in_tree() and not button.disabled, "Unavailable " + id)
	check(h.area.encloses(button.get_global_rect()), "Clipped button " + id)
	await click(button.get_global_rect().get_center())

func job(id: String, action: String, recipe := ""):
	await station(id)
	if recipe != "" and h.recipe != recipe:
		choices += 1
		await press(recipe)
		check(h.recipe == recipe, "Wrong recipe selection")
	if action == "open":
		check(s.arrived == 0 and s.queue.is_empty(), "Preview spawned customers")
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		check(image.save_png(CAPTURE) == OK, "Could not save mixed menu")
		mark("Mixed menu " + str(image.get_size()))
	if action == "prepare":
		mark("Begin tray %d %s" % [produced.loaf + produced.simit + 1, recipe])
		produced[recipe] += 1
	await press(action)
	actions += 1
	check(h.modal.is_empty(), "Card stayed open after " + action)
	check(not s.job.is_empty() or action == "open", "No job for " + action)
	var begin: float = game.active_seconds
	while not s.job.is_empty():
		await process_frame
	mark("%s %s (busy %.2fs)" % [action, recipe, game.active_seconds - begin])
	check(not game.save_error and game.sim.capacity() == 12, "Unexpected save error or upgrade")

func start_tray(recipe: String):
	await job("store", "buy", recipe)
	await job("bench", "prepare", recipe)

func display_tray(recipe: String):
	var begin: float = game.active_seconds
	while s.oven.left > 0:
		await process_frame
	var waiting: float = game.active_seconds - begin
	if waiting > 0:
		mark("Waiting on oven %.2fs" % waiting)
		oven_wait += waiting
	check(s.oven.recipe == recipe, "Wrong oven tray")
	var before: int = s.shelf[recipe]
	await job("shelf", "shelve")
	check(s.shelf[recipe] == before + 6, "Tray transfer failed")

func serve_until(count: int):
	while s.daily.loaf + s.daily.simit < count:
		var begin: float = game.active_seconds
		while s.queue.is_empty() and s.phase == "open":
			await process_frame
		var waiting: float = game.active_seconds - begin
		if waiting > 0:
			mark("Waiting for next customer %.2fs" % waiting)
			arrival_wait += waiting
			longest_arrival = maxf(longest_arrival, waiting)
		check(not s.queue.is_empty(), "Closed before target sale")
		var recipe: String = s.queue[0].recipe
		var before: int = s.shelf[recipe]
		await job("counter", "sell")
		check(s.shelf[recipe] == before - 1, "Unexpected sale quantity")

func _run():
	game = Game.new()
	game.testing = true
	game.realtime_test = true
	root.add_child(game)
	h = game.hud
	s = game.sim.s
	if not game.store.path.begins_with("user://integration_test_") or FileAccess.file_exists(game.store.path):
		push_error("Unused test store required")
		quit(1)
		return
	var fixture: Dictionary = game.sim.snapshot()
	fixture.day = 3
	fixture.cash = 208
	fixture.stock = {"flour": 0, "yeast": 0, "sesame": 0}
	fixture.sold.loaf = 24
	fixture.unlocked = true
	fixture.menu.simit = true
	fixture.tutorial = 5
	check(game.sim.restore(fixture), "Invalid mixed menu fixture")
	game.save_game()
	game.store.load_game(game.sim)
	s = game.sim.s
	check(game.store.previous_ok and s == fixture and not s.upgraded, "Fixture save or load failed")
	print("B: rendered viewport input, day 3 prep, flour/yeast/sesame=0, 24 prior loaves sold, both recipes enabled, 12-slot shelf, test store ", game.store.path)
	await RenderingServer.frame_post_draw
	check(h.ready_ui and not game.pause.active(), "First screen inactive")
	mark("First interactive screen, engine uptime %.3fs" % (Time.get_ticks_usec() / 1000000.0))
	await start_tray("loaf")
	await job("oven", "bake")
	await start_tray("simit")
	await display_tray("loaf")
	await job("oven", "bake")
	await display_tray("simit")
	check(s.shelf == {"loaf": 6, "simit": 6}, "Starting shelf")
	await job("counter", "open")
	await serve_until(1)
	await start_tray("loaf")
	await job("oven", "bake")
	await serve_until(2)
	await start_tray("simit")
	await serve_until(6)
	await display_tray("loaf")
	await job("oven", "bake")
	await serve_until(12)
	await display_tray("simit")
	await serve_until(18)
	check(s.phase == "report" and h.modal == "report", "Report missing")
	check(s.arrived == 18 and s.daily.loaf == 9 and s.daily.simit == 9, "Demand mismatch")
	check(produced == {"loaf": 2, "simit": 2} and s.shelf == {"loaf": 3, "simit": 3}, "Production mismatch")
	check(s.cash == 256 and s.daily.revenue == 144 and s.daily.purchases == 84, "Cash mismatch")
	check(s.daily.cost == 63 and game.sim.profit() == 69, "Cost or profit mismatch")
	mark("Close | ledger %s profit=%d shift=%.2fs" % [s.daily, game.sim.profit(), Game.B.SHIFT - s.left])
	await press("next")
	actions += 1
	check(s.day == 4 and s.phase == "prep" and s.shelf == {"loaf": 3, "simit": 3}, "Stock did not carry")
	var saved = Game.Sim.new()
	game.store.load_game(saved)
	check(saved.s == s and game.store.previous_ok, "Day 4 disk snapshot")
	mark("Day 4 confirmed from disk | panels=%d (+1 auto report), actions=%d incl next, recipe choices=%d clicks=%d" % [panels, actions, choices, clicks])
	print("Oven-only wait %.2fs | arrival waits %.2fs, max %.2fs" % [oven_wait, arrival_wait, longest_arrival])
	for ext in ["", ".bak", ".tmp", ".writing"]:
		var file: String = game.store.path + ext
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("PASS mixed menu real time")
	quit()
