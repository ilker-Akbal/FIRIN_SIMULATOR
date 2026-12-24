extends "res://tests/flow_020.gd"
## Only oven interactions, layout, pause and the investment report are run here.
const Logic = preload("res://tests/phase4_logic.gd")

func text_in_card(needle: String) -> bool:
	for label in h.popup.find_children("*","Label",true,false):
		if needle in label.text: return true
	return false

func check_layout(res: Vector2i, lang: String):
	root.size = res
	await settle(7)
	game.w.lang = lang
	await reset_day()
	h.hit = 64 if res.x==1280 else 84
	var photos := res.x==1280 and lang=="tr"
	expect(root.size==res and not game.bakery.oven_trim.visible,"standard model")
	if photos: await shot("040-standard")
	var anchor: Vector2 = h.pins.oven.pin.position
	await station("oven")
	expect(text_in_card(game.w.seconds(24)),"standard loaf preview")
	await press("oven_info")
	check_card("upgrade_oven")
	for duration in [18,24,30,36]:
		expect(text_in_card(game.w.seconds(duration)),"listed seconds "+str(duration))
	expect(text_in_card("260") and not h.buttons.upgrade_oven.disabled,"can pay with 260 left")
	if photos: await shot("040-upgrade")
	if res.x != 1280: await shot("040-upgrade-%d" % res.x)
	await press("close")
	expect(h.modal=="oven" and sim.s.cash==500 and not sim.s.oven_upgraded,"close is free")
	await press("oven_info")
	await press("upgrade_oven")
	h.commit("upgrade_oven")
	await step(2.5)
	expect(sim.s.cash==260 and sim.s.daily.investment==240 and sim.s.oven_upgraded,"one payment")
	expect(game.bakery.oven_trim.visible and h.pins.oven.pin.position==anchor,"upgrade and unchanged label")
	expect(sim.s.bench==initial.bench and sim.s.job.is_empty() and sim.s.oven.is_empty(),"no auto-start")
	if photos: await shot("040-improved")
	h.blocked_until = 0
	click(game.camera.unproject_position(Vector3(-1.4,1.7,-2.45)))
	await settle()
	expect(h.modal=="oven" and not h.buttons.has("oven_info") and text_in_card(game.w.seconds(18)),"upgraded arch hit and preview")
	if photos: await shot("040-duration")
	await press("bake")
	while not sim.s.job.is_empty(): await step(sim.s.job.left)
	expect(sim.s.oven.left==18 and h.oven_bar.max_value==18,"new oven duration")
	await step(6.25)
	await station("oven")
	check_card("oven")
	expect(text_in_card(game.w.seconds(12)) and text_in_card(game.w.seconds(18)),"rounded remaining and total")
	var bar = h.body.find_children("*","ProgressBar",true,false)[0]
	expect(bar.max_value==18 and bar.value==6.25 and bar.value==h.oven_bar.value,"two timers agree")
	if photos: await shot("040-progress")
	await press("done")
	await step(11.75)
	expect(sim.s.oven.left==0 and not h.oven_bar.visible and game.bakery.get_node("oven_loaf").visible,"finished tray visible")
	if lang=="tr": await shot("040-ready-%d" % res.x)
	await station("oven")
	expect(not h.buttons.shelve.disabled,"can pick up loaf tray")
	await press("close")
	print("PASS standard, upgrade, purchase, label, hit, progress, tray at ",res," ",lang)

