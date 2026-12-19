extends Node2D
## Illustration-space impacts for a fixed-view scene.
## Fragments keep their individual launch conditions. Sampling their arcs at
## impact age keeps slow motion, camera zoom and variable frame rates in sync.

@export var ground_y := 685.
@export_range(0,64,1) var mote_count := 24
@export_range(0.,2.,.1) var wind := .8

# 48-unit cells with an inset keep adjacent art separate through mip reduction.
const FRAGMENTS = preload("res://src/vehicle/fragments.svg")
const CELLS := {
	"sheet":0, "scrap":2, "seal":3, "slice":6,
	"leaf":7, "cloth":8, "sliver":9, "chip":10, "steel":10
}
const Fixture = preload("res://src/props/load.gd")
const Vessel = preload("res://src/props/pot.gd")
const GLASS_CUTS := [4, 13, 14]
const AMBER_CUTS := [5, 15, 16]
const COBALT_CUTS := [17, 18, 19]
const MAX_HITS := 8
const IVORY := Color("fff6c9")
const SUN := Color("ffd571")
const EMBER := Color("ff823e")
const SEA := Color("9fe8ff")

# Each layer specifies the cutout, count, launch speed and nominal size.
const SPRAY := {
	"wood": [["sliver",8,264,10],["chip",4,179,5]],
	"crate": [["sliver",8,266,9],["chip",9,212,5]],
	"stone": [["chip",7,256,7],["spark",5,273,4]],
	"rope": [["fiber",8,274,17],["fiber",3,316,8]],
	"metal": [["spark",16,408,6],["steel",5,219,5]],
	"pot": [["clay",10,243,17],["clay",7,265,8]],
	"newsprint": [["scrap",9,205,9]],
	"paper": [["sheet",6,259,19],["scrap",7,315,8],["seal",1,95,9]],
	"glass": [["glass",9,246,17],["glass",8,315,8]],
	"water": [["drop",14,264,6],["drop",10,357,3]],
	"body": [["cloth",10,168,9],["chip",3,106,3]],
	"lamp": [["glass",9,233,11],["spark",12,304,5]],
	"fruit": [["slice",5,179,12],["leaf",4,163,10],["juice",11,240,4]],
	"air": []
}
const PALETTES := {
	"chip": ["494680","6e66a3","998cc5","2d2858"],
	"steel": ["9e9caf","4a4164","e4cec3"],
	"cloth": ["1e1635","4a2854","302042"],
}

class Fragment:
	var style: String
	var cell: int
	var tint: Color
	var velocity: Vector2
	var size: float
	var phase: float
	var spin: float
	var gravity: float
	var life: float
	var contact := INF
	var rebound := 0.
	var ground := 0.

	# Compute the positive root of y = v*t + g*t²/2, then the duration
	# of the first rebound. No frame-rate dependent collision stepping.
	func land_on(distance: float, restitution: float) -> void:
		ground = maxf(0.,distance-size*.17)
		var speed := sqrt(velocity.y*velocity.y+2.*gravity*ground)
		contact = (speed-velocity.y)/gravity
		rebound = 2.*speed*restitution/gravity
		life = maxf(life,contact+rebound+.64)

class Hit:
	var point: Vector2
	var kind: String
	var age := 0.
	var life := .45
	var phase: float
	var pieces: Array[Fragment] = []
	var floor_y: float

var _hits: Array[Hit] = []
var _rng := RandomNumberGenerator.new()
var _clock := 0.
var _wet := false
const Field = preload("res://src/lighting/light_map.gd")
var light_map: Field
var _halo := GradientTexture2D.new()
var _fog := GradientTexture2D.new()

# Remember the local prop instances once. A broken jar keeps its original
# profile, so even an overlapping pair can supply the correct glaze.
var _vessels: Array[Vessel] = []
var _lamps: Array[Fixture] = []

func _ready() -> void:
	if get_parent() is Node2D:
		_wet = "rain" in get_parent() and get_parent().rain
		for child in get_parent().find_children("*", "Node2D"):
			if child is Vessel: _vessels.append(child)
			if child is Fixture and child.kind=="lamp": _lamps.append(child)

