extends SceneTree
## Focused boundary and compatibility tests. No production player files.

const Sim := preload("res://scripts/sim.gd")
const Save := preload("res://scripts/save.gd")
const B := preload("res://scripts/balance.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	_profiles()
	_unlock()
	_fees()
	_service()
	_wait_and_close()
	_migration()
	print("PHASE 2 LOGIC: %d / %d passed" % [checks - failures, checks])
	quit(int(failures > 0))


func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)


func fixture() -> Sim:
	var sim := Sim.new()
	sim.s.day = 6
	sim.s.sold = {"loaf": 42, "simit": 18}
	sim.s.unlocked = true
	sim.s.tutorial = 5
	sim.s.profile = "balanced"
	sim.s.menu.simit = true
	sim.s.shelf = {"loaf": 6, "simit": 6}
	return sim


func clone(sim: Sim) -> Sim:
	var restored := Sim.new()
	var data: Variant = JSON.parse_string(JSON.stringify(sim.snapshot(), "", true, true))
	check(restored.restore(data), "Snapshot round-trip")
	return restored


func _profiles() -> void:
	print("Profiles, eligibility, three menus per profile, previews and actual admissions")
	var early := Sim.new()
	early.s.day = 2
	early.s.shelf.loaf = 6
	check(early.expected_orders() == {"loaf": 12} and not early.act("toggle", "simit"), "Locked day 2")
	check(not early.act("cashier") and early.act("open"), "Early manual opening")
	early.step(B.SHIFT)
	check(early.act("next") and early.s.profile == "" and early.demand() == 18, "Day 3 legacy orders")
	early.s.unlocked = true
	early.s.sold = {"loaf": 24, "simit": 5}
	early.act("open")
	early.step(B.SHIFT)
	check(early.act("next") and early.s.profile == "", "Five simit do not trigger profiles")
	early.s.menu = {"loaf": false, "simit": true}
	early.s.shelf.simit = 6
	early.act("open")
	early.act("sell")
	early.step(5)
	check(early.s.sold.simit == 6 and early.s.profile == "" and early.demand() == 18, "No mid-day switch")
	early.step(B.SHIFT)
	for name in ["balanced", "loaf", "simit", "balanced"]:
		check(early.act("next") and early.s.profile == name, "Next eligible day " + name)
		early.s.profile_seen = true
		early = clone(early)
		check(early.s.profile == name and early.s.profile_seen, "Remember profile and introduction")
		early.act("open")
		early.step(B.SHIFT)

	var expected := {
		"balanced": [[12, 0], [9, 9], [0, 12]],
		"loaf": [[18, 0], [14, 4], [0, 6]],
		"simit": [[6, 0], [4, 14], [0, 18]]
	}
	for profile in expected:
		for i in 3:
			var sim := fixture()
			sim.s.profile = profile
			sim.s.upgraded = true
			var counts: Array = expected[profile][i]
			if i != 1:
				sim.act("toggle", "simit" if i == 0 else "loaf")
			var preview := sim.expected_orders()
			check(preview.get("loaf", 0) == counts[0] and preview.get("simit", 0) == counts[1]
				and preview.size() == (2 if i == 1 else 1), "Profile table %s / %d" % [profile, i])
			check(sim.expected_orders() == preview and sim.s.profile == profile
				and sim.s.plan.is_empty() and sim.s.arrived == 0, "Preview has no side effects")
			var margin: int = counts[0] * 4 + counts[1] * 5 - 12
			check(sim.estimated_profit() == margin and sim.act("cashier")
				and sim.estimated_profit() == margin - 18, "Estimated net, including negative case")
			# Pre-stock all orders to isolate admission and fee accounting.
			sim.s.shelf = {"loaf": counts[0], "simit": counts[1]}
			check(sim.act("open") and sim.s.plan.size() == counts[0] + counts[1]
				and sim.s.plan.is_read_only(), "Freeze plan")
			var plan: Array = sim.s.plan
			sim = clone(sim)
			check(sim.s.plan == plan and not sim.act("toggle", "loaf") and not sim.act("manual"), "Locked shift")
			var sequence := []
			for index in plan.size():
				if sim.s.queue.is_empty():
					sim.step(sim.s.arrival)
				if sim.s.queue.is_empty():
					break
				sequence.append(sim.s.queue[0].recipe)
				sim.step(2.0)
			check(sequence == plan and sim.s.daily.loaf == counts[0] and sim.s.daily.simit == counts[1],
				"Preview equals delivered orders")
			if i == 1 and profile != "balanced":
				var minority := "loaf" if profile == "simit" else "simit"
				var positions := []
				for index in sequence.size():
					if sequence[index] == minority:
						positions.append(index + 1)
				check(positions == [3, 7, 12, 16], "Minority orders distributed")
			check(sim.s.phase == "report" and sim.s.daily.wages == 18 and sim.profit() == margin - 18,
				"Full-plan profit matches forecast and no early refund")


