extends Node
## QA.pck only. The two store captures per language precede all simulated callbacks.
const PACK := "neighborhood_orders"
const BANNERS := "remove_banners"
const Market := preload("res://scripts/market_cards.gd")

class TestProvider extends RefCounted:
	signal event(raw: String)
	var commands := []
	func request(raw: String):
		commands.append(JSON.parse_string(raw).get("type"))

var game
var sim
var h
var errors := 0
var log_file: FileAccess
var ads_event := false
var lifecycle_started := false
var paused := false
var resumed := false

func _notification(what):
	if not lifecycle_started: return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		paused = true
		note("Simulator APPLICATION_PAUSED")
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		resumed = paused
		note("Simulator APPLICATION_RESUMED")

func _ready():
	call_deferred("run")

func note(message: String):
	log_file.store_line(message)
	log_file.flush()

func check(ok: bool, message: String):
	note(("PASS " if ok else "FAIL ")+message)
	if not ok:
		errors += 1
		push_error(message)

func marker(name: String, message: String):
	var file := FileAccess.open("user://ios-"+name+".txt",FileAccess.WRITE)
	file.store_string(message)
	file.close()

func native_event(raw: String):
	# Never copy receipts, purchase tokens or ad attempt IDs to public CI logs.
	var data = JSON.parse_string(raw)
	if not data is Dictionary: return
	match data.get("type"):
		"ready": note("Native environment "+str(data.get("environment")))
		"products": note("Native product count "+str(data.get("prices",{}).size()))
		"rights": note("Native entitlement count "+str(data.get("products",[]).size()))
		"banner_state": note("Banner "+str(data.get("status"))+" code="+str(data.get("code","")))
		"ads":
			ads_event = true
			note("Native ads allowed=%s privacyOptionsRequired=%s" % [data.get("allowed"),data.get("privacy")])
		"status": note("Native %s status=%s" % [data.get("action"),data.get("status")])
		"overlay": note("Native overlay="+str(data.get("active")))

func settle():
	for i in 5: await get_tree().process_frame

func capture(name: String, modal: String):
	note(name+" begin process_frame")
	await settle()
	note(name+" end process_frame, begin frame_post_draw")
	if DisplayServer.get_name() != "headless":
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
	note(name+" end frame_post_draw")
	var slot: float = game.commerce.reserve()
	var safe: Rect2 = h.area
	safe.size.y -= slot
	var content: Control = h.pause_btn if modal == "" else h.body.get_parent().get_parent().get_parent()
	check(h.modal == modal and safe.grow(1).encloses(content.get_global_rect()),
		"%s within safe area, reserved height %.1f" % [name,slot])
	if modal in ["market","report"] and game.commerce.bridge != null:
		var commerce = game.commerce
		var eligible: bool = sim.s.day >= 2 and commerce.ads_allowed and not commerce.owned(BANNERS) and commerce.banner_state not in ["failed","size"]
		check(slot > 0 if eligible else slot == 0, name+" ad slot follows availability")
	if DisplayServer.get_name() == "headless": return
	var shot := get_viewport().get_texture().get_image()
	if shot.save_png("user://ios-"+name+".png") != OK: check(false,"Screenshot "+name)
	note(name+" saved")

	if OS.has_feature("ios") and modal == "market" and not cancellation_run():
		var key := "native-"+name
		marker(key,"ready")
		var deadline := Time.get_ticks_msec()+165000
		while not FileAccess.file_exists("user://ios-"+key+"-done.txt") and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		check(FileAccess.file_exists("user://ios-"+key+"-done.txt"),name+" simulator screenshot handoff")

