extends "res://tests/flow_070.gd"
## One live shop, isolated integration save and controlled time between inputs.
const Looks = preload("res://scripts/looks.gd")

func display_state(large: bool) -> Dictionary:
	var f = fixture(large)
	f.s.look_seen = true
	f.s.oven_upgraded = large
	f.s.shelf = {"loaf":6,"simit":3,"pogaca":3}
	f.s.bench = {"recipe":"pogaca","left":0.0,"rescue":false}
	f.s.oven = {"recipe":"loaf","left":0.0,"rescue":false}
	return f.snapshot()

func fit():
	expect(h.modal=="looks" and game.pause.manual and game.pause.panel,"paused detail")
	var bg: Rect2 = h.body.get_parent().get_global_rect()
	expect(h.area.encloses(bg) and bg.position.y>h.area.size.y*0.55,"preview stays below windows "+str(bg))
	for control in h.body.find_children("*","Control",true,false):
		expect(bg.encloses(control.get_global_rect()),"within preview "+control.name)
	for b in h.buttons.values():
		expect(b.size.y>=h.hit-1 and b.size.x>=h.hit-1,"touch area "+b.text)
		for other in h.buttons.values():
			if other!=b and other.get_global_rect().intersects(b.get_global_rect()):
				expect(false,"button overlap "+b.text)
	expect(h.buttons.apply_look.disabled==(sim.reason("use_look" if h.look_preview in sim.s.owned_looks else "buy_look",h.look_preview)!=""),"action availability")

func access():
	initial = Game.Sim.new().snapshot()
	await reset_day()
	await escape()
	expect(not h.buttons.has("looks"),"first day unchanged")
	await press("resume")
	var f = fixture()
	f.s.shelf.loaf = 1
	f.act("open")
	var legacy = f.snapshot()
	for key in ["owned_looks","look","look_seen"]: legacy.erase(key)
	expect(sim.restore(legacy,6),"old shift")
	game.sync(0)
	await settle()
	await escape()
	expect(not sim.s.look_seen and h.buttons.looks.disabled and "Hazırlıkta" in h.buttons.looks.text,"old open shift: no notice, disabled")
	await press("resume")
	await step(sim.s.left)
	await press("next")
	expect(sim.s.look_seen and "Dükkânına" in h.goal_text.text and not game.pause.active(),"intro on next prep")
	game.sync(6.5)
	game.store.load_game(sim)
	game.sync(0)
	expect(sim.s.look_seen and not "Dükkânına" in h.goal_text.text,"notice saved once")
	print("PASS access and one-time notice on migrated shift")

func comparison(large: bool):
	initial = display_state(large)
	initial.owned_looks = Looks.CATALOG.keys()
	await reset_day()
	var shop = game.bakery
	var original = shop.decoration.mesh.surface_get_arrays(0)
	var camera_pose: Transform3D = game.camera.global_transform
	var meshes := {}
	for node in shop.find_children("*","MeshInstance3D",true,false) + game.people.find_children("*","MeshInstance3D",true,false):
		if node!=shop.decoration: meshes[node] = node.mesh
	for id in Looks.CATALOG:
		if id!=Looks.DEFAULT:
			await escape()
			await press("looks")
			await press(id)
			expect(h.buttons.apply_look.text=="Kullan","free")
			await press("apply_look")
			await press("close")
			await press("resume")
		expect(shop.displayed_look==id and sim.s.look==id and sim.s.cash==initial.cash and sim.s.daily.investment==0,"committed "+id)
		expect(shop.oven_trim.visible==large and shop.get_node("Extension").visible==large,"upgrades unchanged")
		var variant = shop.decoration.mesh.surface_get_arrays(0)
		for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_INDEX,Mesh.ARRAY_NORMAL]:
			expect(original[k]==variant[k],"trim geometry unchanged")
		expect((original[Mesh.ARRAY_COLOR]==variant[Mesh.ARRAY_COLOR])==(id==Looks.DEFAULT),"only trim paint changed")
		for node in meshes:
			if node.mesh!=meshes[node]: expect(false,"replaced mesh "+node.name)
		expect(game.camera.global_transform==camera_pose,"camera fixed")
		await shot("090-"+("" if large else "standard-")+id)
	print("PASS same camera and stock, unchanged equipment and character meshes, upgraded=",large)

