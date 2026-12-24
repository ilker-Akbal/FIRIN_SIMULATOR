extends "res://tests/cashier_realtime.gd"
## One balanced day with the game clock and mouse input, from a separate prep save.
const Phase5 = preload("res://tests/phase5_logic.gd")
var accelerated := "--speed-2" in OS.get_cmdline_user_args()
var prep_start := 0
var prep_active := 0.0
var opened := 0
var closed := 0
var last_frame := 0
var prep_pause := 0
var shift_pause := 0

func sample_clock():
	if closed: return
	var now := Time.get_ticks_usec()
	if game.pause.active():
		if opened: shift_pause += now-last_frame
		else: prep_pause += now-last_frame
	last_frame = now
	check(game.sim.speed==2,"2x until the closing event")

func boundary(code: String):
	if code=="opened":
		sample_clock()
		opened = last_frame
		print("Prep | real=%.3fs game=%.3fs panels=%.3fs" % [(opened-prep_start)/1e6,game.active_seconds-prep_active,prep_pause/1e6])
	elif code=="closed":
		closed = Time.get_ticks_usec()
		print("Shift | real=%.3fs game=%.3fs paused=%.3fs" % [(closed-opened)/1e6,Game.B.SHIFT-s.left,shift_pause/1e6])

func mark(label: String):
	print("wall=%.2f active=%.2f shelf=%s sales=%d+%d+%d cash=%d | %s" % [
		(Time.get_ticks_usec()-started)/1000000.0,game.active_seconds,s.shelf,
		s.daily.loaf,s.daily.simit,s.daily.pogaca,s.cash,label])

func photo(tag: String):
	await RenderingServer.frame_post_draw
	var prefix := "060-" if accelerated else "050-"
	check(root.get_texture().get_image().save_png("res://artifacts/screens/"+prefix+tag+".png")==OK,tag)

func job(id: String, action: String, recipe := ""):
	await station(id)
	if recipe != "" and h.recipe != recipe: await press(recipe)
	await press(action)
	check(h.modal=="" and not s.job.is_empty(),"Job started "+action)
	while not s.job.is_empty(): await process_frame
	if action=="prepare": produced[recipe] += 1
	check(not game.save_error and s.phase=="prep" and s.left==240,"Prep and saves")
	mark(action+" "+recipe)

func _run():
	game = Game.new()
	game.testing = true
	game.realtime_test = true
	root.add_child(game)
	h = game.hud
	s = game.sim.s
	var test = Phase5.fixture()
	check(test.act("toggle","pogaca") and test.act("cashier") and test.act("accept_bulk"),"Fixture selections")
	check(game.store.path.begins_with("user://integration_test_") and game.sim.restore(test.snapshot()),"Isolated prep")
	game.save_game()
	game.store.load_game(game.sim)
	s = game.sim.s
	check(game.store.previous_ok and test.s==s and game.sim.normal_sales()==150,"Load fixture")
	produced.pogaca = 0
	for i in 6: await process_frame
	if accelerated:
		check(game.sim.speed==1 and h.speed_btn.visible,"Loaded at 1x")
		await click(h.speed_btn.get_global_rect().get_center())
		check(game.sim.speed==2 and game.sim.s==test.s,"2x selection is inert")
		prep_start = Time.get_ticks_usec()
		prep_active = game.active_seconds
		last_frame = prep_start
		process_frame.connect(sample_clock)
		game.sim.event.connect(boundary)
		started = prep_start
		print("2x | stopwatch after speed selection, opened/closed events, pauses sampled at frame boundaries")
	mark("Balanced 6+6+6, empty pantry and shelf, both upgrades owned, accepted café order, cashier selected. "+game.store.path)
	await start_tray("pogaca")
	await job("oven","bake")
	await display_tray("pogaca")
	await station("counter")
	check(h.buttons.open.disabled and s.daily.wages==0 and s.plan.is_empty(),"Conflict")
	await press("bulk")
	await press("deliver_bulk")
	check(s.cash==336 and s.daily.bulk_qty==6 and game.sim.normal_sales()==150 and game.sim.shelf_count()==0,"Café delivered")
	mark("Café delivered, no regular sale")
	# Use the bench while the oven runs.
	await start_tray("loaf")
	await job("oven","bake")
	await start_tray("simit")
	await display_tray("loaf")
	await job("oven","bake")
	await start_tray("pogaca")
	await display_tray("simit")
	await job("oven","bake")
	await display_tray("pogaca")
	check(produced=={"loaf":1,"simit":1,"pogaca":2} and s.shelf=={"loaf":6,"simit":6,"pogaca":6},"Four trays")
	await station("counter")
	check(game.sim.estimated_profit()==60 and s.cash==264 and s.daily.wages==0,"Regular forecast")
	mark("Forecast 60, filled shelf")
	await press("open")
	check(s.phase=="open" and s.cash==246 and s.daily.wages==18 and s.plan.size()==18,"Opening")
	mark("Open "+str(s.plan))
	var sold := 0
	while s.phase=="open":
		await process_frame
		if not accelerated and s.daily.pogaca==0 and s.service.get("recipe")=="pogaca" and s.service.left<1.6 and s.service.left>1.5 and not simultaneous:
			simultaneous = true
			await photo("cashier")
		if game.sim.daily_sales()!=sold:
			sold = game.sim.daily_sales()
			mark("Sale %d" % sold)
	var d: Dictionary = s.daily
	if accelerated:
		check(game.sim.speed==1 and not h.speed_btn.visible and shift_pause==0,"Uninterrupted shift and report reset")
		check(is_equal_approx(Game.B.SHIFT-s.left,206.0) and absf((closed-opened)/1e6-103.0)<2.0,"2x clock within two wall seconds")
	check(s.phase=="report" and h.modal=="report" and s.arrived==18,"Close")
	check(d.loaf==6 and d.simit==6 and d.pogaca==6 and d.bulk_qty==6 and game.sim.daily_sales()+d.bulk_qty==24,"Quantities")
	check(d.revenue==228 and d.bulk_revenue==66 and d.bulk_cost==30 and d.purchases==102 and d.cost==102,"Income and cost")
	check(game.sim.paid_expense()==12 and d.wages==18 and d.investment==0 and game.sim.profit()==96 and s.cash==396,"Cash and profit")
	check(game.sim.normal_sales()==168 and game.sim.shelf_count()==0 and s.oven.is_empty() and s.bench.is_empty(),"Progress and carry")
	check(not game.save_error and s.stock==test.s.stock,"Ingredients and saves")
	mark("Closed | ledger %s, profit=%d shift=%.3fs taps=%d produced trays=%s cumulative=%s" % [d,game.sim.profit(),Game.B.SHIFT-s.left,clicks,produced,s.sold])
	for i in 8: await process_frame
	await photo("report")
	await press("details")
	await photo("profit")
	var saved = Game.Sim.new()
	game.store.load_game(saved)
	check(game.store.previous_ok and saved.s.daily==d and saved.s.cash==396 and saved.s.plan==s.plan,"Report from disk")
	print("PASS balanced reference at ",2 if accelerated else 1,"x")
	quit()
