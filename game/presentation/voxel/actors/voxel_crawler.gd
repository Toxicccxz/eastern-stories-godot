extends VoxelBeast

## A crawling, segmented body (a rock leech): low on the ground and never still, its
## segments rippling (蠕蠕而动). Faces +z like the other figures; colours from the look.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var colors: Array = ["8f8c84","a29f96","7b786f"]
var spots: String = "dedad0"
var mouth: String = "e8e2d0"
## How far its joints come apart as it strikes.
const LINK: float = 0.175
var clock: float = 0.0
var walking: bool = false
var _segments: Array[Node3D] = []
var leech: bool = false
var girth: float = 1.0
var proximity: float = 0.0
var fallen: bool = false
var _pace: float = 1.0
var _attention: float = 0.0
var _sucker: Node3D

## Diameters from the head to the narrow root of the rear sucker.
const RINGS: Array[float] = [0.33, 0.29, 0.32, 0.36, 0.38, 0.36, 0.31, 0.24, 0.18]

func _ready() -> void:
	if leech:
		_build_leech()
		_process(0.0)
		return
	clock = float(get_index())*0.91
	var s := Shapes.new()
	for i: int in 6:
		var segment := Node3D.new()
		segment.position = Vector3(0,0,0.42-i*0.16)
		add_child(segment)
		_segments.append(segment)
		var span: float = 0.34-absf(i-1.5)*0.035
		s.box(segment,Vector3(0,0.13,0),Vector3(span,0.22,0.17),String(colors[i%colors.size()]))
		if i%2==1:
			s.box(segment,Vector3(span*0.22,0.245,0),Vector3(0.06,0.02,0.06),spots)
	# The head: a round sucker ringed with pale teeth (六对白森森的牙齿).
	s.box(_segments[0],Vector3(0,0.13,0.1),Vector3(0.24,0.18,0.06),"5b4c47")
	for tooth: int in 6:
		var a: float = tooth*TAU/6.0
		s.box(_segments[0],Vector3(cos(a)*0.08,0.13+sin(a)*0.06,0.135),Vector3(0.035,0.035,0.03),mouth)
	s.flush()

func _process(delta: float) -> void:
	if leech:
		if not fallen or delta == 0.0:
			if fight == null:
				clock += delta*_pace*(1.9 if walking else 1.0)
			_attention = move_toward(_attention, proximity, delta*2.5)
			_pose_leech()
		return
	if fight == null:
		clock += delta*(2.6 if walking else 1.0)
	var lies := PackedVector3Array()
	for i: int in _segments.size():
		var wave: float = sin(clock*3.0-i*0.9)
		lies.append(Vector3(wave*0.05, maxf(0.0,wave)*0.05, 0.42-i*0.16))
		_segments[i].transform = Transform3D(Basis.IDENTITY, lies[i])
		_segments[i].scale = Vector3(1.0-wave*0.06,1.0+wave*0.08,1.0)
	if fight == null:
		return
	# The head end thrown up and out at the other, the rest drawn along after it.
	var to: PackedVector3Array = lies.duplicate()
	for i: int in to.size():
		var near: float = pow(maxf(0.0,1.0-i/3.0),2.0)
		to[i] += Vector3(0, 0.16*absf(fight.head)*near-_up()*(1.0-near), 0.13*fight.head*near)
	_draw_along(_segments, lies, to, LINK, minf(1.0,(absf(fight.head)+_up())*2.0))


func _build_leech() -> void:
	# The model is always child zero. Stagger the actors, including their tempo.
	var slot: int = get_parent().get_index()
	clock = fposmod(slot*3.81966, 10.0)
	_pace = 1.0+0.16*sin(slot*1.83)
	var s := Shapes.new()
	var skin := String(colors[0])
	var ridge := String(colors[1 % colors.size()])
	var flank := String(colors[2 % colors.size()])
	var seam := s.color(flank).darkened(0.33).to_html(false)
	for i: int in RINGS.size():
		var ring := Node3D.new()
		add_child(ring)
		_segments.append(ring)
		var width: float = RINGS[i]*girth
		var h: float = RINGS[i]*0.35
		# A dark flexible join shows between the raised folds as they stretch.
		s.box(ring, Vector3.ZERO, Vector3(width*0.80,h*1.65,0.185), seam)
		s.box(ring, Vector3(0,-h*0.18,0), Vector3(width,h*1.25,0.124), flank)
		s.box(ring, Vector3(0,h*0.28,0), Vector3(width*0.91,h*1.07,0.12), skin)
		s.box(ring, Vector3(0,h*0.77,0), Vector3(width*0.64,h*0.52,0.105), ridge)
		if not spots.is_empty() and i < RINGS.size()-1:
			var side: float = 1.0 if i%2 == 0 else -1.0
			s.box(ring, Vector3(side*width*0.22,h*1.04,0.003), Vector3(0.070,0.019,0.067), spots)
			if i%3 != 1:
				s.box(ring, Vector3(-side*width*0.40,h*0.82,-0.013), Vector3(0.044,0.022,0.043), spots)
	# A flattened foot stays planted at the back as the middle arches.
	s.box(_segments.back(), Vector3(0,-0.042,-0.045), Vector3(0.23,0.061,0.151), flank)
	_sucker = Node3D.new()
	add_child(_sucker)
	s.box(_sucker, Vector3.ZERO, Vector3(0.32,0.214,0.114), "904e4b")
	s.box(_sucker, Vector3(0,0,0.003), Vector3(0.224,0.296,0.108), "b77565")
	s.box(_sucker, Vector3(0,0,0.057), Vector3(0.227,0.161,0.031), "391f29")
	s.box(_sucker, Vector3(0,0,0.058), Vector3(0.158,0.212,0.032), "391f29")
	# 六对白森森的牙齿: six pairs against the dark throat, pointing inwards.
	for pair: int in 6:
		for offset: float in [-0.19, 0.19]:
			var a: float = pair*TAU/6.0+offset
			var tip := Vector3(cos(a)*0.104,sin(a)*0.094,0.082)
			s.tilted_box(_sucker, tip, Vector3(0.061,0.029,0.04), mouth, Vector3(0,0,a))
	# One wet surface per moving piece. The carried light glides over the folds.
	if not fallen:
		s._plain_material().roughness = 0.25
	s.pool_plain_colours()
	s.flush()


