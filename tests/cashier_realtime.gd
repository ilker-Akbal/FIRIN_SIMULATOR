extends "res://tests/mixed_realtime.gd"
## Real clock, viewport inputs only after loading an isolated prep save.
var video: FileAccess
var recording_start := 0
var frame_index := -1
var jpeg: PackedByteArray
var simultaneous := false

func click(point: Vector2):
	clicks += 1
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		e.position = point
		e.global_position = point
		e.pressed = down
		root.push_input(e,true)
	for frame in 5: await process_frame

func capture():
	var index := floori((Time.get_ticks_usec()-recording_start)/50000.0)
	if index == frame_index: return
	if index >= 370:
		RenderingServer.frame_post_draw.disconnect(capture)
		video.close()
		mark("Video frames: %d" % (frame_index+1))
		return
	var img := root.get_texture().get_image()
	if not simultaneous and s.job.get("action") == "prepare" and s.job.stage=="work" and not s.service.is_empty() and s.service.left < 1.45:
		simultaneous = true
		check(img.save_png("res://artifacts/screens/020-action.png")==OK,"Action screenshot")
		mark("Baker working during sale")
	if frame_index == -1: frame_index = index-1
	while frame_index+1 < index:
		video.store_buffer(jpeg)
		frame_index += 1
	jpeg = img.save_jpg_to_buffer(0.94)
	video.store_buffer(jpeg)
	frame_index = index

func wait_for_sales(count: int):
	while s.phase=="open" and s.daily.loaf+s.daily.simit<count:
		await process_frame
	check(s.daily.loaf+s.daily.simit==count,"Expected %d sales" % count)
	mark("Automatic sale %d" % count)

func _run():
	game = Game.new()
	game.testing = true
	game.realtime_test = true
	root.add_child(game)
	h = game.hud
	s = game.sim.s
	check(game.store.path.begins_with("user://integration_test_") and not FileAccess.file_exists(game.store.path),"Test isolation")
	var fixture: Dictionary = game.sim.snapshot()
	fixture.day = 6
	fixture.cash = 208
	fixture.stock = {"flour":0,"yeast":0,"sesame":0}
	fixture.sold = {"loaf":42,"simit":18}
	fixture.unlocked = true
	fixture.menu.simit = true
	fixture.tutorial = 5
	fixture.profile = "balanced"
	fixture.cashier_seen = true
	fixture.profile_seen = true
	check(game.sim.restore(fixture),"Initial prep")
	game.save_game()
	game.store.load_game(game.sim)
	s = game.sim.s
	check(game.store.previous_ok and s == fixture and not s.upgraded,"Initial reload")
	await RenderingServer.frame_post_draw
	mark("Day 6 balanced from empty store, shelf, oven and table. " + game.store.path)
	await start_tray("loaf")
	await job("oven","bake")
	await start_tray("simit")
	await display_tray("loaf")
	await job("oven","bake")
	await display_tray("simit")
	await station("counter")
	await press("cashier")
	actions += 1
	check(s.cash==166 and s.cashier and s.daily.wages==0 and game.sim.estimated_profit()==51,"Selection")
	video = FileAccess.open(OS.get_environment("TEMP").path_join("firin-020-cashier.mjpeg"),FileAccess.WRITE)
	check(video != null,"Movie output")
	recording_start = Time.get_ticks_usec()
	RenderingServer.frame_post_draw.connect(capture)
	await press("open")
	actions += 1
	check(s.phase=="open" and s.cash==148 and s.daily.wages==18,"Opening charge")
	mark("Open")
	await start_tray("loaf")
	await job("oven","bake")
	await start_tray("simit")
	await wait_for_sales(6)
	await display_tray("loaf")
	await job("oven","bake")
	await wait_for_sales(12)
	await display_tray("simit")
	await wait_for_sales(18)
	check(simultaneous and h.modal=="report" and s.arrived==18 and s.daily.loaf==9 and s.daily.simit==9,"Demand and production")
	check(produced=={"loaf":2,"simit":2} and s.shelf=={"loaf":3,"simit":3},"Balance")
	check(s.cash==238 and s.daily.revenue==144 and s.daily.purchases==84 and game.sim.paid_expense()==12,"Cash")
	check(s.daily.wages==18 and s.daily.cost==63 and game.sim.profit()==51 and s.daily.purchases-s.daily.cost==21,"Operating profit and closing stock")
	mark("Close | ledger %s profit=%d shift=%.2fs taps to report=%d" % [s.daily,game.sim.profit(),Game.B.SHIFT-s.left,clicks])
	for frame in 8: await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://artifacts/screens/020-report.png")==OK,"Closing screenshot")
	await press("next")
	actions += 1
	check(s.day==7 and s.profile=="loaf" and not s.cashier and s.phase=="prep" and s.shelf=={"loaf":3,"simit":3},"Carryover")
	var saved = Game.Sim.new()
	game.store.load_game(saved)
	check(saved.s == s and game.store.previous_ok,"Next day on disk")
	mark("Day 7 confirmed from disk | panels=%d actions=%d incl next, recipe choices=%d taps=%d" % [panels,actions,choices,clicks])
	print("PASS 0.2.0 real time")
	quit()
