extends "res://tests/rc3_live.gd"
## Local only. Reuse the live shift and stub bridge without starting native services.
const B := Sim.B

func prep(sales := 48) -> Dictionary:
	var d := Sim.new().snapshot()
	d.day = 8
	d.sold.loaf = sales
	d.unlocked = true
	d.menu.simit = true
	d.bulk = Sim.offer(d.day)
	d.cash = 500
	d.reward_offer = {"day":2,"amount":12,"id":"kept-offer"}
	d.store_rights = {"apple_sandbox":["neighborhood_orders"]}
	return d

func investments():
	var old := prep()
	for key in ["wrapping","tray_cart"]: old.erase(key)
	check(sim.restore(old,10) and not sim.s.wrapping and not sim.s.tray_cart, "migrate v10")
	check(sim.s.reward_offer == old.reward_offer and sim.s.store_rights == old.store_rights, "keep rights and offer")
	for key in ["wrapping","tray_cart"]:
		var spec: Dictionary = B.INVESTMENTS[key]
		check(sim.restore(prep(spec.sales-1)) and sim.reason(key)=="locked" and not sim.act(key),key+" locked")
		var d := prep(spec.sales)
		d.cash = spec.cost-1
		check(sim.restore(d) and not sim.act(key) and sim.s.cash == d.cash,key+" insufficient funds")
		d.cash += 1
		check(sim.restore(d) and sim.act(key) and sim.s.cash == 0,key+" exact price and sales")
		check(not sim.act(key) and sim.s.daily.investment == spec.cost and sim.profit() == 0,key+" no double charge")
		var again := Sim.new()
		check(again.restore(JSON.parse_string(JSON.stringify(sim.snapshot()))) and again.s[key],key+" v11 round trip")
		var corrupt := sim.snapshot()
		corrupt[key] = 1
		check(not again.restore(corrupt),key+" non-boolean refused")
	var times := []
	for gear in [false,true]:
		var d := prep()
		d.player = "oven"
		d.oven = {"recipe":"loaf","left":0.0,"rescue":false}
		d.shelf.simit = 6
		check(sim.restore(d),"manual initial")
		if gear: check(sim.act("wrapping") and sim.act("tray_cart"),"buy both")
		check(sim.act("shelve") and sim.s.job.stage == "carry","manual transfer")
		if not gear: check(not sim.act("tray_cart"),"no change mid-transfer")
		times.append(sim.s.job.left)
		sim.step(sim.s.job.left)
		check(sim.act("open") and sim.act("sell"),"manual sale")
		if sim.s.job.stage=="walk": sim.step(sim.s.job.left)
		check(is_equal_approx(sim.s.job.left,0.6 if gear else 0.8),"manual work duration")
		check(Sim.new().restore(sim.snapshot()),"manual work reload")
	check(is_equal_approx(times[1],0.75*times[0]),"manual transfer duration")
	var staff := prep()
	staff.sold = {"loaf":80,"simit":60,"pogaca":60}
	staff.menu.pogaca = true
	staff.pastry_unlocked = true
	staff.profile = "balanced"
	staff.busy_unlocked = true
	staff.shelf.loaf = 6
	staff.oven = {"recipe":"simit","left":0.0,"rescue":false}
	staff.merge({"hire_cashier":true,"cashier":true,"hire_assistant":true,"assistant":true},true)
	check(sim.restore(staff) and sim.act("wrapping") and sim.act("tray_cart") and sim.act("open"),"staffed opening")
	sim.step(0.1)
	check(is_equal_approx(sim.s.service.get("left",-1),1.4) and is_equal_approx(sim.s.transfer,2.0),"cashier and assistant duration")
	check(Sim.new().restore(sim.snapshot()),"staffed timers reload")
	sim.step(2.11)
	check(sim.s.shelf.loaf == 5 and sim.s.shelf.simit == 6 and sim.daily_sales() == 1,"stock once")

# Deliver the finger and its emulated pointer through the actual GUI path.
# Godot 4.7 ScrollContainer uses the pointer, 4.8 uses screen drag events.
func touch(pos: Vector2, down: bool):
	var t := InputEventScreenTouch.new()
	t.position = pos
	t.pressed = down
	root.push_input(t,true)
	var e := InputEventMouseButton.new()
	e.device = -1
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = pos
	e.global_position = pos
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	root.push_input(e,true)

func drag(pos: Vector2, delta: Vector2):
	var t := InputEventScreenDrag.new()
	t.position = pos
	t.relative = delta
	t.screen_relative = delta
	root.push_input(t,true)
	var e := InputEventMouseMotion.new()
	e.device = -1
	e.position = pos
	e.global_position = pos
	e.relative = delta
	e.screen_relative = delta
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e,true)

