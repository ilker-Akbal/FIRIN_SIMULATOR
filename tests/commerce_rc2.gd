extends "res://tests/cards_rc1.gd"
const Career = preload("res://tests/neighborhood_logic.gd")
const P = "neighborhood_orders"
const R = "remove_banners"

class Provider extends RefCounted:
	signal event(raw: String)
	var messages: Array = []
	func request(raw: String):
		messages.append(JSON.parse_string(raw))
	func count(kind: String) -> int:
		return messages.filter(func(m):return m.type==kind).size()

var fake := Provider.new()
var c
var clip := ""
var frame := 0

func send(message: Dictionary):
	fake.event.emit(JSON.stringify(message))
	await settle(4)

func providers():
	await send({"type":"ready","environment":"mock"})
	await send({"type":"ads","allowed":true,"privacy":true})
	await prices()

func prices():
	await send({"type":"products","prices":{P:"QA · A",R:"QA · B"}})

func reach(id: String):
	var button: Button = h.buttons[id]
	if h.body.is_ancestor_of(button):
		h.body.get_parent().ensure_control_visible(button)
		await settle(3)

func activate_key(id: String):
	if not h.buttons.has(id):
		expect(false,"unavailable "+id+" in "+h.modal)
		return
	await reach(id)
	await press(id)
	await settle(3)

func buy(id: String):
	await activate_key(id)
	expect(c.activity=="buy" and c.placement.is_empty(),"payment hides banner")
	await send({"type":"purchase","product":id,"token":"test-"+id})
	expect(c.owned(id) and c.activity=="","verified test purchase "+id)

func begin():
	await activate_key("reward")
	expect(c.attempt != "" and c.placement.is_empty(),"exclusive attempt")
	return c.attempt

func reload_disk():
	var fresh = Game.Saver.new()
	fresh.path = game.store.path
	var loaded = Game.Sim.new()
	fresh.load_game(loaded)
	expect(fresh.status=="" and JSON.stringify(sim.snapshot())==JSON.stringify(loaded.snapshot()),"durable round trip")
	return loaded

func initialize(provider=true):
	game = Game.new()
	game.testing = true
	if provider: game.test_provider = fake
	root.add_child(game)
	sim = game.sim
	h = game.hud
	c = game.commerce
	await settle()
	game.pause.unfocused = false
	c.lifecycle(false)

func integration():
	await escape()
	expect(not h.buttons.has("market"),"day one")
	await escape()
	initial = Career.career(true).snapshot()
	await reset_day()
	await escape()
	await activate_key("market")
	expect(fake.count("consent")==1 and c.querying and c.placement.is_empty(),"load without ads")
	await send({"type":"status","action":"consent","status":"offline"})
	await send({"type":"status","action":"products","status":"offline"})
	expect(fake.count("consent")==1 and c.prices.is_empty(),"no consent retry loop")
	await activate_key("products")
	# Replay a batch in the same frame, including three redraws before layout.
	for message in [{"type":"ready","environment":"mock"},{"type":"ads","allowed":true},{"type":"rights","products":[],"complete":true}]:
		fake.event.emit(JSON.stringify(message))
	await settle(4)
	await providers()
	expect(not c.placement.is_empty() and h.buttons.has("privacy"),"eligible after consent")
	await activate_key("privacy")
	await send({"type":"overlay","active":true})
	await escape()
	expect(game.pause.native and h.modal=="market","native sheet owns pause")
	await send({"type":"overlay","active":false})
	await send({"type":"status","action":"privacy","status":"success"})
	for product in [P,R]:
		for result in ["pending","cancelled","error","offline"]:
			await activate_key(product)
			await send({"type":"status","action":"buy","status":result})
			expect(not c.owned(product) and c.status==result,product+" "+result)
		await send({"type":"purchase","product":"unknown","token":"x"})
		game.store.blocked = true
		var count := fake.count("finish")
		await send({"type":"purchase","product":product,"token":"unsaved"})
		expect(fake.count("finish")==count and not c.owned(product),"no finish before save")
		game.store.blocked = false
		h.redraw_card()
		await settle()
		await buy(product)
		await send({"type":"purchase","product":product,"token":"test-"+product})
		expect(sim.s.store_rights.mock.count(product)==1,"duplicate entitlement")
		reload_disk()
	expect(c.placement.is_empty() and c.reserve()==0,"no banner")
	await send({"type":"rights","complete":false,"products":[]})
	expect(c.owned(P) and c.owned(R),"retain on incomplete refresh")
	await send({"type":"ready","environment":"apple_sandbox"})
	await send({"type":"rights","complete":true,"products":[P,R]})
	for env in ["apple","play","play_test"]:
		await send({"type":"ready","environment":env})
		expect(not c.owned(P) and not c.owned(R),"no sandbox carryover "+env)
	await send({"type":"ready","environment":"mock"})
	await send({"type":"rights","complete":true,"products":[]})
	expect(not sim.neighborhood_owned and c.reserve()>0,"revoke future jobs")
	await escape()
	await send({"type":"ads","allowed":true})
	expect(game.pause.manual and c.placement.is_empty(),"late ad hidden")
	await escape()
	print("IAP mock: both products, blocked write, replay, restore environments, revocation, manual pause OK")

