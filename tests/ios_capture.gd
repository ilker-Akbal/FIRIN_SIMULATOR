extends Node
## Imported only by the separate, isolated simulator UI run. No fake prices or ad events.
var game

func _ready():
	call_deferred("run")

func capture(name: String):
	for i in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var shot := get_viewport().get_texture().get_image()
	if shot.save_png("user://ios-"+name+".png") != OK: push_error("Screenshot "+name)

func run():
	game = get_tree().current_scene
	if not is_instance_valid(game): return
	game.testing = true
	game.sounds.enabled = false
	var h = game.hud
	var sim = game.sim
	# Stock and progress are generated using the released game commands.
	sim.restore(game.Sim.new().snapshot())
	for item in ["loaf","loaf","simit","simit","loaf","simit","simit","loaf","simit","simit","pogaca","pogaca","pogaca","loaf"]:
		var s: Dictionary = sim.s
		if s.day == 4: act("upgrade")
		if s.day == 9: act("upgrade_oven")
		if s.day >= 6 and s.day <= 12: act("cashier")
		if not s.menu[item]: act("toggle",item)
		for key in ["loaf","simit","pogaca"]:
			if key != item and s.menu[key]: act("toggle",key)
		for i in range(0,sim.demand(),6): cook(item)
		if s.day > 1: act("open")
		if s.cashier: sim.step(s.left)
		else:
			for i in sim.demand():
				if not s.oven.is_empty() and sim.shelf_count()+6<=sim.capacity(): act("shelve")
				if s.queue.is_empty(): sim.step(s.arrival)
				act("sell")
		act("next")
	act("toggle","simit")
	act("toggle","pogaca")
	cook("loaf")
	cook("simit")
	cook("pogaca")
	game.sync(0)
	for lang in ["tr","en"]:
		game.w.lang = lang
		h.hide_card()
		game.sync(0)
		await capture(lang+"-bakery")
		h.show_card("menu")
		await capture(lang+"-menu")
		h.show_card("pause")
		h.visit("market")
		await get_tree().create_timer(2.0).timeout
		await capture(lang+"-store")
		h.body.get_parent().scroll_vertical = int(h.body.size.y*0.4)
		await capture(lang+"-banners")
		h.visit("district","S")
		await capture(lang+"-school")
		h.visit("task","S1")
		await capture(lang+"-order")
	var marker := FileAccess.open("user://ios-done.txt",FileAccess.WRITE)
	marker.store_string("QA complete")
	marker.close()

func act(action: String,recipe: String="loaf"):
	var sim = game.sim
	if not sim.act(action,recipe):
		push_error("QA "+action+" "+sim.reason(action,recipe))
		return
	while not sim.s.job.is_empty() and sim.s.phase != "report": sim.step(sim.s.job.left)

func cook(item: String):
	var sim = game.sim
	if sim.price(item): act("buy",item)
	act("prepare",item)
	act("bake")
	sim.step(sim.s.oven.left)
	if sim.shelf_count()+6<=sim.capacity(): act("shelve")
