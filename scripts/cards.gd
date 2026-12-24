extends RefCounted
## The HUD owns a single card. The simulation decides whether its action is legal.
const B = preload("res://scripts/balance.gd")
const Looks = preload("res://scripts/looks.gd")
const Icon = preload("res://scripts/icon.gd")
const Market = preload("res://scripts/market_cards.gd")

static func build(h):
	match h.modal:
		"pause": _pause(h)
		"market": Market.market(h)
		"district": Market.district(h)
		"task","withdraw": Market.task(h)
		"notebook": Market.notebook(h)
		"memories": Market.memories(h)
		"mastery": _mastery(h)
		"help": _help(h)
		"report": _report(h)
		"menu": _menu(h)
		"production_plan": _production_plan(h)
		"bulk", "cancel_bulk": _bulk(h)
		"upgrade": _upgrade(h)
		"upgrade_oven": _oven_upgrade(h)
		_: _station(h)

static func _text(h,value: String,color:=Color("725243"),px:=21):
	h.body.add_child(h.txt(value,px,color,true,false))

static func _line(h, title: String, amount, highlight:=false, parent=null):
	var row = h.hbox()
	(parent if parent!=null else h.body).add_child(row)
	var left = h.txt(title,21,h.SOFT,false,false)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	row.add_child(h.txt(str(amount),23,h.TEAL if highlight else h.INK))

static func _action(h,action: String,label: String):
	var reason: String = h.sim.reason(action,h.recipe)
	if reason != "":
		h.footer.add_child(h.txt(h.w.reason(reason),20,h.RUST,true))
		if reason in ["materials","money","out_of_stock","shelf_full"]:
			h.game.sounds.play("error")
	var b: Button = h.button(label,h.commit.bind(action),"main",action)
	b.disabled = reason != ""
	h.footer.add_child(b)

static func _recipes(h):
	if not h.sim.s.unlocked or h.sim.s.rescue: return
	var row = h.hbox()
	h.body.add_child(row)
	for key in B.RECIPES:
		if key=="pogaca" and h.sim.s.bulk.is_empty() and not h.sim.s.pastry_unlocked: continue
		row.add_child(h.button(h.w.name_of(key),h.choose.bind(key),"main" if key==h.recipe else "soft",key))

