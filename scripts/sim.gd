extends RefCounted

signal changed
signal event(code: String)

const B := preload("res://scripts/balance.gd")
const Looks := preload("res://scripts/looks.gd")
const Production := preload("res://scripts/production.gd")
const Customers := preload("res://scripts/customers.gd")
const N := preload("res://scripts/neighborhood.gd")
const VERSION := 12
const COINS := {"coins_150":150, "coins_500":500, "coins_1200":1200}
const SPEED_SECONDS := 600.0
const NEW_COSTS := {"waste": 0, "waste_cost": 0, "rebates": 0}
const STORE_ENVIRONMENTS := ["play_test", "play", "apple_sandbox", "apple", "mock"]
const STORE_PRODUCTS := ["remove_banners", "neighborhood_orders"]
const NEW_DAILY := {"order_qty":0, "order_revenue":0, "order_cost":0, "ad_cash":0, "ad_source":0}
const STATIONS := {
	"prepare": "bench", "bake": "bench", "shelve": "oven",
	"sell": "counter", "buy": "store", "upgrade": "shelf"
}
const LEDGER := {
	"revenue": 0, "cost": 0, "expenses": 0, "waived": 0, "wages": 0, "promotion": 0,
	"waste": 0, "waste_cost": 0, "rebates": 0,
	"investment": 0, "purchases": 0, "labor": 0, "loaf": 0, "simit": 0, "pogaca": 0,
	"bulk_qty": 0, "bulk_revenue": 0, "bulk_cost": 0,
	"order_qty": 0, "order_revenue": 0, "order_cost": 0, "ad_cash": 0, "ad_source": 0
}

var s := {
	"cash": B.INITIAL_CASH, "day": 1, "phase": "prep", "left": B.SHIFT,
	"stock": B.INITIAL_STOCK.duplicate(), "shelf": {"loaf": 0, "simit": 0, "pogaca": 0},
	"sold": {"loaf": 0, "simit": 0, "pogaca": 0}, "menu": {"loaf": true, "simit": false, "pogaca": false},
	"pastry_unlocked": false, "pastry_seen": false,
	"unlocked": false, "upgraded": false, "rescue": false,
	"oven_upgraded": false, "oven_seen": false,
	"tutorial": 0, "skipped": false,
	"profile": "", "plan": [], "profile_seen": false, "cashier_seen": false,
	"busy_unlocked": false, "busy_seen": false, "busy_day": false, "interval": 0.0,
	"mastery_day": 0, "mastery_seen": false,
	"owned_looks": [Looks.DEFAULT], "look": Looks.DEFAULT, "look_seen": false,
	"cashier": false, "service": {},
	"wrapping": false, "tray_cart": false,
	"shoes": false, "mixer": false, "hire_cashier": false, "hire_assistant": false,
	"assistant": false, "transfer": 0.0,
	"bulk": {}, "bulk_seen": false,
	"order": {}, "stamps": [], "memories": [], "memory": "",
	"book": "", "book_stamps": [], "book_profiles": [], "restocked": false,
	"speed_left": SPEED_SECONDS, "ad_days": 0, "free_shift": {}, "coin_receipts": {},
	"store_rights": {}, "reward_offer": {}, "reward_paid_day": 0, "closing_cash": 0,
	"bench": {}, "oven": {}, "player": "center", "job": {},
	"queue": [], "arrived": 0, "arrival": 0.0, "daily": LEDGER.duplicate()
}
var _notices: Array[String] = []
var mastery_just_earned := false
# The current provider resolves this from verified rights in its own environment.
var neighborhood_owned := false
# Session control only. Saved durations in s always use game seconds.
var speed := 1


func can_change_speed() -> bool:
	return s.day >= 2 and s.phase in ["prep", "open"]


func toggle_speed() -> void:
	if can_change_speed() and (speed == 2 or s.speed_left > 0):
		speed = 2 if speed == 1 else 1


func capacity() -> int:
	return B.NEW_CAPACITY if s.upgraded else B.BASE_CAPACITY


func menu_limit() -> int:
	return B.RECIPES.size()


func menu_count() -> int:
	return s.menu.values().count(true)


func price(recipe: String = "loaf") -> int:
	return Production.price(s.stock, recipe)


func profit() -> int:
	return (s.daily.revenue + s.daily.labor + s.daily.rebates - s.daily.cost
		- s.daily.waste_cost - s.daily.expenses - s.daily.wages - s.daily.promotion)


static func wage(d: Dictionary, role: String) -> int:
	if d.free_shift.has(role): return 0
	return B.WAGE if role == "cashier" else B.ASSISTANT_WAGE


static func payroll(d: Dictionary) -> int:
	return (wage(d,"cashier") if d.cashier else 0) + (wage(d,"assistant") if d.assistant else 0)


func reward_available(kind: String) -> bool:
	if kind == "speed": return can_change_speed() and s.speed_left == 0
	return kind == "shift" and payroll(s) > 0 and reason("open", "loaf", 0, -1, true) == ""


# Commit the day, duty roster, waived payroll and any promotion in one save.
# No player action can waive pay. Only commerce calls this on a matched reward.
func open_sponsored(persist: Callable) -> bool:
	if not reward_available("shift"): return false
	var previous := s
	s = s.duplicate(true)
	for role in ["cashier","assistant"]:
		if s[role]: s.free_shift[role] = true
	_open()
	if not persist.call():
		s = previous
		_notices.pop_back()
		return false
	_publish()
	return true


# Budget is measured in real, foreground seconds. A frame crossing the
# boundary contains a boosted fraction and a remaining fraction at 1x.
func scaled_time(seconds: float, metered: bool) -> float:
	if speed != 2 or not can_change_speed(): return seconds
	if not metered: return seconds * 2.0
	var boosted := minf(seconds,s.speed_left)
	s.speed_left -= boosted
	if s.speed_left <= 0.000001:
		s.speed_left = 0.0
		speed = 1
	return seconds + boosted


static func _daily_assortment(d: Dictionary) -> void:
	d.menu = {"loaf":true, "simit":d.unlocked, "pogaca":d.pastry_unlocked}


func _travel(dest: String, carry: bool) -> float:
	return Production.travel(s.player, dest, carry) / (1.25 if s.shoes else 1.0)


