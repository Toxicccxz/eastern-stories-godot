class_name VoxelCliffs
extends RefCounted

## Blocking rock (`cliff`, `chasm`) raised into stepped masses beside the open ground.
## Heights grow with the distance from walkable cells and are presentation only: the
## authored TileMap still decides every collision. Rock far from any open ground is
## trimmed to the finite landmass's skirt, so a mountain road reads as a ridge.
const TILE: int = 16
const CHUNK: int = 256
const NEIGHBOURS: Array[Vector2i] = [Vector2i(16,0),Vector2i(-16,0),Vector2i(0,16),Vector2i(0,-16)]
var kinds: Array = ["cliff","chasm"]
var heights: Dictionary[Vector2i, float] = {}
var distances: Dictionary[Vector2i, float] = {}
var config: Dictionary = {}
var noise := FastNoiseLite.new()
var root: Node3D
var face_count: int = 0
var _kinds_by_cell: Dictionary[Vector2i, String] = {}
## Kinds that drop into a pit instead of rising (layout cliffs `sink`: {"kinds", "depth",
## "rough", "floor", "strata"}): a gorge under a bridge, the drop below a ledge. Their
## heights are negative; the walls go down from the ground at their rim.
var sink: Dictionary = {}
## Erode only the strata below the lip, tapering back to the surveyed
## line at the water. All adjacent faces sample the same corner.
var _erosion: float = 0.0
## How deep the landmass's own sides go (its skirt already shows a pit's end down to there).
var base_depth: float = 0.0
var _present: Dictionary[Vector2i, bool] = {}
## Shared corners, including across chunk boundaries. A smooth wall or a
## sunken edge locks its corners so the two kinds of rock meet without gaps.
var _corners: Dictionary[Vector2, float] = {}

func _init(settings: Dictionary = {}) -> void:
	config = settings
	kinds = settings.get("kinds",["cliff","chasm"])
	sink = settings.get("sink",{})
	_erosion = clampf(float(sink.get("erosion", 0.0)), 0.0, 1.0)
	noise.seed = int(settings.get("seed",5281))
	noise.frequency = 0.02
	noise.fractal_octaves = 2

## Distances from the open ground (pixels), then the far rock (and any `trim` kinds)
## becomes `boundary`, before the landmass is shaped around what is left.
func prepare(cells: Dictionary[Vector2i, String], blocking: Array) -> void:
	distances.clear()
	var frontier: Array[Vector2i] = []
	for cell: Vector2i in cells:
		if not cells[cell] in blocking and cells[cell] != "boundary":
			distances[cell] = 0.0
			frontier.append(cell)
	# Two-pass chamfer over a breadth-first order: close enough to Euclidean for heights.
	var steps: Array[Vector2i] = [Vector2i(16,0),Vector2i(-16,0),Vector2i(0,16),Vector2i(0,-16),Vector2i(16,16),Vector2i(-16,16),Vector2i(16,-16),Vector2i(-16,-16)]
	var head: int = 0
	while head < frontier.size():
		var at: Vector2i = frontier[head]
		var from: float = distances[at]
		head += 1
		for step: Vector2i in steps:
			var next: Vector2i = at+step
			if not cells.has(next):
				continue
			var d: float = from+(22.6 if step.x != 0 and step.y != 0 else 16.0)
			if d < distances.get(next,INF):
				distances[next] = d
				frontier.append(next)
	var keep: float = float(config.get("keep",INF))
	var trimmed: Array = config.get("trim",kinds)
	for cell: Vector2i in cells.keys():
		if cells[cell] in trimmed and distances.get(cell,INF) > keep:
			cells[cell] = "boundary"