func _broken_vessel(at: Vector2) -> Vessel:
	var world := to_global(at)
	for jar in _vessels:
		if not is_instance_valid(jar) or not jar.broken: continue
		var local := jar.to_local(world)
		if Rect2(-35.,-100.,70.,102.).has_point(local):
			return jar
	return null

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.,.14,.43,1.])
	ramp.colors = PackedColorArray([Color("fffacb"),Color("ffd782a8"),Color("ff954e44"),Color("ff623600")])
	_halo.gradient = ramp
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(.5,.5)
	_halo.fill_to = Vector2(1.,.5)
	_halo.width = 96
	_halo.height = 96
	var density := Gradient.new()
	density.offsets = PackedFloat32Array([0.,.54,.76,1.])
	density.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.9),Color(1,1,1,.5),Color.TRANSPARENT])
	_fog.gradient = density
	_fog.fill = GradientTexture2D.FILL_RADIAL
	_fog.fill_from = Vector2(.5,.5)
	_fog.fill_to = Vector2(1.,.5)
	_fog.width = 96
	_fog.height = 96
	reset()

func reset() -> void:
	_hits.clear()
	_clock = 0.
	_rng.seed = 6519
	queue_redraw()

func update_scene(dt:float, t:float) -> void:
	if mote_count==0 and _hits.is_empty(): return
	_clock = t
	for i in range(_hits.size()-1,-1,-1):
		_hits[i].age += dt
		if _hits[i].age >= _hits[i].life:
			_hits.remove_at(i)
	queue_redraw()

## Optionally pass a surface height for a balcony, dock, etc.
func burst(at:Vector2, kind:String, floor_y:=INF) -> void:
	var deck := ground_y if floor_y==INF else floor_y
	deck = maxf(deck, at.y)
	var clay := AMBER_CUTS
	var scale_factor := 1.
	var amber := false
	if kind == "lamp":
		# Match the actual suspension so a rooftop lens stays silver
		# regardless of weather. Sparks land on the fixture’s own deck.
		for lamp in _lamps:
			if not is_instance_valid(lamp) or not lamp.smashed: continue
			var apron: Node2D = lamp.get_parent()
			var stride := lamp.scale.abs()
			var local := (apron.to_local(to_global(at))-lamp.at).rotated(-lamp.angle)/stride
			if (local*Vector2(1.,.66)).length_squared()>34.*34.: continue
			amber = true
			scale_factor = stride.x
			if floor_y==INF:
				var foot := Vector2(lamp.at.x,lamp.floor_y)
				deck = maxf(at.y,to_local(apron.to_global(foot)).y)
			break
	if kind == "pot":
		var jar := _broken_vessel(at)
		if jar:
			if not jar.glaze: clay = COBALT_CUTS
			scale_factor = clampf(absf(jar.scale.x),.61,1.18)
			if floor_y == INF: deck = to_local(jar.global_position).y
	var hit := Hit.new()
	hit.point = at
	hit.floor_y = deck
	var spray := kind if SPRAY.has(kind) else "stone"
	hit.kind = "paper" if spray == "newsprint" else spray
	hit.phase = _rng.randf()*TAU
	match hit.kind:
		"water": hit.life = 1.38
		"crate", "lamp": hit.life = 1.06
		"stone", "pot": hit.life = .79
	for layer in SPRAY[spray]:
		for i in layer[1]:
			var f := Fragment.new()
			f.style = layer[0]
			# Assign one drawing per fragment for its whole flight and rebound.
			match f.style:
				"clay": f.cell = clay[i % clay.size()]
				"glass": f.cell = GLASS_CUTS[i % GLASS_CUTS.size()]
				"fiber": f.cell = 11 + i % 2
				_: f.cell = CELLS.get(f.style,0)
			f.phase = _rng.randf()*TAU
			f.spin = _rng.randf_range(5.,14.)*(-1. if i%2 else 1.)
			f.size = layer[3]*_rng.randf_range(.54,1.36)
			if f.style == "clay": f.size *= scale_factor
			if f.style=="glass" and amber: f.size *= 1.61*scale_factor
			var speed: float = layer[2]*_rng.randf_range(.56,1.24)
			var angle: float = ((i+_rng.randf())/layer[1]-.5)*4.05
			f.velocity = Vector2.UP.rotated(angle)*speed
			f.gravity = _rng.randf_range(495.,781.)
			f.life = _rng.randf_range(.45,.81)
			f.tint = SUN
			if PALETTES.has(f.style):
				var palette: Array = PALETTES[f.style]
				f.tint = Color(palette[_rng.randi()%palette.size()])
			match f.style:
				"spark":
					f.velocity = Vector2.from_angle(angle*1.46+hit.phase)*speed
					var spark_life := _rng.randf_range(.21,.51)
					f.gravity = 432.
					if f.velocity.y>0.: f.velocity.y *= .32
					f.land_on(deck-at.y,.42)
					f.life = minf(spark_life,f.contact+.13)
				"fiber":
					# Paired whips of thread spring sideways as tension releases.
					f.velocity.x = (1. if i%2 else -1.)*speed*(.75+.35*sin(f.phase))
					f.velocity.y = speed*(.16-.85*cos(angle))
					f.gravity = 375.
					f.life = .58+.10*sin(f.phase)
				"sheet", "scrap", "leaf":
					f.life = _rng.randf_range(1.32,2.19) if hit.kind=="paper" else .99
					f.gravity = 515. if hit.kind=="paper" else 234.
					f.velocity.y = -absf(f.velocity.y)*.83
					if hit.kind=="paper":
						f.land_on(deck-at.y,.04)
				"drop":
					f.gravity = 831.
					f.velocity = Vector2.UP.rotated(angle*.61)*speed
					f.velocity.x *= .63
					f.life = -2.*f.velocity.y/f.gravity
				"cloth": f.life *= .72
				"clay", "glass", "steel", "sliver", "chip", "seal", "slice":
					f.gravity *= 1.41
					f.land_on(deck-at.y,_rng.randf_range(.13,.32))
				"juice": f.life *= .68
			if f.style=="glass" and amber: f.style = "amber"
			hit.pieces.append(f)
			hit.life = maxf(hit.life,f.life)
	if _hits.size()>=MAX_HITS: _hits.pop_front()
	_hits.append(hit)
	queue_redraw()

