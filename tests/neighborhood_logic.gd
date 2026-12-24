extends SceneTree
## Focused, controlled RC2 simulation. Resources, equipment and stamps come
## from actions only. Store ownership below is an explicit test double.
const Sim := preload("res://scripts/sim.gd")
const Saver := preload("res://scripts/save.gd")
const N := Sim.N
const Reference := preload("res://tests/phase10_logic.gd")
const ITEMS := ["loaf", "simit", "pogaca"]
var sim := Sim.new()
var checks := 0
var errors := 0


static func _as_v8(game: Sim) -> Dictionary:
	var data := game.snapshot()
	for field in ["order", "stamps", "memory", "memories", "book", "book_stamps", "book_profiles",
			"restocked", "store_rights", "reward_offer", "reward_paid_day", "closing_cash"]:
		data.erase(field)
	for field in Sim.NEW_DAILY: data.daily.erase(field)
	return data


static func _job(game: Sim, action: String, recipe := "loaf") -> void:
	if not game.act(action, recipe):
		push_error("Day %s: %s %s: %s" % [game.s.day, action, recipe, game.reason(action, recipe)])
		return
	while not game.s.job.is_empty() and game.s.phase != "report":
		game.step(game.s.job.left)


static func _cook(game: Sim, recipe: String) -> void:
	if game.price(recipe): _job(game, "buy", recipe)
	_job(game, "prepare", recipe)
	_job(game, "bake")
	game.step(game.s.oven.left)
	if game.shelf_count() + 6 <= game.capacity(): _job(game, "shelve")


# Same rules as the RC1 journey. Use a paid cashier on days 6–12, no cafe
# jobs and no cosmetic purchase to arrive at exactly 300 for both baselines.
static func career(legacy := false) -> Sim:
	var game := Sim.new()
	for item in ["loaf", "loaf", "simit", "simit", "loaf", "simit", "simit",
			"loaf", "simit", "simit", "pogaca", "pogaca", "pogaca", "loaf"]:
		var d: Dictionary = game.s
		if d.day == 4: _job(game, "upgrade")
		if d.day == 9: _job(game, "upgrade_oven")
		if d.day >= 6 and d.day <= 12: _job(game, "cashier")
		if not d.menu[item]: _job(game, "toggle", item)
		for key in ITEMS:
			if key != item and d.menu[key]: _job(game, "toggle", key)
		for i in range(0, game.demand(), 6): _cook(game, item)
		if d.day > 1: _job(game, "open")
		if d.cashier:
			game.step(d.left)
		else:
			for i in game.demand():
				if not d.oven.is_empty() and game.shelf_count() + 6 <= game.capacity(): _job(game, "shelve")
				if d.queue.is_empty(): game.step(d.arrival)
				_job(game, "sell")
		if d.day == 1 and not d.reward_offer.is_empty(): push_error("Day 1 ad")
		_job(game, "next")
	if legacy and not game.restore(_as_v8(game), 8): push_error("v8 career migration")
	return game


func check(ok: bool, note: String):
	checks += 1
	if not ok:
		errors += 1
		push_error("Day %d %s" % [sim.s.day, note])


func command(action: String, key := "loaf"):
	check(sim.reason(action, key) == "", "%s/%s: %s" % [action, key, sim.reason(action, key)])
	_job(sim, action, key)


func prepare(item: String):
	command("buy", item)
	command("prepare", item)


func shelve():
	if sim.s.oven.is_empty():
		check(false, "missing oven tray")
		return
	sim.step(sim.s.oven.left)
	command("shelve")


func production(stock: String, oven := "", bench := ""):
	for key in stock:
		_cook(sim, ITEMS[int(key)])
	if oven != "":
		_cook(sim, oven)
	if bench != "": prepare(bench)


# Digits 0/1/2 denote loaf, simit and pastry respectively.
func menu(stock: String, busy := false, cashier := true):
	for i in 3:
		if str(i) in stock and not sim.s.menu[ITEMS[i]]: command("toggle", ITEMS[i])
	for i in 3:
		if str(i) not in stock and sim.s.menu[ITEMS[i]]: command("toggle", ITEMS[i])
	if busy: command("busy_day")
	if cashier: command("cashier")


func serve(n: int):
	# Wait for the nth real handoff. No stock, clock or progress assignments.
	var elapsed: float = (n-1) * sim.s.interval + 2.01
	sim.step(maxf(0, elapsed - (240 - sim.s.left)))
	check(sim.daily_sales() >= n, "expected %d sales: %s shelf %s" % [n, sim.daily_sales(), sim.s.shelf])


