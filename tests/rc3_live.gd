extends SceneTree
## Real HUD and game clock with deterministic frame deltas and a local event provider.
const Main := preload("res://scripts/main.gd")
const Sim := Main.Sim
const CARDS := ["bench","oven","shelf","counter","store","menu","business","team",
	"district","task","market","production_plan"]

class Provider extends RefCounted:
	signal event(raw: String)
	var commands := []
	func request(raw: String):
		commands.append(JSON.parse_string(raw))
	func count(kind: String) -> int:
		return commands.filter(func(item): return item.type == kind and item.get("show", true)).size()

var provider := Provider.new()
var game := Main.new()
var sim = game.sim
var h = game.hud
var c = game.commerce
var checks := 0
var failures := 0

func _initialize():
	run.call_deferred()

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func frames(count := 3):
	for i in count: await process_frame

func send(event: Dictionary):
	provider.event.emit(JSON.stringify(event))
	await frames()

func press(key: String):
	if not h.buttons.has(key) or h.buttons[key].disabled:
		check(false, "missing active button " + key)
		return
	h.buttons[key].pressed.emit()

func shift() -> Dictionary:
	# Let the queue grow until the assistant stocks the missing first recipe.
	var d := Sim.new().snapshot()
	d.day = 20
	d.sold = {"loaf":80,"simit":60,"pogaca":60}
	d.menu = {"loaf":true,"simit":true,"pogaca":true}
	d.unlocked = true
	d.pastry_unlocked = true
	d.busy_unlocked = true
	d.profile = "balanced"
	d.bulk = Sim.offer(d.day)
	d.upgraded = true
	d.shoes = true
	d.hire_cashier = true
	d.cashier = true
	d.hire_assistant = true
	d.assistant = true
	d.shelf.simit = 6
	d.oven = {"recipe":"loaf","left":22.0,"rescue":false}
	d.bench = {"recipe":"pogaca","left":0.0,"rescue":false}
	d.player = "bench"
	d.reward_offer = {"day":19,"amount":18,"id":"previous-day-offer"}
	check(sim.restore(d) and sim.act("open") and sim.s.daily.wages == 42, "staffed shift")
	sim.step(25)
	check(sim.s.queue.size() == 3 and sim.s.shelf.loaf == 6, "assistant stocked while customers waited")
	check(sim.act("bake"), "oven start")
	while not sim.s.job.is_empty(): sim.step(sim.s.job.left)
	check(sim.act("prepare"), "bench start")
	sim.step(sim.s.job.left)
	check(sim.s.queue.size() == 2 and sim.s.service.recipe == "simit", "second sale and unprotected third customer")
	return sim.snapshot()

func reset_card(seed: Dictionary, id: String, speed := 1):
	h.hide_card()
	check(sim.restore(seed), "resume " + id)
	if speed == 2: h.speed_btn.pressed.emit()
	game.skip_step = false
	game.sync(0)
	h.visit(id, "F1" if id == "task" else "")
	game.sync(0)
	check(h.modal == id and sim.speed == speed and not game.pause.active(), "live " + id)

func live_cards(seed: Dictionary):
	for speed in [1,2]:
		for id in CARDS:
			reset_card(seed, id, speed)
			var s: Dictionary = sim.s
			var label := "%s %dx " % [id,speed]
			var before: String = h.shift_time.text
			for i in (6 if speed == 1 else 3): game._process(0.2)
			check(is_equal_approx(seed.left - s.left, 1.2) and before != h.shift_time.text
				and h.shift_time.text == game.w.clock(s.left), label + "shift")
			for key in ["oven","bench","service"]:
				check(is_equal_approx(seed[key].left - s[key].left, 1.2), label + key)
			check(is_equal_approx(seed.queue[1].left - s.queue[1].left, 1.2)
				and seed.queue[0].left == s.queue[0].left, label + "patience and reservation")
			if id in ["oven","bench","counter"]:
				var key: String = "service" if id == "counter" else id
				check(game.w.seconds(s[key].left) in h.countdown.text, label + "countdown")
			for i in (4 if speed == 1 else 2): game._process(0.2)
			check(s.cash == seed.cash + 9 and s.shelf.simit == 5 and h.cash.text == str(s.cash)
				and s.queue[0].recipe == "pogaca" and h.modal == id, label + "sale and stock")
			await frames(2)
	print("Live gameplay: ", CARDS.size(), " cards at 1x and 2x, cashier, queue, oven and bench")