static func _tray(h,key: String,subtitle: String):
	var bg = h.panel(h.PALE,19,15,12)
	h.body.add_child(bg)
	var row = h.hbox(17)
	bg.add_child(row)
	row.add_child(Icon.new(key,65))
	var column = h.vbox(0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	column.add_child(h.txt(h.w.quantity(key,B.BATCH),27))
	column.add_child(h.txt(subtitle,19,h.SOFT,true,false))

static func _production_status(h, batch: Dictionary, total: float, reason: String):
	var w = h.w
	var timing: String = w.t("Kalan %s    ·    Toplam %s","%s left    ·    %s total") % [w.seconds(batch.left),w.seconds(total)]
	_tray(h,batch.recipe,timing)
	var progress := h.bake_bar(14) as ProgressBar
	progress.max_value = total
	progress.value = total - batch.left
	h.body.add_child(progress)
	_text(h,w.reason(reason))
	h.footer.add_child(h.button(w.t("Oyuna dön","Back to game"),h.hide_card,"main","done"))

static func _station(h):
	var w = h.w
	var s: Dictionary = h.sim.s
	var key: String = h.recipe
	var r: Dictionary = B.recipe(key)
	match h.modal:
		"bench":
			if s.bench.get("left",0.0) > 0.0:
				_production_status(h,s.bench,B.recipe(s.bench.recipe).prep,"preparing")
				return
			_recipes(h)
			_tray(h,key,w.seconds(r.prep)+w.t(" hazırlık    ·    "," prep    ·    ")+w.seconds(B.bake_time(key,s.oven_upgraded))+w.t(" pişirme"," baking"))
			if s.rescue:
				_text(h,w.t("Malzemeler müşteriden. Normal stok değişmez.","Ingredients supplied by the customer. Your stock stays intact."))
			else:
				var total: int = mini(s.stock.flour,s.stock.yeast)
				if key=="simit": total = mini(total,s.stock.sesame)
				if key=="pogaca": total = mini(total,s.stock.butter)
				_line(h,w.t("Depodaki malzeme","Ingredients on hand"),w.t("%d tepsilik","%d tray" if total==1 else "%d trays") % total,true)
				if key=="pogaca":
					if s.pastry_unlocked:
						_line(h,w.t("Birim satış fiyatı","Sale price per item"),r.price)
					else:
						_line(h,w.t("Toplu sipariş","Bulk order"),w.t("6 adet  ·  %d","6 items  ·  %d") % B.BULK_PRICE)
					_text(h,w.t("Un, maya ve tereyağı   ·   Tepsi maliyeti %d","Flour, yeast and butter   ·   Tray cost %d") % r.cost,h.SOFT,19)
				elif s.sold.loaf > 0:
					_line(h,w.t("Birim satış fiyatı","Sale price per item"),r.price)
					if not s.unlocked: _text(h,w.progress(s),h.SOFT,19)
				if s.unlocked and not s.menu[key] and (key!="pogaca" or s.pastry_unlocked): _text(h,w.t("Bugünkü menüde yok.","Off today's menu."),h.RUST)
			_action(h,"prepare",w.t("%s hazırla","Prepare %s") % w.quantity(key,B.BATCH))
		"oven":
			if not s.oven.is_empty():
				key = s.oven.recipe
				if s.oven.left > 0:
					_production_status(h,s.oven,B.bake_time(key,s.oven_upgraded),"baking")
				else:
					_tray(h,key,w.t("Pişti. Isıtma durdu.","Done. Heat is off."))
					_action(h,"shelve",w.t("Siparişi teslim et","Deliver order") if s.rescue else w.t("Satış rafına koy","Stock the shelf"))
			else:
				key = s.bench.get("recipe",key)
				_tray(h,key,w.seconds(B.bake_time(key,s.oven_upgraded))+w.t(" pişirme"," baking"))
				_text(h,w.t("Pişince fırın durur. Tepsi sen alana kadar bekler.","Heat stops when the tray is done. Pick it up when you're ready."))
				_action(h,"bake",w.t("Tepsiyi fırına ver","Load the oven"))
			if h.sim.oven_unlocked() and not s.oven_upgraded:
				var label: String = w.name_of("upgrade_oven") if h.sim.reason("upgrade_oven")=="" else w.t("Fırın geliştirmesi","Oven upgrade")
				h.body.add_child(h.button(label,h.show_card.bind("upgrade_oven"),"soft","oven_info"))
			elif h.sim.bulk_unlocked() and not s.oven_upgraded and s.phase=="prep" and s.bulk_seen and s.oven.is_empty() and s.bench.is_empty() and s.job.is_empty() and not s.rescue:
				_text(h,w.t("Fırın geliştirmesi için normal satış   %d / %d","Regular sales for oven upgrade   %d / %d") % [h.sim.normal_sales(),B.OVEN_UNLOCK],h.TEAL,19)
		"shelf":
			_line(h,w.t("Raf doluluğu","Shelf capacity"),"%d / %d" % [h.sim.shelf_count(),h.sim.capacity()],true)
			for item in B.RECIPES:
				if item=="simit" and not s.unlocked: continue
				if item=="pogaca" and s.bulk.is_empty() and not s.pastry_unlocked: continue
				_line(h,w.name_of(item),s.shelf[item])
			var upgrade_primary: bool = _offer(s) and s.oven.is_empty()
			if upgrade_primary:
				_text(h,w.t("Yeni geliştirme açıldı. Raf kapasiteni artırabilirsin.","Upgrade available. Make room for another tray."))
			if s.day >= 2 and s.phase in ["prep","open"]:
				var links = h.hbox(10)
				h.body.add_child(links)
				if _offer(s) and not upgrade_primary:
					links.add_child(h.button(w.name_of("upgrade"),h.show_card.bind("upgrade"),"soft","upgrade_info"))
				links.add_child(h.button(w.name_of("production_plan"),h.show_card.bind("production_plan"),"soft","production_plan"))
			if upgrade_primary:
				h.footer.add_child(h.button(w.name_of("upgrade"),h.show_card.bind("upgrade"),"main","upgrade_info"))
			else:
				var label: String = w.t("Tepsiyi rafa koy","Stock the shelf")
				if s.rescue: label = w.t("Teslim et   +%d","Deliver   +%d") % B.LABOR
				_action(h,"shelve",label)
		"counter":
			if s.phase=="prep":
				if s.day == 1:
					_text(h,w.t("İlk tepsi rafa koyulduğunda dükkân açılır.","The bakery opens when the first tray reaches the shelf."))
					h.footer.add_child(h.button(w.t("Anladım","Got it"),h.hide_card))
				else:
					if s.unlocked:
						_orders(h)
					else:
						_line(h,w.t("Bugünkü talep","Today's demand"),w.t("%d müşteri","%d customers") % h.sim.demand())
					var shift: String = w.t("Açık kalma süresi","Shift length")
					if s.busy_day: shift = w.t("Yoğun gün · Tanıtım %d","Busy day · Promotion %d") % B.PROMOTION
					_line(h,shift,w.clock(B.SHIFT),s.busy_day)
					if h.sim.cashier_unlocked(): _service_choice(h)
					if s.unlocked: _counter_links(h)
					var cost: int = h.sim.opening_cost()
					_action(h,"open",w.t("Dükkânı aç","Open the bakery") + (" · −%d" % cost if cost else ""))
			else:
				if not s.queue.is_empty():
					key = s.queue[0].recipe
					var row = h.hbox()
					h.body.add_child(row)
					row.add_child(Icon.new(key,60))
					row.add_child(h.txt(w.quantity(key,1),29))
					_line(h,w.t("Rafta","On shelf"),s.shelf[key])
					_line(h,w.t("Sırada","In line"),s.queue.size())
				else:
					_line(h,w.t("Sırada","In line"),0)
				_counter_links(h)
				if s.queue.is_empty() or s.cashier:
					var status: String = w.last_customer_message(s)
					if not s.service.is_empty():
						status = w.t("Kart açıkken kasiyer servisi duraklatıldı. Kalan süre %s.", "Cashier service is paused while this card is open. %s left.") % w.seconds(s.service.left)
					elif s.queue.is_empty() and h.sim.order_pending() and h.sim.daily_sales() >= h.sim.demand():
						status = w.t("Vardiya bitmeden mahalle işini tamamla.","Complete the neighborhood job before your shift ends.")
					elif s.queue.is_empty() and status.is_empty():
						status = w.t("Sıradaki müşterinin gelmesi için kartı kapat.", "Close this card to let the next customer arrive.")
					elif status.is_empty():
						status = w.service_status(s)
					_text(h,status,h.TEAL,21)
					h.footer.add_child(h.button(w.t("Oyuna dön","Back to game"),h.hide_card,"main","done"))
				else:
					var price: int = B.RECIPES[key].price
					_action(h,"sell",w.t("Sat   +%d","Sell   +%d")%price)
		"store":
			if h.sim.can_rescue() or s.rescue:
				_text(h,w.name_of("rescue"),h.TEAL,26)
				_text(h,w.t("Müşterinin malzemesiyle bir tepsi somun hazırla. Pişir ve raftan teslim et. İş sırasında vardiya durur.","Make a tray of loaves with the customer's supplies. Bake and deliver at the shelf. The shift clock pauses."))
				_line(h,w.t("İşçilik ücreti","Labor fee"),B.LABOR,true)
				if s.rescue:
					_text(h,w.t("İptal edersen malzemeleri ve ödemeyi alamazsın.","Cancelling forfeits the supplies and payment."))
					h.footer.add_child(h.button(w.name_of("cancel_rescue"),h.commit.bind("cancel_rescue"),"alert","cancel_rescue"))
				else:
					_action(h,"rescue",w.t("Siparişi al","Accept contract"))
			else:
				_recipes(h)
				var subtitle: String = w.t("Bir tepsilik eksikleri tamamla","Refill missing ingredients for one tray")
				if key == "pogaca":
					var missing := PackedStringArray()
					for ingredient in r.ingredients:
						if s.stock[ingredient] < r.ingredients[ingredient]:
							missing.append(w.name_of(ingredient))
					subtitle = w.t("Eksik","Missing") + "   ·   " + ", ".join(missing) if not missing.is_empty() else w.t("Malzemeler tamam","Ingredients ready")
				_tray(h,key,subtitle)
				_line(h,w.t("Bir tepsinin maliyeti","Full tray cost"),r.cost)
				var due: int = h.sim.price(key)
				_line(h,w.t("Şimdi ödenecek","Due now"),due,true)
				_action(h,"buy",w.t("Eksikleri tamamla   −%d","Restock   −%d")%due if due else w.t("Malzemeler tamam","Ingredients ready"))

static func _production_plan(h):
	var w = h.w
	var rows: Dictionary = h.sim.production_plan()
	if h.sim.order_pending(): _text(h,Market.next_stage(h),h.TEAL)
	for recipe in rows:
		var counts: Dictionary = rows[recipe]
		var tile = h.panel(h.PALE,19,16,10)
		h.body.add_child(tile)
		var row = h.hbox(16)
		tile.add_child(row)
		row.add_child(Icon.new(recipe,52))
		var lines = h.vbox(2)
		lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lines)
		var top = h.hbox()
		lines.add_child(top)
		var title = h.hbox(10)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(title)
		title.add_child(h.txt(w.name_of(recipe),24))
		if not h.sim.s.menu[recipe]:
			title.add_child(h.txt(w.t("Menüde değil","Not on menu"),18,h.SOFT,false,false))
		top.add_child(h.txt(w.tray_need(counts.trays),21,h.TEAL if counts.trays else h.SOFT))
		var amounts: String = w.t("Kalan sipariş %d   ·   Rafta %d   ·   Üretimde %d","Orders left %d   ·   On shelf %d   ·   In production %d") % [counts.normal + counts.bulk + counts.get("order",0),counts.shelf,counts.production]
		lines.add_child(h.txt(amounts,20,h.INK,false,false))
		if counts.get("order",0):
			lines.add_child(h.txt(w.t("Normal %d · Mahalle %d · Kullanılabilir %d","Regular %d · Neighborhood %d · Available %d") % [counts.normal,counts.order,h.sim.available(recipe)],19,h.SOFT,true,false))
		if counts.bulk:
			var split: String = w.t("Normal %d · Kafe %d","Regular %d · Café %d") % [counts.normal,counts.bulk]
			lines.add_child(h.txt(split,19,h.SOFT,false,false))
	_text(h,w.t("Her tepsi %d ürün.\nÜretimdeki ürünleri tamamlayıp rafa taşımalısın.","Each tray holds %d items.\nFinish the batches in progress and move them to the shelf.") % B.BATCH,h.SOFT,20)
	h.footer.add_child(h.button(w.t("Rafa dön","Back to shelf"),h.back,"main","back_to_shelf"))

