extends RefCounted

## Faceted 玄冰. A separate set of colours on each plane suggests light
## travelling inside the ice without sorting overlapping transparent crystals.
## Only the thin skin across the opening lets the actual rock show through.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Relief = preload("res://presentation/voxel/props/voxel_ice_relief.gd")
const PALETTE: Array[String] = ["f5ffff","77d9e7","316896","b9e9fb"]

var _shapes: Shapes
var root: Node3D
var look: Dictionary
var rng: RandomNumberGenerator
var skin := SurfaceTool.new()
var frost: Color
var jade: Color
var deep: Color
var milk: Color


func _init(s: Shapes, parent: Node3D, data: Dictionary) -> void:
	_shapes = s
	root = parent
	look = data
	rng = Shapes.spot_rng(root.position)
	var colors: Array = data.get("colors",PALETTE)
	var tones: Array[Color] = []
	for i: int in PALETTE.size():
		tones.append(s.color(String(colors[i]) if i < colors.size() else PALETTE[i]))
	frost = tones[0]
	jade = tones[1]
	deep = tones[2]
	milk = tones[3]
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)


func _finish(title: String, translucent: bool = false) -> void:
	var part := MeshInstance3D.new()
	part.name = title
	skin.index()
	part.mesh = skin.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.22
	material.set_meta("glazed",true)
	if translucent:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.material_override = material
	root.add_child(part)


func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, start: Color, end: Color) -> void:
	skin.set_normal((d-b).cross(c-a).normalized())
	skin.set_color(start.srgb_to_linear())
	skin.add_vertex(a)
	skin.add_vertex(b)
	skin.set_color(end.srgb_to_linear())
	skin.add_vertex(c)
	skin.add_vertex(c)
	skin.add_vertex(d)
	skin.set_color(start.srgb_to_linear())
	skin.add_vertex(a)


func _point(a: Vector3, b: Vector3, tip: Vector3, base: Color, shine: Color) -> void:
	skin.set_normal((tip-a).cross(b-a).normalized())
	skin.set_color(base.srgb_to_linear())
	skin.add_vertex(a)
	skin.add_vertex(b)
	skin.set_color(shine.srgb_to_linear())
	skin.add_vertex(tip)


func _ray(a: float) -> Vector3:
	return Vector3(cos(a),0,sin(a))


## Borrow the cliff's uneven rim. Shoots and hanging points follow its
## surveyed faces and never add a second outline to the map.
func fringe(cliffs: VoxelCliffs) -> void:
	if look.has("inscription"):
		Relief.frieze(_shapes, cliffs, look["inscription"])
	var empty := true
	for cell: Vector2i in cliffs.heights:
		var h := cliffs.heights[cell]
		if h < 0.6:
			continue
		var edge: Array[Vector2i] = cliffs.faces_open(cell)
		var crown := VoxelMapGeometry.point(Vector2(cell),h-0.12)
		if edge.is_empty():
			if rng.randf() < 0.18:
				_crystal(crown,_ray(rng.randf()*TAU)*0.22,rng.randf_range(0.44,1.37),0.21)
				empty = false
			continue
		var outward := Vector3(edge[0].x,0,edge[0].y)/16.0
		var along := outward.cross(Vector3.UP)
		if rng.randf() < 0.32:
			for i: int in 3:
				var at := crown+outward*0.24+along*(i-1)*0.13
				_crystal(at,outward*0.069,-rng.randf_range(0.32,0.87)*h,0.098)
			empty = false
		if rng.randf()<0.12:
			_crystal(crown,-outward*0.21,0.81,0.17)
			empty = false
	if not empty:
		_finish("IceRim")


## A broken hexagonal prism with a slant fracture, a bright bevel on its long
## edge and an off-centre point. A negative length turns it into an icicle.
func _crystal(foot: Vector3, lean: Vector3, length: float, width: float) -> void:
	var turn := rng.randf()*TAU
	var axis := lean+Vector3.UP*length
	var taper := 0.82 if length > 0 else 0.36
	var tip := foot+axis+_ray(turn)*width*taper*0.45
	var shoulder := 1.0-clampf(width/absf(length)*1.3,0.1,0.36)
	var base := PackedVector3Array()
	var rim := PackedVector3Array()
	for i: int in 6:
		var angle := turn+signf(length)*i*TAU/6
		var radial := _ray(angle)*width*rng.randf_range(0.88,1.08)
		base.append(foot+radial)
		rim.append(foot+axis*(shoulder+cos(angle)*0.073)+radial*taper)
	for i: int in 6:
		var j := (i+1)%6
		var dark := deep.lerp(jade,rng.randf_range(0.06,0.75))
		var light := milk.lerp(frost,rng.randf())
		var a := base[i].lerp(base[j],0.09)
		var b := rim[i].lerp(rim[j],0.09)
		_face(base[i],a,b,rim[i],jade,light)
		_point(a,base[j],b,dark,light)
		_point(rim[j],b,base[j],light.lerp(jade,rng.randf()*0.69),dark.lightened(0.19))
		_point(rim[i],rim[j],tip,light if i%3 != 0 else jade,frost)
		if length < 0:
			_point(base[j],base[i],foot,milk,frost)


