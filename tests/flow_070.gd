extends "res://tests/flow_020.gd"
## Phase 7. Render only the affected cards and test short, controlled speed intervals.
const Phase5 = preload("res://tests/phase5_logic.gd")

func fixture(large := false):
	var f = Phase5.fixture(large)
	f.s.sold.pogaca = 30
	f.s.busy_unlocked = true
	f.s.busy_seen = true
	return f

func has_text(needle: String) -> bool:
	for label in h.popup.find_children("*","Label",true,false):
		if needle in label.text: return true
	return false

func verify_card(id: String):
	check_card(id)
	var viewport: Rect2 = h.body.get_parent().get_global_rect().grow(1)
	for c in h.body.find_children("*","Control",true,false):
		if c is Button or c is Label:
			if not viewport.encloses(c.get_global_rect()):
				expect(false,"overflow %s %s %s %s" % [id,c.text,viewport,c.get_global_rect()])

func tap(btn: Button):
	h.blocked_until = 0
	click(btn.get_global_rect().get_center())
	await settle()

func menu_flow(res: Vector2i, lang: String):
	var f = fixture()
	f.act("toggle","simit")
	f.act("toggle","pogaca")
	f.act("cashier")
	f.s.shelf.loaf = 6
	f.s.shelf.pogaca = 6
	initial = f.snapshot()
	game.w.lang = lang
	await reset_day()
	h.hit = 64 if res.x==1280 else 84
	await tap(h.speed_btn)
	await tap(h.menu_btn)
	verify_card("menu")
	expect(not sim.s.busy_day and sim.demand()==18 and sim.speed==2,"normal default")
	if res.x==1280 and lang=="tr": await shot("070-normal")
	await press("busy_day")
	verify_card("menu")
	expect(sim.demand()==24 and sim.estimated_profit()==78 and has_text("78") and has_text("12 "+game.w.t("sipariş","orders")),"forecast")
	expect(sim.speed==2 and sim.s.cash==300 and sim.s.plan.is_empty() and sim.s.daily.promotion==0,"free choice")
	if res.x==1280 and lang=="tr": await shot("070-menu")
	await press("pogaca")
	expect(sim.demand()==16 and has_text("16 "+game.w.t("sipariş","orders")),"live product change")
	await press("pogaca")
	await press("normal_day")
	expect(sim.demand()==18 and not sim.s.busy_day and sim.s.profile=="balanced","free switch")
	await press("busy_day")
	await press("done")
	await tap(h.speed_btn)
	expect(sim.speed==1 and sim.s.busy_day,"independent speed")
	await station("counter")
	verify_card("counter")
	expect(has_text(game.w.t("Tanıtım 12","Promotion 12")) and "−30" in h.buttons.open.text,"opening total")
	await press("manual")
	expect("−12" in h.buttons.open.text,"manual total")
	await press("close")

	f = fixture(true)
	f.s.profile = "pogaca"
	f.s.shelf = {"loaf":6,"simit":6,"pogaca":6}
	for action in ["busy_day","cashier","accept_bulk"]: f.act(action)
	f.act("toggle","pogaca")
	initial = f.snapshot()
	await reset_day()
	await tap(h.menu_btn)
	verify_card("menu")
	expect(sim.demand()==24 and has_text("14 "+game.w.t("sipariş","orders")),"three items")
	if res.x==1024: await shot("070-triple-"+lang)
	await press("done")
	await station("counter")
	verify_card("counter")
	expect(sim.reason("open")=="bulk_conflict" and h.buttons.open.disabled and "−30" in h.buttons.open.text and has_text(game.w.reason("bulk_conflict")),"café blocks")
	if res.x==1024: await shot("070-conflict-"+lang)
	await press("menu")
	await press("done")
	verify_card("counter")
	await press("bulk")
	await press("deliver_bulk")
	await station("counter")
	verify_card("counter")
	expect(not h.buttons.open.disabled and sim.s.cash==366,"café resolved")
	await press("open")
	expect(sim.s.cash==336 and sim.s.interval==9 and sim.s.plan.size()==24,"busy open")
	await step(240)
	verify_card("report")
	var expense: String = game.w.t("Tanıtım gideri","Promotion expense")
	expect(has_text(expense),"promotion in summary")
	var closed: Dictionary = sim.snapshot()
	await press("details")
	verify_card("report")
	expect(has_text(expense),"promotion in details")
	await press("details")
	await escape()
	expect(h.modal=="" and h.menu_btn.visible,"summary can be closed")
	await tap(h.menu_btn)
	expect(h.modal=="report" and sim.s==closed and sim.s.daily.promotion==12,"report reopened")
	await press("next")
	expect(not sim.s.busy_day and sim.s.busy_unlocked and sim.s.daily.promotion==0,"new day")
	if res.x==1024:
		f = fixture()
		f.s.profile = "simit"
		f.s.shelf.loaf = 1
		f.s.cash = 29
		f.act("toggle","simit")
		f.act("cashier")
		f.act("busy_day")
		initial = f.snapshot()
		await reset_day()
		await tap(h.menu_btn)
		expect(has_text("-10") and sim.s.busy_day and sim.s.cashier,"loss disclosed, selection retained")
		await press("done")
		await station("counter")
		expect(h.buttons.open.disabled and has_text(game.w.reason("opening_money")),"short by one")
		await press("manual")
		expect(not h.buttons.open.disabled and sim.s.cash==29 and sim.s.busy_day,"manual option")
		await press("close")
	print("PASS cards ",res," ",lang," hit=",h.hit)

func clocks():
	for rate in [1,2]:
		var f = fixture()
		f.s.shelf.loaf = 1
		f.act("busy_day")
		f.act("open")
		initial = f.snapshot()
		await reset_day()
		if rate==2: await tap(h.speed_btn)
		expect(sim.speed==rate and sim.s.arrived==1,"first customer")
		game.realtime_test = true
		for i in (36 if rate==1 else 18)-1: game._process(0.25)
		expect(sim.s.arrived==1,"no early arrivals")
		game._process(0.25)
		game.realtime_test = false
		expect(sim.s.arrived==2 and sim.s.left==231 and sim.s.interval==9,"arrival after 9 game seconds")
		print("Controlled clock ",rate,"x: input ",9.0/rate," s, active ",240-sim.s.left," s, arrivals ",sim.s.arrived)

func unlock_notice():
	var f = fixture()
	f.s.busy_unlocked = false
	f.s.busy_seen = false
	f.s.shelf.loaf = 1
	initial = f.snapshot()
	await reset_day()
	await tap(h.menu_btn)
	expect(not h.buttons.has("busy_day"),"no choice before unlock")
	await press("done")
	await station("counter")
	await press("open")
	await step(240)
	expect(h.modal=="report" and not has_text("Tanıtım gideri"),"no extra row")
	await press("next")
	expect(sim.s.busy_seen and "Yoğun gün" in h.goal_text.text and not sim.s.busy_day and h.modal=="","short unlock notice")

func run():
	game = Game.new()
	game.testing = true
	root.add_child(game)
	h = game.hud
	sim = game.sim
	await settle()
	game.w.lang = "tr"
	await unlock_notice()
	await clocks()
	for res in [Vector2i(1280,720),Vector2i(1024,768),Vector2i(1600,720)]:
		root.size = res
		await settle(9)
		expect(root.size==res,"resolution")
		for lang in ["tr","en"]: await menu_flow(res,lang)
	print("Phase 7 focused rendered checks: ",checks-errors,"/",checks," passed")
	quit(int(errors>0))
