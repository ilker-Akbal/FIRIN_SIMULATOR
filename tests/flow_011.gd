extends "res://tests/rendered.gd"
## Isolated visual fixtures for changed controls. The real-time runs are separate.

func labels(node: Node) -> Array:
	var result := []
	if node is Label:
		result.append(node.text)
	for child in node.get_children():
		result.append_array(labels(child))
	return result

func set_state(fixture: Dictionary):
	if h.modal != "": h.hide_card()
	game.pause.report = false
	expect(sim.restore(fixture), "fixture validates")
	game.sync(0)
	await settle()

func check_card(name: String):
	var rect: Rect2 = h.body.get_parent().get_global_rect()
	expect(h.area.encloses(rect), name+" in safe area")
	expect(h.body.size.y <= rect.size.y + 1, name+" no scroll needed")
	for b in h.buttons.values():
		expect(h.area.encloses(b.get_global_rect()) and b.size.y>=h.hit-1, name+" button safe")

func row(title: String, value: String) -> bool:
	var all := labels(h.body)
	var i := all.find(title)
	return i>=0 and i+1<all.size() and all[i+1]==value

func open_at(point: Vector2, id: String):
	h.blocked_until = 0
	click(point)
	await settle(3)
	expect(h.modal==id, "tap "+str(point)+" opens "+id+" got "+h.modal)
	await escape()

func first_sale(fresh: Dictionary, capture: bool):
	var s := fresh.duplicate(true)
	s.shelf.loaf=6
	s.stock.flour=1
	s.stock.yeast=1
	s.tutorial=4
	s.phase="open"
	s.player="shelf"
	s.arrived=1
	s.arrival=10
	s.queue=[{"recipe":"loaf","id":1,"left":45.0}]
	await set_state(s)
	var till: Rect2 = h.pins.counter.pin.get_rect()
	var arrow_box: Rect2 = h.arrow.get_rect()
	var bubble: Rect2 = h.order.get_rect()
	var front: Vector2 = game.camera.unproject_position(game.people.customer_position(1))
	var register: Vector2 = game.camera.unproject_position(game.bakery.to_global(Game.Bakery.REGISTER+Vector3(0,0.58,-0.17)))
	print("viewport=",root.size," register=",register," arrow tip=",arrow_box.get_center()+Vector2(0,20)," label=",till," order=",bubble)
	expect(h.target=="counter" and h.arrow.visible and h.pins.counter.label.text=="Kasa","only checkout highlighted")
	expect((arrow_box.get_center()+Vector2(0,20)).distance_to(register)<1.0,"arrow bound to model")
	expect(h.order.visible and absf(bubble.get_center().x-front.x)<1 and absf(bubble.position.y-front.y-7)<1,"bubble tracks guest")
	expect(not till.intersects(bubble) and not arrow_box.intersects(till) and not arrow_box.intersects(bubble) and not h.goal.get_rect().intersects(bubble),"separate widgets")
	expect(h.area.encloses(bubble),"bubble safe")
	if capture: await shot("011-checkout")
	await open_at(arrow_box.get_center(),"counter")
	await open_at(register,"counter")
	await open_at(bubble.get_center(),"counter")
	await open_at(game.camera.unproject_position(Vector3(1.10,1.04,3.17)),"counter")
	await open_at(game.camera.unproject_position(Vector3(0.10,0.92,3.17)),"shelf")
	await station("counter")
	check_card("sale")
	expect("1 somun" in labels(h.body) and row("Rafta","6") and h.buttons.sell.text.contains("+7"),"compact order, price and stock")
	if capture: await shot("011-sale")
	var pos: Vector2 = h.buttons.sell.get_global_rect().get_center()
	click(pos)
	click(pos)
	expect(h.modal=="" and not sim.act("sell"),"one sale reserved")
	await step(4.0)
	expect(sim.s.sold.loaf==1 and sim.s.cash==107 and sim.s.shelf.loaf==5,"one sale settled")
	expect(not h.arrow.visible and h.goal_text.text==game.w.progress(sim.s),"goal introduced after sale")
	sim.s.tutorial=0
	game.sync(0)
	expect(not h.arrow.visible and h.goal_text.text==game.w.progress(sim.s),"prior sales override obsolete guide")
	await station("bench")
	expect(game.w.progress(sim.s) in labels(h.body),"recipe screen progress")
	await escape()

