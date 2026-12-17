extends Node2D
## Sedan coordinates use the front bumper for X and the road for Y.
## Collision follows the lean of the chassis when a tyre loses pressure.
const INK := Color("100f25")
const NIGHT := Color("211830")
const DEEP := Color("0b0b1d")
const BRONZE := Color("934451")
const SUN := Color("ffba66")
const CREAM := Color("ffdf89")
const AXLES := [Vector2(116,-24),Vector2(282,-24)]
const LIGHTS := [Vector2(12,-59),Vector2(50,-59)]
const SHELL := [0,-37,6,-74,76,-84,106,-120,132,-126,228,-124,270,-84,331,-79,344,-68,345,-28,316,-23,78,-16,17,-30]
const PANES := [
	[78,-84,110,-118,145,-118,121,-81],
	[130,-81,154,-117,193,-116,196,-81],
	[204,-81,201,-116,225,-115,258,-81]
]
const BONNET := [3,-78,135,-84,146,-42,78,-39,69,-49,3,-49]
var disabled := false
var _clock := 0.
var _spin := 0.
var _chassis := Transform2D.IDENTITY
var _flatten := Vector2.ZERO
var _flat := [false,false]
var _out := [false,false]
var _punctures := PackedVector2Array()
var _shattered := [Vector2.INF,Vector2.INF,Vector2.INF]
var _burning := false
var _vent := Vector2.ZERO

func reset() -> void:
	disabled = false
	_burning = false
	_flat.fill(false)
	_flatten = Vector2.ZERO
	_chassis = Transform2D.IDENTITY
	_out.fill(false)
	_punctures.clear()
	_shattered.fill(Vector2.INF)
	_clock = 0.
	_spin = 0.
	queue_redraw()

func update_scene(time:float, speed:float) -> void:
	var dt := maxf(0.,time-_clock)
	_clock = time
	if not _burning and not disabled and is_zero_approx(speed):return
	_spin = fposmod(_spin+speed*dt/24.,TAU)
	for i in 2:
		if _flat[i]:_flatten[i] = move_toward(_flatten[i],9.,dt*49.)
	var axle:Vector2 = AXLES[0]
	_chassis = Transform2D(atan2(_flatten.y-_flatten.x,166.),Vector2.ZERO)
	_chassis.origin = axle + Vector2.DOWN*_flatten.x - _chassis*axle
	queue_redraw()

func _points(a:Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0,a.size(),2):out.append(Vector2(a[i],a[i+1]))
	return out

func _nearest(p:Vector2, pair:Array) -> int:
	return 0 if p.distance_squared_to(pair[0]) < p.distance_squared_to(pair[1]) else 1

func _pane(p:Vector2) -> int:
	for i in PANES.size():
		if Geometry2D.is_point_in_polygon(p,_points(PANES[i])):return i
	return -1

func hit(p:Vector2) -> String:
	var local := _chassis.affine_inverse()*p
	var i := _nearest(local,AXLES)
	var tyre := (local - Vector2(AXLES[i]))/Vector2(25.,26.-_flatten[i])
	if tyre.length_squared()<=1.:return "wheel"
	if not Geometry2D.is_point_in_polygon(local,_points(SHELL)):return ""
	if local.distance_to(LIGHTS[_nearest(local,LIGHTS)])<=13.:return "lamp"
	if _pane(local)>=0:return "glass"
	if Geometry2D.is_point_in_polygon(local,_points(BONNET)):return "engine"
	return "metal"

func damage(p:Vector2, part:String) -> void:
	var q := _chassis.affine_inverse()*p
	match part:
		"wheel":
			_flat[_nearest(q,AXLES)] = true
			disabled = true
		"engine":
			_vent = Vector2(clampf(q.x,42.,96.),-80.)
			_burning = true
			disabled = true
			_punctures.append(q)
		"lamp":
			_out[_nearest(q,LIGHTS)] = true
		"glass":
			var i := _pane(q)
			if i>=0:_shattered[i] = q
		"metal":
			_punctures.append(q)
	queue_redraw()

