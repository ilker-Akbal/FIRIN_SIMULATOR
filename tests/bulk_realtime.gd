extends "res://tests/cashier_realtime.gd"
## One complete day on the game's regular clock. State is seeded before play only.
const OUT := "res://artifacts/screens/030-"
var together := false

func photo(tag: String):
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OUT+tag+".png")==OK,tag)

func capture():
	var index := floori((Time.get_ticks_usec()-recording_start)/50000.0)
	if index == frame_index: return
	if index >= 360:
		RenderingServer.frame_post_draw.disconnect(capture)
		video.close()
		mark("Video frames: %d" % (frame_index+1))
		return
	if frame_index < 0: frame_index = index-1
	while frame_index+1 < index:
		video.store_buffer(jpeg)
		frame_index += 1
	jpeg = root.get_texture().get_image().save_jpg_to_buffer(0.94)
	video.store_buffer(jpeg)
	frame_index = index

func _watch_baker():
	if not s.service.is_empty() and s.job.get("action")=="prepare" and s.job.recipe=="pogaca" and s.job.stage=="work":
		together = true

func stock_and_deliver():
	# First six sales make space for a full tray. Capture the next normal sale.
	await wait_for_sales(6)
	while s.oven.left>0.0 or s.left>174.0: await process_frame
	video = FileAccess.open(OS.get_environment("TEMP").path_join("firin-030-cafe.mjpeg"),FileAccess.WRITE)
	check(video != null,"Movie output")
	recording_start = Time.get_ticks_usec()
	RenderingServer.frame_post_draw.connect(capture)
	await create_timer(0.65).timeout
	await station("shelf")
	await create_timer(1.15).timeout
	await press("shelve")
	actions += 1
	while not s.job.is_empty(): await process_frame
	check(s.shelf.pogaca==6 and game.sim.shelf_count()==12,"Pastry row")
	while s.service.is_empty() and s.phase=="open": await process_frame
	while not s.service.is_empty() and s.service.left>1.25: await process_frame
	check(not s.service.is_empty(),"Next service in progress")
	await photo("shelf")
	await station("counter")
	mark("Tray on shelf, serving %s" % s.service)
	var original: Dictionary = game.sim.snapshot()
	await create_timer(1.6).timeout
	await press("bulk")
	panels += 1
	await create_timer(2.7).timeout
	check(game.sim.s==original,"Checkout and bulk panels pause the same normal service")
	await photo("delivery")
	await press("deliver_bulk")
	actions += 1
	check(s.service.id==original.service.id and s.queue==original.queue and s.sold==original.sold,"Service preserved")
	check(s.cash==original.cash+66 and s.shelf.pogaca==0 and s.daily.bulk_qty==6 and s.daily.bulk_cost==30,"Delivery once")
	mark("Bulk delivered during normal service %s" % s.service)
	await wait_for_sales(7)
	check(s.cash==original.cash+73,"Cashier completes the original order")
	while video.is_open(): await process_frame

func _run():
	game = Game.new()
	game.testing = true
	game.realtime_test = true
	root.add_child(game)
	h = game.hud
	s = game.sim.s
	check(game.store.path.begins_with("user://integration_test_") and not FileAccess.file_exists(game.store.path),"Isolated test storage")
	var fixture: Dictionary = game.sim.snapshot()
	fixture.day = 7
	fixture.cash = 208
	fixture.stock = {"flour":0,"yeast":0,"sesame":0,"butter":0}
	fixture.sold = {"loaf":60,"simit":30}
	fixture.unlocked = true
	fixture.menu.simit = true
	fixture.tutorial = 5
	fixture.profile = "balanced"
	fixture.cashier_seen = true
	fixture.profile_seen = true
	fixture.bulk_seen = true
	fixture.cashier = true
	fixture.bulk = Game.Sim.offer(fixture.day)
	fixture.bulk.status = "accepted"
	check(game.sim.restore(fixture),"Initial prep")
	game.save_game()
	game.store.load_game(game.sim)
	s = game.sim.s
	check(game.store.previous_ok and s==fixture and not s.upgraded and game.sim.shelf_count()==0,"Initial reload")
	produced.pogaca = 0
	await RenderingServer.frame_post_draw
	mark("Day 7 balanced, empty shelf, pantry, oven and table, accepted, cashier selected. " + game.store.path)
	await start_tray("loaf")
	await job("oven","bake")
	await start_tray("simit")
	await display_tray("loaf")
	await job("oven","bake")
	await display_tray("simit")
	await station("counter")
	check(game.sim.estimated_profit()==51 and s.cash==166 and s.daily.wages==0,"Normal forecast")
	await press("open")
	actions += 1
	check(s.phase=="open" and s.cash==148 and s.daily.wages==18,"Opening")
	mark("Open")
	process_frame.connect(_watch_baker)
	await start_tray("pogaca")
	process_frame.disconnect(_watch_baker)
	check(together and s.stock.butter==0 and s.daily.purchases==72,"Baker and cashier in parallel")
	await job("oven","bake")
	await start_tray("loaf")
	await stock_and_deliver()
	await job("oven","bake")
	await start_tray("simit")
	await display_tray("loaf")
	await job("oven","bake")
	await wait_for_sales(12)
	await display_tray("simit")
	await wait_for_sales(18)
	check(s.phase=="report" and h.modal=="report" and s.arrived==18 and s.daily.loaf==9 and s.daily.simit==9,"All normal orders")
	check(produced=={"loaf":2,"simit":2,"pogaca":1} and s.shelf=={"loaf":3,"simit":3,"pogaca":0},"Trays and shelf")
	check(s.sold=={"loaf":69,"simit":39} and s.daily.loaf+s.daily.simit+s.daily.bulk_qty==24,"Normal progression only")
	check(s.cash==274 and s.daily.revenue==210 and s.daily.purchases==114 and game.sim.paid_expense()==12,"Cash")
	check(s.daily.bulk_revenue==66 and s.daily.wages==18 and s.daily.cost==93 and game.sim.profit()==87 and s.daily.purchases-s.daily.cost==21,"Operating profit and inventory")
	mark("Close | ledger %s profit=%d shift=%.2fs taps=%d produced trays=%s cumulative=%s" % [s.daily,game.sim.profit(),Game.B.SHIFT-s.left,clicks,produced,s.sold])
	for frame in 8: await process_frame
	await photo("report")
	await press("details")
	await photo("profit")
	await press("next")
	check(s.day==8 and s.bulk==Game.Sim.offer(8) and not s.cashier and s.phase=="prep" and s.shelf=={"loaf":3,"simit":3,"pogaca":0},"Carryover")
	var saved = Game.Sim.new()
	game.store.load_game(saved)
	check(saved.s==s and game.store.previous_ok and not game.save_error,"Day 8 disk save")
	mark("Day 8 shelf, fresh offer, manual mode and balance confirmed on disk")
	print("PASS 0.3.0 real time")
	quit()