func _draw() -> void:
	_air()
	for hit in _hits:
		match hit.kind:
			"air": _tracer(hit)
			"water": _splash(hit)
			"crate", "pot", "stone", "wood", "lamp": _dust(hit)
		if _wet:
			if hit.kind=="crate": _wash(hit)
			if hit.kind in ["metal","lamp","glass"]: _skate(hit)
		if hit.kind=="lamp": _snuff(hit)
		for f in hit.pieces:
			if hit.age<f.life: _piece(hit.point,hit.age,f)
		if hit.kind not in ["air","water","body"]: _flash(hit)
	draw_set_transform(Vector2.ZERO)

func _cut(color:Color, xy:Array) -> void:
	var points := PackedVector2Array()
	points.resize(xy.size() >> 1)
	for i in points.size(): points[i] = Vector2(xy[2*i],xy[2*i+1])
	draw_colored_polygon(points,color)

func _glow(at:Vector2, radius:float, alpha:float) -> void:
	var r := Vector2.ONE*radius
	draw_texture_rect(_halo,Rect2(at-r,r*2.),false,Color(Color.WHITE,alpha))

func _blade(a:Vector2, b:Vector2, width:float, tint:Color) -> void:
	if a.distance_squared_to(b)<.0001: return
	var tip := a.lerp(b,.34)
	var side := (b-a).normalized().orthogonal()*width
	draw_colored_polygon(PackedVector2Array([a,tip+side,b,tip-side]),tint)

func _air() -> void:
	# Slow dust motes hover above the quay. Low-contrast flecks over the
	# water catch moonlight. Each fades in and out without frame noise.
	for i in mote_count:
		var phase := float(i)*31.741
		var depth := .5+.5*sin(phase*.87)
		var x := fposmod(phase*27.4+wind*_clock*(8.+17.*depth),1660.)-30.
		var y := fposmod(phase*15.3-4.*_clock,630.)+105.
		var p := Vector2(x,y+8.*sin(.79*_clock+phase))
		var pulse := smoothstep(-.47,.94,sin(phase+_clock*(.53+depth*.61)))
		var alpha := (.28+.53*depth)*pulse*smoothstep(105.,216.,y)*smoothstep(0.,64.,735.-y)
		if alpha<.06: continue
		var warm := x>822. or y>531.
		var tint := IVORY if warm else SEA
		var radius := .61+depth*1.04
		if warm and depth>.68: _glow(p,9.,alpha*.62)
		draw_circle(p,radius,Color(tint,alpha),true,-1.,true)

