extends "res://tests/rc3_live.gd"
## Deterministic provider tests. No SDK, live purchases, or real player save.

func prep() -> Dictionary:
	var d := Sim.new().snapshot()
	d.day = 20
	d.sold = {"loaf":80,"simit":60,"pogaca":60}
	d.menu = {"loaf":true,"simit":true,"pogaca":true}
	d.unlocked = true
	d.pastry_unlocked = true
	d.busy_unlocked = true
	d.profile = "balanced"
	d.bulk = Sim.offer(d.day)
	d.upgraded = true
	d.cash = 130
	d.hire_cashier = true
	d.hire_assistant = true
	d.shelf.loaf = 6
	d.reward_offer = {"day":19,"amount":18,"id":"previous-day-offer"}
	return d

func disk() -> Dictionary:
	var save = Main.Saver.new()
	save.path = game.store.path
	var fresh = Sim.new()
	save.load_game(fresh)
	check(save.status=="" and fresh.speed==1,"disk round trip at 1x")
	return fresh.snapshot()

func setup(d: Dictionary):
	check(sim.restore(d),"restore fixture")
	game.pause.report = false
	h.hide_card()
	game.skip_step = false
	game.sync(0)
	await frames()

func migration():
	var old := shift()
	old.store_rights = {"apple_sandbox":["remove_banners","neighborhood_orders"]}
	for field in ["speed_left","coin_receipts","free_shift","ad_days"]: old.erase(field)
	check(sim.restore(old,11),"v11 shift in progress")
	check(sim.s.speed_left==600 and sim.s.coin_receipts.is_empty() and sim.s.ad_days==0,"fresh allowance and cadence")
	for field in old: check(sim.s[field]==old[field],"keep "+field)
	for bad in [{"speed_left":601},{"speed_left":-1},{"ad_days":2},{"free_shift":{"cook":true}},
			{"coin_receipts":{"bad":"coins_150"}},{"store_rights":{"play":["coins_500"]}}]:
		var copy := prep()
		copy.merge(bad,true)
		check(not Sim.new().restore(copy),"reject "+str(bad))
	var clock = Sim.new()
	check(clock.restore(prep()),"setup timer")
	clock.toggle_speed()
	check(clock.scaled_time(599.75,true)==1199.5 and clock.speed==2,"real seconds at double speed")
	check(clock.scaled_time(0.75,true)==1 and clock.speed==1 and clock.s.speed_left==0,"expiry inside a frame")
	clock.toggle_speed()
	check(clock.speed==1,"zero allowance cannot toggle")

func boost():
	await setup(prep())
	h.speed_btn.pressed.emit()
	game._process(0.2)
	check(sim.speed==2 and is_equal_approx(sim.s.speed_left,599.8),"active 2x metered once")
	for key in ["manual","native","background","unfocused"]:
		game.pause.set(key,true)
		game._process(8)
		game.pause.set(key,false)
		check(is_equal_approx(sim.s.speed_left,599.8),"no charge "+key)
	h.speed_btn.pressed.emit()
	game._process(3)
	check(is_equal_approx(disk().speed_left,599.8) and sim.speed==1,"1x saved")
	sim.s.speed_left = 0.125
	h.speed_btn.pressed.emit()
	game._process(0.25)
	check(sim.speed==1 and disk().speed_left==0,"expire and save")
	h.speed_btn.pressed.emit()
	await frames()
	check(h.modal=="speed" and not game.pause.active() and provider.count("reward")==0,"explicit opt-in only")
	press("reward_speed")
	var first: String = c.attempt
	await send({"type":"closed","attempt":first})
	check(sim.speed==1 and sim.s.speed_left==0,"dismissed boost")
	press("reward_speed")
	var second: String = c.attempt
	await send({"type":"earned","attempt":first})
	check(sim.s.speed_left==0,"stale attempt")
	for i in 2: await send({"type":"earned","attempt":second})
	check(sim.s.speed_left==600 and disk().speed_left==600,"one durable 600s extension")
	await send({"type":"closed","attempt":second})
	check(h.modal=="" and sim.speed==2 and not game.pause.active(),"autoresume at 2x")
	h.speed_btn.pressed.emit()