func _take_pose() -> void:
	_process(0.0)


func part_at(part: StringName) -> Vector3:
	if leech:
		return _sucker.global_transform*Vector3(0,0,0.09) if part in [&"jaws",&"paw",&"hoof"] else _segments[1].global_transform*Vector3(0,0.05,0.05)
	match part:
		&"jaws", &"paw", &"hoof":
			return _segments[0].global_transform*Vector3(0,0.13,0.16)
		&"crown":
			return _segments[0].global_transform*Vector3(0,0.24,0.03)
	return _segments[0].global_transform*Vector3(0,0.12,0.1)


func leaps() -> float:
	return (0.35 if leech else 0.55)*size()


func is_hard() -> bool:
	return false


## The sucker and the tail can reach past the usual pick rectangle, particularly
## on a tight bend. Track the arc in screen space without moving the NPC.
func pick_distance(camera: Camera3D, at: Vector2) -> float:
	if not leech or _sucker == null:
		return INF
	var start := camera.unproject_position(_sucker.global_position)
	var radius := start.distance_to(camera.unproject_position(_sucker.global_position + camera.global_basis.x*0.18*scale.x*girth))
	var nearest := INF
	for i: int in range(0,_segments.size(),2):
		var tip := camera.unproject_position(_segments[i].global_position)
		var hit := Geometry2D.get_closest_point_to_segment(at,start,tip)
		nearest = minf(nearest,at.distance_to(hit))
		start = tip
	return nearest if nearest<=radius else INF


func set_downed(down: bool) -> void:
	if fallen == down:
		return
	fallen = down
	_attention = 0.0
	_pose_leech()


func _pose_leech() -> void:
	# Pull into a C, pause, then reach out. A shorter travelling pulse runs down
	# the skin even at rest. Both motions stay centred on the actor's pick point.
	var phase: float = clock*2.17+0.65*sin(clock*1.18)
	var gather: float = smoothstep(-0.72,0.88,sin(phase))
	var curl: float = (0.09+0.24*gather)*sin(clock*1.09+0.7)
	var lift: float = 0.03+0.055*(1.0-gather)+0.105*_attention
	if fallen:
		lift = 0.0
	for i: int in _segments.size():
		var t: float = float(i)/(_segments.size()-1)
		var u: float = 1.0-2.0*t
		var ripple: float = sin(clock*3.61-t*5.3)
		var x: float = curl*(u*u-0.4)+0.064*ripple
		var y: float = RINGS[i]*0.35+lift*pow(1.0-t,5.0)
		if not fallen:
			y += (0.014+0.10*gather+0.012*ripple)*(1.0-u*u)
		var z: float = u*(0.472-0.158*gather)-0.035+0.025*ripple
		_segments[i].position = Vector3(x,y,z)
	if fight != null:
		# The head end reared, then thrown out at the other.
		for i: int in 6:
			var near: float = pow(1.0-i/6.0,2.0)
			_segments[i].position += Vector3(0,0.42*absf(fight.head),(0.24 if fight.head > 0.0 else 0.16)*fight.head)*near
		# (Its hinder part stays on the ground, however high the head goes.)
		for i: int in _segments.size():
			_segments[i].position.y -= _up()*(1.0-pow(1.0-float(i)/(_segments.size()-1),2.0))
	# Turn along the actual arc. Stretch the join on the outside of tight bends.
	for i: int in _segments.size():
		var ring: Node3D = _segments[i]
		var front: Vector3 = _segments[maxi(0,i-1)].position-ring.position
		var back: Vector3 = ring.position-_segments[mini(i+1,_segments.size()-1)].position
		var arc := Basis.looking_at(front+back, Vector3.UP, true)
		var step: float = maxf(front.length(),back.length())
		var swell: float = clampf(1.0+(0.12-step)*1.9,0.92,1.1)
		ring.basis = arc.scaled_local(Vector3(swell,swell,maxf(0.81,step/0.125)))
	# Follow the head's turn without stretching the mouth with the neck.
	var head: Node3D = _segments[0]
	var gape: float = 0.83+0.12*sin(clock*4.16)+0.14*_attention
	var tilt := Basis(Vector3.RIGHT,0.0 if fallen else -0.38-0.16*_attention)
	_sucker.position = head.transform*Vector3(0,0.0 if fallen else 0.025,0.087)
	_sucker.basis = head.basis.orthonormalized()*tilt.scaled_local(Vector3(1,gape,1))