func _cut(c:Color, a:Array) -> void:
	draw_colored_polygon(_points(a),c)

func _wash(a:Array, colors:Array) -> void:
	draw_polygon(_points(a),PackedColorArray(colors))

func _disc(p:Vector2, r:float, c:Color) -> void:
	draw_circle(p,r,c,true,-1.,false)

func _wheel(i:int) -> void:
	var axle:Vector2 = AXLES[i]
	var squish := _flatten[i]
	var centre := axle + Vector2.DOWN*squish
	var compression := (24.-squish)/24.
	draw_set_transform(centre,0.,Vector2(.935,compression))
	_disc(Vector2.ZERO,24.,DEEP)
	_disc(Vector2(-3,0),23.8,Color("20162b"))
	draw_arc(Vector2(-3,0),23.7,PI*.87,PI*1.44,18,BRONZE,1.25,false)
	draw_arc(Vector2(-3,0),23.4,.035,1.7,18,Color("151024"),1.65,false)
	if squish>0.:
		var base := 22.-squish
		_cut(Color("181225"),[-19,base,-9,base-5,10,base-5,17,base,21,22,18,24,-22,24,-24,22])
	# The hub stays circular even when the tyre collapses.
	draw_set_transform(centre+Vector2(1.2,0.),0.,Vector2(.82,1.))
	_disc(Vector2.ZERO,14.4,INK)
	_disc(Vector2.ZERO,13.,BRONZE)
	_disc(Vector2(-.4,1.),10.7,Color("372037"))
	for j in 5:
		var start := _spin+TAU*j*.2
		draw_arc(Vector2.ZERO,11.,start,start+.46,4,Color("c46056"),1.26,false)
	_disc(Vector2.ZERO,8.3,Color("9f5154"))
	_cut(Color("db795a"),[-8,-2,-6,-6,-1,-8,6,-5,8,-2,1,-3,-5,-1])
	_cut(Color("471e36"),[-7,4,1,1,7,3,3,7,-4,7])
	draw_arc(Vector2.ZERO,12.6,3.24,4.54,16,SUN,1.25,false)

func _windows() -> void:
	_cut(Color("50263b"),[68,-82,107,-121,131,-126,228,-124,279,-79])
	_cut(SUN,[68,-82,105,-121,131,-126,229,-124,251,-101,227,-118,113,-117,76,-80])
	_cut(CREAM,[79,-94,105,-121,130,-126,226,-124,132,-122,107,-118])
	_cut(INK,[79,-83,111,-119,226,-117,267,-79])
	for i in PANES.size():
		var glass := _points(PANES[i])
		if _shattered[i]!=Vector2.INF:
			draw_colored_polygon(glass,DEEP)
			var point:Vector2 = _shattered[i]
			for j in 4:
				var a := glass[j]
				var b := glass[(j+1)%4]
				var tip := a.lerp(b,.26 if j%2 else .56)
				if absf((tip-a).cross(point-a))<2.:continue
				var shard := PackedVector2Array([a,tip,a.lerp(point,.31)])
				draw_colored_polygon(shard,Color("844255"))
				var fracture := PackedVector2Array([tip,tip.lerp(point,.31),a.lerp(tip,.74).lerp(point,.55),point])
				draw_polyline(fracture,Color("b46558"),.61,false)
				draw_line(point.lerp(b,.2),point.lerp(b,.44),Color("704252"),.54,false)
			_disc(point,3.9,INK)
			draw_arc(point,3.4,.66,2.96,7,Color("ad7057"),.8,false)
		elif i==0:
			_wash(PANES[i],[Color("955063"),Color("52304a"),Color("311e39"),Color("5c2d41")])
			_cut(Color("ec816158"),[80,-84,111,-118,120,-118,87,-84])
			_cut(Color("ee925958"),[111,-82,141,-118,144,-118,120,-81])
		elif i==1:
			_wash(PANES[i],[Color("492138"),Color("271935"),Color("161329"),Color("2a1933")])
			_cut(Color("77365190"),[152,-81,174,-116,184,-116,161,-81])
			_cut(Color("3b213d"),[131,-81,154,-116,158,-116,140,-81])
		else:
			_wash(PANES[i],[Color("21132c"),Color("191529"),Color("321b39"),Color("613047")])
			_cut(Color("ca645738"),[214,-81,230,-107,237,-101,226,-81])
	_cut(Color("ad5350"),[192,-117,198,-117,202,-78,196,-78])
	_cut(Color("e99461"),[196,-117,198,-117,202,-78,200,-78])
	_cut(SUN,[119,-79,146,-118,152,-118,128,-79])
	_cut(BRONZE,[226,-117,231,-117,269,-80,263,-80])
	_cut(Color("ffbe69"),[225,-120,230,-119,265,-84,260,-84])

