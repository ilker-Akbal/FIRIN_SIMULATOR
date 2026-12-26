extends RefCounted
const B = preload("res://scripts/balance.gd")
const N = preload("res://scripts/neighborhood.gd")
const Icon = preload("res://scripts/icon.gd")

static func text(h, label: String, strong := false, parent = null):
	(h.body if parent == null else parent).add_child(h.txt(label,22 if strong else 20,h.TEAL if strong else h.SOFT,true,strong))

static func tile(h,title: String,info: String,icon := "goal",parent = null):
	var panel = h.panel(h.PALE,18,16,11)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(h.body if parent == null else parent).add_child(panel)
	var box = h.vbox(6)
	panel.add_child(box)
	var row = h.hbox(10)
	box.add_child(row)
	row.add_child(Icon.new(icon,37,h.TEAL))
	row.add_child(h.txt(title,24,h.INK,true))
	if info != "": text(h,info,false,box)
	return box

static func state(w,code: String) -> String:
	match code:
		"loading": return w.t("İşlem sürüyor…","Working…")
		"offline": return w.t("Bağlantı yok. Daha sonra tekrar dene.","Offline. Try again later.")
		"pending": return w.t("İşlem onay bekliyor.","Purchase pending approval.")
		"cancelled": return w.t("İşlem iptal edildi.","Cancelled.")
		"success": return w.t("İşlem tamamlandı.","Done.")
		"earned": return w.t("Ödül kasaya eklendi.","Reward added to your cash.")
		"save_error": return w.notice("save_error")
		"unavailable","no_fill": return w.t("Şu anda kullanılamıyor. Daha sonra tekrar dene.","Unavailable right now. Try again later.")
	return w.t("İşlem tamamlanamadı. Tekrar dene.","Couldn’t complete the request. Try again.")

static func service(h,parent,key: String,label: String,product := "",style := "soft"):
	var c = h.game.commerce
	var page: int = h.body.get_instance_id()
	var request := func():
		if h.modal == "market" and is_instance_valid(h.body) and h.body.get_instance_id() == page:
			c.request(key,product)
	var btn = h.button(label,request,style,product if product != "" else key)
	btn.disabled = c.overlay or c.activity != "" or h.game.store.blocked
	parent.add_child(btn)

static func perk(h, parent, kind: String, label: String):
	var c = h.game.commerce
	var page: int = h.body.get_instance_id()
	var day: int = h.sim.s.day
	var request := func():
		if is_instance_valid(h.body) and h.body.get_instance_id() == page and h.sim.s.day == day:
			c.request("reward",kind)
	var button = h.button(label,request,"soft","reward_"+kind)
	button.disabled = c.overlay or not c.ads_allowed or c.activity != "" or h.game.store.blocked
	parent.add_child(button)

static func perk_status(h):
	var c = h.game.commerce
	if c.bridge == null: return
	if c.status != "" and c.status != "success":
		text(h,state(h.w,c.status),true,h.footer)
	elif not c.ads_allowed and (h.modal=="speed" or h.buttons.has("reward_cashier") or h.buttons.has("reward_assistant")):
		text(h,h.w.t("Reklam şu an hazır değil.","An ad isn't available right now."),false,h.footer)

static func price(h, box, key: String):
	var c = h.game.commerce
	if c.owned(key):
		text(h,"✓  " + h.w.t("Sahip olundu","Owned"),true,box)
	elif c.bridge != null:
		if c.querying:
			text(h,h.w.t("Fiyat yükleniyor…","Loading price…"),false,box)
		elif c.prices.has(key):
			service(h,box,"buy",h.w.t("Satın al  ·  ","Buy  ·  ")+c.prices[key],key,"main")
		else:
			text(h,state(h.w,c.product_status if c.product_status!="" else "unavailable"),false,box)

static func switch_tab(h, key: String):
	if h.modal != "market" or h.game.commerce.overlay or key == h.market_tab: return
	var c = h.game.commerce
	if c.activity != "": return
	if c.status != "save_error": c.status = ""
	h.market_tab = key
	h.show_card("market")

