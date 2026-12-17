extends "res://src/batch/plane.gd"
## The wet negative space between curb and scope. Reflections are evaluated
## in street coordinates so the painterly ripples hold still under zoom.
const STEAM := Vector2(1000., 844.)
const LAMPS := [555., 806., 1118., 1385.]
const IRON := [-27., -6., 34., -6., 28., 6., -35., 6.]
var marquee := 1.
var blade := 1.
var dark_lamps := -1
var _wet := ShaderMaterial.new()
var _pavement := Polygon2D.new()

# Rolling one-dimensional noise along the avenue breaks each broad vertical
# reflection into shorter brush marks. Warm highlights belong to the hotel,
# cool ones to the river and the sky. A kerb interrupts both at the same depth.
const PAVING := """
shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform float lobby;
uniform float hotel;
uniform float lightning;
uniform vec4 lamps;
varying vec2 world;
void vertex(){world=VERTEX;}

float hash(vec2 p) {
	vec3 h=fract(p.xyx * vec3(.1031,.1030,.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float stroke(vec2 p){
	vec2 a=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(a),hash(a+vec2(1.,0.)),f.x),
		mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.,1.)),f.x),f.y);
}
float mark(float x,float mean,float radius) {
	float d=abs(x-mean)/radius;
	return max(0.,1.-d*d);
}

void fragment(){
	vec2 p=world;
	float d=p.y-748.-(p.x-530.)*.009;
	float q=max(0.,d)/150.;
	float y=p.y-.004*p.x;
	float walk=1.-step(781.,y);
	float curb=step(781.,y)*(1.-step(786.,y));
	vec2 u=vec2(p.x,y);
	float slab=stroke(u*vec2(.017,.151));
	float split=stroke(u*vec2(.023,.42)+vec2(0.,sin(clock*.96+p.x*.01)*.16));
	float edge=stroke(u*vec2(.061,.86));
	float grain=hash(floor(p*2.));
	float glint=.044*grain+edge*.39+split*.57;
	float ripple=(.27+q)*(17.*(slab-.5)+33.*(split-.5)+7.*(edge-.5));
	float x=p.x+ripple-q*(p.x-820.)*.018;
	float ink=.18+.43*slab+.67*smoothstep(.21,.79,glint);
	ink*=.49+.51*step(.31,slab);
	float shine=smoothstep(.61,.91,glint);
	float gap=fract((p.x-(p.x-50.)*.0016*d+13.)/65.);
	float seam=walk*step(gap,.022);
	float slope=1.-smoothstep(.06,1.27,q);
	float slit=step(.5,fract((y-1.5)*.12));
	float bridge=1.-smoothstep(250.,560.,p.x);

	// Blue ribbons of moonlight and puddles in the paving.
	vec3 col=mix(vec3(.041,.034,.103),vec3(.076,.078,.212),slab);
	col*=.61+.58*ink;
	col+=vec3(.073,.099,.211)*walk*(.44+.7*bridge);
	col+=vec3(.22,.40,.90)*bridge*(.15+.55*shine)*slope;
	col+=vec3(.12,.26,.67)*shine*(.57+.46*slit);
	col+=vec3(.168,.30,.53)*max(0.,slab-.59)*(.8+.63*edge);
	col+=vec3(.23,.46,.82)*lightning*(.16+.5*shine);
	col+=vec3(.14,.21,.41)*mark(x,642.,18.)*ink;
	col+=vec3(.23,.32,.63)*mark(x,1486.,22.)*ink;
	float blue=mark(x,326.,18.)+mark(x,388.,8.)+mark(x,181.,22.);
	col+=vec3(.25,.39,.75)*blue*ink;

	// Four wall lamps, low amber windows and mottled light under the canopy.
	vec4 dx=abs(vec4(x)-vec4(555.,806.,1118.,1385.));
	vec4 diffuse=max(vec4(0.),1.-dx/(37.+22.*q));
	vec4 lamp_core=max(vec4(0.),1.-dx/(6.+8.*q));
	float flame=dot(lamps,diffuse*diffuse*.70+lamp_core*1.08);
	float glass=mark(x,622.,29.)+mark(x,1217.,34.)+mark(x,1320.,25.);
	glass*=hotel*(.16+.56*slope)*(.39+.67*step(.14,fract(x*.038)));
	float gate=mark(x,963.,87.);
	float strips=mark(x,914.,9.)+mark(x,947.,12.)+mark(x,982.,14.)+mark(x,1029.,7.);
	float doors=gate*(.45+.44*slope)+strips*.85;
	float halo=mark(p.x,963.,259.)*slope*.48;
	float bulb=mark(x,835.,15.)+mark(x,1089.,15.)+mark(x,1182.,8.);
	col*=.82;
	float light=flame+glass+lobby*(doors+bulb*.41+halo);
	light*=ink*(.53+.57*slope)+shine*.39;
	light*=.38+.62*smoothstep(.23,.43,split);
	col*=1.-.58*smoothstep(.25,.94,light);
	col+=vec3(.62,.134,.048)*light;
	col+=vec3(.32,.41,.061)*max(0.,light-.46);
	col+=vec3(.13,.13,.15)*max(0.,light-1.57);
	col+=vec3(.86,.37,.13)*walk*slope*(.18*lobby*gate+flame*.15)*(.5+slab);
	col+=vec3(.25,.078,.052)*lobby*halo*1.24;
	col*=1.-seam*.65;
	col*=1.-.65*curb;
	if(abs(y-780.)<.95 || abs(y-786.6)<.59)col+=mix(vec3(.17,.29,.64),vec3(.74,.47,.26),min(light,1.))*(.5+.5*step(.2,slab));
	if(walk<.5 && abs(y-826.+.006*p.x)<.45)col+=vec3(.23,.14,.16)*ink;
	col*=.79+.18*smoothstep(.03,.25,edge)+.063*grain;
	COLOR=vec4(col,1.);
}
"""


