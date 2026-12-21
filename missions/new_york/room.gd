extends Control
## Guests move laterally on a fixed plane inside their suite. Clip shoulders at the actual jambs.
## A guest has to clear a side of the window before the next one can enter.
const Breeze = preload("res://src/air/breeze.gd")
const P = preload("res://missions/new_york/projection.gd")
const Interior = preload("res://missions/new_york/interior.gd")
const Actor = preload("res://missions/new_york/occupant.gd")
const Ember := preload("res://missions/new_york/ember.gd")
const Glass = preload("res://missions/new_york/sash.gd")
const Drape = preload("res://missions/new_york/curtain.gd")
const Mask = preload("res://missions/new_york/reveal.gdshader")
const SIZE := Vector2(108, 88)
# Actors are drawn from the shoes up, but this opening shows only the
# upper body. A fixed crop keeps their belts on the sill at every zoom.
const FIGURE_SCALE := Vector2(1.55, 1.19)
const FLOOR_LINE := 126.
const ENTRY := -52.
const EXIT := 160.
const DESK := 52.5
const CALL_LENGTH := 11.8
const SHUT := 10000.
var interior = Interior.new()
var glass = Glass.new()
var drape := Drape.new()
var level := 1.
var guest = Actor.new()
var mark
var ember: Ember
var index: int
var motif: String
var role: String
var broken := false
var vacant := false
var lit := true
var open := 0.
var reveal_at := SHUT
var route := ""
var _cast_layer := Node2D.new()
var _mask := ShaderMaterial.new()
var _previous := Transform2D.IDENTITY
var _set_id: int
var _queued_visit := ""
var draft := 0.
var _now := 0.
var _last := -100.
# A nearby report extends cover. Never re-enter the first shock pose while
# a character is already lowering their head or rising from the sill.
const RECOVERY := .75
var _startle := -100.
var _safe_at := -100.
var _duck_again := -100.
var _return_depth := 0.
var _lost_time := 0.
var _down := -100.
var _dead
var _heading := 1.
var _depart := 0.
var _guard_exit := SHUT
var _door := -100.
var _closing_from := 0.
var _dark_at := SHUT
var _shift := 0.
var _flare := 0.
var _bell := -100.


func _place_actor(person: Node2D) -> void:
	person.scale = FIGURE_SCALE
	person.material = _mask


func furnish(address: int, style: String, who: String) -> void:
	index = address
	_set_id = P.dressing(index)
	var n := _set_id
	motif = style
	role = who
	size = SIZE
	# Guest and dressing layers share the exact edges of the opening.
	_mask.shader = Mask
	set_notify_transform(true)
	# Stage illumination by address rather than guest identity. A change of
	# tenant never reveals the target by switching a window on.
	if style != "suite":
		match n:
			1, 11:
				level = .035  # Fully drawn, only moonlight on the velvet.
			8:
				level = .045  # The bird room only has a night light.
			17:
				level = .46  # A strip of tungsten at the centre seam.
			2, 20:
				level = .84  # The windows fitted with Venetian blinds.
			18:
				level = .075
			4:
				level = .73
			5:
				level = .74
			12:
				level = .54
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	interior.configure(n, style)
	add_child(interior)
	add_child(_cast_layer)
	# A visitor in the correct room is still not proof of identity.
	guest.configure(n, "guard" if who in ["target", "guard"] else "guest")
	_place_actor(guest)
	_cast_layer.add_child(guest)
	if who == "target":
		mark = Actor.new()
		mark.configure(n, "smoker")
		_place_actor(mark)
		ember = Ember.new()
		ember.material = _mask
		ember.hide()
		_cast_layer.add_child(ember)
		# Keep the moving sleeve in front as he steps past the sill.
		_cast_layer.add_child(mark)
		mark.hide()
	drape.configure(n, interior.spill)
	drape.material = _mask
	add_child(drape)
	glass.material = _mask
	add_child(glass)
	glass.index = n
	glass.illuminance = level
	glass.high_blinds = style == "suite"
	_shift = fposmod(n * 7.789, 21.)
	match n:
		3:
			_shift = .92
		9:
			_shift = 1.1
		12:
			_shift = 15.7
		13:
			_shift = 3.7
		16:
			_shift = 4.3
	_dark_at = 31. + fposmod(n * 16.31, 46.) if style == "" else SHUT
	vacant = n in [1, 2, 8, 11, 17, 20]
	guest.visible = not vacant


