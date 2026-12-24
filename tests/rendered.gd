extends SceneTree
## Rendered mouse and layout test. Uses an isolated per-run save.
const Game = preload("res://scripts/main.gd")
const OUT := "res://artifacts/screens/"
var game
var h
var sim
var errors := 0
var checks := 0

func _initialize():
	call_deferred("run")

func expect(value, info: String):
	checks += 1
	if not value:
		push_error("FAILED " + info)
		errors += 1

func settle(frames := 5):
	for i in frames: await process_frame

func shot(name: String):
	await settle()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	expect(image.save_png(OUT+name+".png")==OK, name)
	print("Rendered ",name," ",image.get_size())

func click(at: Vector2):
	for down in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.position = at
		mouse.global_position = at
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = down
		mouse.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(mouse,true)

func station(id: String):
	h.blocked_until = 0
	click(h.pins[id].pin.get_global_rect().get_center())
	await settle()
	expect(h.modal == id, "station "+id+" actual="+h.modal)

func press(id: String):
	if not h.buttons.has(id):
		expect(false, "missing button "+id+" in "+h.modal)
		return
	var btn: Button = h.buttons[id]
	expect(h.area.encloses(btn.get_global_rect()) and btn.size.y>=h.hit-1 and not btn.disabled, "usable button "+id+" "+str(btn.get_global_rect()))
	click(btn.get_global_rect().get_center())
	await settle(3)

func step(t: float):
	sim.step(t)
	game.sync(t)
	await settle(2)

func do_job(id: String,action: String):
	await station(id)
	await press(action)
	expect(h.modal == "", "closed "+action)
	while not sim.s.job.is_empty(): await step(sim.s.job.left)

func escape():
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	root.push_input(key,true)
	key.pressed = false
	root.push_input(key,true)
	await settle(3)

func layouts():
	for resolution in [Vector2i(1600,720),Vector2i(1024,768),Vector2i(1280,720)]:
		root.size = resolution
		await settle(8)
		expect(root.size==resolution,"window dimensions")
		if resolution.x != 1280: await shot("oran-%d"%resolution.x)
		for station_id in ["store","shelf","oven","counter","bench"]:
			await station(station_id)
			for btn in h.buttons.values():
				expect(h.area.encloses(btn.get_global_rect()),"visible "+station_id+" "+str(btn.get_global_rect()))
			if station_id=="bench":
				if resolution.x != 1280: await shot("kart-%d"%resolution.x)
				expect(not h.buttons.prepare.disabled,"can prepare")
			await escape()
			expect(h.modal=="","escape dismiss")
		expect(sim.s.stock.flour==2 and sim.s.cash==100,"no spend on tap")
		await escape()
		expect(game.pause.manual,"manual pause")
		await press("help")
		expect(game.pause.panel and game.pause.manual,"pause and help")
		game.pause.background = true
		await escape()
		expect(h.modal=="pause" and not game.pause.panel and game.pause.manual and game.pause.background,"owners survive panel closure")
		await press("lang")
		expect(game.w.lang=="en","English setting")
		await press("lang")
		await press("resume")
		expect(game.pause.active() and game.pause.background,"background still paused")
		game.pause.background = false
		expect(not game.pause.active(),"resume")

func reload_state():
	game.save_game()
	var reader = Game.Saver.new()
	reader.path = game.store.path
	var other = Game.Sim.new()
	reader.load_game(other)
	expect(other.snapshot()==sim.snapshot(),"disk reload day "+str(sim.s.day))
	expect(sim.restore(other.snapshot()),"continue from saved game")

func progression():
	for tray in 2:
		await do_job("store","buy")
		await do_job("bench","prepare")
		await do_job("oven","bake")
		await step(25)
		await do_job("shelf","shelve")
	await do_job("counter","open")
	for i in 12:
		if sim.s.queue.is_empty(): await step(sim.s.arrival + 0.1)
		expect(not sim.s.unlocked,"simit still locked")
		await do_job("counter","sell")
	expect(sim.s.phase=="report" and sim.s.unlocked and sim.s.sold.loaf==24, "24th loaf unlocks simit")
	reload_state()
	await press("next")
	click(h.menu_btn.get_global_rect().get_center())
	await settle()
	await press("simit")
	await press("loaf")
	await press("done")
	expect(sim.s.menu.simit and not sim.s.menu.loaf,"simit only")
	await do_job("store","buy")
	await do_job("bench","prepare")
	await do_job("oven","bake")
	await step(31)
	await do_job("shelf","shelve")
	await do_job("counter","open")
	await step(3)
	await shot("simit")
	for i in 6:
		if sim.s.queue.is_empty(): await step(sim.s.arrival + 0.1)
		await do_job("counter","sell")
	await step(240)
	expect(sim.s.phase=="report" and sim.s.sold.simit==6,"six simit")
	await press("next")
	var before: int = sim.s.cash
	await station("shelf")
	await press("upgrade_info")
	await press("upgrade")
	await step(6)
	expect(sim.s.upgraded and sim.capacity()==18 and before-sim.s.cash==160,"upgrade")
	reload_state()
	await step(2)
	await shot("yeni-raf")
	expect(sim.s.upgraded and sim.s.day==4 and sim.s.unlocked,"continue day four")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	game = Game.new()
	game.testing = true
	root.add_child(game)
	h = game.hud
	sim = game.sim
	await settle(12)
	print("Adapter ", RenderingServer.get_video_adapter_name(), " renderer ", RenderingServer.get_current_rendering_method())
	await shot("01-baslangic")
	await layouts()
	await station("bench")
	await shot("02-uretim")
	await press("prepare")
	if not sim.s.job.is_empty():
		await step(6)
		reload_state()
		await shot("hamur")
		await step(10)
		await do_job("oven","bake")
		await step(11)
		await shot("firin")
		await step(14)
		await do_job("shelf","shelve")
		await step(2)
		await shot("ilk-musteri")
		await do_job("counter","sell")
		expect(sim.s.cash == 107 and sim.s.shelf.loaf == 5,"first sale")
		await do_job("bench","prepare")
		await do_job("oven","bake")
		await step(25)
		await do_job("shelf","shelve")
		for i in 11:
			if sim.s.queue.is_empty(): await step(sim.s.arrival + 0.1)
			await do_job("counter","sell")
		expect(sim.s.phase=="report" and sim.s.cash==172,"day report")
		await shot("03-rapor")
		await escape()
		expect(h.modal=="" and game.pause.report and game.pause.active(),"report remains paused")
		click(h.menu_btn.get_global_rect().get_center())
		await settle()
		expect(h.modal=="report" and sim.s.cash==172,"reopen without double expense")
		await press("details")
		await shot("maliyet")
		await press("next")
		expect(sim.s.day==2,"next day")
		if errors==0: await progression()
	for ext in ["",".bak",".tmp",".writing"]:
		var f: String = game.store.path+ext
		if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("RENDERED ",checks-errors,"/",checks)
	quit(1 if errors>0 else 0)
