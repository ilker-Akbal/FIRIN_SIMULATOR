extends "res://tests/rendered.gd"
## Focused input and layout checks. The simulation clock is controlled separately.
func speed_layout():
	var control: Rect2 = h.speed_btn.get_global_rect()
	expect(h.speed_btn.visible and h.area.encloses(control) and control.size.x>=h.hit and control.size.y>=h.hit,"speed touch target")
	for other in [h.pause_btn,h.wallet,h.day_chip]:
		expect(h.area.encloses(other.get_global_rect()) and not other.get_global_rect().intersects(control),"top bar spacing")
	expect(not h.wallet.get_global_rect().intersects(h.day_chip.get_global_rect()),"wallet and day")

func toggle(target: int):
	var before: Dictionary = sim.snapshot()
	click(h.speed_btn.get_global_rect().get_center())
	await settle(2)
	expect(sim.speed==target and h.speed_btn.text==str(target)+"×" and h.modal=="" and sim.s==before,"inert speed change")
	speed_layout()

func day_two(res: Vector2i,lang: String):
	root.size = res
	await settle()
	game.w.lang = lang
	# Exercise the mobile touch size at the narrow and wide aspect ratios.
	h.hit = 64 if res.x==1280 else 84
	h.speed_btn.custom_minimum_size = Vector2.ONE*h.hit
	h.pause_btn.custom_minimum_size = Vector2.ONE*h.hit
	var initial = Game.Sim.new()
	initial.s.day = 2
	initial.s.sold.loaf = 12
	initial.s.tutorial = 5
	initial.s.cash = 123456
	initial.s.shelf.loaf = 6
	expect(sim.restore(initial.snapshot()),"second day")
	game.sync(0)
	await settle()
	speed_layout()
	expect(h.speed_btn.text=="1×","load at 1x")
	await toggle(2)
	click(h.pause_btn.get_global_rect().get_center())
	await settle()
	await press("help")
	var scroll: ScrollContainer = h.body.get_parent()
	expect(h.modal=="help" and h.body.size.y<=scroll.size.y+1 and h.area.encloses(scroll.get_global_rect()),"help fits at "+str(res)+" "+lang+" "+str(h.body.size.y)+" / "+str(scroll.size.y))
	var help_line: String = game.w.t("Sayaçlar oyun süresini gösterir.","Timers show in-game time.")
	var found := false
	for label in h.body.find_children("*","Label",true,false):
		if "2×" in label.text and help_line in label.text: found=true
	expect(found and sim.speed==2 and game.pause.manual and game.pause.panel,"localized help and speed")
	if res.x==1024: await shot("060-help-"+lang)
	await escape()
	await press("resume")
	expect(sim.speed==2 and not game.pause.active(),"pause and return")
	await station("counter")
	expect(sim.speed==2 and game.pause.panel,"card holds speed")
	await press("open")
	expect(sim.s.phase=="open" and sim.speed==2 and sim.s.left==240 and "4:00" in h.phase.text,"opening keeps speed and clock")
	await toggle(1)
	await toggle(2)
	await step(240)
	expect(sim.s.phase=="report" and sim.speed==1 and not h.speed_btn.visible,"closing reset")
	await press("next")
	expect(sim.s.day==3 and sim.speed==1 and h.speed_btn.visible,"new day reset")
	print("Checked prep, help, shift and reset ",res," ",lang)

func run():
	game = Game.new()
	game.testing = true
	root.add_child(game)
	h = game.hud
	sim = game.sim
	await settle()
	sim.toggle_speed()
	expect(sim.speed==1 and not h.speed_btn.visible,"no speed in first tutorial")
	await do_job("bench","prepare")
	await do_job("oven","bake")
	await step(24)
	await do_job("shelf","shelve")
	expect(sim.s.phase=="open" and not h.speed_btn.visible and sim.speed==1,"first shift")
	for size in [Vector2i(1280,720),Vector2i(1024,768),Vector2i(1600,720)]:
		for lang in ["tr","en"]:
			await day_two(size,lang)
	expect(not game.save_error,"separate test save")
	print("Speed UI failures ",errors)
	quit(int(errors>0))