func pause_and_save():
	await reset_day()
	expect(sim.act("upgrade_oven") and sim.act("bake"),"start upgraded")
	Logic.finish(sim)
	await step(5.75)
	var before: Dictionary = sim.snapshot()
	await station("oven")
	frozen(before,"oven panel freezes bake")
	await press("done")
	await escape()
	frozen(before,"pause menu")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await press("resume")
	frozen(before,"background after resume button")
	game.save_game()
	var previous = sim
	var copy = Game.Sim.new()
	game.store.load_game(copy)
	expect(game.store.previous_ok and copy.s==before,"disk resume")
	expect(previous.restore(initial),"clear live oven")
	game.sync(0)
	expect(not game.bakery.oven_trim.visible,"standard before restore")
	expect(previous.restore(copy.snapshot()),"restore")
	game.sync(0)
	frozen(before,"no offline baking")
	expect(game.bakery.oven_trim.visible and sim.s.oven.left==12.25 and h.oven_bar.value==5.75,"restored appearance and timer")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game.realtime_test = true
	game._process(0.25)
	expect(sim.s==before,"no catchup")
	game._process(0.25)
	game.realtime_test = false
	expect(sim.s.oven.left==12 and sim.s.cash==260,"resumed exactly")
	print("PASS panel, pause, background, isolated reload, 12.25 s remaining then 12.00 s")

func availability():
	await reset_day()
	sim.s.sold.loaf = 79
	sim.s.oven_seen = false
	await station("oven")
	expect(not h.buttons.has("oven_info"),"119 sales")
	await press("close")
	sim.act("open")
	sim.act("sell")
	Logic.finish(sim)
	game.sync(0)
	await step(2.4)
	expect(sim.s.oven_seen and h.modal=="" and h.notice.text==game.w.notice("oven_unlocked"),"one unobtrusive unlock")
	var saved = Game.Sim.new()
	game.store.load_game(saved)
	# JSON round-tripping the shift clock after a walk can change its final bit.
	var expected: Dictionary = sim.snapshot()
	expect(absf(saved.s.left-expected.left)<1e-9,"shift timer round trip")
	expected.left = saved.s.left
	expect(game.store.previous_ok and expected==saved.s,"all other fields exact, including intro and money")
	expect(sim.restore(saved.snapshot()),"use persisted notification state")
	await step(6.2)
	expect(not h.message.visible,"no repeated notice")
	await station("oven")
	await press("oven_info")
	expect(h.buttons.upgrade_oven.disabled and text_in_card(game.w.reason("not_prep")),"prep only")
	await reset_day()
	sim.s.cash = 239
	await station("oven")
	await press("oven_info")
	expect(h.buttons.upgrade_oven.disabled and text_in_card(game.w.reason("money")),"unaffordable")
	await reset_day()
	sim.act("bake")
	Logic.finish(sim)
	await step(10)
	await station("oven")
	await press("oven_info")
	expect(h.buttons.upgrade_oven.disabled and text_in_card(game.w.reason("oven_busy")),"in use")
	await reset_day()
	await station("shelf")
	await press("upgrade_info")
	expect(text_in_card("340") and text_in_card("160"),"shelf investment preview")
	print("PASS threshold, saved intro, disabled reasons, shelf price and remaining cash")

func run():
	game = Game.new()
	game.testing = true
	root.add_child(game)
	h = game.hud
	sim = game.sim
	expect(game.store.path.begins_with("user://integration_test_"),"isolated")
	await settle()
	await station("bench")
	expect(h.buttons.has("prepare") and not h.buttons.has("oven_info") and text_in_card("24 sn"),"first card")
	await press("close")
	await station("oven")
	expect(not h.buttons.has("oven_info"),"tutorial oven")
	await press("close")
	initial = Logic.fixture().snapshot()
	initial.player = "bench"
	initial.bench = {"recipe":"loaf","left":0.0,"rescue":false}
	initial.shelf = {"loaf":3,"simit":3,"pogaca":0}
	await check_layout(Vector2i(1280,720),"tr")
	await check_layout(Vector2i(1600,720),"en")
	await check_layout(Vector2i(1024,768),"tr")
	await pause_and_save()
	await availability()
	root.size = Vector2i(1280,720)
	await settle()
	await reset_day()
	expect(sim.restore(Logic.reference_day().snapshot()),"actual fast report")
	game.sync(0)
	await settle()
	await press("details")
	check_card("report")
	expect(text_in_card("Yatırım harcamaları") and text_in_card("240") and sim.profit()==87 and sim.s.cash==326,"investment report")
	await shot("040-report")
	expect(not game.save_error,"test saves")
	print("PHASE 4 UI: ",checks-errors," / ",checks," passed")
	quit(int(errors>0))
