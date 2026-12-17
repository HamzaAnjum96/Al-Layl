@tool
extends "res://src/batch/plane.gd"
## Each vessel's painted profile, including open handles, is its hit mask.
const AMPHORA = [
	-15,0,-20,-9,-28,-42,-27,-53,-23,-61,-11,-72,-12,-80,-18,-85,-18,-90,
	18,-90,18,-85,12,-80,11,-72,23,-61,27,-53,28,-42,20,-9,15,0]
const HANDLE = [
	10,-79,21,-81,31,-77,34,-68,31,-56,24,-47,21,-54,27,-61,28,-70,23,-75,10,-73]
const JAR = [
	-14,0,-14,-5,-23,-16,-29,-34,-28,-49,-23,-61,-11,-72,-12,-80,-17,-85,-17,-90,
	17,-90,17,-85,12,-80,11,-72,23,-61,28,-49,29,-34,23,-16,14,-5,14,0]
const URN = [
	-16,0,-16,-4,-12,-8,-22,-17,-32,-42,-32,-54,-26,-66,-14,-76,-14,-79,
	-23,-82,-23,-86,-17,-87,-9,-93,-4,-93,-2,-99,2,-99,4,-93,9,-93,17,-87,23,-86,
	23,-82,14,-79,14,-76,26,-66,32,-54,32,-42,22,-17,12,-8,16,-4,16,0]
@export_enum("Violet", "Amber") var glaze := 0:
	set(value):
		glaze = value
		queue_redraw()
@export var urn := false:
	set(value):
		urn = value
		queue_redraw()
var at:Vector2:
	get:return position
var broken := false
var projected := false

func _profile() -> Array:
	if urn:return URN
	return JAR if glaze else AMPHORA

func contour() -> PackedVector2Array:
	return pts(_profile())

func strike(point:Vector2) -> String:
	if broken:return ""
	var local := transform.affine_inverse()*point
	var hit := Geometry2D.is_point_in_polygon(local,contour())
	if not hit and not urn and not glaze:
		hit = Geometry2D.is_point_in_polygon(V(absf(local.x),local.y),pts(HANDLE))
	if not hit:return ""
	broken = true
	queue_redraw()
	return "pot"

func reset() -> void:
	broken = false
	queue_redraw()

func _paint_plane() -> void:
	# Cobalt and amber slip over dark earthenware. The extra amber rim
	# cast by a nearby flame is drawn separately, so it can be put out.
	var rim := "ffc271" if glaze else "c4cfed"
	var side := "ce6744" if glaze else "5773aa"
	var clay := "953847" if glaze else "30427b"
	var dark := "421833" if glaze else "17163d"
	var bronze := "ed9853" if glaze else "7c9ece"
	if broken:
		_shards(dark,clay,side,rim)
		return
	if not projected:
		p("170f369c",[-17,-2,17,-5,91,6,63,13,4,4])
	p("130d2cb5",[-31,1,-15,-4,18,-4,35,1,15,4,-17,5])
	p("0e0a23dc",[-19,-2,12,-3,19,1,9,2,-15,2])
	if not urn and not glaze:
		for s in [-1,1]:
			var handle := PackedVector2Array()
			for q in pts(HANDLE):
				handle.append(V(s*q.x,q.y))
			fill_shape(handle,Color(dark))
			p(side,[s*11,-79,s*21,-81,s*30,-77,s*33,-68,s*26,-75,s*20,-77,s*11,-76])
			p(rim,[s*17,-80,s*21,-81,s*30,-77,s*22,-79])
	var profile := _profile()
	g(clay,dark,profile,0)
	if urn:
		_lidded(dark,clay,side,rim,bronze)
	else:
		_open(dark,clay,side,rim,bronze)
	# A grounded foot ring with a small reflection from below.
	p(dark,[-14,-5,14,-5,14,0,-14,0])
	p(side,[-14,-5,10,-5,-11,-3,-14,-1])
	p("100a2e92",[-13,-1,12,-1,21,1,-10,1])
	p("ff994868",[8,-4,14,-4,14,-1,3,-2])

