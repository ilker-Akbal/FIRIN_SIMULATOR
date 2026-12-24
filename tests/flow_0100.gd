extends "res://tests/flow_070.gd"
## Focused card and scene checks. All winning images come from the simulated day.
const Logic = preload("res://tests/phase10_logic.gd")

func goal_card():
	await tap(h.pause_btn)
	verify_card("pause")
	expect(game.pause.manual and not h.buttons.mastery.disabled,"available via pause")
	await press("mastery")
	verify_card("mastery")
	expect(game.pause.panel and game.pause.manual and h.buttons.size()==2,"read-only goal")

func leave_goal():
	await press("back")
	expect(h.modal=="pause" and game.pause.manual and not game.pause.panel,"return to pause")
	await press("resume")

func introduction():
	await escape()
	expect(not h.buttons.has("mastery"),"first day unchanged")
	await press("resume")
	var f = Logic.fixture()
	f.s.busy_unlocked = false
	f.s.busy_seen = false
	f.s.look_seen = false
	f.s.mastery_seen = false
	f.s.shelf.loaf = 1
	f.act("open")
	initial = f.snapshot()
	await reset_day()
	await escape()
	expect(sim.normal_sales()==180 and not h.buttons.has("mastery"),"raw sales do not unlock early")
	await press("resume")
	await step(240)
	expect(not has_text("Ustalık"),"ordinary report")
	await press("next")
	expect("Yoğun gün" in h.goal_text.text and not sim.s.mastery_seen,"busy first")
	game.sync(6.1)
	expect("Dükkânına" in h.goal_text.text and not sim.s.mastery_seen,"appearance second")
	game.sync(6.1)
	expect("Ustalık hedefin açıldı." in h.goal_text.text and sim.s.mastery_seen,"mastery third")
	game.sync(6.1)
	game.store.load_game(sim)
	game.sync(0)
	expect(sim.s.mastery_seen and not "Ustalık" in h.goal_text.text and not game.save_error,"notice once")
	print("PASS first day, raw threshold, next prep and saved notice sequence")

func neutral_day():
	var f = Logic.fixture()
	f.s.upgraded = false
	f.s.shelf.loaf = 2
	f.act("accept_bulk")
	f.act("cancel_bulk")
	initial = f.snapshot()
	root.size = Vector2i(1024,768)
	await settle(8)
	h.hit = 108
	for lang in ["tr","en"]:
		game.w.lang = lang
		await reset_day()
		await goal_card()
		expect(has_text(game.w.t("Normal gün","Normal day")) and has_text(game.w.t("büyük raf","larger shelf")),"neutral and shelf")
		expect(has_text(game.w.t("iptal edildi","was cancelled")) and has_text("0 / 6"),"cancelled")
		expect(sim.reason("open")=="" and not has_text(game.w.name_of("pogaca")),"no opening obstacle, only actual menu")
		if lang=="tr": await shot("0100-narrow-tr")
		await escape()
		expect(h.modal=="pause" and game.pause.manual,"escape to pause")
		await press("resume")
		await station("counter")
		await press("open")
		await step(240)
		expect(not has_text(game.w.name_of("master_baker")),"no award")
		await escape()
		await goal_card()
		expect(has_text(game.w.name_of("report")) and has_text("0 / 24") and has_text("0 / 6"),"closed ordinary day")
		await leave_goal()
		expect(game.pause.report and game.pause.active(),"report pause remains")
	game.w.lang = "tr"
	root.size = Vector2i(1280,720)
	await settle(8)
	print("PASS 1024x768 TR/EN 108px, standard shelf, cancellation, ordinary closing, report pause")

