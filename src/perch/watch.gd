extends "res://src/runtime/stage.gd"
## The Bell Tower is a practice contract. It shares the campaign's clock,
## optics, pause, input, safety check and shot resolution. It has no save slot.
@onready var bell = $Tower
@onready var porter = $Porter
@onready var pot = $Urn
@onready var fx = $Effects
var inspected := INF
var wound := INF
var revealed := INF
var strike := INF
var dropped := INF
var _shown := false


func start() -> void:
	super()
	fx.reset()
	porter.reset()
	porter.pose("look", .5)
	pot.reset()
	pot.projected = true
	inspected = INF
	wound = INF
	revealed = INF
	dropped = INF
	strike = INF
	prepare(true)


func prepare(show: bool) -> void:
	_shown = show
	porter.visible = show
	pot.visible = show
	bell.visible = show
	$Arcade.visible = show
	$City.position.x = 0. if show else 79.
	_paint()


func present(drift: Vector2) -> void:
	super(drift)
	if _shown:
		_paint()


func _paint() -> void:
	bell.pose(clock, clock - revealed, clock - dropped, clock - strike, porter.position, porter.visible)


func sight(at: Vector2) -> String:
	if porter.hit(at):
		return "body"
	if not pot.broken and Geometry2D.is_point_in_polygon(pot.transform.affine_inverse() * at, pot.contour()):
		return "lens"
	if bell.pick(at) != "":
		return "lens"
	return ""


func shoot(at: Vector2) -> String:
	if porter.hit(at):
		wound = clock
		return report(at, "body")
	porter.hear(at, Vector2(-640., 686.), Vector2(2240., 686.))
	if pot.strike(at) != "":
		revealed = clock
		publish("released")
		cue.emit("cloth", pot.position)
		return report(at, "pot")
	var part: String = bell.pick(at)
	if part == "hammer" and dropped == INF:
		dropped = clock
		pending = true
	elif part == "bell" and dropped == INF:
		_sound("direct")
	if part != "":
		return report(at, "metal")
	if bell.covered(at):
		return report(at, "wood")
	if at.y > 605.:
		return report(at, "stone")
	return report(at, "air")


func _sound(method: String) -> void:
	strike = clock
	pending = false
	publish(method)
	cue.emit("watch_bell", bell.PIVOT)


func advance(dt: float) -> void:
	super(dt)
	if pending and clock - dropped >= bell.SWING_TIME:
		_sound("swing")
	porter.begin_step(dt, clock)
	if wound < INF:
		porter.pose("down", minf(1., (clock - wound) * 1.8))
	elif porter.reaction >= 0.:
		porter.flee()
	elif clock < minf(9., inspected + 1.35):
		porter.pose("look", .52 + .19 * sin(clock * 1.3))
	else:
		porter.patrol()
	fx.update_scene(dt, clock)


func burst(at: Vector2, kind: String) -> void:
	fx.burst(at, kind, 682.)
