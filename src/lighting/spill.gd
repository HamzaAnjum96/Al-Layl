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


func _draw() -> void:
	for flame in _wharf.loads:
		if flame.kind != "lamp" or not flame.visible or flame.smashed:
			continue
		var light: float = flame.intensity()
		var height: float = flame.floor_y - flame.at.y + 35.
		var scale_x: float = flame.scale.x
		var foot := V((flame.at.x-flame.position.x)*1.3,height)
		draw_set_transform(flame.at)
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
		var density: float = light * s * (1.4 if _rain else 1.)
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
