extends SceneTree
## Run the same flow on desktop without any native claims, screenshots or live ads.
func _initialize():
	run.call_deferred()

func run():
	root.size = Vector2i(1560,720)
	var scene = preload("res://scripts/main.gd").new()
	scene.testing = true
	root.add_child(scene)
	current_scene = scene
	var qa = preload("res://tests/ios_capture.gd").new()
	root.add_child(qa)
	for i in 1200:
		await process_frame
		if qa.log_file != null and not qa.log_file.is_open():
			print("iOS QA gameplay harness (headless), errors ",qa.errors)
			quit(int(qa.errors>0))
			return
	push_error("Headless QA timed out")
	quit(1)