func resume():
	var snapshot: Dictionary = sim.snapshot()
	check(sim.restore(snapshot) and sim.snapshot() == snapshot, "restore current work and payments")


func fork() -> Sim:
	var copy := Sim.new()
	check(copy.restore(sim.snapshot()), "test branch from real checkpoint")
	copy.neighborhood_owned = sim.neighborhood_owned
	return copy


func baseline(busy: bool):
	sim = career(true)
	check(sim.s.cash == 300 and sim.s.reward_offer.is_empty() and sim.normal_sales() == 180, "legacy prep")
	menu("012", busy)
	command("accept_bulk")
	check(sim.reason("accept_order", "F1") == "external_used" and sim.reason("open") == "bulk_conflict",
		"cafe cannot be replaced and blocks pastry opening")
	_cook(sim, "pogaca")
	command("deliver_bulk")
	check(not sim.act("accept_order", "F1"), "delivered cafe consumes slot")
	production("012")
	if busy:
		Reference.open_reference(sim)
		Reference.finish_reference(sim)
		sim.step(1.1)
	else:
		command("open")
		sim.step(240)
	var d: Dictionary = sim.s.daily
	check(d.revenue == (282 if busy else 228) and d.cost == (126 if busy else 102)
		and d.purchases == (174 if busy else 102) and d.wages == 18 and d.expenses == 12
		and d.promotion == (12 if busy else 0) and sim.profit() == (114 if busy else 96), "baseline ledger")
	check(sim.s.cash == (366 if busy else 396) and sim.s.closing_cash == sim.s.cash
		and sim.s.reward_offer.day == 15 and sim.s.reward_offer.amount == (24 if busy else 18)
		and (sim.s.mastery_day == 15) == busy and sim.shelf_count() == (12 if busy else 0), "cash and offer")
	print("Baseline ", "Busy" if busy else "Normal", " | 300 -> ", sim.s.cash, " | profit ", sim.profit(),
		" | sales ", sim.daily_sales(), " | offer ", sim.s.reward_offer.amount, " | ledger ", d)
	resume()
	command("next")


func _legacy():
	sim = career()
	check(sim.s.reward_offer.day == 2 and sim.s.reward_offer.amount == 12, "earliest offer persists")
	var saved := sim.snapshot()
	command("accept_bulk")
	command("cancel_bulk")
	check(sim.restore(_as_v8(sim), 8) and not sim.act("accept_order", "F1"), "v8 cancelled cafe")
	check(sim.restore(saved), "restore balanced prep")
	command("accept_bulk")
	check(sim.restore(_as_v8(sim), 8) and not sim.act("accept_order", "F1"), "v8 active cafe")
	check(sim.restore(saved), "restore for one-job check")
	command("accept_order", "F1")
	command("cancel_order", "F1")
	resume()
	check(not sim.act("accept_bulk") and not sim.act("accept_order", "F1"), "cancelled external day spent")
	check(sim.restore(saved), "restore before day")
	menu("0")
	_cook(sim, "loaf")
	prepare("loaf")
	command("bake")
	command("open")
	sim.step(0.5)
	var active := _as_v8(sim)
	check(sim.restore(active, 8) and _as_v8(sim) == active and sim.s.reward_offer.is_empty()
		and sim.s.service.left == 1.5 and sim.s.oven.left == 17.5, "v8 open service queue and oven")
	sim.step(240)
	var report := _as_v8(sim)
	check(sim.restore(report, 8) and sim.s.reward_offer.is_empty() and sim.s.closing_cash == sim.s.cash,
		"old reports have no retroactive ad offer")
	check(not sim.act("accept_order", "F1"), "report cannot accept")
	command("next")
	command("shelve")
	command("open")
	sim.step(240)
	check(sim.s.reward_offer.is_empty(), "no offer for zero normal sales")
	print("v8: cafe gate, queue, active service and oven, closed report, zero-sale day OK")