## Heights for the rock left on the landmass, stepped into whole voxel courses.
func shape(cells: Dictionary[Vector2i, String]) -> void:
	heights.clear()
	var low: float = float(config.get("low",0.8))
	var high: float = float(config.get("high",4.0))
	var rise: float = float(config.get("rise",160.0))
	var step: float = float(config.get("step",0.5))
	var rough: float = float(config.get("rough",0.6))
	var lifts: Array = config.get("lifts",[])
	var blend := float(config.get("grade_blend",0.0))
	var south_rise: float = float(config.get("south_rise",1.0))
	var sinking: Array = sink.get("kinds",[])
	var drop: float = float(sink.get("depth",8.0))
	_present.clear()
	for cell: Vector2i in cells:
		_present[cell] = true
		if cells[cell] in sinking:
			var below: float = drop+noise.get_noise_2d(cell.x*1.3,cell.y*1.3)*float(sink.get("rough",0.0))
			heights[cell] = -maxf(step,snappedf(below,step))
			continue
		if not cells[cell] in kinds:
			continue
		var near: float = distances.get(cell,rise)
		# Rock south of the open ground stands between it and the camera (both views look from
		# the south): it rises over a longer way (`south_rise`), so the way stays in view.
		if south_rise != 1.0 and distances.get(cell-Vector2i(0,16),INF) < distances.get(cell+Vector2i(0,16),INF):
			near /= south_rise
		var t: float = smoothstep(0.0,rise,near)
		var h := lerpf(low,high,t)
		if blend>0.0:
			h = _grade(Vector2(cell),t,low,high,blend)
		h += noise.get_noise_2d(cell.x,cell.y)*rough
		for lift: Dictionary in lifts:
			var r: Array = lift["rect"]
			if Rect2(r[0],r[1],r[2]-r[0],r[3]-r[1]).has_point(Vector2(cell)):
				h += float(lift.get("by",1.0))
		heights[cell] = maxf(step,snappedf(h,step))

## Neighbouring bands can lower a ridge into pasture. Mix their profiles
## across the boundary before snapping, so there is no wall at the seam.
func _grade(at: Vector2, t: float, low: float, high: float, blend: float) -> float:
	var total := 0.0
	var weight := 0.0
	for area: Dictionary in config.get("areas",[]):
		var r: Array = area["rect"]
		var gap := maxf(maxf(r[0]-at.x,at.x-r[2]),maxf(r[1]-at.y,at.y-r[3]))
		if gap>=blend:
			continue
		var share := 1.0-smoothstep(-blend,blend,gap)
		total += share*lerpf(area.get("low",low),area.get("high",high),t)
		weight += share
	return (total+maxf(0.0,1.0-weight)*lerpf(low,high,t))/maxf(1.0,weight)


func height(cell: Vector2i) -> float:
	return heights.get(cell,0.0)

## The lowest top under a footprint (pixels): 0 when any of it lies on open ground. With
## `highest`, the top it juts out from (a lip of rock over a cave floor).
func footing(area: Rect2, highest: bool = false) -> float:
	var result: float = -INF if highest else INF
	for y: int in range(floori(area.position.y/TILE),ceili(area.end.y/TILE)):
		for x: int in range(floori(area.position.x/TILE),ceili(area.end.x/TILE)):
			var h: float = heights.get(Vector2i(x*TILE+8,y*TILE+8),0.0)
			result = maxf(result,h) if highest else minf(result,h)
	return 0.0 if is_inf(result) else result

