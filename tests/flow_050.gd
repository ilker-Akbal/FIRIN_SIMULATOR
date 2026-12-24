extends "res://tests/flow_020.gd"
## Focused rendered checks with isolated saves and input through the viewport.
const Phase5 = preload("res://tests/phase5_logic.gd")

func has_text(needle: String) -> bool:
	for label in h.popup.find_children("*","Label",true,false):
		if needle in label.text: return true
	return false

func menu_card():
	click(h.menu_btn.get_global_rect().get_center())
	await settle()
	check_card("menu")

func planning(res: Vector2i, lang: String):
	root.size = res
	await settle(6)
	game.w.lang = lang
	h.hit = 64 if res.x==1280 else 84
	var photos := res.x==1280 and lang=="tr"
	initial = Phase5.fixture(false).snapshot()
	initial.profile = "pogaca"
	await reset_day()
	await menu_card()
	expect(h.buttons.pogaca.disabled and has_text(game.w.reason("menu_full")),"two-slot limit explained")
	var prior: Dictionary = sim.snapshot()
	click(h.buttons.pogaca.get_global_rect().get_center())
	await settle(2)
	expect(sim.s==prior,"blocked selection leaves both products")
	await press("simit")
	await press("pogaca")
	check_card("menu")
	expect(sim.expected_orders()=={"loaf":4,"pogaca":14} and has_text("2 / 2"),"two-item preview")
	if photos: await shot("050-standard")
	if res.x==1600 and lang=="en": await shot("050-standard-en")
	await press("loaf")
	expect(h.buttons.pogaca.disabled and sim.menu_count()==1,"last item stays")
	await press("done")
	await station("bench")
	check_card("bench")
	expect(h.recipe=="pogaca" and has_text("11") and has_text(game.w.seconds(22)) and has_text(game.w.seconds(30)),"pastry price and timers")
	if photos: await shot("050-pastry")
	await press("close")
	initial = Phase5.fixture().snapshot()
	initial.shelf = {"loaf":6,"simit":6,"pogaca":6}
	await reset_day()
	await station("counter")
	await press("cashier")
	await press("menu")
	await press("pogaca")
	check_card("menu")
	expect(sim.menu_count()==3 and has_text("3 / 3") and sim.estimated_profit()==60 and has_text("60"),"three-item forecast")
	if photos: await shot("050-large")
	if res.x==1024 and lang=="en": await shot("050-large-en")
	await press("done")
	check_card("counter")
	expect(not h.buttons.open.disabled,"offer alone does not prevent opening")
	await press("bulk")
	await press("accept_bulk")
	await station("counter")
	check_card("counter")
	expect(h.buttons.open.disabled and has_text(game.w.reason("bulk_conflict")),"conflict explained")
	if photos: await shot("050-conflict")
	if res.x==1024 and lang=="en": await shot("050-conflict-en")
	prior = sim.snapshot()
	click(h.buttons.open.get_global_rect().get_center())
	await settle(2)
	expect(sim.s==prior and sim.s.cash==300 and sim.s.plan.is_empty(),"no fee, no plan, no inventory change")
	await press("menu")
	await press("pogaca")
	await press("done")
	expect(not h.buttons.open.disabled and sim.bulk_pending(),"mixed cafe shift possible")
	await press("menu")
	await press("pogaca")
	await press("done")
	await press("bulk")
	check_card("bulk")
	await press("deliver_bulk")
	await station("counter")
	expect(not h.buttons.open.disabled and sim.s.shelf.pogaca==0 and sim.estimated_profit()==60,"partial stock sufficient, cafe outside estimate")
	await press("open")
	expect(sim.s.phase=="open" and sim.s.cash==348 and sim.s.daily.wages==18 and not h.menu_btn.visible,"opens and charges once")
	await step(24.25)
	expect(sim.s.queue[0].recipe=="pogaca" and h.order_icon.kind=="pogaca" and h.order.visible and "oğaça" in h.pins.counter.label.text,"pastry bubble and missing status")
	await station("counter")
	check_card("counter")
	expect(has_text(game.w.service_status(sim.s)) and not h.buttons.has("sell"),"staff waiting for pastry")
	await press("done")
	await step(216)
	check_card("report")
	await press("details")
	check_card("report")
	expect(has_text(game.w.t("Normal satış","Regular sales")) and has_text(game.w.t("Toplu satış","Bulk sale")),"separate totals")
	print("PASS menu, conflict and report ",res," ",lang)

func service_pause():
	initial = Phase5.fixture(false).snapshot()
	initial.menu = {"loaf":false,"simit":false,"pogaca":true}
	initial.shelf.pogaca = 12
	initial.cashier = true
	initial.bulk.status = "accepted"
	await reset_day()
	await station("counter")
	await press("bulk")
	await press("deliver_bulk")
	await station("counter")
	await press("open")
	await step(0.75)
	var before: Dictionary = sim.snapshot()
	expect(before.service.recipe=="pogaca" and before.service.left==1.25 and before.daily.bulk_qty==6,"pastry service after delivery")
	await station("counter")
	frozen(before,"checkout holds active service")
	await press("done")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	frozen(before,"background holds service")
	var loaded = Game.Sim.new()
	game.store.load_game(loaded)
	expect(game.store.previous_ok and loaded.s==before and sim.restore(loaded.snapshot()),"service, delivery, plan and menu on disk")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game.realtime_test = true
	game._process(0.25)
	expect(sim.s==before,"no catch-up")
	for i in 4: game._process(0.25)
	expect(sim.s.service.left==0.25 and sim.s.daily.pogaca==0,"no early sale")
	game._process(0.25)
	game.realtime_test = false
	expect(sim.s.service.is_empty() and sim.s.cash==359 and sim.s.daily.pogaca==1 and sim.s.shelf.pogaca==5,"one sale after two seconds")
	print("PASS 1.25 s left during panel, background and reload, one pastry sold at 2 active seconds")

func run():
	game = Game.new()
	game.testing = true
	root.add_child(game)
	h = game.hud
	sim = game.sim
	await settle()
	expect(game.store.path.begins_with("user://integration_test_"),"isolated")
	await station("bench")
	expect(h.buttons.has("prepare") and not h.buttons.has("pogaca"),"first preparation unchanged")
	await press("close")
	initial = Phase5.fixture().snapshot()
	initial.pastry_unlocked = false
	initial.pastry_seen = false
	initial.shelf.loaf = 1
	await reset_day()
	await menu_card()
	expect(not h.buttons.has("pogaca"),"old prep stays on two recipes")
	await press("done")
	await station("counter")
	await press("open")
	await step(240)
	await press("next")
	expect(sim.s.pastry_seen and "poğaça" in h.goal_text.text and not sim.s.menu.pogaca,"one-time introduction")
	reload_state()
	expect(sim.s.pastry_seen and sim.s.profile=="balanced","notice and day persisted")
	for res in [Vector2i(1280,720),Vector2i(1024,768),Vector2i(1600,720)]:
		for lang in ["tr","en"]:
			await planning(res,lang)
	await service_pause()
	expect(not game.save_error,"no save error")
	print("PHASE 5 UI: ",checks-errors," / ",checks," passed")
	quit(int(errors>0))