func staff():
	await setup(prep())
	h.show_card("team")
	check(not h.buttons.has("reward_cashier") and not h.buttons.has("reward_assistant"),"no ad in staff roster")
	h.show_card("counter")
	check(not h.buttons.has("reward_shift") and h.buttons.has("open"),"no ad for zero payroll")
	for staff_on in [["cashier"],["assistant"],["cashier","assistant"]]:
		var d := prep()
		for role in staff_on: d[role] = true
		await setup(d)
		h.show_card("counter")
		var price: int = sim.opening_cost()
		check(h.buttons.open.text.contains(str(price)) and h.buttons.has("reward_shift"),"paired buttons")
		press("open")
		check(sim.s.phase=="open" and sim.s.cash==d.cash-price and sim.s.daily.wages==price,"normal paid start")
		await setup(d)
		h.show_card("counter")
		press("reward_shift")
		var token: String = c.attempt
		await send({"type":"status","action":"reward","attempt":token,"status":"no_fill"})
		check(sim.s.free_shift.is_empty() and sim.s.phase=="prep" and not game.pause.native and not h.buttons.open.disabled,"no fill keeps paid action")
		press("reward_shift")
		token = c.attempt
		await send({"type":"closed","attempt":token})
		check(sim.s.free_shift.is_empty() and sim.s.phase=="prep" and sim.s.cash==d.cash,"early close")
		press("reward_shift")
		check(provider.commands.back().kind=="shift","request bound to checkout")
		await send({"type":"earned","attempt":token})
		check(sim.s.phase=="prep","expired attempt ignored")
		token = c.attempt
		h.back()
		h.commit("open")
		h.visit("team")
		check(h.modal=="counter" and sim.s.phase=="prep" and h.buttons.open.disabled,"cannot change roster or double start")
		await send({"type":"overlay","active":true})
		await send({"type":"earned","attempt":token})
		await send({"type":"earned","attempt":token})
		var saved := disk()
		check(saved.free_shift.size()==staff_on.size() and saved.phase=="open" and saved.cash==d.cash,"durable one ad opening")
		for role in staff_on: check(saved[role] and saved.free_shift.has(role),"waived "+role)
		await send({"type":"closed","attempt":token})
		check(game.pause.native,"wait for native dismissal")
		await send({"type":"overlay","active":false})
		check(h.modal=="" and not game.pause.active() and sim.s.daily.wages==0 and sim.s.reward_offer==d.reward_offer,"no salary debit, separate daily reward")
		check(Sim.new().restore(sim.snapshot()),"valid zero payroll shift")
		sim.step(300)
		game.sync(0)
		check(h.modal=="report","closing")
		press("next")
		check(sim.s.free_shift.is_empty() and sim.opening_cost()==price,"normal wages next day")
	var day := prep()
	day.cashier = true
	day.assistant = true
	day.busy_day = true
	day.cash = 11
	await setup(day)
	h.show_card("counter")
	check(h.buttons.open.disabled and h.buttons.reward_shift.disabled,"promotion still required")
	sim.s.cash = 12
	sim.s.shelf.loaf = 0
	h.redraw_card()
	check(h.buttons.open.disabled and h.buttons.reward_shift.disabled,"no empty shelf bypass")
	sim.s.shelf.loaf = 6
	h.redraw_card()
	check(h.buttons.open.disabled and not h.buttons.reward_shift.disabled and h.buttons.reward_shift.text.contains("12"),"clear promotion-only price")
	press("reward_shift")
	var id: String = c.attempt
	await send({"type":"earned","attempt":id})
	await send({"type":"closed","attempt":id})
	check(sim.s.cash==0 and sim.s.daily.promotion==12 and sim.s.daily.wages==0 and sim.s.phase=="open","only promotion charged")
	check(not Sim.new().reward_available("shift"),"cannot bypass hiring")