## One merged mesh per chunk: tops and only the faces that show above a lower neighbour.
## `breathe` (the geometry's frame slicer) is awaited after each chunk, so a big map's rock (番坊's
## sea far down at the cliff's foot) does not freeze a frame.
func build(parent: Node3D, breathe: Callable = Callable()) -> void:
	root = Node3D.new()
	root.name = "Cliffs"
	parent.add_child(root)
	var dark: String = String(config.get("dark","2a2420"))
	var band: float = float(config.get("band",0.5))
	var by_chunk: Dictionary[Vector2i, Array] = {}
	var bedded: bool = float(config.get("bedding",0.0)) > 0.0
	_corners.clear()
	for cell: Vector2i in heights:
		if bedded:
			var wear: float = clampf(float(_look(cell).get("bedding",0.0)),0.0,1.0) if heights[cell] > 0.0 else 0.0
			for corner: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
				var p := (Vector2(cell)-Vector2.ONE*8.0)/32.0+corner*0.5
				_corners[p] = minf(wear,_corners.get(p,1.0))
		var chunk := Vector2i(floori(float(cell.x)/CHUNK),floori(float(cell.y)/CHUNK))
		if not by_chunk.has(chunk):
			by_chunk[chunk] = []
		by_chunk[chunk].append(cell)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	# `roughness` (玄冰: lakebottom1.c): below 1.0 the walls shine.
	material.roughness = float(config.get("roughness",1.0))
	if config.get("fluted",false):
		material.set_meta("glazed",true)
	face_count = 0
	for chunk: Vector2i in by_chunk:
		var before := face_count
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for cell: Vector2i in by_chunk[chunk]:
			var look: Dictionary = _look(cell)
			var strata: Array = look.get("strata",["7d6e58","8c7b60","9a876a","a48f6d","8f7d63"])
			var tops: Array = look.get("tops",["8b8a5c","978f62","a0956a"])
			var grooves: float = float(look.get("grooves",0.0))
			# `moss`: {"colors", "amount" 0..1, "hang" units}: moss in patches over the faces,
			# thickest under the top it hangs from (a cliff 覆满青苔); none where an area sets 0.
			var moss: Dictionary = look.get("moss",{})
			var moss_colors: Array = moss.get("colors",[])
			var moss_amount: float = float(moss.get("amount",0.0))
			var moss_hang: float = maxf(0.25,float(moss.get("hang",1.5)))
			var h: float = heights[cell]
			var x0: float = (cell.x-8)/32.0
			var z0: float = (cell.y-8)/32.0
			var x1: float = x0+0.5
			var z1: float = z0+0.5
			var shade: float = noise.get_noise_2d(cell.x*3.0,cell.y*3.0)
			var top: Color = Color(String(tops[clampi(roundi((shade+0.5)*(tops.size()-1)),0,tops.size()-1)]))
			if h < 0.0:
				_pit(surface,cell,h,shade,Vector4(x0,z0,x1,z1))
				continue
			var weathered: bool = bedded and float(look.get("bedding",0.0)) > 0.0
			if weathered:
				var cap := Color(String(strata[posmod(roundi(h/band)-1,strata.size())]))
				top = top.lerp(cap,0.38)
				_shelf(surface,_edge(Vector3(x0,h,z0)),_edge(Vector3(x1,h,z0)),
					_edge(Vector3(x1,h,z1)),_edge(Vector3(x0,h,z1)),top,shade)
			else:
				_quad(surface,Vector3(x0,h,z0),Vector3(x1,h,z0),Vector3(x1,h,z1),Vector3(x0,h,z1),Vector3.UP,top)
			for shift: Vector2i in NEIGHBOURS:
				var below: float = heights.get(cell+shift,0.0)
				if below >= h:
					continue
				var normal := Vector3(shift.x/16.0,0,shift.y/16.0)
				var a: Vector3
				var b: Vector3
				if shift.x > 0:
					a = Vector3(x1,0,z1)
					b = Vector3(x1,0,z0)
				elif shift.x < 0:
					a = Vector3(x0,0,z0)
					b = Vector3(x0,0,z1)
				elif shift.y > 0:
					a = Vector3(x0,0,z1)
					b = Vector3(x1,0,z1)
				else:
					a = Vector3(x1,0,z0)
					b = Vector3(x0,0,z0)
				var gouge: bool = grooves > 0.0 and absi(cell.x*7+cell.y*13+shift.x*3+shift.y)%97 < int(grooves*97)
				# Even a single course has to meet its taller neighbour on the same edge.
				var fluted: bool = weathered and look.get("fluted",false) and below >= 0.0
				var y: float = below
				while y < h-0.001:
					var next: float = minf(h,floorf(y/band+1.001)*band)
					var course: int = floori(y/band+0.001)
					var layer: int = course if weathered else course+roundi(shade*2.0)
					var tint: Color = Color(String(strata[posmod(layer,strata.size())]))
					if cells_kind(cell) == "chasm":
						tint = Color(dark)
					elif gouge:
						tint = tint.darkened(0.32)
					if moss_amount > 0.0 and not moss_colors.is_empty() and cells_kind(cell) != "chasm":
						var patch: float = noise.get_noise_3d(cell.x*2.3+shift.x,next*37.0,cell.y*2.3+shift.y)*0.5+0.5
						var under_top: float = 1.0-clampf((h-next)/moss_hang,0.0,1.0)
						if patch+under_top*0.45 > 1.15-moss_amount:
							tint = tint.lerp(Color(String(moss_colors[posmod(course+cell.x/16+cell.y/16,moss_colors.size())])),0.82)
					if fluted:
						_flute(surface,a,b,y,next,below,h,tint,top,gouge)
					elif weathered:
						var ledge: bool = y == below and below >= 0.0 and _present.has(cell+shift)
						_bed(surface,a,b,y,next,course,tint,top,ledge)
					else:
						_quad(surface,a+Vector3.UP*next,b+Vector3.UP*next,b+Vector3.UP*y,a+Vector3.UP*y,normal,tint)
					y = next
		if face_count > before:
			var instance := MeshInstance3D.new()
			instance.mesh = surface.commit()
			instance.material_override = material
			root.add_child(instance)
		if breathe.is_valid():
			await breathe.call()
	_corners.clear()


