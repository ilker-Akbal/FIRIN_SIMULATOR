extends "res://tests/flow_070.gd"
## Shelf and plan input only. Fixtures and automatic saves are isolated by rendered.gd.

func day_access():
	await station("shelf")
	expect(not h.buttons.has("production_plan") and h.buttons.has("shelve"),"first day unchanged")
	var f = Game.Sim.new()
	f.s.day = 2
	f.s.sold.loaf = 12
	f.s.tutorial = 5
	f.act("prepare")
	Phase5.finish(f)
	f.act("bake")
	Phase5.finish(f)
	f.step(24)
	initial = f.snapshot()
	await reset_day()
	await station("shelf")
	expect(not h.buttons.shelve.disabled and h.buttons.production_plan.get_parent()!=h.footer,"optional detail")
	await press("production_plan")
	expect(has_text("1 tepsi daha") and not has_text("Simit") and not has_text("Poğaça"),"second day, one relevant row")
	await press("back_to_shelf")
	expect(sim.speed==1 and game.pause.panel and h.modal=="shelf","1x and panel")
	await press("shelve")
	expect(h.modal=="" and sim.s.job.action=="shelve" and not game.pause.active(),"direct stocking")
	await step(4)
	expect(sim.s.shelf.loaf==6,"tray placed")
	print("Day 1 hidden, day 2 optional, return at 1x and stock directly")

func busy_pair():
	var f = fixture()
	f.act("toggle","simit")
	f.act("toggle","pogaca")
	f.act("busy_day")
	f.act("cashier")
	f.s.stock = {"flour":2,"yeast":2,"sesame":0,"butter":1}
	f.s.shelf.loaf = 6
	f.s.shelf.pogaca = 6
	initial = f.snapshot()
	await reset_day()
	await tap(h.speed_btn)
	await tap(h.menu_btn)
	var capacity = game.w.reason("menu_full")
	var neutral := false
	for label in h.body.find_children("*","Label",true,false):
		if label.text==capacity: neutral = label.get_theme_color("font_color")==h.SOFT
	expect(neutral and h.buttons.simit.disabled,"valid 2/2 is neutral")
	await press("done")
	await station("shelf")
	verify_card("shelf")
	expect(h.buttons.upgrade_info.get_parent()==h.footer,"upgrade still primary")
	await shot("080-shelf")
	await press("production_plan")
	verify_card("production_plan")
	expect(has_text("1 tepsi daha") and sim.s==initial and sim.speed==2,"no charge or menu changes")
	await shot("080-needed")
	await press("back_to_shelf")
	await press("close")
	await station("counter")
	await press("open")
	await step(20)
	expect(h.goal_text.text=="Sıradaki müşteri bekleniyor.","status between arrivals")
	sim.act("prepare","loaf")
	Phase5.finish(sim)
	sim.act("bake")
	Phase5.finish(sim)
	sim.act("prepare","pogaca")
	await step(47.5-(240.0-sim.s.left))
	expect(sim.s.daily.loaf==3 and sim.s.daily.pogaca==3 and sim.s.bench.left>0 and sim.s.oven.left>0,"two active jobs")
	await station("shelf")
	var before: Dictionary = sim.snapshot()
	var active: float = game.active_seconds
	game.realtime_test = true
	await press("production_plan")
	verify_card("production_plan")
	expect(has_text("Ek tepsi gerekmiyor") and has_text("Kalan sipariş 9") and has_text("Üretimde 6") and not has_text("Hazır"),"stock distinct from work")
	await shot("080-in-production")
	await press("back_to_shelf")
	expect(h.modal=="shelf" and game.pause.panel,"detail returns directly")
	await press("production_plan")
	await escape()
	expect(h.modal=="shelf" and game.pause.panel and sim.s==before and sim.speed==2 and game.active_seconds==active,"round trips freeze every frame")
	game.pause.manual = true
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await press("close")
	expect(h.modal=="" and not game.pause.panel and game.pause.manual and game.pause.background,"independent owners")
	game.pause.manual = false
	game._process(0.25)
	expect(sim.s==before and game.active_seconds==active,"background still frozen")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game._process(0.25)
	game._process(0.25)
	game.realtime_test = false
	expect(sim.speed==2 and is_equal_approx(sim.s.left,before.left-0.5),"resume exactly at 2x")
	print("Busy prep and open shift, 2x, menu, status, read-only round trips, independent pauses")

func narrow():
	root.size = Vector2i(1024,768)
	await settle(8)
	h.hit = 108
	var f = fixture()
	f.s.shelf.loaf = 3
	f.s.shelf.simit = 3
	f.s.shelf.pogaca = 6
	f.act("busy_day")
	f.act("accept_bulk")
	f.s.oven = {"recipe":"loaf","left":0.0,"rescue":false}
	initial = f.snapshot()
	for lang in ["tr","en"]:
		game.w.lang = lang
		await reset_day()
		await station("shelf")
		verify_card("shelf")
		expect(h.buttons.has("upgrade_info") and h.buttons.shelve.disabled and h.target!="counter","full shelf")
		await press("production_plan")
		verify_card("production_plan")
		expect(has_text(game.w.t("Menüde değil","Not on menu")) and has_text(game.w.t("Normal 0 · Kafe 6","Regular 0 · Café 6")),"off-menu cafe")
		if lang=="en":
			expect(has_text("1 more tray") and has_text("2 more trays") and has_text("No extra trays needed"),"EN singular, plural and zero")
		await shot("080-narrow-"+lang)
		await press("back_to_shelf")
		await press("close")
	await tap(h.menu_btn)
	await press("simit")
	await press("pogaca")
	await press("done")
	await station("shelf")
	await press("production_plan")
	verify_card("production_plan")
	expect(has_text("Orders left 18") and has_text("Regular 12 · Café 6") and sim.reason("open")=="bulk_conflict","changed menu, shared stock")
	await shot("080-cafe-en")
	print("Narrow TR/EN, 108 px logical hit height, three rows, off-menu items and combined café demand")

func run():
	game = Game.new()
	game.testing = true
	root.add_child(game)
	h = game.hud
	sim = game.sim
	await settle()
	await day_access()
	await busy_pair()
	await narrow()
	expect(not game.save_error,"isolated saves")
	print("SHELF / PLAN: ","PASS" if not errors else "FAIL")
	quit(int(errors>0))