static func _counter_links(h):
	var s: Dictionary = h.sim.s
	var w = h.w
	var has_order: bool = s.order.is_empty() and not s.bulk.is_empty() and not s.rescue and (s.phase=="prep" or h.sim.bulk_pending())
	if not s.order.is_empty() and not s.rescue:
		h.body.add_child(h.button(s.order.id+"   ·   "+Market.order_state(w,s.order)+"   ·   "+w.name_of("district"),h.visit.bind("task",s.order.id),"soft","today_order"))
	elif has_order and s.phase == "prep" and s.bulk.status == "offered":
		h.body.add_child(h.button(w.name_of("district"),h.visit.bind("district"),"soft","district"))
	if not has_order and s.phase!="prep": return
	var row = h.hbox(10)
	h.body.add_child(row)
	if s.phase=="prep":
		row.add_child(h.button(w.name_of("menu"),h.show_card.bind("menu"),"soft","menu"))
	if has_order:
		var title: String = w.t("Toplu sipariş","Bulk order")
		var subtitle: String = w.quantity("pogaca",s.bulk.qty)
		match s.bulk.status:
			"accepted":
				subtitle = w.t("Teslim et","Deliver") if s.shelf.pogaca >= s.bulk.qty else w.t("Kabul edildi","Accepted")
			"delivered": subtitle = w.t("Teslim edildi","Delivered")
			"cancelled": subtitle = w.t("İptal edildi","Cancelled")
		var btn: Button = h.button(title + ("\n" if s.phase=="prep" else "   ·   ") + subtitle,h.show_card.bind("bulk"),"soft","bulk")
		btn.add_theme_font_size_override("font_size",19)
		if s.shelf.pogaca >= s.bulk.qty and h.sim.bulk_pending():
			btn.add_theme_color_override("font_color",h.TEAL)
		row.add_child(btn)

