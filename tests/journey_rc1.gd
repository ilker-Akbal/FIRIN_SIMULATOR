extends "res://tests/rendered.gd"
## One clean game. Mouse events for initial production, day transitions and
## the live production plan. Later orders use the same commands as the HUD.
const ITEMS := ["loaf", "simit", "pogaca"]
const Reference := preload("res://tests/phase10_logic.gd")


func finish_job():
	while not sim.s.job.is_empty() and sim.s.phase != "report":
		sim.step(sim.s.job.left)


func command(action: String, item := "loaf"):
	if not sim.act(action, item):
		expect(false, "day %d %s/%s: %s" % [sim.s.day, action, item, sim.reason(action, item)])
		return
	finish_job()


func tray(item: String):
	if sim.price(item) > 0: command("buy", item)
	command("prepare", item)
	command("bake")
	sim.step(sim.s.oven.left)
	if sim.shelf_count() + 6 <= sim.capacity(): command("shelve")


func cafe():
	command("accept_bulk")
	expect(sim.bulk_pending() and sim.production_plan().pogaca.bulk == 6, "six cafe items in plan")
	tray("pogaca")
	command("deliver_bulk")
	expect(sim.s.daily.bulk_qty == 6 and sim.s.bulk.status == "delivered", "cafe delivery")


func manual_sales():
	for i in range(sim.daily_sales(), sim.demand()):
		if not sim.s.oven.is_empty() and sim.shelf_count() + 6 <= sim.capacity():
			command("shelve")
		if sim.s.queue.is_empty(): sim.step(sim.s.arrival)
		command("sell")


func next_day():
	var s: Dictionary = sim.s
	game.sync(0)
	await settle()
	expect(s.phase == "report" and sim.daily_sales() == sim.demand() and h.modal == "report",
		"full shift day %d" % s.day)
	print("Day ", s.day, " ", s.profile, " | sold ", sim.daily_sales(), " + cafe ", s.daily.bulk_qty,
		" | lifetime ", sim.normal_sales(), " | cashier ", s.cashier, " | investments ", s.daily.investment,
		" | cash ", s.cash, " | mastery ", s.mastery_day)
	var day: int = s.day
	await press("next")
	expect(s.day == day+1 and s.phase == "prep" and not game.save_error, "start day %d" % (day+1))


func opening_days():
	await do_job("bench", "prepare")
	await do_job("oven", "bake")
	await step(24)
	await do_job("shelf", "shelve")
	await do_job("counter", "sell")
	expect(sim.s.cash == 107 and sim.s.shelf.loaf == 5 and sim.s.sold.loaf == 1, "initial loaf sold")
	await shot("rc1-first-sale")
	tray("loaf")
	manual_sales()
	await next_day()


func normal_day(item: String):
	var s: Dictionary = sim.s
	match s.day:
		3: expect(s.unlocked and s.sold.loaf == 24, "simit unlocked")
		4:
			command("upgrade")
			expect(s.upgraded and sim.capacity() == 18 and s.daily.investment == 160, "shelf purchase")
		6:
			expect(sim.cashier_unlocked(), "cashier available")
			command("cashier")
		7: expect(sim.bulk_unlocked() and sim.normal_sales() == 90, "cafe available")
		9:
			expect(sim.oven_unlocked() and sim.normal_sales() == 120, "oven available")
			command("upgrade_oven")
			expect(s.oven_upgraded and s.daily.investment == 240, "oven purchase")
		11: expect(s.pastry_unlocked and sim.normal_sales() == 150, "normal pastry unlocked")
	if sim.bulk_unlocked(): cafe()
	if not s.menu[item]: command("toggle", item)
	for key in ITEMS:
		if key != item and s.menu[key]: command("toggle", key)
	for i in range(0, sim.demand(), 6): tray(item)
	command("open")
	if s.cashier:
		expect(s.daily.wages == 18 and not s.service.is_empty(), "paid cashier serving")
		sim.step(s.left)
	else:
		manual_sales()
	if s.day == 11: expect(s.daily.pogaca == 12, "pastries served on normal menu")
	await next_day()


func snapshot(name: String):
	var copy := Game.Saver.new(name)
	copy.settings = game.store.settings.duplicate()
	expect(copy.save(sim), "isolated package snapshot " + name)
	print("Package snapshot ", ProjectSettings.globalize_path(copy.path))


