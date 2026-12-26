extends RefCounted

const B := preload("res://scripts/balance.gd")


static func traffic(day: int) -> Dictionary:
	return B.TRAFFIC[mini(day, B.TRAFFIC.size()) - 1]


static func interval(s: Dictionary) -> float:
	return B.BUSY_INTERVAL if s.busy_day else traffic(s.day).interval


static func next_profile(s: Dictionary) -> String:
	if not s.pastry_unlocked and (s.day < B.PROFILE_DAY or not s.unlocked or s.sold.simit < B.PROFILE_SIMIT):
		return ""
	var cycle := B.PASTRY_PROFILE_CYCLE if s.pastry_unlocked else B.PROFILE_CYCLE
	return cycle[(cycle.find(s.profile) + 1) % cycle.size()]


static func _profile_counts(s: Dictionary) -> Array:
	var selected := PackedStringArray()
	if s.menu.loaf: selected.append("loaf")
	if s.unlocked and s.menu.simit: selected.append("simit")
	if s.pastry_unlocked and s.menu.pogaca: selected.append("pogaca")
	if not s.busy_day:
		return B.PROFILES[s.profile]["+".join(selected)]
	# With a two-tray shelf 8/8/8 needs six whole trays. The last one
	# could only fit *after* all 24 sales. Keep a mixed 24 in five trays.
	if not s.upgraded and s.profile == "balanced" and selected.size() == 3:
		return [9, 9, 6]
	var counts: Array = B.BUSY_POTENTIAL[s.profile].duplicate()
	var recipes := B.RECIPES.keys()
	var total := 0
	for i in recipes.size():
		if recipes[i] not in selected: counts[i] = 0
		total += counts[i]
	if total <= B.BUSY_CAP:
		return counts
	# Largest remainders. find() breaks equal scores in the fixed recipe
	# order loaf, simit, pogaca. An item can receive at most one extra.
	var remaining := B.BUSY_CAP
	var remainders := []
	for i in counts.size():
		var scaled: int = counts[i] * B.BUSY_CAP
		counts[i] = floori(scaled / float(total))
		remaining -= counts[i]
		remainders.append(scaled % total)
	for i in remaining:
		var best := remainders.find(remainders.max())
		counts[best] += 1
		remainders[best] = -1
	return counts


# A preview is a pure computation. Opening snapshots this exact sequence.
static func preview(s: Dictionary) -> Array:
	var plan := []
	if s.profile == "":
		var simit: bool = s.unlocked and s.menu.simit
		for i in traffic(s.day).demand:
			plan.append("simit" if simit and (not s.menu.loaf or i % 2 == 1) else "loaf")
	else:
		var counts := _profile_counts(s)
		var recipes := B.RECIPES.keys()
		var total: int = counts[0] + counts[1] + counts[2]
		# Serve the recipe furthest behind its cumulative target. Integer
		# scores retain the old 14:4 minority positions 3, 7, 12 and 16.
		var score := [0, 0, 0]
		for i in total:
			var next := 0
			for k in recipes.size():
				score[k] += counts[k]
				if score[k] > score[next]: next = k
			plan.append(recipes[next])
			score[next] -= total
	if not s.upgraded and s.menu.simit and s.menu.loaf and s.shelf.loaf + s.shelf.simit + s.shelf.pogaca > 0:
		plan = _shelf_sequence(s, plan)
	plan.make_read_only()
	return plan


static func _shelf_sequence(s: Dictionary, pending: Array) -> Array:
	# Keep the mixed order whenever possible. Simulate each refill, not
	# just the first one: a popular product may need a second or third tray.
	var stock: Dictionary = s.shelf.duplicate()
	var waiting := []
	for tray in [s.oven, s.bench]:
		if tray.get("recipe") in B.RECIPES and not tray.get("rescue", false): waiting.append(tray.recipe)
	var result := []
	while not pending.is_empty():
		var first: String = pending[0]
		if stock.loaf + stock.simit + stock.pogaca <= B.BASE_CAPACITY - B.BATCH:
			if not waiting.is_empty():
				stock[waiting.pop_front()] += B.BATCH
			elif stock[first] <= 0 and (result.size() >= 3 or stock.loaf + stock.simit + stock.pogaca == 0):
				# Opening with one tray leaves the baker a short head start
				# to prepare the next one before its first customer arrives.
				stock[first] += B.BATCH
		var index := pending.find_custom(func(recipe): return stock[recipe] > 0)
		if index < 0:
			# Existing or cancelled external stock can occupy a whole
			# shelf. Never delete orders or fabricate sales for that day.
			result.append_array(pending)
			break
		var sale: String = pending.pop_at(index)
		stock[sale] -= 1
		result.append(sale)
	return result