func _backup():
	command("buy_look", "blue_tile")
	command("buy", "pogaca")
	check(sim.act("prepare", "pogaca"), "start preparation")
	sim.step(4)
	var before := _as_v8(sim)
	check(sim.restore(before, 8) and _as_v8(sim) == before and sim.s.mastery_day == 15
		and sim.s.look == "blue_tile" and sim.s.bench.left > 0, "v8 mastery, appearance, active dough")
	var store := Saver.new("rc2_logic_%s" % OS.get_process_id())
	check(store.save(sim), "first isolated save")
	sim.step(2)
	check(store.save(sim), "second generation")
	var broken := FileAccess.open(store.path, FileAccess.WRITE)
	broken.store_string(JSON.stringify({"body":"interrupted test write", "digest":"mismatch"}))
	broken.close()
	var reader := Saver.new()
	reader.path = store.path
	var other := Sim.new()
	reader.load_game(other)
	check(reader.status == "restored" and other.s.day == before.day and other.s.mastery_day == 15
		and other.s.look == "blue_tile" and is_equal_approx(other.s.bench.left, before.bench.left), "backup")
	for invalid in [{"unknown":["remove_banners"]}, {"mock":["nonexistent"]}]:
		var bad := sim.snapshot()
		bad.store_rights = invalid
		check(not other.restore(bad), "reject invalid cache")
	print("v8: day 16, mastery, owned look, active dough and damaged main-file backup OK")


func accept(id: String, selection: String, busy := false):
	menu(selection, busy)
	check(sim.act("accept_order", id, sim.s.day), "accept " + id + ": " + sim.reason("accept_order", id))
	check(not sim.act("accept_bulk") and not sim.act("accept_order", id), "one daily external job")
	resume()


func deliver():
	var id: String = sim.s.order.id
	var stage: int = sim.s.order.stage
	var sales := sim.normal_sales()
	var cash: int = sim.s.cash
	var received: int = sim.s.daily.order_revenue
	check(sim.act("deliver_order", id, sim.s.day, stage), "%s.%d: %s shelf %s" % [
		id, stage, sim.reason("deliver_order", id), sim.s.shelf])
	var paid := sim.snapshot()
	check(not sim.act("deliver_order", id, sim.s.day, stage) and sim.s == paid, "no duplicate stage")
	check(sim.normal_sales() == sales and sim.s.cash - cash + sim.paid_expense() == sim.s.daily.order_revenue - received,
		"atomic external transfer")
	resume()
	check(not sim.act("deliver_order", id, sim.s.day, stage), "no replay after load")


func finish(id: String, revenue: int, cost: int):
	sim.step(240)
	var s := sim.s
	var d: Dictionary = s.daily
	check(s.order.status == "completed" and id in s.stamps and s.phase == "report"
		and sim.normal_complete() and s.mastery_day == 0, id + " final status")
	check(d.order_qty == (6 if id[0] == "F" else 12) and d.order_revenue == revenue and d.order_cost == cost
		and d.revenue == d.loaf*7 + d.simit*9 + d.pogaca*11 + revenue and d.cost == d.loaf*3 + d.simit*4
		+ d.pogaca*5 + cost and sim.profit() == d.revenue - d.cost - 12 - 18 - d.promotion, id + " ledger")
	print(id, " d", s.day, " ", s.profile, " | ", sim.daily_sales(), "/", sim.demand(),
		" regular + ", d.order_qty, " | revenue/COGS ", d.order_revenue, "/", d.order_cost,
		" | carry ", s.shelf, " | stamp ", id in s.stamps, " | closing ", s.closing_cash)
	resume()
	command("next")