func preview():
	initial = display_state(true)
	initial.bench = {}
	var f = Game.Sim.new()
	f.restore(initial)
	f.s.stock = {"flour":1,"yeast":1,"sesame":0,"butter":1}
	f.act("prepare","pogaca")
	f.step(4)
	initial = f.snapshot()
	await reset_day()
	await tap(h.speed_btn)
	await escape()
	verify_card("pause")
	var active: float = game.active_seconds
	game.realtime_test = true
	var job: Dictionary = sim.s.job
	await press("looks")
	expect(h.buttons.apply_look.disabled and has_text("Sahipsin"),"current free look")
	await press("sage")
	fit()
	expect(has_text("Alım sonrası kasa 60") and "240" in h.buttons.apply_look.text,"purchase terms")
	await shot("090-purchase")
	expect(game.bakery.displayed_look=="sage" and sim.s==initial,"only preview")
	game.save_game()
	var loaded = Game.Sim.new()
	game.store.load_game(loaded)
	expect(loaded.s==initial and loaded.speed==1,"save excludes preview")
	await escape()
	expect(h.modal=="pause" and game.bakery.displayed_look=="sunshine" and h.look_preview=="","back cancels preview")
	await press("looks")
	await press("sage")
	await press("apply_look")
	expect(sim.s.look=="sage" and h.buttons.apply_look.disabled and sim.s.cash==60 and sim.s.daily.investment==240,"bought once")
	await press("blue_tile")
	expect(h.buttons.apply_look.disabled and has_text("Eksik tutar 180"),"second preview with low cash")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.store.load_game(loaded)
	expect(loaded.s==sim.s and loaded.s.look=="sage" and game.bakery.displayed_look=="blue_tile","background saves only purchase")
	await press("close")
	expect(game.pause.background and game.pause.manual and not game.pause.panel and h.modal=="pause" and game.bakery.displayed_look=="sage","close restores latest, preserves pause owners")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await settle()
	expect(game.pause.manual and game.active_seconds==active and sim.s.job==initial.job and is_same(job,sim.s.job) and sim.speed==2,"manual pause survives resume, no frame leaked")
	game.realtime_test = false
	await press("resume")
	await station("bench")
	expect(h.buttons.done.text=="Oyuna dön" and not game.pause.manual,"normal station after preview")
	await press("done")
	game.realtime_test = true
	game._process(0.25)
	game.realtime_test = false
	expect(is_equal_approx(sim.s.job.left,initial.job.left-0.5),"same production resumes at 2x")
	print("PASS preview, save, back, purchase, another preview, background and manual pause, 2x production")

func narrow():
	root.size = Vector2i(1024,768)
	await settle(8)
	h.hit = 108
	initial = display_state(false)
	initial.cash = 239
	await reset_day()
	await escape()
	verify_card("pause")
	await press("looks")
	await press("blue_tile")
	fit()
	expect(h.buttons.apply_look.disabled and has_text("Eksik tutar 1"),"239 TR")
	await shot("090-narrow-tr")
	await press("close")
	await press("lang")
	await press("looks")
	await press("blue_tile")
	fit()
	expect(has_text("Short by 1") and h.buttons.apply_look.disabled,"239 EN")
	await shot("090-narrow-en")
	await press("close")
	await press("resume")
	expect(sim.s==initial and game.bakery.displayed_look=="sunshine","preview only")
	print("PASS TR/EN 1024x768, 108 logical px buttons, insufficient funds")

func run():
	game = Game.new()
	game.testing = true
	root.add_child(game)
	h = game.hud
	sim = game.sim
	await settle()
	await comparison(true)
	await comparison(false)
	await access()
	await preview()
	await narrow()
	expect(not game.save_error,"all saves isolated")
	print("SHOP LOOK UI: ","PASS" if errors==0 else "FAIL")
	quit(int(errors>0))