func _cover(now: float) -> float:
	var lower := smoothstep(.38, .99, now - _startle)
	if _duck_again >= _startle:
		lower = lerpf(_return_depth, 1., smoothstep(0., .38, now - _duck_again))
	return lower * (1. - smoothstep(_safe_at, _safe_at + RECOVERY, now))


func _take_cover(now: float, delay := 0.) -> void:
	if _dead or vacant:
		return
	if now >= _safe_at + RECOVERY:
		if _startle >= 0.:
			_lost_time += _safe_at + RECOVERY - _startle
		_startle = now + delay
	elif now > _safe_at:
		# Already getting up. Reverse from this exact height.
		_return_depth = _cover(now)
		_duck_again = now
	elif now < _startle:
		# A local hit can precede the delayed reaction to an outage.
		_startle = minf(_startle, now + delay)
	_safe_at = maxf(_safe_at, now + delay + 3. + .36 * (_set_id % 7))


func blackout(now: float) -> void:
	# Every circuit drops together. People notice at slightly different times.
	_take_cover(now, .05 + .51 * fposmod(index * .619, 1.))
	if mark:
		draw_out(now, "match")


func draw_out(now: float, how: String) -> void:
	# The alert guest exits on foot. A forced entrance uses the same
	# window and plane, even when a switch is shot during a smoke break.
	if not mark or _dead or (how == route and reveal_at < SHUT):
		return
	if how == "phone":
		_bell = now
	_last = now
	if reveal_at < SHUT:
		var elapsed := now - reveal_at
		if elapsed >= 10.2:
			# Finish the walk out before returning. Switching cues in this
			# interval must not snap him across the room to the desk.
			_queued_visit = how
			return
		route = how
		# Preserve the visitor's exit, the approach and the moving sash.
		# A guest already at the desk can respond there immediately.
		if elapsed >= 2.25:
			reveal_at = now - 2.25
		return
	_guard_exit = minf(_guard_exit, now) if guest.visible else -100.
	reveal_at = now + 1.52
	route = how


func react(now: float, close: bool) -> void:
	if _dead:
		return
	_take_cover(now)
	if close and mark and mark.visible and now - _door > 1.52:
		ember.drop(mark, now, false)
		_closing_from = open
		_door = now
		_depart = mark.position.x
		reveal_at = SHUT
		_queued_visit = ""
		# Keep credit if the player catches him before he clears the jamb.


func advance(now: float) -> void:
	if not mark or _dead:
		return
	# A missed visit is recoverable, including after a blackout.
	if now >= reveal_at + CALL_LENGTH:
		route = _queued_visit
		reveal_at = SHUT if route.is_empty() else now + .55
		_queued_visit = ""
	if reveal_at == SHUT and now >= 19.8 and now > _last + 16. and now > _door + 7.:
		_last = now
		reveal_at = now
		route = "wait" if lit else "match"


