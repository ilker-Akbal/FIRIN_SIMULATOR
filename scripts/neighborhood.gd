extends RefCounted
## A stage's sales count is a lower bound, except 0 which means preparation.
## Recipes absent from "items" are never taken from the player's shelf.
const B := preload("res://scripts/balance.gd")
const ORDERS := {
	"F1": {"tr":"İlk Komşu", "en":"First Neighbor", "final":false, "stages":[
		{"sales":0, "items":{"loaf":6}}]},
	"F2": {"tr":"Kahvaltı Sepeti", "en":"Breakfast Basket", "final":false, "stages":[
		{"sales":6, "items":{"loaf":3, "simit":3}}]},
	"F3": {"tr":"İki Durak", "en":"Two Stops", "final":false, "stages":[
		{"sales":6, "items":{"loaf":3}}, {"sales":12, "items":{"simit":3}}]},
	"S1": {"tr":"Ders Başlıyor", "en":"Class Begins", "final":false, "stages":[
		{"sales":0, "items":{"loaf":6}}, {"sales":6, "items":{"simit":6}}]},
	"S2": {"tr":"İki Teneffüs", "en":"Two Recesses", "final":false, "stages":[
		{"sales":6, "items":{"loaf":3, "simit":3}}, {"sales":12, "items":{"loaf":3, "simit":3}}]},
	"S3": {"tr":"Ortak Kahvaltı", "en":"Shared Breakfast", "final":false, "stages":[
		{"sales":6, "items":{"loaf":6, "simit":6}}]},
	"S4": {"tr":"Okul Şenliği", "en":"School Fair", "final":true, "stages":[
		{"sales":6, "items":{"simit":6}}, {"sales":12, "items":{"loaf":6}}]},
	"W1": {"tr":"Atölye Sabahı", "en":"Workshop Morning", "final":false, "stages":[
		{"sales":0, "items":{"pogaca":6}}, {"sales":6, "items":{"loaf":6}}]},
	"W2": {"tr":"İki Ekip", "en":"Two Teams", "final":false, "stages":[
		{"sales":6, "items":{"loaf":3, "pogaca":3}}, {"sales":12, "items":{"simit":3, "pogaca":3}}]},
	"W3": {"tr":"Çay Molası", "en":"Tea Break", "final":false, "stages":[
		{"sales":12, "items":{"simit":6, "pogaca":6}}]},
	"W4": {"tr":"Açık Atölye", "en":"Open Workshop", "final":true, "stages":[
		{"sales":0, "items":{"loaf":3, "simit":3}}, {"sales":12, "items":{"loaf":3, "pogaca":3}}]},
	"G1": {"tr":"Üçlü Sofra", "en":"Table for Three", "final":false, "stages":[
		{"sales":0, "items":{"loaf":2, "simit":2, "pogaca":2}},
		{"sales":6, "items":{"loaf":2, "simit":2, "pogaca":2}}]},
	"G2": {"tr":"Mahalle Masası", "en":"Neighborhood Table", "final":false, "stages":[
		{"sales":12, "items":{"loaf":4, "simit":4, "pogaca":4}}]},
	"G3": {"tr":"Yoğun Buluşma", "en":"Busy Gathering", "final":false, "stages":[
		{"sales":8, "items":{"loaf":3, "pogaca":3}}, {"sales":16, "items":{"simit":3, "pogaca":3}}]},
	"G4": {"tr":"Mahalle Şenliği", "en":"Neighborhood Festival", "final":true, "stages":[
		{"sales":8, "items":{"loaf":2, "simit":2, "pogaca":2}},
		{"sales":16, "items":{"loaf":2, "simit":2, "pogaca":2}}]}
}
const MEMORIES := {
	"S":{"tr":"Okul zili", "en":"School bell"},
	"W":{"tr":"Atölye kupası", "en":"Workshop mug"},
	"G":{"tr":"Şenlik feneri", "en":"Festival lantern"}
}
const BOOK := {
	"free":{"tr":"Komşu kapısı", "en":"Next door", "total":1,
		"hint_tr":"Ücretsiz bir mahalle siparişi seç ve tüm aşamalarını tamamla.",
		"hint_en":"Accept a free neighborhood order and complete all its stages."},
	"stops":{"tr":"İki teslimat", "en":"Two deliveries", "total":2,
		"hint_tr":"İki Durak’ı seç. Aynı gün 6 satıştan sonra somunları, 12 satıştan sonra simitleri teslim et.",
		"hint_en":"Choose Two Stops. Deliver the loaves after 6 sales and the simit after 12 on the same day."},
	"profiles":{"tr":"Mahallenin favorileri", "en":"Local favorites", "total":2,
		"hint_tr":"İki farklı ağırlıklı profilde günün favorisini menüye al. Her birinde o üründen en az 14 adet sat.",
		"hint_en":"On two different product-focused days, put the favorite on the menu and sell at least 14 of it."},
	"trio":{"tr":"Dengeli tezgâh", "en":"Balanced counter", "total":18,
		"hint_tr":"Dengeli bir Normal günde üç ürünü seç ve her birinden 6 adet sat.",
		"hint_en":"On a balanced Normal day, select all three products and sell 6 of each."},
	"refill":{"tr":"Raf hep hazır", "en":"Always stocked", "total":2,
		"hint_tr":"En az 12 siparişlik menü seç. Vardiyada rafa bir tepsi ekle ve tüm normal siparişleri karşıla.",
		"hint_en":"Plan for at least 12 orders. Restock a tray during the shift and fulfill all regular orders."},
	"busy":{"tr":"Hareketli sokak", "en":"Bustling street", "total":24,
		"hint_tr":"Yoğun günü seç. Menüde 24 sipariş planla ve hepsini karşıla.",
		"hint_en":"Choose a Busy day. Plan a menu for 24 orders and serve them all."}
}


