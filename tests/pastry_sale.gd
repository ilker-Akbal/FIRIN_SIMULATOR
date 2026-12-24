extends "res://tests/cashier_realtime.gd"
## Record only a manual sale, using the live viewport and normal game time.
const Phase5 = preload("res://tests/phase5_logic.gd")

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

func photo(tag: String):
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://artifacts/screens/050-"+tag+".png")==OK,tag)

func _run():
	game = Game.new()
	game.testing = true
	game.realtime_test = true
	root.add_child(game)
	h = game.hud
	s = game.sim.s
	var initial: Dictionary = Phase5.fixture(false).snapshot()
	initial.profile = "pogaca"
	initial.menu.simit = false
	initial.shelf = {"loaf":6,"simit":0,"pogaca":6}
	initial.player = "shelf"
	check(game.store.path.begins_with("user://integration_test_") and game.sim.restore(initial),"Isolated prep")
	game.save_game()
	game.store.load_game(game.sim)
	s = game.sim.s
	check(game.store.previous_ok and s==initial,"Test save loaded")
	await RenderingServer.frame_post_draw
	video = FileAccess.open(OS.get_environment("TEMP").path_join("firin-050-sale.mjpeg"),FileAccess.WRITE)
	check(video!=null,"Movie output")
	recording_start = Time.get_ticks_usec()
	RenderingServer.frame_post_draw.connect(capture)
	print("Normal speed, automated mouse events, ",game.store.path)
	await create_timer(0.95).timeout
	await click(h.menu_btn.get_global_rect().get_center())
	await create_timer(1.3).timeout
	await press("pogaca")
	check(game.sim.expected_orders()=={"loaf":4,"pogaca":14},"Menu")
	await create_timer(1.9).timeout
	await press("done")
	await create_timer(0.65).timeout
	await station("counter")
	await create_timer(2.0).timeout
	await press("open")
	await create_timer(2.45).timeout
	check(h.order.visible and h.order_icon.kind=="pogaca" and s.queue[0].recipe=="pogaca","Normal customer")
	await photo("customer")
	await click(h.order.get_global_rect().get_center())
	check(h.modal=="counter" and "+11" in h.buttons.sell.text,"Sale caption")
	await create_timer(1.25).timeout
	await photo("sale")
	await create_timer(0.9).timeout
	await press("sell")
	while not s.job.is_empty(): await process_frame
	check(s.cash==311 and s.daily.pogaca==1 and s.daily.cost==5 and s.shelf.pogaca==5 and s.daily.bulk_qty==0 and not game.save_error,"Normal pastry hand-off")
	await create_timer(0.45).timeout
	await photo("sold")
	await create_timer(1.55).timeout
	RenderingServer.frame_post_draw.disconnect(capture)
	video.close()
	print("PASS manual pastry, 300 -> 311, shelf 6 -> 5, COGS 5, taps=",clicks," frames=",frame_index+1," wall=",(Time.get_ticks_usec()-recording_start)/1000000.0)
	quit()