static func _bulk(h):
	var w = h.w
	var s: Dictionary = h.sim.s
	var offer: Dictionary = s.bulk
	if h.modal == "cancel_bulk":
		_text(h,w.t("Bugün yeni teklif gelmez. Malzemelerin, raftaki ürünlerin ve başladığın tepsi sende kalır.","There won't be another offer today. You keep your ingredients, stock and any tray in progress."))
		h.footer.add_child(h.button(w.t("Siparişi koru","Keep order"),h.back,"main","keep"))
		h.footer.add_child(h.button(w.name_of("cancel_bulk"),h.commit.bind("cancel_bulk",offer.day),"alert","cancel_bulk"))
		return
	_tray(h,"pogaca",w.t("Bugün kapanışa kadar","Due by closing time today"))
	_line(h,w.t("Toplam ödeme","Total payment"),offer.price,true)
	_line(h,w.t("Ürün maliyeti","Cost of goods"),B.PASTRY.cost)
	_line(h,w.t("Rafta","On shelf"),s.shelf.pogaca if s.pastry_unlocked else "%d / %d" % [s.shelf.pogaca,offer.qty],s.shelf.pogaca >= offer.qty)
	var making: int = h.sim.pastry_in_production()
	if making: _line(h,w.t("Üretimde","In production"),making,true)
	match offer.status:
		"offered","accepted":
			_text(h,w.t("Kendi malzemelerini kullan. Ödeme teslimde yapılır. Hazırlıkta da teslim edebilirsin.","Use your own ingredients. The café pays on delivery. You can deliver during prep."),h.SOFT,19)
			if offer.status=="offered":
				h.footer.add_child(h.button(w.t("Siparişi kabul et","Accept order"),h.commit.bind("accept_bulk",offer.day),"main","accept_bulk"))
			else:
				h.footer.add_child(h.button(w.name_of("cancel_bulk"),h.show_card.bind("cancel_bulk"),"soft","cancel_info"))
				var title: String = w.t("6 poğaçayı teslim et   ·   +%d","Deliver 6 poğaça   ·   +%d") % offer.price
				var deliver: Button = h.button(title,h.commit.bind("deliver_bulk",offer.day),"main","deliver_bulk")
				deliver.disabled = h.sim.reason("deliver_bulk","loaf",offer.day) != ""
				h.footer.add_child(deliver)
		_:
			_text(h,w.notice("delivered") if offer.status == "delivered" else w.t("Bugünkü sipariş iptal edildi.","Today's order was cancelled."),h.TEAL)
			h.footer.add_child(h.button(w.t("Kasaya dön","Back to checkout"),h.back,"main","done"))

static func _offer(s: Dictionary) -> bool:
	return s.phase=="prep" and not s.upgraded and s.sold.simit >= B.EXPAND and not s.rescue

static func _upgrade(h):
	var w = h.w
	_line(h,w.t("Raf kapasitesi","Shelf capacity"),"%d   →   %d" % [B.BASE_CAPACITY,B.NEW_CAPACITY],true)
	_investment(h,B.UPGRADE)
	_action(h,"upgrade",w.t("Rafı büyüt   −%d","Upgrade   −%d") % B.UPGRADE)

static func _investment(h, price: int):
	var w = h.w
	_line(h,w.t("Tek seferlik bedel","One-time cost"),price)
	var remaining: int = h.sim.s.cash - price
	if remaining >= 0:
		_line(h,w.t("Alım sonrası kasa","Cash after purchase"),remaining,true)
	else:
		_line(h,w.t("Eksik tutar","Still needed"),-remaining)

static func _oven_upgrade(h):
	var w = h.w
	_text(h,w.t("Her tepsi %d saniye daha kısa sürede pişer.","Each tray bakes %d seconds faster.") % B.OVEN_SAVING,h.TEAL,22)
	var bg = h.panel(h.PALE,19,17,11)
	h.body.add_child(bg)
	var times = h.vbox(5)
	bg.add_child(times)
	for key in ["loaf","simit","pogaca"]:
		var row = h.hbox(15)
		times.add_child(row)
		row.add_child(Icon.new(key,43))
		var label: Label = h.txt(w.name_of(key),22)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		row.add_child(h.txt(w.seconds(B.bake_time(key,false)),21,h.SOFT,false,false))
		row.add_child(h.txt("→",23,h.SOFT))
		var improved: Label = h.txt(w.seconds(B.bake_time(key,true)),23,h.TEAL)
		improved.custom_minimum_size.x = 70
		improved.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(improved)
	_investment(h,B.OVEN_PRICE)
	_action(h,"upgrade_oven",w.name_of("upgrade_oven")+"   ·   %d" % B.OVEN_PRICE)

static func _orders(h):
	var counts: Dictionary = h.sim.expected_orders()
	if counts.size()==3:
		_line(h,h.w.t("Beklenen siparişler","Expected orders"),h.sim.demand(),true)
		var row = h.hbox(8)
		h.body.add_child(row)
		for item in B.RECIPES:
			var tile = h.panel(h.PALE,14,8,3)
			tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(tile)
			var group = h.hbox(6)
			tile.add_child(group)
			group.alignment = BoxContainer.ALIGNMENT_CENTER
			group.add_child(Icon.new(item,32))
			group.add_child(h.txt(h.w.quantity(item,counts[item]),20))
		return
	var quantities := PackedStringArray()
	for item in B.RECIPES:
		if counts.has(item): quantities.append(h.w.quantity(item,counts[item]))
	_line(h,h.w.t("Beklenen siparişler","Expected orders"),"  ·  ".join(quantities),true)

