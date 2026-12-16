extends RefCounted
## Reused meshes and materials keep the bystanders lightweight.
var sphere := SphereMesh.new()
var cube := BoxMesh.new()
var round_tops := {}
var paints := {}

func _init() -> void:
	sphere.radial_segments = 16
	sphere.rings = 8

func group(parent: Node3D, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	parent.add_child(p)
	p.position = pos
	return p

func piece(parent: Node3D, m: Mesh, pos: Vector3, size: Vector3, tint: String) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	q.mesh = m
	q.position = pos
	q.scale = size
	if not paints.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		mat.roughness = .85
		if mat.albedo_color.a < 1:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.no_depth_test = false
		paints[tint] = mat
	q.material_override = paints[tint]
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(q)
	return q

func oval(parent: Node3D,pos:Vector3,size:Vector3,tint:String) -> MeshInstance3D:
	return piece(parent, sphere, pos, size,tint)

func tube(parent: Node3D,pos:Vector3,h:float,r:float,t:float,tint:String) -> MeshInstance3D:
	var ratio := t/r
	if not round_tops.has(ratio):
		var m := CylinderMesh.new()
		m.bottom_radius = 1
		m.top_radius = ratio
		m.height = 1
		m.radial_segments = 16
		round_tops[ratio] = m
	return piece(parent,round_tops[ratio],pos,Vector3(r,h,r),tint)

func shade(parent: Node3D, width: float) -> void:
	oval(parent,Vector3(.09,.017,-.09),Vector3(width*1.18,.022,width*.84),"2d133c49")
	oval(parent,Vector3(0,.03,0),Vector3(width*.77,.02,width*.57),"210e2e55")

