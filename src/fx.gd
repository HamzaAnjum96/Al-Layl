extends Node2D
## Short-lived marks painted in the same 1600 x 900 space as the harbor.
## Fragments keep their individual launch conditions. Sampling their arcs at
## impact age keeps slow motion, camera zoom and variable frame rates in sync.

const MAX_HITS := 8
const IVORY := Color("fff6c9")
const SUN := Color("ffd571")
const EMBER := Color("ff823e")
const INDIGO := Color("251943")
const SEA := Color("a6eeeb")

# Each layer specifies the cutout, count, launch speed and nominal size.
const SPRAY := {
	"wood": [["sliver",11,264,11],["chip",6,179,4]],
	"crate": [["sliver",15,281,17],["chip",17,220,7]],
	"stone": [["chip",13,256,6],["spark",4,273,3]],
	"rope": [["fiber",13,204,19],["sliver",5,212,4]],
	"metal": [["spark",20,390,6],["steel",6,215,4]],
	"pot": [["clay",14,246,12],["clay",11,343,5]],
	"paper": [["sheet",8,317,21],["scrap",9,352,8]],
	"glass": [["glass",18,264,12],["glass",10,380,5]],
	"water": [["drop",22,317,7],["drop",15,407,3]],
	"body": [["cloth",10,168,9],["chip",3,106,3]],
	"lamp": [["glass",14,270,10],["spark",16,303,6]],
	"fruit": [["slice",9,227,15],["leaf",6,183,11],["juice",14,271,4]],
	"air": []
}
const PALETTES := {
	"sliver": ["9f4c38","f49948","632d37","de7040"],
	"chip": ["563258","965166","e19370","352243"],
	"clay": ["ad3f36","ed7443","f09559","713046"],
	"steel": ["9e9caf","4a4164","e4cec3"],
	"glass": ["a5dbdf","74afc3","e1fcf4","61859e"],
	"cloth": ["1e1635","4a2854","302042"],
	"leaf": ["20434b","426452","344054"]
}

class Fragment:
	var style: String
	var tint: Color
	var velocity: Vector2
	var size: float
	var phase: float
	var spin: float
	var gravity: float
	var life: float

class Hit:
	var point: Vector2
	var kind: String
	var age := 0.
	var life := .45
	var phase: float
	var pieces: Array[Fragment] = []

var _hits: Array[Hit] = []
var _rng := RandomNumberGenerator.new()
var _clock := 0.
var _halo := GradientTexture2D.new()

func _init() -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.,.14,.43,1.])
	ramp.colors = PackedColorArray([Color("fffacb"),Color("ffd782a8"),Color("ff954e44"),Color("ff623600")])
	_halo.gradient = ramp
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(.5,.5)
	_halo.fill_to = Vector2(1.,.5)
	_halo.width = 96
	_halo.height = 96
	reset()

func reset() -> void:
	_hits.clear()
	_clock = 0.
	_rng.seed = 6519
	queue_redraw()

func update_scene(dt:float, t:float) -> void:
	_clock = t
	for i in range(_hits.size()-1,-1,-1):
		_hits[i].age += dt
		if _hits[i].age >= _hits[i].life:
			_hits.remove_at(i)
	queue_redraw()

func burst(at:Vector2, kind:String) -> void:
	var hit := Hit.new()
	hit.point = at
	hit.kind = kind if SPRAY.has(kind) else "stone"
	hit.phase = _rng.randf()*TAU
	match hit.kind:
		"water": hit.life = 1.38
		"crate", "lamp": hit.life = 1.06
		"stone", "pot": hit.life = .79
	for layer in SPRAY[hit.kind]:
		for i in layer[1]:
			var f := Fragment.new()
			f.style = layer[0]
			f.phase = _rng.randf()*TAU
			f.spin = _rng.randf_range(5.,14.)*(-1. if i%2 else 1.)
			f.size = layer[3]*_rng.randf_range(.54,1.36)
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
					f.life = _rng.randf_range(.24,.55)
					f.gravity = 329.
				"sheet", "scrap", "leaf", "fiber":
					f.life = _rng.randf_range(1.32,2.19) if hit.kind=="paper" else .99
					f.gravity = 102.
					f.velocity.y = -absf(f.velocity.y)*.83
				"drop":
					f.gravity = 831.
					f.velocity = Vector2.UP.rotated(angle*.61)*speed
					f.velocity.x *= .63
					f.life = -2.*f.velocity.y/f.gravity
				"cloth": f.life *= .72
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
		for f in hit.pieces:
			if hit.age<f.life: _piece(hit.point,hit.age,f)
		if hit.kind!="air" and hit.kind!="water": _flash(hit)
	draw_set_transform(Vector2.ZERO)

