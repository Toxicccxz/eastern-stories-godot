extends RefCounted

## Sedimentary rock. Tilt the whole formation, then split it along its bedding
## planes. Each course has its own missing corners and a dark, recessed joint.
## One vertex-coloured surface per prop so the normal local reveal also works
## through a projecting shelf or underneath a span.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")

var _root: Node3D
var _rng: RandomNumberGenerator
var _stone: Array[Color] = []
var _skin := SurfaceTool.new()
var _dip: Vector2
var _straw: Color


func _init(s: Shapes, root: Node3D, colors: Array, growth: String = "ad8e42") -> void:
	_root = root
	_rng = Shapes.spot_rng(root.position)
	for hex: String in colors:
		_stone.append(s.color(hex))
	_straw = s.color(growth)
	_skin.begin(Mesh.PRIMITIVE_TRIANGLES)


func crag(w: float, d: float, height: float) -> void:
	_dip = Vector2(0.34,-0.16)
	# A split summit. The fins run from foot to tip, sharing the same seams.
	var peak := Vector3(w*0.18,height,-d*0.19)
	_spur(Vector3(0,0,-d*0.08),peak,w*0.74,d*0.69)
	_spur(Vector3(-w*0.23,0,d*0.15),Vector3(-w*0.32,height*0.68,d*0.06),w*0.38,d*0.49)
	_spur(Vector3(w*0.13,0,d*0.26),Vector3(w*0.35,height*0.82,d*0.15),w*0.43,d*0.40)
	_blade(peak,Vector3(w*0.58,0.28,d*0.28),_rock(0.7))
	_tuft(peak,0.96)
	_finish("SplitCrag")


## A continuous fluted face. Edges persist across the beds, broken only by
## thin, hard veins, so the formation reads as one eroded mass.
func _spur(base: Vector3, tip: Vector3, w: float, d: float) -> void:
	var section := PackedVector2Array([Vector2(0.44,0.23),Vector2(0.16,0.46),
		Vector2(-0.39,0.50),Vector2(-0.28,0.21),Vector2(-0.51,0.16),
		Vector2(-0.42,-0.48),Vector2(0.32,-0.42),Vector2(0.55,-0.28)])
	var last := PackedVector3Array()
	var y := -0.5
	while true:
		var t := clampf(y/tip.y,0.0,1.0)
		var at := base.lerp(tip,t*t)
		at.y = y
		var scale := 1.0-0.46*t*t+0.06*sin(y*2.5)
		var ring := PackedVector3Array()
		for corner: Vector2 in section:
			var r := scale*_rng.randf_range(0.95,1.05)
			var offset := Vector3(w*corner.x,0,d*corner.y)*r
			ring.append(_slant(at+offset))
		var tone := _rock(0.12+0.6*t+0.19*sin(y*3.5))
		for i: int in ring.size():
			var j := (i+1)%ring.size()
			if not last.is_empty():
				var tint := tone.darkened(0.065*(i%3))
				_face(last[i],last[j],ring[j],ring[i],tint.darkened(0.18),tint)
			if y == tip.y:
				_triangle(_slant(tip),ring[i],ring[j],tone)
		if y == tip.y:
			break
		if y > 0.0 and _rng.randf() < 0.37:
			var rim := at+Vector3(-w*0.10,0,d*0.23)*scale
			_blade(rim,Vector3(w*0.96,0.14,d*0.67)*scale,tone.lightened(0.08))
			if t > 0.45:
				_tuft(rim+Vector3(0,0,d*0.26*scale),0.57)
		last = ring
		y = minf(tip.y,y+_rng.randf_range(0.19,1.12))


