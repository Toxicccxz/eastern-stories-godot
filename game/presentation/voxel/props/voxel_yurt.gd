extends RefCounted

## A willow frame dressed with felt. The wall, roof, belts and flap share
## a single vertex-coloured mesh and the same cutaway as the door timbers.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
# The eight gores start half a gore off the south-facing door.
const CUTS := [0.0,0.047,0.25,0.50,0.75,0.953]
const PANELS := 8
const SIENNA := Color("8a4c30")
const THREAD := Color("f3c467")
enum Cloth { PLAIN, WALL, BELT }
var skin := SurfaceTool.new()
var edge := PackedVector3Array()
var radius: float
var spring: float
var dye: Color
var mend: Color
var phase: float


func build(s: Shapes, root: Node3D, air: VoxelAmbience, r: float, data: Dictionary) -> void:
	radius = r
	var felt := Color(String(data.get("felt","e0dac8")))
	dye = Color(String(data.get("band","8a3a2a")))
	mend = Color(String(data["patch"])) if data.has("patch") else Color.TRANSPARENT
	phase = Shapes.spot_rng(root.position).randf()*TAU
	spring = float(data.get("height",2.3))*0.76
	var rise: float = r*0.61
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Dust at the hem, two cinches and the raised woven trim below the eave.
	_ring(0.89,0.0,felt)
	_ring(0.91,spring*0.10,SIENNA.darkened(0.32))
	_ring(0.90,spring*0.14,dye)
	_ring(0.92,spring*0.29,felt.lerp(SIENNA,0.33),Cloth.WALL)
	_ring(0.898,spring*0.37,felt.darkened(0.15))
	_ring(0.898,spring*0.41,dye.darkened(0.21))
	_ring(0.918,spring*0.59,felt,Cloth.WALL)
	_ring(0.90,spring*0.77,felt.darkened(0.10),Cloth.WALL)
	_ring(0.90,spring*0.80,dye.darkened(0.32))
	_ring(0.91,spring*0.87,dye,Cloth.BELT)
	_ring(0.91,spring*0.90,dye.darkened(0.28))
	_ring(0.93,spring*0.97,felt.darkened(0.23))
	_ring(0.94,spring,dye.darkened(0.17))
	_roof(felt,rise)
	_crown(s,root,air,spring+rise)
	_ties(s,root)
	_flap(s,root,Color(String(data.get("door","c8b890"))),String(data.get("pattern","")))
	var cloth := MeshInstance3D.new()
	cloth.name = "YurtFelt"
	skin.index()
	cloth.mesh = skin.commit()
	var fabric := StandardMaterial3D.new()
	fabric.vertex_color_use_as_albedo = true
	fabric.roughness = 0.96
	cloth.material_override = fabric
	root.add_child(cloth)


## Each course starts at the exact edge of the preceding one. Wind-worn
## bulges and the weight of the roof warp the silhouette between ropes.
func _ring(reach: float, y: float, tint: Color, style: Cloth = Cloth.PLAIN) -> void:
	var rim := PackedVector3Array()
	for panel: int in PANELS:
		for cut: float in CUTS:
			var angle: float = (panel+cut-0.5)*TAU/PANELS
			var wrinkle: float = sin(PI*cut)
			var span: float = radius*reach*(1.0+0.011*wrinkle+0.004*sin(5.0*angle+phase))
			var sag: float = minf(y,0.02)*reach*(0.7*wrinkle+sin(3.0*angle+phase))
			rim.append(Vector3(sin(angle)*span,y-sag,cos(angle)*span))
	if not edge.is_empty():
		for i: int in rim.size():
			var next: int = (i+1)%rim.size()
			var section: int = i%CUTS.size()
			var color: Color = tint.darkened(0.045+0.042*sin(i*0.82+phase+y*1.4))
			if style == Cloth.WALL:
				var wear: float = 0.065+0.055*sin(phase+i*4.73+y*7.4)
				color = color.lerp(SIENNA,wear*(1.8 if mend.a>0.0 else 1.0))
				if section==0:
					color = color.darkened(0.12)
			elif style == Cloth.BELT:
				color = THREAD if section==1 or section==4 else dye
			_panel(edge[i],rim[i],rim[next],edge[next],color)
	edge = rim


