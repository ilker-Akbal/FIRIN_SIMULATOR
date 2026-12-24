extends SceneTree
const Career = preload("res://tests/neighborhood_logic.gd")

func _initialize():
	var sim = Career.career(true)
	for key in ["simit","pogaca"]: Career._job(sim,"toggle",key)
	Career._job(sim,"cashier")
	Career._job(sim,"busy_day")
	Career._job(sim,"accept_bulk")
	Career._cook(sim,"pogaca")
	Career._job(sim,"deliver_bulk")
	for key in Career.ITEMS: Career._cook(sim,key)
	Career.Reference.open_reference(sim)
	Career.Reference.finish_reference(sim)
	sim.step(1.1)
	assert(sim.s.cash==366 and sim.profit()==114 and sim.s.reward_offer.amount==24)
	for checkpoint in ["reward","day16"]:
		var store = Career.Saver.new("rc2-"+checkpoint)
		assert(store.save(sim))
		print(ProjectSettings.globalize_path(store.path))
		if checkpoint == "reward": Career._job(sim,"next")
	quit()
