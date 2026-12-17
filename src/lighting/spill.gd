extends "res://src/ink.gd"
## Light visible in the air between the buildings and the cast. A broad
## falloff and a few cuts from the metalwork, all in the fixture's space.
var _wharf
var _rain := false


func setup(wharf, rain: bool) -> void:
	name = "LanternAir"
	_wharf = wharf
	_rain = rain
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = add


# Grazing glints run along the tops of wet edges. Their lengths and
# taper come from the surface, so they stay in place under magnification.
func _edge(a: Vector2, b: Vector2, colour: Color, width: float) -> void:
	var span := b-a
	var wave := sin(_wharf.clock*(1.65+.35*cos(a.x))+a.x*2.71)
	var t := .37+.16*wave
	var length := span.length()
	draw_set_transform(a,span.angle())
	var high := Color(colour,colour.a*(.64+.29*wave))
	var low := Color(colour,0.)
	var top := V(t*length,0.)
	var foot := V(top.x,width)
	var colors := PackedColorArray([low,high,high])
	shade_shape(PackedVector2Array([Vector2.ZERO,top,foot]),colors)
	shade_shape(PackedVector2Array([V(length,0.),top,foot]),colors)
	glow(V(t*length,.4*width),length*.46,Color(high,high.a*.56),.15)
	draw_set_transform(Vector2.ZERO)


func _wet_edges(gate: float) -> void:
	var blue := Color(.44,.73,1.,.67)
	var gold := Color(1.,.52,.16,gate*.73)
	if not _wharf.architecture:
		return
	var offset: Vector2 = _wharf.architecture.cable_origin - V(1414.,139.)
	_edge(V(906.,165.)+offset,V(1075.,158.)+offset,blue,2.4)
	_edge(V(1107.,157.)+offset,V(1191.,154.)+offset,blue,2.)
	_edge(V(1041.,110.),V(1257.,74.),blue,2.3)
	_edge(V(776.,452.),V(880.,427.),blue,2.2)
	_edge(V(853.,434.),V(961.,408.),Color(1.,.57,.22,.79*_wharf.power.x),2.6)
	_edge(V(57.,629.),V(446.,622.),blue,3.1)
	_edge(V(452.,623.),V(745.,618.),blue,2.2)
	_edge(V(1178.,651.),V(1366.,649.),gold,4.1)
	_edge(V(302.,794.),V(595.,778.),blue,2.3)
	_edge(V(817.,764.),V(1128.,747.),gold,2.8)
	_edge(V(1282.,743.),V(1582.,731.),blue,2.2)


# A wedge through the arch and a separate fan from each surviving screen.
# The shafts terminate on the lattice patches in props/lantern.gd. Keeping
# them behind the crane, props and cast preserves clean black silhouettes.
func _mist() -> void:
	var gate: float = (_wharf.power.x + _wharf.power.y) * .5 * (1. - _wharf.obstruction)
	_wet_edges(gate)
	var amber := Color(1.,.39,.10,.19*gate)
	var clear := Color(amber,0.)
	glow(V(1269.,648.),218.,Color(1.,.49,.095,.29*gate),.39)
	glow(V(1252.,649.),219.,Color(1.,.65,.17,.38*gate),.042)
	g(clear,amber,[771,703,1170,584,1280,625,987,707],0)
	g(clear,Color(1.,.61,.18,.16*gate),[881,722,1198,602,1224,605,1047,702],0)
	g(clear,Color(1.,.55,.13,.19*gate),[854,687,1171,596,1172,608],0)
	# Suspended droplets only catch light while passing through a ray.
	var clock: float = _wharf.clock
	for pane in _wharf.panes:
		if not pane.visible or pane.broken:
			continue
		var root: Vector2 = pane.position + V(0.,50.)
		var delta: Vector2 = pane.projection - V(49.,23.)
		var power := .88 + .075*sin(clock*2.4 + root.x)
		var gold := Color(1.,.46,.14,.17*power)
		var end := Color(1.,.52,.16,.013*power)
		draw_set_transform_matrix(Transform2D(Vector2.RIGHT,delta/300.,root))
		glow(V(0.,0.),72.,Color(1.,.38,.11,.23*power),1.15)
		g(gold,end,[-11,-15,9,-15,40,295,-45,295])
		g(Color(1.,.67,.19,.12*power),end,[-7,-14,-4,-12,-13,287,-33,287])
		g(Color(1.,.55,.12,.064*power),end,[5,-9,12,-11,65,282,52,286])
		# Use stage coordinates for the tiny specular points so that their
		# round cores are independent of the skew applied to the beams.
		draw_set_transform(Vector2.ZERO)
		for i in 5:
			var seed_x: float = root.x*.693 + i*4.38
			var age := fposmod(clock*(.24+.03*i) + seed_x,1.)
			var spot := root + delta*(.06+.72*age)
			spot.x += 28.*sin(seed_x*6.+age*3.)
			var alpha := sin(PI*age) * (.52+.41*sin(seed_x+clock*3.))
			var size := .64 + .76*alpha
			glow(spot,8.*size,Color(1.,.41,.08,.44*alpha))
			dot(Color(1.,.85,.45,alpha),spot.x,spot.y,size)


func _draw() -> void:
	if _rain:
		_mist()
	for flame in _wharf.loads:
		if flame.kind != "lamp" or not flame.visible or flame.smashed:
			continue
		var light: float = flame.intensity()
		var height: float = flame.floor_y - flame.at.y + 35.
		var scale_x: float = flame.scale.x
		var foot := V((flame.at.x-flame.position.x)*1.3,height)
		draw_set_transform(flame.at)
		if _rain:
			# Scattering around the oil flame and bright grazing glints
			# through the rain, retained even when the lamp is falling.
			glow(V(0.,3.),164.*scale_x,Color(1.,.22,.045,.24*light),.88)
			glow(V(0.,7.),145.*scale_x,Color(1.,.57,.17,.42*light),.05)
			glow(V(0.,6.),119.*scale_x,Color(1.,.78,.3,.64*light),.012)
		# Glaze where the stone catches the lamp at a grazing angle.
		var hot := Color(1.,.46,.09,.37*light)
		glow(foot,142.*scale_x,hot,.17)
		draw_set_transform(flame.at+foot, -.054, Vector2.ONE*scale_x)
		g(Color(hot,0.),hot,[-112,4,-5,0,4,6,-27,8],0)
		g(hot,Color(hot,0.),[-4,1,106,-1,94,3,-3,6],0)
		p(Color(1.,.79,.31,.47*light),[-32,8,64,6,13,9])
		if height < 90.: continue
		# Only a trace of scattered light through the dry air. The long
		# rays gain density in the rain, never passing in front of people.
		var s := minf(1.,height/253.)
		var density: float = light * s * (1.98 if _rain else 1.)
		var fan := Transform2D(Vector2.RIGHT*scale_x,foot/300.,flame.at)
		draw_set_transform_matrix(fan)
		glow(V(0.,129.),169.,Color(1.,.38,.06,.19*density),1.56)
		var haze := Color(1.,.46,.14,.106*density)
		var clear := Color(haze,0.)
		g(haze,clear,[-11,19,8,19,139,283,-141,283])
		g(haze,clear,[-16,20,-10,20,-126,294,-169,294])
		g(haze,clear,[8,23,14,16,93,284,69,284])
		g(Color(haze,.058*density),clear,[-7,28,1,31,-28,269,-63,269])
	draw_set_transform(Vector2.ZERO)
