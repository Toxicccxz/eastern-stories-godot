extends Node3D

## A hollow tangle of sun-bleached stems. The ends of a run are hidden
## in tall grass. Each new gust releases the plant on a different line.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var _start: Vector3
var _along: Vector3
var _across: Vector3
var _length: float
var _radius: float
var _run := 0.0
var _rest := 0.0
var _phase := 0.0
var _speed := 0.0
var _scatter: RandomNumberGenerator


func _init(shapes: Shapes, drift: Dictionary) -> void:
	var a: Array = drift["from"]
	var b: Array = drift["to"]
	_start = VoxelMapGeometry.point(Vector2(a[0],a[1]))
	var finish := VoxelMapGeometry.point(Vector2(b[0],b[1]))
	_length = _start.distance_to(finish)
	_along = _start.direction_to(finish)
	_across = Vector3.UP.cross(_along)
	_radius = clampf(drift.get("radius",0.34),0.1,0.6)
	_scatter = Shapes.spot_rng(_start,361)
	_rest = _scatter.randf_range(0.6,3.0)
	visible = false
	shapes.compact[self] = true
	# Fork the brittle branches near the shell. Gaps preserve the silhouette
	# of the road and the spokes cast little moving shadows as it rolls.
	for i: int in 18:
		var y := (i+0.5)/9.0-1.0
		var r := sqrt(1.0-y*y)
		var axis := Vector3(cos(i*2.4)*r,y,sin(i*2.4)*r)
		var elbow := axis*_radius*_scatter.randf_range(0.56,0.78)
		var side := axis.cross(Vector3.UP).normalized()
		_stem(shapes,Vector3.ZERO,elbow,0.131,"744331")
		for sign_x: int in [-1,1]:
			var tip := (axis+side*sign_x*_scatter.randf_range(0.13,0.39)).normalized()*_radius
			_stem(shapes,elbow,tip,0.103,"d69c48" if i%3 else "a76432")
			if (i+sign_x)%3==0:
				shapes.box(self,tip,Vector3(0.18,0.11,0.21)*_radius,"f4c772")


func _stem(shapes: Shapes, a: Vector3, b: Vector3, width: float, tone: String) -> void:
	var turn := Quaternion(Vector3.UP,a.direction_to(b))
	shapes.tilted_box(self,(a+b)*0.5,Vector3(width*_radius,a.distance_to(b)+0.012,width*_radius),tone,turn.get_euler())


func advance(delta: float, wind: Vector2) -> void:
	if _length < _radius*4.0:
		return
	var push := maxf(0.0,wind.dot(Vector2(_along.x,_along.z)))
	if not visible:
		_rest -= delta*(0.5+push)
		if _rest>0.0:
			return
		_phase = _scatter.randf_range(0.0,TAU)
		_speed = _scatter.randf_range(2.5,3.8)
		_run = 0.0
		visible = true
	_run += delta*_speed*(0.58+0.79*push+0.14*sin(_run*1.13+_phase))
	if _run>=_length:
		visible = false
		_rest = _scatter.randf_range(4.5,11.5)
		return
	var roll := _run/_radius
	var t := fposmod(roll*0.164+_phase,1.0)
	var bounce := 4.0*t*(1.0-t)*(0.18+0.24*push)
	var clear := smoothstep(0.0,_radius*2.0,minf(_run,_length-_run))
	var lift := _radius*lerpf(-1.08,1.04+bounce,clear)
	var sway := sin(_run*0.95+_phase)*0.25+sin(_phase)*0.56
	position = _start+_along*_run+_across*sway+Vector3.UP*lift
	basis = Basis(_across,roll)*Basis(_along,sin(roll*0.31)*0.4+_phase)
