extends RefCounted
## Single boundary for store and ad events. Only native observations can grant rights.
var game
var bridge
var environment := ""
var prices := {}
var querying := false
var product_status := ""
var status := ""
var activity := ""
var overlay := false
var consent_started := false
var ads_allowed := false
var needs_privacy := false
var placement := {}
var banner_state := ""
var banner_code := -1
var ads_issue := ""
var qa_ads := false
var ad_checks := {}
var ad_log := []
# Native QA only. Never retain raw payloads, error descriptions, transaction
# tokens or identifiers, even on a debug device.
const QA_STATES := {
	"rights":["checking","owned","revoked","none","unknown"],
	"ump":["unknown","required","obtained","not_required","error"],
	"can_request":["yes","no"],
	"sdk":["starting","ready","blocked"],
	"banner":["requested","loaded","visible","size","failed","removed"],
	"reward":["requested","loaded","visible","earned","closed","cancelled","timeout","failed"]
}
var in_slot := false
var attempt := ""
var offer_id := ""
var earned := false
var suspended := false

func start(owner, provider = null):
	game = owner
	if game.testing:
		bridge = provider
	elif Engine.has_singleton("FirinStore"):
		bridge = Engine.get_singleton("FirinStore")
	if bridge != null:
		bridge.connect("event",_receive,CONNECT_DEFERRED)
		_send({"type":"start"})

func shutdown():
	if bridge != null:
		bridge.disconnect("event",_receive)
		_send({"type":"banner","show":false})
	bridge = null
	game = null

func _send(message: Dictionary):
	if bridge != null:
		bridge.request(JSON.stringify(message))

func owned(id: String) -> bool:
	return environment != "" and id in game.sim.s.store_rights.get(environment,[])

func lifecycle(background: bool):
	if suspended == background: return
	suspended = background
	if not background: _send({"type":"resume"})
	_banner()

func enter(card: String):
	var active: bool = game.sim.s.day >= 2 and card in ["market","report"]
	if active != in_slot:
		in_slot = active
		_send({"type":"placement","active":active})
	if game.sim.s.day >= 2 and card in ["market","report"] and bridge != null:
		if not consent_started and not suspended and game.hud.modal != card:
			consent_started = true
			_send({"type":"consent"})
	else:
		_hide_banner()
	if card == "market" and game.hud.modal != card and not querying:
		load_prices()
	if card == "market" and game.hud.modal != card and activity == "":
		status = ""

func load_prices():
	if querying or bridge == null: return
	querying = true
	product_status = ""
	_send({"type":"products"})

func reserve() -> float:
	# Keep the slot stable while an eligible native request is loading.
	# No invisible ad strip below a disabled or failed placement.
	if not ads_allowed or banner_state in ["failed","size"]: return 0
	if bridge == null or game.sim.s.day < 2 or owned("remove_banners") or game.hud.modal not in ["market","report"]:
		return 0
	if OS.has_feature("ios"):
		# Adaptive height is based on the full screen, not the shorter
		# safe area. Round up when mapping UIKit points back to Godot units.
		var viewport = game.get_viewport()
		var units: float = DisplayServer.screen_get_scale() / viewport.get_screen_transform().get_scale().y
		return ceilf(minf(viewport.get_visible_rect().size.y * 0.2,150.0 * units)) + 32
	return maxf(0.15 * game.hud.area.size.y,game.hud.hit * 1.17) + 30

func _hide_banner():
	banner_state = ""
	banner_code = -1
	if placement.is_empty(): return
	placement = {}
	_send({"type":"banner","show":false})

func _banner():
	if banner_state in ["failed","size"] and in_slot and not owned("remove_banners"):
		return # Retry only on a new visit, or via an explicit internal QA retry.
	var slot := reserve()
	if slot <= 0 or suspended or not ads_allowed or overlay or activity != "" or game.pause.unfocused:
		_hide_banner()
		return
	# Defer a first request until the scrolling UI can reserve its space.
	if game.hud.scrolling and placement.is_empty(): return
	var safe: Rect2 = game.hud.area
	var transform: Transform2D = game.get_viewport().get_screen_transform()
	var rect := Rect2i(transform * Rect2(Vector2(safe.position.x,safe.end.y-slot+30),Vector2(safe.size.x,slot-30)))
	var next := {"type":"banner","show":true,"width":rect.size.x,"height":rect.size.y,"x":rect.position.x,"y":rect.position.y}
	if next != placement:
		placement = next
		banner_state = "loading"
		banner_code = -1
		_send(next)

func request(action: String, product := ""):
	if bridge == null or game.hud.modal != "market" or activity != "" or overlay: return
	var msg := {"type":action}
	match action:
		"retry_ads":
			if not qa_ads or not in_slot or suspended or (consent_started and not ads_allowed): return
			_hide_banner()
			if not ads_allowed:
				ads_issue = ""
				consent_started = true
				_send({"type":"consent"})
			_refresh()
			return
		"products":
			load_prices()
			_refresh()
			return
		"buy":
			if not prices.has(product) or owned(product) or game.store.blocked: return
			msg.product = product
		"reward":
			var offer: Dictionary = game.sim.s.reward_offer
			if not ads_allowed or offer.is_empty() or game.store.blocked: return
			offer_id = offer.id
			attempt = Crypto.new().generate_random_bytes(16).hex_encode()
			earned = false
			msg.attempt = attempt
		"restore","privacy": pass
		_: return
	activity = action
	status = "loading"
	_refresh()
	_send(msg)

