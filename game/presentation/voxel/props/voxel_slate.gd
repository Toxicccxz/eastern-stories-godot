extends RefCounted

## Thin overlapping slate on a swept timber roof. The four slopes meet on the
## same lifted hips, including on the narrower pent eaves between storeys.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Chimes = preload("res://presentation/voxel/props/voxel_chimes.gd")

var s: Shapes
var root: Node3D
var look: Dictionary
var skin := SurfaceTool.new()
var bells := PackedVector3Array()
var half: Vector2
var height: float
var rise: float
var lift: float
var hip: float
var run: float
var slate: Color
var timber: String
var eave: bool
var seed: int
var style: String


func _init(shapes: Shapes, parent: Node3D, data: Dictionary) -> void:
	s = shapes
	root = parent
	look = data
	timber = String(look.get("timber","6f4a32"))
	slate = s.color(String(look.get("roof","64908e")))


func build(span: Vector2, h: float, air: VoxelAmbience, pent: bool = false) -> void:
	eave = pent
	height = h
	half = span*0.5
	seed = Shapes.place_seed(roundi(root.global_position.x),roundi(h*10),roundi(root.global_position.z))
	style = "pent" if eave else String(look.get("roof_form","gable"))
	run = float(look.get("skirt_depth",0.85))+0.1 if eave else half.y
	rise = run*0.46 if eave else float(look.get("rise",1.5))
	lift = float(look.get("eave_lift",0.28))*(0.78 if eave else 1.0)
	match style:
		"hip","pent": hip = run
		"xieshan": hip = run*0.42
		"shed": run *= 2.0
	if pent and look.get("stepped_tiles",false):
		const Stepped = preload("res://presentation/voxel/props/voxel_stepped_roof.gd")
		Stepped.new(s,root,null,look).build(span,h,air,true)
		for face: Vector3 in [Vector3.BACK,Vector3.FORWARD,Vector3.RIGHT,Vector3.LEFT]:
			_gallery(face,half.x if face.x==0 else half.y)
		return
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	for out: Vector3 in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
		if (out.x != 0 and hip == 0) or (out.z < 0 and style == "shed"):
			continue
		_slope(out)
	if not eave:
		_ridge()
	var part := MeshInstance3D.new()
	part.name = "SweptSlate"
	skin.index()
	part.mesh = skin.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	part.material_override = material
	root.add_child(part)
	if not bells.is_empty():
		Chimes.hang(root,air,bells,"bronze" if eave or look.has("skirt") else "mixed",0.95,String(look.get("bell","669282")))


## `inset` is measured uphill, `u` along a course. At a 歇山's upper gable
## the face stops narrowing while the flanks end in a horizontal joint.
func _point(out: Vector3, inset: float, u: float) -> Vector3:
	var reach: float = (half.x if out.x == 0 else half.y)-minf(hip,inset)
	var depth: float = (half.y if out.x == 0 else half.x)-inset
	var t: float = inset/run
	var up: float = rise*pow(t,1.5)+lift*pow(absf(u),5)*pow(1.0-t,2)
	return out*depth + out.rotated(Vector3.UP,PI/2)*u*reach + Vector3.UP*(height+up)


func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, base: Color, tip: Color) -> void:
	var normal := (d-b).cross(c-a).normalized()
	skin.set_normal(normal)
	skin.set_color(base.srgb_to_linear())
	skin.add_vertex(a)
	skin.add_vertex(b)
	skin.set_color(tip.srgb_to_linear())
	skin.add_vertex(c)
	skin.add_vertex(c)
	skin.add_vertex(d)
	skin.set_color(base.srgb_to_linear())
	skin.add_vertex(a)


func _beam(a: Vector3, b: Vector3, w: float, h: float, color: String) -> void:
	var v := b-a
	var pitch := -atan2(v.y,Vector2(v.x,v.z).length())
	s.tilted_box(root,(a+b)*0.5,Vector3(w,h,v.length()+0.014),color,Vector3(pitch,atan2(v.x,v.z),0))