func _enter(t: float) -> void:
	var elapsed := _now - reveal_at
	if _now - _door < 1.52:
		# A released half-raised sash returns immediately. Only a fully
		# lifted pane needs a moment to come off its upper stop.
		var delay := .15 * smoothstep(.78, 1., _closing_from)
		open = _closing_from * (1. - smoothstep(delay, .87, _now - _door))
		var run := smoothstep(0., 1.5, _now - _door)
		mark.visible = run < 1.
		mark.position = Vector2(lerpf(_depart, EXIT, run), FLOOR_LINE)
		mark.present(t, "walk", run, _edge(), 1.)
		return
	mark.visible = elapsed >= 0. and elapsed < CALL_LENGTH
	if not mark.visible:
		return
	var direction := 1.
	var action := "smoke"
	var u := 0.
	var x := DESK
	if elapsed < 1.4:
		u = smoothstep(0., 1.4, elapsed)
		x = lerpf(ENTRY, DESK, u)
		action = "walk"
	if elapsed >= 1.4:
		var beat := elapsed - 1.4
		open = maxf(open, smoothstep(.12, .88, beat) * (1. - smoothstep(9.6, 10.35, beat)))
		if beat < .85:
			action = "open"
			u = beat / .85
		elif beat < 3.85 and route == "match":
			action = "match"
			u = (beat - .85) / 3.
			_flare = mark.match_light(u)
		elif beat < 4.5 and route == "phone":
			action = "phone"
			u = (beat - .85) / 3.65
		elif elapsed > 10.2:
			# The quiet end of a visit leaves the same old coal behind.
			# A direct seek to a later visit must not replay the release.
			if mark._action == "smoke" and absf(t - mark._time) < .15:
				ember.drop(mark, _now, false)
			u = smoothstep(10.2, CALL_LENGTH, elapsed)
			x = lerpf(DESK, EXIT, u)
			action = "walk"
		elif route == "match":
			_flare = .12 + .04 * sin(t * 2.5)
	mark.position = Vector2(x, FLOOR_LINE)
	mark.draft = draft * open
	mark.answering = route == "phone"
	mark.sash_offset = _cast_layer.position
	mark.sash_height = Glass.LIFT * open + _cast_layer.position.y
	mark.present(t, action, u, _edge().lerp(Color("ffd373"), _flare), direction)


func _edge() -> Color:
	return Color("44456c").lerp(interior.spill.lerp(Color("ffdab1"), .3), level if lit else 0.)


func _tenant(t: float) -> void:
	if vacant:
		return
	# Hold the walking mark through the duck. A guest should not slide
	# across the window under cover or skip to the next routine.
	var held := _lost_time + clampf(_now - _startle, 0., _safe_at + RECOVERY - _startle)
	var cycle := fposmod(t + _shift - (held if _startle >= 0. else 0.), 24.)
	guest.show()
	var x := 54. + 7. * sin(_set_id * 4.2)
	var side := 1. if _set_id % 2 == 0 else -1.
	var seated := _set_id in [9, 16] and role == "guest"
	# Choreograph stations along the same floor. Profiles working at desks
	# and by chairs leave the centre free so we can see their hands.
	if role == "guest":
		match _set_id:
			0:
				x = 63.
			3:
				x = 43.
				side = 1.
			4, 12:
				x = 43.
			5:
				x = 65.
			13:
				x = 66.
			19:
				x = 55.
				side = 1.
			9, 16:
				x = 49. if _set_id == 9 else 53.
				side = 1.
	var action := "idle"
	var phase := 0.
	if mark:
		# The fedora crosses once in the opening seconds. The smoker
		# stays entirely out of view until his cue.
		var beat := _now - 2.6
		guest.visible = beat >= 0. and beat < 8.2 and _now < _guard_exit + 1.38
		if not guest.visible:
			return
		var exit := minf(8.2 - beat, _guard_exit + 1.38 - _now)
		var approach := lerpf(ENTRY, 56.5, smoothstep(0., 2., beat))
		x = lerpf(EXIT, approach, smoothstep(0., 1.38, exit))
		if beat < 2. or exit < 1.38:
			action = "walk"
		side = 1.
	elif cycle >= 19.:
		guest.hide()
		return
	elif cycle < 3. or cycle >= 16.:
		var a := smoothstep(0., 3., cycle)
		var b := smoothstep(16., 19., cycle)
		x = lerpf(ENTRY if side > 0 else EXIT, x, a)
		x = lerpf(x, EXIT if side > 0 else ENTRY, b)
		action = "walk"
	elif seated:
		action = "sit"
		phase = smoothstep(3., 4.24, cycle) * (1. - smoothstep(14.83, 16., cycle))
	elif _set_id == 3 and role == "guest":
		action = "reach"
		phase = smoothstep(3., 4.9, cycle) * (1. - smoothstep(10., 11., cycle))
	elif _set_id == 0 and cycle < 13.:
		action = "phone"
		phase = (cycle - 3.) / 10.
	# Let the porter finish inspection before his exit. Sample the same
	# held clock as the walk, including after returning from cover.
	elif _set_id == 4 and role == "guest":
		phase = cycle
	elif _set_id == 13:
		# The reader glances over the top of his newspaper.
		action = "idle"
	elif _set_id == 19 and role == "guest":
		# Give the clerk a full line, a carriage return and a glance up.
		action = "type"
		phase = cycle - 3.
	elif _set_id not in [4, 12] and (_set_id % 2 == 0 or _set_id % 5 == 1) and cycle > 9.:
		open = smoothstep(9., 10.4, cycle) * (1. - smoothstep(14.5, 16., cycle))
		if cycle < 10.4 or cycle > 14.5:
			action = "open"
			phase = open
	# Cover interrupts the gesture, not the transfer of weight onto the chair.
	var seat := phase if action == "sit" else 0.
	var fright := _now - _startle
	if fright >= 0. and _now < _safe_at + RECOVERY:
		if fright < .38:
			action = "shock"
			phase = fright / .38
		else:
			action = "duck"
			phase = _cover(_now)
		open *= (
			1. - smoothstep(.2, 1., fright) * (1. - smoothstep(_safe_at, _safe_at + RECOVERY, _now))
		)
	guest.position = Vector2(x, FLOOR_LINE)
	_heading = side
	guest.sash_offset = _cast_layer.position
	guest.sash_height = Glass.LIFT * open + _cast_layer.position.y
	guest.present(t, action, phase, _edge(), side, seat)


