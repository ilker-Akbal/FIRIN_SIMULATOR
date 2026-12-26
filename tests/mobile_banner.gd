extends "res://tests/monetization.gd"
## Simulate a tall reserved strip in canvas coordinates without an SDK.
class CompactBanner extends "res://scripts/commerce.gd":
	func reserve() -> float:
		var slot := super.reserve()
		return 145.0 if slot > 0 and game.hud.modal == "" else slot

func check_screen(label: String):
	var play: Rect2 = h.area
	play.size.y -= game.floor_slot
	var controls: Array = [h.menu_btn,h.speed_btn,h.pause_btn,h.wallet,h.goal,h.day_chip,h.order] + h.shortcuts.values()
	var clipped := []
	var covered := []
	for control in controls:
		if control.visible and not play.grow(1).encloses(control.get_global_rect()):
			clipped.append(control.name)
	for station in h.pins:
		var pin: Control = h.pins[station].pin
		if not pin.visible: continue
		if not play.grow(1).encloses(pin.get_global_rect()): clipped.append(station)
		for control in controls:
			if control.visible and control.get_global_rect().intersects(pin.get_global_rect()):
				covered.append(station+" / "+str(control.name))
	check(game.floor_slot==145 and clipped.is_empty(),label+" outside playable area "+str(clipped))
	check(covered.is_empty(),label+" overlapping pins "+str(covered))
	h.blocked_until = 0
	h.tap_world(Vector2(h.area.get_center().x,play.end.y+1))
	check(h.modal=="",label+" ad strip cannot select a station")

func run():
	c = CompactBanner.new()
	game.commerce = c
	game.testing = true
	game.test_provider = provider
	root.add_child(game)
	await frames()
	game.set_process(false)
	game.pause.unfocused = false
	await setup(shift())
	await send({"type":"ready","environment":"mock"})
	await send({"type":"ads","allowed":true,"privacy":true})
	for lang in ["tr","en"]:
		game.w.lang = lang
		for width in [960,1280,1560,1600]:
			root.size = Vector2i(width,720)
			await frames()
			h.area = Rect2(30,12,width-60,660)
			h.hit = 108
			c._banner()
			for speed in [1,2]:
				sim.speed = speed
				for i in 3: game.sync(0)
				check_screen("%s %d %dx" % [lang,width,speed])
	await send({"type":"banner_state","status":"failed","code":3})
	game.sync(0)
	check(game.floor_slot==0 and c.placement.is_empty(),"load failure releases the entire strip")
	game.queue_free()
	await frames()
	print("Gameplay banner layout: ",checks," checks, ",failures," failures")
	quit(int(failures>0))
