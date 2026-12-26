extends SceneTree
## Gameplay, save compatibility and live card acceptance. No user save is accessed.
const Main = preload("res://scripts/main.gd")
const Sim = Main.Sim
const B = Main.B
const Saver = Main.Saver

class Provider extends RefCounted:
	signal event(raw: String)
	var commands := []
	func request(raw: String):
		commands.append(JSON.parse_string(raw))

var checked := 0
var failures := 0
var sim := Sim.new()
var game
var h
var mock := Provider.new()
var day_two: Dictionary
var day_four: Dictionary
var last_prep: Dictionary

func _initialize():
	run.call_deferred()

func check(ok: bool, label: String):
	checked += 1
	if not ok:
		push_error("day %d %s | %s" % [sim.s.day,sim.s.phase,label])
		failures += 1

func roundtrip(label: String):
	var other := Sim.new()
	var raw := JSON.stringify(sim.snapshot(),"",true,true)
	check(other.restore(JSON.parse_string(raw)), "restore "+label)
	# Ignore the final machine digit introduced by the JSON float round-trip.
	check(JSON.stringify(other.snapshot())==JSON.stringify(sim.snapshot()), "save equality "+label)

func act(action: String, item := "loaf"):
	var ok := sim.act(action,item)
	check(ok,action+" "+item+" "+sim.reason(action,item))
	if not ok: return
	while not sim.s.job.is_empty() and sim.s.phase != "report":
		sim.step(sim.s.job.left)

func bake(item: String, place := true):
	if sim.price(item): act("buy",item)
	act("prepare",item)
	act("bake")
	sim.step(sim.s.oven.get("left",0))
	if place: act("shelve")

func career():
	check(sim.s.cash==72 and sim.price()==0 and sim.s.stock.flour==2,"starter kit")
	for day_number in range(1,14):
		var s: Dictionary = sim.s
		if failures: return
		check(s.day == day_number,"day sequence")
		if s.day == 2:
			day_two = sim.snapshot()
			check(sim.expected_orders()=={"loaf":6,"simit":6} and sim.reason("accept_order","F1")=="","day two variety")
			check(not sim.act("toggle","simit") and s.menu.simit,"menu cannot suppress simit")
			check(not sim.act("hire_cashier"),"cannot hire before 36 sales")
			act("accept_order","F1")
			bake("loaf")
			check(sim.act("deliver_order","F1",2,0) and "F1" in s.stamps,"first neighbor")
		if s.day == 4:
			day_four = sim.snapshot()
			act("upgrade")
		if s.day == 7: act("hire_cashier")
		if s.day == 10 and s.cash >= 390: act("upgrade_oven")
		if s.day == 13: last_prep = sim.snapshot()
		var items := []
		for item in sim.expected_orders(): items.append(item)
		var left := sim.production_plan()
		if day_number == 1:
			bake("loaf")
			bake("loaf")
		else:
			for key in items:
				bake(key,sim.shelf_count()+6<=sim.capacity())
				left[key].trays -= 1
			# One extra batch may wait at the oven. Others are baked during service.
			for key in items:
				if left[key].trays and s.oven.is_empty():
					bake(key,sim.shelf_count()+6<=sim.capacity())
					left[key].trays -= 1
			for key in items:
				if left[key].trays:
					if sim.price(key): act("buy",key)
					act("prepare",key)
					left[key].trays -= 1
					break
			act("open")
		if failures: return
		roundtrip("open")
		for i in 300:
			if s.phase=="report" or failures: break
			if s.oven.get("left",1) <= 0 and sim.shelf_count()+6<=sim.capacity():
				act("shelve")
				continue
			if s.oven.is_empty() and not s.bench.is_empty():
				act("bake")
			if s.oven.is_empty() and day_number > 1:
				for key in left:
					if left[key].trays:
						bake(key,false)
						left[key].trays -= 1
						break
			if not s.cashier and sim.reason("sell")=="":
				act("sell")
			else:
				sim.step(1)
		print("Day ",s.day," mix ",sim.expected_orders()," sales ",sim.daily_sales()," cash ",s.cash," waste ",s.daily.waste," profit ",sim.profit())
		check(s.phase=="report" and sim.daily_sales()==sim.demand(),"full service")
		check(sim.shelf_count()==0,"no stale shelf")
		if s.day==1: check(s.daily.purchases==0 and s.cash==144,"day one needs no purchases")
		if s.day==2: check(s.daily.simit==6 and s.daily.order_qty==6,"mixed sales and delivery")
		if s.day==3: check(s.daily.waste==6 and s.daily.waste_cost==21,"3 of each discarded at cost")
		if s.day>=7: check(s.daily.wages==B.WAGE,"single daily payroll")
		roundtrip("close")
		if failures: return
		act("next")
		roundtrip("next")