static func tabs(h,header):
	var w = h.w
	var tabs_row = h.hbox(6)
	tabs_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(tabs_row)
	var reward_title: String = w.t("Ödül","Reward")
	var offer: Dictionary = h.sim.s.reward_offer
	if h.game.commerce.bridge != null and not offer.is_empty():
		reward_title += " +%d" % offer.amount
	var labels := {"packs":w.t("Paketler","Packs"), "coins":w.t("Para","Coins"), "gear":w.t("Ekipman","Gear"),
		"bonus":reward_title, "more":w.t("Diğer","More")}
	for key in labels:
		var selected: bool = key == h.market_tab
		var button = h.button(labels[key],switch_tab.bind(h,key),"main" if selected else "soft","tab_"+key)
		button.add_theme_font_size_override("font_size",21 if h.area.size.x>=1040 else 18)
		button.custom_minimum_size.x = h.hit
		tabs_row.add_child(button)

static func _shelf(h):
	var row = h.hbox(18) if h.area.size.x >= 840 else h.vbox(14)
	row.name = "Products"
	h.body.add_child(row)
	return row

static func _card(h, parent, icon: String, tint: Color, title: String, detail: String):
	var wide: bool = h.area.size.x >= 1100
	var panel = h.panel(tint,24,22 if wide else 15,18 if wide else 13)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var col = h.vbox(16 if wide else 10)
	panel.add_child(col)
	var row = h.hbox(16 if wide else 10)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size.y = 146 if wide else 123
	col.add_child(row)
	row.add_child(Icon.new(icon,88 if wide else 58))
	var info = h.vbox(5)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(h.txt(title,27 if wide else 23,h.INK,true))
	info.add_child(h.txt(detail,21 if wide else 19,h.SOFT,true,false))
	return col

static func _packs(h):
	var w = h.w
	var c = h.game.commerce
	var shelf = _shelf(h)
	var pack = _card(h,shelf,"business",h.PALE,w.name_of("district"),
		w.t("12 yeni mahalle göreviyle üç hatıra kazan. Kalıcı paket.","Unlock 12 extra orders and earn three keepsakes. Permanent pack."))
	if c.owned("neighborhood_orders"):
		pack.add_child(h.button(w.t("✓  Görevlere git","Owned  ·  View orders"),h.visit.bind("district","S"),"main","district"))
	else:
		price(h,pack,"neighborhood_orders")
	var banner = _card(h,shelf,"remove_banners",Color("dbf0dd"),w.t("Reklamları Kaldır","Remove Ads"),
		w.t("Bannerlar ve gün geçişi reklamları kalıcı olarak kalkar. Ödüllü reklamlar isteğe bağlıdır.","Remove banners and day transition ads permanently. Rewarded ads stay optional."))
	price(h,banner,"remove_banners")
	if c.bridge == null:
		text(h,w.t("Bu cihazda gerçek parayla alışveriş yapılamıyor. Ekipmanları oyun parasıyla alabilirsin.","Real-money purchases are unavailable here. Use coins to buy gear."))
	elif not c.querying and not c.prices.has_all(h.sim.STORE_PRODUCTS):
		service(h,h.body,"products",w.t("Fiyatları yenile","Reload prices"))

static func _coins(h):
	var w = h.w
	var c = h.game.commerce
	if c.bridge == null:
		text(h,w.t("Bu cihazda para satın alınamıyor.","Coin purchases are unavailable on this device."))
		return
	var shelf = _shelf(h)
	var colors := [h.PALE,Color("dbf0dd"),Color("ffe1c7")]
	for key in h.sim.COINS:
		var box = h.panel(colors.pop_front(),24,12,12)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		shelf.add_child(box)
		var col = h.vbox(10)
		box.add_child(col)
		var row = h.hbox(10)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(Icon.new("coin",50))
		row.add_child(h.txt(w.t("%d para","%d coins") % h.sim.COINS[key],26))
		col.add_child(row)
		price(h,col,key)
	text(h,w.t("Para bu kaydın kasasına eklenir. Tekrar satın alabilirsin. Harcanan para geri yüklenmez.","Coins go into this save. You can buy each pack again. Spent coins cannot be restored."))
	if not c.querying and not c.prices.has_all(h.sim.COINS.keys()):
		service(h,h.body,"products",w.t("Fiyatları yenile","Reload prices"))