func opening_cost() -> int:
	return payroll(s) + (B.PROMOTION if s.busy_day else 0)


static func _normal_total(record: Dictionary) -> int:
	return record.loaf + record.simit + record.pogaca


func normal_sales() -> int:
	return _normal_total(s.sold)


func daily_sales() -> int:
	return _normal_total(s.daily)


func cashier_unlocked() -> bool:
	return normal_sales() >= B.CASHIER_UNLOCK


func bulk_unlocked() -> bool:
	return normal_sales() >= B.BULK_UNLOCK


func oven_unlocked() -> bool:
	return normal_sales() >= B.OVEN_UNLOCK


static func offer(day: int) -> Dictionary:
	return {"day": day, "status": "offered", "qty": B.BATCH, "price": B.BULK_PRICE}


func bulk_pending() -> bool:
	return s.bulk.get("status") == "accepted"


func order_pending() -> bool:
	return s.order.get("status") == "accepted"


func _awaiting_delivery() -> bool:
	return order_pending() and s.order.stage < N.ORDERS[s.order.id].stages.size()


func available(recipe: String) -> int:
	var reserved: bool = s.service.get("recipe") == recipe or (s.job.get("action") == "sell" and s.job.recipe == recipe)
	return s.shelf[recipe] - int(reserved)


func book_progress(id: String) -> int:
	return N.book_progress(s, id)


func normal_complete() -> bool:
	return daily_sales() >= demand()


func shelf_count() -> int:
	return s.shelf.loaf + s.shelf.simit + s.shelf.pogaca


func pastry_in_production() -> int:
	# A carried tray still belongs to its source station until placement.
	return B.BATCH * (int(s.bench.get("recipe") == "pogaca") + int(s.oven.get("recipe") == "pogaca"))


func estimated_profit() -> int:
	var total := -B.EXPENSE - opening_cost()
	var orders := Customers.orders(s)
	for recipe in B.RECIPES:
		var item: Dictionary = B.RECIPES[recipe]
		var count := orders.count(recipe)
		var unit_cost := int(item.cost / B.BATCH)
		# Even a perfect shift discards leftovers from whole trays. The
		# forecast excludes outside revenue and its corresponding cost.
		var needed: int = count + N.remaining(s.order, recipe)
		if recipe == "pogaca" and bulk_pending(): needed += s.bulk.qty
		var trays := maxi(0, ceili((needed - s.shelf[recipe]) / float(B.BATCH)))
		var waste: int = s.shelf[recipe] + trays * B.BATCH - needed
		total += count * (item.price - unit_cost) - waste * unit_cost
	return total


func paid_expense() -> int:
	return s.daily.expenses - s.daily.waived


func demand() -> int:
	return Customers.orders(s).size()


func expected_orders() -> Dictionary:
	var counts := {}
	for recipe in Customers.orders(s):
		counts[recipe] = counts.get(recipe, 0) + 1
	counts.make_read_only()
	return counts


func production_plan() -> Dictionary:
	# Only count future arrivals and the live queue. The customer being
	# served and their item remain in the queue and on the shelf until sale.
	var remaining := []
	if s.phase == "prep":
		remaining = Customers.preview(s)
	elif s.phase == "open":
		remaining = s.plan.slice(s.arrived)
		for customer in s.queue:
			remaining.append(customer.recipe)

	var rows := {}
	for recipe in B.RECIPES:
		var normal := remaining.count(recipe)
		var bulk: int = s.bulk.qty if recipe == "pogaca" and bulk_pending() else 0
		var order := N.remaining(s.order, recipe)
		var shelf: int = s.shelf[recipe]
		var production := 0
		# During a carry the source still owns the tray until placement.
		for batch in [s.bench, s.oven]:
			if batch.get("recipe") == recipe and not batch.rescue:
				production += B.BATCH
		if not s.menu[recipe] and order == 0 and bulk == 0 and shelf == 0 and production == 0:
			continue
		var missing := maxi(0, normal + bulk + order - shelf - production)
		rows[recipe] = {
			"normal": normal, "bulk": bulk, "shelf": shelf, "production": production,
			"trays": ceili(missing / float(B.BATCH))
		}
		if order_pending():
			rows[recipe].order = order
	return rows


func can_rescue() -> bool:
	if s.phase == "report" or s.rescue or not s.job.is_empty():
		return false
	if not s.bench.is_empty() or not s.oven.is_empty() or s.shelf.loaf + s.shelf.simit > 0:
		return false
	# Any stocked regular recipe is part of the daily mix.
	if s.pastry_unlocked and s.shelf.pogaca > 0:
		return false
	if bulk_pending() and s.shelf.pogaca >= s.bulk.qty:
		return false
	# Check ingredient shortfalls before offering emergency work.
	return (price("loaf") > s.cash and (not s.unlocked or price("simit") > s.cash)
		and (not s.pastry_unlocked or price("pogaca") > s.cash))


func _bulk_reason(action: String, offer_day: int) -> String:
	if s.bulk.is_empty() or s.bulk.day != s.day or (offer_day != 0 and offer_day != s.day):
		return "bulk_closed"
	if s.phase == "open" and s.left <= 0:
		return "closed"
	if action == "accept_bulk":
		if not s.order.is_empty(): return "external_used"
		return "" if s.phase == "prep" and s.bulk.status == "offered" else "bulk_closed"
	if not bulk_pending():
		return "bulk_closed"
	if action == "deliver_bulk" and available("pogaca") < s.bulk.qty:
		return "bulk_missing"
	return ""


func _order_reason(action: String, id: String, day: int, stage: int) -> String:
	if not N.ORDERS.has(id): return "invalid"
	if day != 0 and day != s.day: return "order_closed"
	if s.rescue: return "rescue_active"
	if action == "accept_order":
		if not bulk_unlocked() or s.bulk.is_empty(): return "locked"
		if s.phase != "prep": return "not_prep"
		if not s.order.is_empty() or s.bulk.status != "offered": return "external_used"
		if id[0] != "F" and not neighborhood_owned: return "not_owned"
		var previous := N.previous(id)
		if previous != "" and previous not in s.stamps: return "order_previous"
		return N.requirements(s, id, demand())
	if not order_pending() or s.order.id != id or (stage >= 0 and s.order.stage != stage):
		return "order_closed"
	if not _awaiting_delivery(): return "order_final"
	if action == "cancel_order": return ""
	var next: Dictionary = N.ORDERS[id].stages[s.order.stage]
	if next.sales == 0 and s.phase != "prep": return "order_prep"
	if next.sales > 0 and s.phase != "open": return "order_shift"
	if daily_sales() < next.sales: return "order_sales"
	for item in next.items:
		if available(item) < next.items[item]: return "order_missing"
	return ""