# Photo mode pans the frozen World without running present(). Reproject
# both shaders together when the window moves, even with the clock stopped.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_sync_mask()


func _sync_mask() -> void:
	var pose := get_global_transform()
	if pose == _previous:
		return
	_previous = pose
	var inv := pose.affine_inverse()
	var across := Vector3(inv.x.x, inv.y.x, inv.origin.x)
	var down := Vector3(inv.x.y, inv.y.y, inv.origin.y)
	for mat in [_mask, interior.material]:
		mat.set_shader_parameter("across", across)
		mat.set_shader_parameter("down", down)


func present(
	now: float, t: float, power: bool, flash: float, sweep: float, view := Vector2.ZERO
) -> void:
	_sync_mask()
	_now = now
	var centre := P.point(P.opening(index) + .5 * P.APERTURE)
	draft = Breeze.pulse(t - .14, centre.x)
	var mains := power and now < _dark_at
	lit = mains and not broken
	_flare = 0.
	# The pane is in front of the guest. Position the cast plane before
	# solving the reaching hands so they stay under the rail at 4×.
	_cast_layer.position = view * Vector2(3.6, 2.25)
	# The plug and cradle lie on the furniture plane, slightly behind
	# the guest. Resolve the offset before posing either reaching hand.
	if interior.phone:
		var delta := view * Interior.PARALLAX - _cast_layer.position
		guest.telephone_offset = delta
		guest.telephone_power = lit
		if mark:
			mark.telephone_offset = delta
			mark.telephone_power = lit
	if _dead:
		_dead.present(
			t,
			"die",
			clampf((now - _down) / .89, 0., 1.),
			_edge(),
			_heading if _dead == guest else 1.
		)
	else:
		open = 0.
		_tenant(t)
		if mark:
			_enter(t)
	var actor = mark if mark and mark.visible else guest
	var anchor := Vector2(-200., -200.)
	if actor.visible:
		anchor = actor.shadow_anchor() + _cast_layer.position
	interior.depth(view, anchor, actor.prop_shadow(_cast_layer.position))
	var old_heat: float = interior._bell_light
	interior.handset(guest.off_hook() or (mark != null and mark.off_hook()), _now - _bell, lit)
	# The furniture plane moves with the lens. Its brass foot is the
	# source for the moving sleeve, the velvet and the rain on the stop.
	if interior._bell_light > 0. or old_heat > 0.:
		var foot: Vector2 = interior.offset + interior.phone.at
		var relay := Vector3(foot.x, foot.y, interior._bell_light)
		_mask.set_shader_parameter("line_light", relay)
		drape.line_light(relay)
	# Carry the light from the striking hand to the cigarette. Use the
	# same local coordinates for the wall bounce and the rain on the sash.
	if ember and ember.visible:
		ember.present(now)
		_flare = .34 * ember.heat
	if _flare > 0.:
		var flame: Vector2 = ember.tip if ember.visible else mark.ignition_point()
		flame += _cast_layer.position
		# A loose ember can light the furnishings but cannot light the
		# whole guest from below the sill. Clear the occluder on release.
		var profile := Vector4.ZERO
		if not ember.visible and mark._action == "match":
			profile = mark.profile_pose(_cast_layer.position)
		interior.reflect_flame(flame, profile)
		glass.flame = flame
	interior.present(t, mains, not broken, flash, sweep, _flare, level)
	drape.present(t, self, flash, sweep)
	glass.paint_window(open, lit, sweep, flash, _flare, _now)