func scroll_and_pause(seed: Dictionary):
	reset_card(seed, "district")
	await frames(5)
	var scroll: ScrollContainer = h.body.get_parent()
	scroll.scroll_vertical = 65
	var offset := scroll.scroll_vertical
	var old: int = h.body.get_instance_id()
	for i in 10: game._process(0.2)
	await frames(5)
	check(offset > 0 and old != h.body.get_instance_id() and h.body.get_parent().scroll_vertical == offset,
		"district scroll after sale")
	h.hide_card()
	h.back()
	var left: float = sim.s.left
	game._process(0.2)
	check(game.pause.manual and sim.s.left == left, "manual")
	# Desktop ignores focus notifications only while the realtime harness is armed.
	game.realtime_test = false
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.realtime_test = true
	press("resume")
	game._process(0.2)
	check(game.pause.unfocused and not game.pause.manual and sim.s.left == left, "focus survives resume")
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	game._process(0.2)
	check(game.pause.background and not game.pause.unfocused and sim.s.left == left, "background survives focus")
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game._process(0.2)
	game._process(0.2)
	check(is_equal_approx(left - sim.s.left, 0.2), "no catch-up")

func diagnostics():
	h.visit("pause")
	check(not c.qa_ads and not h.buttons.has("ad_debug"), "diagnostics hidden by default")
	h.show_card("ad_debug")
	h.visit("ad_debug")
	check(h.modal == "pause" and h.trail.size()==1, "no direct route before QA event")
	for item in [["rights","owned\nextra"], ["token","ready"], ["ump","example@example.invalid"],
			["banner","failed abc"], ["banner","failed 1234567"], ["sdk",true]]:
		await send({"type":"ad_qa","key":item[0],"value":item[1]})
	check(not c.qa_ads and c.ad_checks.is_empty() and c.ad_log.is_empty(), "malformed values never enter the log")
	await send({"type":"ad_qa","key":"rights","value":"checking"})
	check(c.qa_ads and h.buttons.has("ad_debug"), "first QA event exposes diagnostics in pause")
	if not h.buttons.has("ad_debug"): return
	press("ad_debug")
	check(h.modal == "ad_debug" and game.pause.manual, "QA card preserves pause")
	var banners: int = provider.count("banner")
	var statuses := {"rights":"owned","ump":"obtained","can_request":"yes","sdk":"ready",
		"banner":"failed 3","reward":"earned"}
	var cash: int = sim.s.cash
	for key in statuses: await send({"type":"ad_qa","key":key,"value":statuses[key]})
	check(c.ad_checks == statuses and provider.count("banner") == banners, "status-only display")
	check(not c.owned("remove_banners") and not c.ads_allowed and sim.s.cash == cash,
		"observations do not grant rights, consent or rewards")
	for i in 20:
		provider.event.emit(JSON.stringify({"type":"ad_qa","key":"banner","value":"failed " + str(i)}))
	await frames(4)
	check(c.ad_log.size() == 16 and c.ad_log[0] == "banner failed 4" and c.ad_log.back() == "banner failed 19",
		"bounded QA history")
	var previous: Array = c.ad_log.duplicate()
	await send({"type":"ad_qa","key":"banner","value":"failed 19"})
	await send({"type":"ad_qa","key":"banner","value":"failed 1\nname"})
	check(c.ad_log == previous and c.ad_checks.banner == "failed 19", "no duplicates or raw data")
	check(not sim.snapshot().has("ad_log") and not sim.snapshot().has("ad_checks"), "diagnostics not saved")
	h.back()
	check(h.modal == "pause", "return to settings")
	h.back()
	check(h.modal=="market","return to market")

