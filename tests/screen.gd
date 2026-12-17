extends SceneTree
## Use real viewport events so a misplaced control, disconnected trigger or
## zoom-dependent coordinate error fails the run even if simulation tests pass.
var game
var failed := 0
var checks := 0
var out_dir := "res://build"

func check(ok:bool,label:String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)

func _initialize() -> void:
	main.call_deferred()

func snap(id:String) -> void:
	for i in 2:await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	check(frame.save_png(out_dir+"/"+id+".png")==OK,"Write frame "+id)
	print(id, "  ",game.result,"  ",game.last_kind,"  ",game.rounds)

func tick(n:int) -> void:
	for i in n:game._process(1./60.)

func touch(pos:Vector2,press:bool,index:=0) -> void:
	var finger := InputEventScreenTouch.new()
	finger.index = index
	finger.position = pos
	finger.pressed = press
	root.push_input(finger,true)

func tap(pos:Vector2) -> void:
	touch(pos,true)
	touch(pos,false)

func drag(pos:Vector2) -> void:
	var finger := InputEventScreenDrag.new()
	finger.index = 0
	finger.position = pos
	root.push_input(finger,true)

func shoot(pos:Vector2) -> void:
	tap(game.screen(pos))
	tap(game.hud.FIRE)

func main() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	tick(26)
	await snap("quay")
	var ui = game.hud
	tap(game.crowd.letter)
	tap(ui.SCOPE)
	tick(23)
	check(game.power==2,"Focus scope")
	tap(ui.SCOPE)
	tick(21)
	check(game.power==4 and game.screen(game.aim).distance_to(game.MID)<1.,"Letter in centre")
	await snap("seal")
	tap(ui.FIRE)
	check(game.result=="paper","Sealed letter destroyed at 4x")
	tick(8)
	await snap("shards")
	tick(110)
	tap(ui.RESUME.get_center())
	check(game.rounds==3 and game.result=="" and game.power==1,"Replay")
	var cable := Vector2(1253,269)
	touch(Vector2(850,265),true)
	drag(cable)
	touch(cable,false)
	check(game.aim.distance_to(cable)<.1,"Pan to hoist")
	tap(ui.SCOPE)
	tick(24)
	await snap("derrick")
	tap(ui.FIRE)
	check(game.tackle.falling,"Released cargo")
	tick(13)
	await snap("fall")
	tap(ui.SCOPE)
	tap(ui.SCOPE)
	tick(28)
	check(game.tackle.gate_blocked and game.crowd.exit=="car","Buyer changes route")
	await snap("impact")
	tap(ui.PAUSE)
	var still:float = game.time
	tick(113)
	check(game.paused and is_equal_approx(still,game.time),"Pause freezes world and escape clock")
	tap(ui.MUTE.get_center())
	check(game.muted,"Mute")
	tap(ui.MUTE.get_center())
	await snap("brief")
	tap(ui.RESUME.get_center())
	tick(50)
	check(not game.paused and not game.muted,"Resume with sound")
	await snap("flight")
	shoot(Vector2(402,663))
	tick(92)
	check(game.result=="trapped","Two-shot win")
	await snap("stopped")
	tap(ui.RESUME.get_center())
	shoot(Vector2(87,630))
	tick(10)
	await snap("clay")
	tick(36)
	shoot(Vector2(916,220))
	tick(44)
	check(game.tackle.loads[4].smashed,"Basket breaks when it falls")
	shoot(Vector2(127,329))
	tick(142)
	check(game.result=="empty","Missed targets")
	await snap("empty")
	tap(ui.RESUME.get_center())
	tap(game.hud.PAUSE)
	tap(ui.AGAIN.get_center())
	check(game.rounds==3 and game.result=="" and not game.paused,"Restart from pause")
	touch(Vector2(722,480),true)
	drag(Vector2(747,582))
	touch(ui.FIRE,true,1)
	touch(ui.FIRE,false,1)
	touch(Vector2(747,582),false)
	check(game.result=="innocent","Second finger fires")
	tick(100)
	await snap("loss")
	print("Touch checks: ",checks-failed," passed, ",failed," failed")
	game.sound.mute(true)
	game.queue_free()
	for frame in 8:await process_frame
	await create_timer(.36).timeout
	quit(int(failed>0))
