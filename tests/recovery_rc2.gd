extends SceneTree
## Stop the application at a specified boundary and re-open in a fresh process.
## The two interrupted rename states contain copies of real, validated records.
const Career = preload("res://tests/neighborhood_logic.gd")
const Commerce = preload("res://scripts/commerce.gd")
var sim
var store
var loaded := true
var save_error := false
var testing := true
var sounds
var checks := 0
var errors := 0

func play(_sound): pass

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		push_error(label)
		errors += 1

func read_balance(name: String, amount: int, status: String):
	var reader = Career.Saver.new(name)
	var other = Career.Sim.new()
	reader.load_game(other)
	check(reader.status==status and other.s.cash==amount and other.s.closing_cash==366 and other.profit()==114,"cash and report "+name)
	check((other.s.reward_offer.is_empty() and other.s.reward_paid_day==15) if amount==390 else (other.s.reward_offer.get("amount")==24 and other.s.reward_paid_day==0),"offer and cash move together "+name)
	print(name," status=",status," cash=",other.s.cash," consumed day=",other.s.reward_paid_day)

func copy(src: String,dst: String):
	check(DirAccess.copy_absolute(ProjectSettings.globalize_path(src),ProjectSettings.globalize_path(dst))==OK,dst)

func _initialize():
	var root_dir = OS.get_environment("FIRIN_RECOVERY_TEST")
	if root_dir=="" or not OS.get_user_data_dir().begins_with(root_dir):
		push_error("Isolated test folder required")
		quit(2)
		return
	var mode = OS.get_cmdline_user_args()[0]
	sounds = self
	store = Career.Saver.new("interrupted")
	sim = Career.Sim.new()
	if mode=="setup":
		sim = Career.career(true)
		for item in ["simit","pogaca"]: Career._job(sim,"toggle",item)
		for action in ["cashier","busy_day","accept_bulk"]: Career._job(sim,action)
		Career._cook(sim,"pogaca")
		Career._job(sim,"deliver_bulk")
		for item in Career.ITEMS: Career._cook(sim,item)
		Career.Reference.open_reference(sim)
		Career.Reference.finish_reference(sim)
		sim.step(1.1)
		check(sim.s.cash==366 and store.save(sim),"pre-ad")
	elif mode=="pay":
		store.load_game(sim)
		var gateway := Commerce.new()
		gateway.game = self
		gateway.offer_id = sim.s.reward_offer.id
		var dir := ProjectSettings.globalize_path(store.path+".writing")
		check(DirAccess.make_dir_absolute(dir)==OK,"block staging file")
		gateway._pay()
		check(save_error and sim.s.cash==366 and not sim.s.reward_offer.is_empty(),"rollback after real staging write failure")
		check(DirAccess.remove_absolute(dir)==OK,"remove isolated empty staging directory")
		gateway.earned = false
		gateway._pay()
		gateway._pay()
		check(not save_error and sim.s.cash==390,"paid once before closed")
		gateway.game = null
	elif mode=="verify":
		read_balance("interrupted",390,"")
		var path: String = store.path
		copy(path+".bak","user://old_main.json")
		copy(path,"user://old_main.json.tmp")
		read_balance("old_main",366,"")
		copy(path+".bak","user://moved.json.bak")
		copy(path,"user://moved.json.tmp")
		read_balance("moved",390,"restored")
		copy(path+".bak","user://partial.json.bak")
		var f = FileAccess.open("user://partial.json.tmp", FileAccess.WRITE)
		f.store_string('{"body":"partial record","digest":"interrupted"}')
		f.close()
		read_balance("partial",366,"restored")
		store.load_game(sim)
		sim.step(240)
		check(sim.s.reward_offer.is_empty() and sim.s.cash==390,"cannot replay closing")
		Career._job(sim,"next")
		Career._job(sim,"cashier")
		Career._job(sim,"open")
		sim.step(240)
		check(sim.s.reward_offer.get("day")==16 and sim.s.reward_paid_day==15,"new eligible close")
		print("Next offer day ",sim.s.reward_offer.get("day"))
	else:
		errors += 1
	print("Recovery ",mode," ",checks-errors,"/",checks)
	quit(int(errors>0))
