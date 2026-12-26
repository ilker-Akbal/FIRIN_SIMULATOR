extends RefCounted

const B = preload("res://scripts/balance.gd")
var lang := "tr"

func t(turkish: String, english: String) -> String:
	return turkish if lang == "tr" else english

func name_of(key: String) -> String:
	match key:
		"bench": return t("Hamur tezgâhı", "Dough table")
		"oven": return t("Fırın", "Oven")
		"store": return t("Depo", "Pantry")
		"shelf": return t("Satış rafı", "Display shelf")
		"production_plan": return t("Üretim planı", "Production plan")
		"counter": return t("Kasa", "Checkout")
		"loaf": return t("Somun", "Loaf")
		"simit": return t("Simit", "Simit")
		"pogaca": return t("Poğaça", "Poğaça")
		"bulk": return t("Komşu kafeden sipariş", "Neighbourhood café order")
		"cancel_bulk": return t("Siparişten vazgeç", "Cancel café order")
		"flour": return t("Un", "Flour")
		"yeast": return t("Maya", "Yeast")
		"butter": return t("Tereyağı", "Butter")
		"prep": return t("Hazırlık", "Prep")
		"open": return t("Açık", "Open")
		"report": return t("Kapanış", "Closing")
		"pause": return t("Oyun duraklatıldı", "Paused")
		"looks": return t("Dükkân görünümü", "Shop appearance")
		"mastery": return t("Ustalık hedefi", "Mastery goal")
		"speed": return t("2× hız","2× speed")
		"market": return t("Mağaza","Store")
		"ad_debug": return t("Reklam tanısı","Ad diagnostics")
		"district": return t("Mahalle Siparişleri","Neighborhood Orders")
		"task": return t("Sipariş kartı","Order details")
		"withdraw": return t("İptal edilsin mi?","Cancel this order?")
		"memories": return t("Hatıralar","Keepsakes")
		"notebook": return t("Mahalle Defteri","Neighborhood Journal")
		"master_baker": return t("Usta Fırıncı", "Master Baker")
		"menu": return t("Tarifler", "Recipes")
		"business": return t("İşletme", "Bakery")
		"team": return t("Ekip", "Staff")
		"welcome": return t("İlk tepsin", "Your first batch")
		"sesame": return t("Susam", "Sesame")
		"help": return t("Fırın rehberi", "Bakery guide")
		"upgrade": return t("Büyük satış rafı", "Larger display")
		"upgrade_oven": return t("Fırını geliştir", "Upgrade oven")
		"rescue": return t("İşçilik siparişi", "Baking contract")
		"cancel_rescue": return t("Siparişi iptal et", "Cancel contract")
	return key

func ad_status(value: String) -> String:
	var parts := value.split(" ",false,1)
	if parts.is_empty(): return t("Bilinmiyor","Unknown")
	match parts[0]:
		"checking": return t("Kontrol ediliyor","Checking")
		"owned": return t("Hak doğrulandı","Entitlement verified")
		"revoked": return t("Hak geri alındı","Revoked")
		"none": return t("Hak görülmedi","No entitlement observed")
		"required": return t("İzin gerekiyor","Consent required")
		"obtained": return t("İzin yanıtı alındı","Consent response obtained")
		"not_required": return t("İzin gerekmiyor","Consent not required")
		"yes": return t("Evet","Yes")
		"no": return t("Hayır","No")
		"starting": return t("Başlatılıyor","Starting")
		"blocked": return t("İzin adımında durdu","Blocked at consent")
		"ready": return t("Hazır","Ready")
		"requested": return t("İstek gönderildi","Requested")
		"loaded": return t("Yüklendi","Loaded")
		"visible": return t("Gösterildi","Shown")
		"size": return t("Alan yetersiz","Insufficient space")
		"earned": return t("Ödül kazanıldı","Reward earned")
		"closed": return t("Kapatıldı","Closed")
		"cancelled": return t("İptal edildi","Cancelled")
		"timeout": return t("Zaman aşımı","Timed out")
		"removed": return t("Kaldırıldı","Removed")
		"failed","error":
			return t("Hata","Error") + ("  ·  " + parts[1] if parts.size() == 2 else "")
	return t("Bilinmiyor","Unknown")