static func next_refill(s: Dictionary) -> String:
	# Once open, the order sequence is fixed. A different tray can block
	# the first missing product until the customer loses patience.
	var stock: Dictionary = s.shelf.duplicate()
	if not s.oven.is_empty(): stock[s.oven.recipe] += B.BATCH
	for customer in s.queue:
		if stock[customer.recipe] == 0: return customer.recipe
		stock[customer.recipe] -= 1
	for i in range(s.arrived, s.plan.size()):
		var recipe: String = s.plan[i]
		if stock[recipe] == 0: return recipe
		stock[recipe] -= 1
	return ""


static func orders(s: Dictionary) -> Array:
	return preview(s) if s.phase == "prep" else s.plan


static func valid_plan(s: Dictionary) -> bool:
	# Validate the saved quotas, never replace a locked sequence on load.
	var limit: int = B.BUSY_CAP if s.busy_day else traffic(s.day).demand
	if s.plan.is_empty() or s.plan.size() > limit or s.arrived > s.plan.size():
		return false
	if s.profile == "":
		if s.plan.size() != limit: return false
		var simit: bool = s.unlocked and s.menu.simit
		var count := (limit / 2 if s.menu.loaf else limit) if simit else 0
		return s.plan.count("simit") == count and s.plan.count("loaf") == limit - count
	# Earlier v10 saves can contain a small-shelf 8/8/8 shift. Keep the
	# original locked sequence and service in progress across reloads.
	if s.busy_day and not s.upgraded and s.profile == "balanced" and s.menu.values().count(true) == 3:
		if s.plan.count("loaf") == 8 and s.plan.count("simit") == 8 and s.plan.count("pogaca") == 8:
			return true
	var quotas := _profile_counts(s)
	var recipes := B.RECIPES.keys()
	for i in recipes.size():
		if s.plan.count(recipes[i]) != quotas[i]:
			return false
	return s.plan.size() == quotas[0] + quotas[1] + quotas[2]


static func admit(s: Dictionary) -> bool:
	var timing := traffic(s.day)
	if s.queue.size() >= timing.limit or s.arrival > 0.0:
		return false
	var plan := orders(s)
	if s.arrived >= plan.size():
		return false
	var recipe: String = plan[s.arrived]
	s.arrived += 1
	var patience := B.PATIENCE + (5.0 if s.owned_looks.size() > 1 else 0.0)
	s.queue.append({"recipe": recipe, "left": patience, "id": s.arrived})
	s.arrival = s.interval
	return true


static func protected_count(s: Dictionary) -> int:
	return int(s.job.get("action") == "sell" or not s.service.is_empty())


static func sale_reason(s: Dictionary) -> String:
	if s.phase != "open":
		return "not_open"
	if s.queue.is_empty():
		return "no_customer"
	if s.shelf[s.queue[0].recipe] == 0:
		return "out_of_stock"
	return ""


static func start_service(s: Dictionary) -> bool:
	if not s.cashier or s.rescue or not s.service.is_empty() or sale_reason(s) != "":
		return false
	# The reserved item stays on the physical shelf until hand-off.
	var front: Dictionary = s.queue[0]
	s.service = {"id": front.id, "recipe": front.recipe, "left": B.checkout_time(s, true)}
	return true


static func advance(s: Dictionary, dt: float) -> int:
	s.arrival = maxf(0.0, s.arrival - dt)
	if s.day == 1:
		return 0
	var departed := 0
	for i in range(s.queue.size() - 1, protected_count(s) - 1, -1):
		s.queue[i].left -= dt
		if s.queue[i].left <= 0.0:
			s.queue.remove_at(i)
			departed += 1
	return departed


static func serve(s: Dictionary) -> bool:
	var recipe: String = s.queue.pop_front().recipe
	var item: Dictionary = B.RECIPES[recipe]
	s.shelf[recipe] -= 1
	s.sold[recipe] += 1
	s.daily[recipe] += 1
	s.daily.revenue += item.price
	s.daily.cost += int(item.cost / B.BATCH)
	s.cash += item.price
	if not s.unlocked and s.sold.loaf >= B.UNLOCK:
		s.unlocked = true
		return true
	return false