func free_orders():
	check(sim.reason("accept_order", "S1") == "not_owned" and sim.reason("accept_order", "F2") == "order_previous",
		"free chapter order and paid access")
	accept("F1", "1")
	check(sim.reason("open") == "order_prep", "prep required")
	production("0")
	deliver()
	check(not sim.act("accept_bulk"), "completed neighborhood consumes day")
	production("1")
	command("open")
	finish("F1", 42, 18)
	menu("0", false, false)
	check(sim.reason("accept_order", "F2") == "order_demand", "minimum 12 normal orders")
	accept("F2", "02")
	command("toggle", "pogaca")
	check(sim.reason("open") == "order_demand", "opening validates new menu")
	command("toggle", "pogaca")
	production("012", "loaf")
	check(sim.reason("deliver_order", "F2") == "order_shift", "not before opening")
	command("open")
	check(sim.reason("deliver_order", "F2") == "order_sales", "at least six sales")
	serve(6)
	sim.step(sim.s.arrival + 0.1)
	var before := sim.snapshot()
	check(sim.s.service.recipe == "loaf" and sim.s.shelf.loaf == 3 and sim.available("loaf") == 2
		and sim.s.shelf.simit == 6 and not sim.act("deliver_order", "F2", sim.s.day, 0) and sim.s == before,
		"cashier reservation prevents partial delivery")
	var plan := sim.production_plan()
	check(plan.loaf.normal == 3 and plan.loaf.order == 3 and plan.loaf.shelf == 3 and plan.loaf.production == 6
		and plan.loaf.trays == 0 and plan.simit.order == 3, "reservation and WIP included once")
	shelve()
	deliver()
	finish("F2", 48, 21)
	accept("F3", "01")
	production("01")
	plan = sim.production_plan()
	check(plan.loaf.order == 3 and plan.simit.order == 3 and plan.loaf.bulk == 0, "all pending stages")
	command("open")
	serve(6)
	deliver()
	check(sim.production_plan().loaf.order == 0 and sim.production_plan().simit.order == 3, "stage deducted")
	for action in ["cancel", "expire"]:
		var copy := fork()
		var cash: int = copy.s.cash
		if action == "cancel":
			check(copy.act("cancel_order", "F3") and copy.s.cash == cash and copy.s.shelf == sim.s.shelf,
				"no clawback at cancellation")
		copy.step(240)
		check("F3" not in copy.s.stamps and copy.s.daily.order_revenue == 21 and copy.s.daily.order_cost == 9
			and copy.s.shelf.simit == 3 and not copy.production_plan().simit.has("order")
			and copy.restore(copy.snapshot()), "preserve stage one on " + action)
	serve(12)
	sim.step(8)
	check(sim.s.phase == "open", "remain open for final stage after all sales")
	deliver()
	finish("F3", 48, 21)


func school():
	sim.neighborhood_owned = true
	check(sim.reason("accept_order", "S3") == "order_previous" and sim.reason("accept_order", "F1") == "",
		"new ownership preserves free replay")
	accept("S1", "0")
	production("0")
	deliver()
	sim.neighborhood_owned = false
	production("001")
	command("open")
	serve(6)
	deliver()
	finish("S1", 96, 42)
	check(sim.reason("accept_order", "S2") == "not_owned", "revocation blocks only new paid jobs")
	sim.neighborhood_owned = true
	accept("S2", "12")
	production("012", "simit")
	command("open")
	serve(6)
	deliver()
	shelve()
	serve(12)
	deliver()
	finish("S2", 96, 42)
	accept("S3", "02")
	production("012", "loaf")
	command("open")
	serve(6)
	var before := sim.snapshot()
	check(not sim.act("deliver_order", "S3", sim.s.day, 0) and sim.s == before, "no partial payment")
	shelve()
	deliver()
	finish("S3", 96, 42)
	var success := fork()
	menu("2", false, false)
	command("accept_order", "S4")
	production("221", "loaf")
	command("open")
	for i in 12:
		if sim.s.queue.is_empty(): sim.step(sim.s.arrival)
		command("sell")
		if i == 5:
			deliver()
			shelve()
	deliver()
	check(sim.s.phase == "open" and sim.order_pending() and "S4" not in sim.s.stamps, "final awaits close")
	sim.step(240)
	check(sim.s.order.status == "expired" and sim.s.memories.is_empty() and "S4" not in sim.s.stamps
		and sim.s.daily.order_revenue == 96, "missed normal sales prevent stamp only")
	sim = success
	accept("S4", "01")
	production("011", "loaf")
	command("open")
	serve(6)
	deliver()
	shelve()
	serve(12)
	deliver()
	finish("S4", 96, 42)


func workshop():
	accept("W1", "1")
	production("2")
	deliver()
	production("110")
	command("open")
	serve(6)
	deliver()
	finish("W1", 108, 48)
	accept("W2", "12")
	production("012", "pogaca", "simit")
	command("open")
	serve(6)
	deliver()
	shelve()
	command("bake")
	serve(12)
	shelve()
	deliver()
	finish("W2", 114, 51)
	accept("W3", "02")
	production("02", "pogaca", "simit")
	command("open")
	serve(6)
	shelve()
	command("bake")
	serve(12)
	shelve()
	deliver()
	finish("W3", 120, 54)
	accept("W4", "01")
	deliver()
	production("012", "loaf")
	command("open")
	serve(6)
	shelve()
	serve(12)
	deliver()
	finish("W4", 102, 45)