func span(w: float, d: float, height: float, thickness: float, air: VoxelAmbience, grit: String) -> void:
	_dip = Vector2(0.07,-0.19)
	for side: float in [-1.0,1.0]:
		var base := Vector3(w*side*0.468,0,0)
		_spur(base,Vector3(w*side*0.399,height,0),w*0.156,d*1.21)
		_spur(base+Vector3(0,0,d*0.33),Vector3(w*side*0.38,height*0.89,d*0.27),w*0.114,d*0.58)
		for i: int in 4:
			var reach := 0.031*i
			var at := Vector3(w*side*(0.465-reach),height-thickness*(1.32-0.34*i),0)
			_blade(at,Vector3(w*(0.20+reach),thickness*0.68,d*1.05),_rock(0.12+i*0.10))
	# The span is split lengthwise. Each ledge follows a different fault,
	# exposing dark rock at the bottom of the cracks.
	_blade(Vector3.UP*height,Vector3(w,thickness*0.87,d*0.76),_rock(0.0).darkened(0.38))
	_layer(w,d,height-0.25*thickness,thickness*0.88,-0.16,[-0.54,-0.36,0.19,0.55])
	_layer(w,d,height-0.22*thickness,thickness*0.79,0.18,[-0.55,-0.21,-0.13,0.26,0.53])
	_layer(w,d,height+0.34*thickness,thickness*0.52,-0.22,[-0.54,-0.12,0.16,0.55])
	_layer(w,d,height+0.29*thickness,thickness*0.54,0.17,[-0.53,-0.31,0.09,0.185,0.56])
	for i: int in 12:
		var x := _rng.randf_range(-0.38,0.35)*w
		var at := Vector3(x,height-0.58*thickness,d*_rng.randf_range(-0.34,0.36))
		_blade(at,Vector3(w*_rng.randf_range(0.055,0.17),_rng.randf_range(0.29,0.87),d*0.29),_rock(0.17))
		if air != null and i < 2:
			var bottom := _slant(at)
			air.drip(_root,Vector3(x,0.02,at.z),bottom.y,grit)
	var crest := height+0.53*thickness
	for patch: Vector2 in [Vector2(-0.41,0.21),Vector2(-0.31,-0.25),Vector2(0.14,0.29),Vector2(0.42,-0.18)]:
		var centre := Vector3(w*patch.x,crest,d*patch.y)
		for i: int in 5:
			var at := centre+Vector3(_rng.randf_range(-0.42,0.39),0,_rng.randf_range(-0.17,0.17))
			_blade(at,Vector3(_rng.randf_range(0.32,0.87),0.24,0.31),_rock(_rng.randf()))
			_tuft(at,_rng.randf_range(0.50,1.18))
	_snag(Vector3(-w*0.37,crest-0.22,0))
	_finish("StoneSpan")


func _layer(w: float, d: float, h: float, thickness: float, z: float, cuts: Array) -> void:
	for i: int in cuts.size()-1:
		var x: float = (cuts[i]+cuts[i+1])*w*0.5
		var length: float = (cuts[i+1]-cuts[i])*w
		var centre := Vector3(x,h+_rng.randf_range(-0.08,0.08),d*z)
		var size := Vector3(length*1.05,thickness,d*_rng.randf_range(0.49,0.68))
		_blade(centre,size,_rock(_rng.randf_range(0.32,0.83)))
		var edge := centre+Vector3(length*0.13,thickness*0.31,d*z*1.19)
		_blade(edge,Vector3(length*0.68,0.16,d*0.20),_rock(0.84))


func _rock(t: float) -> Color:
	# Keep the common iron-rich base visible even on a bleached surface.
	var mid := _stone[mini(1,_stone.size()-1)]
	var warm := Color(mid.r,mid.g*0.71,mid.b*0.68)
	return _stone[0].lerp(warm,clampf(t,0.0,1.0)).lerp(_stone[_rng.randi_range(0,_stone.size()-1)],0.28)


func _slant(p: Vector3) -> Vector3:
	return p+Vector3.UP*(p.x*_dip.x+p.z*_dip.y)


## Thin flaking ledges, cut obliquely at both ends. The top tapers into
## a chipped corner and the lower edge is rough and undercut.
func _blade(centre: Vector3, size: Vector3, tone: Color) -> void:
	var profile := PackedVector2Array([Vector2(0.51,0.45),Vector2(-0.27,0.49),
		Vector2(-0.50,0.24),Vector2(-0.46,-0.51),Vector2(0.39,-0.47),Vector2(0.53,-0.28)])
	var bottom := PackedVector3Array()
	var top := PackedVector3Array()
	var rake := _rng.randf_range(0.27,0.59)
	var tilt := _rng.randf_range(-0.09,0.06)
	for point: Vector2 in profile:
		var edge := Vector3(point.x*size.x-rake*point.y*size.z,0,point.y*size.z)*_rng.randf_range(0.91,1.08)
		edge.y = edge.x*tilt
		var toe := Vector3(size.y*0.22,-size.y*_rng.randf_range(0.29,0.78),0)
		bottom.append(_slant(centre+edge*_rng.randf_range(0.70,1.03)+toe))
		top.append(_slant(centre+edge+Vector3.UP*size.y*_rng.randf_range(0.39,0.54)))
	var under := _slant(centre-Vector3.UP*size.y*0.61)
	var crown := _slant(centre+Vector3.UP*size.y*0.51)
	for i: int in top.size():
		var j := (i+1)%top.size()
		var side := tone.darkened(_rng.randf_range(0,0.26))
		_face(bottom[i],bottom[j],top[j],top[i],side.darkened(0.39),side)
		_triangle(crown,top[i],top[j],tone.darkened(_rng.randf_range(0.0,0.11)))
		_triangle(under,bottom[j],bottom[i],side.darkened(0.36))
		if size.x > 1.8 and size.y > 0.31 and (i == 0 or i == 3):
			_crack(top[i],top[j],crown,tone)