func _tracer(h:Hit) -> void:
	var u := h.age/.27
	if u>=1.: return
	draw_set_transform(h.point,-.26+.09*sin(h.phase))
	var head := Vector2(746.*u,0.)
	_blade(head-Vector2(512,1),head,1.43,Color(IVORY,1.-u))
	_blade(head-Vector2(354,9),head-Vector2(88,4),.67,Color(SUN,.66*(1.-u)))
	_glow(head,17.,1.-u)

func _flash(h:Hit) -> void:
	var strong := h.kind=="metal" or h.kind=="lamp"
	var u := h.age/(.182 if strong else .115)
	if u>=1.: return
	var r := (44. if strong else 29.)*(1.-.61*u)
	if h.kind in ["paper","rope"]: r *= .59
	draw_set_transform(h.point,0.)
	_glow(Vector2.ZERO,r*2.92,1.-u)
	var fade := (1.-u)*(1.-u)
	_blade(Vector2(-2.*r,0.),Vector2(r*2.,0.),r*.088,Color(IVORY,fade))
	draw_set_transform(h.point,h.phase*.25)
	for i in 6:
		var d := Vector2.from_angle(i*TAU/6.)
		var reach := r*(.83+.41*sin(i*78.1+h.phase))
		_blade(d*(-r*.12),d*reach,reach*.106,Color(SUN,fade))
	draw_circle(Vector2.ZERO,r*.22,Color(IVORY,1.-u),true,-1.,true)