## Felt wrapped over the rafters in ten low steps. The three innermost
## cells of the radius are left open for the smoking crown and its bars.
func _roof(felt: Color, rise: float) -> void:
	const HALF := 14
	var pitch := radius/HALF
	var heights: Dictionary[Vector2i,float] = {}
	var colours: Dictionary[Vector2i,Color] = {}
	var patched := 1 if phase<PI else 0
	for z: int in range(-HALF,HALF):
		for x: int in range(-HALF,HALF):
			var p := Vector2(x+0.5,z+0.5)
			var r := p.length()
			if r>HALF or r<3.0:
				continue
			var gore := atan2(p.x,p.y)*PANELS/TAU+0.5
			var panel := floori(gore)
			# Distance to the nearest horsehair binding, in cells. The
			# binding sits proud of the felt and casts its own shadow.
			var seam := minf(gore-panel,1.0-(gore-panel))*r*TAU/PANELS
			var t := (HALF+0.5-r)/(HALF-3.5)
			var level := clampi(roundi(10.0*pow(t,0.8)),1,9)
			var h := spring+rise*level*0.1
			var tone := felt.darkened(0.044+0.032*sin(panel*2.6+phase)+0.016*sin(r*2.8+phase))
			if r<4.0:
				h = spring+rise
				tone = dye.lerp(SIENNA,0.36)
			elif seam<0.55:
				h += 0.025
				tone = dye.lerp(SIENNA,0.36).lerp(felt,0.18)
			elif mend.a>0.0 and panel==patched and r>=7.0 and r<11.0:
				h += 0.016
				tone = mend.lightened(0.24) if (r<8.0 or r>=10.0) and (x+z)%2==0 else mend
			elif r<5.6:
				tone = tone.lerp(SIENNA,0.23)
			elif r>13.0:
				tone = tone.darkened(0.14)
			heights[Vector2i(x,z)] = h
			colours[Vector2i(x,z)] = tone
	# Emit only exposed faces. Adjacent columns share their edge exactly,
	# including the dark inside lip of the smoke hole.
	const SIDES := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
	for cell: Vector2i in heights:
		var h := heights[cell]
		var a := Vector3(cell.x*pitch,h,cell.y*pitch)
		var c := Vector3((cell.x+1)*pitch,h,(cell.y+1)*pitch)
		var corners: Array[Vector3] = [a,Vector3(c.x,h,a.z),c,Vector3(a.x,h,c.z)]
		var colour := colours[cell]
		_panel(a,corners[1],c,corners[3],colour)
		for i: int in 4:
			var adjacent: Vector2i = cell+SIDES[i]
			var bottom: float = heights.get(adjacent,spring-0.04)
			if bottom>=h:
				continue
			var left := corners[(i+1)%4]
			var right := corners[i]
			var edge_colour := colour.darkened(0.10)
			if not heights.has(adjacent):
				edge_colour = Color("40221c") if h>spring+rise*0.5 else dye.darkened(0.16)
			_panel(left,right,Vector3(right.x,bottom,right.z),Vector3(left.x,bottom,left.z),edge_colour)


