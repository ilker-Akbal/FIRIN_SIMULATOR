extends SceneTree
## Real-time playthrough A. No time scaling, simulated deltas or state edits.
## Optional -- --capture writes game-only JPEG frames with a wall-clock manifest.
const Game = preload("res://scripts/main.gd")
const DIR := "res://artifacts/first-frames/"
var game
var h
var s: Dictionary
var started := 0
var clicks := 0
var panels := 0
var actions := 0
var frame_count := 0
var last_us := 0
var record_start := 0
var manifest: FileAccess

func _initialize():
	started=Time.get_ticks_usec()
	call_deferred("run")

func mark(label: String):
	print("wall=%.3fs active=%.3fs cash=%d shelf=%d panels=%d actions=%d taps=%d | %s" % [
		(Time.get_ticks_usec()-started)/1000000.0,game.active_seconds,s.cash,s.shelf.loaf,panels,actions,clicks,label])

func check(ok: bool, label: String):
	if not ok:
		mark("FAIL "+label)
		push_error(label)
		quit(1)

func capture():
	var now := Time.get_ticks_usec()
	if now-last_us < 39300: return
	if last_us:
		manifest.store_line("duration %.6f" % ((now-last_us)/1000000.0))
	else:
		record_start = now
	last_us=now
	var name := "%05d.jpg" % frame_count
	check(root.get_texture().get_image().save_jpg(DIR+name,0.94)==OK, "capture frame")
	manifest.store_line("file '"+name+"'")
	frame_count+=1

func end_capture():
	if manifest==null: return
	RenderingServer.frame_post_draw.disconnect(capture)
	manifest.close()
	mark("Game viewport capture, %d frames over %.3fs" % [frame_count,(last_us-record_start)/1000000.0])

func tap(at: Vector2):
	clicks+=1
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=at
		e.global_position=at
		e.button_index=MOUSE_BUTTON_LEFT
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		e.pressed=down
		root.push_input(e,true)
	await process_frame
	await process_frame

func wait_real(seconds: float):
	var t := Time.get_ticks_usec()
	while Time.get_ticks_usec()-t < seconds*1000000.0:
		await process_frame

func perform(id: String, action: String):
	while Time.get_ticks_msec()<h.blocked_until: await process_frame
	var at: Vector2 = h.pins[id].pin.get_global_rect().get_center()
	if id=="counter": at=h.register_at+Vector2(0,22)
	if clicks==0: mark("First input at "+str(at))
	await tap(at)
	check(h.modal==id and game.pause.panel,"expected "+id)
	panels+=1
	mark("Panel "+id)
	# Fixed reading interval for the recorded controls, charged only to wall time.
	await wait_real(1.0)
	var b: Button=h.buttons[action]
	check(not b.disabled,action+" disabled")
	actions+=1
	await tap(b.get_global_rect().get_center())
	check(h.modal=="" and not s.job.is_empty(),"job not started "+h.modal+" "+str(s.job))
	mark("Confirm "+action)
	while not s.job.is_empty(): await process_frame
	mark("Complete "+action)

func bake_batch(index: int):
	await perform("bench","prepare")
	await perform("oven","bake")
	var wait_start: float=game.active_seconds
	while s.oven.left>0: await process_frame
	mark("Oven ready, elapsed %.3fs"% (game.active_seconds-wait_start))
	await perform("shelf","shelve")
	check(s.shelf.loaf==(6 if index==1 else 11),"wrong shelf quantity")

func run():
	game=Game.new()
	game.testing=true
	game.realtime_test=true
	root.add_child(game)
	h=game.hud
	s=game.sim.s
	check(game.store.path.begins_with("user://integration_test_") and not FileAccess.file_exists(game.store.path),"isolated file")
	check(s.day==1 and s.cash==100 and s.stock.flour==2 and s.sold.loaf==0,"fresh start")
	print("A: normal-speed desktop viewport, isolated save ",game.store.path)
	await RenderingServer.frame_post_draw
	check(h.ready_ui and not game.pause.active(),"first screen inactive")
	mark("First interactive screen, engine uptime %.3fs" % (Time.get_ticks_usec()/1000000.0))
	if "--capture" in OS.get_cmdline_user_args():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
		manifest=FileAccess.open(DIR+"frames.ffconcat",FileAccess.WRITE)
		manifest.store_line("ffconcat version 1.0")
		RenderingServer.frame_post_draw.connect(capture)
	await wait_real(0.85)
	await bake_batch(1)
	check(h.target=="counter" and h.order.visible,"sale guidance missing")
	while game.people.customer_position(1).x > 2.46: await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://artifacts/screens/011-checkout.png")==OK,"save first sale image")
	await process_frame
	await perform("counter","sell")
	check(s.cash==107 and s.shelf.loaf==5 and s.sold.loaf==1 and not h.arrow.visible,"first sale failed")
	mark("First sale / "+h.goal_text.text)
	await wait_real(0.85)
	end_capture()
	await bake_batch(2)
	check(s.stock.flour==0 and not game.save_error and panels==7 and actions==7 and clicks==14,"second batch")
	mark("PASS second tray shelved")
	for suffix in ["",".bak",".tmp",".writing"]:
		var f: String = game.store.path+suffix
		if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	quit()