func gathering():
	check(sim.reason("accept_order", "G1") == "order_menu", "three products required")
	accept("G1", "012")
	production("1")
	deliver()
	command("toggle", "pogaca")
	check(sim.reason("open") == "order_menu", "validate three items at opening too")
	command("toggle", "pogaca")
	production("02", "simit", "loaf")
	command("open")
	serve(6)
	deliver()
	shelve()
	command("bake")
	shelve()
	_cook(sim, "pogaca")
	finish("G1", 108, 48)
	accept("G2", "012")
	production("0", "simit", "loaf")
	command("open")
	serve(6)
	shelve()
	command("bake")
	serve(12)
	shelve()
	_cook(sim, "pogaca")
	serve(18)
	shelve()
	deliver()
	finish("G2", 108, 48)
	check(sim.reason("accept_order", "G3") == "order_busy", "busy required")
	accept("G3", "012", true)
	command("normal_day")
	check(sim.reason("open") == "order_busy", "validate busy at opening")
	command("busy_day")
	production("10", "simit", "pogaca")
	command("open")
	serve(6)
	shelve()
	command("bake")
	serve(12)
	shelve()
	deliver()
	_cook(sim, "simit")
	serve(18)
	if not sim.s.oven.is_empty(): shelve()
	_cook(sim, "pogaca")
	if not sim.s.oven.is_empty():
		serve(24)
		shelve()
	deliver()
	finish("G3", 114, 51)
	accept("G4", "012", true)
	production("01", "pogaca", "pogaca")
	command("open")
	serve(6)
	shelve()
	command("bake")
	serve(8)
	deliver()
	shelve()
	prepare("loaf")
	command("bake")
	prepare("simit")
	shelve()
	command("bake")
	serve(16)
	deliver()
	prepare("pogaca")
	shelve()
	command("bake")
	serve(18)
	shelve()
	finish("G4", 108, 48)
	check(sim.s.stamps.size() == 15 and sim.s.memories == ["S", "W", "G"], "all chapters")
	for key in ["W", "G", "", "S"]:
		command("memory", key)
		resume()
		check(sim.s.memory == key, "selected keepsake")
	print("All order stamps ", sim.s.stamps, ", memories ", sim.s.memories)


func _restock_day(item: String, busy := false):
	var key := str(ITEMS.find(item))
	menu(key, busy)
	production(key, item, item)
	command("open")
	serve(6)
	shelve()
	command("bake")
	serve(12)
	shelve()
	if busy:
		_cook(sim, item)
		if not sim.s.oven.is_empty():
			serve(18)
			shelve()
	sim.step(240)
	check(sim.normal_complete() and sim.s.restocked, "restocked during full shift")
	command("next")


func notebook():
	check(not sim.neighborhood_owned, "no store product in notebook run")
	command("book", "free")
	command("accept_order", "F1")
	production("0")
	deliver()
	check(sim.book_progress("free") == 1 and not sim.act("book", "free"), "one-time introduction stamp")
	command("book", "profiles")
	_restock_day("loaf")
	resume()
	check(sim.book_progress("profiles") == 1 and sim.s.book_profiles == ["loaf"], "first named favorite")
	menu("1")
	command("accept_order", "F2")
	production("1", "simit", "simit")
	command("open")
	serve(6)
	deliver()
	shelve()
	command("bake")
	shelve()
	sim.step(240)
	check(sim.book_progress("profiles") == 2, "second favorite")
	command("next")
	command("book", "stops")
	accept("F3", "01")
	production("01", "loaf", "simit")
	command("open")
	serve(6)
	deliver()
	check(sim.book_progress("stops") == 1, "live progress at first stop")
	shelve()
	command("bake")
	serve(12)
	shelve()
	deliver()
	command("next")
	command("book", "trio")
	menu("012")
	production("0", "simit", "pogaca")
	command("open")
	serve(6)
	shelve()
	command("bake")
	serve(12)
	shelve()
	sim.step(240)
	command("next")
	command("book", "refill")
	_restock_day("loaf")
	command("book", "busy")
	_restock_day("simit", true)
	resume()
	for id in N.BOOK:
		check(id in sim.s.book_stamps and sim.book_progress(id) == N.BOOK[id].total
			and sim.reason("book", id) == "book_done", "permanent notebook stamp " + id)
	print("Six free notebook goals ", sim.s.book_stamps, " | payment ", sim.neighborhood_owned,
		" | active offer still from day ", sim.s.reward_offer.day)


func _initialize():
	_legacy()
	baseline(true)
	var won := fork()
	_backup()
	sim = won
	notebook()
	baseline(false)
	free_orders()
	school()
	workshop()
	gathering()
	print("RC2 LOGIC ", checks-errors, "/", checks)
	quit(1 if errors else 0)