func _slope(out: Vector3) -> void:
	var along: float = half.x if out.x == 0 else half.y
	var depth: float = run if out.x == 0 else hip
	var rows: int = maxi(3,ceili(depth/0.31))
	var cols: int = maxi(4,ceili(along*2.0/0.32))
	var lip := Vector3.UP*0.043
	var edge := slate.darkened(0.39)
	var bronze: String = String(look.get("corner_beasts","b58e51"))
	var tiles: bool = look.get("eave_tiles",false)
	var weathered: Array = look.get("worn_colors",["8a9e82","699289","acc2ab"])
	for i: int in cols:
		var u: float = i*2.0/cols-1.0
		var v: float = (i+1)*2.0/cols-1.0
		var a := _point(out,0.0,u)
		var b := _point(out,0.0,v)
		# Bargeboard, narrow line of gilt and the squared rafter ends.
		_beam(a-Vector3.UP*0.12,b-Vector3.UP*0.12,0.16,0.27,timber)
		_beam(a-Vector3.UP*0.17+out*0.081,b-Vector3.UP*0.17+out*0.081,0.03,0.035,"cb9450")
		var rafter := (a+b)*0.5-Vector3.UP*0.29
		_beam(rafter-out*0.34,rafter+out*0.013,0.11,0.105,timber)
		if tiles:
			s.tilted_box(root,(a+b)*0.5+out*0.106,Vector3(0.13,0.13,0.06),bronze,Vector3(0,atan2(out.x,out.z),PI/4))
		for k: int in rows:
			var inset: float = depth*(k+1)/rows
			var aa := _point(out,inset,u)
			var bb := _point(out,inset,v)
			var mark: int = Shapes.place_seed(i,k,int(out.x*3+out.z),seed)
			var clay := slate.lightened((mark%8)*0.016)
			if not weathered.is_empty() and mark%100 < float(look.get("worn",0.0))*80.0:
				clay = clay.lerp(s.color(String(weathered[(mark/100)%weathered.size()])),0.65)
			_face(aa,bb,b+lip,a+lip,clay.darkened(0.21),clay.lightened(0.04))
			_face(a+lip,b+lip,b,a,edge,edge)
			if i%2 == 0 and i>0:
				_beam(aa+lip,a+lip,0.051,0.068,clay.lightened(0.21).to_html(false))
			if out.x == 0 and (i==0 or i==cols-1):
				var p := aa if i==0 else bb
				var q := a if i==0 else b
				_beam(p+lip,q+lip,0.20,0.17,edge.to_html(false))
				_beam(p+lip*3,q+lip*3,0.085,0.072,slate.lightened(0.34).to_html(false))
			a = aa
			b = bb
	if look.get("bells",false):
		# Leave the doorway and its sign in the clear under a projecting porch.
		var count: int = maxi(3,roundi(along*2/(0.61 if eave or style=="shed" or look.has("skirt") else 1.18)))
		for i: int in count:
			var u: float = (i+0.5)*2/count-1.0
			if out.z>0 and absf(u*along)<1.62 and look.has("signboard") and eave and height < 4.0:
				continue
			bells.append(_point(out,0.0,u)-Vector3.UP*0.21)
	if eave:
		_gallery(out,along)


func _ridge() -> void:
	var width: float = half.x-hip
	var y: float = height+rise
	var cap := slate.lightened(0.32).to_html(false)
	if style == "shed":
		s.box(root,Vector3(0,y,-half.y),Vector3(half.x*2+0.09,0.19,0.17),cap)
		return
	if width > 0.03:
		s.box(root,Vector3(0,y+0.085,0),Vector3(width*2+0.28,0.28,0.29),slate.darkened(0.33).to_html(false))
		s.box(root,Vector3(0,y+0.24,0),Vector3(width*2+0.37,0.093,0.33),cap)
	for side: float in [-1.0,1.0]:
		if look.get("ridge_tips",false):
			var tip := Vector3(side*width,y+0.21,0)
			_beam(tip,tip+Vector3(side*0.45,0.28,0),0.18,0.22,cap)
			_beam(tip+Vector3(side*0.36,0.23,0),tip+Vector3(side*0.53,0.61,0),0.13,0.14,String(look.get("corner_beasts",cap)))
		if hip < run:
			# Boarded gable above the return slope, or the whole end of a plain gable.
			var foot: float = height+rise*pow(hip/run,1.5)
			var span: float = run-hip
			var count := ceili(span/0.17)
			for i: int in range(-count,count):
				var z: float = (i+0.5)*span/count
				var top: float = _point(Vector3.BACK,run-absf(z),1.0).y-foot
				s.box(root,Vector3(side*(width-0.08),foot+top*0.5,z),Vector3(0.11,top,span/count+0.005),timber)
			s.box(root,Vector3(side*(width-0.08),foot,0),Vector3(0.17,0.14,span*2),timber)


## The row of paper windows above a pent eave follows the building's own bay count.
func _gallery(out: Vector3, along: float) -> void:
	# Bring the paper screens out over the tiles so the eave above doesn't
	# hide them at a steep viewing angle. Both screens meet at a corner post.
	var inset := run*0.46
	var width := along-inset
	var post: String = String(look.get("posts",timber))
	var x_face: bool = out.x != 0
	var center := _point(out,inset,0.0)+Vector3.UP*0.71
	var across := out.rotated(Vector3.UP,PI/2)
	var n: int = maxi(1,roundi(width*4.0/float(look.get("bay",5))))
	var pitch := width*2/n
	_beam(center-across*width,center+across*width,0.13,1.49,timber)
	for i: int in n:
		var at := center+across*((i+0.5)*pitch-width)+out*0.10
		var aperture: float = pitch*0.75
		s.window(root,at,Vector3(0.09,0.96,aperture) if x_face else Vector3(aperture,0.96,0.09))
		for j: int in 7:
			var rail := at+across*aperture*(j/6.0-0.5)+out*0.058
			s.box(root,rail,Vector3(0.063,1.02,0.061),post)
		for edge: float in [-1.0,1.0]:
			var at_edge := at+Vector3.UP*edge*0.32+out*0.054
			_beam(at_edge-across*aperture/2,at_edge+across*aperture/2,0.045,0.05,post)
		s.box(root,at+across*pitch*0.5,Vector3(0.18,1.44,0.18),post)
		s.box(root,at+across*pitch*0.5+Vector3.UP*0.54+out*0.08,Vector3(0.32,0.15,0.32),"be8d4d")
	# The lower storey already has porch lanterns.
	if out.z > 0 and height > float(look.get("skirt",0.0)) and look.get("window_lights",true):
		for side: float in [-1.0,1.0]:
			var lamp := OmniLight3D.new()
			lamp.position = center+across*side*(width-pitch*0.54)+out*0.82
			lamp.light_color = Color("ffb065")
			lamp.omni_range = 1.68
			lamp.set_meta("day_energy",0.0)
			lamp.set_meta("night_energy",1.46)
			root.add_child(lamp)