func gestures(seed: Dictionary):
	reset_card(seed,"district")
	await frames(6)
	var sc: ScrollContainer = h.body.get_parent()
	var btn: Button = h.buttons.F1
	var at := btn.get_global_rect().get_center()
	check(btn.size.x < sc.size.x / 3 and btn.size.y >= h.hit,"compact row action")
	touch(at,true)
	check(btn.button_pressed,"finger starts inside button")
	for i in 4:
		at.y -= 10
		drag(at,Vector2(0,-10))
	check(h.scrolling and sc.scroll_vertical > 0 and not btn.button_pressed,"drag cancels tap")
	for i in 10: game._process(0.2)
	check(sim.s.cash == seed.cash+9 and h.body.get_parent() == sc,"no rebuild mid-drag on sale")
	var offset := sc.scroll_vertical
	touch(at,false)
	await frames(10)
	check(h.modal=="district" and not h.scrolling and h.body.get_parent().scroll_vertical==offset,"release in same row")
	if h.modal!="district": return
	at = h.buttons.F1.get_global_rect().get_center()
	touch(at,true)
	drag(at+Vector2(0,3),Vector2(0,3))
	touch(at+Vector2(0,3),false)
	check(h.modal=="task" and h.mission=="F1","slight jitter still taps")
	h.back()
	await frames(7)
	check(h.modal=="district" and h.body.get_parent().scroll_vertical==offset,"return to same row")

func marketplace(seed: Dictionary):
	reset_card(seed,"market")
	await send({"type":"ready","environment":"mock"})
	await send({"type":"products","prices":{"neighborhood_orders":"₺249,99","remove_banners":"₺119,99",
		"coins_150":"₺59,99","coins_500":"₺199,99","coins_1200":"₺399,99"}})
	await send({"type":"ads","allowed":false,"privacy":true,"issue":"consent"})
	check(not h.buttons.has("tab_more") and not h.buttons.has("restore"),"four shop tabs only")
	h.visit("pause")
	check(h.buttons.has("policy") and h.buttons.has("privacy") and h.buttons.has("restore") and not h.buttons.has("retry_ads")
			and not h.buttons.has("ad_debug"),"player options only")
	var before: int = provider.count("consent")
	c.request("retry_ads")
	check(before == provider.count("consent") and c.reserve() == 0,"no manual retry or slot")
	h.back()
	await send({"type":"products","prices":{"neighborhood_orders":"₺249,99","remove_banners":"₺119,99","coins_150":"₺59,99","coins_500":"₺199,99","coins_1200":"₺399,99"}})
	press("tab_bonus")
	check(not h.buttons.has("reward") and sim.s.reward_offer == seed.reward_offer,"wait keeps offer")
	# Completing the consent check while a drag is being handled must
	# not put a native view on top of the still unresized menu.
	h.body.get_parent().scroll_started.emit()
	await send({"type":"ads","allowed":true,"privacy":true})
	check(c.placement.is_empty(),"defer banner until layout can change")
	h.body.get_parent().scroll_ended.emit()
	await frames(6)
	check(c.reserve()>0 and not c.placement.is_empty(),"reserve after permission")
	var stale_reward: Button = h.buttons.reward
	press("tab_packs")
	var stale_buy: Button = h.buttons.remove_banners
	h.visit("pause")
	var stale_restore: Button = h.buttons.restore
	h.back()
	press("tab_gear")
	for btn in [stale_buy,stale_reward,stale_restore]: btn.pressed.emit()
	check(provider.count("buy")==0 and provider.count("restore")==0 and provider.count("reward")==0
		and c.activity=="","ignore delayed service taps after tab switch")
	for language in ["tr","en"]:
		game.w.lang = language
		for width in [888,1120,1480]:
			h.area = Rect2(32,16,width,642)
			h.hit = 108
			h.redraw_card() # A changed safe area can legitimately replace the banner.
			var start: int = provider.count("banner")
			for page in ["packs","coins","gear","bonus"]:
				press("tab_"+page)
				await frames(6)
				var sc: ScrollContainer = h.body.get_parent()
				var panel: Control = sc.get_parent().get_parent()
				var safe: Rect2 = h.area
				safe.size.y -= c.reserve()
				var tag := "%s %d %s" % [language,width,page]
				check(safe.grow(2).encloses(panel.get_global_rect()),tag+" panel in safe area")
				check(h.body.size.x <= sc.size.x+1 and sc.size.y >= h.hit,tag+" body width fits and one control is visible")
				for id in ["tab_packs","tab_coins","tab_gear","tab_bonus","close"]:
					var rect: Rect2 = h.buttons[id].get_global_rect()
					check(safe.encloses(rect) and rect.size.y >= h.hit,tag+" "+id)
				for id in ["neighborhood_orders","remove_banners","wrapping","tray_cart","reward","restore","coins_150","coins_500","coins_1200"]:
					if h.buttons.has(id):
						var rect: Rect2 = h.buttons[id].get_global_rect()
						check(sc.get_global_rect().grow(1).encloses(rect),tag+" action in first view "+id)
				check(not h.buttons.has("ad_debug") and not h.buttons.has("retry_ads"),tag+" no diagnostics")
				check(not game.pause.active(),tag+" stays live")
			check(provider.count("banner") == start,"no new ad request for tab change")
	var banners: int = provider.count("banner")
	await send({"type":"banner_state","status":"failed","code":3})
	for i in 3: h.redraw_card()
	check(c.reserve()==0 and c.placement.is_empty() and not h.buttons.has("retry_ads")
			and provider.count("banner")==banners,"release empty area without request loop")
	h.hide_card()
	h.visit("market")
	check(provider.count("banner")==banners+1,"fresh placement on next visit")
	h.hide_card()
	check(sim.restore(prep()),"gear prep")
	game.sync(0)
	h.visit("market")
	press("tab_gear")
	var stale: Button = h.buttons.wrapping
	press("tab_packs")
	stale.pressed.emit()
	check(sim.s.cash == 500 and not sim.s.wrapping,"late tap cannot spend after tab switch")
	press("tab_gear")
	press("wrapping")
	press("tray_cart")
	check(sim.s.wrapping and sim.s.tray_cart and sim.s.cash == 260 and sim.s.daily.investment == 240,
		"buy both with coins")
	check(not h.buttons.has("wrapping") and not h.buttons.has("tray_cart") and provider.count("buy")==0,
		"owned gear has no store or repeat transaction")
	h.hide_card()
	h.visit("district","W")
	await frames(6)
	h.body.get_parent().scroll_vertical = 80
	var saved_offset: int = h.body.get_parent().scroll_vertical
	press("W1")
	press("market")
	h.visit("pause")
	press("restore")
	check(c.activity=="restore" and provider.count("restore")==1,"restore from pause")
	await send({"type":"rights","products":["neighborhood_orders"],"complete":true})
	await send({"type":"status","action":"restore","status":"success"})
	h.back()
	press("tab_packs")
	press("district")
	press("S2")
	check(h.mission=="S2" and h.modal=="task","newly restored pack opens a second task")
	for i in 3: h.back()
	check(h.modal=="task" and h.mission=="W1","return to original task")
	h.back()
	await frames(6)
	check(h.modal=="district" and h.chapter=="W" and saved_offset>0
		and h.body.get_parent().scroll_vertical==saved_offset,"original chapter and position")

