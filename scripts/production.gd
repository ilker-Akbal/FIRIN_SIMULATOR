extends RefCounted

const B := preload("res://scripts/balance.gd")


static func price(stock: Dictionary, recipe: String) -> int:
	var need: Dictionary = B.recipe(recipe).ingredients
	var total := 0
	for key in need:
		total += maxi(0, need[key] - stock[key]) * B.INGREDIENTS[key]
	return total


static func restock(s: Dictionary, recipe: String) -> void:
	var need: Dictionary = B.recipe(recipe).ingredients
	var bill := price(s.stock, recipe)
	s.cash -= bill
	s.daily.purchases += bill
	for key in need:
		s.stock[key] = maxi(s.stock[key], need[key])


static func wholesale(s: Dictionary, recipe: String) -> void:
	# The mill sells whole lots. Book its rebate separately from standard cost.
	var payment: int = B.WHOLESALE * B.recipe(recipe).cost - B.REBATE
	s.cash -= payment
	s.daily.purchases += payment
	s.daily.rebates += B.REBATE
	for key in B.recipe(recipe).ingredients:
		s.stock[key] += B.WHOLESALE * B.recipe(recipe).ingredients[key]


static func portion(s: Dictionary, recipe: String) -> void:
	var need: Dictionary = B.recipe(recipe).ingredients
	if not s.rescue:
		for key in need:
			s.stock[key] -= need[key]
	s.bench = {"recipe": recipe, "left": B.prep_time(recipe, s.mixer), "rescue": s.rescue}


static func load_oven(s: Dictionary) -> void:
	s.oven = s.bench
	s.bench = {}
	s.oven.left = B.bake_time(s.oven.recipe, s.oven_upgraded)


static func unload_oven(s: Dictionary) -> String:
	var tray: Dictionary = s.oven
	s.oven = {}
	if tray.rescue:
		s.rescue = false
		s.cash += B.LABOR
		s.daily.labor += B.LABOR
		return "paid"
	s.shelf[tray.recipe] += B.BATCH
	return "shelved"


static func travel(origin: String, dest: String, carrying: bool) -> float:
	var a: Vector2 = B.POSITIONS[origin]
	var b: Vector2 = B.POSITIONS[dest]
	if carrying:
		return a.distance_to(b) / B.CARRY_SPEED
	if origin == dest:
		return 0.0
	var via: Vector2 = B.POSITIONS.center
	return (a.distance_to(via) + via.distance_to(b)) / B.WALK_SPEED