func _body() -> void:
	# Long bonnet and thin horizontal shoulder line.
	_cut(NIGHT,[6,-74,79,-85,269,-84,333,-79,341,-72,342,-36,318,-24,62,-22,5,-37])
	_wash([6,-74,80,-85,130,-82,70,-71],[SUN,Color("d57154"),Color("853b43"),Color("ef995f")])
	_cut(CREAM,[6,-74,79,-86,96,-85,64,-80,37,-77])
	_cut(BRONZE,[83,-84,123,-82,68,-73,54,-74])
	_cut(Color("faab60"),[68,-74,125,-82,270,-85,335,-78,268,-79,70,-69])
	_cut(CREAM,[65,-74,125,-82,275,-84,132,-80,72,-71])
	_wash([69,-70,340,-75,341,-34,70,-29],[Color("301831"),Color("1b152d"),Color("120f25"),Color("21152c")])
	_cut(Color("462040"),[73,-70,202,-75,333,-77,310,-74,112,-70,69,-65])
	_cut(INK,[71,-39,107,-42,325,-46,339,-50,336,-34,72,-28])
	# Door seams, handles, rear fin and chrome sill.
	_cut(DEEP,[146,-72,148,-72,151,-35,150,-35])
	_cut(DEEP,[199,-76,201,-76,207,-33,205,-33])
	_cut(DEEP,[267,-77,269,-77,261,-47,257,-45])
	for x in [186,248]:
		_cut(Color("994255"),[x-6,-68,x+7,-68,x+6,-65,x-6,-65])
		_cut(Color("ffb269"),[x-6,-68,x+7,-68,x+5,-67,x-6,-67])
	_cut(Color("5d2942"),[283,-78,337,-78,341,-74,340,-60,332,-72])
	_cut(Color("db3340"),[328,-69,342,-70,343,-55,332,-55])
	_cut(Color("ff9452"),[330,-68,341,-69,341,-66,331,-66])
	_cut(Color("903f50"),[66,-34,338,-41,337,-38,69,-30])
	_cut(BRONZE,[312,-42,345,-43,345,-31,314,-28])
	_cut(SUN,[312,-42,345,-43,345,-39,313,-38])
	_cut(Color("573248"),[67,-34,90,-35,89,-26,67,-24])
	# Wing mirror.
	_cut(INK,[132,-79,137,-85,146,-86,151,-82,147,-77,137,-78,130,-75])
	_cut(BRONZE,[136,-85,147,-86,149,-83,135,-83])
	_cut(SUN,[134,-84,137,-86,147,-86,136,-85])
	for axle in AXLES:
		draw_arc(axle,26.7,PI,TAU,28,DEEP,4.,false)
		draw_arc(axle,28.7,3.36,4.88,16,Color("713248"),1.6,false)
		draw_arc(axle,28.8,4.04,4.7,10,Color("c05a4c"),.95,false)