func reason(code: String) -> String:
	match code:
		"busy": return t("Fırıncı işini bitiriyor.", "The baker is finishing a task.")
		"closed": return t("Gün sona erdi.", "The day has ended.")
		"assisting": return t("Çırak tepsiyi rafa taşıyor.", "Your assistant is stocking the shelf.")
		"need_cashier": return t("Önce kasiyeri işe al.", "Hire a cashier first.")
		"need_simit": return t("Önce simit tarifini aç.", "Unlock simit first.")
		"locked": return t("Bu seçenek henüz açılmadı.", "This option is still locked.")
		"bench_full": return t("Tezgâh dolu. Hazır tepsiyi fırına ver.", "The table is full. Load the tray into the oven.")
		"materials": return t("Malzeme eksik. Tedarikçiden alabilirsin.", "Missing ingredients. Refill at the pantry.")
		"no_dough": return t("Önce hamur tezgâhında bir tepsi hazırla.", "Prepare a tray at the dough table first.")
		"preparing": return t("Hamur hazırlanıyor.", "Dough preparation in progress.")
		"oven_full": return t("Fırın dolu. Pişen tepsiyi satış rafına koy.", "The oven is full. Move the baked tray to the shelf.")
		"no_tray": return t("Önce fırında bir tepsi pişir.", "Bake a tray in the oven first.")
		"baking": return t("Tepsi pişiyor.", "Baking in progress.")
		"shelf_full": return t("Raf dolu. Satış yaparak bir tepsiye yer aç.", "Shelf full. Sell enough to fit a tray.")
		"not_open": return t("Dükkân henüz açılmadı.", "The bakery isn't open yet.")
		"no_customer": return t("Sıradaki müşteri bekleniyor.", "Waiting for the next customer.")
		"out_of_stock": return t("İstenen ürün rafta yok. Yeni bir tepsi hazırla.", "Out of stock. Prepare a new tray.")
		"enough": return t("Bir tepsi için yeterli malzemen var.", "You have enough for a tray.")
		"money": return t("Nakit yetersiz.", "Insufficient cash.")
		"wages": return t("Kasiyer için %d gerekiyor. Kendin servis yapabilirsin.", "A cashier costs %d. You can serve customers yourself.") % B.WAGE
		"opening_money": return t("Açılış için nakit yetersiz. Ekip vardiyasını veya tanıtımı kapat.", "Not enough cash to open. Turn off staffing or promotion.")
		"auto_service": return t("Servisi kasiyer yapıyor.", "The cashier handles sales.")
		"bulk_required": return t("Önce kasadan toplu siparişi kabul et.", "Accept the bulk order at checkout first.")
		"bulk_ready": return t("6 poğaça hazır. Kasadan teslim et.", "6 pastries ready. Deliver at checkout.")
		"bulk_preparing": return t("Sipariş için yeterli poğaça hazırlanıyor.", "You already have a batch in progress.")
		"bulk_missing": return t("Teslim için rafta 6 poğaça olmalı.", "Stock 6 pastries on the shelf to deliver.")
		"bulk_closed": return t("Bugünkü toplu sipariş kapandı.", "Today's bulk order is closed.")
		"bulk_conflict": return t("Kafe teslimatını açılıştan önce yap veya iptal et.", "Deliver or cancel the café order before opening.")
		"not_prep": return t("Bu işlem hazırlıkta yapılabilir.", "Only available during prep.")
		"external_used": return t("Bugünün dış iş hakkı kullanıldı. Yarın tekrar seçebilirsin.","Today's outside job is taken. Choose again tomorrow.")
		"not_owned": return t("Bu görev Mahalle Siparişleri paketine dahil.","This order is part of the Neighborhood Orders pack.")
		"order_previous": return t("Önce bölümdeki bir önceki işi tamamla.","Complete the previous order in this chapter first.")
		"order_pastry": return t("Önce normal poğaça satışını aç.","Unlock regular poğaça sales first.")
		"refill_loaf": return t("Önce somun hazırla.","Prepare loaves first.")
		"refill_simit": return t("Önce simit hazırla.","Prepare simit first.")
		"refill_pogaca": return t("Önce poğaça hazırla.","Prepare poğaça first.")
		"already_planned": return t("Bu ürün yeterli. Diğer tariflere yer ayır.","Enough of this item. Leave room for the other recipes.")
		"order_shelf": return t("Önce büyük rafı al.","Upgrade the display shelf first.")
		"order_menu": return t("Üç tarifin de açılması gerekiyor.","Unlock all three recipes.")
		"order_busy": return t("Tarifler ekranından Yoğun gün seç.","Choose Busy day in Recipes.")
		"order_demand": return t("Normal talep yetersiz. Tarifler ekranına bak.","Not enough regular orders. Check Recipes.")
		"order_prep": return t("Açmadan önce kasadan mahalle teslimatını yap.","Deliver the neighborhood order at checkout before opening.")
		"order_shift": return t("Vardiyada kasadan teslim et.","Deliver at checkout during the shift.")
		"order_sales": return t("Önce gereken normal satış sayısına ulaş.","Reach the required regular sales count first.")
		"order_missing": return t("Rafı tamamla. Kasiyerin ayırdığı ürün teslim edilemez.","Restock first. Items reserved by the cashier are unavailable.")
		"order_closed": return t("Bu aşama kapandı.","This stage is closed.")
		"order_final": return t("Teslimatlar bitti. Kapanışa kadar tüm normal siparişleri karşıla.","Deliveries done. Serve every regular order by closing.")
		"book_done": return t("Damga kazanıldı.","Stamp earned.")
		"in_use": return t("Seçili","Selected")
		"empty_shelf", "first_day": return t("Önce satış için rafa ürün koy.", "Stock the shelf before opening.")
		"owned": return t("Büyük rafı zaten aldın.", "You already own the larger shelf.")
		"oven_busy": return t("Fırın boşalınca geliştirebilirsin.", "Wait until the oven is empty to upgrade.")
		"oven_owned": return t("Fırın zaten geliştirildi.", "The oven is already upgraded.")
		"no_rescue": return t("Normal üretim yapabilirsin.", "You can bake a regular batch.")
		"rescue_active": return t("Önce işçilik siparişini teslim et veya iptal et.", "Deliver or cancel your contract first.")
	return t("Bu işlem şu an yapılamıyor.", "Unavailable right now.")