## The tallest spine is surrounded by a fan of shoots and a broken foot.
func pillar(w: float, d: float) -> void:
	var height := float(look.get("height",3.4))
	var span := minf(w,d)
	var turn := rng.randf()*TAU
	_crystal(Vector3.ZERO,_ray(turn)*span*0.13,height,span*0.31)
	var extent := Vector3(w,0,d)
	for i: int in 5:
		var along := _ray(turn+i*TAU/5)*extent
		var tall := height*rng.randf_range(0.34,0.81)*(0.8-0.19*along.normalized().z)
		_crystal(along*0.21,along*0.17,tall,span*rng.randf_range(0.105,0.173))
	for i: int in 12:
		var along := _ray(turn+i*TAU/12)*extent
		_crystal(along*0.36,along*0.11,span*rng.randf_range(0.12,0.47),span*rng.randf_range(0.065,0.14))
	_finish("CrystalCluster")


## 西面有一冰制的阶梯盘旋而上. Each tread is a sector with a frosted
## outer lip. A fine continuous rail winds around the stepped outer edge.
func stair(w: float, d: float) -> void:
	var steps := int(look.get("count",18))
	var rise := float(look.get("rise",0.34))
	var radius := float(look.get("radius",minf(w,d)*0.5))
	var angle := TAU/13.0
	_crystal(Vector3.ZERO,Vector3.ZERO,steps*rise+radius*0.78,radius*0.27)
	for i: int in steps:
		var lift := Vector3.UP*(i+1)*rise
		var a := _ray(i*angle)*radius
		var b := _ray((i+0.5)*angle)*radius
		var c := _ray((i+1)*angle)*radius
		var glaze := milk.lerp(frost,rng.randf_range(0.32,0.93))
		var inner := lift+a*0.13
		var outer := lift+a
		var drop := Vector3.DOWN*rise
		_face(inner+drop,outer+drop,outer,inner,deep,jade)
		_tread(lift,a,b,rise,glaze)
		_tread(lift,b,c,rise,glaze)
		var rail := lift+Vector3.UP*(rise*1.35)
		var climb := Vector3.UP*rise*0.5
		_rail(rail,a,rail+climb,b)
		_rail(rail+climb,b,rail+2*climb,c)
		if i%2 == 0 or i == steps-1:
			_crystal(lift+b*0.95,Vector3.ZERO,rise*2.6,radius*0.063)
	_finish("SpiralIce")


func _tread(at: Vector3, a: Vector3, b: Vector3, rise: float, glaze: Color) -> void:
	var lip := at+Vector3.DOWN*rise*0.14
	var bottom := at+Vector3.DOWN*rise
	_face(at+b*0.13,at+a*0.13,at+a*0.95,at+b*0.95,jade,glaze)
	_face(lip+a,lip+b,at+b*0.95,at+a*0.95,milk,frost)
	_face(bottom+a,bottom+b,lip+b,lip+a,deep,milk)


func _rail(lo: Vector3, a: Vector3, hi: Vector3, b: Vector3) -> void:
	var rise := Vector3.UP*a.length()*0.074
	var x := lo+a*0.99
	var y := hi+b*0.99
	_face(x,y,y+rise,x+rise,jade,frost)
	_face(x+rise,y+rise,hi+b*0.912+rise,lo+a*0.912+rise,frost,milk)
	_face(hi+b*0.912,lo+a*0.912,lo+a*0.912+rise,hi+b*0.912+rise,deep,milk)


## The refrozen membrane is clear in the middle, rimmed with white where
## it touches rock. The teeth have their own solid, shadow-casting surface.
func curtain(w: float, d: float) -> void:
	var height := float(look.get("height",2.8))
	var n := maxi(5,ceili(w/0.28))
	var pitch := w/n
	var rim := PackedVector3Array()
	for i: int in n+1:
		var x := i*pitch-w*0.5
		var arch := 1.0-0.21*pow(2.0*x/w,2)
		rim.append(Vector3(x,height*arch+rng.randf_range(-0.06,0.04),0))
	for i: int in n:
		var a := rim[i]
		var b := rim[i+1]
		var split := Vector3.UP*height*0.38
		var p := Vector3(a.x,0,0)
		var q := Vector3(b.x,0,0)
		var tone := deep.lerp(jade,rng.randf_range(0.23,0.61))
		_face(a,b,q+split,p+split,Color(milk,0.81),Color(tone,0.51))
		_face(p+split,q+split,q,p,Color(tone,0.51),Color(jade,0.8))
	_finish("FrozenFilm",true)
	skin = SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var front := Vector3.BACK*d*0.21
	for i: int in n:
		var a := rim[i]+front
		var b := rim[i+1]+front
		var hem := Vector3.DOWN*height*0.051
		_face(a,b,b+hem,a+hem,frost,jade)
		_face(a-front*2,b-front*2,b,a,milk,frost)
		var tooth := a.lerp(b,0.5)+hem*0.4
		var size := rng.randf_range(0.07,0.42)
		_crystal(tooth,Vector3.ZERO,-height*size,pitch*0.49)
		if i%3 == 0:
			_crystal(a+hem,Vector3.ZERO,-height*size*0.53,pitch*0.22)
	for side: float in [-1.0,1.0]:
		var start := Vector3(side*w*0.48,0,0.035)
		_crystal(start,Vector3.LEFT*side*pitch,height*0.67,pitch*0.7)
		_vein(start,Vector3(-side*w*0.32,height*rng.randf_range(0.47,0.73),0))
		_vein(start+Vector3.UP*height*0.76,Vector3(-side*w*0.23,-height*0.48,0))
	_finish("IceFringe")


