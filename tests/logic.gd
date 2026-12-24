extends SceneTree

const Sim := preload("res://scripts/sim.gd")
const B := preload("res://scripts/balance.gd")
const Save := preload("res://scripts/save.gd")

var sim := Sim.new()
var checks := 0
var failures := 0


func _initialize() -> void:
	_normal_play()
	_shift_boundaries()
	_rescue_order()
	_stock_and_menu()
	_save_recovery()
	print("SIM CHECKS: %d / %d passed" % [checks - failures, checks])
	quit(int(failures > 0))


func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("%s (%s)" % [label, sim.s])


func reload_game() -> void:
	var decoded: Variant = JSON.parse_string(JSON.stringify(sim.snapshot(), "", true, true))
	var fresh := Sim.new()
	check(fresh.restore(decoded), "JSON round trip")
	sim = fresh


func finish() -> void:
	# Each task has at most two stages. Don't consume idle shift time.
	for i in 2:
		if sim.s.job.is_empty():
			break
		sim.step(sim.s.job.left)
	check(sim.s.job.is_empty(), "job finished")


func perform(action: String, recipe := "loaf") -> void:
	check(sim.act(action, recipe), "perform %s %s" % [action, recipe])
	finish()


func produce(recipe := "loaf") -> void:
	if sim.price(recipe) > 0:
		perform("buy", recipe)
	perform("prepare", recipe)
	perform("bake")
	sim.step(B.RECIPES[recipe].bake)
	perform("shelve")


func serve(count: int, recipe := "loaf") -> void:
	for i in count:
		if sim.s.queue.is_empty():
			sim.step(sim.s.arrival)
		check(not sim.s.queue.is_empty() and sim.s.queue[0].recipe == recipe, "menu order")
		perform("sell")


func _normal_play() -> void:
	print("First tray, first sale, second tray, COGS and duplicate input")
	check(sim.s.cash == 100 and sim.price() == 0 and sim.price("simit") == 6, "initial inputs")
	check(sim.act("select") and sim.s.tutorial == 1 and sim.s.stock.flour == 2, "no spend on selection")
	check(sim.act("prepare") and not sim.act("prepare"), "reject duplicate prep")
	sim.step(5.0)
	var kneading: float = sim.s.bench.left
	reload_game()
	check(is_equal_approx(sim.s.bench.left, kneading) and sim.s.stock.flour == 1, "resume kneading")
	finish()
	check(sim.s.tutorial == 2 and sim.s.bench.left == 0.0, "dough ready")
	check(sim.act("bake") and not sim.act("bake"), "reject duplicate bake")
	sim.step(0.3)
	reload_game()
	finish()
	check(sim.s.bench.is_empty() and sim.s.oven.left == 24.0, "one oven batch after carry")
	sim.step(7.0)
	reload_game()
	check(is_equal_approx(sim.s.oven.left, 17.0), "baking timer restored")
	sim.step(120.0)
	check(sim.s.tutorial == 3 and sim.s.queue.is_empty() and sim.s.oven.left == 0.0, "no burning, no early guests")
	check(sim.act("shelve") and not sim.act("shelve"), "reject duplicate shelf")
	sim.step(0.25)
	reload_game()
	finish()
	check(sim.s.tutorial == 4 and sim.s.shelf.loaf == 6 and sim.s.queue.size() == 1, "auto-open")
	check(sim.act("sell") and not sim.act("sell"), "reject duplicate sale")
	sim.step(0.2)
	reload_game()
	finish()
	reload_game()
	check(sim.s.tutorial == 5 and sim.s.sold.loaf == 1 and sim.s.cash == 107, "single first sale")
	check(sim.s.shelf.loaf == 5 and sim.s.daily.cost == 3, "one portion COGS")
	produce()
	check(sim.s.queue.size() == 2 and sim.s.shelf.loaf == 11 and sim.s.stock.flour == 0, "second tray")
	check(sim.s.queue[0].id == 2 and sim.s.queue[0].left == B.PATIENCE, "first day no departures")
	serve(11)
	check(sim.s.phase == "report" and sim.s.daily.revenue == 84 and sim.s.cash == 172, "reference cash")
	check(sim.s.daily.cost == 36 and sim.profit() == 36, "reference operating profit")
	reload_game()
	sim.step(600)
	check(sim.s.cash == 172 and sim.s.daily.expenses == 12, "no double expense")
	print("Restock, 23 -> 24, persistent unlock, simit-only menu and expansion")
	perform("next")
	check(sim.act("buy") and not sim.act("buy"), "single charge on buy")
	finish()
	check(sim.s.cash == 154 and sim.profit() == 0, "stock not expensed")
	produce()
	produce()
	check(sim.s.daily.purchases == 36 and sim.profit() == 0, "no double COGS")
	perform("open")
	serve(11)
	check(sim.s.sold.loaf == 23 and not sim.act("prepare", "simit"), "locked at 23")
	serve(1)
	reload_game()
	check(sim.s.unlocked and sim.s.sold.loaf == 24 and not sim.s.menu.simit, "permanent optional unlock")
	perform("next")
	check(not sim.act("toggle", "loaf"), "last recipe protected")
	perform("toggle", "simit")
	perform("toggle", "loaf")
	produce("simit")
	check(sim.s.daily.purchases == 24 and sim.s.stock.sesame == 0, "simit consumes sesame")
	perform("open")
	check(not sim.act("toggle", "loaf"), "no menu mutation during shift")
	serve(5, "simit")
	check(sim.reason("upgrade") == "locked", "not offered at five sales")
	serve(1, "simit")
	check(sim.s.daily.revenue == 54 and sim.s.daily.cost == 24, "simit ledger")
	sim.step(240)
	check(sim.s.phase == "report" and sim.s.sold.simit == 6, "unserved excluded")
	perform("next")
	var cash: int = sim.s.cash
	check(sim.act("upgrade") and not sim.act("upgrade"), "no duplicate upgrade")
	finish()
	reload_game()
	check(sim.capacity() == 18 and sim.s.cash == cash - 160 and sim.profit() == 0, "investment and persistence")
	perform("toggle", "loaf")
	for i in 2:
		produce("simit")
	produce("loaf")
	check(sim.s.shelf.simit == 12 and sim.s.shelf.loaf == 6 and sim.demand() == 18, "expanded usable shelf")
	check(not sim.act("upgrade") and sim.s.daily.investment == 160, "one upgrade only")
	perform("open")
	serve(1, "loaf")
	serve(1, "simit")