func notice(code: String) -> String:
	match code:
		"dough_ready": return t("Hamur hazır!", "Dough ready!")
		"order_delivered": return t("Mahalle teslimatı yapıldı","Neighborhood delivery made")
		"order_completed": return t("Mahalle siparişi tamamlandı","Neighborhood order complete")
		"memory_earned": return t("Yeni hatıra kazandın!","New keepsake earned!")
		"book_stamp": return t("Deftere yeni damga eklendi!","New journal stamp!")
		"baked": return t("Tepsi pişti!", "Tray baked!")
		"shelved": return t("Ürünler rafta", "Shelf stocked")
		"unlocked": return t("Simit tarifi açıldı!", "Simit unlocked!")
		"bought": return t("Malzemeler tamam", "Ingredients ready")
		"upgraded": return t("Büyük raf takıldı!", "Display upgraded!")
		"oven_unlocked": return t("Fırın geliştirmesi açıldı! Hazırlıkta fırına dokun.", "Oven upgrade unlocked! Tap the oven during prep.")
		"oven_upgraded": return t("Fırın geliştirildi! Her tepsi %d sn daha hızlı.", "Oven upgraded! Each tray bakes %d s faster.") % B.OVEN_SAVING
		"paid": return t("İşçilik ödemesi +%d", "Contract paid +%d") % B.LABOR
		"delivered": return t("Kafeye teslim edildi   +%d", "Café order delivered   +%d") % B.BULK_PRICE
		"opened": return t("Dükkân açıldı", "Open for business")
		"left": return t("Bir müşteri ayrıldı", "A customer left")
		"damaged": return t("Kayıt okunamadı. Dosyalar korundu. Kayıt kapalı.", "Save unreadable. Files kept. Saving disabled.")
		"restored": return t("Yedek kayıt yüklendi. Eski dosya korundu.", "Backup loaded. Previous file preserved.")
		"save_error": return t("Kayıt yazılamadı. Disk alanını kontrol et.", "Save failed. Check free space.")
	return ""

func progress(s: Dictionary) -> String:
	return t("Simit tarifi için somun sat   %d / %d", "Sell loaves to unlock simit   %d / %d") % [s.sold.loaf, B.UNLOCK]

func quantity(recipe: String, count: int) -> String:
	if recipe == "pogaca": return "%d poğaça" % count
	if recipe == "loaf":
		return "%d " % count + t("somun", "loaf" if count == 1 else "loaves")
	return "%d " % count + "simit"

func tray_need(count: int) -> String:
	if count == 0:
		return t("Ek tepsi gerekmiyor", "No extra trays needed")
	return t("%d tepsi daha", "%d more tray" if count == 1 else "%d more trays") % count

func clock(seconds: float) -> String:
	var remaining := ceili(seconds)
	return "%d:%02d" % [floori(remaining/60.0), remaining%60]

func seconds(value: float) -> String:
	return ("%d sn" if lang == "tr" else "%d s") % ceili(value)

func guiding(s: Dictionary) -> bool:
	return s.sold.loaf == 0 and s.tutorial < 5 and not s.skipped and not s.rescue