func run():
	game = get_tree().current_scene
	if not is_instance_valid(game): return
	log_file = FileAccess.open("user://ios-checks.txt",FileAccess.WRITE)
	note("Startup loaded=%s singleton=%s renderer=%s" % [game.loaded,Engine.has_singleton("FirinStore"),RenderingServer.get_current_rendering_method()])
	# Hosted Simulator GLES interprets shaders on CPU. Keep UIKit and game
	# frames running, but draw only the settled frame for each capture.
	RenderingServer.render_loop_enabled = false
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	# Startup has already selected the real platform bridge. Redirect all QA saves.
	game.testing = true
	game.sounds.enabled = false
	game.store = game.Saver.new("ios_capture_qa")
	h = game.hud
	sim = game.sim
	if game.commerce.bridge != null:
		game.commerce.bridge.connect("event",native_event,CONNECT_DEFERRED)
	if OS.has_feature("ios"):
		check(game.commerce.bridge != null,"FirinStore singleton")
	else:
		note("Desktop script check only, no iOS bridge")
	check(game.loaded and sim.s.day == 1 and not game.pause.native,"free first day without authentication")
	check(h.modal=="welcome" and not game.pause.active(),"live first-run tutorial")
	h.hide_card()
	if cancellation_run():
		await native_cancellations()
		finish()
		return
	await capture("first-day","")
	act("prepare","loaf")
	check(sim.s.job.is_empty() and sim.s.bench.get("left",-1) == 0,"free preparation completes")
	# Don't perform hundreds of synchronous disk writes while building the
	# temporary starting position on the simulator's main thread.
	sim.changed.disconnect(game.save_game)
	career()
	sim.changed.connect(game.save_game)
	note("Day 13 ready")
	var baseline: Dictionary = sim.snapshot()
	await native_screens()
	check(sim.restore(baseline),"return to day 13")
	await free_order()
	if game.commerce.bridge != null:
		check(not game.commerce.querying,"native product request completed")
		check(ads_event,"native advertising response")
		game.commerce.bridge.disconnect("event",native_event)
	game.commerce.shutdown()
	await simulated_checks()
	finish()

func finish():
	RenderingServer.render_loop_enabled = true
	note("Failures %d" % errors)
	log_file.close()
	marker("done" if errors == 0 else "failed","PASS" if errors == 0 else "FAIL")

func cancellation_run() -> bool:
	return OS.has_feature("ios") and OS.has_feature("simulator") and ProjectSettings.get_setting("firin_qa/dialog","") in ["buy","restore","reward","shift"]

func native_cancellations():
	# Only in a fresh signed-out simulator with Google demo units.
	var action: String = ProjectSettings.get_setting("firin_qa/dialog")
	sim.changed.disconnect(game.save_game)
	career()
	if action == "shift":
		cook("loaf")
		if not sim.s.cashier: act("cashier")
	sim.changed.connect(game.save_game)
	game.sync(0)
	await settle()
	if action == "shift":
		h.show_card("counter")
	else:
		h.shortcuts.market.pressed.emit()
	var c = game.commerce
	var deadline := Time.get_ticks_msec()+145000
	while (c.querying or c.overlay or not ads_event) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if action in ["reward","shift"]:
		var button := "reward_shift" if action == "shift" else "reward"
		if action == "shift":
			check(h.modal=="counter" and h.buttons.has("open") and not h.buttons.open.disabled,"paid checkout still available")
			await capture("staff-checkout","counter")
		else:
			press("tab_bonus")
		check(c.ads_allowed and h.buttons.has(button),"demo reward available with consent")
		if errors: return
		# Simulator only. Model a second player tap after an SDK timeout.
		# No ad content is touched and the host still requires a real impression.
		var before: Dictionary = sim.snapshot()
		for attempt in 3:
			if attempt:
				note("Google sample timed out, waiting for a fresh opt-in")
				deadline = Time.get_ticks_msec()+20000*attempt
				while Time.get_ticks_msec() < deadline: await get_tree().process_frame
			press(button)
			check(c.activity=="reward" and c.reward_kind==("shift" if action=="shift" else "daily"),"dispatched "+action+" placement")
			if errors: return
			deadline = Time.get_ticks_msec()+95000
			while (c.activity!="" or c.overlay) and Time.get_ticks_msec()<deadline:
				await get_tree().process_frame
			if c.ad_checks.get("reward") not in ["timeout","failed 5"]: return
			check(not game.pause.native and not c.earned and c.status=="unavailable"
					and sim.s.cash==before.cash and sim.s.phase==before.phase and sim.s.free_shift==before.free_shift
					and sim.s.reward_offer==before.reward_offer,"timeout keeps cash, wages and reward offer unchanged")
			if action=="shift": check(not h.buttons.open.disabled,"paid checkout after timeout")
			if errors: return
		check(false,"Google demo unit never presented")
		return
	if action == "restore": h.show_card("pause")
	var fresh: bool = c.environment == "" and not c.overlay
	if action == "restore": fresh = fresh and h.buttons.has("restore")
	if action == "buy": fresh = fresh and c.prices.has(PACK) and h.buttons.has(PACK)
	check(fresh,"StoreKit action available before first purchase")
	if not fresh: return
	await capture("before-cancel","pause" if action == "restore" else "market")
	note("User action "+action)
	press(PACK if action == "buy" else "restore")
	check(c.activity == action,action+" request dispatched")
	# A busy hosted simulator can spend minutes reading the system dialog.
	deadline = Time.get_ticks_msec()+380000
	while (c.activity != "" or c.overlay or game.pause.unfocused) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	note(action+" result "+c.status)
	check(c.activity == "" and not c.overlay and not game.pause.native and not c.owned(PACK)
		and not c.owned(BANNERS) and not sim.neighborhood_owned,action+" releases native pause without grants")
	if c.activity != "" or c.overlay: return
	deadline = Time.get_ticks_msec()+160000
	while not FileAccess.file_exists("user://ios-cancel-tapped.txt") and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	check(FileAccess.file_exists("user://ios-cancel-tapped.txt"),"system Cancel tap completed")
	if errors: return
	await capture("after-"+action,"pause" if action == "restore" else "market")
	await settle()
	check(h.modal == ("pause" if action == "restore" else "market"),"original card stays open after Cancel")
	h.back()
	await settle()
	check(not game.pause.active() and h.modal == "","back to free play after native dialogs")
	await capture("returned","")