func legacy_input() -> Dictionary:
	var data := sim.snapshot()
	for key in B.INVESTMENTS: data.erase(key)
	for key in Sim.NEW_COSTS: data.daily.erase(key)
	data.erase("assistant")
	data.erase("transfer")
	return data

func economics():
	check(sim.restore(day_two),"day two")
	var old := legacy_input()
	old.unlocked = false
	old.menu.simit = false
	old.bulk = {}
	old.store_rights = {"apple_sandbox":["neighborhood_orders","remove_banners"]}
	check(sim.restore(old,9) and sim.s.menu.simit and sim.s.store_rights==old.store_rights,"v9 menu and products")
	roundtrip("after migration")
	var cash: int = sim.s.cash
	check(sim.act("wholesale","simit"),"buy wholesale")
	sim.step(sim.s.job.left)
	sim.step(sim.s.job.left)
	check(sim.s.job.stage=="carry" and sim.s.cash==cash-66 and sim.s.stock.sesame==3,"one payment and a carry")
	roundtrip("supply carry")
	check(not sim.act("wholesale","simit"),"cannot double-buy in transit")
	sim.step(sim.s.job.left)
	check(sim.s.player=="bench" and sim.s.daily.rebates==6,"stock arrives")
	bake("simit")
	bake("loaf",false)
	act("open")
	var before: int = sim.s.cash
	sim.step(B.SHIFT)
	check(sim.s.daily.waste==12 and sim.s.daily.waste_cost==42 and sim.s.oven.is_empty(),"oven and shelf waste")
	check(sim.s.cash==before-12 and sim.profit()==-48,"loss without double charge")
	roundtrip("loss")
	check(sim.restore(day_four),"day four")
	act("hire_cashier")
	check(not sim.act("hire_cashier") and not sim.act("hire_assistant"),"hire once and respect seniority")
	check(sim.s.cash==day_four.cash-125,"permanent hire price")
	act("manual")
	check(sim.opening_cost()==0,"off duty")
	act("cashier")
	bake("loaf")
	act("open")
	var mid := legacy_input()
	check(sim.restore(mid,9) and sim.s.hire_cashier and sim.s.plan==mid.plan and sim.s.service==mid.service,"v9 open cashier")
	check(sim.restore(last_prep),"small shelf")
	var small := sim.snapshot()
	small.upgraded = false
	check(sim.restore(small),"small shelf snapshot")
	bake("simit")
	bake("pogaca")
	bake("loaf",false)
	act("open")
	check(sim.expected_orders()=={"loaf":6,"simit":6,"pogaca":6} and "loaf" not in sim.s.plan.slice(0,6),"small shelf rotation preserves orders")
	sim.step(5*sim.s.interval+2.1)
	check(sim.daily_sales()==6 and sim.shelf_count()==6,"third tray fits before its first customer")
	act("shelve")
	sim.step(B.SHIFT)
	check(sim.daily_sales()==18 and not sim.s.daily.waste,"three products on small shelf")
	roundtrip("small shelf")
	check(sim.restore(last_prep),"late shift")
	check(sim.s.pastry_unlocked and sim.s.upgraded and sim.s.hire_cashier,"three recipes and cashier")
	act("mixer")
	act("shoes")
	if sim.price("loaf"): act("buy")
	act("prepare")
	check(sim.s.bench.recipe=="loaf","mixer batch")
	check(B.prep_time("loaf",sim.s.mixer)==9.0,"mixer effect")
	check(sim.act("bake"),"start moving")
	check(sim.s.job.duration<Sim.Production.travel("bench","oven",true),"faster carry")
	roundtrip("baker upgrade")
	check(sim.restore(last_prep),"staff shift")
	act("hire_assistant")
	bake("loaf")
	bake("simit",false)
	act("open")
	sim.step(0.8)
	check(sim.s.transfer>0 and not sim.act("shelve") and sim.s.daily.wages==42,"assistant exclusive transport")
	roundtrip("assistant")
	sim.step(3)
	check(sim.s.oven.is_empty() and sim.s.shelf.simit==6,"one automatic refill")
	check(sim.restore(last_prep),"décor")
	act("buy_look","sage")
	bake("loaf")
	act("open")
	check(sim.s.queue[0].left==50,"renovation earns patience")
	roundtrip("decorated")