## Tiny branching stress lines, tapered down to nothing at their tips.
func _vein(start: Vector3, span: Vector3) -> void:
	var side := Vector3(-span.y,span.x,0).normalized()
	var p := start
	for i: int in 5:
		var q := start+span*((i+1)/5.0)+side*rng.randf_range(-0.11,0.11)
		var width := side*(5-i)*0.003
		_face(p-width,p+width,q+width*0.64,q-width*0.64,frost,milk)
		if i%2 == 1:
			var a := p+width
			var b := q+width*0.64
			_point(a.lerp(b,0.35),a.lerp(b,0.26),q+side*0.23,milk,frost)
		p = q


## Trace just the open edges of the water cells. Each pair of neighbouring
## edges shares its tips, even where sheets from two banks meet in a corner.
func floes(levels: Dictionary[Vector2i, float]) -> void:
	if levels.is_empty():
		return
	var ends: Dictionary[Vector2i, PackedVector3Array] = {}
	for cell: Vector2i in levels:
		for out: Vector2i in VoxelWater.NEIGHBOURS:
			if levels.has(cell+out):
				continue
			var along := Vector2i(-out.y,out.x)
			var a := cell+(out-along)/2
			var b := cell+(out+along)/2
			for vertex: Vector2i in [a,b]:
				if not ends.has(vertex):
					ends[vertex] = _shelf(vertex,levels,levels[cell])
			var p := ends[a]
			var q := ends[b]
			var blue := deep.lerp(jade,rng.randf_range(0.29,0.74))
			var white := milk.lerp(frost,rng.randf())
			_face(p[0],q[0],q[1],p[1],blue,white)
			_face(p[1],q[1],q[2],p[2],frost,milk)
			_face(p[2],q[2],q[3],p[3],jade,deep)
			if rng.randf() < 0.14:
				var inward := (p[2]+q[2]-p[0]-q[0]).normalized()
				var at := (p[2]+q[2])*0.5+inward*rng.randf_range(0.24,0.53)
				at.y = levels[cell]+rng.randf_range(0.038,0.069)
				_floe(at,rng.randf_range(0.09,0.22))
				_floe(at+Vector3(along.x,0,along.y)*0.019,0.065)
	_finish("BrokenIce")


## The mass of water in a six-cell neighbourhood points toward open
## water. Less of it in the corners lets the shelf reach farther across.
func _shelf(corner: Vector2i, levels: Dictionary[Vector2i, float], water: float) -> PackedVector3Array:
	var direction := Vector3.ZERO
	var count := 0
	for x: int in range(-5,6,2):
		for y: int in range(-5,6,2):
			if levels.has(corner+Vector2i(x,y)*8):
				direction += Vector3(x,0,y)
				count += 1
	direction = direction.normalized()
	var reach := clampf(1.60-0.08*count,0.09,0.89)+rng.randf_range(0.0,0.31)
	var foot := Vector3(corner.x/32.0,0,corner.y/32.0)
	var outer := foot-direction*rng.randf_range(0.04,0.32)+Vector3.UP*0.009
	var edge := foot+direction*reach
	var lip := edge-direction*0.054+Vector3.UP*rng.randf_range(0.018,0.09)
	return PackedVector3Array([outer,lip,edge,edge+Vector3.UP*(water-0.06)])


## Thin plates that broke off the lip, their underside lost in the water.
func _floe(at: Vector3, radius: float) -> void:
	var turn := rng.randf()*TAU
	var rim := PackedVector3Array()
	for i: int in 6:
		rim.append(at+_ray(turn+i*TAU/6)*radius*rng.randf_range(0.54,1.06))
	for i: int in 6:
		var a := rim[i]
		var b := rim[(i+1)%6]
		_point(a,b,at,milk.lerp(frost,rng.randf()),jade)
		_face(a+Vector3.DOWN*0.11,b+Vector3.DOWN*0.11,b,a,deep,frost)