func _contact(actor: Node2D, point: Vector2) -> String:
	if not actor or not actor.visible or not Rect2(Vector2.ZERO, SIZE).has_point(point):
		return ""
	if drape.covers(point):
		return ""
	var material_name: String = actor.contact(
		actor.transform.affine_inverse() * (point - _cast_layer.position)
	)
	if material_name.is_empty() or material_name == "body":
		return material_name
	return "" if _blocks_prop(point) else material_name


# The same stops and rails mask held objects and the telephone on its desk.
func _blocks_prop(point: Vector2) -> bool:
	if point.y >= 85.9 or glass.blocks_rail(point):
		return true
	var y: float = point.y + glass._rise
	return glass.index in [1, 5, 8, 11, 12, 17, 18, 20, 21] and y >= 27. and y <= 30.1


func is_visible_at(actor: Node2D, point: Vector2) -> bool:
	return _contact(actor, point) == "body"


func strike(point: Vector2) -> String:
	var kind := "glass"
	var prop: Vector2 = point - interior.offset
	var target := _contact(mark, point)
	var tenant := _contact(guest, point)
	if target == "body":
		ember.drop(mark, _now, false)
		_dead = mark
		kind = "mark"
	elif tenant == "body":
		_dead = guest
		kind = "decoy" if role in ["guard", "target"] else "body"
	elif glass.cut_cord(point, _now):
		return "rope"
	elif drape.strike(point, _now):
		return "curtain"
	elif target == "ash":
		ember.drop(mark, _now, true)
		kind = "ash"
	elif ember and not _blocks_prop(point) and ember.hit(point - _cast_layer.position):
		ember.shatter()
		kind = "ash"
	elif target == "receiver" or tenant == "receiver":
		var caller = mark if target == "receiver" else guest
		caller.drop_receiver(point - _cast_layer.position)
		kind = "metal"
	elif not tenant.is_empty():
		kind = tenant
		guest.strike_accessory(kind)
	elif not _blocks_prop(point) and interior.strike_phone(prop):
		kind = "metal"
	elif not broken and interior.hits_lamp(prop):
		broken = true
		kind = "lamp"
	elif prop.distance_to(interior.cage) < 11.:
		interior.break_cage()
		kind = "metal"
	elif prop.distance_to(interior.poster) < 10.:
		interior.break_poster()
		kind = "wood"
	if _dead and _down < 0.:
		_down = _now
	if kind == "glass" and tenant.is_empty() and point.y >= 88. - open * Glass.LIFT:
		kind = "wood"
	if point.y < 88. - open * Glass.LIFT:
		glass.crack(point)
	return kind
