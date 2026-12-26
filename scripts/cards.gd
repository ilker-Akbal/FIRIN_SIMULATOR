extends RefCounted
## The HUD owns a single live card. The simulation decides whether its action is legal.
const B = preload("res://scripts/balance.gd")
const Looks = preload("res://scripts/looks.gd")
const Icon = preload("res://scripts/icon.gd")
const Market = preload("res://scripts/market_cards.gd")

static func build(h):
	match h.modal:
		"pause": _pause(h)
		"welcome": _welcome(h)
		"business","team": _business(h)
		"market": Market.market(h)
		"speed":
			_text(h,h.w.t("2× süren bitti. Bir reklamı tamamla, 10 dakika daha 2× hız kullan. Sadece 2× açıkken süre azalır.","Your 2× time ran out. Finish an ad for 10 more minutes at 2×. Only time spent at 2× counts."))
			Market.perk(h,h.body,"speed",h.w.t("Reklam izle  ·  +10 dk","Watch ad  ·  +10 min"))
			h.body.add_child(h.button(h.w.t("1× ile devam et","Continue at 1×"),h.back,"soft","continue_1x"))
			Market.perk_status(h)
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
		if reason == "materials" and h.modal == "bench":
			h.footer.add_child(h.button(h.w.t("Tedarikçiye git","Visit supplier"),h.show_card.bind("store"),"soft","supplier"))
	var b: Button = h.button(label,h.commit.bind(action,0,h.customer_id),"main",action)
	b.disabled = reason != ""
	h.footer.add_child(b)

static func _opening(h):
	var w = h.w
	var c = h.game.commerce
	var cost: int = h.sim.opening_cost()
	var payroll: int = h.sim.payroll(h.sim.s)
	var label: String = w.t("Dükkânı aç","Open the bakery") + (" · −%d" % cost if cost else "")
	if payroll == 0 or c.bridge == null:
		_action(h,"open",label)
		return
	var paid_reason: String = h.sim.reason("open")
	var why: String = h.sim.reason("open","loaf",0,-1,true)
	if why != "":
		h.footer.add_child(h.txt(w.reason(why),20,h.RUST,true))
	elif not c.ads_allowed or c.status not in ["","success"]:
		Market.perk_status(h)
	else:
		h.footer.add_child(h.txt(w.t("Bir reklam bugünkü ekip maaşını karşılar · %d","One ad covers today's staff wages · %d") % payroll,19,h.TEAL,true))
	var row = h.hbox(12)
	h.footer.add_child(row)
	var page: int = h.body.get_instance_id()
	var pay = func():
		if is_instance_valid(h.body) and h.body.get_instance_id() == page: h.commit("open")
	var paid = h.button(label,pay,"main","open")
	paid.disabled = paid_reason != "" or c.overlay or c.activity != ""
	row.add_child(paid)
	var free: String = w.t("Ücretsiz aç","Open for free")
	if cost > payroll: free = w.t("Tanıtım · −%d","Promotion · −%d") % (cost-payroll)
	Market.perk(h,row,"shift",w.t("Reklam izle\n","Watch ad\n")+free)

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
	var note = h.txt(subtitle,19,h.SOFT,true,false)
	column.add_child(note)
	return note