static func previous(id: String) -> String:
	return "" if id[1] == "1" else id[0] + str(int(id[1]) - 1)


static func minimum(id: String) -> int:
	var sales: int = ORDERS[id].stages.back().sales
	if id == "G4": return 24
	return maxi(12, sales) if sales else 0


static func requirements(s: Dictionary, id: String, demand: int) -> String:
	if id[0] in ["G", "W"] and not s.pastry_unlocked: return "order_pastry"
	if id[0] == "G":
		if not s.upgraded: return "order_shelf"
		if not (s.menu.loaf and s.menu.simit and s.menu.pogaca): return "order_menu"
		if id in ["G3", "G4"] and not (s.busy_unlocked and s.busy_day): return "order_busy"
	return "order_demand" if demand < minimum(id) else ""


static func remaining(order: Dictionary, recipe: String) -> int:
	if order.get("status") != "accepted": return 0
	var stages: Array = ORDERS[order.id].stages
	var count := 0
	for i in range(order.stage, stages.size()):
		count += stages[i].items.get(recipe, 0)
	return count


static func amounts(items: Dictionary) -> Dictionary:
	var result := {"qty":0, "revenue":0, "cost":0}
	for recipe in items:
		var item: Dictionary = B.RECIPES[recipe]
		result.qty += items[recipe]
		result.revenue += item.price * items[recipe]
		result.cost += int(item.cost / B.BATCH) * items[recipe]
	return result


static func deliver(s: Dictionary) -> void:
	# Called after checking every item, including the cashier's reservation.
	var items: Dictionary = ORDERS[s.order.id].stages[s.order.stage].items
	var sale := amounts(items)
	for recipe in items: s.shelf[recipe] -= items[recipe]
	s.cash += sale.revenue
	s.daily.order_qty += sale.qty
	s.daily.order_revenue += sale.revenue
	s.daily.order_cost += sale.cost
	s.daily.revenue += sale.revenue
	s.daily.cost += sale.cost
	s.order.stage += 1


static func book_progress(s: Dictionary, id: String) -> int:
	if id not in BOOK: return 0
	if id in s.book_stamps: return BOOK[id].total
	if id == "profiles": return s.book_profiles.size()
	if id != s.book: return 0
	var sales: int = s.daily.loaf + s.daily.simit + s.daily.pogaca
	match id:
		"free": return 0 # The completion event stamps this one-step goal.
		"stops": return s.order.stage if s.order.get("id") == "F3" else 0
		"trio":
			if not s.busy_day and s.profile == "balanced" and s.menu.values().count(true) == 3:
				return sales
		"refill":
			if s.plan.size() >= 12:
				return int(s.restocked) + int(sales == s.plan.size())
		"busy": return sales if s.busy_day and s.plan.size() == 24 else 0
	return 0


