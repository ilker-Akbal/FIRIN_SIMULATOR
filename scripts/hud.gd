extends Control

const B = preload("res://scripts/balance.gd")
const Icon = preload("res://scripts/icon.gd")
const Cards = preload("res://scripts/cards.gd")
const Bakery = preload("res://scripts/bakery.gd")
const INK = Color("492f24")
const SOFT = Color("795345")
const TEAL = Color("15675d")
const LEAF = Color("238775")
const LIGHT = Color("fff8e6")
const PALE = Color("ffedc9")
const GOLD = Color("ffcb54")
const RUST = Color("ae4329")
const MARKS := {
	"bench":Vector3(-3.95,1.7,0.55),
	"oven":Vector3(-1.4,2.93,-2.5),
	"store":Vector3(3.5,2.65,-2.65),
	"shelf":Vector3(-1.27,0.0,4.52),
	"counter":Bakery.REGISTER + Vector3(0,0.58,-0.17)
}
const BOUNDS := {
	"bench":AABB(Vector3(-5.45,0,-0.8),Vector3(3.05,1.64,1.8)),
	"oven":AABB(Vector3(-2.9,0,-4),Vector3(3.0,2.8,2.15)),
	"store":AABB(Vector3(1.56,0,-4),Vector3(3.75,2.5,2.18)),
	"shelf":AABB(Vector3(-3.04,0,2.07),Vector3(3.68,1.42,1.82)),
	"counter":AABB(Vector3(0.76,0,2.0),Vector3(3.39,1.55,2.0))
}

var game
var sim
var w
var bold := FontVariation.new()
var heavy := FontVariation.new()
var pins := {}
var buttons := {}
var target := ""
var area := Rect2()
var hit := 72.0
var day_chip
var day
var phase
var wallet
var cash
var pause_btn
var speed_btn: Button
var shortcuts := {}
var dirty := false
var countdown: Label
var market_tab := "packs"
var scrolling := false
var refresh_when_still := false
var shift_time: Label
var patience: Label
var pending_scroll := -1
var shortcut_badges := {}
var progress: ProgressBar
var customer_id := -1
var menu_btn
var goal
var goal_text
var message
var notice
var arrow
var popup
var body
var footer
var modal := ""
var trail: Array[Dictionary] = []
var mission := ""
var chapter := "F"
var look_preview := "" # HUD only. Empty always displays the last committed look.
var recipe := "loaf"
var details := false
var from_counter := false
var intro := ""
var intro_left := 0.0
var cashier_in_report := false
var mastery_in_report := false
var last_price := B.RECIPES.loaf.price
var flash := 0.0
var seconds := 0.0
var blocked_until := 0
var ready_ui := false
var last_order := ""
var order: PanelContainer
var order_text: Label
var order_icon: Control
var tail := Polygon2D.new()
var register_at := Vector2.ZERO
var oven_bar: ProgressBar

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	sim = game.sim
	sim.changed.connect(func(): dirty = true)
	w = game.w
	for font in [bold,heavy]:
		font.base_font = preload("res://assets/Nunito.ttf")
		font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): 900 if font == heavy else 730}
	for id in MARKS:
		var pin := panel(LIGHT,17,10,4,3)
		add_child(pin)
		var row := hbox(5)
		pin.add_child(row)
		var icon := Icon.new(id,28)
		row.add_child(icon)
		var label := txt("",19)
		row.add_child(label)
		pins[id] = {"pin":pin,"label":label,"icon":icon}
	oven_bar = bake_bar(7)
	add_child(oven_bar)
	oven_bar.hide()
	arrow = Icon.new("arrow",40,GOLD)
	add_child(arrow)
	order = panel(LIGHT,18,12,5,3)
	add_child(order)
	var order_row := hbox(6)
	order.add_child(order_row)
	order_icon = Icon.new("loaf",30)
	order_row.add_child(order_icon)
	order_text = txt("",19)
	order_row.add_child(order_text)
	order.add_child(tail)
	tail.color = LIGHT
	tail.polygon = PackedVector2Array([Vector2(-9,1),Vector2(0,-10),Vector2(9,1)])
	order.hide()
	day_chip = panel(LIGHT,27,17,6,4)
	add_child(day_chip)
	var row := hbox(10)
	day_chip.add_child(row)
	row.add_child(Icon.new("sun",42))
	var info := vbox(-5)
	row.add_child(info)
	day = txt("",24)
	phase = txt("",18,TEAL)
	info.add_child(day)
	info.add_child(phase)
	wallet = panel(LIGHT,28,16,8,4)
	add_child(wallet)
	row = hbox(9)
	wallet.add_child(row)
	row.add_child(Icon.new("coin",42))
	cash = txt("",29)
	row.add_child(cash)
	pause_btn = button("",back,"small")
	pause_btn.add_child(centered_icon("pause",32,INK))
	add_child(pause_btn)
	speed_btn = button("1×",_toggle_speed,"small")
	speed_btn.toggle_mode = true
	speed_btn.add_theme_font_size_override("font_size",27)
	for state in ["pressed","hover_pressed"]:
		speed_btn.add_theme_stylebox_override(state,box(TEAL,32,10,4,3))
		speed_btn.add_theme_color_override("font_"+state+"_color",LIGHT)
	add_child(speed_btn)
	menu_btn = button("",func(): show_card("report" if sim.s.phase=="report" else "menu"),"soft")
	_decorate(menu_btn,"menu")
	add_child(menu_btn)
	for key in ["district","business","team","market"]:
		var shortcut := button("",open_shortcut.bind(key),"soft")
		_decorate(shortcut,key)
		shortcuts[key] = shortcut
		add_child(shortcut)
	goal = panel(TEAL,28,19,11,5)
	add_child(goal)
	row = hbox(13)
	goal.add_child(row)
	row.add_child(Icon.new("goal",34,GOLD))
	goal_text = txt("",22,LIGHT)
	row.add_child(goal_text)
	message = panel(INK,22,18,9,3)
	add_child(message)
	notice = txt("",21,LIGHT)
	message.add_child(notice)
	message.hide()
	for chip in [day_chip,wallet,goal,message]:
		chip.mouse_filter = MOUSE_FILTER_STOP
	ready_ui = true
	layout()