## Wind flutes the vertical joints. Leave the exact footprint and all of
## the shelf heights alone so a prop perched on a ledge keeps its footing.
func _edge(p: Vector3) -> Vector3:
	if p.y < 0.0 and _erosion > 0.0:
		var above: float = p.y + float(sink["depth"]) - float(sink.get("bed_level", 0.25))
		var cut := _erosion * smoothstep(0.0, 1.3, -p.y) * smoothstep(0.3, 1.2, above)
		var seam := noise.get_noise_2d((p.x + p.z) * 5.8, p.y * 34.0)
		var rift := noise.get_noise_2d((p.x - p.z) * 9.0, p.y * 7.0)
		return p + Vector3(seam + rift, 0.0, rift - seam) * 0.64 * cut
	var wear: float = _corners[Vector2(p.x,p.z)]
	var shift := Vector3(noise.get_noise_3d(p.x*51.0,p.y*12.0,p.z*48.0),0,
		noise.get_noise_3d(p.z*56.0,p.y*16.0+103.0,p.x*45.0))
	return p+shift*wear*clampf(p.y*0.5,0.0,0.19)


## Hairline splits and flakes of the paler crust. Split the shelf itself
## so the weathering cannot flicker over another face at the same height.
func _shelf(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, top: Color, shade: float) -> void:
	var grain: float = noise.get_noise_2d(a.x*72.0,a.z*81.0)
	if absf(grain) < 0.16:
		_quad(s,a,b,c,d,Vector3.UP,top)
		return
	if grain < 0.0:
		var start := a
		a = b
		b = c
		c = d
		d = start
	var left := a.lerp(b,clampf(0.43+shade*0.64,0.08,0.74))
	var right := d.lerp(c,clampf(0.52-grain*0.51,0.12,0.81))
	var pale: bool = shade > 0.05
	var u := left.lerp(b,0.20 if pale else 0.095)
	var v := right.lerp(c,0.042 if pale else 0.020)
	_quad(s,a,left,right,d,Vector3.UP,top.darkened(absf(grain)*0.29))
	_quad(s,left,u,v,right,Vector3.UP,top.lightened(0.24) if pale else top.darkened(0.31))
	_quad(s,u,b,c,v,Vector3.UP,top)