func _piece(origin:Vector2, age:float, f:Fragment) -> void:
	var u := age/f.life
	var flutter := f.style in ["sheet","scrap","leaf","fiber"]
	var drag := 2.29 if flutter else .81
	var touch := minf(age,f.contact)
	var bounce := clampf(age-f.contact,0.,f.rebound)
	var elapsed := touch+bounce*.41
	var p := origin+f.velocity*((1.-exp(-drag*elapsed))/drag)
	var roll := f.phase+elapsed*f.spin
	if flutter:
		p += Vector2(wind*42.*elapsed+14.*(sin(roll*.61)-sin(f.phase*.61)),6.*(cos(roll)-cos(f.phase)))
		roll = f.phase+.94*sin(roll*.57)
	if f.style=="fiber":
		roll = lerp_angle(f.velocity.angle(),roll,smoothstep(.04,.88,u))
	if f.contact<INF or f.style=="drop":
		p.y = origin.y+touch*(f.velocity.y+.5*f.gravity*touch)
		p.y -= .5*f.gravity*bounce*(f.rebound-bounce)
	else:
		p.y += .5*f.gravity*age*age
	# Settling rotates a shard onto the stone. Its shadow tightens as it falls.
	var landed := smoothstep(0.,.097,age-f.contact-f.rebound)
	roll = lerp_angle(roll,.12*sin(f.phase),landed)
	var fade := 1.-smoothstep(.71,1.,u)
	var size := f.size*(.75+.25*fade)
	if f.contact<INF and f.style!="spark" and size>3.:
		var near := 1.-smoothstep(0.,71.,origin.y+f.ground-p.y)
		if near>.02:
			draw_set_transform(Vector2(p.x+3.,origin.y+f.ground+f.size*.17),0.,Vector2(1.,.2))
			draw_circle(Vector2.ZERO,size*.68,Color(.021,.017,.127,near*.57*fade),true,-1.,true)
	var tint := Color(f.tint,fade)
	var white := Color(IVORY,fade)
	if f.style in ["spark","juice","drop"]:
		draw_set_transform(p)
		var direction := (f.velocity+Vector2.DOWN*f.gravity*age).normalized()
		if bounce>0.: direction = Vector2(direction.x,-absf(direction.y)).normalized()
		if f.style=="spark":
			var speed := (f.velocity+Vector2.DOWN*f.gravity*age).length()
			var trail := minf(age,.061)*speed*(1.-u)
			_glow(Vector2.ZERO,size*2.9,fade*.8)
			var tail := -direction*(trail+size*.7)
			_blade(tail,direction*size*.38,size*.227,Color(EMBER,fade))
			_blade(tail*.58,direction*size*.5,size*.137,white)
			# One reflected cut on the glaze when sparks skim wet stone.
			if _wet and p.y>origin.y+f.ground-23.:
				var gleam := fade*smoothstep(-23.,0.,p.y-origin.y-f.ground)
				draw_set_transform(Vector2(p.x,2.*(origin.y+f.ground)-p.y+5.))
				_blade(Vector2(-9.,1.),Vector2(6.,-1.),1.,Color(SUN,.71*gleam))
		else:
			var spray := white if f.style=="drop" else Color(EMBER,fade)
			_blade(-direction*size,direction*size*.45,size*.31,spray)
		return
	# A glint follows a rolling bevel. Shards stop catching light as they land.
	var tilt := sin(f.phase+elapsed*f.spin)
	if f.style in ["glass","amber"] and size>9.:
		var flash := smoothstep(.922,1.,absf(tilt))*fade*(1.-landed)
		if flash>.02:
			draw_set_transform(p,.27)
			var d := Vector2.RIGHT*size*.94
			_blade(-d,d,size*.079,Color(IVORY,flash))
			_blade(-d.orthogonal(),d.orthogonal(),size*.095,Color(IVORY,flash))
			_glow(Vector2.ZERO,size*1.14,flash*.7)
	var width := .28+.72*absf(tilt)
	var stretch := Vector2(lerpf(width,.87,landed),1.-.61*landed)
	if f.style == "fiber":
		stretch = Vector2(1.48-.64*u,.55+.22*tilt)
	elif f.style in ["glass","amber"]:
		stretch.x = lerpf(.55+.45*absf(tilt),.96,landed)
	elif f.style == "clay":
		stretch.x = maxf(.64,stretch.x)
	if f.style=="amber":
		# Thin gilt trim and a satin reverse. Shards cool as they tumble.
		var hot := 1.-smoothstep(.04,.57,age)
		if hot>.04:
			draw_set_transform(p)
			_glow(Vector2.ZERO,size*1.8,.55*hot*fade)
		draw_set_transform(p,roll,stretch*size)
		var edge := Color("91627b").lerp(IVORY,.26+.74*hot)
		var face := Color("4c2746").lerp(Color("ff9d28"),hot)
		if tilt>0.: face=face.lerp(SUN,.19+.28*hot)
		var tip := .45*sin(f.phase)
		_cut(Color(face,.89*fade),[-.39,-.75,.43,-.46,tip,.92,-.28,-.14])
		_cut(Color(edge,fade),[-.39,-.75,.43,-.46,.34,-.31,-.22,-.48])
		_cut(Color(edge,fade),[.43,-.46,tip,.92,.23,-.27])
		return
	draw_set_transform(p,roll,stretch*size)
	var index := f.cell
	if f.style=="sheet" and tilt<0.: index = 1
	var cell := FRAGMENTS.get_width()*.2
	var rect := Rect2((index%5)*cell,floorf(index/5.)*cell,cell,cell)
	var color := tint if f.style in ["steel","chip","cloth"] else Color(Color.WHITE,fade)
	draw_texture_rect_region(FRAGMENTS,Rect2(-1.,-1.,2.,2.),rect,color)

# A bent double ribbon over the wick. Build a single strip in age
# coordinates so every frame shows the same curl at the same time.
func _snuff(h: Hit) -> void:
	var t := h.age
	if t<.042 or t>1.04: return
	var u := (t-.042)/.998
	var fade := smoothstep(0.,.09,u)*(1.-smoothstep(.38,1.,u))
	var heat := 1.-smoothstep(.04,.33,t)
	var body := Color("151337").lerp(Color("ee602e"),heat)
	var rim := Color("9ea6dd").lerp(SUN,heat)
	if light_map:
		var glow := light_map.sample(h.point-Vector2(0,60.*u))
		body += glow*.19
		rim += glow*.67
	var span := 80.*(1.-exp(-5.*u))
	var climb := 36.*u*u
	draw_set_transform(h.point)
	for strand in 2:
		var poly := PackedVector2Array()
		var other := PackedVector2Array()
		for i in 14:
			var s := i/13.
			var y := climb+s*span
			var phase := h.phase+8.2*s-5.7*t+strand*.65
			var x := sin(phase)*(3.+s*13.)-wind*y*y*.006
			var width := (.6+sin(s*PI)*(.58+.42*cos(phase))*(10.+8.*u))
			x += strand*width*.36
			poly.append(Vector2(x-width,-y))
			other.append(Vector2(x+width*(1.-strand*1.65),-y))
		other.reverse()
		poly.append_array(other)
		draw_colored_polygon(poly,Color(body,fade*.67) if strand==0 else Color(rim,fade*.55))
	# The last few flecks rise with the smoke instead of exploding outward.
	for i in 4:
		var q := (t-.04-i*.067)/.6
		if q<=0. or q>=1.: continue
		var pos := Vector2(18.*q*sin(h.phase+i*4.+q*3.)-wind*31.*q*q,-q*(52.+i*12.))
		var alpha := sin(q*PI)
		_glow(pos,9.,alpha)
		_blade(pos+Vector2(-1.,3.),pos+Vector2(1.,-2.),1.,Color(SUN,alpha))