func career():
	# Stock and progress are generated using the released game commands.
	sim.restore(game.Sim.new().snapshot())
	for day in range(1,13):
		var s: Dictionary = sim.s
		if day == 5: act("upgrade")
		if day == 7: act("hire_cashier")
		if day == 1:
			cook("loaf")
			cook("loaf")
		else:
			var rows: Dictionary = sim.production_plan()
			for item in rows:
				cook(item)
				rows[item].trays -= 1
			for item in rows:
				if rows[item].trays == 0: continue
				if s.oven.is_empty(): cook(item)
				else:
					if sim.price(item): act("buy",item)
					act("prepare",item)
			act("open")
		for tick in 300:
			if s.phase == "report": break
			if s.oven.get("left",1) <= 0 and sim.shelf_count()+6<=sim.capacity(): act("shelve")
			elif not s.bench.is_empty() and s.oven.is_empty(): act("bake")
			elif sim.reason("sell")=="": act("sell")
			else: sim.step(1.0)
		check(s.phase=="report" and sim.daily_sales()==sim.demand(),"mixed demand day "+str(day))
		if errors: return
		act("next")

func native_screens():
	for item in ["loaf","simit","pogaca"]: cook(item)
	h.flash = 0
	game.sync(0)
	note("First frame requested")
	await settle()
	var size := get_viewport().get_visible_rect().size
	check(size.x > size.y,"landscape %s safe %s" % [size,h.area])
	for lang in ["tr","en"]:
		# Use the actual device resolution for localized storefront screenshots.
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		game.w.lang = lang
		game.sync(0)
		await capture(lang+"-bakery","")
		if not sim.s.cashier: act("cashier")
		h.show_card("counter")
		if game.commerce.bridge != null:
			check(h.buttons.has("reward_shift") and h.buttons.has("open"),lang+" checkout options")
			await capture(lang+"-checkout","counter")
		h.show_card("menu")
		await capture(lang+"-menu","menu")
		h.show_card("production_plan")
		await capture(lang+"-plan","production_plan")
		h.hide_card()
		h.shortcuts.market.pressed.emit()
		check(not h.buttons.has("tab_more"),lang+" four store tabs")
		var c = game.commerce
		# StoreKit can return both products after the UMP overlay closes.
		# Keep the timeout below the runner's no-progress watchdog.
		var deadline := Time.get_ticks_msec()+145000
		note(lang+" waiting for native products and consent")
		while c.bridge != null and (c.querying or c.overlay or not ads_event) and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		if OS.has_feature("ios") and c.ads_allowed:
			note("Waiting for real demo unit callback")
			deadline = Time.get_ticks_msec()+30000
			while c.banner_state in ["","loading"] and Time.get_ticks_msec() < deadline:
				await get_tree().process_frame
			note("AdMob before screenshot: "+c.banner_state+" code="+str(c.banner_code))
		note("Store %s environment=%s prices=%s product_status=%s querying=%s" % [lang,c.environment,c.prices.keys(),c.product_status,c.querying])
		if c.bridge != null:
			check(not c.querying and not c.overlay,lang+" native query settled without active overlay")
			for key in [PACK,BANNERS]:
				if c.prices.has(key):
					check(h.buttons.has(key) and h.buttons[key].text.contains(c.prices[key]),lang+" native displayPrice "+key)
				elif not c.querying:
					check(not h.buttons.has(key) and h.buttons.has("products"),lang+" unavailable "+key+" offers retry only")
		await capture(lang+"-store","market")
		# Capture the purchase actions as well on devices with a shorter safe area.
		var products: Control = h.body.get_node("Products")
		var scroll: ScrollContainer = h.body.get_parent()
		scroll.scroll_vertical = maxi(0,ceili(products.get_rect().end.y-scroll.size.y))
		await capture(lang+"-banners","market")
		press("tab_coins")
		if c.bridge != null:
			for key in sim.COINS:
				if c.prices.has(key):
					check(h.buttons.has(key) and h.buttons[key].text.contains(c.prices[key]),lang+" coin displayPrice "+key)
				else:
					check(not h.buttons.has(key) and h.buttons.has("products"),lang+" no fake price for "+key)
		await capture(lang+"-coins","market")
		press("tab_packs")
		if OS.has_feature("ios") and lang=="tr":
			h.visit("pause")
			check(c.qa_ads and h.buttons.has("ad_debug"),"internal-only ad diagnostics")
			press("ad_debug")
			await capture("tr-ad-debug","ad_debug")
			h.back()
			h.back()
		h.visit("district","S")
		await capture(lang+"-school","district")
		h.visit("task","S1")
		await capture(lang+"-order","task")
		for i in 3: h.back()
		check(not game.pause.active() and h.modal == "" and not game.pause.panel,lang+" orders and market return to game")

	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT

func press(key: String):
	if not h.buttons.has(key) or h.buttons[key].disabled:
		check(false,"Missing enabled action "+key)
		return
	h.buttons[key].pressed.emit()

func delivery(key: String, accept := false):
	h.show_card("counter")
	h.visit("task",key)
	if accept: press("accept_order")
	press("deliver_order")
	h.hide_card()

func free_order():
	act("cashier")
	cook("loaf")
	delivery("F1",true)
	check("F1" in sim.s.stamps and sim.s.daily.order_revenue == 42,"F1 free delivery")
	for item in ["loaf","simit","pogaca"]: cook(item)
	act("open")
	game.sync(0)
	h.speed_btn.pressed.emit()
	check(sim.speed == 2,"2x speed selected")
	h.show_card("production_plan")
	var left: float = sim.s.left
	game.realtime_test = true
	await settle()
	if OS.has_feature("ios"):
		lifecycle_started = true
		marker("background-ready","ready")
		var deadline := Time.get_ticks_msec()+165000
		while not resumed and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		lifecycle_started = false
		await settle()
		check(paused and resumed and not game.pause.background and not game.pause.unfocused,
			"simulator background and foreground with live panel")
	game.realtime_test = false
	check(sim.s.left < left and game.pause.panel and not game.pause.active(),"plan keeps clock running at 2x")
	h.hide_card()
	h.speed_btn.pressed.emit()
	check(sim.speed == 1 and not game.pause.active(),"1x after closing panel")
	sim.step(sim.s.left)
	game.sync(0)
	check(sim.daily_sales() == 18 and game.pause.report,"F1 closing with 18 regular sales")
	for lang in ["tr","en"]:
		game.w.lang = lang
		h.show_card("report")
		await capture(lang+"-report","report")

func simulated_event(data: Dictionary):
	game.commerce.bridge.event.emit(JSON.stringify(data))
	await get_tree().process_frame