## Start on the exposed lip, then taper across the same inclined facet.
func _crack(a: Vector3, b: Vector3, centre: Vector3, tone: Color) -> void:
	var along := (b-a).normalized()
	var mouth := a.lerp(b,0.34+0.18*sin(centre.x*3.5))+Vector3.UP*0.013
	var kink := mouth.lerp(centre,0.34)+along*0.13+Vector3.UP*0.007
	var seam := tone.darkened(0.62)
	_face(mouth-along*0.042,mouth+along*0.042,kink+along*0.025,kink-along*0.025,seam,seam)
	_triangle(kink-along*0.025,kink+along*0.025,kink.lerp(centre,0.84)+Vector3.UP*0.012,seam)
	_triangle(kink-along*0.018,kink+along*0.018,kink.lerp(centre,0.32)+along*0.22+Vector3.UP*0.01,tone.darkened(0.40))


func _snag(base: Vector3) -> void:
	var foot := _slant(base)
	var elbow := foot+Vector3(-0.16,0.92,0.03)
	var fork := elbow+Vector3(0.73,0.42,-0.10)
	_branch(foot,elbow,0.13)
	_branch(elbow,fork,0.10)
	_branch(fork,fork+Vector3(0.27,0.49,0),0.056)
	_branch(fork,fork+Vector3(0.91,0.07,0.05),0.047)
	_branch(elbow,elbow+Vector3(-0.38,0.43,0.18),0.065)
	_branch(elbow,elbow+Vector3(0.62,0.04,0.38),0.043)


func _branch(a: Vector3, b: Vector3, radius: float) -> void:
	var across := (b-a).cross(Vector3.BACK).normalized()*radius
	var offset := (b-a).normalized().cross(across)
	var bark := _stone[0].darkened(0.63)
	var loop := PackedVector3Array([across,offset,-across,-offset])
	for i: int in 4:
		var p := loop[i]
		var q := loop[(i+1)%4]
		_face(a+q,a+p,b+p*0.56,b+q*0.56,bark,bark.lightened(0.09))
		_triangle(b,b+q*0.56,b+p*0.56,bark.lightened(0.25))


func _tuft(base: Vector3, scale: float) -> void:
	for blade: int in 13:
		var root := _slant(base+Vector3(_rng.randf_range(-0.16,0.16),-0.11,_rng.randf_range(-0.13,0.13)))
		var tip := root+Vector3(_rng.randf_range(-0.08,0.59),_rng.randf_range(0.36,0.86),_rng.randf_range(-0.24,0.29))*scale
		var width := Vector3(0.026,0,0.031 if blade%2 else -0.031)
		var tint := _straw.lerp(Color("ffcf54"),_rng.randf_range(0.26,0.89))
		_triangle(root-width,root+width,tip,tint)
		_triangle(root+width,root-width,tip,tint)


func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, shade: Color, tone: Color) -> void:
	_skin.set_normal((d-b).cross(c-a).normalized())
	_skin.set_color(shade.srgb_to_linear())
	_skin.add_vertex(a)
	_skin.add_vertex(b)
	_skin.set_color(tone.srgb_to_linear())
	_skin.add_vertex(c)
	_skin.add_vertex(c)
	_skin.add_vertex(d)
	_skin.set_color(shade.srgb_to_linear())
	_skin.add_vertex(a)


func _triangle(a: Vector3, b: Vector3, c: Vector3, tone: Color) -> void:
	_skin.set_normal((c-a).cross(b-a).normalized())
	_skin.set_color(tone.srgb_to_linear())
	_skin.add_vertex(a)
	_skin.add_vertex(b)
	_skin.add_vertex(c)


func _finish(title: String) -> void:
	var rock := MeshInstance3D.new()
	rock.name = title
	_skin.index()
	rock.mesh = _skin.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	rock.material_override = material
	_root.add_child(rock)
