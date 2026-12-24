extends "res://tests/rendered.gd"
## Focused UI coverage. Synthetic state and simulated time for short checks only.
var taps := 0
var initial: Dictionary

func click(at: Vector2):
	taps += 1
	super.click(at)

func reset_day():
	if h.modal != "": h.hide_card()
	game.pause.report = false
	game.pause.unfocused = false
	expect(sim.restore(initial),"fixture")
	game.sync(0)
	await settle()

func check_card(id: String):
	expect(h.modal==id,"modal "+id)
	var bg: Control = h.body.get_parent().get_parent().get_parent()
	expect(h.area.encloses(bg.get_global_rect()),"bounded "+id+" "+str(bg.get_global_rect()))
	var scroll: ScrollContainer = h.body.get_parent()
	expect(h.body.size.y <= scroll.size.y+1,"no scroll required "+id+" %s %s" % [h.body.size,scroll.size])
	for b in h.buttons.values():
		expect(h.area.encloses(b.get_global_rect()) and b.size.y >= h.hit-1,"button "+str(b.text))

func card_sizes():
	for res in [Vector2i(1280,720),Vector2i(1600,720),Vector2i(1024,768)]:
		root.size = res
		await settle(10)
		expect(root.size==res,"resolution "+str(res))
		for lang in ["tr","en"]:
			game.w.lang = lang
			await reset_day()
			if res.x != 1280: h.hit = 84
			sim.s.profile = "simit"
			click(h.menu_btn.get_global_rect().get_center())
			await settle()
			check_card("menu")
			if res.x == 1280 and lang=="tr": await shot("020-menu")
			await press("simit")
			expect(sim.expected_orders()=={"loaf":6} and h.buttons.loaf.disabled,"only loaves")
			await press("done")
			await station("counter")
			check_card("counter")
			await press("cashier")
			check_card("counter")
			expect(sim.s.cash==208 and sim.s.cashier and sim.estimated_profit()==-6 and not h.buttons.open.disabled,"negative allowed")
			await press("menu")
			check_card("menu")
			expect(sim.estimated_profit()==-6,"menu reflects cashier")
			await press("simit")
			await press("done")
			check_card("counter")
			expect(sim.estimated_profit()==56 and sim.s.profile=="simit","return with forecast")
			if res.x == 1280 and lang=="tr": await shot("020-hire")
			await press("open")
			await step(0.8)
			expect(game.people.cashier.visible and h.order.visible,"staff visible")
			var head: Vector2 = game.camera.unproject_position(game.people.cashier.position + Vector3.UP*1.55)
			expect(not h.pins.counter.pin.get_global_rect().grow(16).has_point(head),"face clear")
			if lang=="tr" and res.x != 1280: await shot("020-field-%d" % res.x)
			await station("counter")
			check_card("counter")
			expect(not h.buttons.has("sell"),"no manual control")
			await press("done")
			await step(240.0)
			check_card("report")
			await press("details")
			check_card("report")
			expect(not game.people.cashier.visible,"off shift")
			await press("next")
			expect(not sim.s.cashier and sim.s.profile=="balanced","new day")
			print("PASS cards ",res," ",lang," hit=",h.hit)
	game.w.lang = "tr"
	root.size = Vector2i(1280,720)
	await settle(10)

func compare():
	for staffed in [false,true]:
		await reset_day()
		taps = 0
		await station("counter")
		if staffed: await press("cashier")
		await press("open")
		var opening := taps
		for i in 3:
			if sim.s.queue.is_empty(): await step(sim.s.arrival+0.01)
			if staffed: await step(2.0)
			else: await do_job("counter","sell")
		expect(sim.s.daily.loaf==2 and sim.s.daily.simit==1 and sim.s.daily.revenue==23,"first three")
		expect(taps == (3 if staffed else 8),"tap count")
		print("First three staffed=",staffed," opening=",opening," sales=",taps-opening," total=",taps)

func frozen(before: Dictionary, why: String):
	game.realtime_test = true
	for i in 12: game._process(0.25)
	game.realtime_test = false
	expect(sim.s == before,why)