func _unlock() -> void:
	print("Cashier threshold uses actual sales, including after a recovery order")
	var sim := fixture()
	sim.s.sold.loaf = 41
	sim.s.stock = {"flour": 0, "yeast": 0, "sesame": 0}
	sim.s.shelf = {"loaf": 0, "simit": 0}
	sim.s.cash = 0
	check(not sim.cashier_unlocked() and sim.reason("cashier") == "locked", "59 prior sales")
	check(sim.act("rescue") and sim.act("prepare"), "Accept private order")
	sim.step(15)
	sim.act("bake")
	sim.step(30)
	sim.act("shelve")
	sim.step(4)
	check(sim.s.cash == 24 and not sim.cashier_unlocked() and not sim.s.rescue, "Labor not a sale")
	sim.act("buy")
	sim.step(5)
	sim.act("prepare")
	sim.step(17)
	sim.act("bake")
	sim.step(30)
	sim.act("shelve")
	sim.step(4)
	check(sim.s.shelf.loaf == 6 and not sim.cashier_unlocked(), "Stocking not a sale")
	var events := []
	sim.event.connect(func(code: String): events.append(code))
	check(sim.act("open") and sim.act("sell") and not sim.act("sell"), "Manual sale accepted once")
	sim.step(5)
	check(sim.cashier_unlocked() and events.count("cashier_unlocked") == 1, "60th sale notifies once")
	check(sim.s.daily.wages == 0 and not sim.act("cashier"), "No mid-shift switch")
	sim.step(B.SHIFT)
	sim = clone(sim)
	check(sim.act("next") and sim.cashier_unlocked() and not sim.s.upgraded, "Permanent independent access")


func _fees() -> void:
	print("Affordability and manual fallback")
	var sim := fixture()
	sim.s.cash = 35
	sim.s.stock = {"flour": 0, "yeast": 0, "sesame": 0}
	check(sim.act("cashier") and sim.s.cash == 35 and sim.s.daily.wages == 0, "Select without payment")
	check(sim.act("buy"), "Spend after selection")
	sim.step(4)
	sim = clone(sim)
	check(sim.s.cash == 17 and sim.s.cashier and sim.reason("open") == "wages", "Recheck after restock")
	check(not sim.act("open") and sim.s.phase == "prep" and sim.s.cash == 17 and sim.s.daily.wages == 0,
		"Failed opening charges nothing")
	check(sim.act("manual") and not sim.act("cashier") and sim.act("open"), "Can switch to manual")
	check(sim.s.daily.wages == 0 and sim.s.cash == 17 and sim.s.service.is_empty(), "Manual has no fee")
	sim = fixture()
	sim.s.menu.simit = false
	sim.s.shelf.loaf = 0
	check(sim.act("cashier") and sim.reason("open") == "empty_shelf" and sim.s.cash == 100, "Off-menu stock")


func _service() -> void:
	print("Concurrent production, service reservation and completion")
	var sim := fixture()
	check(sim.act("cashier") and sim.estimated_profit() == 51, "Balanced expected profit")
	sim = clone(sim)
	check(sim.s.cash == 100 and sim.act("open"), "Charge on opening only")
	check(sim.s.daily.wages == 18 and sim.s.cash == 82 and not sim.act("open"), "Single fee")
	check(sim.s.service.id == 1 and sim.s.service.left == 2.0, "Start first service")
	check(sim.reason("sell") == "auto_service" and not sim.act("sell"), "Reject parallel manual sale")
	check(sim.act("prepare"), "Concurrent baker job")
	sim.step(0.8)
	sim = clone(sim)
	check(is_equal_approx(sim.s.service.left, 1.2) and sim.s.queue[0].left == 45.0, "Mid-service freeze")
	check(sim.s.daily.wages == 18 and sim.s.shelf.loaf == 6, "Reservation on shelf and no new wages")
	sim.step(1.2)
	check(sim.s.sold.loaf == 43 and sim.s.shelf.loaf == 5 and sim.s.cash == 89, "One sale")
	check(sim.s.job.action == "prepare" and sim.s.daily.revenue == 7 and sim.s.daily.cost == 3, "Parallel ledger")
	sim = clone(sim)
	sim.step(0.1)
	check(sim.s.sold.loaf == 43 and sim.s.service.is_empty(), "No replay after save")