func winning_day():
	var pending = Logic.fixture()
	pending.s.shelf.loaf = 1
	pending.act("toggle","pogaca")
	pending.act("accept_bulk")
	initial = pending.snapshot()
	await reset_day()
	await goal_card()
	expect(has_text("açılıştan önce") and sim.reason("open")=="bulk_conflict" and sim.s==initial,"pending cafe rule untouched")
	await leave_goal()
	initial = Logic.prepare_reference().snapshot()
	await reset_day()
	expect(not game.bakery.mastery_badge.visible,"original wheat panel")
	await goal_card()
	expect(has_text("Yoğun gün") and has_text("Hazırlık") and has_text("0 / 24") and has_text("6 / 6"),"prep same-day delivery")
	expect(sim.s==initial and sim.s.plan.is_empty() and sim.s.mastery_day==0,"no acceptance or award")
	await shot("0100-prep")
	await leave_goal()
	Logic.open_reference(sim)
	game.sync(0)
	await settle()
	await tap(h.speed_btn)
	var before = sim.snapshot()
	var active: float = game.active_seconds
	await goal_card()
	expect(has_text("12 / 24") and has_text("6 / 6") and has_text("Açık") and has_text("Poğaça"),"open progress")
	await shot("0100-open")
	frozen(before,"open goal frozen")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await press("close")
	expect(h.modal=="pause" and game.pause.manual and game.pause.background and not game.pause.panel,"close preserves pause owners")
	await press("resume")
	frozen(before,"background alone")
	expect(game.pause.background and not game.pause.manual and sim.speed==2 and game.active_seconds==active,"unchanged time and speed")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game.realtime_test = true
	game._process(0.25)
	expect(sim.s==before,"resume guard")
	game._process(0.25)
	game.realtime_test = false
	expect(is_equal_approx(sim.s.left,before.left-0.5),"same shift resumes at 2x")

	root.size = Vector2i(1024,768)
	await settle(8)
	h.hit = 108
	await escape()
	await press("lang")
	verify_card("pause")
	await press("mastery")
	verify_card("mastery")
	expect(has_text("Mastery goal") and has_text("12 / 24") and has_text("Café delivery"),"English progress")
	await shot("0100-narrow-en")
	await press("back")
	await press("lang")
	await press("resume")
	Logic.finish_reference(sim)
	game.sync(0)
	expect(sim.daily_sales()==23 and sim.s.mastery_day==0 and not game.bakery.mastery_badge.visible,"no award before final sale")
	await step(1.1)
	verify_card("report")
	expect(has_text("Ustalık tamamlandı") and has_text("Usta Fırıncı") and has_text("366") and has_text("282"),"badge and accounting")
	expect(has_text("24 ürün") and has_text("6 poğaça") and sim.s.mastery_day==12 and sim.speed==1,"closed totals")
	await shot("0100-report")
	var closed = sim.snapshot()
	game.w.lang = "en"
	h.show_card("report")
	await settle()
	verify_card("report")
	expect(has_text("Master Baker") and h.buttons.next.text=="Start next day","English award row and next day")
	game.w.lang = "tr"
	await press("details")
	verify_card("report")
	expect(has_text("114") and has_text("126") and has_text("174"),"details accessible")
	await escape()
	await escape()
	await goal_card()
	expect(has_text("Kapanış") and has_text("24 / 24") and has_text("6 / 6") and has_text("12. günde") and has_text("tamamlandı"),"closed day badge")
	await shot("0100-complete")
	await press("back")
	await press("lang")
	await press("mastery")
	verify_card("mastery")
	expect(has_text("Earned on day 12") and has_text("Mastery goal complete"),"English badge")
	await press("back")
	await press("lang")
	await press("resume")
	await tap(h.menu_btn)
	expect(not has_text("Usta Fırıncı") and sim.s==closed,"reopening cannot celebrate or pay again")
	await press("next")
	expect(sim.s.day==13 and sim.s.cash==366 and sim.shelf_count()==12 and sim.s.mastery_day==12,"continue save")
	await goal_card()
	expect(has_text("Gün 13") and has_text("12. günde") and has_text("0 / 24") and has_text("0 / 6") and has_text("Normal gün"),"new day separate from achievement")
	await leave_goal()
	expect(not game.save_error,"saving")
	print("PASS real production and final sale, read-only 0/12/24 and 6 café, report, details, one award, continue day 13. Pause transition seconds=0, speed=2x")

func wall():
	root.size = Vector2i(1280,720)
	await settle(8)
	game.store.load_game(sim)
	game.sync(0)
	expect(sim.s.mastery_day==12 and game.bakery.mastery_badge.visible and not sim.mastery_just_earned,"reloaded medal")
	# Only ownership is staged here to compare the same scene without extra spend.
	sim.s.owned_looks = Game.Sim.Looks.CATALOG.keys()
	var medal = game.bakery.mastery_badge.mesh
	for id in Game.Sim.Looks.CATALOG:
		if id!=sim.s.look: expect(sim.act("use_look",id),"free switch")
		game.sync(0)
		expect(game.bakery.displayed_look==id and game.bakery.mastery_badge.visible and game.bakery.mastery_badge.mesh==medal,"same medal "+id)
		expect(game.bakery.oven_trim.visible and game.bakery.get_node("Extension").visible and sim.shelf_count()==12 and sim.s.cash==366,"equipment stock cash")
		await shot("0100-"+id)
	print("PASS reloaded mastery, three wall finishes with same camera, stock and equipment")

func run():
	game = Game.new()
	game.testing = true
	root.add_child(game)
	h = game.hud
	sim = game.sim
	await settle()
	await introduction()
	await neutral_day()
	await winning_day()
	await wall()
	print("Mastery cards: ",checks-errors,"/",checks," checks passed")
	quit(int(errors>0))