static func _profit(h):
	var profit: int = h.sim.estimated_profit()
	var label: String = h.w.t("Hepsi satılırsa tahmini kâr","Est. profit if all orders sell")
	if h.sim.s.pastry_unlocked: label = h.w.t("Tahmini normal satış kârı","Est. profit on regular sales")
	_line(h,label,profit,profit >= 0)
	if profit < 0:
		_text(h,h.w.t("Kasiyerle bu menüde %d zarar bekleniyor.","With a cashier, this menu would lose %d.") % -profit,h.SOFT,19)

static func _service_choice(h):
	var w = h.w
	var s: Dictionary = h.sim.s
	var row = h.hbox(10)
	h.body.add_child(row)
	var manual = h.button(w.t("Kendim servis yapacağım","I'll serve customers"),h.commit.bind("manual"),"soft" if s.cashier else "main","manual")
	var cashier = h.button(w.t("Kasiyer çalışsın  ·  %d","Hire cashier  ·  %d") % B.WAGE,h.commit.bind("cashier"),"main" if s.cashier else "soft","cashier")
	for b in [manual,cashier]:
		b.add_theme_font_size_override("font_size",18)
		row.add_child(b)
	manual.disabled = h.sim.reason("manual") != ""
	cashier.disabled = h.sim.reason("cashier") != ""
	if h.sim.reason("open")!="bulk_conflict":
		if s.busy_day:
			_text(h,w.t("Tanıtım ve seçili kasiyer ücreti açılışta alınır.","Promotion and any cashier fee are paid at opening."),h.SOFT,19)
		elif s.cash < B.WAGE and not s.cashier:
			_text(h,w.reason("wages"),h.SOFT,19)
		elif s.cash >= B.WAGE:
			_text(h,w.t("Kasiyer ücreti yalnızca açılışta alınır.","The cashier is paid once, when you open."),h.SOFT,19)
	_profit(h)

static func _day_choice(h,parent):
	var w = h.w
	var s: Dictionary = h.sim.s
	var choices = h.hbox(8)
	parent.add_child(choices)
	for key in ["normal_day","busy_day"]:
		var normal: bool = key=="normal_day"
		var title: String = w.t("Normal gün","Normal day") if normal else w.t("Yoğun gün · %d","Busy day · %d") % B.PROMOTION
		var b: Button = h.button(title,h.commit.bind(key),"main" if normal!=s.busy_day else "soft",key)
		b.add_theme_font_size_override("font_size",20)
		b.disabled = h.sim.reason(key)!=""
		choices.add_child(b)
	parent.add_child(h.txt(w.t("Mahalleye duyuru yap. Daha fazla müşteri gelir.\n%d tanıtım gideri dükkân açılırken alınır.","Spread the word around the neighborhood. More customers will visit.\nThe promotion costs %d when you open.") % B.PROMOTION,19,h.SOFT,true,false))
	var summary = h.panel(h.PALE,20,15,12)
	parent.add_child(summary)
	var lines = h.vbox(4)
	summary.add_child(lines)
	_line(h,w.t("Beklenen sipariş","Expected orders"),h.sim.demand(),false,lines)
	var profit: int = h.sim.estimated_profit()
	_line(h,w.t("Hepsi satılırsa kâr","Profit if all sell"),profit,profit>=0,lines)
	var costs: String = w.t("İşletme %d","Daily expense %d") % B.EXPENSE
	if s.cashier: costs += w.t(" · Kasiyer %d"," · Cashier %d") % B.WAGE
	if s.busy_day: costs += w.t(" · Tanıtım %d"," · Promotion %d") % B.PROMOTION
	lines.add_child(h.txt(costs,18,h.SOFT,true,false))
	lines.add_child(h.txt(w.t("Dış işler hariç.","Excludes outside jobs."),18,h.SOFT,true,false))

static func _menu(h):
	var w = h.w
	var s: Dictionary = h.sim.s
	var products = h.body
	if s.busy_unlocked:
		var columns = h.hbox(24)
		h.body.add_child(columns)
		products = h.vbox(8)
		products.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		products.size_flags_stretch_ratio = 1.18
		columns.add_child(products)
		var options = h.vbox(12)
		options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		columns.add_child(options)
		_day_choice(h,options)
	if s.pastry_unlocked:
		_line(h,w.demand_profile(s.profile),w.t("%d / %d çeşit","%d / %d items") % [h.sim.menu_count(),h.sim.menu_limit()],true,products)
	elif s.profile != "":
		_text(h,w.demand_profile(s.profile),h.TEAL,24)
	else:
		_text(h,w.t("Müşteriler yalnız seçili ürünleri ister. En az bir ürün seçili kalmalı.","Customers only order selected items. Keep at least one selected."))
	var orders: Dictionary = h.sim.expected_orders()
	var at_limit := false
	for k in B.RECIPES:
		if k=="pogaca" and not s.pastry_unlocked: continue
		var row = h.hbox()
		products.add_child(row)
		row.add_child(Icon.new(k,52))
		var btn = h.button(w.name_of(k)+"   ·   "+(w.t("Menüde","On menu") if s.menu[k] else w.t("Ekle","Add")),h.toggle_recipe.bind(k),"main" if s.menu[k] else "soft",k)
		var reason: String = h.sim.reason("toggle",k)
		btn.disabled = reason != ""
		if reason=="menu_full": at_limit = true
		row.add_child(btn)
		if s.pastry_unlocked:
			var count: Label = h.txt(w.t("%d sipariş","%d orders") % orders[k] if orders.has(k) else "—",21,h.TEAL if s.menu[k] else h.SOFT)
			count.custom_minimum_size.x = 106
			count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(count)
	if s.busy_unlocked:
		if at_limit:
			products.add_child(h.txt(w.reason("menu_full"),19,h.SOFT,true,false))
		elif h.sim.demand()>h.sim.capacity():
			products.add_child(h.txt(w.t("Vardiyada rafı doldurman gerekebilir.","You may need to restock during the shift."),19,h.SOFT,true,false))
	elif s.profile != "":
		if not s.pastry_unlocked: _orders(h)
		_profit(h)
		if at_limit:
			_text(h,w.reason("menu_full"),h.SOFT,19)
		else:
			_text(h,w.t("Satılan ürün maliyeti, işletme gideri ve varsa kasiyer ücreti düşülür.","Includes the cost of goods sold, daily expense and any cashier fee."),h.SOFT,19)
	h.footer.add_child(h.button(w.t("Kasaya dön","Back to checkout") if h.from_counter else w.t("Tamam","Done"),h.back,"main","done"))