func currency():
	await setup(prep())
	h.show_card("market")
	var prices := {"coins_150":"₺59,99","coins_500":"₺199,99","coins_1200":"₺399,99","remove_banners":"B","neighborhood_orders":"N"}
	await send({"type":"products","prices":prices})
	press("tab_coins")
	var profit: int = sim.profit()
	var cash: int = sim.s.cash
	for key in ["coins_150","coins_500","coins_1200","coins_150"]:
		check(h.buttons[key].text.contains(prices[key]),"display price "+key)
		press(key)
		check(c.activity=="buy" and provider.commands.back().product==key,"purchase request "+key)
		var receipt := {"type":"purchase","product":key,"token":"unique-"+str(cash),"quantity":1}
		var before_finish: int = provider.count("finish")
		await send(receipt)
		cash += Sim.COINS[key]
		check(sim.s.cash==cash and disk().cash==cash and c.activity=="","credit "+key)
		check(provider.count("finish")==before_finish+1,"ack after save")
		await send(receipt)
		check(sim.s.cash==cash and not c.owned(key) and sim.profit()==profit,"replay is harmless "+key)
	check(sim.s.coin_receipts.size()==4,"two purchases of the same SKU")
	check(not FileAccess.get_file_as_string(game.store.path).contains("unique-"),"no raw tokens saved")
	await send({"type":"rights","products":["coins_150"],"complete":false})
	check(not c.owned("coins_150") and sim.s.cash==cash,"restore cannot mint coins")
	var finished: int = provider.count("finish")
	var staging := ProjectSettings.globalize_path(game.store.path+".writing")
	check(DirAccess.make_dir_absolute(staging)==OK,"isolate a disk write failure")
	var retry := {"type":"purchase","product":"coins_500","token":"retry","quantity":2}
	await send(retry)
	check(sim.s.cash==cash and sim.s.coin_receipts.size()==4 and provider.count("finish")==finished,"save failure rolls back")
	check(DirAccess.remove_absolute(staging)==OK,"restore staging path")
	await send(retry)
	check(disk().cash==cash+1000 and provider.count("finish")==finished+1,"unfinished transaction replay")
	var backup: Dictionary = game.store._read(game.store.path+".bak")
	check(backup.sim.cash==cash+1000 and backup.sim.coin_receipts.size()==5,"backup includes receipt and balance")
	var broken := FileAccess.open(game.store.path,FileAccess.WRITE)
	broken.store_string("interrupted")
	broken.close()
	var recovered = Main.Saver.new()
	recovered.path = game.store.path
	recovered.load_game(sim)
	game.store = recovered
	check(recovered.status=="restored" and sim.s.cash==cash+1000,"recovery preserves credited balance")
	await send(retry)
	check(sim.s.cash==cash+1000 and disk().coin_receipts.size()==5,"recovery replay does not pay twice")
	for bad in [-1,0,1.5,1000,"1"]:
		await send({"type":"purchase","product":"coins_500","token":"bad","quantity":bad})
	check(sim.s.cash==cash+1000,"invalid quantities rejected")
	press("coins_150")
	await send({"type":"status","action":"buy","status":"pending"})
	check(sim.s.cash==cash+1000 and c.activity=="","pending has no credit")
	press("coins_500")
	await send({"type":"status","action":"buy","status":"cancelled"})
	check(sim.s.cash==cash+1000,"cancelled has no credit")

func cadence():
	await setup(prep())
	var shows: int = provider.count("day_show")
	var loads: int = provider.count("day_preload")
	for day in range(1,5):
		sim.s.shelf.loaf = 6
		sim.s.cash = 150
		check(sim.act("open"),"open "+str(day))
		sim.step(300)
		game.sync(0)
		await frames()
		check(sim.s.phase=="report" and sim.s.ad_days==(1 if day%2==1 else 2),"completed-day counter")
		h.redraw_card()
		check(provider.count("day_show")==shows+floori((day-1)/2.0),"no show on redraw")
		press("next")
		await frames()
		check(provider.count("day_show")==shows+floori(day/2.0) and not game.pause.active(),"nonblocking transition "+str(day))
		check(disk().ad_days==day%2,"counter persisted")
	check(provider.count("day_preload")==loads+2,"one load per opportunity")
	var state := prep()
	state.ad_days = 1
	state.store_rights = {"mock":["remove_banners"]}
	await setup(state)
	check(c.reserve()==0 and c.placement.is_empty(),"removal applies to gameplay")
	check(sim.act("open"),"subscriber shift")
	sim.step(300)
	game.sync(0)
	press("next")
	check(provider.count("day_show")==shows+2 and provider.count("day_preload")==loads+2,"removal includes interstitial")
	sim.s.shelf.loaf = 6
	check(sim.act("assistant_on"),"assistant on duty")
	h.show_card("counter")
	check(h.buttons.has("reward_shift") and not h.buttons.reward_shift.disabled,"optional ads remain")