func _panel(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	skin.set_normal((c-a).cross(b-a).normalized())
	skin.set_color(color.srgb_to_linear())
	for corner: Vector3 in [a,b,c,a,c,d]:
		skin.add_vertex(corner)


## The two cut ends of the binding tuck into little knots above the waist.
func _ties(s: Shapes, root: Node3D) -> void:
	for side: float in [-1.0,1.0]:
		var angle: float = side*1.10+0.13*sin(phase)
		var out := Vector3(sin(angle),0,cos(angle))
		var knot: Vector3 = out*radius*0.92+Vector3.UP*spring*0.82
		var length: float = 0.26+0.075*sin(phase+angle)
		var tie: Vector3 = knot+out*0.043
		var tilt := Vector3(0,angle,side*0.085)
		s.tilted_box(root,knot,Vector3(0.15,0.11,0.09),dye.darkened(0.2).to_html(false),tilt)
		s.tilted_box(root,tie+Vector3.DOWN*length*0.5,Vector3(0.08,length,0.044),dye.to_html(false),tilt)
		s.tilted_box(root,tie+Vector3.DOWN*length,Vector3(0.095,0.056,0.046),"e7b968",tilt)


func _crown(s: Shapes, root: Node3D, air: VoxelAmbience, top: float) -> void:
	var span: float = radius*0.45
	s.box(root,Vector3(0,top-0.135,0),Vector3(span,0.04,span),"392320")
	s.window(root,Vector3(0,top-0.10,0),Vector3(span*0.62,0.016,span*0.62))
	for side: int in [-1,1]:
		s.box(root,Vector3(side*span*0.18,top-0.005,0),Vector3(0.044,0.038,span),"67362a")
	s.box(root,Vector3(0,top+0.008,0),Vector3(span,0.042,0.052),"894632")
	if air != null:
		# Keep translucent smoke outside the tent's opaque reveal material.
		var vent: Vector3 = root.global_transform*Vector3(0,top+0.06,0)
		air.smoke(air,air.to_local(vent),"cfbea6",3+int(phase*0.6),0.20+0.032*sin(phase))


## The stitches follow the folds. A corner turns up to let a sliver of
## lamplight out from behind the flap.
func _flap(s: Shapes, root: Node3D, wool: Color, pattern: String) -> void:
	var width: float = radius*0.74
	var high: float = minf(spring*0.85,1.73)
	var z: float = radius*0.937
	s.box(root,Vector3(0,high+0.06,z),Vector3(width+0.27,0.125,0.13),"7a4630")
	s.box(root,Vector3(0,high*0.5,z-0.026),Vector3(width,high,0.062),"492a20")
	s.window(root,Vector3(0,high*0.51,z+0.009),Vector3(width*0.98,high*0.98,0.012))
	for side: int in [-1,1]:
		var x: float = side*(width*0.5+0.036)
		s.box(root,Vector3(x,high*0.5,z-0.03),Vector3(0.085,high,0.145),"693723")
		s.box(root,Vector3(x,high*0.87,z+0.053),Vector3(0.09,0.23,0.055),dye.to_html(false))
		s.box(root,Vector3(x,high*0.94,z+0.058),Vector3(0.095,0.054,0.062),"deb262")
	var stitches: Array[String] = []
	if pattern=="cloud":
		stitches = ["...###...","..##.##..",".##...##.","##.###.##","#..#.#..#","####.####","...#.#...","..##.##.."]
	elif pattern=="deer":
		stitches = [".#..#.#..",".##..##..","...###.#.",".....####","##...##..",".#####...","..####...","..#..#...",".##.##..."]
	var previous := PackedVector3Array()
	for row: int in 17:
		var hem := PackedVector3Array()
		var t: float = row/16.0
		for col: int in 14:
			var u: float = col/13.0
			var fold: float = sin(phase+u*19.0+t*0.75)
			var lift: float = t*t*t*pow(u if phase<PI else 1.0-u,3.0)
			hem.append(Vector3((u-0.5)*width*(0.96-0.37*lift),high*(1.0-t+0.26*lift),z+0.045+0.018*fold+0.018*lift))
		if row>0:
			for i: int in 13:
				var color: Color = wool
				if i==0 or i==12 or row==1 or row==15:
					color = dye
				elif i==1 or i==11 or row==2 or row==14:
					color = THREAD
				elif row>=4 and row<4+stitches.size() and stitches[row-4][i-2]=="#":
					color = dye
				elif mend.a>0.0 and row>=8 and row<=12 and i>=3 and i<=7:
					var seam: bool = row==8 or row==12 or i==3 or i==7
					color = mend.lightened(0.30) if seam and (row+i)%2==0 else mend.darkened(0.36)
				_panel(previous[i],previous[i+1],hem[i+1],hem[i],color)
		previous = hem