static func _pause(h):
	var w = h.w
	var s: Dictionary = h.sim.s
	_text(h,"Günışığı Fırını   ·   v"+ProjectSettings.get_setting("application/config/version"),h.TEAL,19)
	var row = h.hbox()
	h.body.add_child(row)
	row.add_child(h.button(w.t("Ses açık","Sound on") if h.game.store.settings.sound else w.t("Ses kapalı","Sound off"),func():
		h.game.store.settings.sound = not h.game.store.settings.sound
		h.game.sounds.enabled = h.game.store.settings.sound
		h.game.sounds.play("ok")
		h.game.save_game()
		h.show_card("pause")
	,"soft","sound"))
	row.add_child(h.button("English" if w.lang=="tr" else "Türkçe",func():
		w.lang = "en" if w.lang=="tr" else "tr"
		h.flash = 0 # Dismiss the transient notice in the previous language.
		h.game.store.settings.lang = w.lang
		h.game.save_game()
		h.show_card("pause")
	,"soft","lang"))
	var links = h.hbox()
	h.body.add_child(links)
	links.add_child(h.button(w.name_of("help"),h.show_card.bind("help"),"soft","help"))
	if s.day >= 2:
		links.add_child(h.button(w.name_of("market"),h.visit.bind("market"),"soft","market"))
	if s.busy_unlocked:
		var label: String = w.name_of("looks")
		if s.phase!="prep":
			label += w.t("\nHazırlıkta değiştirilebilir","\nAvailable during prep")
		var looks = h.button(label,h.show_card.bind("looks"),"soft","looks")
		looks.disabled = s.phase!="prep"
		if looks.disabled: looks.add_theme_font_size_override("font_size",19)
		var shop = h.hbox()
		h.body.add_child(shop)
		shop.add_child(looks)
		shop.add_child(h.button(w.name_of("mastery"),h.show_card.bind("mastery"),"soft","mastery"))
	if s.mastery_day or not s.memories.is_empty():
		var extras = h.hbox()
		h.body.add_child(extras)
		if s.mastery_day: extras.add_child(h.button(w.name_of("notebook"),h.visit.bind("notebook"),"soft","notebook"))
		if not s.memories.is_empty(): extras.add_child(h.button(w.name_of("memories"),h.visit.bind("memories"),"soft","memories"))
	if w.guiding(s) and s.phase!="report":
		h.body.add_child(h.button(w.t("Rehberi atla","Skip guide"),h.commit.bind("skip"),"soft","skip"))
	h.footer.add_child(h.button(w.t("Oyuna dön","Back to game") if s.busy_unlocked else w.t("Devam et","Resume"),h.hide_card,"main","resume"))

static func _badge(h, text: String):
	var banner = h.panel(h.TEAL,16,14,5)
	h.body.add_child(banner)
	var row = h.hbox(10)
	banner.add_child(row)
	row.add_child(Icon.new("master_baker",40))
	row.add_child(h.txt(text,21,h.LIGHT,true))

static func _progress(h, parent, label: String, count: int, target: int):
	var column = h.vbox(4)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(column)
	_line(h,label,"%d / %d" % [count,target],count==target,column)
	var bar = h.bake_bar(10)
	bar.max_value = target
	bar.value = count
	column.add_child(bar)