func _shift_boundaries() -> void:
	print("Parallel production, unfinished orders and closing boundary")
	sim = Sim.new()
	perform("prepare")
	perform("bake")
	perform("prepare")
	check(sim.s.oven.left > 0 and sim.s.bench.left == 0 and not sim.act("bake"), "oven busy and bench independent")
	sim.step(30)
	perform("shelve")
	perform("bake")
	sim.step(sim.s.oven.left)
	perform("shelve")
	check(sim.s.shelf.loaf == 12, "full capacity")
	perform("buy")
	perform("prepare")
	perform("bake")
	sim.step(sim.s.oven.left)
	check(sim.reason("shelve") == "shelf_full" and not sim.s.oven.is_empty(), "keep finished tray")
	perform("buy")
	sim.step(sim.s.left - 4.0)
	check(sim.act("prepare"), "start prep near close")
	sim.step(30)
	check(sim.s.phase == "report" and sim.s.bench.left > 0 and sim.s.oven.left == 0, "work held")
	var remaining: float = sim.s.job.left
	reload_game()
	sim.step(1000)
	check(is_equal_approx(sim.s.job.left, remaining) and sim.s.shelf.loaf == 12, "report freezes stocks")
	check(sim.act("next"), "new shift with unfinished work")
	finish()
	check(sim.s.bench.left == 0 and not sim.s.oven.is_empty(), "resume work")
	perform("open")
	sim.step(32.5)
	check(sim.s.queue.size() == 3, "later queue cap")
	sim.step(13)
	check(sim.s.queue[0].id == 2, "45-second patience")
	sim.s.left = 0.1
	var before: int = sim.s.cash
	check(sim.act("sell"), "serve before close")
	sim.step(5.0)
	check(sim.s.phase == "report" and sim.s.daily.revenue == 0 and sim.s.cash == before - 12, "no partial sale")
	check(sim.s.shelf.loaf == 12 and sim.s.queue.is_empty(), "closing preserves goods")
	perform("next")
	perform("open")
	check(sim.act("sell"), "exact close order")
	sim.s.left = sim.s.job.left
	sim.step(2)
	check(sim.s.daily.revenue == 7 and sim.s.daily.cost == 3 and sim.s.shelf.loaf == 11, "exact boundary once")