static func _gear(h):
	var w = h.w
	var shelf = _shelf(h)
	for key in ["wrapping","tray_cart"]:
		var wrapping: bool = key == "wrapping"
		var box = _card(h,shelf,key,Color("ffe6cf") if wrapping else Color("dceef6"),
			w.t("Paketleme seti","Wrapping kit") if wrapping else w.t("Tepsi arabası","Tray cart"),
			w.t("Kasada senin ve kasiyerin servis süresi %25 kısalır.","Cuts your checkout time and the cashier’s by 25%.") if wrapping else
			w.t("Fırından rafa taşıma süresi senin ve çırağın için %25 kısalır.","You and the assistant take 25% less time to move trays from oven to shelf."))
		var spec: Dictionary = B.INVESTMENTS[key]
		if h.sim.s[key]:
			text(h,w.t("✓  Kullanımda","✓  In use"),true,box)
			continue
		var reason: String = h.sim.reason(key)
		var label := ""
		if h.sim.normal_sales() < spec.sales:
			label = w.t("%d / %d satış","%d / %d sales") % [h.sim.normal_sales(),spec.sales]
		elif reason == "money":
			label = w.t("%d eksik","Short by %d") % (spec.cost - h.sim.s.cash)
		elif reason in ["not_prep","closed"]:
			label = w.t("Hazırlıkta","During prep")
		elif reason != "":
			label = w.t("İş bitince","After work")
		else:
			label = w.t("Satın al","Buy")
		label += w.t("  ·  %d para","  ·  %d coins") % spec.cost
		var btn = h.button(label,h.commit.bind(key),"main",key)
		btn.add_theme_font_size_override("font_size",21)
		btn.disabled = reason != "" or h.game.store.blocked or h.game.commerce.activity != "" or h.game.commerce.overlay
		box.add_child(btn)

static func _bonus(h):
	var w = h.w
	var c = h.game.commerce
	var offer: Dictionary = h.sim.s.reward_offer
	var available: bool = c.bridge != null and not offer.is_empty()
	var title: String = w.t("Gün sonu ödülü","Daily bonus")
	var message: String = w.t("İkinci günden itibaren satış yaptığın günlerde reklam izleyerek satış başına 1, toplamda en fazla 24 para kazanabilirsin.","From day 2, finish a day with sales and watch an optional ad to earn one coin per sale, up to 24.")
	if c.bridge == null:
		message = w.t("Bu cihazda reklam hizmeti yok. Oynamaya devam edebilirsin.","Ads aren't supported on this device. You can keep playing.")
	elif available:
		title = w.t("%d. günün ödülü  ·  +%d para","Day %d bonus  ·  +%d coins") % [offer.day,offer.amount]
		message = w.t("Ödülü almak için reklamı sonuna kadar izle. İstersen daha sonra dönebilirsin.","Watch the ad to the end for your reward, or come back later.") if c.ads_allowed else w.t("Reklam şu an hazır değil. Ödülün seni bekliyor.","No ad is available right now. Your bonus is saved.")
	var box = _card(h,h.body,"coin",h.PALE,title,message)
	if available and c.ads_allowed:
		service(h,box,"reward",w.t("Reklam izle  ·  +%d","Watch ad  ·  +%d") % offer.amount,"","main")

static func _more(h):
	var w = h.w
	var c = h.game.commerce
	var row = h.hbox()
	h.body.add_child(row)
	if c.bridge != null:
		service(h,row,"restore",w.t("Satın alımları geri yükle","Restore purchases"))
		if h.sim.s.day >= 2 and c.needs_privacy:
			service(h,row,"privacy",w.t("Gizlilik tercihleri","Privacy options"))
	else:
		text(h,w.t("Satın alma hizmeti bu cihazda kullanılamıyor.","Purchases are not supported on this device."),false,row)
	text(h,w.t("Kalıcı paketlerini aynı mağaza hesabıyla geri yükleyebilirsin. Ekipmanlar oyun kaydında saklanır.","Restore permanent packs with the same store account. Gear stays in your game save."))
	if c.qa_ads:
		var debug_row = h.hbox()
		h.body.add_child(debug_row)
		debug_row.add_child(h.button(w.name_of("ad_debug")+"  ·  TEST",h.visit.bind("ad_debug"),"soft","ad_debug"))
		if h.sim.s.day >= 2 and (c.ads_issue != "" or c.banner_state in ["size","failed"]):
			service(h,debug_row,"retry_ads",w.t("Reklamları tekrar dene","Retry ads"))