func second_tray(s: Dictionary) -> bool:
	return (s.day == 1 and s.phase == "open" and not s.rescue and s.sold.loaf > 0
		and s.sold.loaf + s.shelf.loaf <= B.BATCH and s.oven.is_empty() and s.job.is_empty())

func demand_profile(profile: String) -> String:
	match profile:
		"loaf": return t("Bugün talep somun ağırlıklı.", "Loaves are in higher demand today.")
		"simit": return t("Bugün talep simit ağırlıklı.", "Simit is in higher demand today.")
		"pogaca": return t("Bugün talep poğaça ağırlıklı.", "Poğaça is in higher demand today.")
	return t("Bugün talep dengeli.", "Demand is balanced today.")

func preferred_recipe(s: Dictionary) -> String:
	if not s.queue.is_empty(): return s.queue[0].recipe
	for key in B.RECIPES:
		if s.menu[key]: return key
	return "loaf"

func last_customer_message(s: Dictionary) -> String:
	if s.phase != "open" or not s.queue.is_empty() or s.arrived < s.plan.size():
		return ""
	if s.bulk.get("status") == "accepted":
		return t("Başka müşteri gelmeyecek. Kafe siparişi bekliyor.", "No more customers today. The café order is pending.")
	return t("Bugün başka müşteri gelmeyecek.", "No more customers today.")

func service_status(s: Dictionary) -> String:
	if s.queue.is_empty():
		return t("Kasiyer müşteri bekliyor.", "The cashier is waiting for a customer.")
	if not s.service.is_empty():
		return t("Kasiyer servis yapıyor", "Cashier serving") + "   ·   " + seconds(s.service.left)
	if s.shelf[s.queue[0].recipe] == 0:
		if s.queue[0].recipe == "pogaca": return t("Rafta poğaça bekleniyor.", "Waiting for poğaça on the shelf.")
		return t("Rafta somun bekleniyor.", "Waiting for loaves on the shelf.") if s.queue[0].recipe == "loaf" else t("Rafta simit bekleniyor.", "Waiting for simit on the shelf.")
	return t("Kasiyer hazır.", "Cashier ready.")

