extends "res://tests/pastry_sale.gd"
## Only the isolated starting state is seeded. All actions in the clip are mouse inputs.
func photo(tag: String):
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://artifacts/screens/060-"+tag+".png")==OK,tag)

func stamp():
	print("wall=%.3f speed=%dx shift=%.3f bake=%.3f total=%.0f card=%s" % [
		(Time.get_ticks_usec()-recording_start)/1e6,game.sim.speed,s.left,s.oven.left,h.oven_bar.max_value,h.modal])

func _run():
	game = Game.new()
	game.testing = true
	game.realtime_test = true
	root.add_child(game)
	h = game.hud
	s = game.sim.s
	var initial: Dictionary = Phase5.fixture().snapshot()
	initial.shelf = {"loaf":6,"simit":6,"pogaca":0}
	initial.oven = {"recipe":"loaf","left":18.0,"rescue":false}
	initial.cashier = true
	check(game.store.path.begins_with("user://integration_test_") and game.sim.restore(initial),"Isolated prep")
	game.save_game()
	game.store.load_game(game.sim)
	s = game.sim.s
	check(game.store.previous_ok and s==initial and game.sim.speed==1,"Loaded at 1x")
	await RenderingServer.frame_post_draw
	video = FileAccess.open(OS.get_environment("TEMP").path_join("firin-060-speed.mjpeg"),FileAccess.WRITE)
	check(video!=null,"Video output")
	recording_start = Time.get_ticks_usec()
	RenderingServer.frame_post_draw.connect(capture)
	print("Live game clock, automated mouse events, ",game.store.path)
	await create_timer(0.8).timeout
	await station("counter")
	await create_timer(1.4).timeout
	await press("open")
	await create_timer(1.5).timeout
	await photo("1x")
	stamp()
	await create_timer(1.5).timeout
	await click(h.speed_btn.get_global_rect().get_center())
	check(game.sim.speed==2,"2x")
	stamp()
	while s.oven.left>11.8: await process_frame
	await photo("2x")
	stamp()
	while s.oven.left>10.0: await process_frame
	await station("oven")
	var held: Dictionary = game.sim.snapshot()
	stamp()
	await create_timer(1.9).timeout
	check(game.sim.s==held and h.buttons.done.text=="Oyuna dön","No panel time")
	stamp()
	await press("done")
	while s.oven.left>4.0: await process_frame
	await click(h.speed_btn.get_global_rect().get_center())
	check(game.sim.speed==1,"1x")
	stamp()
	while s.oven.left>0: await process_frame
	stamp()
	check(s.oven.recipe=="loaf" and s.job.is_empty() and not game.save_error,"Ready without automatic transfer")
	await create_timer(1.1).timeout
	RenderingServer.frame_post_draw.disconnect(capture)
	video.close()
	print("PASS switch, hold and resume, 20 fps, frames=",frame_index+1," wall=",(Time.get_ticks_usec()-recording_start)/1e6)
	quit()