static func _mastery(h):
	var w = h.w
	var s: Dictionary = h.sim.s
	if s.mastery_day:
		_badge(h,w.name_of("master_baker")+w.t("   ·   %d. günde kazanıldı","   ·   Earned on day %d") % s.mastery_day)
	_text(h,w.t("Üç ürünlü bir Yoğun günde 24 normal siparişi karşıla ve aynı gün kafeye 6 poğaça teslim et.",
		"On a Busy day, offer all three items, fill all 24 regular orders and deliver 6 poğaça to the café."),h.INK)
	var panel = h.panel(h.PALE,20,18,14)
	h.body.add_child(panel)
	var summary = h.vbox(10)
	panel.add_child(summary)
	var day: String = w.t("Gün %d","Day %d") % s.day + "  ·  " + w.name_of(s.phase)
	_line(h,day,w.t("Yoğun gün","Busy day") if s.busy_day else w.t("Normal gün","Normal day"),s.busy_day,summary)
	var menu = h.hbox(7)
	summary.add_child(menu)
	var title = h.txt(w.t("Menü","Menu"),21,h.SOFT,false,false)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.add_child(title)
	# expected_orders uses the live preview only in prep, then the locked plan.
	var orders: Dictionary = h.sim.expected_orders()
	for key in B.RECIPES:
		if orders.has(key):
			menu.add_child(Icon.new(key,29))
			menu.add_child(h.txt(w.name_of(key),21))
	var counts = h.hbox(26)
	summary.add_child(counts)
	_progress(h,counts,w.t("Normal satış","Regular sales"),h.sim.daily_sales(),B.BUSY_CAP)
	_progress(h,counts,w.t("Kafe teslimi","Café delivery"),s.daily.bulk_qty,B.BATCH)
	if s.mastery_day:
		_text(h,w.t("Ustalık hedefi tamamlandı.\nFırınını aynı kaydınla işletmeye devam edebilirsin.",
			"Mastery goal complete.\nKeep running your bakery with this save."),h.TEAL)
	else:
		if s.phase=="prep":
			var shelf: String = w.t("Üç çeşit için büyük raf gerekir.","You need the larger shelf for all three items.")
			if s.upgraded:
				shelf = w.t("Büyük rafın üç çeşit için hazır.","Your larger shelf can hold all three items.")
			_text(h,shelf,h.SOFT,19)
		if s.bulk.get("status")=="cancelled":
			_text(h,w.t("Bugünkü kafe siparişi iptal edildi.\nHedefi yeni günde deneyebilirsin.",
				"Today's café order was cancelled.\nYou can try again tomorrow."),h.SOFT,19)
		elif s.phase=="prep" and not s.daily.bulk_qty:
			_text(h,w.t("Poğaça menüdeyse kafe teslimini açılıştan önce yap.",
				"If poğaça is on the menu, deliver to the café before opening."),h.SOFT,19)
		_text(h,w.t("Başarı, gün kapanınca kaydedilir.","Mastery is recorded at closing."),h.TEAL)
	h.footer.add_child(h.button(w.t("Duraklatma menüsüne dön","Back to pause menu"),h.back,"main","back"))

static func appearance(h):
	# Anchor below the windows so the actual shop stays visible while paused.
	var w = h.w
	var s: Dictionary = h.sim.s
	var selected: String = h.look_preview
	var anchor = h.vbox(0)
	anchor.alignment = BoxContainer.ALIGNMENT_END
	anchor.position = h.area.position + Vector2(16,0)
	anchor.size = h.area.size - Vector2(32,18)
	h.popup.add_child(anchor)
	var bg = h.panel(h.LIGHT,28,18,14,7)
	bg.custom_minimum_size.x = minf(916,anchor.size.x)
	bg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	anchor.add_child(bg)
	h.body = h.vbox(12)
	bg.add_child(h.body)
	var options = h.hbox(12)
	h.body.add_child(options)
	for id in Looks.CATALOG:
		var item: Dictionary = Looks.CATALOG[id]
		var option = h.button(item[w.lang],h.preview_look.bind(id),"main" if id==selected else "soft",id)
		var swatch = h.centered_icon("awning",48,item.stripe)
		swatch.anchor_right = 0
		swatch.offset_left = 17
		swatch.offset_right = 65
		option.add_child(swatch)
		option.add_theme_font_size_override("font_size",22)
		options.add_child(option)
	var close = h.button("",h.back,"small","close")
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.add_child(h.centered_icon("close",30,h.SOFT))
	options.add_child(close)

	var chosen: Dictionary = Looks.CATALOG[selected]
	var owned: bool = selected in s.owned_looks
	var action := "use_look" if owned else "buy_look"
	var label: String = w.t("Kullanılıyor","In use") if selected==s.look else w.t("Kullan","Use")
	var status: String = w.t("Sahipsin","Owned")
	var amount: String = w.t("Ücretsiz geçiş","Free to switch") if chosen.price else w.t("Kasa %d","Cash %d") % s.cash
	if not owned:
		status = w.t("Satın alınmadı","Not owned")
		label = w.t("Satın al ve kullan · %d","Buy and use · %d") % chosen.price
		var left: int = s.cash - chosen.price
		amount = w.t("Alım sonrası kasa %d","Cash after purchase %d") % left if left>=0 else w.t("Eksik tutar %d","Short by %d") % -left
	h.footer = h.hbox(16)
	h.body.add_child(h.footer)
	var details = h.vbox(0)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.footer.add_child(details)
	var title = h.hbox(12)
	details.add_child(title)
	title.add_child(h.txt(chosen[w.lang],24))
	title.add_child(h.txt(status,19,h.SOFT,false,false))
	var price: String = w.t("Fiyat %d","Price %d") % chosen.price if chosen.price else w.t("Ücretsiz","Free")
	details.add_child(h.txt(price+"   ·   "+amount,20,h.RUST if not owned and s.cash<chosen.price else h.TEAL))
	details.add_child(h.txt(w.t("Yalnızca dükkânın görünümünü değiştirir.","Only changes the look of your bakery."),19,h.SOFT,false,false))
	var apply = h.button(label,h.apply_look.bind(action,selected),"main","apply_look")
	apply.disabled = h.sim.reason(action,selected)!=""
	apply.size_flags_horizontal = Control.SIZE_SHRINK_END
	apply.custom_minimum_size.x = 330
	h.footer.add_child(apply)

static func _help(h):
	var w = h.w
	_text(h,w.t("1. Hamur tezgâhında bir tepsi hazırla. Malzemen biterse depodan tamamla.","1. Prepare a tray at the dough table. Restock at the pantry."))
	_text(h,w.t("2. Fırına dokun ve tepsiyi yükle. Pişerken yeni bir hamur hazırlayabilirsin.","2. Tap the oven and load the tray. You can prepare more dough while it bakes."))
	_text(h,w.t("3. Pişen tepsiyi rafa koy. İlk günden sonra kasadan dükkânı aç.","3. Stock the baked tray on the shelf. After day one, open the bakery at checkout."))
	_text(h,w.t("4. Kasadan satış yap. Vardiya bitince günlük gider düşülür. Stoklar ertesi güne kalır.","4. Sell at checkout. A fee is charged when the shift ends. Your stock carries over."))
	if h.sim.s.day >= 2:
		_text(h,w.t("2× hızda üretim, müşteriler ve vardiya süresi birlikte hızlanır.\nSayaçlar oyun süresini gösterir.","At 2× speed, production, customers and the shift clock all run faster.\nTimers show in-game time."),h.TEAL,20)
	if h.sim.s.sold.loaf > 0 and not h.sim.s.unlocked: _text(h,w.progress(h.sim.s),h.TEAL)
	h.footer.add_child(h.button(w.t("Geri","Back"),h.back))