func _refresh():
	var was_native: bool = game.pause.native
	game.pause.native = overlay or activity != ""
	_banner()
	if was_native and not game.pause.native: game.skip_step = true
	var hud = game.hud
	if hud.modal in ["market","report","task","district","ad_debug"]:
		hud.redraw_card()

func _persist() -> bool:
	var ok: bool = game.store.save(game.sim)
	game.save_error = not ok
	if not ok: status = "save_error"
	return ok

func _rights(list: Array, complete: bool, revoked := "") -> bool:
	var map: Dictionary = game.sim.s.store_rights
	var old: Array = map.get(environment,[])
	var updated := [] if complete else old.duplicate()
	if revoked in game.sim.STORE_PRODUCTS: updated.erase(revoked)
	for product in list:
		if product in game.sim.STORE_PRODUCTS and product not in updated:
			updated.append(product)
	if old != updated:
		map[environment] = updated
		if not _persist():
			map[environment] = old
			return false
	game.sim.neighborhood_owned = owned("neighborhood_orders")
	return true

func _pay():
	var s: Dictionary = game.sim.s
	var offer: Dictionary = s.reward_offer
	if earned or offer.get("id") != offer_id or s.reward_paid_day >= offer.day: return
	earned = true
	var previous: int = s.reward_paid_day
	var before: Dictionary = s.daily.duplicate()
	s.cash += offer.amount
	s.reward_paid_day = offer.day
	s.reward_offer = {}
	if s.phase != "report":
		s.daily.ad_cash = offer.amount
		s.daily.ad_source = offer.day
	if not _persist():
		s.cash -= offer.amount
		s.reward_paid_day = previous
		s.reward_offer = offer
		s.daily = before
	else:
		status = "earned"
		game.sounds.play("ok")

func _receive(raw: String):
	if not is_instance_valid(game) or not game.loaded or bridge == null: return
	var event = JSON.parse_string(raw)
	if not event is Dictionary: return
	match event.get("type"):
		"ad_qa":
			var key = event.get("key")
			var value = event.get("value")
			if not key is String or not QA_STATES.has(key) or not value is String or value.length()>24: return
			var parts: PackedStringArray = value.split(" ")
			if parts.is_empty() or parts[0] not in QA_STATES[key] or parts.size()>2: return
			if parts.size()==2:
				if parts[0] not in ["failed","error"] or parts[1].length()>6 or not parts[1].is_valid_int(): return
				value = parts[0]+" "+str(int(parts[1]))
			var first_qa := not qa_ads
			qa_ads = true
			ad_checks[key] = value
			var line: String = key+" "+value
			if ad_log.is_empty() or ad_log.back()!=line:
				ad_log.append(line)
				if ad_log.size()>16: ad_log.pop_front()
			if game.hud.modal=="ad_debug" or (first_qa and game.hud.modal=="market"): game.hud.redraw_card()
			return
		"ready":
			var env = event.get("environment")
			if env not in game.sim.STORE_ENVIRONMENTS or (env == "mock" and not game.testing): return
			environment = env
			game.sim.neighborhood_owned = owned("neighborhood_orders")
		"products":
			querying = false
			prices.clear()
			for key in game.sim.STORE_PRODUCTS:
				var price = event.get("prices",{}).get(key,"")
				if price is String and price.strip_edges() != "": prices[key] = price
			product_status = "" if not prices.is_empty() else "unavailable"
		"rights":
			if environment == "" or not event.get("products") is Array: return
			_rights(event.products,event.get("complete",false) == true,event.get("revoked",""))
		"purchase":
			var token = event.get("token","")
			if environment == "" or event.get("product") not in game.sim.STORE_PRODUCTS or not token is String or token.is_empty(): return
			if _rights([event.product],false):
				_send({"type":"finish","token":token})
				status = "success"
			if activity == "buy": activity = ""
		"banner_state":
			if placement.is_empty() or event.get("status") not in ["visible","failed","size"]: return
			banner_state = event.status
			banner_code = int(event.get("code",-1))
			if banner_state in ["failed","size"]:
				placement = {}
				_send({"type":"banner","show":false})
		"ads":
			ads_allowed = event.get("allowed",false) == true
			needs_privacy = event.get("privacy",false)
			ads_issue = "" if ads_allowed else str(event.get("issue","consent"))
			if not ads_allowed: consent_started = false
		"overlay":
			overlay = event.get("active",false)
		"earned","closed":
			if activity != "reward" or attempt.is_empty() or event.get("attempt") != attempt: return
			if event.type == "earned":
				_pay()
			else:
				if not earned: status = "cancelled"
				activity = ""
				attempt = ""
		"status":
			var action = event.get("action","")
			if action == "products":
				querying = false
				prices.clear()
				product_status = event.get("status","error")
			elif action == "consent":
				if not ads_allowed:
					consent_started = false
					ads_issue = "consent"
			elif action == activity and activity != "":
				if action == "reward":
					if event.get("attempt") != attempt: return
					attempt = ""
				if status != "save_error" and (action != "reward" or not earned):
					status = event.get("status","error")
				activity = ""
			else: return
		_: return
	_refresh()