func _look_reason(action: String, id: String) -> String:
	if not s.busy_unlocked:
		return "locked"
	if s.phase != "prep":
		return "not_prep"
	if not Looks.CATALOG.has(id):
		return "invalid"
	if action == "buy_look":
		if id in s.owned_looks:
			return "look_owned"
		return "money" if s.cash < Looks.CATALOG[id].price else ""
	if id not in s.owned_looks:
		return "not_owned"
	return "in_use" if id == s.look else ""


func reason(action: String, recipe: String = "loaf", offer_day := 0, stage := -1, sponsored := false) -> String:
	if action in ["accept_order", "deliver_order", "cancel_order"]:
		return _order_reason(action, recipe, offer_day, stage)
	if action == "memory":
		if recipe != "" and recipe not in N.MEMORIES: return "invalid"
		if s.phase != "prep": return "not_prep"
		if recipe != "" and recipe not in s.memories: return "not_owned"
		return "in_use" if recipe == s.memory else ""
	if action == "book":
		if recipe not in N.BOOK: return "invalid"
		if not s.mastery_day: return "locked"
		if s.phase != "prep": return "not_prep"
		if recipe in s.book_stamps: return "book_done"
		return "in_use" if recipe == s.book else ""
	if action in ["buy_look", "use_look"]:
		return _look_reason(action, recipe)
	if not B.RECIPES.has(recipe):
		return "invalid"
	if action == "next":
		return "" if s.phase == "report" else "invalid"
	if s.phase == "report":
		return "closed"
	if action == "skip" or action == "select":
		return ""
	if action == "cancel_rescue":
		return "" if s.rescue else "no_rescue"
	if s.rescue and action not in ["prepare", "bake", "shelve"]:
		return "rescue_active"
	if action in B.INVESTMENTS:
		var spec: Dictionary = B.INVESTMENTS[action]
		if s[action]: return "owned"
		if normal_sales() < spec.sales: return "locked"
		if s.phase != "prep": return "not_prep"
		if action == "hire_assistant" and not s.hire_cashier: return "need_cashier"
		if action == "mixer" and not s.bench.is_empty(): return "bench_full"
		if action == "tray_cart" and s.job.get("action") == "shelve": return "busy"
		return "money" if s.cash < spec.cost else ""
	if action in ["assistant_on", "assistant_off"]:
		if s.phase != "prep": return "not_prep"
		return "" if s.hire_assistant else "locked"
	if action == "upgrade_oven":
		if s.oven_upgraded:
			return "oven_owned"
		if not oven_unlocked():
			return "locked"
		if s.phase != "prep":
			return "not_prep"
		# Loading already commits the oven during the walk to the bench.
		if not s.oven.is_empty() or s.job.get("action") in ["bake", "shelve"]:
			return "oven_busy"
		return "money" if s.cash < B.OVEN_PRICE else ""
	if action in ["accept_bulk", "cancel_bulk", "deliver_bulk"]:
		return _bulk_reason(action, offer_day)
	if recipe == "pogaca":
		if s.rescue:
			return "rescue_active"
		if not bulk_unlocked() or (not s.pastry_unlocked and action in ["toggle", "sell"]):
			return "locked"
		if action == "prepare" and not s.pastry_unlocked:
			if not bulk_pending():
				return "bulk_required" if s.phase == "prep" and s.bulk.get("status") == "offered" and s.order.is_empty() else "bulk_closed"
			if s.shelf.pogaca >= s.bulk.qty:
				return "bulk_ready"
			if s.shelf.pogaca + pastry_in_production() >= s.bulk.qty:
				return "bulk_preparing"
	if action == "sell" and s.cashier and s.phase == "open":
		return "auto_service"
	if action in ["normal_day", "busy_day"]:
		if s.phase != "prep":
			return "not_prep"
		return "" if s.busy_unlocked else "locked"
	if action in ["cashier", "manual"]:
		if s.phase != "prep":
			return "not_prep"
		if not s.hire_cashier:
			return "need_cashier"
		return ""
	if action in ["buy", "wholesale", "prepare", "toggle"] and recipe == "simit" and not s.unlocked:
		return "locked"
	if action == "open" and s.phase == "prep" and s.menu.pogaca and bulk_pending():
		return "bulk_conflict"
	if action == "open" and s.phase == "prep" and order_pending():
		var problem := N.requirements(s, s.order.id, demand())
		if problem != "": return problem
		if N.ORDERS[s.order.id].stages[s.order.stage].sales == 0: return "order_prep"
	if not s.job.is_empty():
		return "busy"
	match action:
		"prepare":
			if not s.bench.is_empty():
				return "bench_full"
			if s.rescue:
				return "" if recipe == "loaf" and s.oven.is_empty() else "rescue_active"
			if not s.upgraded and s.menu.simit and s.menu.loaf and s.menu[recipe]:
				# Do not strand a needed recipe behind an unnecessary full
				# tray. Accepted café and neighborhood deliveries count too.
				var plan := production_plan()
				if plan[recipe].trays == 0:
					for key in plan:
						if plan[key].trays > 0: return "already_planned"
				if s.phase == "open" and s.menu.pogaca and not _awaiting_delivery():
					var first := Customers.next_refill(s)
					if first != "" and first != recipe: return "refill_" + first
			if price(recipe) > 0:
				return "materials"
		"bake":
			if not s.oven.is_empty():
				return "baking" if s.oven.left > 0.0 else "oven_full"
			if s.bench.is_empty():
				return "no_dough"
			if s.bench.left > 0.0:
				return "preparing"
		"shelve":
			if s.transfer > 0: return "assisting"
			if s.oven.is_empty():
				return "no_tray"
			if s.oven.left > 0.0:
				return "baking"
			if not s.rescue and shelf_count() + B.BATCH > capacity():
				return "shelf_full"
		"sell":
			return Customers.sale_reason(s)
		"wholesale":
			if s.cash < B.WHOLESALE * B.recipe(recipe).cost - B.REBATE: return "money"
		"buy":
			if price(recipe) == 0:
				return "enough"
			if price(recipe) > s.cash:
				return "money"
		"open":
			if s.phase != "prep":
				return "not_prep"
			if s.day == 1:
				return "first_day"
			if s.cash < opening_cost() - (payroll(s) if sponsored else 0):
				return "opening_money"
			for key in B.RECIPES:
				if s.menu[key] and s.shelf[key] > 0:
					return ""
			return "empty_shelf"
		"upgrade":
			if s.upgraded:
				return "owned"
			if s.sold.simit < B.EXPAND:
				return "locked"
			if s.phase != "prep":
				return "not_prep"
			if s.cash < B.UPGRADE:
				return "money"
		"rescue":
			if not can_rescue():
				return "no_rescue"
		_:
			return "invalid"
	return ""