static func _report(h):
	var w = h.w
	var s: Dictionary = h.sim.s
	var d: Dictionary = s.daily
	var normal: int = h.sim.daily_sales()
	var regular: String = w.t("Normal satış  ·  %d ürün","Regular sales  ·  %d item" if normal==1 else "Regular sales  ·  %d items") % normal
	if h.details:
		if d.order_qty:
			_line(h,regular,d.revenue-d.order_revenue)
			_line(h,w.t("Mahalle geliri","Neighborhood revenue"),d.order_revenue)
			_line(h,w.t("Mahalle ürün maliyeti","Neighborhood cost of goods"),d.order_cost)
		if d.bulk_qty:
			_line(h,regular,d.revenue-d.bulk_revenue)
			_line(h,w.t("Toplu satış  ·  %d poğaça","Bulk sale  ·  %d poğaça") % d.bulk_qty,d.bulk_revenue)
		_line(h,w.t("Normal ürün maliyeti","Regular cost of goods") if d.order_qty else w.t("Satılan ürün maliyeti","Cost of goods sold"),d.cost-d.order_cost)
		_line(h,w.t("Hesaplanan günlük gider","Daily expense"),d.expenses)
		if d.wages: _line(h,w.t("Kasiyer ücreti","Cashier fee"),d.wages)
		if d.promotion: _line(h,w.t("Tanıtım gideri","Promotion expense"),d.promotion)
		if d.waived: _line(h,w.t("Karşılanmayan (devretmez)","Unpaid (not carried over)"),d.waived)
		if d.labor: _line(h,w.t("İşçilik geliri","Contract income"),d.labor)
		_line(h,w.t("Faaliyet kârı","Operating profit"),h.sim.profit(),true)
		_line(h,w.t("Malzeme alımı","Supplies purchased"),d.purchases)
		_line(h,w.t("Yatırım harcamaları","Investment spending"),d.investment)
		if d.ad_cash: _line(h,w.t("Reklam ödülü · Gün %d","Ad reward · Day %d") % d.ad_source,"+%d" % d.ad_cash,true)
	else:
		if h.mastery_in_report:
			_badge(h,w.t("Ustalık tamamlandı","Mastery complete")+"  —  "+w.name_of("master_baker"))
		_line(h,w.t("Satılan ürün","Items sold"),normal+d.bulk_qty+d.order_qty)
		_line(h,w.t("Satış geliri","Sales revenue"),d.revenue)
		_line(h,w.t("İşletme ödemesi","Operating expense paid"),h.sim.paid_expense())
		if d.wages: _line(h,w.t("Kasiyer ücreti","Cashier fee"),d.wages)
		if d.promotion: _line(h,w.t("Tanıtım gideri","Promotion expense"),d.promotion)
		_line(h,w.t("Kapanış nakdi","Closing cash"),s.closing_cash,true)
		if s.cash != s.closing_cash: _line(h,w.t("Güncel kasa","Current cash"),s.cash,true)
		if not s.order.is_empty():
			_text(h,s.order.id+"  ·  "+Market.order_state(w,s.order)+"  ·  "+w.t("%d ürün","%d items") % d.order_qty,h.TEAL)
		elif d.bulk_qty:
			_text(h,regular + w.t("     Kafe  ·  %d poğaça","     Café  ·  %d poğaça") % d.bulk_qty,h.TEAL)
		elif s.bulk.get("status")=="expired":
			_text(h,w.t("Kafenin siparişi sona erdi. Stoklar yarına kalır.","The café order expired. Your stock carries over."),h.SOFT)
		elif h.cashier_in_report:
			_text(h,w.t("Kasiyer açıldı! Yarın hazırlıkta kasadan seçebilirsin.","Cashier unlocked! Choose one at checkout during prep tomorrow."),h.TEAL)
		elif s.sold.loaf >= B.UNLOCK and s.sold.loaf-d.loaf < B.UNLOCK:
			_text(h,w.t("Simit tarifi açıldı! Yarın hazırlıkta menüye ekleyebilirsin.","Simit unlocked! Add it to the menu during prep tomorrow."),h.TEAL)
		elif s.sold.simit>=B.EXPAND and not s.upgraded and not (h.sim.bulk_unlocked() and not s.bulk_seen):
			_text(h,w.t("Büyük raf açıldı! Hazırlıkta satış rafına dokun.","Larger display unlocked! Tap the shelf during prep."),h.TEAL)
		elif s.sold.loaf > 0 and not s.unlocked:
			_text(h,w.progress(s),h.SOFT)
	var report_links = h.hbox()
	h.footer.add_child(report_links)
	if s.day >= 2:
		report_links.add_child(h.button(w.name_of("market"),h.visit.bind("market"),"soft","market"))
	report_links.add_child(h.button(w.t("Özete dön","Back to summary") if h.details else w.t("Maliyet ve kâr","Costs and profit"),func():
		h.details = not h.details
		h.show_card("report")
	,"soft","details"))
	h.footer.add_child(h.button(w.t("Yeni güne başla","Start next day"),h.commit.bind("next"),"main","next"))