func mastery():
	check(sim.restore(last_prep),"mastery prep")
	var cash: int = sim.s.cash
	act("busy_day")
	act("accept_bulk")
	bake("pogaca")
	act("deliver_bulk")
	for key in ["loaf","simit","pogaca"]: bake(key)
	bake("loaf",false)
	act("buy","simit")
	act("prepare","simit")
	act("open")
	sim.step(47.1)
	act("shelve")
	act("bake")
	act("buy","pogaca")
	act("prepare","pogaca")
	sim.step(101.1 - (B.SHIFT-sim.s.left))
	act("shelve")
	act("bake")
	sim.step(155.1 - (B.SHIFT-sim.s.left))
	act("shelve")
	sim.step(sim.s.left)
	check(sim.s.mastery_day==13 and sim.daily_sales()==24 and sim.s.daily.bulk_qty==6,"mastery earned at closing")
	check(sim.s.daily.revenue==282 and sim.s.daily.waste==12 and sim.s.daily.waste_cost==48,"mastery fire ledger")
	check(sim.s.cash==cash+66 and sim.profit()==66,"mastery profit includes waste once")
	print("Mastery ",sim.s.mastery_day," sales ",sim.daily_sales()," cafe ",sim.s.daily.bulk_qty," waste ",sim.s.daily.waste_cost," profit ",sim.profit())
	roundtrip("mastery")
	var legacy := legacy_input()
	legacy.shelf = {"loaf":4,"simit":4,"pogaca":4}
	check(sim.restore(legacy,9) and sim.shelf_count()==12 and sim.s.daily.waste==0,"no retroactive disposal")
	act("next")
	check(sim.shelf_count()==12 and sim.s.mastery_day==13,"legacy goods and mastery intact")
	roundtrip("day after migration")

func frames(n:=3):
	for i in n: await process_frame

func press(key):
	if h.buttons.has(key) and not h.buttons[key].disabled:
		h.buttons[key].pressed.emit()
	else: check(false,"button "+key)

func send(event):
	mock.event.emit(JSON.stringify(event))
	await frames()

