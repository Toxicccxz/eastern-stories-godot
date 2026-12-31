extends VoxelBeast

## A snake: a long body laid in an S on the ground that ripples as it goes, its head held
## low or reared up to strike (`rear`: 昂首吐信), a forked tongue flicking. Faces +z like
## the other figures; banded colours, belly and an optional crest (the serpent's 肉瘤)
## from the look.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Dragon = preload("res://presentation/voxel/actors/voxel_dragon.gd")
var colors: Array = ["2b2a26","3a3833","23221f"]
var belly: String = "8a7f62"
var bands: String = ""
var crest: String = ""
var scutes: String = ""
var rear: bool = false
var dragon: bool = false
var fallen: bool = false
var _dragon: Dragon
var segments_count: int = 10
var clock: float = 0.0
var walking: bool = false
var _segments: Array[Node3D] = []
var _tongue: Node3D

func _ready() -> void:
	if dragon:
		# Each figure is its actor's first child. Take the phase from the actor instead.
		clock = float(get_parent().get_index())*2.4
		_dragon = Dragon.new()
		_dragon.build(self, colors, belly, bands, crest, fallen)
		_process(0.0)
		return
	clock = float(get_index())*1.37 if scutes.is_empty() else float(get_parent().get_index())*2.4
	var s := Shapes.new()
	for i: int in segments_count:
		var segment := Node3D.new()
		add_child(segment)
		_segments.append(segment)
		var t: float = float(i)/(segments_count-1)
		var thick: float = lerpf(0.2,0.08,t*t) if i>0 else 0.18
		s.box(segment,Vector3(0,thick*0.5,0),Vector3(thick*1.25,thick,0.2),String(colors[i%colors.size()]))
		s.box(segment,Vector3(0,0.012,0),Vector3(thick*1.1,0.024,0.18),belly)
		if not scutes.is_empty():
			# Overlap the raised bends. The belly plates continue around their front.
			var scale_tint := Color(scutes).darkened(0.12*(i%3)).to_html(false)
			s.box(segment,Vector3(0,thick,0),Vector3(thick*0.59,0.033,0.14),scale_tint)
			for side: int in [-1,1]:
				s.box(segment,Vector3(side*thick*0.56,thick*0.74,-0.02),Vector3(0.047,0.055,0.11),scale_tint)
			if rear and i in [1,2,3]:
				s.box(segment,Vector3(0,0.17,0.055),Vector3(0.23,0.21,0.2),String(colors[i%colors.size()]))
				s.box(segment,Vector3(0,0.14,0.152),Vector3(0.13,0.097,0.033),belly)
		if not bands.is_empty() and i%2==1:
			s.box(segment,Vector3(0,thick*0.5,0),Vector3(thick*1.3,thick*1.04,0.07),bands)
	var head: Node3D = _segments[0]
	s.box(head,Vector3(0,0.12,0.13),Vector3(0.22,0.14,0.2),String(colors[0]))
	for side: float in [-1.0,1.0]:
		s.box(head,Vector3(side*0.08,0.17,0.17),Vector3(0.04,0.04,0.04),"d8c24a")
	if not scutes.is_empty():
		s.box(head,Vector3(0,0.08,0.17),Vector3(0.21,0.045,0.175),belly)
		for side: int in [-1,1]:
			s.box(head,Vector3(side*0.096,0.176,0.196),Vector3(0.056,0.056,0.065),"f8af2e")
			s.box(head,Vector3(side*0.119,0.177,0.22),Vector3(0.018,0.043,0.024),"140f0a")
			s.box(head,Vector3(side*0.089,0.21,0.19),Vector3(0.098,0.037,0.099),scutes)
		if not crest.is_empty():
			s.box(head,Vector3(0,0.302,0.094),Vector3(0.11,0.056,0.121),Color(crest).lightened(0.16).to_html(false))
	if not crest.is_empty():
		s.box(head,Vector3(0,0.24,0.08),Vector3(0.16,0.12,0.18),crest)
	_tongue = Node3D.new()
	_tongue.position = Vector3(0,0.1,0.24)
	head.add_child(_tongue)
	for side: float in [-1.0,1.0]:
		s.tilted_box(_tongue,Vector3(side*0.015,0,0.06),Vector3(0.015,0.012,0.12),"c43a32",Vector3(0,side*0.25,0))
	s.flush()