func _lidded(dark:String,clay:String,side:String,rim:String,bronze:String) -> void:
	g(side,clay,[-14,-76,14,-76,27,-63,31,-48,18,-25,11,-14,-12,-8,-22,-17,-32,-42,-32,-54,-26,-66])
	p(dark,[3,-75,14,-76,26,-66,32,-54,32,-42,22,-17,12,-8,-6,-13,6,-22,15,-47,13,-60])
	p(side,[-22,-17,-32,-42,-32,-54,-26,-66,-14,-76,-4,-76,-14,-59,-16,-40,-12,-10])
	p(bronze,[-32,-44,-32,-54,-26,-66,-14,-76,-9,-76,-22,-62])
	p(rim,[-32,-54,-26,-66,-14,-76,-22,-66])
	p("ffbd6585",[32,-51,32,-42,22,-17,14,-10,25,-36])
	p(dark,[-23,-86,23,-86,23,-82,14,-79,12,-75,-14,-75,-14,-79,-23,-82])
	p(side,[-23,-86,23,-86,23,-83,-23,-83])
	p(rim,[-23,-86,14,-86,-22,-84])
	p(bronze,[-17,-87,-9,-93,-4,-93,-2,-99,2,-99,4,-93,8,-93,13,-87,3,-87,-2,-92])
	p(rim,[-17,-87,-9,-93,-4,-93,-2,-99,-2,-92])
	g("304464","171539",[-32,-55,32,-55,32,-42,30,-37,-30,-37,-32,-42],0)
	l(bronze,[-31,-55,31,-55],1.9)
	l(bronze,[-30,-37,30,-37],1.8)
	for x in [-27,-17,9,22]:
		p(bronze,[x-4,-46,x,-50,x+4,-46,x,-42])
		p(dark,[x-2,-46,x,-48,x+2,-46,x,-44])
	star(rim,-4,-46,12.)
	star(clay,-4,-46,6.9)
	p(bronze,[-18,-15,13,-15,9,-13,-16,-13])

func _open(dark:String,clay:String,side:String,rim:String,bronze:String) -> void:
	# Distinguish the blue amphora's straight taper from the convex jar.
	if glaze:
		p(side,[-14,-5,-23,-16,-29,-34,-28,-49,-23,-61,-11,-72,-12,-80,-1,-81,
			-3,-69,-11,-58,-15,-45,-14,-19,-9,-8])
		p(dark,[2,-75,12,-81,11,-72,23,-61,28,-49,29,-34,23,-16,14,-5,5,-5,16,-42])
		p(bronze,[-29,-34,-28,-49,-23,-61,-11,-72,-8,-72,-20,-56,-24,-32,-16,-13,-23,-18])
		p("d46b4990",[23,-61,28,-49,29,-34,23,-16,14,-5,23,-28,25,-48])
	else:
		p(side,[-16,-2,-24,-29,-28,-44,-26,-55,-22,-61,-11,-72,-12,-81,-1,-81,-3,-69,-11,-58,-15,-45,-10,-4])
		p(dark,[3,-75,12,-81,11,-72,23,-61,28,-45,20,-9,15,0,9,0,16,-48])
		p(bronze,[-27,-42,-27,-53,-23,-61,-11,-72,-8,-72,-21,-56])
		p("724775",[27,-53,28,-42,20,-9,16,-4])
	p(rim,[-25,-56,-23,-61,-11,-72,-13,-68])
	p(dark,[-17,-85,17,-85,11,-80,-11,-79])
	p(bronze,[-17,-90,17,-90,17,-86,-17,-86])
	p(dark,[-14,-89,14,-89,11,-87,-11,-87])
	p(rim,[-17,-90,-3,-90,-13,-88,-17,-87])
	p(bronze,[-11,-73,11,-73,11,-71,-11,-71])
	p(dark,[-27,-51,27,-51,27,-38,-27,-38])
	for y in [-51,-38]:
		l(bronze,[-27,y,26,y],1.8)
		p(rim,[-26,y-1,-6,y-1,-17,y+1,-26,y+1])
	if glaze:
		# Stamped clay slip, foreshortened at the edges.
		for x in [-22,-12,-1,11,21]:
			var width := 3.1 if absf(x)>15 else 4.5
			p(bronze,[x-width,-45,x,-50,x+width,-45,x,-40])
			p(clay,[x-1.7,-45,x,-47,x+1.7,-45,x,-43])
		p("823045aa",[-28,-34,28,-34,26,-30,-27,-31])
		p("d57b46",[-27,-34,19,-34,12,-33,-26,-32])
		p("ffb959",[-23,-34,-15,-34,-24,-32])
	else:
		for x in [-24,-14,-4,6,16]:
			p("78a9ce",[x-3,-48,x+2,-48,x+5,-43,x+8,-48,x+11,-48,x+5,-40])
		p("64c3cd",[-13,-51,-6,-58,2,-51,-5,-47])
		p("64c3cd",[-13,-38,-6,-28,2,-38,-6,-42])
		p(rim,[-11,-44,-6,-51,-1,-44,-6,-37])
		p(dark,[-8,-44,-6,-47,-4,-44,-6,-41])

func _shards(dark:String,clay:String,side:String,rim:String) -> void:
	p("170f369c",[-47,2,-28,-3,24,-1,62,4,13,7,-25,5])
	p(dark,[-22,-21,-6,-15,3,-27,8,-11,21,-20,14,0,-14,0])
	p(clay,[-22,-21,-6,-15,2,-6,12,-11,14,0,-14,0])
	p(side,[-22,-21,-9,-13,-4,0,-14,0])
	p(rim,[-22,-21,-7,-13,2,-6,-13,-14])
	p(clay,[-48,3,-33,-11,-23,5])
	p(side,[-48,3,-33,-11,-40,4])
	p(dark,[24,3,31,-6,44,-6,58,3])
	p(side,[26,1,44,-5,58,3])
	p(rim,[24,0,44,-6,34,0])
	p(clay,[3,5,8,0,20,4])