func commerce(seed: Dictionary):
	reset_card(seed, "market")
	await send({"type":"ready","environment":"mock"})
	await send({"type":"products","prices":{"remove_banners":"QA","neighborhood_orders":"QA"}})
	await diagnostics()
	if c.querying:
		await send({"type":"products","prices":{"remove_banners":"QA","neighborhood_orders":"QA"}})
	await send({"type":"ads","allowed":false,"privacy":true,"issue":"consent"})
	h.visit("pause")
	var consent: int = provider.count("consent")
	var banners: int = provider.count("banner")
	press("retry_ads")
	check(provider.count("consent") == consent + 1 and provider.count("banner") == banners
		and not h.buttons.has("reward") and c.placement.is_empty(), "retry asks for consent before loading")
	await send({"type":"overlay","active":true})
	var left: float = sim.s.left
	game._process(0.2)
	check(game.pause.native and sim.s.left == left, "native consent overlay pauses time")
	await send({"type":"ads","allowed":true,"privacy":true})
	check(provider.count("banner") == banners, "no banner behind overlay")
	await send({"type":"overlay","active":false})
	check(h.buttons.has("privacy"),"privacy option remains available")
	h.back()
	await send({"type":"products","prices":{"remove_banners":"QA","neighborhood_orders":"QA"}})
	game._process(0.2)
	game._process(0.2)
	check(not game.pause.native and is_equal_approx(left - sim.s.left, 0.2), "native resume skips catch-up")
	check(provider.count("banner") == banners + 1 and not h.buttons.has("privacy"), "banner requested in store")
	await send({"type":"banner_state","status":"failed","code":3})
	check(c.banner_code == 3 and not h.buttons.has("retry_ads"), "no diagnostics on store")
	h.visit("pause")
	h.back()
	await send({"type":"products","prices":{"remove_banners":"QA","neighborhood_orders":"QA"}})
	check(provider.count("banner") == banners + 2 and c.banner_state == "loading", "fresh banner request")
	press("tab_packs")
	press("remove_banners")
	await send({"type":"purchase","product":"remove_banners","token":"simulated-test-token"})
	check(c.owned("remove_banners") and c.reserve() == 0 and c.placement.is_empty(), "entitled player gets no banner")
	banners = provider.count("banner")
	c.request("retry_ads")
	var cash: int = sim.s.cash
	var amount: int = sim.s.reward_offer.amount
	press("tab_bonus")
	press("reward")
	var first: String = c.attempt
	await send({"type":"closed","attempt":first})
	check(sim.s.cash == cash and not game.pause.native and not sim.s.reward_offer.is_empty(), "early close pays nothing")
	press("reward")
	var second: String = c.attempt
	await send({"type":"earned","attempt":first})
	check(game.pause.native and first != second and sim.s.cash == cash, "ignore stale reward")
	for i in 2: await send({"type":"earned","attempt":second})
	await send({"type":"closed","attempt":second})
	check(sim.s.cash == cash + amount and sim.s.reward_offer.is_empty() and not game.pause.native,
		"optional rewarded callback credits once with banner removal")
	check(provider.count("banner") == banners and provider.count("reward") == 2, "only opted-in requests")
	print("Provider simulation only: QA filtering, consent, retry, banner removal, reward callbacks")

func run():
	game.testing = true
	game.test_provider = provider
	root.add_child(game)
	await frames()
	game.set_process(false)
	game.realtime_test = true
	game.pause.unfocused = false
	h.area = Rect2(25,15,910,655)
	h.hit = 108
	var seed := shift()
	if not failures: await live_cards(seed)
	if not failures: await scroll_and_pause(seed)
	if not failures: await commerce(seed)
	check(not game.save_error, "isolated test save")
	game.queue_free()
	await frames()
	print("RC3 live: ", checks, " checks, ", failures, " failures")
	quit(int(failures > 0))
