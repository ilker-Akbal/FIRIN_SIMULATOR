extends SceneTree
## Small-shelf refills, close boundaries and two-generation recovery.
const Sim := preload("res://scripts/sim.gd")
const Saver := preload("res://scripts/save.gd")
const B := Sim.B
var sim := Sim.new()
var failures := 0
var checks := 0

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func fixture(profile := "balanced", busy := false):
	var d := Sim.new().snapshot()
	d.day = 20
	d.sold = {"loaf":80,"simit":60,"pogaca":60}
	d.menu = {"loaf":true,"simit":true,"pogaca":true}
	d.stock = {"flour":20,"yeast":20,"butter":20,"sesame":20}
	d.cash = 2000
	d.unlocked = true
	d.pastry_unlocked = true
	d.busy_unlocked = true
	d.busy_day = busy
	d.profile = profile
	d.bulk = Sim.offer(d.day)
	d.hire_cashier = true
	d.cashier = true
	check(sim.restore(d), "seed")

func act(action: String, recipe := "loaf"):
	check(sim.act(action, recipe), action + " " + recipe)
	while not sim.s.job.is_empty() and sim.s.phase != "report":
		sim.step(sim.s.job.left)

func tray(recipe: String, place := true):
	act("prepare", recipe)
	act("bake")
	sim.step(sim.s.oven.get("left", 0))
	if place: act("shelve")

func roundtrip(label: String):
	var other := Sim.new()
	var data := JSON.stringify(sim.snapshot(), "", true, true)
	check(other.restore(JSON.parse_string(data)) and JSON.stringify(other.snapshot()) == JSON.stringify(sim.snapshot()), label)

func next_tray() -> String:
	var plan := sim.production_plan()
	for recipe in plan:
		if plan[recipe].trays > 0: return recipe
	return ""

func small_shelf(profile: String, busy: bool, sequence: Array):
	fixture(profile, busy)
	var forecast := sim.estimated_profit()
	tray(sequence[0])
	tray(sequence[1])
	tray(sequence[2], false)
	if next_tray() != "": act("prepare", next_tray())
	act("open")
	roundtrip("locked order")
	for i in 300:
		if sim.s.phase == "report" or failures: break
		if sim.s.oven.get("left", 1) <= 0 and sim.shelf_count() + B.BATCH <= sim.capacity():
			act("shelve")
		elif sim.s.oven.is_empty() and not sim.s.bench.is_empty():
			act("bake")
		elif sim.s.bench.is_empty() and next_tray() != "":
			act("prepare", next_tray())
		else:
			sim.step(1)
	var expected := 24 if busy else 18
	check(sim.s.phase == "report" and sim.daily_sales() == expected and sim.profit() == forecast,
		"%s busy=%s %s sold=%d profit=%d forecast=%d" % [profile,busy,sequence,sim.daily_sales(),sim.profit(),forecast])
	roundtrip("small shelf close")

func closing(stage: String):
	fixture()
	act("hire_assistant")
	check(not sim.act("hire_assistant") and sim.s.cash == 1700, "one assistant fee")
	if stage != "assistant": act("assistant_off")
	if stage != "service": act("manual")
	tray("loaf")
	check(sim.reason("prepare", "loaf") == "already_planned", "keep room for other recipes")
	if stage in ["carry", "assistant"]: tray("simit", false)
	act("open")
	if stage == "carry":
		check(sim.act("shelve") and sim.s.job.stage == "carry", "tray in transit")
	elif stage in ["prepare", "bake"]:
		check(sim.act("prepare", "simit"), "start dough")
		sim.step(sim.s.job.left)
		if stage == "bake":
			sim.step(sim.s.job.left)
			act("bake")
	sim.step(0.15)
	if stage == "assistant": check(sim.s.transfer > 0, "assistant in transit")
	if stage == "service": check(sim.available("loaf") == 5, "one reserved")
	var wages := B.WAGE if stage == "service" else (B.ASSISTANT_WAGE if stage == "assistant" else 0)
	check(sim.s.daily.wages == wages and sim.s.cash == 1700 - wages, "on duty only")
	var stock: Dictionary = sim.s.stock.duplicate()
	sim.s.left = 0.15
	roundtrip("last frame " + stage)
	sim.step(1)
	var two := stage in ["carry", "assistant"]
	check(sim.s.phase == "report" and sim.daily_sales() == 0 and sim.s.service.is_empty(), "no phantom sale")
	check(sim.s.daily.waste == (12 if two else 6) and sim.s.daily.waste_cost == (42 if two else 18), "finished goods only")
	check(sim.s.cash == 1700 - wages - B.EXPENSE and sim.s.transfer == 0 and sim.shelf_count() == 0, "no second charge")
	roundtrip("report " + stage)
	check(sim.act("next") and sim.s.stock == stock, "ingredients preserved")
	if stage == "prepare": check(sim.s.bench.left > 0 and sim.s.job.action == "prepare", "dough preserved")
	if stage == "bake": check(sim.s.oven.left > 0, "oven preserved")
	if two: check(sim.s.job.is_empty() and sim.s.oven.is_empty(), "carry cancelled")

func recovery():
	fixture()
	var saver := Saver.new("rc3_recovery_" + str(OS.get_process_id()) + "_" + str(Time.get_ticks_usec()))
	check(saver.save(sim), "first generation")
	act("manual")
	check(saver.save(sim), "second generation")
	var file := FileAccess.open(saver.path, FileAccess.WRITE)
	file.store_string('{"body":')
	file.close()
	var other := Sim.new()
	saver.load_game(other)
	check(saver.status == "restored" and other.s.day == 20 and other.s.cashier, "partial write falls back")
	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(saver.path + suffix))

func one_tray_open():
	fixture()
	tray("loaf")
	act("open")
	var stock: Dictionary = sim.s.stock.duplicate()
	check(sim.s.plan.slice(0, 3) == ["loaf","loaf","loaf"], "serve available bread first")
	check(sim.reason("prepare", "pogaca") == "refill_simit" and not sim.act("prepare", "pogaca"),
		"keep the next slot free for simit")
	check(sim.s.stock == stock and sim.reason("prepare", "simit") == "", "no cost for blocked tray")

func _initialize():
	for profile in B.PASTRY_PROFILE_CYCLE:
		for busy in [false,true]:
			for first in B.RECIPES:
				for second in B.RECIPES:
					if first == second: continue
					var third := B.RECIPES.keys().filter(func(r): return r != first and r != second)
					small_shelf(profile, busy, [first, second, third[0]])
	one_tray_open()
	for stage in ["prepare","bake","carry","assistant","service"]: closing(stage)
	recovery()
	print("RC3 rules: 48 shifts, 5 closing boundaries, backup recovery. ", checks, " checks, ", failures, " failures")
	quit(int(failures > 0))