func act(action: String, recipe: String = "loaf", offer_day := 0, stage := -1) -> bool:
	# Bind delivery clicks to the exact card shown. Two back-to-back stages
	# may have identical contents and both sales thresholds may already hold.
	if action == "deliver_order" and (stage < 0 or offer_day == 0):
		return false
	if reason(action, recipe, offer_day, stage) != "":
		return false
	match action:
		"memory":
			s.memory = recipe
		"book":
			s.book = recipe
		"accept_order":
			s.order = {"day":s.day, "id":recipe, "status":"accepted", "stage":0}
		"cancel_order", "deliver_order":
			if action == "cancel_order":
				s.order.status = "cancelled"
			else:
				N.deliver(s)
				if not _awaiting_delivery() and not N.ORDERS[recipe].final:
					_complete_order()
				else:
					_notices.append("order_delivered")
			if s.phase == "open" and normal_complete() and not _awaiting_delivery():
				_close()
		"buy_look", "use_look":
			var id := recipe
			if action == "buy_look":
				var cost: int = Looks.CATALOG[id].price
				s.cash -= cost
				s.daily.investment += cost
				s.owned_looks.append(id)
			s.look = id
		"select":
			if s.tutorial > 0:
				return true
			s.tutorial = 1
		"skip":
			s.skipped = true
		"next":
			speed = 1
			mastery_just_earned = false
			s.day += 1
			s.free_shift.clear()
			if s.ad_days >= 2: s.ad_days = 0
			s.phase = "prep"
			s.left = B.SHIFT
			s.daily = LEDGER.duplicate()
			s.order = {}
			s.restocked = false
			s.closing_cash = 0
			s.arrival = 0.0
			s.arrived = 0
			s.plan = []
			s.interval = 0.0
			s.busy_day = false
			s.busy_unlocked = normal_sales() >= B.BUSY_UNLOCK
			if not s.pastry_unlocked and normal_sales() >= B.PASTRY_UNLOCK:
				s.pastry_unlocked = true
				s.profile = "balanced"
			else:
				s.profile = Customers.next_profile(s)
			_daily_assortment(s)
			s.bulk = offer(s.day) if bulk_unlocked() else {}
		"accept_bulk":
			s.bulk.status = "accepted"
		"cancel_bulk", "deliver_bulk":
			if action == "deliver_bulk":
				s.bulk.status = "delivered"
				s.shelf.pogaca -= s.bulk.qty
				s.cash += s.bulk.price
				s.daily.bulk_qty = s.bulk.qty
				s.daily.bulk_revenue = s.bulk.price
				s.daily.bulk_cost = B.PASTRY.cost
				s.daily.revenue += s.bulk.price
				s.daily.cost += B.PASTRY.cost
				_notices.append("delivered")
			else:
				s.bulk.status = "cancelled"
			if s.phase == "open" and normal_complete():
				_close()
		"cashier", "manual":
			s.cashier = action == "cashier"
		"normal_day", "busy_day":
			s.busy_day = action == "busy_day"
		"upgrade_oven":
			# Immediate investment. Never interrupt a baker already working.
			s.cash -= B.OVEN_PRICE
			s.daily.investment += B.OVEN_PRICE
			s.oven_upgraded = true
			_notices.append("oven_upgraded")
		"open":
			_open()
		"shoes", "mixer", "hire_cashier", "hire_assistant", "wrapping", "tray_cart":
			var cost: int = B.INVESTMENTS[action].cost
			s.cash -= cost
			s.daily.investment += cost
			s[action] = true
			if action == "hire_cashier": s.cashier = true
			if action == "hire_assistant": s.assistant = true
		"assistant_on", "assistant_off":
			s.assistant = action == "assistant_on"
		"rescue":
			s.rescue = true
		"cancel_rescue":
			# Rescue orders are exclusive. Their ingredients never enter stock.
			s.job = {}
			s.oven = {}
			s.bench = {}
			s.rescue = false
		_:
			# Commit purchases and reserve ingredients once, on explicit confirmation.
			# They remain accounted for if the shift ends while the baker walks.
			match action:
				"prepare":
					Production.portion(s, recipe)
					s.tutorial = maxi(s.tutorial, 1)
				"wholesale":
					Production.wholesale(s, recipe)
					action = "buy"
				"buy":
					Production.restock(s, recipe)
				"upgrade":
					s.cash -= B.UPGRADE
					s.daily.investment += B.UPGRADE
					s.upgraded = true
				"sell":
					recipe = s.queue[0].recipe
				"bake":
					recipe = s.bench.recipe
				"shelve":
					recipe = s.oven.recipe
			var destination: String = STATIONS[action]
			_job(action, recipe, "walk", destination, _travel(destination, false))
			if s.job.left == 0.0:
				_finish_stage()
	_publish()
	return true


func _job(action: String, recipe: String, stage: String, to: String, seconds: float) -> void:
	s.job = {
		"action": action, "recipe": recipe, "stage": stage,
		"from": s.player, "to": to, "duration": seconds, "left": seconds
	}
	if action == "sell":
		s.job.id = s.queue[0].id