static func _production_status(h, batch: Dictionary, total: float, reason: String):
	var w = h.w
	var timing: String = w.t("Kalan %s    ·    Toplam %s","%s left    ·    %s total") % [w.seconds(batch.left),w.seconds(total)]
	h.countdown = _tray(h,batch.recipe,timing)
	var progress := h.bake_bar(14) as ProgressBar
	h.progress = progress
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
			if not s.bench.is_empty() and s.bench.left <= 0:
				_tray(h,s.bench.recipe,w.t("Hamur hazır","Dough is ready"))
				_action(h,"bake",w.t("Fırına ver","Load the oven"))
				return
			if s.bench.get("left",0.0) > 0.0:
				_production_status(h,s.bench,B.prep_time(s.bench.recipe,s.mixer),"preparing")
				return
			_recipes(h)
			_tray(h,key,w.seconds(B.prep_time(key,s.mixer))+w.t(" hazırlık    ·    "," prep    ·    ")+w.seconds(B.bake_time(key,s.oven_upgraded))+w.t(" pişirme"," baking"))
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
				if s.unlocked and not s.menu[key] and (key!="pogaca" or s.pastry_unlocked): _text(h,w.t("Normal siparişleri yarın başlar.","Regular orders start tomorrow."),h.RUST)
			_action(h,"prepare",w.t("%s hazırla","Prepare %s") % w.quantity(key,B.BATCH))
		"oven":
			if not s.oven.is_empty():
				key = s.oven.recipe
				if s.transfer > 0:
					_tray(h,key,w.reason("assisting"))
					h.footer.add_child(h.button(w.t("Oyuna dön","Back to game"),h.hide_card,"main","done"))
				elif s.oven.left > 0:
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
					if s.pastry_unlocked and not s.upgraded:
						_text(h,w.t("Küçük rafta ilk siparişler yer açar. Üçüncü tepsiyi fırında hazır tut.","Opening orders free space on a small shelf. Hold the third tray in the oven."),h.TEAL,19)
					if h.sim.cashier_unlocked():
						h.body.add_child(h.button(w.name_of("team") + w.t("  ·  Maaş %d","  ·  Wages %d") % h.sim.payroll(s),h.visit.bind("team"),"soft","team"))
					if s.unlocked: _counter_links(h)
					_opening(h)
			else:
				if not s.queue.is_empty():
					key = s.queue[0].recipe
					var row = h.hbox()
					h.body.add_child(row)
					row.add_child(Icon.new(key,60))
					row.add_child(h.txt(w.quantity(key,1),29))
					if s.day > 1:
						h.patience = h.txt("",21,h.TEAL,true)
						h.patience.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
						row.add_child(h.patience)
					_line(h,w.t("Rafta","On shelf"),s.shelf[key])
					_line(h,w.t("Sırada","In line"),s.queue.size())
				else:
					_line(h,w.t("Sırada","In line"),0)
				_counter_links(h)
				if s.queue.is_empty() or s.cashier:
					var status: String = w.last_customer_message(s)
					if not s.service.is_empty():
						status = w.service_status(s)
					elif s.queue.is_empty() and h.sim.order_pending() and h.sim.daily_sales() >= h.sim.demand():
						status = w.t("Vardiya bitmeden mahalle işini tamamla.","Complete the neighborhood job before your shift ends.")
					elif s.queue.is_empty() and status.is_empty():
						status = w.t("Sıradaki müşteri bekleniyor.", "Waiting for the next customer.")
					elif status.is_empty():
						status = w.service_status(s)
					h.countdown = h.txt(status,21,h.TEAL,true,false)
					h.body.add_child(h.countdown)
					h.footer.add_child(h.button(w.t("Oyuna dön","Back to game"),h.hide_card,"main","done"))
				else:
					h.customer_id = s.queue[0].id
					var price: int = B.RECIPES[key].price
					_action(h,"sell",w.t("Sat   +%d","Sell   +%d")%price)
		"store":
			if h.sim.can_rescue() or s.rescue:
				_text(h,w.name_of("rescue"),h.TEAL,26)
				_text(h,w.t("Müşterinin malzemesiyle bir tepsi somun hazırla. Pişir ve raftan teslim et. Açık vardiyada süre işler.","Make a tray of loaves with the customer's supplies. Bake and deliver at the shelf. The shift clock keeps running."))
				_line(h,w.t("İşçilik ücreti","Labor fee"),B.LABOR,true)
				if s.rescue:
					_text(h,w.t("İptal edersen malzemeleri ve ödemeyi alamazsın.","Cancelling forfeits the supplies and payment."))
					h.footer.add_child(h.button(w.name_of("cancel_rescue"),h.commit.bind("cancel_rescue"),"alert","cancel_rescue"))
				else:
					_action(h,"rescue",w.t("Siparişi al","Accept contract"))
			else:
				_recipes(h)
				var stock := PackedStringArray()
				for ingredient in r.ingredients:
					stock.append(w.name_of(ingredient)+" "+str(s.stock[ingredient]))
				_text(h,"   ·   ".join(stock),h.TEAL)
				var due: int = h.sim.price(key)
				var lot: int = r.cost * B.WHOLESALE - B.REBATE
				var row = h.hbox()
				h.body.add_child(row)
				for source in ["buy","wholesale"]:
					var single: bool = source == "buy"
					var box = h.panel(h.PALE if single else Color("dbf0dd"),18,15,10)
					box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					row.add_child(box)
					var col = h.vbox(8)
					box.add_child(col)
					var heading = h.hbox()
					col.add_child(heading)
					heading.add_child(Icon.new("business" if single else "mill",55))
					var summary = h.vbox(0)
					heading.add_child(summary)
					summary.add_child(h.txt(w.t("Mahalle bakkalı","Corner shop") if single else w.t("Değirmen","Mill"),23))
					var per_tray: int = r.cost if single else floori(float(lot)/B.WHOLESALE)
					summary.add_child(h.txt(w.t("Tam tepsi  ·  %d","Full tray  ·  %d") % per_tray,20,h.TEAL))
					var info = w.t("1 tepsilik eksiği tamamlar","Top up to 1 tray") if single else w.t("+3 tam tepsi  ·  %d indirim","+3 full trays  ·  Save %d") % B.REBATE
					col.add_child(h.txt(info,20,h.SOFT,true,false))
					var why = h.sim.reason(source,key)
					var label = w.t("Malzeme var","In stock") if single and not due else w.t("Al  ·  −%d","Buy  ·  −%d") % (due if single else lot)
					var buy = h.button(label,h.commit.bind(source),"main",source)
					buy.disabled = why != ""
					col.add_child(buy)
					if why not in ["", "enough"]: col.add_child(h.txt(w.reason(why),18,h.RUST,true))
				_text(h,w.t("Un ve maya bütün tariflerde ortak. Kullanmadığın malzemeler yarına kalır.","All recipes share flour and yeast. Unused ingredients keep overnight."))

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
			title.add_child(h.txt(w.t("Dış sipariş","Outside order"),18,h.SOFT,false,false))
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
		_text(h,w.t("Bugün yeni teklif gelmez. Pişen ürünler kapanışta imha edilir.","No further offers today. Baked items expire at closing."))
		h.footer.add_child(h.button(w.t("Siparişi koru","Keep order"),h.back,"main","keep"))
		h.footer.add_child(h.button(w.name_of("cancel_bulk"),h.commit.bind("cancel_bulk",offer.day),"alert","cancel_bulk"))
		return
	_tray(h,"pogaca",w.t("Açılıştan önce","Before opening") if s.menu.pogaca else w.t("Bugün kapanışa kadar","Due by closing time today"))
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

