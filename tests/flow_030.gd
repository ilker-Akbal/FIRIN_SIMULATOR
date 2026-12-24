extends "res://tests/flow_020.gd"
## Test the changed cards with synthetic saves; full-day timing is in bulk_realtime.gd.

func open_bulk():
	await station("counter")
	check_card("counter")
	await press("bulk")
	check_card("bulk")

func inspect_cards(res: Vector2i, lang: String):
	game.w.lang = lang
	await reset_day()
	if res.x != 1280: h.hit = 84
	var pictures := res.x==1280 and lang=="tr"
	var planned: Dictionary = sim.expected_orders()
	var forecast: int = sim.estimated_profit()
	await open_bulk()
	if pictures: await shot("030-offer")
	await press("close")
	expect(h.modal=="counter" and sim.s.bulk.status=="offered","close leaves offer intact")
	await press("bulk")
	await press("accept_bulk")
	expect(sim.bulk_pending() and sim.s.cash==208 and h.modal=="","accepted for free")
	reload_state()
	await open_bulk()
	expect(h.buttons.deliver_bulk.disabled and not h.buttons.has("accept_bulk"),"no stock or second acceptance")
	await press("cancel_info")
	check_card("cancel_bulk")
	await press("keep")
	await press("close")
	await press("menu")
	expect(h.buttons.has("simit") and h.buttons.has("loaf") and not h.buttons.has("pogaca"),"normal menu")
	await press("done")
	await press("close")
	await station("store")
	await press("pogaca")
	check_card("store")
	if pictures: await shot("030-store")
	expect(sim.price("pogaca")==30,"empty pantry bill")
	await press("buy")
	await step(5)
	await station("bench")
	await press("pogaca")
	check_card("bench")
	if pictures: await shot("030-bench")
	await press("prepare")
	await step(6)
	await open_bulk()
	expect(sim.pastry_in_production()==6 and h.buttons.deliver_bulk.disabled,"one batch in progress")
	await press("close")
	await press("close")
	await step(22)
	await do_job("oven","bake")
	await step(36)
	await station("bench")
	await press("pogaca")
	check_card("bench")
	expect(h.buttons.prepare.disabled,"second batch blocked")
	await press("close")
	await do_job("shelf","shelve")
	await open_bulk()
	await press("deliver_bulk")
	expect(sim.s.cash==244 and sim.s.daily.cost==30 and sim.s.daily.revenue==66 and sim.s.daily.bulk_qty==6,"prep payment")
	expect(sim.s.sold==initial.sold and sim.estimated_profit()==forecast and sim.expected_orders()==planned,"normal side untouched")
	reload_state()
	await open_bulk()
	expect(not h.buttons.has("deliver_bulk") and not h.buttons.has("accept_bulk"),"no replay")
	await press("done")
	await press("cashier")
	await press("open")
	expect(sim.s.daily.bulk_cost==30 and sim.s.daily.revenue==66 and sim.s.daily.wages==18,"prep entries remain")
	await step(240)
	check_card("report")
	await press("details")
	check_card("report")
	await press("next")
	expect(sim.s.bulk==Game.Sim.offer(8),"next day offer")
	if res.x != 1280 and lang=="tr":
		await open_bulk()
		await shot("030-offer-%d" % res.x)
		await press("close")
		await press("close")
	print("Cards ",res," ",lang," hit=",h.hit)

func concurrent_sale():
	await reset_day()
	sim.s.shelf.pogaca=6
	await open_bulk()
	await press("accept_bulk")
	await station("counter")
	await press("cashier")
	await press("open")
	await step(0.75)
	var before: Dictionary = sim.snapshot()
	await station("counter")
	expect(not h.buttons.has("sell") and not sim.act("sell"),"manual disabled")
	await press("bulk")
	frozen(before,"bulk panel freezes service")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	reload_state()
	frozen(before,"background reload")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await press("deliver_bulk")
	expect(sim.s.service==before.service and sim.s.queue==before.queue and sim.s.service.left==1.25,"intact normal service")
	expect(sim.s.shelf.pogaca==0 and sim.s.sold==initial.sold and sim.s.cash==256,"single bulk payment")
	reload_state()
	await step(1.25)
	expect(sim.s.sold.loaf==61 and sim.s.cash==263 and sim.s.daily.wages==18 and sim.s.daily.cost==33,"restored sale and COGS")
	print("PASS checkout with active cashier, panel, background and disk reload")

func guidance():
	await reset_day()
	sim.s.bulk_seen = false
	game.sync(0)
	expect(h.goal_text.text.contains("Poğaça") and sim.s.bulk_seen,"recipe introduction")
	reload_state()
	await step(7)
	expect(h.intro_left<=0 and sim.s.bulk_seen,"intro persisted")
	sim.s.shelf = {"loaf":6,"simit":0,"pogaca":6}
	sim.s.menu.simit = false
	sim.s.profile = "simit"
	await open_bulk()
	await press("accept_bulk")
	await station("counter")
	await press("cashier")
	await press("open")
	await step(63)
	expect(h.goal_text.text.contains("Toplu sipariş bekliyor") and sim.s.phase=="open","hold closure")
	await open_bulk()
	await press("cancel_info")
	await press("cancel_bulk")
	expect(h.modal=="report" and sim.s.shelf.pogaca==6 and sim.s.daily.bulk_qty==0,"cancel held order closes")
	await press("next")
	sim.s.cash = 0
	await open_bulk()
	await press("accept_bulk")
	expect(not sim.can_rescue(),"deliverable takes priority")
	await open_bulk()
	await press("cancel_info")
	await press("cancel_bulk")
	reload_state()
	await station("store")
	expect(h.buttons.has("rescue") and not h.buttons.rescue.disabled,"rescue with unsellable pastries")
	await press("rescue")
	await station("bench")
	expect(not h.buttons.has("pogaca"),"no contract ingredients for café")
	print("PASS one-time intro, hold, cancellation, rollover and rescue")

func run():
	game = Game.new()
	game.testing = true
	root.add_child(game)
	sim = game.sim
	h = game.hud
	expect(game.store.path.begins_with("user://integration_test_"),"isolation")
	await settle()
	initial = sim.snapshot()
	await station("bench")
	expect(not h.buttons.has("pogaca") and not h.buttons.has("simit") and h.buttons.has("prepare"),"unchanged first tray")
	await press("close")
	await station("counter")
	expect(not h.buttons.has("bulk"),"no new offer at start")
	await press("close")
	initial.day = 7
	initial.tutorial = 5
	initial.sold = {"loaf":60,"simit":30}
	initial.shelf = {"loaf":3,"simit":3,"pogaca":0}
	initial.stock = {"flour":0,"yeast":0,"sesame":0,"butter":0}
	initial.cash = 208
	initial.unlocked = true
	initial.menu.simit = true
	initial.profile = "balanced"
	initial.cashier_seen = true
	initial.profile_seen = true
	initial.bulk_seen = true
	initial.bulk = Game.Sim.offer(7)
	for res in [Vector2i(1280,720),Vector2i(1600,720),Vector2i(1024,768)]:
		root.size = res
		await settle(10)
		expect(root.size==res,"dimensions")
		for lang in ["tr","en"]:
			await inspect_cards(res,lang)
	game.w.lang="tr"
	await concurrent_sale()
	await guidance()
	expect(not game.save_error,"all saves")
	print("PHASE 3 UI: ",checks-errors," / ",checks," passed")
	quit(int(errors>0))