func recovery_and_qa(seed: Dictionary):
	var old := seed.duplicate(true)
	old.erase("tray_cart")
	old.erase("wrapping")
	old.store_rights = {"mock":["neighborhood_orders"]}
	check(sim.restore(old,10) and sim.s.service == seed.service and sim.s.oven == seed.oven
			and sim.s.bench == seed.bench and sim.s.reward_offer == seed.reward_offer,"v10 mid-shift")
	h.hide_card()
	game.sync(0)
	h.visit("market")
	await send({"type":"products","prices":{"neighborhood_orders":"₺249,99","remove_banners":"₺119,99"}})
	await send({"type":"ads","allowed":false,"privacy":true,"issue":"consent"})
	await send({"type":"ad_qa","key":"can_request","value":"yes"})
	await send({"type":"ad_qa","key":"ump","value":"error 4"})
	await send({"type":"ad_qa","key":"sdk","value":"blocked"})
	check(not c.ads_allowed and c.reserve()==0 and not h.buttons.has("ad_debug")
			and not h.buttons.has("retry_ads"),"can_request observation never starts ads")
	check(not h.buttons.has("neighborhood_orders") and h.buttons.has("district")
			and h.buttons.has("remove_banners"),"owned pack and independent banner product")
	press("district")
	check(h.modal=="district" and h.chapter=="S","owned pack opens school")
	h.back()
	h.visit("pause")
	check(h.buttons.has("ad_debug") and h.buttons.has("retry_ads"),"only QA options expose diagnostics and retry")
	press("ad_debug")
	check(h.modal=="ad_debug" and c.ad_checks.ump=="error 4" and c.ad_checks.sdk=="blocked","configuration diagnostic")
	h.back()
	var requests: int = provider.count("consent")
	# The placement is retried once on re-entry.
	c.request("retry_ads")
	check(provider.count("consent") == requests,"no duplicate retry while consent request pending")
	await send({"type":"ads","allowed":true,"privacy":true})
	h.back()
	check(c.banner_state=="loading" and c.reserve() > 0,"recovered banner")
	await send({"type":"banner_state","status":"visible"})
	press("tab_bonus")
	check(h.buttons.has("reward") and c.banner_state=="visible","recovered reward offer")

func run():
	investments()
	Input.emulate_touch_from_mouse = true
	root.size = Vector2i(1560,720)
	game.testing = true
	game.test_provider = provider
	root.add_child(game)
	await frames()
	game.set_process(false)
	game.realtime_test = true
	game.pause.unfocused = false
	h.area = Rect2(25,15,1200,655)
	h.hit = 108
	var seed := shift()
	await gestures(seed)
	await marketplace(seed)
	await recovery_and_qa(seed)
	game.queue_free()
	await frames()
	print("Store and touch: ",checks," checks, ",failures," failures")
	quit(int(failures>0))