# Animate a broken glint on the plane of the quay. A hit against a
# lantern above this plane is wider and weaker than a strike on a tire.
func _skate(h: Hit) -> void:
	if h.age>.28 or h.point.y<260.: return
	var u := h.age/.28
	var level := clampf((h.floor_y-h.point.y)/355.,0.,1.)
	var alpha := (1.-smoothstep(.03,1.,u))*(1.-.35*level)
	var origin := Vector2(h.point.x,h.floor_y+5.+21.*level)
	draw_set_transform(origin, -.038,Vector2(1.,.19))
	_glow(Vector2.ZERO,102.-31.*u,alpha*.89)
	draw_set_transform(origin,-.038)
	for i in 7:
		var seed_value := h.phase+i*13.7
		var offset := Vector2(sin(seed_value)*(27.+3.*i),i*4.-11.)
		var width := (19.+15.*cos(seed_value*6.1))*(1.-u*.88)
		_blade(offset-Vector2.RIGHT*width,offset+Vector2.RIGHT*width,1.8-i*.11,Color(SUN,alpha*.74))


# The load displaces water at the two corners of its base. Horizontal
# sheets break into a few droplets, then into a thin ring on the ground.
func _wash(h: Hit) -> void:
	if h.age>.65: return
	var u := h.age/.65
	var reach := 1.-(1.-u)*(1.-u)
	for side in [-1.,1.]:
		draw_set_transform(h.point+Vector2(80.*side,0.),-.042,Vector2(side,1.))
		var fade := 1.-smoothstep(.09,.63,u)
		if fade>.001:
			var lip := 10.+71.*reach
			# Scale the whole crest together. Fixed troughs would cross
			# the angled tips as the sheet settles in its last few frames.
			var height := 4.+22.*sin(u*PI/.62)
			_cut(Color(SEA,.61*fade),[-20,2,0,-height*.12,lip*.46,-height*.36,lip*.86,-height,
				lip*.69,-height*.37,lip,-height*.57,lip*.76,-height*.12,lip*1.24,-height*.17,lip*.85,3])
			_blade(Vector2(-20,0),Vector2(lip*1.55,1.),2.15,Color(IVORY,.88*fade))
			_blade(Vector2(-8,-1),Vector2(lip*.8,-height*.88),1.34,Color(SEA,fade))
		for i in 7:
			var k: float = h.phase+i*4.31+side
			var t := u/(.67+.22*sin(k))
			if t>=1.: continue
			var p := Vector2(t*(72.+48.*cos(k*1.46)),4.*t*(t-1.)*(21.+19.*sin(k)))
			var trail := Vector2(3.,(2.*t-1.)*5.)
			_blade(p-trail,p+trail,1.55,Color(IVORY,.85*(1.-t*t)))
		var r := reach*84.
		var rim := Color(SEA,.71*(1.-u))
		_blade(Vector2(0.,6.),Vector2(r+52.,9.),1.27,rim)
		_blade(Vector2(r*.2,-1.),Vector2(r+71.,2.),.86,rim)


