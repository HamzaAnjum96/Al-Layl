extends SceneTree
## After import, run godot --headless --script tests/check.gd
const SKY := Vector2(810,96)
const CABLE := Vector2(1253,270)
const WHEEL := Vector2(402,663)
const HOOD := Vector2(373,613)
const CRATE := Vector2(1253,433)
const IMPACT := {CABLE:"rope", WHEEL:"wheel", HOOD:"engine"}
var game
var parked: Vector2
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	if not game.has_method("fire"):
		quit(1)
		return
	game.set_process(false)
	parked = game.car.position
	test_letter()
	test_innocents()
	test_escape()
	test_ammo()
	test_trap()
	test_props()
	test_boat()
	print("Simulation checks: %d passed, %d failed" % [checks-failures,failures])
	quit(int(failures>0))

func check(ok:bool, label:String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func tick(frames:int) -> void:
	for i in frames:
		game._process(1./60.)

func shoot(point:Vector2, kind:String) -> void:
	var rounds:int = game.rounds
	var hit:String = game.fire(point)
	check(hit==kind, "Expected %s at %s, got '%s'" % [kind,point,hit])
	check(game.rounds==rounds-1, "Spend one round at %s" % point)

func restart() -> void:
	game.reset()
	check(game.result=="" and game.rounds==3 and game.cooldown==0. and game.time==0., "Reload all rounds and clear the result")
	check(game.crowd.panic<0. and game.crowd.injured==-1 and game.crowd.visible_letter, "Restore the exchange")
	check(not game.crowd.escaped and not game.crowd.riding and game.crowd.actors[1].visible, "Buyer returns")
	check(not game.car.disabled and game.car.position==parked, "Restore parked car")
	check(not game.tackle.gate_blocked and not game.tackle.falling, "Raise the cargo and clear the exit")

func test_letter() -> void:
	var first:Vector2 = game.crowd.letter
	tick(159)
	check(game.result=="" and game.rounds==3 and game.crowd.panic<0., "Watching does not alert anyone")
	check(first.distance_to(game.crowd.letter)>35., "The courier draws the letter back")
	shoot(game.crowd.letter,"paper")
	check(game.result=="paper" and game.won() and not game.crowd.visible_letter, "Destroy the letter before the handoff")
	tick(60)
	game.fire(WHEEL)
	check(game.result=="paper" and game.rounds==2 and not game.car.disabled, "Victory blocks further shots")
	restart()
	shoot(SKY,"air")
	tick(112)
	check(game.crowd.letter.x>first.x+100., "The buyer takes the letter and runs")
	shoot(game.crowd.letter,"paper")
	check(game.result=="paper" and game.crowd.injured==-1, "The moving letter is still a safe target")

func test_innocents() -> void:
	for i in 5:
		restart()
		var actor:Node2D = game.crowd.actors[i]
		shoot(actor.position-Vector2(0,116)*actor.scale,"body")
		check(game.result=="innocent" and not game.won() and game.crowd.injured==i, "Protect person %d" % i)

func test_escape() -> void:
	restart()
	shoot(SKY,"air")
	check(game.crowd.panic>=0. and game.rounds==2 and game.result=="", "One miss starts a chase")
	tick(125)
	check(game.crowd.exit=="gate" and game.crowd.actors[1].position.x>1000., "Buyer runs towards the gate")
	tick(180)
	check(game.result=="escaped" and not game.won() and game.crowd.escaped, "Open gate allows escape")
	restart()
	shoot(CABLE,"rope")
	check(game.tackle.falling and not game.tackle.gate_blocked, "The crate starts above the gate")
	tick(45)
	check(game.tackle.gate_blocked and not game.tackle.falling, "The crate lands")
	check(game.crowd.exit=="car" and game.result=="", "Blocked gate diverts the buyer to the car")
	tick(300)
	check(game.crowd.riding and game.car.position.x<parked.x, "Buyer drives away")
	tick(180)
	check(game.result=="escaped" and not game.won() and game.crowd.escaped, "An intact car allows escape")

func test_ammo() -> void:
	restart()
	shoot(SKY,"air")
	game.pause(true)
	tick(60)
	check(game.time==0. and game.crowd.panic==0., "Pausing freezes the chase")
	game.pause(false)
	tick(36)
	game.fire(CABLE)
	check(game.rounds==2 and not game.tackle.falling, "Cooldown rejects an early shot")
	tick(2)
	shoot(CRATE,"wood")
	tick(39)
	check(game.result=="" and not game.tackle.gate_blocked, "Piercing wood leaves the cable intact")
	shoot(SKY,"air")
	tick(90)
	check(game.rounds==0 and game.result=="empty" and not game.won(), "Three wasted shots end the mission")
	game.fire(game.crowd.letter)
	check(game.result=="empty" and game.crowd.visible_letter, "No fourth shot")

func test_trap() -> void:
	for pair in [[CABLE,WHEEL],[WHEEL,CABLE],[CABLE,HOOD],[HOOD,CABLE]]:
		restart()
		shoot(pair[0],IMPACT[pair[0]])
		tick(42)
		check(game.result=="", "One blocked route is insufficient")
		shoot(pair[1],IMPACT[pair[1]])
		tick(42)
		check(game.car.disabled and game.tackle.gate_blocked, "Both escape routes blocked")
		check(game.result=="trapped" and game.won() and game.crowd.injured==-1, "Trap buyer via %s then %s" % pair)
	# A falling crate needs time to land even if the last round cut the cable.
	restart()
	shoot(SKY,"air")
	tick(42)
	shoot(WHEEL,"wheel")
	tick(42)
	shoot(CABLE,"rope")
	tick(80)
	check(game.rounds==0 and game.result=="trapped", "Last-round trap wins before ammo loss")
	restart()
	shoot(CABLE,"rope")
	tick(315)
	check(game.crowd.riding and game.car.position.x<parked.x, "Car is moving")
	shoot(game.car.position+WHEEL-parked,"wheel")
	tick(42)
	check(game.result=="trapped" and not game.crowd.riding, "Stop the car during the escape")

func test_props() -> void:
	restart()
	shoot(Vector2(1520,354),"glass")
	check(game.tackle.broken_windows.has(0), "Window breaks")
	tick(42)
	shoot(Vector2(87,631),"pot")
	check(game.tackle.jars[0].broken, "Jar shatters")
	restart()
	check(game.tackle.broken_windows.is_empty() and not game.tackle.jars[0].broken, "Repair the waterfront")
	shoot(Vector2(916,315),"fruit")
	tick(42)
	shoot(Vector2(127,329),"lamp")
	check(game.tackle.loads[4].smashed and game.tackle.loads[1].smashed, "Basket and lantern break independently")
	restart()
	shoot(Vector2(456,585),"glass")
	check(not game.car.disabled, "Broken car glass leaves the engine running")
	tick(42)
	shoot(Vector2(916,221),"rope")
	tick(50)
	check(game.tackle.loads[4].rest and game.tackle.loads[4].smashed and not game.tackle.gate_blocked, "Basket falls clear of the gate")

func test_boat() -> void:
	restart()
	var boat = game.harbor
	shoot(boat.dhow.position+Vector2(300,412),"boat")
	check(boat.sail_holes.size()==1 and boat.holes.is_empty(), "Hit the cloth")
	tick(42)
	shoot(boat.dhow.position+Vector2(343,505),"boat")
	check(boat.holes.size()==1 and boat.cuts.is_empty(), "Hit the hull")
	restart()
	shoot(boat.dhow.position+Vector2(422,382.5),"sail")
	tick(60)
	check(boat.cuts.size()==1 and boat.slump>.99, "Cut the stay and lower the sail")
	restart()
	check(boat.cuts.is_empty() and boat.holes.is_empty() and boat.sail_holes.is_empty() and boat.slump==0., "Repair the boat")