func boundaries():
	var fixture := prep()
	fixture.ad_days = 1
	await setup(fixture)
	var shows: int = provider.count("day_show")
	check(sim.act("open"),"rewarded close fixture")
	sim.step(300)
	game.sync(0)
	check(sim.s.phase=="report" and sim.s.ad_days==2,"transition due")
	var snapshot: Dictionary = sim.snapshot()
	var before: int = sim.s.cash
	h.visit("market")
	press("tab_bonus")
	press("reward")
	var id: String = c.attempt
	await send({"type":"earned","attempt":id})
	await send({"type":"closed","attempt":id})
	h.back()
	check(h.modal=="report" and sim.s.cash==before+18 and sim.s.closing_cash==before,"fixed closing cash")
	press("next")
	check(provider.count("day_show")==shows and sim.s.ad_days==0,"no back-to-back after report reward")
	await send({"type":"ads","allowed":false})
	await setup(snapshot)
	check(c.placement.is_empty() and c.reserve()==0 and sim.s.ad_days==2,"no slot without consent")
	press("next")
	check(provider.count("day_show")==shows and disk().ad_days==0,"miss without consent is never retried")
	await send({"type":"ads","allowed":true})
	check(provider.count("day_show")==shows,"consent cannot launch a late interstitial")
	await setup(snapshot)
	check(sim.s.phase=="report" and provider.count("day_show")==shows,"no ad on existing report launch")
	press("next")
	h.commit("next")
	check(provider.count("day_show")==shows+1 and disk().day==snapshot.day+1,"double tap cannot repeat transition")
	await send({"type":"overlay","active":true})
	check(game.pause.native and c.placement.is_empty(),"fullscreen hides banner")
	await send({"type":"overlay","active":false})
	check(not game.pause.native and not c.placement.is_empty(),"gameplay resumes after fullscreen")
	var day := prep()
	day.cash = 0
	day.cashier = true
	day.speed_left = 0.0
	await setup(day)
	for lang in ["tr","en"]:
		game.w.lang = lang
		h.area = Rect2(32,16,888,642)
		h.hit = 108
		for page in ["speed","team","counter","pause"]:
			h.show_card(page)
			await frames(6)
			var sc: ScrollContainer = h.body.get_parent()
			var panel: Control = sc.get_parent().get_parent()
			check(h.area.grow(1).encloses(panel.get_global_rect()) and h.body.size.x<=sc.size.x+1,lang+" "+page+" narrow")
			h.hide_card()
	h.show_card("counter")
	var old: Button = h.buttons.reward_shift
	h.show_card("business")
	old.pressed.emit()
	check(c.activity=="","stale staff button cannot spend or open ad")
	h.show_card("counter")
	press("reward_shift")
	id = c.attempt
	game.store.blocked = true
	await send({"type":"earned","attempt":id})
	check(sim.s.phase=="prep" and sim.s.free_shift.is_empty(),"worker save failure")
	game.store.blocked = false
	await send({"type":"closed","attempt":id})
	press("reward_shift")
	id = c.attempt
	await send({"type":"earned","attempt":id})
	await send({"type":"closed","attempt":id})
	check(sim.s.cashier and sim.s.cash==0 and sim.opening_cost()==0,"cashier at zero balance")
	check(sim.s.phase=="open" and sim.s.daily.wages==0,"opens without salary reserve")
	h.speed_btn.pressed.emit()
	press("reward_speed")
	id = c.attempt
	game.store.blocked = true
	await send({"type":"earned","attempt":id})
	check(sim.s.speed_left==0 and sim.speed==1,"speed save failure")
	game.store.blocked = false
	await send({"type":"closed","attempt":id})
	press("continue_1x")
	game.save_game()
	check(h.modal=="" and sim.speed==1 and not game.pause.active(),"always continue at 1x")

func run():
	game.testing = true
	game.test_provider = provider
	root.add_child(game)
	await frames()
	game.set_process(false)
	game.realtime_test = true
	game.pause.unfocused = false
	check(provider.count("consent")==0 and provider.count("banner")==0,"day 1 stays ad free")
	migration()
	await setup(prep())
	await send({"type":"ready","environment":"mock"})
	check(provider.count("consent")==1 and c.reserve()==0,"consent first")
	await send({"type":"ads","allowed":true,"privacy":true})
	game.sync(0)
	check(c.reserve()>0 and not c.placement.is_empty() and h.goal.get_rect().end.y < h.area.end.y-c.reserve(),"game banner and separated goal")
	h.show_card("bench")
	check(c.placement.is_empty() and c.reserve()==0 and not game.pause.active(),"hide on station")
	h.hide_card()
	await frames()
	check(not c.placement.is_empty(),"resume gameplay banner")
	await boost()
	await staff()
	await currency()
	await cadence()
	await boundaries()
	check(not game.save_error,"save intact")
	game.queue_free()
	await frames()
	print("Monetization: ",checks," checks, ",failures," failures")
	quit(int(failures>0))
