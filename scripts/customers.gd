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
	# On a full two-tray display let the baker make room for the third
	# recipe. Only change the order, never the quotas or an open shift.
	if not s.upgraded and s.menu.pogaca and s.menu.simit and s.menu.loaf:
		var room_needed: int = s.shelf.loaf + s.shelf.simit + s.shelf.pogaca + B.BATCH - B.BASE_CAPACITY
		if room_needed > 0:
			var front := []
			var later := []
			var stock: Dictionary = s.shelf.duplicate()
			for key in plan:
				if front.size() < room_needed and stock[key] > 0:
					front.append(key)
					stock[key] -= 1
				else:
					later.append(key)
			plan = front + later
	plan.make_read_only()
	return plan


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
		for i in limit:
			var order := "simit" if simit and (not s.menu.loaf or i % 2 == 1) else "loaf"
			if s.plan[i] != order: return false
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
	s.service = {"id": front.id, "recipe": front.recipe, "left": B.SERVICE}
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