func hint(sim) -> Array:
	var s: Dictionary = sim.s
	if s.phase == "report":
		return ["", t("Gün tamamlandı.", "Day complete.")]
	var guide := guiding(s)
	var last := last_customer_message(s)
	if not s.rescue and sim.bulk_pending():
		if s.shelf.pogaca >= s.bulk.qty:
			return ["counter", t("6 poğaça hazır. Kasadan teslim et.", "6 pastries ready. Deliver at checkout.")]
		if last != "":
			return ["counter", last]
	if not s.job.is_empty():
		var task: Dictionary = s.job
		if task.stage == "work" and task.action == "prepare":
			var part: float = task.left / task.duration
			var step := t("Hamur yoğruluyor", "Kneading dough")
			if part < 0.69: step = t("Hamur mayalanıyor", "Proofing dough")
			if part < 0.33: step = t("Şekil veriliyor", "Shaping dough")
			return ["", step + "   ·   " + seconds(task.left)]
		match task.action:
			"prepare": return ["",t("Fırıncı tezgâha gidiyor", "Walking to the dough table")]
			"bake": return ["",t("Tepsi fırına taşınıyor", "Loading the oven")]
			"shelve": return ["",t("Tepsi taşınıyor", "Carrying the tray")]
			"sell": return ["",t("Müşteriye servis yapılıyor", "Serving a customer")]
			"buy": return ["",t("Malzemeler alınıyor", "Collecting supplies")]
			"upgrade": return ["",t("Yeni raf takılıyor", "Installing the new display")]
	if s.order.is_empty() and not s.pastry_unlocked and s.bulk.get("status") == "offered" and s.phase == "prep" and s.shelf.pogaca >= B.BATCH and not s.rescue:
		return ["counter", t("Poğaçalar hazır. Kasadaki teklife göz at.", "Pastries ready. Check the offer at the till.")]
	if sim.can_rescue() and not s.rescue:
		return ["store", t("Depodan işçilik siparişi al.", "Take a baking contract at the pantry.")]
	if s.transfer > 0: return ["",reason("assisting")]
	var free: int = sim.capacity() - sim.shelf_count()
	if not s.oven.is_empty() and s.oven.left <= 0 and (free >= B.BATCH or s.rescue):
		if s.rescue: return ["shelf",t("İşçilik siparişini raftan teslim et.", "Hand off the contract at the shelf.")]
		return ["shelf",t("Pişen tepsiyi satış rafına koy.", "Move the baked tray to the display shelf.")]
	if second_tray(s):
		if not s.bench.is_empty():
			return ["oven",t("İkinci tepsiyi fırına ver.","Load your second tray into the oven.")]
		if sim.price("loaf") == 0:
			return ["bench",t("İkinci tepsi için tezgahta %d somun hazırla.","Make %d more loaves at the table for your second tray.") % B.BATCH]
	if not s.rescue:
		if s.phase == "prep" and s.cash < sim.opening_cost():
			return ["counter",t("Açılış için kasada %d gerekiyor.","You need %d in cash to open.") % sim.opening_cost()]
		if s.cashier and s.phase == "open" and not s.queue.is_empty():
			return ["",service_status(s)]
		if not s.queue.is_empty() and s.shelf[s.queue[0].recipe] > 0:
			if guide: return ["counter", t("Kasaya dokun ve ilk somununu sat.", "Tap checkout to sell your first loaf.")]
			return ["counter", t("Sıradaki sipariş", "Next order") + "   ·   " + quantity(s.queue[0].recipe,1)]
		if sim.order_pending():
			var due: String = sim.reason("deliver_order",s.order.id,s.day,s.order.stage)
			if due == "": return ["counter",t("Mahalle teslimatı hazır. Kasaya dokun.","Neighborhood delivery ready. Tap checkout.")]
			if due == "order_missing": return ["shelf",t("Mahalle işi için üretim planına bak.","Check the production plan for the neighborhood order.")]
			if s.phase == "prep" and sim.reason("open").begins_with("order_"): return ["counter",reason(sim.reason("open"))]
		if s.phase == "prep" and sim.reason("open") == "":
			if free >= B.BATCH and s.bench.is_empty() and s.oven.is_empty():
				for product in sim.expected_orders():
					if s.shelf[product] == 0:
						return ["bench" if sim.price(product) == 0 else "store", t("Açılış için hazırla  ·  ","Prepare before opening  ·  ") + name_of(product)]
			return ["counter",t("Kasadan dükkânı aç.", "Open the bakery at checkout.")]
	if not s.oven.is_empty() and s.oven.left <= 0:
		if s.phase == "prep":
			return ["counter", t("Raf dolu. Kasayı kontrol et.", "Shelf full. Check the till.")]
		return ["",reason("shelf_full")]
	if not s.oven.is_empty():
		return ["", t("Fırında pişiyor", "Baking") + "   ·   " + seconds(s.oven.left)]
	if not s.bench.is_empty():
		return ["oven", t("Hazır tepsiyi fırına ver.", "Put the prepared tray in the oven.")]
	if sim.bulk_pending() and not s.rescue and free >= B.BATCH and s.queue.is_empty():
		if sim.price("pogaca") == 0:
			return ["bench", t("Kafe için tezgâhta 6 poğaça hazırla.", "Prepare 6 pastries for the café.")]
		if s.cash >= sim.price("pogaca"):
			return ["store", t("Depodan poğaça malzemelerini tamamla.", "Restock pastry ingredients at the pantry.")]
	if s.rescue:
		return ["bench",t("Müşterinin malzemesiyle somun hazırla.", "Use the customer's ingredients for a tray.")]
	if guide:
		if s.tutorial == 0:
			return ["bench",t("İlk tepsini hazırlamak için hamur tezgâhına dokun.", "Tap the dough table to prepare your first tray.")]
		return ["bench",t("Tezgâhta %d somun hazırla.", "Prepare %d loaves at the table.") % B.BATCH]
	if last != "":
		return ["", last]
	var wanted := preferred_recipe(s)
	if s.phase == "prep" and sim.bulk_pending() and s.menu.pogaca:
		return ["counter",t("Açılış için kafe siparişini kontrol et.", "Check the café order before opening.")]
	if s.phase == "prep" and (s.shelf.simit+s.shelf.loaf>0 or (s.pastry_unlocked and s.shelf.pogaca>0)):
		return ["", t("Kasayı ve siparişleri kontrol et.", "Check the till and your orders.")]
	if s.phase == "open" and s.queue.is_empty() and s.shelf[wanted] > 0:
		if not s.unlocked and s.sold.loaf > 0: return ["", progress(s)]
		return ["", reason("no_customer")]
	if sim.price(wanted) > 0:
		return ["store", t("Depodan malzemeleri tamamla.", "Restock ingredients at the pantry.")]
	return ["bench", t("Yeni bir tepsi hazırla.", "Prepare another tray.")]