func _cut(color:Color, xy:Array) -> void:
	var points := PackedVector2Array()
	points.resize(xy.size()/2)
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
	# Specks travel on different currents. Only the nearest catch a halo.
	for i in 39:
		var seed := float(i)*31.741
		var depth := .5+.5*sin(seed*.87)
		var x := fposmod(seed*27.4+_clock*(8.+17.*depth),1660.)-30.
		var y := fposmod(seed*15.3-4.*_clock,960.)-30.
		var p := Vector2(x,y+8.*sin(.79*_clock+seed))
		var alpha := (.27+.47*depth)*smoothstep(-.7,.9,sin(seed+_clock*(.7+depth)))
		if alpha<.05: continue
		var r := .64+depth*1.22
		if depth>.7: _glow(p,9.,alpha*.75)
		_blade(p-Vector2(1.,-.35)*r,p+Vector2(1.,-.35)*r,r*.55,Color(IVORY,alpha))
	for i in 3:
		var u := fposmod(_clock*.21+i*.387,1.)
		if u>.44: continue
		var x := fposmod(81.+float(i)*627.+floorf(_clock*.21+i*.387)*398.,1370.)
		var p := Vector2(x+u*579.,138.+i*234.-u*67.)
		var fade := sin(PI*u/.44)
		_blade(p,p+Vector2(148.,-14.)*fade,1.41,Color(SUN,.23*fade))
		_blade(p+Vector2(-19,7),p+Vector2(81,-3)*fade, .61,Color(IVORY,.17*fade))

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
	var u := h.age/(.218 if strong else .148)
	if u>=1.: return
	var r := (46. if strong else 28.)*(1.-.61*u)
	if h.kind in ["paper","rope","body"]: r *= .71
	draw_set_transform(h.point,h.phase)
	_glow(Vector2.ZERO,r*2.42,1.-u)
	for i in 9:
		var d := Vector2.from_angle(i*TAU/9.)
		var reach := r*(.83+.37*sin(i*78.1+h.phase))
		_blade(d*(-r*.15),d*reach,reach*.107,Color(SUN,1.-u))
	_cut(Color(IVORY,1.-u*u),[-r,0,-r*.19,-2,0,-r*.68,2,-2,r,0,3,2,0,r*.53,-3,2])

func _piece(origin:Vector2, age:float, f:Fragment) -> void:
	var u := age/f.life
	var flutter := f.style in ["sheet","scrap","leaf","fiber"]
	var drag := 2.29 if flutter else .81
	var p := origin+f.velocity*((1.-exp(-drag*age))/drag)
	p.y += .5*f.gravity*age*age
	var roll := f.phase+age*f.spin
	if flutter:
		p += Vector2(32.*age+14.*(sin(roll*.61)-sin(f.phase*.61)),6.*(cos(roll)-cos(f.phase)))
		roll = f.phase+.94*sin(roll*.57)
	if f.style=="drop":
		p.y = origin.y+age*(f.velocity.y+.5*f.gravity*age)
	var fade := 1.-smoothstep(.61,1.,u)
	var size := f.size*(.56+.44*fade)
	var tint := Color(f.tint,fade)
	var edge := Color(SUN,fade)
	var white := Color(IVORY,fade)
	if f.style in ["spark","juice","drop"]:
		draw_set_transform(p)
		var direction := (f.velocity+Vector2.DOWN*f.gravity*age).normalized()
		if f.style=="spark":
			_glow(Vector2.ZERO,size*2.65,fade*.87)
			_blade(-direction*size*(4.-3.*u),direction*size*.38,size*.243,Color(EMBER,fade))
			_blade(-direction*size*1.36,direction*size*.5,size*.137,white)
		else:
			var color := white if f.style=="drop" else Color(EMBER,fade)
			_blade(-direction*size,direction*size*.45,size*.31,color)
		return
	# A short glint as an edge passes through the sunlight.
	if f.style=="glass":
		var flash := smoothstep(.948,1.,sin(roll))*fade
		if flash>.02:
			draw_set_transform(p,.27)
			var d := Vector2.RIGHT*size*.76
			_blade(-d,d,size*.079,Color(IVORY,flash))
			_blade(-d.orthogonal(),d.orthogonal(),size*.095,Color(IVORY,flash))
			_glow(Vector2.ZERO,size*1.14,flash*.7)
	var width := .19+.81*absf(sin(f.phase+age*f.spin))
	draw_set_transform(p,roll,Vector2(width,1.)*size)
	match f.style:
		"sheet","scrap":
			var back := sin(f.phase+age*f.spin)<0.
			_cut(Color(Color("efad76") if back else Color("fff0bc"),fade),
				[-.64,-.48,.19,-.61,.69,-.37,.57,.53,.16,.46,.02,.59,-.19,.49,-.48,.57])
			_cut(edge,[.19,-.61,.69,-.37,.17,-.26])
			if not back and f.style=="sheet":
				for i in 3:
					draw_line(Vector2(-.39,-.25+i*.16),Vector2(.11+.13*i,-.21+i*.16),Color(INDIGO,.71*fade),.057)
		"fiber":
			var kink := sin(f.phase+age*f.spin)*.32
			_cut(edge,[-.71,-.04,-.15,kink-.058,.81,.08,-.15,kink+.063])
			_cut(white,[.2,.48*kink,.63,-.19,.32,kink*.5+.08])
		"sliver":
			_cut(tint,[-.26,-.78,.19,-.35,.11,.85,-.04,.46,-.21,.64])
			_cut(edge,[-.26,-.78,.19,-.35,.12,.04])
		"glass":
			_cut(Color(tint,.74*fade),[-.42,-.67,.43,-.18,-.06,.83])
			_cut(white,[-.42,-.67,.43,-.18,.17,-.12])
			_cut(Color(SEA,fade),[.17,-.12,.43,-.18,-.06,.83])
		"clay":
			_cut(tint,[-.54,-.62,.37,-.39,.54,.15,.11,.76,-.41,.21])
			_cut(edge,[-.54,-.62,.37,-.39,.42,-.21,-.49,-.46])
			_cut(Color(INDIGO,fade*.51),[.42,-.21,.54,.15,.11,.76])
		"slice":
			_cut(Color(Color("ce482c"),fade),[-.68,-.15,.64,-.19,.49,.34,.1,.61,-.42,.46])
			_cut(edge,[-.68,-.15,.64,-.19,.36,.23,-.19,.37])
			_cut(Color(EMBER,fade),[-.54,-.09,.47,-.11,.3,.16,-.13,.29])
		"leaf","cloth":
			_cut(tint,[-.69,0,-.03,-.35,.54,-.23,.23,.09,.42,.28,-.11,.31])
			_cut(Color(SUN,.54*fade),[-.69,0,-.03,-.35,-.07,-.1])
		_:
			_cut(tint,[-.63,-.29,.29,-.62,.67,.25,.13,.57,-.36,.43])
			_cut(edge,[-.63,-.29,.29,-.62,.1,-.06])