func _finish_stage() -> void:
	var task: Dictionary = s.job
	s.player = task.to
	s.job = {}
	if task.stage == "walk":
		if task.action in ["bake", "shelve"]:
			var dest := "oven" if task.action == "bake" else "shelf"
			var travel := _travel(dest, true)
			if task.action == "shelve": travel = B.shelf_time(s, travel)
			_job(task.action, task.recipe, "carry", dest, travel)
		else:
			var duration: float = s.bench.left if task.action == "prepare" else B.WORK[task.action]
			if task.action == "sell": duration = B.checkout_time(s, false)
			_job(task.action, task.recipe, "work", s.player, duration)
		return
	if task.action == "buy" and task.stage == "work":
		_job("buy", task.recipe, "carry", "bench", _travel("bench", true))
		return
	match task.action:
		"prepare":
			s.bench.left = 0.0
			s.tutorial = maxi(s.tutorial, 2)
			_notices.append("dough_ready")
		"bake":
			Production.load_oven(s)
		"shelve":
			var result := Production.unload_oven(s)
			_notices.append(result)
			if result == "shelved":
				if s.phase == "open" and not normal_complete(): s.restocked = true
				s.tutorial = maxi(s.tutorial, 4)
				if s.day == 1 and s.phase == "prep":
					_open()
		"sell":
			_complete_sale(task)
		"buy":
			_notices.append("bought")
		"upgrade":
			_notices.append("upgraded")


func _complete_sale(order: Dictionary) -> void:
	if Customers.sale_reason(s) != "":
		return
	if order.id != s.queue[0].id or order.recipe != s.queue[0].recipe:
		return
	var was_locked := not cashier_unlocked()
	_notices.append("sale")
	s.tutorial = 5
	if Customers.serve(s):
		_notices.append("unlocked")
	if was_locked and cashier_unlocked():
		_notices.append("cashier_unlocked")
	if N.check_book(s): _notices.append("book_stamp")


func _complete_order() -> void:
	var id: String = s.order.id
	s.order.status = "completed"
	if id not in s.stamps:
		s.stamps.append(id)
		if N.ORDERS[id].final:
			s.memories.append(id[0])
			if s.memories.size() == 1: s.memory = id[0]
			_notices.append("memory_earned")
	if N.check_book(s, true): _notices.append("book_stamp")
	_notices.append("order_completed")


func _open() -> void:
	s.plan = Customers.preview(s)
	s.interval = Customers.interval(s)
	s.cash -= opening_cost()
	s.daily.wages = payroll(s)
	s.daily.promotion = B.PROMOTION if s.busy_day else 0
	s.phase = "open"
	Customers.admit(s)
	Customers.start_service(s)
	_notices.append("opened")


func _discard_ready_goods() -> void:
	# A tray in transit still belongs to its oven until it is placed.
	for key in B.RECIPES:
		var qty: int = s.shelf[key]
		s.shelf[key] = 0
		if s.oven.get("recipe") == key and s.oven.left <= 0 and not s.oven.rescue:
			qty += B.BATCH
			s.oven = {}
			if s.job.get("action") == "shelve":
				s.job = {}
				s.player = "shelf"
		s.daily.waste += qty
		s.daily.waste_cost += qty * int(B.RECIPES[key].cost / B.BATCH)
	s.transfer = 0.0


func _close() -> void:
	if s.phase != "open":
		return
	speed = 1
	s.service = {}
	if bulk_pending():
		s.bulk.status = "expired"
	if s.job.get("action") == "sell":
		# An unfinished hand-off has no cash or inventory effect.
		s.player = "counter"
		s.job = {}
	s.queue.clear()
	_discard_ready_goods()
	s.phase = "report"
	if order_pending():
		if not _awaiting_delivery() and normal_complete():
			_complete_order()
		else:
			s.order.status = "expired"
	s.daily.expenses = B.EXPENSE
	s.daily.waived = maxi(0, B.EXPENSE - s.cash)
	s.cash = maxi(0, s.cash - B.EXPENSE)
	s.closing_cash = s.cash
	s.ad_days = mini(2,s.ad_days+1)
	if s.day >= 2 and daily_sales() > 0 and s.reward_offer.is_empty() and s.reward_paid_day < s.day:
		s.reward_offer = {"day":s.day, "amount":mini(24, daily_sales()),
			"id":"%d-%s" % [s.day, Crypto.new().generate_random_bytes(16).hex_encode()]}
	mastery_just_earned = _record_mastery(s)
	_notices.append("closed")


static func _record_mastery(d: Dictionary) -> bool:
	# The report still owns the opening plan, sales and café order for d.day.
	if d.mastery_day != 0 or d.phase != "report" or not d.busy_unlocked or not d.busy_day:
		return false
	var daily: Dictionary = d.daily
	if d.plan.size() != B.BUSY_CAP or d.arrived != B.BUSY_CAP or _normal_total(daily) != B.BUSY_CAP:
		return false
	if (d.bulk.get("status") != "delivered" or d.bulk.day != d.day
			or d.bulk.qty != B.BATCH or daily.bulk_qty != B.BATCH):
		return false
	# Also reconcile the ledger before recognizing an older closed day.
	var revenue := B.BULK_PRICE
	var cost := B.PASTRY.cost
	for recipe in B.RECIPES:
		var count: int = d.plan.count(recipe)
		if count == 0 or daily[recipe] != count or d.sold[recipe] < count:
			return false
		var item: Dictionary = B.RECIPES[recipe]
		revenue += count * item.price
		cost += count * int(item.cost / B.BATCH)
	if daily.expenses != B.EXPENSE or daily.revenue != revenue or daily.cost != cost:
		return false
	d.mastery_day = d.day
	d.mastery_seen = true
	return true


func _publish() -> void:
	var notices := _notices
	_notices = []
	changed.emit()
	for message in notices:
		event.emit(message)


