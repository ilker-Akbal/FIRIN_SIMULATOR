extends "res://tests/cashier_realtime.gd"
## Normal-speed viewport capture. No simulated steps during the clip.
const Logic = preload("res://tests/phase4_logic.gd")

func capture():
	var index := floori((Time.get_ticks_usec()-recording_start)/50000.0)
	if index==frame_index: return
	if frame_index>=0:
		while frame_index+1 < index:
			video.store_buffer(jpeg)
			frame_index += 1
	jpeg = root.get_texture().get_image().save_jpg_to_buffer(0.94)
	video.store_buffer(jpeg)
	frame_index = index

func _run():
	game = Game.new()
	game.testing = true
	game.realtime_test = true
	root.add_child(game)
	h = game.hud
	s = game.sim.s
	check(game.store.path.begins_with("user://integration_test_") and not FileAccess.file_exists(game.store.path),"Isolated save")
	var initial: Dictionary = Logic.fixture().snapshot()
	initial.bench = {"recipe":"loaf","left":0.0,"rescue":false}
	initial.shelf = {"loaf":3,"simit":3,"pogaca":0}
	initial.player = "bench"
	initial.stock = Game.B.INITIAL_STOCK.duplicate()
	check(game.sim.restore(initial),"Ready dough save")
	game.save_game()
	game.store.load_game(game.sim)
	s = game.sim.s
	check(s==initial and game.store.previous_ok,"Test file reload")
	await RenderingServer.frame_post_draw
	video = FileAccess.open(OS.get_environment("TEMP").path_join("firin-040-oven.mjpeg"),FileAccess.WRITE)
	check(video!=null,"Movie output")
	recording_start = Time.get_ticks_usec()
	RenderingServer.frame_post_draw.connect(capture)
	mark("Normal speed. Ready loaf tray, standard preview 24 s. "+game.store.path)
	await create_timer(0.9).timeout
	await station("oven")
	await create_timer(1.3).timeout
	await press("oven_info")
	await create_timer(2.1).timeout
	await press("upgrade_oven")
	check(s.oven_upgraded and s.cash==260 and game.bakery.oven_trim.visible and s.oven.is_empty(),"One purchase")
	mark("Upgraded. Dough still on bench")
	await create_timer(1.45).timeout
	await station("oven")
	await create_timer(1.35).timeout
	await press("bake")
	while not s.job.is_empty(): await process_frame
	var total: float = h.oven_bar.max_value
	var loaded_at: float = game.active_seconds-(total-s.oven.left)
	check(total==18 and s.oven.recipe=="loaf","Improved 18 s timer")
	mark("Baking started, active origin %.4f" % loaded_at)
	# Knead a second tray while the first bakes. The oven label remains visible.
	await create_timer(1.3).timeout
	await station("bench")
	await create_timer(1.25).timeout
	await press("prepare")
	while s.oven.left>0.0: await process_frame
	var elapsed: float = game.active_seconds-loaded_at
	check(elapsed>=17.9999 and elapsed<18.25 and not h.oven_bar.visible,"Bake completed on time")
	check(s.daily.investment==240 and s.cash==260 and not game.save_error and s.left==240,"Preparation only")
	mark("Ready after %.4f active seconds. Standard duration %.0f s." % [elapsed,Game.B.bake_time("loaf",false)])
	await create_timer(1.65).timeout
	RenderingServer.frame_post_draw.disconnect(capture)
	video.close()
	print("PASS short oven run, 20 fps, frames=",frame_index+1," wall seconds=",(Time.get_ticks_usec()-recording_start)/1000000.0," taps=",clicks)
	quit()