static func market(h):
	match h.market_tab:
		"coins": _coins(h)
		"gear": _gear(h)
		"bonus": _bonus(h)
		"more": _more(h)
		_: _packs(h)
	var c = h.game.commerce
	if c.status != "": text(h,state(h.w,c.status),true,h.footer)

static func ad_debug(h):
	var c = h.game.commerce
	if not c.qa_ads: return
	var w = h.w
	var checks: Dictionary = c.ad_checks
	var labels := {
		"rights":w.t("Banner kaldırma · Son sorgu","Banner removal · Last check"),
		"cached":w.t("Oyunda uygulanan hak","Entitlement applied in game"),
		"ump":w.t("UMP izin durumu","UMP consent status"),
		"can_request":w.t("Reklam isteği · canRequestAds","Can request ads · canRequestAds"),
		"sdk":w.t("AdMob SDK başlangıcı","AdMob SDK startup"),
		"banner":w.t("Banner · Son sonuç","Banner · Last result"),
		"reward":w.t("Ödüllü reklam · Son sonuç","Rewarded ad · Last result")}
	var panel = h.panel(h.PALE,18,18,12)
	h.body.add_child(panel)
	var rows = h.vbox(5)
	panel.add_child(rows)
	for key in labels:
		var row = h.hbox()
		rows.add_child(row)
		row.add_child(h.txt(labels[key],20,h.INK,true))
		var result: String = checks.get(key,"unknown")
		if key == "cached": result = "yes" if c.owned("remove_banners") else "no"
		var value = h.txt(w.ad_status(result),20,h.RUST if result.begins_with("failed") or result.begins_with("error") else h.TEAL,true)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if key == "ump" and result == "error 4":
			value.text = w.t("Yapılandırma hatası · 4","Configuration error · 4")
		row.add_child(value)
	text(h,w.t("Mağazadan çıkınca banner gizlenir. Bu ekran son sonuçları gösterir ve reklam isteği göndermez.","Leaving the store hides the banner. This screen shows the latest results without requesting ads."))
	text(h,w.t("Son sorguda hak görülmemesi, satın alma olmadığını kanıtlamaz.","An empty entitlement check does not rule out a purchase."))
	if not c.ad_log.is_empty():
		text(h,w.t("Son olaylar","Recent events"),true)
		text(h,"\n".join(c.ad_log))

static func chapter_name(w,id: String) -> String:
	match id:
		"F": return w.t("Ücretsiz","Free")
		"S": return w.t("Okul","School")
		"W": return w.t("Atölye","Workshop")
	return w.t("Buluşma","Gathering")

static func change_chapter(h,id):
	h.chapter = id
	h.show_card("district")