## Erosion cuts into softer beds but leaves a narrow lip of harder stone.
## Sample each end separately, so a dipped seam continues around a corner.
func _seam(p: Vector3, bottom: float, span: float, course: int) -> Vector3:
	var ripple: float = noise.get_noise_2d(p.x*11.0+course*23.0,p.z*14.0)
	var level: float = 0.43+0.19*sin(p.x*0.53+p.z*0.78+course)+ripple*0.31
	var site := _edge(p+Vector3.UP*(bottom+clampf(level,0.14,0.77)*span))
	var radius: float = _corners[Vector2(p.x,p.z)]*minf(0.088,span*0.18)
	return site+Vector3(sin(p.z*4.2+bottom),0,cos(p.x*2.8-bottom))*radius


func _bed(s: SurfaceTool, a: Vector3, b: Vector3, low: float, high: float, course: int, tint: Color, cap: Color, ledge: bool) -> void:
	var span: float = high-low
	var a0 := _edge(a+Vector3.UP*low)
	var b0 := _edge(b+Vector3.UP*low)
	var a1 := _edge(a+Vector3.UP*high)
	var b1 := _edge(b+Vector3.UP*high)
	var u := _seam(a,low,span,course)
	var v := _seam(b,low,span,course)
	var m := (a+b)*0.5
	var grain: float = noise.get_noise_3d(m.x*45.0,high*46.0,m.z*45.0)
	var vein: float = noise.get_noise_2d(m.x*13.0+course*61.0,m.z*11.0)
	# Dark mineral trails run down several beds, crossing the pale veins.
	var stain: float = noise.get_noise_2d((m.x+m.z)*29.0,high*5.0)
	var rock := tint.lerp(cap,0.16).darkened(0.045-grain*0.19+smoothstep(0.11,0.40,stain)*0.24)
	var lip := rock.lightened(0.05+0.58*vein) if vein > 0.0 else rock.darkened(0.09-0.42*vein)
	var t := u.lerp(a1,0.19)
	var w := v.lerp(b1,0.19)
	_facet(s,u,v,b0,a0,rock.darkened(0.076))
	_facet(s,t,w,v,u,lip)
	_facet(s,a1,b1,w,t,rock.lerp(cap,0.17))
	# Thin, tilted chips gather at the foot and in pockets on the upper ledges.
	if ledge and (low == 0.0 and grain > -0.13 or grain > 0.27):
		var across := (b-a).normalized()
		var out := across.cross(Vector3.UP)
		var size: float = (0.15+0.1*grain)*(1.0 if low == 0.0 else 0.76)
		var centre := (a0+b0)*0.5+across*grain*0.17+out*size*0.65
		_chip(s,centre,across*size,out*size,rock)
		if low == 0.0 and vein > -0.08:
			_chip(s,centre+out*0.18+across*0.15,across*0.084,out*0.092,cap)


## A runnel crosses the beds. Erode the middle of the face while keeping
## both corner lines and the first and last edges shared with the shelves.
func _flute(s: SurfaceTool, a: Vector3, b: Vector3, low: float, high: float, start: float, end: float, tint: Color, cap: Color, hollow: bool) -> void:
	var lip := (b-a).normalized().cross(Vector3.UP)
	var grain := noise.get_noise_2d((a.x+a.z)*86.0,(b.x-b.z)*39.0)
	var streak := noise.get_noise_2d(a.x*51.0,a.z*47.0)
	var rows: Array[Vector3] = []
	for y: float in [high,low]:
		var left := _edge(a+Vector3.UP*y)
		var right := _edge(b+Vector3.UP*y)
		var inset := smoothstep(0.0,0.46,minf(y-start,end-y))
		var curl := sin(2.5*y+grain*18.0)
		var centre := 0.48+0.18*curl+grain*0.12
		var depth := (-0.175 if hollow else 0.12+streak*0.13)*inset
		rows.append(left)
		rows.append(left.lerp(right,centre*0.62)+lip*depth*0.35)
		rows.append(left.lerp(right,centre)+lip*depth)
		rows.append(left.lerp(right,0.23+centre*0.77)+lip*depth*0.78)
		rows.append(right)
	var rock := tint.lerp(cap,0.32).darkened(0.05-grain*0.36)
	var fleck := noise.get_noise_2d((a.x+a.z)*49.0,high*23.0)
	var pale := rock.lightened(0.08+smoothstep(0.05,0.34,streak+fleck*0.4)*0.23)
	var tones: Array[Color] = [rock, rock.darkened(0.42) if hollow else pale,
		rock.darkened(0.65 if hollow else 0.13),rock.lerp(pale,0.4)]
	for i: int in 4:
		_facet(s,rows[i],rows[i+1],rows[i+6],rows[i+5],tones[i])