# Advance only to the next boundary, so even a long step cannot repeat a
# transaction, count time twice, or consume production time after closing.
func step(dt: float) -> void:
	while dt > 0.0 and s.phase != "report":
		var running: bool = s.phase == "open"
		if (running and s.assistant and not s.rescue and s.transfer <= 0
				and s.oven.get("left", 1.0) <= 0 and s.job.get("action") != "shelve"
				and shelf_count() + B.BATCH <= capacity()):
			s.transfer = B.shelf_time(s)
		var heating: bool = s.oven.get("left", 0.0) > 0.0
		var busy: bool = not s.job.is_empty()
		if not (running or heating or busy):
			return
		var tick := minf(dt, s.transfer) if s.transfer > 0 else dt
		if busy:
			tick = minf(tick, s.job.left)
		if heating:
			tick = minf(tick, s.oven.left)
		if running:
			tick = minf(tick, s.left)
			if not s.service.is_empty():
				tick = minf(tick, s.service.left)
			if s.arrival > 0.0 and s.arrived < demand():
				tick = minf(tick, s.arrival)
			if s.day > 1:
				var first := Customers.protected_count(s)
				if s.queue.size() > first:
					tick = minf(tick, s.queue[first].left)
			s.left -= tick
			if Customers.advance(s, tick) > 0:
				_notices.append("left")
		dt -= tick
		var boundary := false
		if s.transfer > 0:
			s.transfer -= tick
			if s.transfer <= 0:
				_notices.append(Production.unload_oven(s))
				s.restocked = not normal_complete()
				boundary = true
		if heating:
			s.oven.left -= tick
			if s.oven.left <= 0.0:
				s.tutorial = maxi(s.tutorial, 3)
				_notices.append("baked")
		if busy:
			s.job.left -= tick
			if s.job.action == "prepare" and s.job.stage == "work":
				s.bench.left = s.job.left
			if s.job.left <= 0.0:
				_finish_stage()
				boundary = true
		if running:
			if not s.service.is_empty():
				s.service.left -= tick
				# Decimal round-trip can leave a fraction of a nanosecond.
				if s.service.left <= 1e-9:
					var order: Dictionary = s.service
					s.service = {}
					_complete_sale(order)
					boundary = true
			if s.left <= 0.0 or (normal_complete() and not bulk_pending() and not _awaiting_delivery()):
				_close()
			else:
				if Customers.admit(s):
					boundary = true
				if Customers.start_service(s):
					boundary = true
		if boundary or not _notices.is_empty():
			_publish()


func snapshot() -> Dictionary:
	return s.duplicate(true)


static func _restore_looks(data: Dictionary, version: int) -> void:
	# Unknown cosmetic IDs cannot invalidate gameplay or grant ownership.
	var owned := [Looks.DEFAULT]
	if version >= 7 and data.get("owned_looks") is Array:
		for id in data.owned_looks:
			if id is String and Looks.CATALOG.has(id) and id not in owned:
				owned.append(id)
	data.owned_looks = owned
	if not data.get("look") is String or data.look not in owned:
		data.look = Looks.DEFAULT
	if version < 7 or not data.get("look_seen") is bool:
		data.look_seen = false


func restore(data: Variant, version := VERSION) -> bool:
	if not data is Dictionary or version < 1 or version > VERSION:
		return false
	var copy: Dictionary = data.duplicate(true)
	if version < 12:
		copy.merge({"speed_left":SPEED_SECONDS, "free_shift":{}, "ad_days":0, "coin_receipts":{}}, true)
	if version < 9:
		# Keep the actual cafe record as today's external-work gate. Never
		# reconstruct an ad offer or notebook progress from a historical day.
		if not copy.get("daily") is Dictionary: return false
		copy.daily.merge(NEW_DAILY, true)
		copy.merge({"order":{}, "stamps":[], "memories":[], "memory":"",
			"book":"", "book_stamps":[], "book_profiles":[], "restocked":false,
			"store_rights":{}, "reward_offer":{}, "reward_paid_day":0,
			"closing_cash":copy.get("cash") if copy.get("phase") == "report" else 0}, true)
	if version < 8:
		copy.mastery_day = 0
		copy.mastery_seen = false
	_restore_looks(copy, version)
	if version < 6:
		# The existing day stays normal. Eligibility is checked on next prep.
		if not copy.get("daily") is Dictionary or not _counts(copy, ["day"]) or copy.day == 0:
			return false
		copy.busy_unlocked = false
		copy.busy_seen = false
		copy.busy_day = false
		copy.interval = 0.0 if copy.get("phase") == "prep" else Customers.interval(copy)
		copy.daily.promotion = 0
	if version < 5:
		# Café sales stay separate. Even an eligible old prep keeps its
		# original plan until the next day transition.
		for key in ["sold", "daily", "menu"]:
			if not copy.get(key) is Dictionary:
				return false
		if copy.menu.get("pogaca", false) != false:
			return false
		copy.menu.pogaca = false
		copy.sold.pogaca = 0
		copy.daily.pogaca = 0
		copy.pastry_unlocked = false
		copy.pastry_seen = false
	if version < 4:
		# Legacy investment already includes shelf spend. Keep tray timers intact.
		copy.oven_upgraded = false
		copy.oven_seen = false
	if version < 3:
		for key in ["daily", "stock", "shelf", "sold"]:
			if not copy.get(key) is Dictionary:
				return false
		if not _counts(copy, ["day"]) or not _counts(copy.sold, B.RECIPES.keys()):
			return false
		copy.stock.butter = 0
		copy.shelf.pogaca = 0
		copy.daily.merge({"bulk_qty": 0, "bulk_revenue": 0, "bulk_cost": 0}, true)
		copy.bulk_seen = false
		copy.bulk = {}
		if copy.get("phase") == "prep" and _normal_total(copy.sold) >= B.BULK_UNLOCK:
			copy.bulk = offer(copy.day)
	if version == 1:
		# Old saves complete today's prep or shift using the original demand.
		# A profile can only be selected by the next new-day transition.
		copy.merge({"profile": "", "plan": [], "cashier": false, "service": {},
			"profile_seen": false, "cashier_seen": false}, true)
		copy.daily.wages = 0
	if version < 11:
		copy.merge({"wrapping":false, "tray_cart":false}, true)
	if version < 10:
		if not copy.get("daily") is Dictionary or not copy.get("sold") is Dictionary: return false
		if not _counts(copy.sold, B.RECIPES.keys()) or not copy.get("cashier") is bool: return false
		copy.daily.merge(NEW_COSTS, true)
		copy.merge({"shoes":false, "mixer":false, "hire_cashier":copy.cashier,
			"hire_assistant":false, "assistant":false, "transfer":0.0}, true)
		# Do not reprice a running shift or throw away products from a past report.
		if copy.sold.loaf >= B.UNLOCK: copy.unlocked = true
		if copy.get("phase") == "prep":
			if not copy.get("bulk") is Dictionary or not _counts(copy, ["day"]): return false
			if _normal_total(copy.sold) >= B.BULK_UNLOCK and copy.bulk.is_empty():
				copy.bulk = offer(copy.day)
			if _normal_total(copy.sold) >= B.PASTRY_UNLOCK and not copy.get("pastry_unlocked"):
				copy.pastry_unlocked = true
				copy.profile = "balanced"
			if not copy.get("unlocked") is bool or not copy.get("pastry_unlocked") is bool: return false
			_daily_assortment(copy)
	if not _valid(copy, version == 1):
		return false
	if version < 8 and copy.phase == "report":
		_record_mastery(copy)
	copy.plan.make_read_only()
	s = copy
	speed = 1
	mastery_just_earned = false
	_notices.clear()
	return true