func prep(fresh: Dictionary):
	var s := fresh.duplicate(true)
	s.day=3
	s.sold.loaf=24
	s.tutorial=5
	s.unlocked=true
	s.menu.simit=true
	s.shelf.loaf=6
	s.shelf.simit=6
	await set_state(s)
	for i in 2:
		await station("counter")
		check_card("menu forecast")
		expect("9 somun · 9 simit" in labels(h.body) and s==sim.s, "preview matches mixed and pure")
		await escape()
	s.menu.loaf=false
	await set_state(s)
	await station("counter")
	expect("18 simit" in labels(h.body) and not str(labels(h.body)).contains("somun"),"single product preview")
	await escape()

func reports(fresh: Dictionary, capture: bool):
	var s := fresh.duplicate(true)
	s.phase="open"
	s.arrived=12
	s.sold.loaf=12
	s.tutorial=5
	s.stock.flour=0
	s.stock.yeast=0
	s.daily.loaf=12
	s.daily.revenue=84
	s.daily.cost=36
	s.cash=184
	s.left=0.01
	await set_state(s)
	await step(0.02)
	await settle()
	check_card("closing")
	expect(row("Kasadaki para","172") and row("İşletme ödemesi","12") and row("Satış geliri","84") and row("Satılan ürün","12"),"day one reference")
	expect(game.w.progress(sim.s) in labels(h.body),"report progress")
	if capture: await shot("011-report")
	await escape()
	click(h.menu_btn.get_global_rect().get_center())
	await settle()
	expect(sim.s.cash==172 and row("İşletme ödemesi","12"),"reopening keeps balance")
	await press("details")
	expect(row("Satılan ürün maliyeti","36") and row("Faaliyet kârı","36"),"costs and profit")
	if capture:
		s=fresh.duplicate(true)
		s.phase="open"
		s.cash=5
		s.left=0.01
		await set_state(s)
		await step(0.02)
		await settle()
		expect(row("İşletme ödemesi","5") and row("Kasadaki para","0"),"paid only five")
		await shot("011-low-cash")
		await press("details")
		expect(row("Hesaplanan günlük gider","12") and row("Karşılanmayan (devretmez)","7"),"show unpaid")
		await shot("011-unpaid")
	await press("next")

func run():
	game=Game.new()
	game.testing=true
	root.add_child(game)
	h=game.hud
	sim=game.sim
	var fresh: Dictionary = sim.snapshot()
	for resolution in [Vector2i(1280,720),Vector2i(1600,720),Vector2i(1024,768)]:
		root.size=resolution
		await settle(8)
		var capture: bool = resolution.x==1280
		await set_state(fresh)
		await station("bench")
		check_card("first prep")
		expect(not str(labels(h.body)).contains("Simit") and not str(labels(h.body)).contains("fiyatı") and "2 tepsilik" in labels(h.body) and h.buttons.prepare.text=="6 somun hazırla","simple card")
		if capture: await shot("011-first")
		var pos: Vector2 = h.buttons.prepare.get_global_rect().get_center()
		click(pos)
		click(pos)
		expect(h.modal=="" and not sim.act("prepare") and sim.s.stock.flour==1 and sim.s.cash==100,"one prep")
		await first_sale(fresh,capture)
		await prep(fresh)
		await reports(fresh,capture)
	await set_state(fresh)
	await escape()
	await press("help")
	game.pause.background=true
	await escape()
	expect(game.pause.manual and not game.pause.panel and game.pause.background,"independent pause owners")
	await press("skip")
	await press("resume")
	expect(game.pause.active() and game.pause.background and sim.s.sold.loaf==0 and sim.s.stock==fresh.stock and sim.s.cash==100 and not sim.s.unlocked and not h.arrow.visible and not h.goal_text.text.contains("Simit"),"skip does not grant progress")
	game.pause.background=false
	expect(not game.pause.active(),"release final pause")
	for ext in ["",".bak",".tmp",".writing"]:
		var f: String = game.store.path+ext
		if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("UI 0.1.1 ",checks-errors,"/",checks)
	quit(1 if errors>0 else 0)
