extends "res://tests/pastry_realtime.gd"
## One actual 2x day. From the initial save on, only viewport input and frame waits.
var refills := []
var lift := -1.0
var released := -1.0

func shift_time() -> float:
	return Game.B.SHIFT-s.left

func photo(tag: String):
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://artifacts/screens/070-"+tag+".png")==OK,tag)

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

func start_clip():
	if shift_time()<40.0: return
	process_frame.disconnect(start_clip)
	video = FileAccess.open(OS.get_environment("TEMP").path_join("firin-070-refill.mjpeg"),FileAccess.WRITE)
	check(video!=null,"Video output")
	recording_start = Time.get_ticks_usec()
	RenderingServer.frame_post_draw.connect(capture)

func track(code: String):
	if not opened: return
	if code=="sale":
		print("Sale %02d | shift %.3f | stock %s" % [game.sim.daily_sales(),shift_time(),s.shelf])
		if game.sim.daily_sales() in [6,12]: released = shift_time()
	if code=="shelved":
		refills.append(shift_time())
		print("Shelf | space %.3f, handoff %.3f, carry %.3f game s, shelf %s" % [released,shift_time(),shift_time()-lift,s.shelf])
	if code=="left": check(false,"Lost customer")

func track_lift():
	if s.phase=="open" and s.job.get("action")=="shelve" and s.job.stage=="carry":
		lift = shift_time()
		print("Carry starts %.3f" % lift)

func job(id: String, action: String, recipe := ""):
	await station(id)
	if recipe!="" and h.recipe!=recipe: await press(recipe)
	if s.phase=="open" and action=="shelve" and refills.is_empty():
		await create_timer(1.15).timeout
		await photo("refill-card")
	if s.phase=="open" and action=="bake": await create_timer(0.85).timeout
	var start := shift_time()
	await press(action)
	check(h.modal=="" and not s.job.is_empty(),"Started "+action)
	while not s.job.is_empty():
		if s.phase=="open" and action=="shelve" and refills.is_empty() and s.job.stage=="carry" and s.job.left<s.job.duration*0.53 and s.job.left>s.job.duration*0.46:
			await photo("carrying")
		await process_frame
	if action=="prepare": produced[recipe] += 1
	check(not game.save_error and game.sim.shelf_count()<=12,"Capacity and saves")
	mark("%s %s shift %.3f -> %.3f" % [action,recipe,start,shift_time()])

func _run():
	game = Game.new()
	game.testing = true
	game.realtime_test = true
	root.add_child(game)
	h = game.hud
	s = game.sim.s
	var test = Phase5.fixture(false)
	test.s.sold.pogaca = 30
	test.s.busy_unlocked = true
	test.s.busy_seen = true
	check(test.act("toggle","simit") and test.act("toggle","pogaca") and test.act("cashier") and test.act("busy_day") and test.act("accept_bulk"),"Starting choices")
	check(game.store.path.begins_with("user://integration_test_") and game.sim.restore(test.snapshot()),"Independent preparation")
	game.save_game()
	game.store.load_game(game.sim)
	s = game.sim.s
	check(game.store.previous_ok and s==test.s and game.sim.normal_sales()==180 and game.sim.speed==1,"Schema 6 reload")
	produced.pogaca = 0
	for i in 7: await process_frame
	await click(h.speed_btn.get_global_rect().get_center())
	check(game.sim.speed==2 and s==test.s,"2x only")
	prep_start = Time.get_ticks_usec()
	prep_active = game.active_seconds
	last_frame = prep_start
	started = prep_start
	process_frame.connect(sample_clock)
	game.sim.event.connect(boundary)
	game.sim.event.connect(track)
	game.sim.changed.connect(track_lift)
	mark("Balanced busy day, empty stations, shelf and stock, upgraded oven, standard shelf, accepted cafe, cashier. "+game.store.path)
	await start_tray("pogaca")
	await job("oven","bake")
	await display_tray("pogaca")
	await station("counter")
	check(h.buttons.open.disabled and s.daily.promotion==0 and s.plan.is_empty(),"Pending cafe")
	await press("bulk")
	await press("deliver_bulk")
	check(s.cash==336 and s.daily.bulk_qty==6 and game.sim.normal_sales()==180,"Cafe before opening")
	await start_tray("loaf")
	await job("oven","bake")
	await start_tray("pogaca")
	await display_tray("loaf")
	await job("oven","bake")
	await display_tray("pogaca")
	check(s.shelf=={"loaf":6,"pogaca":6,"simit":0} and s.bench.is_empty() and s.oven.is_empty() and s.job.is_empty(),"No reserve at opening")
	await station("counter")
	check(game.sim.estimated_profit()==78 and s.cash==288 and game.sim.opening_cost()==30,"Forecast")
	await photo("opening")
	await press("open")
	check(s.phase=="open" and s.cash==258 and s.interval==9 and s.plan.size()==24,"Open")
	mark("Open "+str(s.plan))
	process_frame.connect(start_clip)
	await start_tray("loaf")
	await job("oven","bake")
	await start_tray("pogaca")
	while game.sim.daily_sales()<6 and s.phase=="open": await process_frame
	check(s.shelf.loaf==3 and s.shelf.pogaca==3,"Six sales free a tray")
	await display_tray("loaf")
	check(s.shelf.loaf==9 and s.shelf.pogaca==3,"First refill")
	await photo("refill")
	await job("oven","bake")
	while shift_time()<61.0: await process_frame
	RenderingServer.frame_post_draw.disconnect(capture)
	video.close()
	print("Clip 20 fps frames=",frame_index+1," wall=",(Time.get_ticks_usec()-recording_start)/1e6)
	while game.sim.daily_sales()<12 and s.phase=="open": await process_frame
	check(s.shelf.loaf==6 and s.shelf.pogaca==0,"Twelve sales free a tray")
	await display_tray("pogaca")
	check(s.shelf.loaf==6 and s.shelf.pogaca==6,"Second refill")
	while s.phase=="open": await process_frame
	var d: Dictionary = s.daily
	check(s.phase=="report" and h.modal=="report" and s.arrived==24 and game.sim.speed==1,"Closing")
	check(d.loaf==12 and d.pogaca==12 and d.simit==0 and d.bulk_qty==6 and game.sim.normal_sales()==204,"Regular and bulk sales")
	check(produced=={"loaf":2,"pogaca":3,"simit":0} and s.stock==test.s.stock and game.sim.shelf_count()==0 and s.oven.is_empty() and s.bench.is_empty(),"Five trays, no carry")
	check(d.revenue==282 and d.bulk_revenue==66 and d.bulk_cost==30 and d.purchases==126 and d.cost==126,"Revenue and cost")
	check(d.expenses==12 and d.wages==18 and d.promotion==12 and d.investment==0 and game.sim.profit()==114 and s.cash==414 and not game.save_error,"Economy")
	print("Net wall %.3f s, game %.3f s, refills %s" % [(closed-opened-shift_pause)/1e6,shift_time(),refills])
	mark("Close: %s profit=%d trays=%s cumulative=%s" % [d,game.sim.profit(),produced,s.sold])
	for i in 8: await process_frame
	await photo("report")
	await press("details")
	await photo("profit")
	var saved = Game.Sim.new()
	game.store.load_game(saved)
	check(game.store.previous_ok and saved.s.daily==d and saved.s.cash==414 and saved.s.plan==s.plan,"Report from disk")
	print("PASS 0.7.0 busy reference")
	quit()