func reward_cases():
	var model = L.prepare_reference()
	L.open_reference(model)
	L.finish_reference(model)
	model.step(1.1)
	initial = model.snapshot()
	await reset_day()
	expect(sim.s.cash==366 and sim.s.closing_cash==366 and sim.profit()==114,"controlled reference")
	await activate_key("market")
	await prices()
	var first = await begin()
	c.request("reward")
	await send({"type":"closed","attempt":first})
	await send({"type":"earned","attempt":first})
	for result in ["unavailable","no_fill","offline","error"]:
		var id = await begin()
		await send({"type":"status","action":"reward","status":result,"attempt":id})
		expect(sim.s.cash==366 and c.activity=="" and not sim.s.reward_offer.is_empty(),result)
	var bad = await begin()
	game.store.blocked = true
	await send({"type":"earned","attempt":bad})
	await send({"type":"closed","attempt":bad})
	game.store.blocked = false
	h.redraw_card()
	await settle()
	expect(sim.s.cash==366 and sim.s.reward_paid_day==0,"write blocked")
	game.save_game()
	var id = await begin()
	var killed = reload_disk()
	expect(killed.s.reward_offer.amount==24 and killed.s.cash==366,"kill before earned")
	await send({"type":"earned","attempt":first})
	await send({"type":"closed","attempt":"wrong"})
	expect(c.attempt==id and sim.s.cash==366,"ignore stale")
	await send({"type":"earned","attempt":id})
	var paid = reload_disk()
	expect(paid.s.cash==390 and paid.s.reward_offer.is_empty() and paid.s.closing_cash==366 and paid.profit()==114,"kill after earned before close")
	await send({"type":"earned","attempt":id})
	await send({"type":"closed","attempt":id})
	await send({"type":"earned","attempt":id})
	await escape()
	expect(h.modal=="report" and sim.s.cash==390 and sim.profit()==114,"immutable close")
	await shot("rc2-366-390")
	await activate_key("next")
	initial = model.snapshot()
	await reset_day()
	await activate_key("next")
	await escape()
	await activate_key("market")
	await prices()
	id = await begin()
	await send({"type":"earned","attempt":id})
	await send({"type":"closed","attempt":id})
	expect(sim.s.daily.ad_cash==24 and sim.s.daily.ad_source==initial.day and sim.s.cash==390,"next day reward")
	reload_disk()
	await escape()
	await escape()
	print("Reward mock: no-fill, cancellation, stale, duplicate, failed write, restart before & after earned; 366 -> 390, closing 366, profit 114")

func lifecycle():
	var model = Career.career()
	Career._job(model,"cashier")
	Career._cook(model,"loaf")
	if model.price("loaf"): Career._job(model,"buy","loaf")
	Career._job(model,"prepare","loaf")
	Career._job(model,"bake")
	Career._job(model,"open")
	model.step(model.s.arrival+0.1)
	initial = model.snapshot()
	await reset_day()
	sim.toggle_speed()
	expect(sim.speed==2 and not sim.s.service.is_empty() and not sim.s.oven.is_empty(),"2x cashier & oven")
	var frozen_at = [sim.s.oven.left,sim.s.service.left,sim.s.left,sim.daily_sales()]
	await escape()
	await activate_key("market")
	await prices()
	var id = await begin()
	await send({"type":"overlay","active":true})
	game.realtime_test = true
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await send({"type":"earned","attempt":id})
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await send({"type":"closed","attempt":id})
	await send({"type":"overlay","active":false})
	expect(game.pause.manual and game.pause.panel and not game.pause.native and sim.speed==2,"owners after resume")
	expect(frozen_at == [sim.s.oven.left,sim.s.service.left,sim.s.left,sim.daily_sales()] and sim.s.daily.ad_cash==12,"unchanged service")
	game.realtime_test = false
	await escape()
	await escape()
	var balance: int = sim.s.cash
	await step(sim.s.service.left+0.05)
	print("Cash before=",balance," after=",sim.s.cash," sales=",sim.daily_sales()," start=",initial.cash)
	expect(sim.daily_sales()==frozen_at[3]+1 and sim.s.cash==initial.cash+12+7,"one sale one award")
	print("2x + oven + service + store + overlay + background + return: one sale, one reward")

func sizes():
	initial = Career.career().snapshot()
	await reset_day()
	for size in [Vector2i(1024,768),Vector2i(1600,720)]:
		root.size = size
		await settle(8)
		for lang in ["tr","en"]:
			game.w.lang = lang
			h.area = Rect2(Vector2(41,12),root.get_visible_rect().size-Vector2(82,36))
			h.hit = 108
			await escape()
			fit("pause")
			await activate_key("market")
			await prices()
			fit("market")
			var safe := Rect2(h.area)
			var card: Rect2 = h.body.get_parent().get_parent().get_parent().get_global_rect()
			expect(card.end.y < safe.end.y-c.reserve()+2,"banner gap")
			await activate_key("district")
			fit("district")
			for chapter in ["F","S","W","G"]:
				await activate_key("chapter_"+chapter)
				fit("district")
				await activate_key(chapter+("3" if chapter=="F" else "4"))
				fit("task")
				await escape()
			await activate_key("memories")
			fit("memories")
			for k in 4: await escape()
	h.layout()
	game.w.lang = "tr"

func run():
	await initialize()
	await integration()
	await reward_cases()
	await lifecycle()
	await sizes()
	print("Commerce rendered + mock: ",checks-errors,"/",checks,"; errors=",errors)
	quit(int(errors>0))