func _rescue_order() -> void:
	print("Insolvency, restricted materials and recovery")
	sim = Sim.new()
	check(not sim.can_rescue(), "no labor while solvent")
	sim.s.day = 3
	sim.s.phase = "open"
	sim.s.stock = {"flour": 0, "yeast": 0, "sesame": 0}
	sim.s.cash = 0
	sim.step(1.0)
	var left: float = sim.s.left
	var patience: float = sim.s.queue[0].left
	check(sim.can_rescue() and sim.act("rescue") and not sim.act("rescue"), "one labor order")
	check(sim.act("prepare"), "rescue prep")
	sim.step(3)
	check(sim.act("cancel_rescue") and sim.s.cash == 0 and sim.s.stock.flour == 0, "no free stock")
	perform("rescue")
	perform("prepare")
	perform("bake")
	reload_game()
	sim.step(360)
	check(sim.s.rescue and sim.s.left == left and sim.s.queue[0].left == patience, "labor pauses shift and queue")
	check(sim.s.oven.rescue and not sim.act("prepare"), "exclusive ingredients")
	perform("shelve")
	check(sim.s.cash == 24 and sim.s.daily.labor == 24 and sim.s.sold.loaf == 0, "fixed labor only")
	check(not sim.can_rescue() and sim.s.shelf.loaf == 0, "no free product or repeat")
	perform("buy")
	perform("prepare")
	check(sim.s.cash == 6 and not sim.s.bench.rescue, "return to normal")
	sim.step(240)
	check(sim.s.cash == 0 and sim.s.daily.waived == 6 and sim.s.daily.expenses == 12, "no rollover debt")


func _stock_and_menu() -> void:
	print("Skip, invalid saves, blocked menu and unsellable stock")
	sim = Sim.new()
	perform("skip")
	check(sim.s.skipped and not sim.s.unlocked and sim.s.sold.loaf == 0 and sim.s.cash == 100, "skip cosmetic")
	check(sim.s.stock.flour == 2 and sim.s.shelf.loaf == 0 and not sim.act("prepare", "simit"), "no unlock on skip")
	var bad := sim.snapshot()
	bad.stock.erase("flour")
	check(not sim.restore(bad) and sim.s.stock.flour == 2, "invalid restore atomic")
	sim.s.day = 4
	sim.s.sold.loaf = 24
	sim.s.unlocked = true
	sim.s.shelf.simit = 12
	sim.s.cash = 0
	sim.s.stock.flour = 0
	check(sim.reason("open") == "empty_shelf" and not sim.act("rescue"), "no unsellable opening")
	sim.s.oven = {"recipe": "loaf", "left": 0.0, "rescue": false}
	sim.s.bench = sim.s.oven.duplicate()
	check(sim.reason("shelve") == "shelf_full", "blocked stations with off-menu stock")
	reload_game()
	perform("toggle", "simit")
	perform("toggle", "loaf")
	perform("open")
	serve(1, "simit")
	check(sim.s.cash == 9 and sim.s.shelf.simit == 11, "stock can be sold")
	serve(5, "simit")
	perform("shelve")
	perform("bake")
	check(sim.s.shelf.loaf == 6 and sim.s.oven.left == 24.0, "both blocked stations usable")


func _save_recovery() -> void:
	print("Real file round-trip and fallback with isolated user:// test files")
	var stem := "test_bakery_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var writer := Save.new(stem)
	sim = Sim.new()
	writer.settings.lang = "en"
	writer.settings.sound = false
	check(writer.save(sim), "initial save")
	check(sim.act("prepare"), "prepare before save")
	sim.step(3)
	check(writer.save(sim), "mid-prep save")
	var old: float = sim.s.bench.left
	sim.step(2)
	check(writer.save(sim), "rotate previous save")
	var loaded := Save.new(stem)
	sim = Sim.new()
	loaded.load_game(sim)
	check(loaded.settings.lang == "en" and not loaded.settings.sound, "settings persisted")
	check(is_equal_approx(sim.s.bench.left, old - 2.0) and sim.s.stock.flour == 1, "latest save restored")
	var broken := FileAccess.open(writer.path, FileAccess.WRITE)
	broken.store_string("{}")
	broken.close()
	var fallback := Save.new(stem)
	sim = Sim.new()
	fallback.load_game(sim)
	check(fallback.status == "restored" and is_equal_approx(sim.s.bench.left, old), "restore backup")
	check(FileAccess.get_file_as_string(writer.path) == "{}", "keep unreadable save")
	for suffix in ["", ".bak", ".tmp", ".writing"]:
		var path: String = writer.path + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