func _ready() -> void:
	var shader := Shader.new()
	shader.code = PAVING
	_wet.shader = shader
	_pavement.material = _wet
	_pavement.polygon = pts([0, 746, 530, 747, 1434, 756, 1600, 754, 1600, 901, 0, 901])
	_pavement.show_behind_parent = true
	add_child(_pavement)
	light(1., 1., 0)


func light(b: float, m: float, mask: int) -> void:
	blade = b
	marquee = m
	dark_lamps = mask
	var active := Vector4.ZERO
	for i in 4:
		active[i] = float(mask >= 0 and not mask & (1 << i)) if mask >= 0 else blade
	_wet.set_shader_parameter("lamps", active)
	_wet.set_shader_parameter("lobby", marquee)
	_wet.set_shader_parameter("hotel", float(b > .0 or m > .0))
	queue_redraw()


func present(t: float, flash: float) -> void:
	_wet.set_shader_parameter("clock", t)
	_wet.set_shader_parameter("lightning", flash)


func spill(x: float) -> float:
	var power := marquee * (1. - smoothstep(16., 191., absf(x - 963.)))
	for i in 4:
		if dark_lamps < 0 or not dark_lamps & (1 << i):
			power = maxf(power, .8 * (1. - smoothstep(2., 37., absf(x - LAMPS[i]))))
	return power


func strike(at: Vector2) -> String:
	if Geometry2D.is_point_in_polygon(at, _pavement.polygon):
		return "stone"
	return ""


func _paint_plane() -> void:
	# Fine bright, short marks at the lips of the deepest pools.
	for i in 219:
		var x := fposmod(i * 1301.293 + sin(i * 3.2) * 37., 1600.)
		var y := 758. + fposmod(i * 325.4 + cos(i * 3.7) * 77., 143.)
		var w := 3. + 26. * absf(sin(i * 54.21))
		var warmth := spill(x)
		var tint := Color("7195ee").lerp(Color("ffe198"), warmth)
		tint.a = .24 + .43 * absf(sin(i * 2.312)) + .18 * warmth
		p(tint, [x - w, y, x - w * .15, y - .74, x + w, y + .26, x + .14 * w, y + .44])
	# A narrow steam grate, tilted with the street, in a rain-cut iron rim.
	place(STEAM)
	p("080818", IRON)
	l("332334", [-36, 6, -28, -7, 36, -6, 29, 8, -36, 7], 2.)
	var copper := Color("797bb1").lerp(Color("f78e45"), marquee)
	l(copper, [-36, 6, -28, -6, 34, -6], 1.6)
	for j in 9:
		var x := -23. + j * 6.
		p("403345", [x - 6, 5, x, -5, x + 3, -5, x - 3, 5])
		l(copper, [x - 6, 4, x, -5], .72)
	l("140f23", [-35., 6., 30., 6.], 2.)
	l("4f517e", [-34., 8., 29., 8.], .92)
	l("d3804984", [-25., 7., 21., 7.], .64)
	place(Vector2.ZERO)
