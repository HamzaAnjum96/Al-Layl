extends RefCounted
## A coarse path round the walls, then accurate swept movement on the ground.
const Field = preload("res://src/lane.gd")
const CELL := .25
var field: Field
var grid := AStarGrid2D.new()
var points := PackedVector2Array()
var goal := Vector2.ZERO
var stalled := 0.

func _init(land:Field) -> void:
	field = land
	var cells := Vector2i(Field.EDGE/CELL)
	grid.region = Rect2i(-cells, cells*2+Vector2i.ONE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	# Visit only cells close to authored solids. The surrounding dunes are free.
	for shape in field.shapes:
		var mid := address(shape[0])
		var r := ceili(shape[3]/CELL)+1
		for x in range(mid.x-r,mid.x+r+1):
			for y in range(mid.y-r,mid.y+r+1):
				var cell := Vector2i(x,y)
				if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell):continue
				var local := (world(cell) - Vector2(shape[0])).rotated(-shape[2])
				var half: Vector2 = shape[1]
				var separation := local.length()-half.x if half.y==0. else local.distance_to(local.clamp(-half,half))
				if separation < Field.RADIUS+.06: grid.set_point_solid(cell)

func address(pos:Vector2) -> Vector2i:
	return Vector2i((pos.rotated(-Field.ANGLE)/CELL).round())

func world(cell:Vector2i) -> Vector2:
	return (Vector2(cell)*CELL).rotated(Field.ANGLE)

func nearest(pos:Vector2) -> Vector2i:
	var cell := address(pos)
	var best := cell
	for r in 18:
		var dist := INF
		for x in range(cell.x-r,cell.x+r+1):
			for y in range(cell.y-r,cell.y+r+1):
				var candidate := Vector2i(x,y)
				if not grid.is_in_boundsv(candidate) or grid.is_point_solid(candidate):continue
				var d := pos.distance_squared_to(world(candidate))
				if d<dist:
					best = candidate
					dist = d
		if dist<INF:break
	return best

func clear_line(a:Vector2,b:Vector2) -> bool:
	var n := maxi(1,ceili(a.distance_to(b)/.1))
	for i in range(1,n+1):
		var p := a.lerp(b,float(i)/n)
		if field.limit(p).distance_squared_to(p)>.000004:return false
	return true

func plan(start:Vector2, target:Vector2) -> void:
	stop()
	goal = field.bounds(target)
	if clear_line(start,goal):
		points.append(goal)
		return
	var dest := nearest(goal)
	var path := grid.get_id_path(nearest(start),dest,true)
	if path.is_empty():return
	var last := world(path[-1])
	if path[-1]!=dest or not clear_line(last,goal):goal=last
	var current := start
	var j := 0
	while j < path.size():
		var k := path.size()-1
		while k>j and not clear_line(current,world(path[k])): k -= 1
		current = world(path[k])
		points.append(current)
		j = k+1
	if last.distance_to(goal)>.015:points.append(goal)

func stop() -> void:
	points.clear()
	stalled = 0.

func advance(pos:Vector2, dt:float) -> Vector2:
	if points.is_empty():return pos
	var target := points[0]
	var next := field.walk(pos,pos.move_toward(target,3.62*dt)-pos)
	stalled = stalled+dt if next.distance_to(pos)<.0001 else 0.
	if next.distance_to(target)<.035:
		points.remove_at(0)
		stalled=0.
	if stalled>.23:stop()
	return next