func _front() -> void:
	_cut(INK,[5,-74,67,-71,69,-33,0,-41])
	_cut(DEEP,[7,-69,63,-66,64,-43,3,-50])
	_cut(CREAM,[5,-75,69,-73,69,-70,5,-72])
	_cut(Color("bd5d4b"),[4,-50,67,-47,69,-42,3,-47])
	for i in 6:
		var x := 24+i*2
		draw_line(Vector2(x,-69),Vector2(x-1,-48),Color("985050"),1.,false)
	_cut(SUN,[22,-70,38,-69,38,-67,23,-68])
	_cut(Color("8e4150"),[0,-46,71,-40,85,-40,84,-30,67,-30,1,-37])
	_cut(CREAM,[0,-46,66,-42,85,-42,85,-38,68,-38,0,-43])
	_cut(Color("ff9b47"),[69,-57,81,-58,80,-54,69,-54])
	for i in 2:
		var c:Vector2 = LIGHTS[i]
		for shift in [-4.5,5.]:
			var p := c+Vector2(shift,-1. if i==0 else 0.)
			var b := _chassis*Transform2D(0.,Vector2(.61,1.),0.,p)
			draw_set_transform_matrix(b)
			_disc(Vector2.ZERO,8.5,Color("9e4551"))
			_disc(Vector2.ZERO,7.55,DEEP)
			if _out[i]:
				_cut(BRONZE,[-4,-3,-3,-7,0,-6,5,-4,1,-5,-3,0])
			else:
				_disc(Vector2.ZERO,6.64,Color("ff963a"))
				_disc(Vector2(-.5,-.32),5.28,CREAM)
				_disc(Vector2(-1.,-.2),3.32,Color("ffedac"))
		draw_set_transform_matrix(_chassis)
		if not _out[i]:
			for j in 5:
				_disc(c,23.-float(j)*3.,Color(1.,.48,.13,.032))

func _smoke() -> void:
	for i in 8:
		var u := fposmod(_clock*.65+float(i)/8.,1.)
		var p := _chassis*(_vent+Vector2(0,-4.)) + Vector2(35.*u+6.*sin(5.*u+i),-116.*u)
		draw_set_transform(p,1.2*sin(i+u),Vector2.ONE*(.22+u))
		_cut(Color(.12,.09,.2,.69*(1.-u)),[-20,1,-13,-13,7,-18,23,0,12,14,0,11,-10,14])

func _draw() -> void:
	_cut(Color("26153889"),[18,-12,274,-26,474,-7,517,16,270,10,53,0])
	_cut(Color("1b13328a"),[12,-13,296,-21,384,-5,295,1,67,-3])
	_cut(Color("140d26c0"),[27,-14,293,-21,330,-2,268,2,98,1])
	_disc(Vector2(48,-32),21.,DEEP)
	_disc(Vector2(234,-33),21.,DEEP)
	draw_set_transform_matrix(_chassis)
	_cut(Color("0a0c23"),[15,-52,325,-49,326,-22,74,-16,12,-30])
	draw_set_transform(Vector2.ZERO)
	for i in 2:
		if not _out[i]:
			var p := _chassis*Vector2(LIGHTS[i])
			var x := p.x
			var y := p.y
			var end := Color("ffba5b00")
			var lit := Color("ffe09338")
			_wash([x-228,14,x,y-4,x,y+4,x-110,17],[end,lit,lit,end])
			_wash([x-227,14,x-91,-6,x-44,-1,x-110,17],[end,lit,Color("ffb94739"),end])
	draw_set_transform_matrix(_chassis)
	_windows()
	_body()
	_front()
	for p in _punctures:
		var centre := _chassis*p
		draw_set_transform(centre,_chassis.get_rotation()+cos(p.x)*1.65)
		_cut(BRONZE,[-6,5,-2,-1,-1,-7,2,-3,6,-2,2,1,2,7,-1,3])
		draw_arc(Vector2(.4,.7),3.9,.13,2.65,9,SUN,1.25,false)
		_disc(Vector2.ZERO,3.45,DEEP)
	for i in 2:_wheel(i)
	if _burning:_smoke()
	draw_set_transform(Vector2.ZERO)