func _wait_and_close() -> void:
	print("FIFO, waiting patience, exact and unfinished closing")
	var sim := fixture()
	sim.s.shelf.loaf = 0
	sim.s.oven = {"recipe": "loaf", "left": 0.0, "rescue": false}
	sim.act("cashier")
	sim.act("open")
	sim.step(12.0)
	check(sim.s.queue.size() == 2 and sim.s.queue[0].recipe == "loaf" and sim.s.service.is_empty()
		and sim.s.shelf.simit == 6 and sim.s.daily.revenue == 0, "Missing front item blocks next order")
	sim.act("shelve")
	sim.step(sim.s.job.left)
	sim.step(sim.s.job.left)
	check(sim.s.service.id == 1 and sim.s.shelf.loaf == 6, "Restock starts service")
	var front: float = sim.s.queue[0].left
	var second: float = sim.s.queue[1].left
	sim.step(1.0)
	check(sim.s.queue[0].left == front and sim.s.queue[1].left == second - 1.0, "Only first patience frozen")
	var bad := sim.snapshot()
	bad.service.id = 2
	check(not sim.restore(bad) and sim.s.service.id == 1, "Reject stale service")
	sim.step(1.0)
	check(sim.s.service.id == 2 and sim.s.shelf.loaf == 5 and sim.s.shelf.simit == 6, "Next service starts once")
	sim.step(2.0)
	check(sim.s.shelf.simit == 5 and sim.s.daily.revenue == 16, "Second sale exactly once")
	for exact in [false, true]:
		sim = fixture()
		sim.act("cashier")
		sim.act("open")
		sim.s.left = 2.0 if exact else 1.9
		sim.step(3.0)
		check(sim.s.phase == "report" and sim.s.queue.is_empty() and sim.s.service.is_empty(), "Release reservation")
		check(sim.s.shelf.loaf == (5 if exact else 6) and sim.s.cash == (77 if exact else 70),
			"Only a completed sale counts")
		sim = clone(sim)
		var closed := sim.snapshot()
		sim.step(20.0)
		check(sim.s == closed and sim.s.daily.wages == 18, "No late credit or double charge")
		check(sim.act("next") and not sim.s.cashier and sim.s.daily.wages == 0 and sim.s.plan.is_empty(),
			"New day resets service mode")


func _migration() -> void:
	print("Legacy v1 prep, active manual hand-off, v2 active cashier and backup compatibility")
	var sim := fixture()
	sim.s.profile = ""
	sim.s.menu.simit = false
	var prep := _v1(sim)
	check(sim.restore(prep, 1) and sim.s.profile == "" and sim.demand() == 18, "Migrated current prep stays legacy")
	check(sim.cashier_unlocked() and not sim.s.cashier and sim.s.daily.wages == 0, "Old real counters retained")
	sim = clone(sim)
	sim.act("open")
	sim.step(B.SHIFT)
	check(sim.act("next") and sim.s.profile == "balanced" and sim.demand() == 12, "Next prep adopts profiles")
	sim = fixture()
	sim.s.profile = ""
	sim.s.upgraded = true
	sim.s.sold = {"loaf": 24, "simit": 6}
	check(sim.restore(_v1(sim), 1) and not sim.cashier_unlocked() and sim.s.upgraded, "No invented sales")
	sim.s.sold = {"loaf": 42, "simit": 18}
	sim.s.oven = {"recipe": "simit", "left": 28.0, "rescue": false}
	sim.act("open")
	sim.step(12.0)
	sim.act("sell")
	sim.step(0.5)
	var stem := "phase2_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var store := Save.new(stem)
	var body := JSON.stringify({"version": 1, "settings": {"lang": "en", "sound": false},
		"sim": _v1(sim)}, "", true, true)
	var envelope := JSON.stringify({"body": body, "digest": body.sha256_text()})
	var file := FileAccess.open(store.path, FileAccess.WRITE)
	file.store_string(envelope)
	file.close()
	var restored := Sim.new()
	store.load_game(restored)
	check(store.previous_ok and store.settings.lang == "en" and not store.settings.sound, "v1 settings")
	check(restored.s.profile == "" and restored.s.plan == sim.s.plan and restored.s.queue == sim.s.queue,
		"Old open order sequence and waiting guests")
	check(restored.s.job == sim.s.job and restored.s.oven == sim.s.oven and restored.s.shelf == sim.s.shelf,
		"Partial manual order, oven, shelf")
	check(restored.s.upgraded and restored.s.cash == 100 and restored.s.daily.wages == 0, "No past fee")
	restored.step(4.0)
	check(restored.s.daily.loaf == 1 and restored.s.cash == 107, "Legacy hand-off once")
	check(store.save(restored) and FileAccess.get_file_as_string(store.path + ".bak") == envelope, "v1 backup preserved")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(store.path))
	check(JSON.parse_string(saved.body).version == 2, "Writes v2")
	restored.step(B.SHIFT)
	restored.act("next")
	restored.s.profile_seen = true
	restored.s.cashier_seen = true
	restored.act("cashier")
	restored.act("open")
	restored.step(0.75)
	check(store.save(restored), "Disk save in service")
	var resume := Sim.new()
	store.load_game(resume)
	check(resume.s.cashier_seen and resume.s.profile_seen and resume.s.profile == "balanced", "Persist introductions")
	check(resume.s.service.left == 1.25 and resume.s.daily.wages == 18 and resume.s.plan == restored.s.plan,
		"Disk service timer, wage and sequence")
	var cash: int = resume.s.cash
	resume.step(1.25)
	check(resume.s.cash == cash + 7 and resume.s.daily.loaf == 1, "Restored sale once")
	for suffix in ["", ".bak", ".tmp", ".writing"]:
		var path: String = store.path + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _v1(sim: Sim) -> Dictionary:
	var old := sim.snapshot()
	for key in ["profile", "profile_seen", "cashier", "cashier_seen", "plan", "service"]:
		old.erase(key)
	old.daily.erase("wages")
	old.job.erase("id")
	return old
