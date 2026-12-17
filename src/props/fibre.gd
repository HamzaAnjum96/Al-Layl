@tool
extends "res://src/batch/plane.gd"
## Cords share a single mesh with their payload. When they break the
## dangling ends use the same brush, following each recoiling segment.

func _chain(a:Vector2,b:Vector2) -> void:
	var count := maxi(2,roundi(a.distance_to(b)/9.))
	var d := (b-a)/count
	var side := d.orthogonal().normalized()
	for i in count:
		# A flattened forged link alternates with a narrow edge-on link.
		var start := a+d*i
		var end := start+d
		if i%2==0:
			_strip(start-.19*d,end+.22*d,"21112e",4.6)
			_strip(start-side+.08*d,end-side,"955042",1.2)
		else:
			var mid := start+.5*d
			for s in [-1.,1.]:
				var shift:Vector2 = side*3.8*s
				_strip(start-.06*d,mid+shift,"1b1233",3.25)
				_strip(mid+shift,end+.06*d,"1b1233",3.25)
			_strip(mid-side*4.3,end-side,"e49754",1.3)
			_strip(start+side,mid+side*4.3,"885257",1.2)

func _strip(a:Vector2,b:Vector2,tint:String,w:float) -> void:
	l(tint,[a.x,a.y,b.x,b.y],w)

func _cord(a:Vector2,b:Vector2,w:float) -> void:
	var d := a.direction_to(b)
	var n := d.orthogonal()
	# Always light the same edge, even where the rigging changes direction.
	if n.dot(Vector2(-.83,-.55)) < 0.:n = -n
	_strip(a,b,"251333",w+2.4)
	_strip(a,b,"a14632",w)
	_strip(a+n*w*.09,b+n*w*.09,"ea8737",w*.74)
	_strip(a+n*w*.37,b+n*w*.37,"ffd475",w*.26)
	var along := d*w*.68
	var across := n*w*.43
	var pitch := maxf(4.5,w)
	for i in maxi(0,floori((a.distance_to(b)-w)/pitch)):
		var base := a+d*(w*.3+pitch*i)
		var foot := base-across
		var head := base+across+along
		fill_shape(PackedVector2Array([foot,head,head+along*.27,foot+along*.44]),Color("8d3938"))
		fill_shape(PackedVector2Array([base,head-along*.46,head,base+along*.29]),Color("ffe793"))