static func district(h):
	var w = h.w
	var s: Dictionary = h.sim.s
	var row = h.hbox(8)
	h.body.add_child(row)
	for key in ["F","S","W","G"]:
		row.add_child(h.button(chapter_name(w,key),change_chapter.bind(h,key),"main" if h.chapter == key else "soft","chapter_"+key))
	if h.sim.normal_sales() < 12:
		text(h,w.t("İlk iş için %d / 12 satış","First order  ·  %d / 12 sales") % h.sim.normal_sales(),true)
	elif h.chapter == "F":
		text(h,w.t("Hazırlıkta günde bir mahalle veya kafe siparişi seç.","Choose one neighborhood or café order per day during prep."))
	else:
		var badge: String = w.t("Final ödülü","Final keepsake") if h.sim.neighborhood_owned else w.t("Paket gerekli","Pack required")
		text(h,badge+"  ·  "+N.MEMORIES[h.chapter][w.lang],true)
	for key in N.ORDERS:
		if key[0] != h.chapter: continue
		var entry: Dictionary = N.ORDERS[key]
		var caption: String = w.t("%d teslimat","%d deliveries" if entry.stages.size() > 1 else "%d delivery") % entry.stages.size()
		var action: String = w.t("İncele","View")
		var active: bool = s.order.get("id") == key and h.sim.order_pending()
		var previous := N.previous(key)
		if active:
			caption = w.t("Aktif  ·  %d / %d teslimat","Active  ·  %d / %d deliveries") % [s.order.stage,entry.stages.size()]
			action = w.t("Devam et","Continue")
		elif key in s.stamps:
			caption = w.t("✓  Damgalı","✓  Stamped")
		elif previous != "" and previous not in s.stamps:
			caption = w.t("Önce ","First ")+previous
		var panel = h.panel(Color("d9f2e3") if active else h.PALE,18,16,9)
		h.body.add_child(panel)
		var line = h.hbox(14)
		panel.add_child(line)
		line.add_child(Icon.new("master_baker" if entry.final else ("loaf" if key[0]=="F" else "business"),46))
		var info = h.vbox(2)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(info)
		info.add_child(h.txt(key+"  ·  "+entry[w.lang],23,h.INK,true))
		info.add_child(h.txt(caption,19,h.TEAL,true,false))
		var btn = h.button(action,h.visit.bind("task",key),"main",key)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		btn.custom_minimum_size.x = clampf(h.area.size.x*0.20,172,228)
		line.add_child(btn)
	var extras = h.hbox(8)
	h.footer.add_child(extras)
	extras.add_child(h.button(w.name_of("memories")+"  ·  %d / 3" % s.memories.size(),h.visit.bind("memories"),"soft","memories"))
	if s.busy_unlocked: extras.add_child(h.button(w.name_of("mastery"),h.visit.bind("mastery"),"soft","mastery"))
	if s.mastery_day: extras.add_child(h.button(w.name_of("notebook"),h.visit.bind("notebook"),"soft","notebook"))

static func stage_text(w,stage: Dictionary) -> String:
	var items := PackedStringArray()
	for product in stage.items: items.append(w.quantity(product,stage.items[product]))
	var when: String = w.t("Hazırlıkta","During prep") if stage.sales == 0 else w.t("%d normal satıştan sonra","After %d regular sales") % stage.sales
	return when+"  ·  "+" + ".join(items)

static func order_state(w,order: Dictionary) -> String:
	match order.status:
		"completed": return w.t("Tamamlandı","Completed")
		"cancelled": return w.t("İptal edildi","Cancelled")
		"expired": return w.t("Süresi doldu","Expired")
	return w.t("Aktif","Active")

static func next_stage(h) -> String:
	var order: Dictionary = h.sim.s.order
	var stages: Array = N.ORDERS[order.id].stages
	if order.stage == stages.size(): return h.w.reason("order_final")
	return order.id+"  ·  "+stage_text(h.w,stages[order.stage])

static func perform(h,action: String,id: String,day: int,index: int):
	if h.modal not in ["task","withdraw"] or h.mission != id: return
	if not h.sim.act(action,id,day,index):
		h.game.sounds.play("error")
	if h.modal == "withdraw": h.back()
	else: h.show_card("task")
	h.game.sync(0)

