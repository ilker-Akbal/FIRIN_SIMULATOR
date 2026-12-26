extends RefCounted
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
	var btn = h.button(label,c.request.bind(key,product),style,product if product != "" else key)
	btn.disabled = c.overlay or c.activity != "" or h.game.store.blocked
	parent.add_child(btn)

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

static func _product(h, parent, key: String, title: String, detail: String):
	var pack := key == "neighborhood_orders"
	var panel = h.panel(h.PALE if pack else Color("dbf0dd"),20,15,12)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var col = h.vbox(8)
	panel.add_child(col)
	var row = h.hbox(12)
	col.add_child(row)
	row.add_child(Icon.new("business" if pack else key,64))
	var info = h.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(h.txt(title,24,h.INK,true))
	info.add_child(h.txt(detail,20,h.SOFT,true,false))
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	price(h,col,key)

static func _ad_status(h):
	var c = h.game.commerce
	var w = h.w
	var issue := ""
	if c.ads_issue == "consent":
		issue = w.t("Reklam izni doğrulanamadı.","Ad consent could not be confirmed.")
	elif c.ads_issue == "network":
		issue = w.t("Reklam ağına bağlanılamadı.","Could not connect to the ad network.")
	elif c.ads_issue == "sdk":
		issue = w.t("Reklam hizmeti başlatılamadı.","Ad service could not start.")
	elif not c.owned("remove_banners"):
		if c.banner_state == "size":
			text(h,w.t("Banner için yeterli alan yok.","Not enough space for a banner."))
		elif c.banner_state == "failed":
			issue = w.t("Banner yüklenemedi.","Banner could not load.")
			if c.banner_code >= 0: issue += w.t(" Kod %d"," Code %d") % c.banner_code
	if not issue.is_empty():
		var row = h.hbox()
		h.body.add_child(row)
		text(h,issue,false,row)
		service(h,row,"retry_ads",w.t("Reklamları tekrar dene","Retry ads"))

static func market(h):
	var w = h.w
	var c = h.game.commerce
	var s: Dictionary = h.sim.s
	var offer: Dictionary = s.reward_offer
	if c.bridge == null:
		text(h,w.t("Bu platformda satın alma ve reklam hizmetleri desteklenmiyor. Ücretsiz görevleri oynayabilirsin.","Purchases and ads aren’t supported on this platform. Free orders are available."))
	elif not offer.is_empty() and c.ads_allowed and h.area.size.x >= 855 and h.hit >= 95:
		# Keep both price buttons visible above the banner on shorter displays.
		service(h,h.market_actions,"reward",w.t("Reklam izle  ·  +%d","Watch ad  ·  +%d") % offer.amount,"","main")
	elif not offer.is_empty():
		var row = h.hbox()
		h.body.add_child(row)
		row.add_child(Icon.new("coin",40))
		var info = h.txt(w.t("%d. günün ödülü  ·  +%d para","Day %d bonus  ·  +%d coins") % [offer.day,offer.amount],22,h.TEAL,true)
		row.add_child(info)
		if c.ads_allowed:
			service(h,row,"reward",w.t("Reklam izle  ·  +%d","Watch ad  ·  +%d") % offer.amount,"","main")
		else:
			text(h,w.t("Reklam hazır değil. Ödül teklifin korunuyor.","Ad unavailable. Your offer is saved."),false,row)
	else:
		text(h,w.t("2. günden itibaren gün sonunda isteğe bağlı reklam ödülü alabilirsin. Satış başına 1, en çok 24 para.","From day 2, close a day with sales to unlock an optional ad reward. Earn 1 coin per sale, up to 24."))
	var products = h.hbox(12) if h.area.size.x >= 840 else h.vbox(12)
	products.name = "Products"
	h.body.add_child(products)
	_product(h,products,"neighborhood_orders",w.name_of("district"),w.t("3 ücretsiz göreve 12 yeni görev ekle. 3 hatıra kazan. Kalıcı paket.","Add 12 orders to the 3 free ones. Earn 3 keepsakes. Permanent pack."))
	_product(h,products,"remove_banners",w.t("Bannerları Kaldır","Remove Banner Ads"),w.t("Mağaza ve gün sonu bannerları kalıcı olarak kalkar. Ödüllü reklamlar isteğe bağlıdır.","Permanently hide store and report banners. Rewarded ads stay optional."))
	if c.bridge != null and s.day >= 2: _ad_status(h)
	var links = h.hbox()
	h.body.add_child(links)
	links.add_child(h.button(w.t("Görevlere git","See orders"),h.visit.bind("district"),"soft","district"))
	if c.bridge != null:
		service(h,links,"restore",w.t("Satın alımları geri yükle","Restore purchases"))
		if s.day >= 2 and c.needs_privacy: service(h,links,"privacy",w.t("Gizlilik tercihleri","Privacy options"))
		if not c.querying and c.prices.size() < 2:
			service(h,h.body,"products",w.t("Ürünleri tekrar yükle","Reload products"))
	if c.qa_ads:
		h.body.add_child(h.button(w.name_of("ad_debug")+"  ·  TEST",h.visit.bind("ad_debug"),"soft","ad_debug"))
	if c.status != "": text(h,state(w,c.status),true,h.footer)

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
	text(h,w.t("12 satıştan sonraki hazırlıkta bir iş seç. Günde bir mahalle veya kafe siparişi alabilirsin.","Choose one job during prep after 12 sales. Take one neighborhood or café order per day."))
	if h.chapter != "F":
		text(h,w.t("Paket  ·  Final hatırası  ·  ","Pack  ·  Final keepsake  ·  ")+N.MEMORIES[h.chapter][w.lang],true)
	for key in N.ORDERS:
		if key[0] != h.chapter: continue
		var label: String = key+"   ·   "+N.ORDERS[key][w.lang]
		if s.order.get("id") == key and h.sim.order_pending(): label += w.t("    •  Aktif","    •  Active")
		elif key in s.stamps: label += w.t("    •  Damgalı","    •  Stamped")
		var previous := N.previous(key)
		if previous != "" and previous not in s.stamps: label += w.t("    ·  Önce ","    ·  First ")+previous
		h.body.add_child(h.button(label,h.visit.bind("task",key),"soft",key))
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