# JSON stores all numbers as doubles. Restore integer counts explicitly,
# leaving time values fractional. Never install a partially validated state.
func _counts(record: Dictionary, fields: Array) -> bool:
	for key in fields:
		var n: Variant = record.get(key)
		if typeof(n) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(n) or n < 0 or n != int(n):
			return false
		record[key] = int(n)
	return true


func _timer(record: Dictionary, key: String = "left") -> bool:
	var n: Variant = record.get(key)
	return typeof(n) in [TYPE_FLOAT, TYPE_INT] and is_finite(n) and n >= 0


func _valid_bulk(d: Dictionary) -> bool:
	var unlocked := _normal_total(d.sold) >= B.BULK_UNLOCK
	var pastry: int = d.shelf.pogaca
	for station in [d.bench, d.oven]:
		if station.get("recipe") == "pogaca":
			if d.rescue:
				return false
			pastry += B.BATCH
	if not d.pastry_unlocked and pastry not in [0, B.BATCH]:
		return false
	if not unlocked and (pastry != 0 or d.stock.butter > 0 or d.bulk_seen):
		return false
	var order: Dictionary = d.bulk
	if order.is_empty():
		if unlocked and d.phase == "prep":
			return false
	else:
		if not unlocked or not _counts(order, ["day", "price", "qty"]):
			return false
		if order.day != d.day or order.price != B.BULK_PRICE or order.qty != B.BATCH:
			return false
		if order.get("status") not in ["offered", "accepted", "cancelled", "delivered", "expired"]:
			return false
		if order.status == "expired" and d.phase != "report":
			return false
		if d.phase == "report" and order.status == "accepted":
			return false
		if d.phase == "open" and order.status == "accepted" and d.menu.pogaca:
			return false
	var daily: Dictionary = d.daily
	if order.get("status") == "delivered":
		return ((d.pastry_unlocked or pastry == 0) and daily.bulk_qty == B.BATCH and daily.bulk_cost == B.PASTRY.cost
			and daily.bulk_revenue == B.BULK_PRICE and daily.cost >= daily.bulk_cost and daily.revenue >= daily.bulk_revenue)
	return daily.bulk_qty == 0 and daily.bulk_cost == 0 and daily.bulk_revenue == 0


func _valid_store(d: Dictionary) -> bool:
	for environment in d.store_rights:
		if environment not in STORE_ENVIRONMENTS or not N.unique_ids(d.store_rights[environment], STORE_PRODUCTS):
			return false
	if d.reward_paid_day > d.day or d.daily.ad_source > d.reward_paid_day or d.daily.ad_cash > 24:
		return false
	if (d.daily.ad_source == 0) != (d.daily.ad_cash == 0): return false
	if d.phase != "report" and d.closing_cash != 0: return false
	if d.reward_offer.is_empty(): return true
	var reward: Dictionary = d.reward_offer
	if not _counts(reward, ["day", "amount"]) or not reward.get("id") is String or reward.id.is_empty():
		return false
	if reward.day < 2 or reward.day > d.day or reward.day <= d.reward_paid_day or reward.amount < 1 or reward.amount > 24:
		return false
	if reward.day == d.day and (d.phase != "report" or reward.amount != mini(24, _normal_total(d.daily))):
		return false
	return true


