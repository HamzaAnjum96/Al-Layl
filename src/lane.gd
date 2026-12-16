extends RefCounted
## World coordinates are metres east and north. The artist's build exports
## half-extents and rotation of each obstruction alongside the depth mesh.
const ANGLE := .785398163
const RADIUS := .31
# The camera-aligned limits leave a margin around the traveller at the
# edges of the projected artwork, including on tall portrait displays.
const EDGE := Vector2(10.8,19.95)
const ARCH := Vector2(7.74,-5.09)
const HOUSE := Vector2(-4.65,4.57)
const COLS := 541
const ROWS := 793
var shapes: Array = []
var field: PackedByteArray

func _init() -> void:
	var layout: Array = JSON.parse_string(FileAccess.get_file_as_string("res://art/field.json"))
	for item in layout:
		var centre := Vector2(item[1],item[2])
		var half := Vector2(item[3],item[4])
		shapes.append([centre,half,float(item[5]),half.length()+RADIUS,item[0]])
	field = FileAccess.get_file_as_bytes("res://art/surface.gz").decompress_dynamic(4194304,FileAccess.COMPRESSION_GZIP)
	assert(field.size()==COLS*ROWS*5)

func _cell(p: Vector2) -> Vector2:
	return ((p+Vector2(22.5,33.0))*12.0).clamp(Vector2.ZERO,Vector2(COLS-1.001,ROWS-1.001))

func height(p: Vector2) -> float:
	var uv := _cell(p)
	var i := (int(uv.y)*COLS+int(uv.x))*2
	var frac := uv-uv.floor()
	var near_h := lerpf(field.decode_s16(i),field.decode_s16(i+2),frac.x)
	i += 2*COLS
	var sand := .001*lerpf(near_h,lerpf(field.decode_s16(i),field.decode_s16(i+2),frac.x),frac.y)
	# The rug and the two shallow steps are raised above the bare terrain.
	var entry := absf(p.x+5.12)
	var rug := .069*(1.-smoothstep(.61,.74,entry))*(1.-smoothstep(1.02,1.14,absf(p.y-.95)))
	var step := (1.-smoothstep(1.04,1.20,entry))*smoothstep(1.52,1.68,p.y)*(1.-smoothstep(2.29,2.47,p.y))
	return sand+maxf(rug,step*lerpf(.13,.17,smoothstep(1.79,1.97,p.y)))

func light(p: Vector2) -> Vector3:
	var uv := _cell(p).round()
	var i := COLS*ROWS*2 + (int(uv.y)*COLS+int(uv.x))*3
	return Vector3(field[i],field[i+1],field[i+2])/255.

func sandy(p: Vector2) -> bool:
	return not Rect2(-5.87,-.22,1.52,2.74).has_point(p)

func point(p: Vector2) -> Vector3:
	return Vector3(p.x,height(p),-p.y)

func bounds(pos: Vector2) -> Vector2:
	return pos.rotated(-ANGLE).clamp(-EDGE,EDGE).rotated(ANGLE)

func slope(pos:Vector2) -> Vector2:
	var dx := Vector2(.092,0)
	var dy := Vector2(0,.092)
	return Vector2(height(pos+dx)-height(pos-dx),height(pos-dy)-height(pos+dy))/.184

func limit(pos:Vector2, fallback := Vector2.INF) -> Vector2:
	var p := bounds(pos)
	for pass_id in 5:
		var origin := p
		for shape in shapes:
			var v: Vector2 = p-shape[0]
			if v.length_squared()>shape[3]*shape[3]: continue
			var half: Vector2 = shape[1]
			if half.y == 0.0:
				var away := Vector2.RIGHT if v.is_zero_approx() else v.normalized()
				p = shape[0]+away*(half.x+RADIUS)
				continue
			var a: float = shape[2]
			var q := v.rotated(-a)
			var gap := q-q.clamp(-half,half)
			if gap.length_squared()>=RADIUS*RADIUS: continue
			if gap.is_zero_approx():
				# Also make invalid spawn points recoverable after a layout change.
				var dist := half-q.abs()
				if dist.x<dist.y: q.x=(half.x+RADIUS)*(-1 if q.x<0 else 1)
				else: q.y=(half.y+RADIUS)*(-1 if q.y<0 else 1)
			else:
				q += gap.normalized()*(RADIUS-gap.length())
			p = shape[0]+q.rotated(a)
		p = bounds(p)
		if origin.is_equal_approx(p): return p
	# Projection can oscillate in acute corners, particularly at the map edge.
	# Keep the last valid substep rather than leaving the feet inside a wall.
	return fallback if fallback.is_finite() else p

func walk(start:Vector2, delta:Vector2) -> Vector2:
	# Keep thin posts solid even after a long frame, slide along angled walls.
	var parts := maxi(1,ceili(delta.length()/.13))
	var p := start
	for i in parts:
		p = limit(p+delta/parts,p)
	return p

static func direction(delta:Vector2) -> Vector2:
	return Vector2(delta.x,-delta.y/sin(deg_to_rad(35.26439))).rotated(ANGLE).normalized()*delta.limit_length().length()