func reload_shift():
	sim.toggle_speed()
	var before: Dictionary = sim.snapshot()
	game.save_game()
	expect(sim.speed == 2 and not game.save_error and before.oven.left < 18 and before.oven.left > 0,
		"save during baking at 2x")
	var reader := Game.Saver.new()
	reader.path = game.store.path
	reader.load_game(sim)
	expect(reader.previous_ok and reader.status == "" and sim.speed == 1, "primary reload at 1x")
	for key in ["day", "phase", "cash", "daily", "sold", "menu", "shelf", "stock", "service", "plan",
			"queue", "unlocked", "pastry_unlocked", "busy_unlocked", "upgraded", "oven_upgraded",
			"look", "owned_looks", "busy_day", "cashier", "bulk", "left"]:
		expect(sim.s[key] == before[key], "reload " + key)
	expect(sim.s.oven.recipe == "loaf" and sim.s.oven == before.oven, "same unfinished loaf")
	print("Primary reload 2x -> ", sim.speed, "x | day ", sim.s.day, " | service ", sim.s.service,
		" | oven ", sim.s.oven, " | shelf ", sim.s.shelf, " | look ", sim.s.look)


func busy_shift():
	expect(sim.s.day == 15 and sim.s.busy_unlocked and sim.normal_sales() == 180
		and sim.s.profile == "balanced", "busy day unlocked")
	command("buy_look", "blue_tile")
	expect(sim.s.look == "blue_tile" and sim.s.daily.investment == 240, "paid appearance applied")
	command("busy_day")
	command("cashier")
	for key in ITEMS:
		if not sim.s.menu[key]: command("toggle", key)
	cafe()
	for key in ITEMS: tray(key)
	command("buy", "loaf")
	command("prepare", "loaf")
	command("bake")
	sim.step(1.25)
	expect(sim.act("open"), "open with full shelf")
	sim.step(0.25)
	reload_shift()
	var s: Dictionary = sim.s
	expect(s.cashier and s.service.id == 1 and sim.shelf_count() == 18 and sim.demand() == 24,
		"busy service with active production")
	snapshot("rc1-perf")
	var plan: Dictionary = sim.production_plan()
	for key in ITEMS:
		var started: bool = key == "loaf"
		expect(plan[key] == {"normal":8, "bulk":0, "shelf":6, "production":6 if started else 0,
			"trays":0 if started else 1}, "live plan " + key)
	print("Production plan ", plan)
	game.sync(0)
	await station("shelf")
	await press("production_plan")
	expect(h.modal == "production_plan", "live plan on screen")
	await shot("rc1-progress")
	await escape()
	await escape()
	sim.step(47.01 - (240 - s.left))
	command("shelve")
	Reference._tray(sim, "simit", 101.01)
	Reference.finish_reference(sim)
	expect(sim.daily_sales() == 23 and s.mastery_day == 0 and s.phase == "open", "no early award")
	sim.step(1.1)
	expect(s.phase == "report" and s.mastery_day == s.day and sim.mastery_just_earned
		and s.daily.loaf == 8 and s.daily.simit == 8 and s.daily.pogaca == 8 and s.daily.bulk_qty == 6
		and sim.normal_sales() == 204 and sim.profit() == 114, "mastery on sale 24 plus six cafe items")
	game.sync(0)
	expect(h.mastery_in_report, "mastery in report")
	await shot("rc1-mastery")
	var closed: Dictionary = sim.snapshot()
	await next_day()
	expect(s.day == 16 and s.mastery_day == 15 and s.sold == closed.sold and s.shelf == closed.shelf
		and s.cash == closed.cash and s.look == "blue_tile" and s.look in s.owned_looks and s.upgraded
		and s.oven_upgraded and s.busy_unlocked and s.pastry_unlocked, "badge and progress kept")
	command("buy", "pogaca")
	expect(sim.act("prepare", "pogaca"), "start next day's dough")
	sim.step(4)
	expect(s.bench.left > 0 and s.bench.left < 22 and sim.shelf_count() == 12, "partial production")
	snapshot("rc1-android")
	print("Day ", s.day, " | mastery ", s.mastery_day, " | shelf ", s.shelf, " | look ", s.look,
		" | bench ", s.bench, " | cash ", s.cash)


func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	game = Game.new()
	game.testing = true
	root.add_child(game)
	sim = game.sim
	h = game.hud
	await settle(12)
	expect(sim.snapshot() == Game.Sim.new().snapshot() and not game.store.previous_ok, "fresh game")
	print("RC1 automated journey | controlled simulation steps | single isolated game, no seeded state")
	await opening_days()
	for item in ["loaf", "simit", "simit", "loaf", "simit", "simit", "loaf", "simit", "simit",
			"pogaca", "pogaca", "pogaca", "simit"]:
		if errors: break
		await normal_day(item)
	if not errors: await busy_shift()
	print("RC1 JOURNEY ", checks-errors, "/", checks)
	quit(1 if errors else 0)
