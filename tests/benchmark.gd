extends SceneTree
## Measures intervals between rendered frames, without a capture or time scaling.
const Game := preload("res://scripts/main.gd")
const COUNT := 600

func _initialize():
	call_deferred("run")

func run():
	var game = Game.new()
	game.testing = true
	root.add_child(game)
	var sim = game.sim
	# Normal actions, advanced to an open shop. Warm up the drawing paths first.
	sim.act("prepare")
	sim.step(16.0)
	sim.act("bake")
	sim.step(30.0)
	sim.act("shelve")
	sim.step(16.0)
	sim.act("prepare")
	sim.step(16.0)
	game.sync(1.0)
	for i in 90: await RenderingServer.frame_post_draw
	sim.act("bake")
	var samples: Array[float] = []
	var previous := Time.get_ticks_usec()
	var start := previous
	for i in COUNT:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var ms := (now-previous)/1000.0
		samples.append(ms)
		previous = now
		sim.step(ms/1000.0)
		game.sync(ms/1000.0)
	var fps := COUNT*1000000.0 / (previous-start)
	samples.sort()
	var p95 := samples[ceili(0.95*COUNT)-1]
	print("Godot ",Engine.get_version_info().string," / ", OS.get_name()," ",OS.get_version())
	print(OS.get_processor_name()," / ",RenderingServer.get_video_adapter_name()," / ",RenderingServer.get_current_rendering_method())
	print("Resolution ",root.get_texture().get_size()," / editor debug = ",OS.is_debug_build()," / FPS limit ",Engine.max_fps)
	print("Warmup 90, measured ",COUNT," frames / elapsed %.3f s"%((previous-start)/1000000.0))
	print("Mean %.2f FPS / median %.3f ms / p95 %.3f ms / max %.3f ms"%[fps,samples[COUNT/2],p95,samples[-1]])
	for suffix in ["",".bak"]:
		var name: String = game.store.path+suffix
		if FileAccess.file_exists(name): DirAccess.remove_absolute(ProjectSettings.globalize_path(name))
	quit()