func bake_bar(height: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.step = 0.0
	bar.custom_minimum_size.y = height
	bar.add_theme_stylebox_override("background",box(Color("e9c799"),height/2))
	bar.add_theme_stylebox_override("fill",box(LEAF,height/2))
	return bar

func update_bake_bar(bar: ProgressBar):
	var batch: Dictionary = sim.s.oven
	bar.max_value = B.bake_time(batch.recipe,sim.s.oven_upgraded)
	bar.value = bar.max_value - batch.left

func centered_icon(kind: String,width: float,color: Color) -> Control:
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	holder.mouse_filter = MOUSE_FILTER_IGNORE
	holder.add_child(Icon.new(kind,width,color))
	return holder

func box(color: Color, radius: int, x:=0, y:=0, shadow:=0) -> StyleBoxFlat:
	var bg := StyleBoxFlat.new()
	bg.set_corner_radius_all(radius)
	bg.bg_color = color
	bg.content_margin_left = x
	bg.content_margin_right = x
	bg.content_margin_top = y
	bg.content_margin_bottom = y
	if shadow:
		bg.shadow_color = Color(0.19,0.11,0.065,0.23)
		bg.shadow_size = shadow
		bg.shadow_offset = Vector2(0,shadow*0.87)
		bg.border_color = Color("edcf9d") if color == LIGHT else color.darkened(0.26)
		bg.border_width_bottom = 3
	return bg

func panel(color: Color, radius: int, x:=0, y:=0, shadow:=0) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel",box(color,radius,x,y,shadow))
	return p

func txt(value: String, px:=22, color:=INK, wrap:=false, strong:=true) -> Label:
	var item := Label.new()
	item.mouse_filter = MOUSE_FILTER_IGNORE
	item.text = value
	item.add_theme_font_override("font",heavy if strong else bold)
	item.add_theme_font_size_override("font_size",px)
	item.add_theme_color_override("font_color",color)
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if wrap:
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.size_flags_horizontal = SIZE_EXPAND_FILL
	return item

func hbox(spacing:=12) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",spacing)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	return row

func vbox(spacing:=12) -> VBoxContainer:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation",spacing)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	return row

func button(value: String, callback: Callable, style: String = "main", key := "") -> Button:
	var b := Button.new()
	b.text = value
	b.custom_minimum_size = Vector2(0,hit)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.add_theme_font_override("font",heavy)
	b.add_theme_font_size_override("font_size",24 if style=="main" else 21)
	var bg := TEAL
	var fg := LIGHT
	var r := 20
	if style == "soft":
		bg = PALE
		fg = INK
	elif style == "small":
		bg = LIGHT
		fg = INK
		r = 32
		b.custom_minimum_size = Vector2.ONE*hit
	elif style == "alert":
		bg = RUST
	for state in ["normal","hover","pressed","disabled","focus"]:
		var c := bg
		if state == "hover": c = bg.lightened(0.10)
		if state == "pressed": c = bg.darkened(0.1)
		if state == "disabled": c = Color("eadbc4")
		var bx := box(c,r,12,4,0 if state == "pressed" else 3)
		b.add_theme_stylebox_override(state,bx if state != "focus" else StyleBoxEmpty.new())
	for modifier in ["","_hover","_pressed","_focus","_hover_pressed","_disabled"]:
		b.add_theme_color_override("font"+modifier+"_color",SOFT if modifier=="_disabled" else fg)
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.pressed.connect(callback)
	if key != "": buttons[key] = b
	return b

func _decorate(btn: Button, key: String):
	# Keep the caption on the button for accessibility. Leave a band above it for the illustration.
	var icon := Icon.new(key,48)
	btn.add_child(icon)
	icon.anchor_left = 0.5
	icon.anchor_right = 0.5
	icon.position = Vector2(-24,5)
	btn.add_theme_font_size_override("font_size",20)
	for state in ["normal","hover","pressed"]:
		var color := LIGHT if state=="normal" else (Color("fffdf3") if state=="hover" else PALE)
		var surface := box(color,25,8,4,0 if state=="pressed" else 4)
		surface.content_margin_top = 52
		surface.border_width_bottom = 2 if state=="pressed" else 5
		surface.border_color = Color("e0af72")
		btn.add_theme_stylebox_override(state,surface)
	if key in ["district","market"]:
		var badge := panel(RUST,14,7,1,2)
		btn.add_child(badge)
		badge.mouse_filter = MOUSE_FILTER_IGNORE
		badge.anchor_left = 1
		badge.anchor_right = 1
		badge.grow_horizontal = GROW_DIRECTION_BEGIN
		badge.offset_right = 6
		badge.offset_top = -5
		var label := txt("",17,LIGHT)
		badge.add_child(label)
		shortcut_badges[key] = label

func layout():
	if not ready_ui: return
	area = Rect2(Vector2.ZERO,get_viewport_rect().size)
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var pixels := Vector2(DisplayServer.screen_get_size())
		if safe.has_area() and pixels.x > 0 and pixels.y > 0:
			area = Rect2(Vector2(safe.position)*area.size/pixels, Vector2(safe.size)*area.size/pixels)
		# Convert approximate logical touch dimensions through screen and canvas scales.
		var factor := get_viewport().get_screen_transform().get_scale().x
		var physical := 44.0 * DisplayServer.screen_get_scale() if OS.has_feature("ios") else 48.0*DisplayServer.screen_get_dpi()/160.0
		hit = clampf(ceilf(physical/maxf(0.1,factor)),84,108)
	else:
		hit = 64
	pause_btn.custom_minimum_size = Vector2.ONE*hit
	speed_btn.custom_minimum_size = Vector2.ONE*hit
	for item in [menu_btn] + shortcuts.values():
		item.custom_minimum_size = Vector2(114,maxf(hit,85))
	if modal != "": redraw_card()
	_position()

func _position():
	if not ready_ui: return
	var slot: float = game.commerce.reserve() if modal == "" and game.loaded else 0.0
	if slot != game.floor_slot: game.fit_floor(slot)
	var bottom := area.end.y - slot
	var margin := Vector2(22,18)
	day_chip.position = area.position + margin
	day_chip.reset_size()
	pause_btn.size = Vector2.ONE*hit
	pause_btn.position = Vector2(area.end.x-margin.x-hit,area.position.y+margin.y)
	var controls_left: float = pause_btn.position.x
	if speed_btn.visible:
		speed_btn.size = Vector2.ONE*hit
		speed_btn.position = pause_btn.position - Vector2(speed_btn.size.x+12,0)
		controls_left = speed_btn.position.x
	wallet.reset_size()
	wallet.position = Vector2(controls_left-wallet.size.x-14,pause_btn.position.y+(hit-wallet.size.y)*0.5)
	menu_btn.reset_size()
	menu_btn.position = day_chip.position + Vector2(0,day_chip.size.y+14)
	for id in shortcuts:
		var item: Button = shortcuts[id]
		item.reset_size()
		if id in ["district","business"]:
			item.position = menu_btn.position + Vector2(0,(1 if id=="district" else 2)*(item.size.y+10))
		else:
			item.position = Vector2(area.end.x-margin.x-item.size.x,pause_btn.position.y+hit+10+(0 if id=="team" else item.size.y+10))
	goal.reset_size()
	goal.position = Vector2(area.position.x+22,bottom-goal.size.y-19)
	message.reset_size()
	message.position = Vector2(area.end.x-message.size.x-22,bottom-message.size.y-24)
	if message.position.x < goal.position.x+goal.size.x+10:
		message.position.y = goal.position.y-message.size.y-14
	for key in pins:
		var pin: PanelContainer = pins[key].pin
		var at: Vector2 = game.camera.unproject_position(MARKS[key])
		if key == "counter":
			register_at = game.camera.unproject_position(game.bakery.to_global(MARKS.counter))
			at = register_at - Vector2(0,44 if target=="counter" else 10)
			if target != "counter":
				# Keep the baker's face clear while standing at the till.
				at.x += maxf(41,pin.get_combined_minimum_size().x*0.5)
		pin.reset_size()
		pin.position = (at-Vector2(pin.size.x*0.5, pin.size.y)).round()
		# Keep the label tap targets clear of the side rails on 4:3 tablets.
		for shortcut in [menu_btn] + shortcuts.values():
			var boundary: Rect2 = shortcut.get_rect().grow(10)
			if not shortcut.visible or not boundary.intersects(pin.get_rect()): continue
			if boundary.get_center().x < area.get_center().x:
				pin.position.x = boundary.end.x
			else:
				pin.position.x = boundary.position.x - pin.size.x
		if key == "oven" and oven_bar.visible:
			oven_bar.size = Vector2(pin.size.x-16,7)
			oven_bar.position = pin.position + Vector2(8,pin.size.y-2)
		if key == target:
			if key == "counter":
				arrow.position = register_at - Vector2(20,40)
			else:
				arrow.position = pin.position + Vector2((pin.size.x-40)/2,-42+sin(seconds*4)*4)
	if order.visible:
		var feet: Vector3 = game.people.customer_position(sim.s.queue[0].id)
		var guest: Vector2 = game.camera.unproject_position(feet)
		order.reset_size()
		order.position = Vector2(guest.x-order.size.x/2,minf(guest.y+7,bottom-order.size.y-6)).round()
		tail.position.x = order.size.x/2
		if message.visible and order.get_rect().grow(6).intersects(message.get_rect()):
			message.position.y = order.position.y-message.size.y-12

func _introduce(s: Dictionary, dt: float):
	if s.phase == "report" or s.rescue or modal != "":
		intro_left = 0
		return
	if game.pause.active() or game.store.blocked or game.save_error: return
	intro_left -= dt
	if intro_left <= 0:
		if s.phase == "prep" and s.busy_unlocked and not s.busy_seen:
			intro = w.t("Yoğun gün açıldı! Tarifler ekranında seçebilirsin.", "Busy day unlocked! Choose it in Recipes.")
			s.busy_seen = true
		elif s.phase == "prep" and s.busy_unlocked and not s.look_seen:
			intro = w.t("Dükkânına yeni bir görünüm verebilirsin.\nİşletme ekranından incele.", "Give your bakery a new look.\nSee new looks in Bakery.")
			s.look_seen = true
		elif s.phase == "prep" and s.busy_unlocked and not s.mastery_seen and s.mastery_day == 0:
			intro = w.t("Ustalık hedefin açıldı.\nGörevler ekranında ilerlemeni takip et.", "Mastery goal unlocked.\nTrack it in Orders.")
			s.mastery_seen = true
		elif s.phase == "prep" and s.pastry_unlocked and not s.pastry_seen:
			intro = w.t("Müşterilerin artık poğaça da isteyecek!", "Customers now order poğaça too!")
			s.pastry_seen = true
		elif s.phase == "prep" and not s.bulk.is_empty() and not s.bulk_seen:
			intro = w.t("Görevler açıldı! İlk Komşu seni bekliyor.", "Orders unlocked! Try First Neighbor.")
			s.bulk_seen = true
		elif s.phase == "prep" and s.profile != "" and not s.profile_seen:
			intro = w.t("Talep her gün değişir. Tariflere göz at.", "Demand changes daily. Check Recipes.")
			s.profile_seen = true
		elif sim.cashier_unlocked() and not s.hire_cashier and not s.cashier_seen:
			intro = w.t("Ekip ekranından kasiyer alabilirsin.", "Hire a cashier in Staff during prep.")
			s.cashier_seen = true
		elif sim.oven_unlocked() and not s.oven_seen and not s.oven_upgraded and flash<=0:
			# Keep the current production hint and let earlier notices finish.
			s.oven_seen = true
			show_message(w.notice("oven_unlocked"),true)
			game.save_game()
			return
		else:
			return
		intro_left = 6.0
		game.save_game()
	goal_text.text = intro

func _toggle_speed():
	if modal == "" and not game.pause.active():
		if game.commerce.bridge != null and sim.can_change_speed() and sim.s.speed_left <= 0:
			speed_btn.set_pressed_no_signal(false)
			show_card("speed")
			return
		sim.toggle_speed()
		if sim.speed == 1: game.save_game()

func sync(dt: float):
	var s: Dictionary = sim.s
	seconds += dt
	flash -= dt
	message.visible = flash > 0 and modal.is_empty()
	if s.phase == "report" and not game.pause.report:
		trail.clear()
		details = false
		game.pause.report = true
		mastery_in_report = sim.mastery_just_earned
		sim.mastery_just_earned = false
		flash = 0
		# The sale that unlocks the cashier can also close the shift.
		cashier_in_report = sim.cashier_unlocked() and not s.hire_cashier and not s.cashier_seen
		if cashier_in_report:
			s.cashier_seen = true
			game.save_game()
		show_card("report")
	day.text = w.t("Gün %d","Day %d") % s.day
	if s.busy_day: day.text += w.t("  ·  Yoğun","  ·  Busy")
	phase.text = w.name_of(s.phase)
	if s.phase == "open": phase.text += "  ·  " + w.clock(s.left)
	cash.text = str(s.cash)
	speed_btn.visible = sim.can_change_speed()
	speed_btn.set_pressed_no_signal(sim.speed==2)
	var metered: bool = game.commerce.bridge != null
	var speed_label := "2×" if sim.speed==2 else "1×"
	if metered and sim.speed==2: speed_label += "\n" + w.clock(s.speed_left)
	elif metered and s.speed_left<=0: speed_label = "2× +"
	if speed_btn.text != speed_label:
		speed_btn.text = speed_label
		speed_btn.add_theme_font_size_override("font_size",17 if metered and sim.speed==2 and hit<85 else (21 if metered else 27))
	menu_btn.visible = s.phase != "report" or modal==""
	for id in shortcuts:
		var item: Button = shortcuts[id]
		item.text = w.t("Görevler","Orders") if id == "district" else w.name_of(id)
		if shortcut_badges.has(id):
			var badge: Label = shortcut_badges[id]
			if id=="market":
				badge.text = "" if game.commerce.bridge == null or s.reward_offer.is_empty() else "+%d" % s.reward_offer.amount
			else:
				badge.text = str(s.order.id) if sim.order_pending() else ""
			badge.get_parent().visible = not badge.text.is_empty()
		item.visible = s.phase != "report" and not s.rescue
	menu_btn.text = w.t("Gün sonu raporu","Daily report") if s.phase=="report" else w.name_of("menu")
	var hint: Array = w.hint(sim)
	var guide: bool = w.guiding(s)
	var next: String = hint[0] if guide or (not s.skipped and w.second_tray(s)) else ""
	goal_text.text = hint[1]
	if guide and s.phase != "report":
		var step: int = 4 if s.phase == "open" else (3 if not s.oven.is_empty() else (2 if s.bench.get("left",1) <= 0 else 1))
		goal_text.text = "%d/4  ·  " % step + hint[1]
	_introduce(s,dt)
	if s.skipped and s.sold.loaf == 0 and s.phase != "report" and s.job.is_empty() and not s.rescue and not sim.can_rescue() and hint[0] != "":
		goal_text.text = w.t("İlk satışını yap.", "Make your first sale.")
	if game.store.blocked or game.save_error:
		goal_text.text = w.notice("damaged" if game.store.blocked else "save_error")
	arrow.visible = next != ""
	oven_bar.visible = s.oven.get("left",0.0) > 0.0
	if oven_bar.visible: update_bake_bar(oven_bar)
	order.visible = not s.queue.is_empty()
	if order.visible:
		var client: Dictionary = s.queue[0]
		order_text.text = w.quantity(client.recipe,1)
		if s.day > 1: order_text.text += "  ·  " + w.seconds(client.left)
		last_price = B.RECIPES[client.recipe].price
		if client.recipe != last_order:
			last_order = client.recipe
			order_icon.kind = client.recipe
			order_icon.queue_redraw()
	for id in pins:
		var label: Label = pins[id].label
		var value: String = w.name_of(id)
		if id == "oven" and s.transfer > 0:
			value = w.t("Çırak taşıyor","Restocking")
		elif id in ["bench","oven"] and not s[id].is_empty():
			value = w.seconds(s[id].left) if s[id].left > 0 else w.t("Hazır","Ready")
		elif id == "shelf":
			value += "  %d/%d" % [sim.shelf_count(), sim.capacity()]
		elif id == "counter" and s.cashier and s.phase == "open":
			var status: String = w.t("Kasiyer","Cashier")
			if not s.service.is_empty():
				status = w.seconds(s.service.left)
			elif not s.queue.is_empty() and s.shelf[s.queue[0].recipe] == 0:
				match s.queue[0].recipe:
					"loaf": status = w.t("Somun yok","No loaves")
					"simit": status = w.t("Simit yok","No simit")
					"pogaca": status = w.t("Poğaça yok","No poğaça")
			value += "  ·  " + status
		if label.text != value or target != next:
			label.text = value
			var color := GOLD if id == next else LIGHT
			if (id in ["bench","oven"] and s[id].get("left",1) <= 0 and id != next) or (id == "counter" and not s.service.is_empty()):
				color = Color("a8efc2")
			pins[id].pin.add_theme_stylebox_override("panel",box(color,17,11,5,3))
	target = next
	if modal != "" and modal not in ["pause","welcome","help","looks","report"] and dirty:
		redraw_card()
	if is_instance_valid(shift_time):
		shift_time.text = w.clock(s.left)
	if is_instance_valid(patience) and not s.queue.is_empty():
		patience.text = w.t("Sabır  ·  ","Patience  ·  ") + w.seconds(s.queue[0].left)
	if countdown != null and is_instance_valid(countdown):
		if modal in ["bench","oven"] and not s[modal].is_empty():
			var left: float = s[modal].left
			progress.value = progress.max_value - left
			countdown.text = w.t("Kalan %s    ·    Toplam %s","%s left    ·    %s total") % [w.seconds(left),w.seconds(progress.max_value)]
		elif modal == "counter" and not s.service.is_empty():
			countdown.text = w.t("Kasiyer servis yapıyor  ·  ","Cashier serving  ·  ") + w.seconds(s.service.left)
	dirty = false
	_position()

func show_message(value: String, important:=false):
	notice.text = value
	flash = 6.0 if important else 2.3
	message.visible = modal.is_empty()

func tap_world(pos: Vector2):
	if pos.y >= area.end.y - game.floor_slot: return
	if modal != "" or game.pause.active() or Time.get_ticks_msec() < blocked_until: return
	if (order.visible and order.get_rect().has_point(pos)) or (target=="counter" and arrow.get_rect().has_point(pos)):
		station("counter")
		return
	var center := register_at + Vector2(0,20)
	if Rect2(center-Vector2.ONE*hit/2,Vector2.ONE*hit).has_point(pos):
		station("counter")
		return
	for key in pins:
		var rect: Rect2 = pins[key].pin.get_global_rect()
		if rect.grow_individual(6,(hit-rect.size.y)*0.5,6,(hit-rect.size.y)*0.5).has_point(pos):
			station(key)
			return
	var start: Vector3 = game.camera.project_ray_origin(pos)
	var dir: Vector3 = game.camera.project_ray_normal(pos)
	var closest := INF
	var picked := ""
	for id in BOUNDS:
		var p = BOUNDS[id].intersects_ray(start,dir)
		if p != null and start.distance_squared_to(p)<closest:
			picked = id
			closest = start.distance_squared_to(p)
	if picked=="" and not sim.s.queue.is_empty():
		var line := AABB(Vector3(1.78,0,4.15),Vector3(1.35*sim.s.queue.size(),1.85,1.4))
		if line.intersects_ray(start,dir) != null: picked = "counter"
	if picked != "": station(picked)

func open_shortcut(id: String):
	if modal != "" or game.pause.active(): return
	trail.clear()
	if id == "district":
		chapter = sim.s.order.id[0] if sim.order_pending() else "F"
	show_card(id)

func select_recipe(key: String):
	if modal != "menu": return
	recipe = key
	show_card("bench")

func begin_guide():
	if modal != "welcome": return
	station("bench")

func station(id: String):
	var s: Dictionary = sim.s
	if id == "bench": sim.act("select")
	recipe = "loaf"
	if s.unlocked and not s.rescue:
		recipe = w.preferred_recipe(s)
		if id in ["bench","store"] and s.queue.is_empty():
			var plan: Dictionary = sim.production_plan()
			for k in plan:
				if plan[k].trays > 0 and plan[k].shelf + plan[k].production == 0:
					recipe = k
					break
	show_card(id)

func back():
	if game.commerce.overlay or game.commerce.activity != "": return
	if modal == "welcome":
		commit("skip")
		return
	if modal in ["pause","market","ad_debug","district","task","withdraw","notebook","memories","mastery","looks","team","business","help","upgrade","upgrade_oven","production_plan"] and not trail.is_empty():
		var previous: Dictionary = trail.pop_back()
		mission = previous.mission
		chapter = previous.chapter
		market_tab = previous.market_tab
		show_card(previous.id)
		if previous.id == "district": _restore_scroll(previous.offset)
		return
	if modal in ["production_plan","upgrade"]:
		show_card("shelf")
		return
	if modal == "upgrade_oven":
		show_card("oven")
		return
	if modal == "cancel_bulk":
		show_card("bulk")
		return
	if modal == "bulk" or (modal == "menu" and from_counter):
		show_card("counter")
		return
	if modal == "report":
		if details:
			details = false
			show_card("report")
		else:
			hide_card()
		return
	if modal != "":
		hide_card()
	else:
		show_card("pause")

func hide_card():
	if game.commerce.overlay or (modal == "counter" and game.commerce.activity == "reward"): return
	if modal=="looks":
		look_preview = ""
		game.bakery.show_look(sim.s.look)
		goal.visible = true
		pins.shelf.pin.visible = true
	game.pause.manual = false
	if modal=="report":
		game.pause.report = sim.s.phase=="report"
		cashier_in_report = false
		mastery_in_report = false
	game.pause.panel = false
	game.commerce.enter("")
	trail.clear()
	modal = ""
	# A card can be replaced within this same frame. Avoid a throwaway banner request.
	_resume_banner.call_deferred()
	market_tab = "packs"
	scrolling = false
	refresh_when_still = false
	pending_scroll = -1
	details = false
	blocked_until = Time.get_ticks_msec()+240
	if is_instance_valid(popup):
		remove_child(popup)
		popup.queue_free()
		popup = null
	buttons.clear()
	if game.pause.report: game.skip_step = true

func _resume_banner():
	if is_inside_tree() and modal == "" and game.loaded: game.commerce._banner()

func preview_look(id: String):
	if modal!="looks" or not sim.Looks.CATALOG.has(id): return
	look_preview = id
	show_card("looks")

func apply_look(action: String, id: String):
	if modal!="looks" or look_preview!=id: return
	if not sim.act(action,id):
		game.sounds.play("error")
	show_card("looks")

func visit(id: String, key := ""):
	if game.commerce.overlay or game.commerce.activity != "" or id == modal: return
	if id == "ad_debug" and not game.commerce.qa_ads: return
	if modal != "":
		# A locked order can lead through the store to another order list.
		var offset := pending_scroll
		if modal == "district" and offset < 0: offset = body.get_parent().scroll_vertical
		trail.append({"id":modal, "mission":mission, "chapter":chapter,
			"market_tab":market_tab, "offset":offset})
	if id == "task": mission = key
	if id == "market": market_tab = "packs"
	if id == "district": chapter = "F" if key == "" else key
	show_card(id)

func _scroll_started():
	scrolling = true

func _scroll_ended():
	scrolling = false
	if refresh_when_still:
		refresh_when_still = false
		# A scroll may end inside the native input notification.
		_flush_scroll.call_deferred(body.get_instance_id())

func _flush_scroll(instance: int):
	if is_instance_valid(body) and body.get_instance_id() == instance and modal != "":
		redraw_card()

func redraw_card():
	# Several changes may arrive before the replacement scroll container has been laid out.
	if modal == "": return
	if modal == "looks":
		show_card(modal)
		return
	if not is_instance_valid(body): return
	# A sale must not replace the list under a finger or interrupt inertia.
	if scrolling and modal in ["market","district","notebook","memories","task"]:
		refresh_when_still = true
		return
	var offset: int = pending_scroll if pending_scroll >= 0 else body.get_parent().scroll_vertical
	show_card(modal)
	_restore_scroll(offset)

func _restore_scroll(offset: int):
	pending_scroll = offset
	var instance: int = body.get_instance_id()
	_after_layout(_scroll_to.bind(instance,offset))

func _after_layout(callback: Callable):
	# Separate callbacks can be pending when two native events arrive together.
	get_tree().process_frame.connect(func():
		if callback.is_valid(): callback.call()
	,CONNECT_ONE_SHOT)

func _scroll_to(instance: int, offset: int):
	if is_instance_valid(body) and body.get_instance_id() == instance and body.is_inside_tree():
		body.get_parent().scroll_vertical = offset
		pending_scroll = -1

func _fit_card(instance: int, margins: int):
	# Several native events can arrive before the next layout pass.
	if not is_instance_valid(body) or body.get_instance_id()!=instance or not body.is_inside_tree(): return
	var scroll: ScrollContainer = body.get_parent()
	var stack: VBoxContainer = scroll.get_parent()
	# A CenterContainer can briefly grow to fit wrapped content during layout.
	var max_h: float = area.size.y - game.commerce.reserve() - stack.get_child(0).get_combined_minimum_size().y - footer.get_combined_minimum_size().y - margins
	scroll.custom_minimum_size.y = clampf(body.get_combined_minimum_size().y+4,0,maxf(0,max_h))

func show_card(id: String):
	if modal == "counter" and game.commerce.activity == "reward" and id != modal: return
	if id == "ad_debug" and not game.commerce.qa_ads: return
	if id == "":
		hide_card()
		return
	if id=="mastery" and not sim.s.busy_unlocked: return
	if id=="looks":
		if not sim.s.busy_unlocked or sim.s.phase!="prep": return
		if modal!="looks": look_preview = sim.s.look
		game.bakery.show_look(look_preview)
	elif modal=="looks":
		look_preview = ""
		game.bakery.show_look(sim.s.look)
	dirty = false
	scrolling = false
	refresh_when_still = false
	pending_scroll = -1
	shift_time = null
	patience = null
	countdown = null
	progress = null
	customer_id = -1
	game.commerce.enter(id)
	if id == "menu" and modal != "menu":
		from_counter = modal == "counter"
	if is_instance_valid(popup):
		remove_child(popup)
		popup.queue_free()
	buttons.clear()
	modal = id
	game.commerce._banner()
	# These two labels sit behind the bottom edge of the preview.
	goal.visible = id!="looks"
	pins.shelf.pin.visible = id!="looks"
	game.pause.manual = id == "pause" or (id in ["help","ad_debug"] and trail.any(func(entry): return entry.id == "pause"))
	game.pause.panel = id not in ["pause","report"]
	message.hide()
	popup = ColorRect.new()
	popup.color = Color(0.12,0.08,0.055,0.49)
	popup.mouse_filter = MOUSE_FILTER_STOP
	add_child(popup)
	popup.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if id=="looks":
		popup.color = Color.TRANSPARENT
		Cards.appearance(self)
		return
	var center := CenterContainer.new()
	popup.add_child(center)
	center.position = area.position
	center.size = area.size - Vector2(0,game.commerce.reserve())
	# Keep the last row above the fixed footer at the largest touch size.
	var tight: bool = id == "market" or hit>100 and ((id in ["menu","counter"] and sim.s.pastry_unlocked) or (id=="bulk" and sim.bulk_pending()))
	var padding := 12 if tight else 20
	var spacing := 10 if tight else 14
	var bg := panel(LIGHT,32,18 if id=="market" else 25,padding,9)
	bg.mouse_filter = MOUSE_FILTER_STOP
	var width := 552
	if id in ["market","ad_debug","district","task","withdraw","notebook","memories","team","business","menu","store"]:
		width = int(minf(area.size.x-36,1420 if id=="market" else (1170 if id=="district" else 954)))
	if id in ["bench","counter","welcome"]: width = 712
	if id == "counter" and sim.s.phase=="prep" and sim.payroll(sim.s)>0: width = 800
	if id == "report" and sim.s.day >= 2: width = 644
	if id in ["production_plan","mastery"] or (id=="pause" and sim.s.busy_unlocked): width = 632
	bg.custom_minimum_size.x = minf(width,area.size.x-36)
	center.add_child(bg)
	var stack := vbox(spacing)
	bg.add_child(stack)
	var header := hbox(8 if id=="market" else 12)
	stack.add_child(header)
	if id in MARKS: header.add_child(Icon.new(id,50))
	if id == "production_plan": header.add_child(Icon.new("shelf",50))
	if id == "upgrade_oven": header.add_child(Icon.new("oven",50))
	if id in ["report","welcome","ad_debug"]: header.add_child(Icon.new("sun",45))
	if id == "menu" or (shortcuts.has(id) and id != "market"): header.add_child(Icon.new(id,54))
	if id in ["task","notebook","memories"]: header.add_child(Icon.new("goal",44,TEAL))
	if id == "mastery": header.add_child(Icon.new("goal",46,TEAL))
	var title: String = w.name_of(id)
	if id == "oven" and sim.s.oven_upgraded:
		title = w.t("Geliştirilmiş fırın","Upgraded oven")
	if id == "report":
		title = w.t("Gün %d  ·  Kapanış","Day %d  ·  Closing") % sim.s.day
	var heading := txt(title,27 if id == "bulk" else 32,INK,sim.s.phase=="open" and width<680)
	if id == "market":
		if width >= 1090: header.add_child(Icon.new(id,49))
		if width >= 1230:
			header.add_child(heading)
		else:
			heading.free()
		Cards.Market.tabs(self,header)
	else:
		heading.size_flags_horizontal = SIZE_EXPAND_FILL
		header.add_child(heading)
	if sim.s.phase == "open" and not game.pause.manual:
		var time_chip := panel(TEAL,18,12,5)
		header.add_child(time_chip)
		shift_time = txt(w.clock(sim.s.left),22,LIGHT)
		time_chip.add_child(shift_time)
	if id in ["business","team","store"] or (id=="market" and (width >= 965 or sim.s.phase != "open")):
		header.add_child(Icon.new("coin",36))
		header.add_child(txt(str(sim.s.cash),26,TEAL))
	if id != "report":
		var close := button("",back,"small","close")
		close.size_flags_horizontal = SIZE_SHRINK_END
		close.add_child(centered_icon("close",30,SOFT))
		header.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = clampi(roundi(hit * 0.14),8,16)
	scroll.scroll_started.connect(_scroll_started)
	scroll.scroll_ended.connect(_scroll_ended)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	stack.add_child(scroll)
	var compact: bool = (id == "report" and details and sim.s.daily.bulk_qty > 0) or (sim.s.pastry_unlocked and id in ["menu","counter"])
	body = vbox(5 if id=="report" and details and sim.s.daily.promotion else (7 if compact else 12))
	if id=="report" and mastery_in_report and not details: body.add_theme_constant_override("separation",7)
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(body)
	footer = vbox(10)
	stack.add_child(footer)
	if id == "ad_debug":
		Cards.Market.ad_debug(self)
	else:
		Cards.build(self)
	# Let the scroll container recognize a swipe even on the face of a
	# button. NOTIFICATION_SCROLL_BEGIN cancels the pending release action.
	for btn in body.find_children("*","BaseButton",true,false):
		btn.mouse_filter = MOUSE_FILTER_PASS
		btn.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	var refresh := _fit_card.bind(body.get_instance_id(),2*(padding+spacing)+36)
	header.minimum_size_changed.connect(refresh)
	footer.minimum_size_changed.connect(refresh)
	body.minimum_size_changed.connect(refresh)
	refresh.call()
	_after_layout(refresh)

func choose(key: String):
	recipe = key
	show_card(modal)

func commit(action: String, offer_day := 0, displayed_customer := -1):
	if action == "open" and (modal != "counter" or game.commerce.overlay or game.commerce.activity != ""): return
	if action == "next" and (modal != "report" or game.commerce.overlay or game.commerce.activity != ""): return
	if action == "sell" and (modal != "counter" or sim.s.queue.is_empty() or displayed_customer != sim.s.queue[0].id): return
	if action == "upgrade_oven" and modal != "upgrade_oven": return
	if action in ["wrapping","tray_cart"] and (modal != "market" or market_tab != "gear"
			or game.commerce.overlay or game.commerce.activity != "" or game.store.blocked): return
	if offer_day and (offer_day != sim.s.day or modal not in ["bulk","cancel_bulk"]): return
	if not sim.act(action,recipe,offer_day):
		game.sounds.play("error")
		show_card(modal)
		return
	if action == "next": game.commerce.advanced_day()
	if action in ["normal_day","busy_day","cashier","manual","assistant_on","assistant_off"] or action in B.INVESTMENTS:
		redraw_card()
	elif action == "skip" and modal == "pause":
		show_card("pause")
	else:
		hide_card()
		if action == "accept_bulk":
			show_message(w.t("Kafenin siparişi alındı", "Café order accepted"))
		elif action == "cancel_bulk":
			show_message(w.t("Toplu sipariş iptal edildi", "Bulk order cancelled"))
		game.sync(0)