func suspend_service():
	await reset_day()
	await station("counter")
	await press("cashier")
	await press("close")
	reload_state()
	await station("counter")
	expect(sim.s.cash==208 and sim.s.cashier and sim.s.daily.wages==0,"retained choice")
	await press("open")
	await step(0.75)
	var before: Dictionary = sim.snapshot()
	expect(before.service.left==1.25 and before.daily.wages==18 and before.cash==190,"partially served")
	await station("counter")
	frozen(before,"panel")
	await press("done")
	await escape()
	frozen(before,"manual")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await press("resume")
	frozen(before,"background independently paused")
	reload_state()
	expect(game.people.cashier.visible and game.people.cashier==game.people.get_node("Cashier"),"one cashier")
	frozen(before,"reloaded")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game.realtime_test = true
	game._process(0.25)
	expect(sim.s == before,"resume guard")
	for frame in 5: game._process(0.25)
	game.realtime_test = false
	expect(sim.s.daily.loaf==1 and sim.s.cash==197 and sim.s.shelf.loaf==5 and sim.s.service.is_empty(),"one completed sale")
	print("PASS active time across panel, manual, background, save and resume")

func introductions():
	await reset_day()
	sim.s.profile_seen = false
	sim.s.cashier_seen = false
	game.sync(0)
	expect(sim.s.profile_seen and not sim.s.cashier_seen and h.modal=="" and h.goal_text.text.contains("Talep"),"single demand intro")
	game.sync(6.2)
	expect(sim.s.cashier_seen and h.goal_text.text.contains("Kasiyer"),"cashier intro")
	reload_state()
	game.sync(6.2)
	expect(sim.s.profile_seen and sim.s.cashier_seen and h.intro_left<=0,"no repeated intros")
	await reset_day()
	sim.s.sold.loaf = 41
	sim.s.cashier_seen = false
	await station("counter")
	expect(not h.buttons.has("cashier"),"hidden at 59")
	await press("open")
	await do_job("counter","sell")
	expect(sim.s.cashier_seen and h.modal=="" and h.goal_text.text.contains("Kasiyer") and not game.pause.active(),"60th sale intro")
	await reset_day()
	sim.s.sold.loaf = 36
	sim.s.cashier_seen = false
	sim.s.profile = "simit"
	sim.s.menu.simit = false
	await station("counter")
	await press("open")
	for sale in 6:
		if sim.s.queue.is_empty(): await step(sim.s.arrival+0.01)
		await do_job("counter","sell")
	expect(sim.s.cashier_seen and h.modal=="report" and h.cashier_in_report,"60th on closing sale")
	await press("next")
	expect(h.intro_left<=0 and not h.cashier_in_report,"closing intro not repeated")
	await reset_day()
	sim.s.shelf.loaf = 0
	await station("counter")
	await press("cashier")
	await press("open")
	expect(h.pins.counter.label.text.contains("Somun yok") and h.goal_text.text.contains("Rafta somun"),"shortage message")
	await station("counter")
	expect(not h.buttons.has("sell"),"no manual sale while waiting")
	await reset_day()
	sim.s.cash = 18
	await station("counter")
	await press("cashier")
	await press("close")
	await do_job("store","buy")
	await station("counter")
	expect(sim.s.cash==0 and sim.s.cashier and h.buttons.open.disabled,"affordability after purchase")
	await press("manual")
	await press("open")
	expect(sim.s.phase=="open" and sim.s.daily.wages==0,"fallback")

func run():
	game = Game.new()
	game.testing = true
	root.add_child(game)
	sim = game.sim
	h = game.hud
	expect(game.store.path.begins_with("user://integration_test_"),"isolated")
	await settle()
	initial = sim.snapshot()
	initial.day = 6
	initial.tutorial = 5
	initial.sold = {"loaf":42,"simit":18}
	initial.shelf = {"loaf":6,"simit":6}
	initial.stock = {"flour":0,"yeast":0,"sesame":0}
	initial.cash = 208
	initial.unlocked = true
	initial.menu.simit = true
	initial.profile = "balanced"
	initial.cashier_seen = true
	initial.profile_seen = true
	await card_sizes()
	await compare()
	await suspend_service()
	await introductions()
	expect(not game.save_error,"writes")
	print("PHASE 2 UI: ",checks-errors," / ",checks," passed")
	quit(int(errors>0))
