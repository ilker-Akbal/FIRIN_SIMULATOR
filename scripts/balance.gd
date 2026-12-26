extends RefCounted

# One unit of each ingredient is the portion for one tray.
const INGREDIENTS := {"flour": 15, "yeast": 3, "sesame": 6, "butter": 12}
const BATCH := 6
# Recipe order also breaks ties when distributing customer orders.
const RECIPES := {
	"loaf": {
		"prep": 12.0, "bake": 24.0, "price": 7,
		"cost": INGREDIENTS.flour + INGREDIENTS.yeast,
		"ingredients": {"flour": 1, "yeast": 1}
	},
	"simit": {
		"prep": 16.0, "bake": 30.0, "price": 9,
		"cost": INGREDIENTS.flour + INGREDIENTS.yeast + INGREDIENTS.sesame,
		"ingredients": {"flour": 1, "yeast": 1, "sesame": 1}
	},
	"pogaca": {
		"prep": 22.0, "bake": 36.0, "price": 11,
		"cost": INGREDIENTS.flour + INGREDIENTS.yeast + INGREDIENTS.butter,
		"ingredients": {"flour": 1, "yeast": 1, "butter": 1}
	}
}

const PASTRY := RECIPES.pogaca
const BULK_PRICE := 66
const BULK_UNLOCK := 12
const PASTRY_UNLOCK := 60
const BUSY_UNLOCK := 180
const PROMOTION := 12
const BUSY_CAP := 24
const BUSY_INTERVAL := 9.0
# Raw customer potential in recipe order, independent of normal-day rounding.
const BUSY_POTENTIAL := {
	"balanced": [16, 16, 16],
	"loaf": [24, 8, 8],
	"simit": [8, 24, 8],
	"pogaca": [8, 8, 24]
}

const INITIAL_CASH := 72
const INITIAL_STOCK := {"flour": 2, "yeast": 2, "sesame": 0, "butter": 0}
const SHIFT := 240.0
const EXPENSE := 12
const PATIENCE := 45.0
const UNLOCK := 12
const EXPAND := 6
const UPGRADE := 160
const OVEN_UNLOCK := 72
const OVEN_PRICE := 240
const OVEN_SAVING := 6
const BASE_CAPACITY := 12
const NEW_CAPACITY := 18
const LABOR := 24
const CASHIER_UNLOCK := 36
const WAGE := 18
const ASSISTANT_WAGE := 24
const TRANSFER := 2.8
const WHOLESALE := 3
const REBATE := 6
const INVESTMENTS := {
	"wrapping": {"cost": 90, "sales": 18},
	"tray_cart": {"cost": 150, "sales": 48},
	"shoes": {"cost": 65, "sales": 12},
	"mixer": {"cost": 110, "sales": 24},
	"hire_cashier": {"cost": 125, "sales": CASHIER_UNLOCK},
	"hire_assistant": {"cost": 300, "sales": 108}
}
const SERVICE := 2.0

const PROFILE_DAY := 4
const PROFILE_SIMIT := 6
const PROFILE_CYCLE := ["balanced", "loaf", "simit"]
const PASTRY_PROFILE_CYCLE := ["balanced", "loaf", "simit", "pogaca"]
# Exact counts per normal menu in recipe order [loaf, simit, pogaca].
const PROFILES := {
	"balanced": {
		"loaf": [12,0,0], "simit": [0,12,0], "pogaca": [0,0,12],
		"loaf+simit": [9,9,0], "loaf+pogaca": [9,0,9], "simit+pogaca": [0,9,9],
		"loaf+simit+pogaca": [6,6,6]
	},
	"loaf": {
		"loaf": [18,0,0], "simit": [0,6,0], "pogaca": [0,0,6],
		"loaf+simit": [14,4,0], "loaf+pogaca": [14,0,4], "simit+pogaca": [0,6,6],
		"loaf+simit+pogaca": [11,4,3]
	},
	"simit": {
		"loaf": [6,0,0], "simit": [0,18,0], "pogaca": [0,0,6],
		"loaf+simit": [4,14,0], "loaf+pogaca": [6,0,6], "simit+pogaca": [0,14,4],
		"loaf+simit+pogaca": [4,11,3]
	},
	"pogaca": {
		"loaf": [6,0,0], "simit": [0,6,0], "pogaca": [0,0,18],
		"loaf+simit": [6,6,0], "loaf+pogaca": [4,0,14], "simit+pogaca": [0,4,14],
		"loaf+simit+pogaca": [4,3,11]
	}
}

# Entries correspond to day one, day two and subsequent days.
const TRAFFIC := [
	{"demand": 12, "interval": 11.0, "limit": 2},
	{"demand": 12, "interval": 15.0, "limit": 3},
	{"demand": 18, "interval": 12.0, "limit": 3},
]

# Fixed paths use a single aisle junction and two direct tray routes.
const POSITIONS := {
	"center": Vector2(0.1, 0.05),
	"bench": Vector2(-1.98, 0.12),
	"oven": Vector2(-1.35, -1.36),
	"store": Vector2(3.42, -1.4),
	"shelf": Vector2(-1.18, 1.56),
	"counter": Vector2(2.4, 1.56)
}
const WALK_SPEED := 2.7
const CARRY_SPEED := 2.1
const WORK := {"sell": 0.8, "buy": 1.1, "upgrade": 1.3}


# Apply the same times to the simulation, validation and character motion.
static func checkout_time(state: Dictionary, staffed: bool) -> float:
	return (SERVICE if staffed else WORK.sell) * (0.75 if state.get("wrapping",false) else 1.0)


static func shelf_time(state: Dictionary, seconds: float = TRANSFER) -> float:
	return seconds * (0.75 if state.get("tray_cart",false) else 1.0)


static func recipe(key: String) -> Dictionary:
	return RECIPES[key]


static func prep_time(key: String, mixer: bool) -> float:
	return recipe(key).prep * (0.75 if mixer else 1.0)


static func bake_time(key: String, upgraded: bool) -> float:
	return recipe(key).bake - (OVEN_SAVING if upgraded else 0)
