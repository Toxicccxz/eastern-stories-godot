extends RefCounted

## One fruiting patch, with only the curled lips picking out the dark.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const SIDES := 14
var _skin := SurfaceTool.new()
var _lips := SurfaceTool.new()
var _tip: Color
var _cap: Color
var _edge: Color


func draw(s: Shapes, root: Node3D, colors: Array, count: int, w: float, d: float) -> void:
	if count <= 0:
		return
	_tip = s.color(colors[0])
	_cap = s.color(colors[mini(1,colors.size()-1)])
	_edge = s.color(colors[-1])
	var rng := Shapes.spot_rng(root.position)
	var phase := rng.randf()*TAU
	_skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lips.begin(Mesh.PRIMITIVE_TRIANGLES)
	# One open bell near the centre and younger, more tightly furled
	# buttons leaning away from it. Only their feet touch the ground.
	var scale := clampf(sqrt(w*d),0.61,1.13)
	for i: int in count:
		var a := phase+i*2.4+rng.randf_range(-0.24,0.24)
		var outward := Vector3(cos(a),0,sin(a))
		var distance := 0.04 if i == 0 else 0.35*sqrt((i+1.0)/count)
		var foot := outward*Vector3(w,0,d)*distance
		var age := 1.0 if i == 0 else rng.randf_range(0.34,0.88)
		var height := scale*(0.09+0.23*age)*rng.randf_range(0.86,1.08)
		var radius := scale*(0.054+0.139*age)
		var lean := outward*rng.randf_range(0.12,0.58)
		var centre := foot+(Vector3.UP+lean)*height
		_stem(foot,centre,radius)
		_bell(centre,Basis(Quaternion(Vector3.UP,(Vector3.UP+lean).normalized())),radius,age,a)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.42
	var glow := material.duplicate() as StandardMaterial3D
	glow.emission_enabled = true
	glow.emission = _edge
	glow.emission_energy_multiplier = 0.33
	_skin.set_material(material)
	_lips.set_material(glow)
	_skin.index()
	_lips.index()
	var patch := MeshInstance3D.new()
	patch.name = "BellCaps"
	patch.mesh = _lips.commit(_skin.commit())
	root.add_child(patch)


func _stem(foot: Vector3, centre: Vector3, radius: float) -> void:
	var waist := foot.lerp(centre,0.31)+Vector3.UP*radius*0.31
	var head := centre+Vector3.UP*radius*0.34
	var stem := _edge.lerp(Color("ead8ba"),0.56)
	for i: int in 6:
		var a := TAU*i/6.0
		var b := TAU*(i+1)/6.0
		var p := Vector3(cos(a),0,sin(a))*radius*0.14
		var q := Vector3(cos(b),0,sin(b))*radius*0.14
		_face(_skin,foot+p*1.78,foot+q*1.78,waist+q,waist+p,stem.darkened(0.28))
		_face(_skin,waist+p,waist+q,head+q,head+p,stem)


func _bell(centre: Vector3, tilt: Basis, radius: float, age: float, phase: float) -> void:
	var up := tilt.y*radius
	var rise := 1.58-age*0.77
	var crown := centre+up*rise
	var pigment := _tip.lerp(_cap,age*0.76)
	var rim := PackedVector3Array()
	var shoulder := PackedVector3Array()
	for i: int in SIDES:
		var a := TAU*i/SIDES
		var side := tilt*Vector3(cos(a),0,sin(a))*radius
		var pleat := 1.0 if i%2 else 0.93
		rim.append(centre+side*pleat+up*(0.09*sin(3.0*a+phase)+0.04*cos(5.0*a)))
		shoulder.append(centre+side*(0.82-age*0.27)+up*rise*0.80)
	for i: int in SIDES:
		var j := (i+1)%SIDES
		var fold := pigment.darkened(0.15 if i%2 else 0.0)
		var a := rim[i]+up*0.14
		var b := rim[j]+up*0.14
		_tri(_skin,centre+up*0.26,rim[j],rim[i],_edge.darkened(0.38 if i%2 else 0.12))
		_face(_lips,rim[i],rim[j],b,a,_edge)
		_face(_skin,a,b,shoulder[j],shoulder[i],fold)
		_tri(_skin,crown,shoulder[i],shoulder[j],_tip.lerp(fold,0.47))
		if age > 0.57 and i%5 == 1:
			# A little fleck sits on this facet, so it follows even a tilted cap.
			var p := shoulder[i]+up*0.026
			var q := shoulder[j]+up*0.026
			var middle := p.lerp(q,0.5)
			var peak := crown+up*0.026
			_tri(_skin,middle.lerp(peak,0.48),p.lerp(peak,0.08),q.lerp(peak,0.08),_edge.lightened(0.36))


func _face(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	_tri(s,a,b,c,tint)
	_tri(s,a,c,d,tint)


func _tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	s.set_normal((c-a).cross(b-a).normalized())
	s.set_color(tint.srgb_to_linear())
	s.add_vertex(a)
	s.add_vertex(b)
	s.add_vertex(c)