static func check_book(s: Dictionary, delivered := false) -> bool:
	if s.book == "": return false
	if s.book == "profiles" and s.profile in B.RECIPES and s.profile not in s.book_profiles:
		if s.daily[s.profile] >= 14:
			s.book_profiles.append(s.profile)
	if s.book == "free":
		if not delivered or s.order.id[0] != "F": return false
	elif book_progress(s, s.book) < BOOK[s.book].total: return false
	s.book_stamps.append(s.book)
	s.book = ""
	return true


static func unique_ids(values: Variant, allowed: Array) -> bool:
	if not values is Array or values.size() > allowed.size(): return false
	for id in values:
		if id not in allowed or values.count(id) != 1: return false
	return true


# Verify both the progression and the paid stages. A valid save may contain
# purchased chapter history even if the store later revokes future access.
static func valid(s: Dictionary) -> bool:
	if not unique_ids(s.stamps, ORDERS.keys()) or not unique_ids(s.memories, MEMORIES.keys()): return false
	if not s.stamps.is_empty() and s.sold.loaf + s.sold.simit + s.sold.pogaca < B.BULK_UNLOCK: return false
	if s.memory != "" and s.memory not in s.memories: return false
	for id in s.stamps:
		if previous(id) != "" and previous(id) not in s.stamps: return false
		if id[0] in ["W", "G"] and not s.pastry_unlocked: return false
		if id[0] == "G" and not s.upgraded: return false
		if id in ["G3","G4"] and not s.busy_unlocked: return false
	for chapter in MEMORIES:
		if (chapter in s.memories) != (chapter + "4" in s.stamps): return false
	if not unique_ids(s.book_stamps, BOOK.keys()) or not unique_ids(s.book_profiles, B.RECIPES.keys()):
		return false
	if s.book != "" and (s.book not in BOOK or s.book in s.book_stamps): return false
	if s.mastery_day == 0 and (s.book != "" or not s.book_stamps.is_empty() or not s.book_profiles.is_empty()):
		return false
	if s.book_profiles.size() > 2 or (s.book_profiles.size() == 2) != ("profiles" in s.book_stamps):
		return false
	var order: Dictionary = s.order
	var daily: Dictionary = s.daily
	if order.is_empty():
		return daily.order_qty == 0 and daily.order_cost == 0 and daily.order_revenue == 0
	if order.get("id") not in ORDERS or order.day != s.day or s.bulk.get("status") != "offered":
		return false
	if order.get("status") not in ["accepted", "completed", "cancelled", "expired"]: return false
	if (order.status == "expired" and s.phase != "report") or (order.status == "accepted" and s.phase == "report"):
		return false
	var mission: Dictionary = ORDERS[order.id]
	if previous(order.id) != "" and previous(order.id) not in s.stamps: return false
	if order.stage > mission.stages.size(): return false
	if s.phase == "prep" and order.stage > 0 and mission.stages[order.stage-1].sales > 0: return false
	if order.status == "completed":
		if order.id not in s.stamps or order.stage != mission.stages.size(): return false
		if mission.final and (s.phase != "report" or daily.loaf + daily.simit + daily.pogaca != s.plan.size()):
			return false
	elif order.stage == mission.stages.size() and not mission.final:
		return false
	if order.status == "accepted" and s.phase == "open":
		if requirements(s, order.id, s.plan.size()) != "": return false
		if order.stage == 0 and mission.stages[0].sales == 0: return false
	var qty := 0
	var revenue := 0
	var cost := 0
	for i in order.stage:
		var stage: Dictionary = mission.stages[i]
		if stage.sales > daily.loaf + daily.simit + daily.pogaca: return false
		var sale := amounts(stage.items)
		qty += sale.qty
		revenue += sale.revenue
		cost += sale.cost
	return (daily.order_qty == qty and daily.order_cost == cost and daily.order_revenue == revenue
		and daily.cost >= cost and daily.revenue >= revenue)