func _valid(d: Dictionary, legacy: bool) -> bool:
	if not d.has_all(s.keys()) or not _counts(d, ["cash", "day", "arrived", "tutorial", "mastery_day"]):
		return false
	if not _timer(d,"speed_left") or d.speed_left > SPEED_SECONDS: return false
	if not _counts(d,["ad_days"]) or d.ad_days > (2 if d.phase == "report" else 1): return false
	if not d.free_shift is Dictionary or not d.coin_receipts is Dictionary: return false
	for role in d.free_shift:
		if role not in ["cashier","assistant"] or d.free_shift[role] != true or d.get("hire_"+role) != true: return false
	for receipt in d.coin_receipts:
		if not receipt is String or receipt.length()!=64 or not receipt.is_valid_hex_number(false) or d.coin_receipts[receipt] not in COINS: return false
	if not _counts(d, ["reward_paid_day", "closing_cash"]) or not d.book is String or not d.memory is String:
		return false
	for key in ["unlocked", "upgraded", "rescue", "skipped", "cashier", "cashier_seen",
			"profile_seen", "bulk_seen", "oven_upgraded", "oven_seen", "pastry_unlocked", "pastry_seen",
			"busy_unlocked", "busy_seen", "busy_day", "mastery_seen", "restocked"]:
		if not d[key] is bool:
			return false
	for key in ["stock", "shelf", "sold", "menu", "bench", "oven", "job", "daily", "service", "bulk",
			"store_rights", "reward_offer", "order"]:
		if not d[key] is Dictionary:
			return false
	for key in B.RECIPES:
		if not d.menu.get(key) is bool:
			return false
	var selected: int = d.menu.values().count(true)
	if selected < 1 or selected > B.RECIPES.size() or d.menu.size() != B.RECIPES.size():
		return false
	if (d.menu.simit and not d.unlocked) or (d.menu.pogaca and not d.pastry_unlocked):
		return false
	if not _counts(d.stock, B.INGREDIENTS.keys()) or not _counts(d.daily, LEDGER.keys()):
		return false
	if not _counts(d.sold, B.RECIPES.keys()) or not _counts(d.shelf, B.RECIPES.keys()):
		return false
	var sales := _normal_total(d.sold)
	if d.busy_unlocked:
		if sales < B.BUSY_UNLOCK or not d.pastry_unlocked:
			return false
	elif d.busy_day or d.busy_seen or d.mastery_seen:
		return false
	if d.mastery_day > 0 and (not d.mastery_seen or d.mastery_day > d.day
			or (d.mastery_day == d.day and d.phase != "report")):
		return false
	if d.pastry_unlocked:
		if sales < B.PASTRY_UNLOCK or not d.unlocked:
			return false
	elif d.sold.pogaca or d.daily.pogaca or d.pastry_seen:
		return false
	if not _valid_bulk(d):
		return false
	if d.day == 0 or d.tutorial > 5 or d.phase not in ["open", "prep", "report"]:
		return false
	if not _timer(d) or not _timer(d, "arrival") or not _timer(d, "interval") or not B.POSITIONS.has(d.player):
		return false
	if d.interval != (0.0 if d.phase == "prep" else Customers.interval(d)) or d.arrival > d.interval:
		return false
	if d.unlocked != (d.sold.loaf >= B.UNLOCK) or (d.upgraded and d.sold.simit < B.EXPAND):
		return false
	if d.oven_upgraded and sales < B.OVEN_UNLOCK:
		return false
	if d.shelf.loaf + d.shelf.simit + d.shelf.pogaca > (B.NEW_CAPACITY if d.upgraded else B.BASE_CAPACITY):
		return false
	if not d.queue is Array or d.queue.size() > Customers.traffic(d.day).limit:
		return false
	if d.phase != "open" and not d.queue.is_empty():
		return false
	if not d.profile is String or not d.plan is Array:
		return false
	if d.pastry_unlocked:
		if d.profile not in B.PASTRY_PROFILE_CYCLE:
			return false
	elif d.profile != "" and (d.profile not in B.PROFILE_CYCLE or d.day < B.PROFILE_DAY
			or not d.unlocked or d.sold.simit < B.PROFILE_SIMIT):
		return false
	if legacy and d.phase != "prep":
		d.plan = Customers.preview(d)
	if d.phase == "prep":
		if not d.plan.is_empty() or d.arrived != 0:
			return false
	elif not Customers.valid_plan(d):
		return false
	if not d.order.is_empty() and not _counts(d.order, ["day", "stage"]):
		return false
	if d.phase != "report" and (d.daily.waste or d.daily.waste_cost): return false
	if d.daily.waste > B.NEW_CAPACITY + B.BATCH: return false
	if d.daily.waste_cost < d.daily.waste * 3 or d.daily.waste_cost > d.daily.waste * 5: return false
	if d.daily.rebates % B.REBATE or d.daily.rebates > d.daily.purchases: return false
	if not _valid_store(d) or not N.valid(d):
		return false
	for key in B.INVESTMENTS:
		if not d[key] is bool or (d[key] and sales < B.INVESTMENTS[key].sales): return false
	if d.cashier and not d.hire_cashier: return false
	if not d.assistant is bool or (d.assistant and not d.hire_assistant): return false
	if d.hire_assistant and not d.hire_cashier: return false
	if not _timer(d, "transfer") or d.transfer > B.shelf_time(d): return false
	if d.transfer > 0 and (not d.assistant or d.phase != "open" or d.rescue
			or d.oven.get("left") != 0 or d.job.get("action") == "shelve"
			or _normal_total(d.shelf) + B.BATCH > (B.NEW_CAPACITY if d.upgraded else B.BASE_CAPACITY)): return false
	if d.daily.wages != (payroll(d) if d.phase != "prep" else 0):
		return false
	if d.daily.promotion != (B.PROMOTION if d.busy_day and d.phase != "prep" else 0):
		return false
	var previous := 0
	for customer in d.queue:
		if not customer is Dictionary or not _counts(customer, ["id"]) or not _timer(customer):
			return false
		if customer.id <= previous or customer.id > d.arrived or customer.get("recipe") != d.plan[customer.id - 1]:
			return false
		previous = customer.id
	if not d.service.is_empty():
		if not d.cashier or d.rescue or not _timer(d.service) or d.service.left <= 0 or d.service.left > B.checkout_time(d, true):
			return false
		if not _valid_order(d, d.service):
			return false
	for batch in [d.oven, d.bench]:
		if batch.is_empty():
			continue
		if not _timer(batch) or not B.RECIPES.has(batch.get("recipe")):
			return false
		if batch.get("rescue") != d.rescue or batch.recipe == "simit" and not d.unlocked:
			return false
	if not d.oven.is_empty() and d.oven.left > B.bake_time(d.oven.recipe, d.oven_upgraded):
		return false
	var job: Dictionary = d.job
	if d.bench.get("left", 0.0) > 0.0 and job.get("action") != "prepare":
		return false
	if job.is_empty():
		return true
	if not _timer(job) or not _timer(job, "duration") or job.left > job.duration or job.duration <= 0:
		return false
	if job.get("from") != d.player or not B.POSITIONS.has(job.get("to")):
		return false
	if not STATIONS.has(job.get("action")):
		return false
	if not B.RECIPES.has(job.get("recipe")):
		return false
	if job.recipe == "pogaca" and (d.rescue or sales < B.BULK_UNLOCK):
		return false
	if job.get("stage") not in ["walk", "carry", "work"]:
		return false
	match job.action:
		"prepare":
			return d.bench.get("recipe") == job.recipe
		"bake":
			return d.bench.get("recipe") == job.recipe and d.oven.is_empty()
		"shelve":
			return d.oven.get("recipe") == job.recipe
		"sell":
			if legacy and not d.queue.is_empty():
				job.id = d.queue[0].id
			return not d.cashier and _valid_order(d, job)
	return true


func _valid_order(d: Dictionary, order: Dictionary) -> bool:
	return (Customers.sale_reason(d) == "" and _counts(order, ["id"])
		and order.id == d.queue[0].id and order.get("recipe") == d.queue[0].recipe)