func dragon_head() -> Vector3:
	return _dragon.head_position() if _dragon != null else global_position


## A scene supplies the clock and the path in world space. Neither the
## character's footing nor its combat pose changes hands.
func guide_dragon(line: PackedVector3Array, face: Vector3, weight: float) -> void:
	if _dragon == null or fallen or fight != null:
		return
	_dragon.pose(clock, false, 0.0, false)
	if weight > 0.0:
		var local := global_transform.affine_inverse()
		_dragon.follow(local * line, (local.basis * face).normalized(), weight)


## A dragon folds down over its coils. Wake at the same phase of the stroke.
func set_downed(value: bool) -> void:
	if _dragon == null or fallen == value:
		return
	fallen = value
	_dragon.pose(clock, walking, 0.0, fallen)
	set_process(not fallen)


func _process(delta: float) -> void:
	if _dragon != null:
		# Remains are posed once with delta zero after their clock is seeded.
		if fallen and delta > 0.0:
			return
		if fight == null:
			clock += delta*(1.7 if walking else 1.0)
		_dragon.pose(clock, walking, delta, fallen)
		if fight != null:
			_dragon.strike(fight.head, fight.nod, fight.gape, fight.still)
		return
	if fight == null:
		clock += delta*(3.0 if walking else 1.0)
	for i: int in _segments.size():
		var z: float = 0.2-i*0.17
		var wave: float = sin(clock*2.2-i*0.75)*(0.09+i*0.012)
		var lift: float = 0.0
		if rear and i<3:
			# The fore-body raised in a curve, the head level and watching.
			lift = (3-i)*0.17
			wave *= 0.3
			if not scutes.is_empty():
				z -= 0.093
				lift *= 0.94+0.07*sin(clock*1.6)
				wave += (3-i)*0.023*sin(clock*1.3)
		_segments[i].position = Vector3(wave,lift,z+(0.1 if rear and i<3 else 0.0))
		_segments[i].rotation.y = cos(clock*2.2-i*0.75)*0.35
	_tongue.visible = fposmod(clock*0.7,1.0) < 0.3
	if fight != null:
		_strike_pose(fight)
	elif _struck_out:
		_struck_out = false
		for segment: Node3D in _segments:
			segment.rotation.x = 0.0


## The fore-body reared and drawn back in a bend (head below 0), or shot out at the other, the rest drawn along
## after it (_draw_along()).
const FORE: int = 5
const LINK: float = 0.185
var _struck_out: bool = false

func _strike_pose(p: VoxelBeastPose) -> void:
	_struck_out = true
	var out: float = absf(p.head)
	var up: float = _up()
	var lies := PackedVector3Array()
	var to := PackedVector3Array()
	for i: int in _segments.size():
		var at: Vector3 = _segments[i].position
		lies.append(at)
		var near: float = maxf(0.0, 1.0-float(i)/FORE)
		if near > 0.0:
			at = Vector3(at.x*(1.0-out), maxf(at.y,out*(0.52 if p.head > 0.0 else 0.66)*near*near), at.z+(0.42*near if p.head > 0.0 else 0.2*near)*p.head)
			_segments[i].rotation.y *= 1.0-out
		at.y -= up*(1.0-near*near)
		to.append(at)
	_draw_along(_segments, lies, to, LINK, minf(1.0, (out + up)*2.0))
	_segments[0].rotation.x = p.nod-p.gape*0.3
	_tongue.visible = p.gape > 0.3


func _take_pose() -> void:
	_process(0.0)


func part_at(part: StringName) -> Vector3:
	if _dragon != null:
		return _dragon.part_at(part)
	match part:
		&"jaws", &"paw", &"hoof":
			return _segments[0].global_transform*Vector3(0,0.1,0.24)
		&"crown":
			return _segments[0].global_transform*Vector3(0,0.2,0.12)
	return _segments[1].global_transform*Vector3(0,0.12,0.1)


func leaps() -> float:
	return (0.2 if _dragon != null else 0.5)*size()