static func _welcome(h):
	var w = h.w
	var steps = h.hbox(8)
	h.body.add_child(steps)
	var labels := {"bench":w.t("Hazırla","Mix"),"oven":w.t("Pişir","Bake"),"shelf":w.t("Rafa koy","Stock"),"counter":w.t("Sat","Sell")}
	var number := 0
	for key in labels:
		number += 1
		var tile = h.panel(h.PALE if number > 1 else Color("ffe1a0"),18,8,10)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		steps.add_child(tile)
		var stack = h.vbox(4)
		tile.add_child(stack)
		stack.add_child(Icon.new(key,60))
		var caption = h.txt("%d. %s" % [number,labels[key]],21)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(caption)
	_text(h,w.t("İki tepsilik un ve maya hazır. Bugün alışveriş gerekmiyor.","You have flour and yeast for two trays. No shopping needed today."))
	_text(h,w.t("Sarı oku takip et. İlk tepside 6 somun yapacaksın.","Follow the gold arrow. Your first batch makes 6 loaves."),h.TEAL)
	var row = h.hbox()
	h.footer.add_child(row)
	row.add_child(h.button(w.t("Atla","Skip"),h.commit.bind("skip"),"soft","skip"))
	row.add_child(h.button(w.t("Tezgâha git","Start mixing"),h.begin_guide,"main","start"))