func _dust(h:Hit) -> void:
	# Heavy boxes kick up rolling banks along the ground. Plaster and clay
	# leave a smaller rising puff. An extinguished lamp trails dark smoke.
	var heavy := h.kind=="crate"
	var smoke := h.kind=="lamp"
	var lifetime := 1.04 if heavy or smoke else .68
	if h.age>=lifetime: return
	var a := Color("1a1744") if smoke else Color("706a9b")
	var b := Color("514c78") if smoke else Color("ec976d")
	if _wet and heavy:
		a = Color("374178")
		b = Color("a2a4c9")
	var spread_scale := 1. if heavy else (.46 if h.kind=="wood" else .65)
	for i in (11 if heavy else 6):
		var u := (h.age-.013*i)/(lifetime-.013*i)
		if u<=0. or u>=1.: continue
		var phase := h.phase+i*9.17
		var spread := 1.-exp(-4.8*u)
		var density := smoothstep(0.,.13,u)*(1.-smoothstep(.11,1.,u))
		var pos := Vector2(spread*sin(phase)*45.+u*23.,-u*(39.+23.*cos(phase)))
		if heavy:
			pos.x = (i-5)*spread*16.
			pos.y = -u*(31.+30.*cos(phase))
		if smoke:
			pos.x = pos.x*.32-wind*58.*u*u
			pos.y -= 85.*u
		var radius := (5.+spread*25.+7.*cos(phase))*spread_scale
		draw_set_transform(h.point+pos*spread_scale,.29*sin(phase+u*3.),Vector2(1.23,.86)*radius)
		var tint := a.lerp(b,.31+.26*sin(phase))
		var edge := b
		if light_map:
			var at := h.point+pos*spread_scale
			tint += light_map.sample(at)*.23
			edge += light_map.sample(at-Vector2.ONE*radius*.63)*.74
		draw_texture_rect(_fog,Rect2(-1.,-1.,2.,2.),false,Color(tint,.52*density))
		draw_texture_rect(_fog,Rect2(-.93,-1.07,1.39,1.27),false,Color(edge,.25*density))

func _splash(h:Hit) -> void:
	# Thin broken rings on the plane of the water survive the initial spray.
	for i in 3:
		var u := (h.age-.162*i)/(h.life-.162*i)
		if u<=0. or u>=1.: continue
		var r := 5.+(1.-pow(1.-u,2.))*(114.-18.*i)
		draw_set_transform(h.point,0.,Vector2(1.,.144))
		var rim := Color(SEA,(1.-u)*.92)
		var side := h.phase*.14+i*.38+u*.55
		draw_arc(Vector2.ZERO,r,side,side+2.47,22,rim,2.+8.*(1.-u),true)
		draw_arc(Vector2.ZERO,r,side+PI,side+5.89,22,rim,1.+5.*(1.-u),true)
	# Droplets throw smaller rings where they fall back to the surface.
	for i in 6:
		var u := (h.age-.34-i*.064)/.41
		if u<=0. or u>=1.: continue
		var offset := Vector2((27.+i*12.)*(-1. if i%2 else 1.),7.*sin(h.phase+i))
		draw_set_transform(h.point+offset,0.,Vector2(1.,.16))
		draw_arc(Vector2.ZERO,2.+21.*u,0.,TAU,20,Color(SEA,.79*(1.-u)),6.,true)
	var age := h.age/.39
	if age>=1.: return
	var lift := .19+.81*sin(PI*pow(age,.66))
	var fade := 1.-smoothstep(.32,1.,age)
	var lean := -.12+.16*sin(h.phase)+.13*age
	draw_set_transform(h.point,0.,Vector2(22.+49.*age,54.*lift))
	_cut(Color(Color("567dda"),fade),[-1.44,0,-1.75,-.38,-.9,-.16,-1.02,-.63,-.35,-.31,lean,-1.19,.23,-.58,.39,-.32,1.19,-.86,.76,-.25,1.57,-.38,1.29,0])
	_cut(Color(Color("87cbfa"),fade),[-1.44,0,-1.75,-.38,-.76,-.09,-.37,-.28,lean,-1.19,.12,-.44,.19,-.13,1.19,-.86,.42,-.05,1.57,-.38,1.29,0])
	_cut(Color(IVORY,fade),[-1.09,0,-1.25,-.16,-.39,-.04,-.23,-.48,.17,-.05,.61,-.2,.45,0])
	_cut(Color(IVORY,fade),[-1.44,0,.98,-.04,1.97,.01,.63,.061,-1.14,.05])