func _chip(s: SurfaceTool, at: Vector3, x: Vector3, z: Vector3, tint: Color) -> void:
	var crown := at+Vector3.UP*x.length()*0.81
	var a := crown-x-z*0.35
	var b := crown+x*0.82-z*0.43
	var c := crown+x*0.57+z*0.72-Vector3.UP*x.length()*0.38
	var d := crown-x*0.76+z*0.39-Vector3.UP*x.length()*0.28
	var foot := at+z-Vector3.UP*0.014
	_facet(s,a,b,c,d,tint.lightened(0.17))
	_facet(s,d,c,foot+x,foot-x,tint)
	_facet(s,a,d,foot-x,at-x-z,tint.darkened(0.12))
	_facet(s,c,b,at+x-z,foot+x,tint.darkened(0.19))
	_facet(s,b,a,at-x-z,at+x-z,tint.darkened(0.24))


func _facet(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	_quad(s,a,b,c,d,(c-a).cross(b-a).normalized(),tint)

## A sunken cell: its floor far down, and the walls on every side where the ground (or a
## shallower part of the pit) stands higher, darkening with depth. Where the landmass ends
## the wall faces outward too, a cut through the rock seen from beyond the map's edge.
func _pit(surface: SurfaceTool, cell: Vector2i, h: float, shade: float, box: Vector4) -> void:
	var floor_colors: Array = sink.get("floor",["2b2a26","33312c","3b3832"])
	var strata: Array = sink.get("strata",config.get("strata",["7d6e58","8c7b60","9a876a"]))
	var band: float = float(config.get("band",0.5))
	var x0: float = box.x
	var z0: float = box.y
	var x1: float = box.z
	var z1: float = box.w
	if not sink.get("open",false):
		_quad(surface,Vector3(x0,h,z0),Vector3(x1,h,z0),Vector3(x1,h,z1),Vector3(x0,h,z1),Vector3.UP,Color(String(floor_colors[clampi(roundi((shade+0.5)*(floor_colors.size()-1)),0,floor_colors.size()-1)])))
	for shift: Vector2i in NEIGHBOURS:
		var next: Vector2i = cell+shift
		var outside: bool = not _present.has(next)
		# A chasm going on into mist has no far lip at the map boundary.
		if outside and sink.get("open",false):
			continue
		var rim: float = 0.0 if outside or not heights.has(next) else heights[next]
		# A higher neighbour in the rock (a cliff) draws its own face down into the pit.
		if not outside and (heights.has(next) and rim > 0.0 or rim <= h):
			continue
		var a: Vector3
		var b: Vector3
		if shift.x > 0:
			a = Vector3(x1,0,z1)
			b = Vector3(x1,0,z0)
		elif shift.x < 0:
			a = Vector3(x0,0,z0)
			b = Vector3(x0,0,z1)
		elif shift.y > 0:
			a = Vector3(x0,0,z1)
			b = Vector3(x1,0,z1)
		else:
			a = Vector3(x1,0,z0)
			b = Vector3(x0,0,z0)
		var normal := Vector3(shift.x,0,shift.y)/16.0*(1.0 if outside else -1.0)
		if outside:
			rim = minf(rim,-base_depth)
		var y: float = h
		while y < rim-0.001:
			var next_y: float = minf(rim,floorf(y/band+1.001)*band)
			var course: int = floori(y/band+0.001)
			var tint := Color(String(strata[posmod(course+roundi(shade*2.0),strata.size())]))
			tint = tint.darkened(clampf(-y/maxf(1.0,-h),0.0,1.0)*float(sink.get("gloom",0.45)))
			var relief := float(sink.get("relief", 0.0))
			if relief > 0.0 and not outside and rim == 0.0:
				_scarp(surface, a, b, y, next_y, normal, tint, relief)
			else:
				_quad(surface,a+Vector3.UP*next_y,b+Vector3.UP*next_y,b+Vector3.UP*y,a+Vector3.UP*y,normal,tint)
			y = next_y

## Project the hard beds into an open drop. Long vertical splits interrupt
## the ledges. Each step is part of the wall mesh, including its lit top
## and dark soffit. The upper edge remains below the walkable surface.
func _scarp(surface: SurfaceTool, a: Vector3, b: Vector3, lo: float, hi: float, normal: Vector3, tint: Color, relief: float) -> void:
	var u := (a.x + b.x + a.z + b.z) * 0.5
	var joint := noise.get_noise_2d(u * 16.0, hi * 3.0)
	var bed := noise.get_noise_2d(u * 2.0, hi * 28.0)
	var cut := clampf(snappedf(0.55 + joint * 0.75 + bed * 0.52, 0.125), 0.125, 1.0)
	var toe := normal * relief * cut
	var along := (b - a).normalized()
	var cap := Vector3.UP * hi
	var base := Vector3.UP * lo
	var left := a + toe
	var right := b + toe
	var rock := tint.darkened((1.0 - cut) * 0.36)
	_quad(surface, left + cap, right + cap, right + base, left + base, normal, rock)
	_quad(surface, a + cap, b + cap, right + cap, left + cap, Vector3.UP, rock.lightened(0.1))
	_quad(surface, a + base, b + base, right + base, left + base, Vector3.DOWN, rock.darkened(0.26))
	_quad(surface, a + cap, left + cap, left + base, a + base, -along, rock)
	_quad(surface, b + cap, right + cap, right + base, b + base, along, rock)


## The floor of the deepest pit (0 with none).
func lowest() -> float:
	var found: float = 0.0
	for cell: Vector2i in heights:
		found = minf(found,heights[cell])
	return found

## Sunken cells (for the landmass to leave open).
func holes() -> Dictionary[Vector2i, bool]:
	var result: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in heights:
		if heights[cell] < 0.0:
			result[cell] = true
	return result

func remember(cells: Dictionary[Vector2i, String]) -> void:
	_kinds_by_cell.clear()
	for cell: Vector2i in heights:
		_kinds_by_cell[cell] = cells.get(cell,"cliff")

## The rock's colours where it stands: the first `areas` entry whose rect holds the cell
## (a cave of yellow mineral, a canyon's cold grey walls), else the map's own.
func _look(cell: Vector2i) -> Dictionary:
	for area: Dictionary in config.get("areas",[]):
		var r: Array = area["rect"]
		if Rect2(r[0],r[1],r[2]-r[0],r[3]-r[1]).has_point(Vector2(cell)):
			var merged: Dictionary = config.duplicate()
			merged.merge(area,true)
			return merged
	return config

func cells_kind(cell: Vector2i) -> String:
	return _kinds_by_cell.get(cell,"cliff")

## Rock faces that look onto open ground, for scattered outcrops and growth.
func faces_open(cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if heights.get(cell,0.0) < 0.0:
		return result
	for shift: Vector2i in NEIGHBOURS:
		if not heights.has(cell+shift) and distances.get(cell+shift,INF) == 0.0:
			result.append(shift)
	return result

func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color) -> void:
	face_count += 1
	surface.set_normal(normal)
	surface.set_color(color.srgb_to_linear())
	var points: Array[Vector3] = [a,b,c,d]
	var outward: bool = (c-a).cross(b-a).dot(normal) > 0
	for index: int in [0,1,2,0,2,3] if outward else [0,2,1,0,3,2]:
		surface.add_vertex(points[index])