func _dust(h:Hit) -> void:
	# Heavy boxes kick up rolling banks along the ground. Plaster and clay
	# leave a smaller rising puff. An extinguished lamp trails dark smoke.
	var heavy := h.kind=="crate"
	var smoke := h.kind=="lamp"
	var lifetime := 1.04 if heavy or smoke else .68
	if h.age>=lifetime: return
	var a := Color("432042") if smoke else Color("b96d62")
	var b := Color("905069") if smoke else Color("ffcd8b")
	var scale := 1. if heavy else (.46 if h.kind=="wood" else .65)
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
			pos.x *= .32
			pos.y -= 85.*u
		var radius := (5.+spread*25.+7.*cos(phase))*scale
		draw_set_transform(h.point+pos*scale,.29*sin(phase+u*3.),Vector2(1.23,.86)*radius)
		var tint := a.lerp(b,.4+.29*sin(phase))
		_cut(Color(tint,.54*density),[-.99,-.11,-.6,-.64,.12,-.92,.68,-.52,1.,.11,.63,.55,-.39,.48])
		_cut(Color(b,.44*density),[-.99,-.11,-.6,-.64,.12,-.92,.68,-.52,.15,-.61,-.52,-.43])

func _splash(h:Hit) -> void:
	# Thin broken rings on the plane of the water survive the initial spray.
	for i in 3:
		var u := (h.age-.162*i)/(h.life-.162*i)
		if u<=0. or u>=1.: continue
		var r := 5.+(1.-pow(1.-u,2.))*(114.-18.*i)
		draw_set_transform(h.point,0.,Vector2(1.,.144))
		var rim := Color(IVORY,(1.-u)*.92)
		var side := h.phase*.14+i*.38+u*.55
		draw_arc(Vector2.ZERO,r,side,side+2.47,22,rim,2.+8.*(1.-u),true)
		draw_arc(Vector2.ZERO,r,side+PI,side+5.89,22,rim,1.+5.*(1.-u),true)
	# Droplets throw smaller rings where they fall back to the surface.
	for i in 6:
		var u := (h.age-.34-i*.064)/.41
		if u<=0. or u>=1.: continue
		var offset := Vector2((27.+i*12.)*(-1. if i%2 else 1.),7.*sin(h.phase+i))
		draw_set_transform(h.point+offset,0.,Vector2(1.,.16))
		draw_arc(Vector2.ZERO,2.+21.*u,0.,TAU,20,Color(SUN,.79*(1.-u)),6.,true)
	var age := h.age/.39
	if age>=1.: return
	var lift := .19+.81*sin(PI*pow(age,.66))
	var fade := 1.-smoothstep(.32,1.,age)
	var lean := -.12+.16*sin(h.phase)+.13*age
	draw_set_transform(h.point,0.,Vector2(22.+49.*age,54.*lift))
	_cut(Color(Color("e38b82"),fade),[-1.44,0,-1.75,-.38,-.9,-.16,-1.02,-.63,-.35,-.31,lean,-1.19,.23,-.58,.39,-.32,1.19,-.86,.76,-.25,1.57,-.38,1.29,0])
	_cut(Color(Color("ffca8e"),fade),[-1.44,0,-1.75,-.38,-.76,-.09,-.37,-.28,lean,-1.19,.12,-.44,.19,-.13,1.19,-.86,.42,-.05,1.57,-.38,1.29,0])
	_cut(Color(IVORY,fade),[-1.09,0,-1.25,-.16,-.39,-.04,-.23,-.48,.17,-.05,.61,-.2,.45,0])
	_cut(Color(IVORY,fade),[-1.44,0,.98,-.04,1.97,.01,.63,.061,-1.14,.05])