static func task(h):
	var w = h.w
	var s: Dictionary = h.sim.s
	var key: String = h.mission
	var data: Dictionary = N.ORDERS[key]
	var today: bool = s.order.get("id") == key
	var active: bool = today and h.sim.order_pending()
	var at: int = s.order.stage if today else 0
	if h.modal == "withdraw":
		text(h,w.t("Teslimlerden aldığın para ve kalan stok sende kalır. Bugün başka bir dış iş alamazsın.","Keep your earnings and remaining stock. You can’t accept another outside job today."))
		h.footer.add_child(h.button(w.t("Siparişi iptal et","Cancel order"),perform.bind(h,"cancel_order",key,s.day,at),"alert","cancel_order"))
		return
	var title: String = key+"   ·   "+data[w.lang]
	if today: title += "   ·   "+order_state(w,s.order)
	var notes: Array = [w.t("12 normal satış","12 regular sales")]
	if key[0] != "F": notes.append(w.t("Kalıcı paket","Permanent pack"))
	if N.previous(key) != "": notes.append(w.t("Önce ","First ")+N.previous(key))
	if key[0] in ["W","G"]: notes.append(w.t("Normal poğaça satışı","Regular poğaça sales"))
	if key[0] == "G": notes.append(w.t("Büyük raf ve üç ürün","Large shelf and all three products"))
	if key in ["G3","G4"]: notes.append(w.t("Yoğun gün","Busy day"))
	if N.minimum(key): notes.append(w.t("En az %d normal sipariş","At least %d regular orders") % N.minimum(key))
	var box = tile(h,title,"  ·  ".join(notes))
	for i in data.stages.size():
		var delivered: String = w.t("Teslim edildi  ·  ","Delivered  ·  ") if i < at else ""
		var amounts := N.amounts(data.stages[i].items)
		text(h,"%d.  " % (i+1)+delivered+stage_text(w,data.stages[i])+"  ·  +%d" % amounts.revenue,active and at==i,box)
	if data.final:
		text(h,w.t("Kapanışta tüm normal siparişler karşılanmış olmalı.","Serve all regular orders by closing.")+"  ·  "+N.MEMORIES[key[0]][w.lang],true,box)
	var command := "deliver_order" if active else "accept_order"
	var why: String = h.sim.reason(command,key,s.day,at)
	if active:
		text(h,w.t("Normal satış  ·  %d / %d","Regular sales  ·  %d / %d") % [h.sim.daily_sales(),h.sim.demand()],true)
		if at < data.stages.size():
			var counts := PackedStringArray()
			for recipe in data.stages[at].items:
				counts.append(w.name_of(recipe)+"  %d / %d" % [h.sim.available(recipe),data.stages[at].items[recipe]])
			text(h,w.t("Kullanılabilir  ·  ","Available  ·  ")+"    ".join(counts))
			h.body.add_child(h.button(w.t("İptal seçenekleri","Cancel options"),h.visit.bind("withdraw"),"soft","withdraw"))
	elif not today:
		text(h,w.t("Bugün %d normal sipariş planlı. Kafe veya bir mahalle işi seç.","Today’s plan has %d regular orders. Choose the café or one neighborhood order.") % h.sim.demand())
	if why == "":
		h.footer.add_child(h.button(w.t("Sıradaki teslimatı yap","Deliver next stage") if active else w.t("Bugün için kabul et","Accept for today"),perform.bind(h,command,key,s.day,at),"main",command))
	elif not today or active:
		text(h,w.reason(why),true,h.footer)
		if why == "not_owned":
			h.footer.add_child(h.button(w.name_of("market"),h.visit.bind("market"),"soft","market"))

static func select(h,action: String,id: String):
	if not h.sim.act(action,id): return
	h.game.sync(0)
	h.redraw_card()

static func notebook(h):
	var w = h.w
	var s: Dictionary = h.sim.s
	text(h,w.t("Hazırlıkta bir hedef seç. Seçtikten sonraki başarıların sayılır. Damgalar kalıcıdır.","Select a goal during prep. Progress starts when selected. Stamps are permanent."),false)
	for id in N.BOOK:
		var entry: Dictionary = N.BOOK[id]
		var done: bool = id in s.book_stamps
		var amount: int = h.sim.book_progress(id) if id == s.book or done else 0
		var box = tile(h,entry[w.lang]+"   ·   %d / %d" % [amount,entry.total],entry["hint_"+w.lang],"master_baker" if done else "goal")
		if done: text(h,w.reason("book_done"),true,box)
		elif s.book == id:
			text(h,w.t("Aktif hedef","Current goal"),true,box)
			if id == "profiles":
				for product in s.book_profiles: text(h,w.name_of(product),true,box)
		elif h.sim.reason("book",id) == "":
			box.add_child(h.button(w.t("Hedefi seç","Select goal"),select.bind(h,"book",id),"soft","book_"+id))
	text(h,w.t("Defter damgaları  ·  %d / 6","Journal stamps  ·  %d / 6") % s.book_stamps.size(),true,h.footer)

static func memories(h):
	var w = h.w
	var s: Dictionary = h.sim.s
	text(h,w.t("Bölüm finallerinden kazandığın hatıraları hazırlıkta kasanın yanına yerleştir.","Display a keepsake beside the till during prep. Earn one in each chapter finale."))
	for key in ["S","W","G",""]:
		var label: String = w.t("Kaldır","Clear display") if key == "" else key+"4  ·  "+N.MEMORIES[key][w.lang]
		if s.memory == key: label += w.t("   ·   Seçili","   ·   Selected")
		var b = h.button(label,select.bind(h,"memory",key),"soft","memory_"+key)
		b.disabled = h.sim.reason("memory",key) != ""
		h.body.add_child(b)
