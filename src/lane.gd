extends RefCounted
const WELL := Vector2(-2.0,1.12)
const GATE := Vector2(0,6.25)
const TIMBER := Vector2(1.68,-4.57)
const MIN_Y := -7.83
const MAX_Y := 6.95
const ANGLE := .366519143

static func limit(pos:Vector2) -> Vector2:
	var p := pos.clamp(Vector2(-2.56,MIN_Y),Vector2(2.47,MAX_Y))
	# Leave room for the market, rail, well and flag poles.
	if p.y < -2.30 and p.y > -7.16:
		p.x = maxf(p.x,-2.14)
	for circle in [Vector3(-2,1.12,1.42), Vector3(-1.533,-2.491,.408), Vector3(1.68,-4.57,.69), Vector3(2.9,-6.05,1.56)]:
		var diff := p-Vector2(circle.x,circle.y)
		var d := diff.length()
		if d<circle.z:
			p += (diff/d if d>.00001 else Vector2.RIGHT)*(circle.z-d)
	return p.clamp(Vector2(-2.56,MIN_Y),Vector2(2.47,MAX_Y))

static func direction(delta:Vector2) -> Vector2:
	return Vector2(delta.x,-delta.y/sin(deg_to_rad(44.0))).rotated(ANGLE).normalized()*delta.limit_length().length()