func simulated_checks():
	note("TEST PROVIDER ONLY from here. No StoreKit purchase or Google ad shown by these checks.")
	var c = preload("res://scripts/commerce.gd").new()
	game.commerce = c
	var provider = TestProvider.new()
	c.start(game,provider)
	await simulated_event({"type":"ads","allowed":true})
	h.visit("market")
	await simulated_event({"type":"status","action":"products","status":"offline"})
	check(h.buttons.has("products") and not h.buttons.has(PACK) and not h.buttons.has(BANNERS)
		and h.body.find_children("*","Label",true,false).any(func(label): return label.text == Market.state(game.w,"offline")),
		"mock offline explanation, retry and no purchases")
	press("products")
	await simulated_event({"type":"products","prices":{PACK:"QA",BANNERS:"QA"}})
	check(c.environment == "" and h.buttons.has(PACK),"localized product enables first purchase without environment")
	for result in ["cancelled","pending","error"]:
		var requests: int = provider.commands.count("buy")
		press(PACK)
		check(c.activity == "buy" and provider.commands.count("buy") == requests+1,"mock first buy request")
		await simulated_event({"type":"overlay","active":true})
		await simulated_event({"type":"status","action":"buy","status":result})
		await simulated_event({"type":"overlay","active":false})
		check(c.status == result and not c.owned(PACK) and not sim.neighborhood_owned and not game.pause.native,
			"mock "+result+" grants no rights, native pause cleared")
	h.visit("pause")
	press("restore")
	await simulated_event({"type":"overlay","active":true})
	await simulated_event({"type":"status","action":"restore","status":"cancelled"})
	await simulated_event({"type":"overlay","active":false})
	check(c.status == "cancelled" and not game.pause.native and not c.owned(PACK),"mock restore cancellation releases pause")
	await simulated_event({"type":"purchase","product":PACK,"token":"unbound"})
	check(not provider.commands.has("finish") and not c.owned(PACK),"unbound callback ignored")
	h.back()
	await simulated_event({"type":"products","prices":{PACK:"QA",BANNERS:"QA"}})
	press("tab_packs")
	press(PACK)
	await simulated_event({"type":"ready","environment":"mock"})
	await simulated_event({"type":"purchase","product":PACK,"token":"qa"})
	await simulated_event({"type":"purchase","product":PACK,"token":"qa"})
	await simulated_event({"type":"rights","complete":false,"products":[]})
	check(c.owned(PACK) and sim.neighborhood_owned and sim.s.store_rights.mock == [PACK],"mock replay and partial result keep one grant")
	h.back()
	press("next")
	act("cashier")
	cook("loaf")
	delivery("S1",true)
	check(sim.s.order.get("stage") == 1,"mock access S1 first delivery")
	h.show_card("production_plan")
	await capture("mock-S1","production_plan")
	h.hide_card()
	for item in ["loaf","simit","pogaca","simit"]: cook(item)
	act("open")
	sim.step(5*sim.s.interval+2.1)
	check(sim.daily_sales() == 6,"S1 second stage at six sales")
	act("shelve")
	delivery("S1")
	cook("loaf")
	sim.step(sim.s.left)
	game.sync(0)
	check("S1" in sim.s.stamps and sim.daily_sales() == 18 and sim.s.daily.order_cost == 42,"S1 second delivery and closing")
	h.visit("market")
	var cash: int = sim.s.cash
	var amount: int = sim.s.reward_offer.amount
	press("tab_bonus")
	press("reward")
	var first: String = c.attempt
	await simulated_event({"type":"closed","attempt":first})
	press("reward")
	await simulated_event({"type":"earned","attempt":first})
	check(first != "" and sim.s.cash == cash and c.attempt != first,"mock close and stale earned do not pay")
	for kind in ["earned","earned","closed"]:
		await simulated_event({"type":kind,"attempt":c.attempt})
	check(sim.s.cash == cash+amount and sim.s.reward_offer.is_empty(),"mock earned pays exactly once")
	h.visit("pause")
	press("restore")
	await simulated_event({"type":"rights","complete":true,"products":[PACK,BANNERS]})
	await simulated_event({"type":"status","action":"restore","status":"success"})
	check(c.status == "success" and c.owned(PACK) and c.owned(BANNERS) and c.reserve() == 0,"mock restore clears banner slot")
	var fresh = game.Sim.new()
	var save = game.Saver.new("ios_capture_qa")
	save.load_game(fresh)
	check(save.previous_ok and JSON.stringify(fresh.snapshot()) == JSON.stringify(sim.snapshot())
		and fresh.s.store_rights.keys() == ["mock"],"disk round trip, rights only in mock environment")
	await simulated_event({"type":"rights","complete":false,"products":[],"revoked":PACK})
	check(not c.owned(PACK) and c.owned(BANNERS),"mock revocation affects only verified product")
	h.back()
	h.back()

func act(action: String,recipe: String="loaf"):
	if not sim.act(action,recipe):
		check(false,"QA "+action+" "+sim.reason(action,recipe))
		return
	while not sim.s.job.is_empty() and sim.s.phase != "report": sim.step(sim.s.job.left)

func cook(item: String):
	if sim.price(item): act("buy",item)
	act("prepare",item)
	act("bake")
	sim.step(sim.s.oven.left)
	if sim.shelf_count()+6<=sim.capacity(): act("shelve")