func ui():
	game=Main.new()
	game.testing=true
	game.test_provider=mock
	root.add_child(game)
	await frames()
	h=game.hud
	sim=game.sim
	check(h.modal=="welcome" and not game.pause.active(),"welcome")
	press("start")
	press("prepare")
	h.station("bench")
	check(h.modal=="bench" and not game.pause.active(),"prep live")
	game.set_process(false)
	game.realtime_test=true
	game.pause.unfocused=false
	var timer: float = sim.s.job.left
	game._process(0.2)
	check(sim.s.job.left<timer,"real clock inside card")
	for i in 70: game._process(0.2)
	check(h.buttons.has("bake") and sim.s.bench.left==0,"card updates as dough finishes")
	press("bake")
	sim.step(3.0)
	h.station("oven")
	game._process(0.2)
	check(h.progress.value>0 and h.countdown.text!="","live baking progress")
	h.hide_card()
	h.back()
	timer=sim.s.oven.left
	game._process(0.2)
	check(game.pause.manual and timer==sim.s.oven.left,"manual pause")
	press("resume")
	game._process(0.2)
	check(sim.s.oven.left<timer,"resume")
	check(sim.restore(day_two),"UI day 2")
	game.sync(0)
	for key in ["business","team","district","market"]:
		h.shortcuts[key].pressed.emit()
		check(h.modal==key and not game.pause.active(),"direct "+key)
		h.back()
		check(h.modal=="","back "+key)
	h.menu_btn.pressed.emit()
	check(not h.buttons.simit.disabled and h.buttons.pogaca.disabled,"recipe locks")
	press("simit")
	check(h.modal=="bench" and h.recipe=="simit","direct recipe")
	h.hide_card()
	bake("loaf")
	bake("simit")
	act("open")
	game.sync(0)
	sim.toggle_speed()
	for id in ["menu","bench","oven","shelf","store","counter","production_plan","market","district","business","team"]:
		h.show_card(id)
		timer=sim.s.left
		game._process(0.2)
		check(is_equal_approx(timer-sim.s.left,0.4) and not game.pause.active(),"2x "+id)
	h.show_card("counter")
	var stale_sale: Callable = h.buttons.sell.pressed.get_connections()[0].callable
	sim.step(46)
	game.sync(0)
	check(h.customer_id!=1,"expired queue head replaced")
	stale_sale.call()
	check(sim.s.job.is_empty(),"a stale sale cannot serve the next customer")
	press("sell")
	check(sim.s.job.get("action")=="sell","live sale works")
	sim.step(4)
	h.show_card("market")
	sim.step(B.SHIFT)
	game.sync(0)
	check(h.modal=="report" and game.pause.report and h.trail.is_empty(),"report replaces card")
	press("next")
	check(not game.pause.active(),"next day")
	check(sim.restore(last_prep),"late UI")
	game.sync(0)
	# Isolate commerce tests without a production bridge or ad impressions.
	h.show_card("market")
	await send({"type":"ready","environment":"mock"})
	await send({"type":"products","prices":{"neighborhood_orders":"QA1","remove_banners":"QA2"}})
	await send({"type":"ads","allowed":true,"privacy":true})
	press("tab_bonus")
	var c=game.commerce
	check(not c.placement.is_empty() and h.buttons.has("reward"),"banner slot and rewarded affordance")
	for language in ["tr","en"]:
		game.w.lang=language
		h.area=Rect2(36,15,888,675)
		h.hit=108
		h.show_card("market")
		await frames(6)
		var content: Control = h.body.get_parent().get_parent().get_parent()
		var safe: Rect2 = h.area
		safe.size.y -= c.reserve()
		check(safe.grow(2).encloses(content.get_global_rect()),language+" store excludes banner")
		check(h.buttons.reward.get_global_rect().end.x<=safe.end.x,language+" reward in view")
	h.layout()
	await send({"type":"banner_state","status":"failed"})
	check(c.banner_state=="failed","no silent iOS banner failure")
	var cash: int = sim.s.cash
	var amount: int = sim.s.reward_offer.amount
	press("reward")
	var attempt: String = c.attempt
	await send({"type":"closed","attempt":attempt})
	check(sim.s.cash==cash and not game.pause.native,"unearned close")
	press("reward")
	attempt=c.attempt
	await send({"type":"earned","attempt":attempt})
	await send({"type":"earned","attempt":attempt})
	await send({"type":"closed","attempt":attempt})
	check(sim.s.cash==cash+amount and not game.pause.native,"single reward")
	await send({"type":"purchase","product":"remove_banners","token":"qa"})
	check(c.placement.is_empty() and c.reserve()==0,"remove banners")
	await send({"type":"purchase","product":"neighborhood_orders","token":"qa2"})
	check(sim.neighborhood_owned,"pack")
	h.hide_card()
	check(not game.save_error,"durable save")
	for lang in ["tr","en"]:
		game.w.lang=lang
		for width in [960,1280,1560]:
			root.size=Vector2i(width,720)
			await frames(3)
			game._resize()
			h.area=Rect2(25,15,width-50,675)
			h.hit=108
			for btn in [h.menu_btn,h.speed_btn,h.pause_btn]+h.shortcuts.values():
				btn.custom_minimum_size.y = 108
			game.sync(0)
			await frames()
			for corner in [Vector3(-6.1,3.81,-4.15),Vector3(6.07,-0.49,5.83)]:
				var projected: Vector2 = game.camera.unproject_position(corner)
				check(root.get_visible_rect().has_point(projected),"camera edge "+str(width)+" "+str(projected))
			for station in h.pins:
				var pin: Rect2 = h.pins[station].pin.get_global_rect()
				check(h.area.encloses(pin),"pin in area "+str(width)+" "+station)
				for shortcut in h.shortcuts.values()+[h.menu_btn,h.speed_btn,h.pause_btn,h.wallet]:
					check(not pin.intersects(shortcut.get_global_rect()),"%s %d overlap %s %s vs %s" % [lang,width,station,pin,shortcut.get_global_rect()])
			for id in ["welcome","business","team","district","market","menu","store","counter","shelf","bench","oven","pause","production_plan","mastery"]:
				h.show_card(id)
				await frames(6)
				var card: Control=h.body.get_parent().get_parent().get_parent()
				for btn in h.buttons.values():
					var scroll: ScrollContainer = h.body.get_parent()
					if h.body.is_ancestor_of(btn):
						check(btn.size.y<=scroll.size.y and btn.get_global_rect().end.x<=scroll.get_global_rect().end.x+1,"%s %s %s clipped %s / %s" % [lang,id,btn.text,btn.get_global_rect(),scroll.get_global_rect()])
					else:
						check(h.area.grow(2).encloses(btn.get_global_rect()),"fixed "+id+" "+btn.text)
				check(h.area.grow(2).encloses(card.get_global_rect()),"fit %s %d %s %s" % [lang,width,id,card.get_global_rect()])
			h.hide_card()
	game.queue_free()
	await frames()

func run():
	career()
	if not failures: economics()
	if not failures: mastery()
	if not failures: await ui()
	print("BUILD2 checks ",checked," failures ",failures)
	quit(int(failures>0))