static func _business(h):
	var s: Dictionary = h.sim.s
	var w = h.w
	var staff: bool = h.modal == "team"
	var names := {
		"shoes":w.t("Fırıncı ayakkabısı","Baker’s shoes"), "mixer":w.t("Hamur mikseri","Dough mixer"),
		"hire_cashier":w.t("Kasiyer","Cashier"), "hire_assistant":w.t("Raf çırağı","Shelf assistant")}
	var benefits := {
		"shoes":w.t("Yürüme ve taşıma hızı +%25","Walk and carry 25% faster"),
		"mixer":w.t("Tezgâhta hazırlık süresi −%25","Cut dough preparation time by 25%"),
		"hire_cashier":w.t("Siparişleri satar  ·  Vardiya %d","Serves customers  ·  %d per shift") % B.WAGE,
		"hire_assistant":w.t("Pişen tepsileri rafa taşır  ·  Vardiya %d","Stocks baked trays  ·  %d per shift") % B.ASSISTANT_WAGE}
	_text(h,w.t("İşe alım tek seferlik. Sadece vardiyadaki ekibin maaşını açılışta ödersin.","Hire once. Only staff on duty are paid when the shop opens.") if staff else w.t("Hazırlıkta kalıcı geliştirmeler al. Her alışverişte kasanı ve malzeme ihtiyacını kontrol et.","Buy permanent upgrades during prep. Budget for supplies before you invest."))
	for key in (["hire_cashier","hire_assistant"] if staff else ["shoes","mixer"]):
		var spec: Dictionary = B.INVESTMENTS[key]
		var panel = h.panel(h.PALE,18,14,10)
		h.body.add_child(panel)
		var row = h.hbox()
		panel.add_child(row)
		row.add_child(Icon.new(key,68))
		var col = h.vbox(0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(h.txt(names[key],23))
		col.add_child(h.txt(benefits[key],19,h.SOFT,true,false))
		var action: String = key
		var why: String = h.sim.reason(key)
		var title = w.t("İşe al","Hire") if staff else w.t("Geliştir","Upgrade")
		title += "  ·  %d" % spec.cost
		if s[key]:
			title = w.t("Alındı","Owned")
			if staff:
				var cashier: bool = key == "hire_cashier"
				var active: bool = s.cashier if cashier else s.assistant
				action = ("manual" if active else "cashier") if cashier else ("assistant_off" if active else "assistant_on")
				title = w.t("Vardiyada ✓","On duty ✓") if active else w.t("İzinli","Off duty")
				why = h.sim.reason(action)
		if why != "" and why != "owned":
			var hint = w.t("Normal satış  %d / %d","Regular sales  %d / %d") % [h.sim.normal_sales(),spec.sales] if why == "locked" else w.reason(why)
			col.add_child(h.txt(hint,18,h.RUST,true))
		var b = h.button(title,h.commit.bind(action),"main" if action not in ["cashier","assistant_on"] else "soft",action)
		b.custom_minimum_size.x = 214
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.disabled = why != ""
		row.add_child(b)
		if staff and s[key] and h.game.commerce.bridge != null:
			var role: String = key.trim_prefix("hire_")
			if s.free_shift.has(role):
				col.add_child(h.txt(w.t("Bugün maaş yok ✓","Wage covered today ✓"),19,h.TEAL,true))
	if staff:
		_line(h,w.t("Vardiya maaşları","Shift payroll"),h.sim.payroll(s),true)
		_text(h,w.t("Hazırlıkta duruma dokunarak vardiyayı değiştir. Çırak için önce kasiyeri işe al.","Tap duty status during prep to change shifts. Hire a cashier before your assistant."),h.SOFT,19)
	else:
		var row = h.hbox()
		h.body.add_child(row)
		for item in ["upgrade","upgrade_oven"]:
			var shelf: bool = item == "upgrade"
			var title = w.name_of(item)
			if (s.upgraded if shelf else s.oven_upgraded): title += " ✓"
			else: title += "  ·  %d" % (B.UPGRADE if shelf else B.OVEN_PRICE)
			row.add_child(h.button(title,h.visit.bind(item),"soft",item+"_info"))
		if s.sold.simit < B.EXPAND or not h.sim.oven_unlocked():
			_text(h,w.t("Raf için %d simit, fırın için %d normal satış gerekir.","Sell %d simit for the shelf and %d regular items for the oven.") % [B.EXPAND,B.OVEN_UNLOCK],h.SOFT,18)
		var looks = h.button(w.name_of("looks") + ("" if s.busy_unlocked else w.t("  ·  %d satış","  ·  %d sales") % B.BUSY_UNLOCK),h.visit.bind("looks"),"soft","looks")
		looks.disabled = not s.busy_unlocked or s.phase != "prep"
		h.body.add_child(looks)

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
	if s.cashier: costs += w.t(" · Kasiyer %d"," · Cashier %d") % h.sim.wage(s,"cashier")
	if s.assistant: costs += w.t(" · Çırak %d"," · Assistant %d") % h.sim.wage(s,"assistant")
	if s.busy_day: costs += w.t(" · Tanıtım %d"," · Promotion %d") % B.PROMOTION
	lines.add_child(h.txt(costs,18,h.SOFT,true,false))
	lines.add_child(h.txt(w.t("Dış işler hariç.","Excludes outside jobs."),18,h.SOFT,true,false))

static func _menu(h):
	var s: Dictionary = h.sim.s
	var w = h.w
	var plan: Dictionary = h.sim.production_plan()
	var subtitle: String = w.t("Yeni tariflerin siparişleri ertesi gün otomatik başlar.","Orders for new recipes start automatically the next day.")
	if s.profile != "": subtitle = w.demand_profile(s.profile) + "  " + subtitle
	_text(h,subtitle,h.TEAL,20)
	for key in B.RECIPES:
		var item: Dictionary = B.RECIPES[key]
		var panel = h.panel(h.PALE if s.menu[key] else Color("f2e6d3"),18,14,7)
		h.body.add_child(panel)
		var row = h.hbox(12)
		panel.add_child(row)
		row.add_child(Icon.new(key,60))
		var info = h.vbox(1)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(h.txt(w.name_of(key) + w.t("  ·  Satış %d  ·  Tepsi maliyeti %d","  ·  Price %d  ·  Tray cost %d") % [item.price,item.cost],21,h.INK,true))
		var unlocked: bool = s.menu[key]
		var note: String
		if unlocked:
			var counts: Dictionary = plan[key]
			note = w.t("Kalan %d  ·  Rafta %d  ·  Ek tepsi %d","Orders left %d  ·  On shelf %d  ·  Extra trays %d") % [counts.normal+counts.bulk+counts.get("order",0),counts.shelf,counts.trays]
		elif key == "simit":
			note = w.t("Somun satışı  %d / %d","Loaf sales  %d / %d") % [s.sold.loaf,B.UNLOCK]
		else:
			note = w.t("Normal satış  %d / %d  ·  Kafe siparişi ayrı","Regular sales  %d / %d  ·  Café orders separate") % [h.sim.normal_sales(),B.PASTRY_UNLOCK]
		info.add_child(h.txt(note,19,h.SOFT,true,false))
		var title = w.t("Hazırla","Prepare") if unlocked else w.t("Kilitli","Locked")
		if not unlocked and ((key=="simit" and s.unlocked) or (key=="pogaca" and h.sim.normal_sales()>=B.PASTRY_UNLOCK)): title = w.t("Yarın","Tomorrow")
		var btn = h.button(title,h.select_recipe.bind(key),"main",key)
		btn.disabled = not unlocked
		btn.custom_minimum_size.x = 165
		btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		row.add_child(btn)
	if s.busy_unlocked and s.phase == "prep": _day_choice(h,h.body)
	elif s.phase == "prep": _line(h,w.t("Bugünkü müşteri sayısı","Customers today"),h.sim.demand(),true)
	_text(h,w.t("Kapanışta kalan pişmiş ürünler fire olur.","Unsold baked goods are discarded at closing."),h.RUST,19)

static func _pause(h):
	var w = h.w
	var s: Dictionary = h.sim.s
	_text(h,"Günışığı Fırını   ·   v"+str(ProjectSettings.get_setting("application/config/version")).get_slice("-",0),h.TEAL,19)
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
	links.add_child(h.button(w.name_of("help"),h.visit.bind("help"),"soft","help"))
	if w.guiding(s) and s.phase!="report":
		h.body.add_child(h.button(w.t("Rehberi atla","Skip guide"),h.commit.bind("skip"),"soft","skip"))
	Market.preferences(h)
	h.footer.add_child(h.button(w.t("Oyuna dön","Back to game") if s.busy_unlocked else w.t("Devam et","Resume"),h.hide_card,"main","resume"))

static func _badge(h, text: String, icon := "master_baker"):
	var banner = h.panel(h.TEAL,16,14,5)
	h.body.add_child(banner)
	var row = h.hbox(10)
	banner.add_child(row)
	row.add_child(Icon.new(icon,40))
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
			var shelf: String = w.t("Büyük rafla üç tepsiyi aynı anda sergileyebilirsin.","The larger shelf fits three whole trays.")
			if s.upgraded:
				shelf = w.t("Büyük rafın üç çeşit için hazır.","Your larger shelf can hold all three items.")
			_text(h,shelf,h.SOFT,19)
		if s.bulk.get("status")=="cancelled":
			_text(h,w.t("Bugünkü kafe siparişi iptal edildi.\nHedefi yeni günde deneyebilirsin.",
				"Today's café order was cancelled.\nYou can try again tomorrow."),h.SOFT,19)
		elif s.phase=="prep" and not s.daily.bulk_qty:
			_text(h,w.t("Kafe teslimini açılıştan önce yap.",
				"Deliver to the café before opening."),h.SOFT,19)
		_text(h,w.t("Başarı, gün kapanınca kaydedilir.","Mastery is recorded at closing."),h.TEAL)
	h.footer.add_child(h.button(w.t("Görevlere dön","Back to orders"),h.back,"main","back"))

static func appearance(h):
	# Anchor below the windows so the actual shop stays visible during preview.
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
	details.add_child(h.txt(w.t("İlk dekor alımında kalıcı +5 sn sabır.","First décor purchase adds 5 s of patience."),19,h.SOFT,false,false))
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
	_text(h,w.t("4. Kasadan satış yap. Vardiya bitince günlük gider düşülür. Pişmiş ürünler imha edilir, malzemeler kalır.","4. Sell at checkout. Pay daily costs at closing. Baked items expire, ingredients keep."))
	if h.sim.s.day >= 2:
		_text(h,w.t("Kartlar açıkken vardiya sürer. Zamanı durdurmak için duraklatma düğmesine dokun.","Your shift continues while cards are open. Tap pause to stop the clock."),h.TEAL,20)
		_text(h,w.t("2× hızda üretim, müşteriler ve vardiya süresi birlikte hızlanır.\nSayaçlar oyun süresini gösterir.","At 2× speed, production, customers and the shift clock all run faster.\nTimers show in-game time."),h.TEAL,20)
	if h.sim.s.sold.loaf > 0 and not h.sim.s.unlocked: _text(h,w.progress(h.sim.s),h.TEAL)
	h.footer.add_child(h.button(w.t("Geri","Back"),h.back))

static func _result(h):
	var profit: int = h.sim.profit()
	if profit >= 0:
		_line(h,h.w.t("Faaliyet kârı","Operating profit"),profit,true)
	else:
		var row = h.hbox()
		h.body.add_child(row)
		row.add_child(h.txt(h.w.t("Faaliyet zararı","Operating loss"),21,h.RUST,true))
		row.add_child(h.txt("−%d" % absi(profit),23,h.RUST))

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
		if d.wages: _line(h,w.t("Ekip maaşları","Staff wages"),d.wages)
		if d.waste: _line(h,w.t("Fire  ·  %d ürün","Waste  ·  %d items") % d.waste,"−%d" % d.waste_cost)
		if d.rebates: _line(h,w.t("Tedarikçi indirimi","Supplier savings"),"+%d" % d.rebates)
		if d.promotion: _line(h,w.t("Tanıtım gideri","Promotion expense"),d.promotion)
		if d.waived: _line(h,w.t("Karşılanmayan (devretmez)","Unpaid (not carried over)"),d.waived)
		if d.labor: _line(h,w.t("İşçilik geliri","Contract income"),d.labor)
		_result(h)
		_line(h,w.t("Malzeme alımı","Supplies purchased"),d.purchases)
		_line(h,w.t("Yatırım harcamaları","Investment spending"),d.investment)
		if d.ad_cash: _line(h,w.t("Reklam ödülü · Gün %d","Ad reward · Day %d") % d.ad_source,"+%d" % d.ad_cash,true)
	else:
		if h.mastery_in_report:
			_badge(h,w.t("Ustalık tamamlandı","Mastery complete")+"  —  "+w.name_of("master_baker"))
		if s.sold.loaf >= B.UNLOCK and s.sold.loaf-d.loaf < B.UNLOCK:
			_badge(h,w.t("Simit açıldı! Yarın siparişlere eklenecek.","Simit unlocked! Orders start tomorrow."),"simit")
		if h.sim.normal_sales() >= B.PASTRY_UNLOCK and h.sim.normal_sales()-normal < B.PASTRY_UNLOCK:
			_badge(h,w.t("Poğaça açıldı! Yarın siparişlere eklenecek.","Poğaça unlocked! Orders start tomorrow."),"pogaca")
		_line(h,w.t("Satılan ürün","Items sold"),normal+d.bulk_qty+d.order_qty)
		_line(h,w.t("Satış geliri","Sales revenue"),d.revenue)
		_line(h,w.t("İşletme ödemesi","Operating expense paid"),h.sim.paid_expense())
		if d.wages: _line(h,w.t("Ekip maaşları","Staff wages"),d.wages)
		if d.waste: _line(h,w.t("Fire  ·  %d ürün","Waste  ·  %d items") % d.waste,"−%d" % d.waste_cost)
		if d.rebates: _line(h,w.t("Tedarikçi indirimi","Supplier savings"),"+%d" % d.rebates)
		if d.promotion: _line(h,w.t("Tanıtım gideri","Promotion expense"),d.promotion)
		_result(h)
		_line(h,w.t("Kapanış nakdi","Closing cash"),s.closing_cash,true)
		if s.cash != s.closing_cash: _line(h,w.t("Güncel kasa","Current cash"),s.cash,true)
		if not s.order.is_empty():
			_text(h,s.order.id+"  ·  "+Market.order_state(w,s.order)+"  ·  "+w.t("%d ürün","%d items") % d.order_qty,h.TEAL)
		elif d.bulk_qty:
			_text(h,regular + w.t("     Kafe  ·  %d poğaça","     Café  ·  %d poğaça") % d.bulk_qty,h.TEAL)
		elif s.bulk.get("status")=="expired":
			_text(h,w.t("Kafenin siparişi sona erdi.","The café order expired."),h.SOFT)
		elif h.cashier_in_report:
			_text(h,w.t("Kasiyer açıldı! Yarın Ekip ekranına bak.","Cashier unlocked! Check Staff tomorrow."),h.TEAL)
		elif s.sold.simit>=B.EXPAND and not s.upgraded and not (h.sim.bulk_unlocked() and not s.bulk_seen):
			_text(h,w.t("Büyük raf açıldı! Hazırlıkta satış rafına dokun.","Larger display unlocked! Tap the shelf during prep."),h.TEAL)
		elif s.sold.loaf > 0 and not s.unlocked:
			_text(h,w.progress(s),h.SOFT)
	var report_links = h.hbox()
	h.footer.add_child(report_links)
	if s.day >= 2:
		report_links.add_child(h.button(w.name_of("market") + ("  +%d" % s.reward_offer.amount if h.game.commerce.bridge != null and not s.reward_offer.is_empty() else ""),h.visit.bind("market"),"soft","market"))
	report_links.add_child(h.button(w.t("Özete dön","Back to summary") if h.details else w.t("Maliyet ve kâr","Costs and profit"),func():
		h.details = not h.details
		h.show_card("report")
	,"soft","details"))
	h.footer.add_child(h.button(w.t("Yeni güne başla","Start next day"),h.commit.bind("next"),"main","next"))
