class_name VoxelGround
extends RefCounted

## Surface wear follows the authored ground types; collision remains in the 2D map.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const GLACIER = preload("res://presentation/voxel/shaders/glacier.gdshader")
const PLANKS = preload("res://presentation/voxel/shaders/planks.gdshader")
var loess := preload("res://presentation/voxel/terrain/voxel_loess.gd").new()
var limestone := preload("res://presentation/voxel/terrain/voxel_loess.gd").new()
var shapes: Shapes
var parent: Node3D
var foliage: VoxelFoliage
var rng: RandomNumberGenerator
var noise: FastNoiseLite
const PavingRing = preload("res://presentation/voxel/terrain/voxel_paving_ring.gd")
var _ring: PavingRing
var footprints: Array[Rect2] = []
var weather: Array = []
## Map colours for shoulders and chips (layout `ground_tints`); defaults are the town's.
var tints: Dictionary = {}
## Ground kinds drawn as loose scree (layout `ground`): no paved shoulders or curbs.
var loose: Array = []
## A fern at the foot of each tree (flora `root_ferns`; a dense forest leaves them out).
var root_ferns: bool = true
## The ground style laid at a cell (cell, kind) -> Dictionary: a flora area may lay its own, so
## a stone stops where another style begins (雪亭镇's slabs meeting the 官道's 青石板).
var style_at: Callable
var _covered_cells: Dictionary[Vector2i,bool] = {}
var _covered_rects: int = 0
var _pebble: ArrayMesh
var _hoof_paths: Array = []
var _trodden: Dictionary[Vector2i,float] = {}
var _wheel_marks: Dictionary[Vector2i,int] = {}
var _hoof_depth: Dictionary[Vector2i,PackedByteArray] = {}
const GRASS: Array[String] = ["grass", "forest_floor", "forest", "boundary"]
const PAVING: Array[String] = ["town_ground", "street", "floor_yard", "rock"]
const STONE: Array[String] = ["899794", "98a29d", "a6ada3", "939e9b", "afb4aa"]

func set_ring(at: Vector2, pattern: Dictionary) -> void:
	_ring = PavingRing.new(at / VoxelMapGeometry.UNIT, pattern)

func _point(cell: Vector2i) -> Vector3:
	return Vector3(cell.x/32.0,0,cell.y/32.0)

## Whether `cell` is laid in the same style as the stone being placed (a map without styles
## gives every kind a fresh empty one, which still matches).
func _same_style(cell: Vector2i, kind: String, style: Dictionary) -> bool:
	if not style_at.is_valid():
		return true
	var other: Dictionary = style_at.call(cell,kind)
	return is_same(other,style) or other.is_empty() and style.is_empty()

## A surface at least two cells thick round `cell`: a strip one cell wide (a cart rut, a
## narrow track) keeps its crisp line, it neither frays nor sheds onto its neighbours.
static func broad(cells: Dictionary[Vector2i,String], cell: Vector2i) -> bool:
	var same: int = 0
	for y: int in range(-1,2):
		for x: int in range(-1,2):
			same += 1 if cells.get(cell+Vector2i(x,y)*16,"")==cells.get(cell,"") else 0
	return same >= 5

## Whether a building stands on `cell`. Asked several times for every cell of a map.
func covered(cell: Vector2i) -> bool:
	if _covered_rects != footprints.size():
		_covered_rects = footprints.size()
		_covered_cells.clear()
		for rect: Rect2 in footprints:
			for inside: Vector2i in VoxelMapGeometry.cells_within(rect):
				_covered_cells[inside] = true
	return _covered_cells.has(cell)

func wear(at: Vector3) -> float:
	var result: float = 0.0
	for patch: Dictionary in weather:
		var p: Array = patch["at"]
		var radius: Array = patch["radius"]
		var delta := Vector2((at.x*32-p[0])/radius[0],(at.z*32-p[1])/radius[1])
		result = maxf(result, 1.0-delta.length()+noise.get_noise_2d(at.x*150,at.z*150)*0.22)
	return result

## 花石子路 (latemoon/park/moon2.c: 以不同颜色的细石砌成各种图案…但每幅图案又有独立的内容):
## pebbles set on edge in panels `panel` cells square, a dark line round each; every panel its own
## figure, picked by its place — a flower of four or six petals, a coin, a fish — in the accent
## pebbles (`accents`: [petal, heart, line, leaf]) over the plain ones (`stones`). Worn pebbles
## are missing here and there (`missing`), the bed showing.
func mosaic(cell: Vector2i, style: Dictionary) -> void:
	var p: Vector3 = _point(cell)
	var size: int = int(style.get("panel",6))
	var c := Vector2i(floori(cell.x/16.0),floori(cell.y/16.0))
	var local := Vector2i(posmod(c.x,size),posmod(c.y,size))
	var panel := Vector2i(floori(float(c.x)/size),floori(float(c.y)/size))
	var figure: int = posmod(panel.x*7+panel.y*13+panel.x*panel.y,4)
	var stones: Array = style.get("stones",["8e8c82","9a978c","84827a","a4a196"])
	var accents: Array = style.get("accents",["ece6d6","b8452f","3e3c38","5e7a4a"])
	shapes.box(parent,p-Vector3(0,0.075,0),Vector3(0.51,0.12,0.51),String(style.get("bed","6a6658")))
	if not style.get("emblems",[]).is_empty():
		_tesserae(p,local,panel,size,stones,accents,style)
		return
	if style.get("inlay",false):
		_inlay(p,local,panel,size,stones,accents,style)
		return
	for sy: int in 2:
		for sx: int in 2:
			var f := Vector2(local.x*2+sx+0.5,local.y*2+sy+0.5)-Vector2(size,size)
			var tint: String = String(stones[(c.x*3+c.y*5+sx+sy*2+posmod(c.x*c.y,3))%stones.size()])
			if not style.get("figures",true):
				# Plain cobbles (entrance.c: 用鹅卵石铺成的小路): no panels, no figures.
				pass
			elif local.x==0 and sx==0 or local.y==0 and sy==0:
				tint = String(accents[2])
			else:
				var r: float = f.length()/size
				var a: float = f.angle()
				match figure:
					0, 1:
						var lobes: float = 4.0 if figure==0 else 6.0
						if r<0.2:
							tint = String(accents[1])
						elif r<0.62 and cos(a*lobes)>0.1+r*0.3:
							tint = String(accents[0])
						elif r>0.66 and r<0.8 and cos(a*lobes+PI)>0.6:
							tint = String(accents[3])
					2:
						if r>0.42 and r<0.68:
							tint = String(accents[0])
						elif absf(f.x)<0.9 and absf(f.y)<0.9:
							tint = String(accents[2])
					_:
						# A fish swimming across the panel: a body, a tail and an eye.
						var body: float = pow(f.x/(size*0.55),2)+pow(f.y/(size*0.28),2)
						if body<1.0 and f.x>-size*0.4:
							tint = String(accents[1] if body>0.55 else accents[0])
						elif f.x<-size*0.4 and f.x>-size*0.75 and absf(f.y)<(-f.x-size*0.4)*0.9:
							tint = String(accents[1])
						if absf(f.x-size*0.28)<0.6 and absf(f.y+0.5)<0.6:
							tint = String(accents[2])
			if rng.randf()<float(style.get("missing",0.03)):
				continue
			var at: Vector3 = p+Vector3((sx-0.5)*0.25+rng.randf_range(-0.02,0.02),-0.01+rng.randf_range(-0.01,0.008),(sy-0.5)*0.25+rng.randf_range(-0.02,0.02))
			shapes.box(parent,at,Vector3(0.21,0.07,0.21),tint)

## Small square tesserae laid from a repeating chart. The joint between
## panels and the chipped-out runs expose the same bed as the loose pebbles.
## Keep the top below the ground projections, including a sentry's sight line.
func _tesserae(p: Vector3, local: Vector2i, panel: Vector2i, size: int, stones: Array, accents: Array, style: Dictionary) -> void:
	var charts: Array = style["emblems"]
	var chart: Array = charts[posmod(panel.x+panel.y,charts.size())]
	if chart.size()<size or chart.size()%size!=0:
		return
	var n := chart.size()/size
	var unit := 0.5/n
	for j: int in n:
		for i: int in n:
			var x := local.x*n+i
			var y := local.y*n+j
			var at := p + Vector3((i+0.5)*unit-0.25,0,(j+0.5)*unit-0.25)
			var seed := Shapes.place_seed(roundi(at.x*32),roundi(at.z*32),842)
			var patch := noise.get_noise_2d(at.x*84.0,at.z*84.0)
			if seed%1000 < float(style.get("missing",0.1))*1000.0*clampf(1.0+patch*2.9,0.05,3.5):
				continue
			var row := String(chart[y])
			var slot := row.unicode_at(x)-48 if x<row.length() else -1
			var tile := Color(String(accents[slot] if slot>=0 and slot<accents.size() else stones[(seed/1000)%stones.size()]))
			tile = tile.lerp(Color(String(style.get("bed","6a6658"))),0.035*((seed/71)%5))
			at.y = -0.016+0.002*((seed/43)%5)
			var side := unit*(0.95 if seed%11>1 else 0.84)
			shapes.box(parent,at,Vector3(side,0.056,unit*0.94),tile.to_html(false))


## A single rounded cap, eight triangles with their outer edges buried in the
## mortar. No flat face to flicker against a neighbouring stone. The pebble
## shares the ground's colour pooling, light cuts and wet material.
func _pebble_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	surface.add_vertex(Vector3(0.025,0.11,-0.03))
	for i: int in 8:
		var angle: float = (i+0.5)*TAU/8.0
		var edge := Vector3(cos(angle),0,sin(angle))
		surface.set_normal((Vector3.UP+edge*0.42).normalized())
		surface.add_vertex(edge*(0.53 if i%3 else 0.49)-Vector3.UP*0.12)
	for i: int in 8:
		surface.add_index(0)
		surface.add_index(i+1)
		surface.add_index((i+1)%8+1)
	return surface.commit()

## Within a panel the pebbles follow the drawing. Only their setting, size
## and wear vary at random, so a different planting never moves a motif.
func _inlay(p: Vector3, local: Vector2i, panel: Vector2i, size: int, stones: Array, accents: Array, style: Dictionary) -> void:
	if _pebble == null:
		_pebble = _pebble_mesh()
	var random := Shapes.spot_rng(p,72)
	var figure := posmod(panel.x+panel.y*2+floori(panel.y/3.0),6)
	var figures: bool = style.get("figures",true)
	var missing: float = style.get("missing",0.02)
	var pitch := 0.5/3.0
	for row: int in 3:
		for col: int in 3:
			if random.randf() < missing:
				continue
			var sample := Vector2(local*3+Vector2i(col,row))+Vector2(0.5,0.5)
			var point := (sample*(5.0/size)-Vector2(7.5,7.5)).round()
			if panel.x%2:
				point.x = -point.x
			var accent := _medallion(point,figure) if figures else -1
			var tint: String = accents[accent] if accent>=0 else stones[random.randi_range(0,stones.size()-1)]
			var centre := p+Vector3(col-1,0,row-1)*pitch
			centre.x += random.randf_range(-0.012,0.012)
			centre.z += random.randf_range(-0.012,0.012)
			var turn := -point.angle() if accent>=0 else random.randf()*PI
			var span := Vector3(random.randf_range(1.04,1.23),random.randf_range(0.87,1.21),random.randf_range(0.91,1.05))*pitch
			var basis := Basis(Vector3.UP,turn+random.randf_range(-0.3,0.3)).scaled_local(span)
			shapes._instance(parent,Transform3D(basis,centre),tint,_pebble)

## A 15-stone drawing. Paired leaves and dark corner studs join neighbouring
## panels. Return an index in the garden's accent palette or -1 for field stone.
static func _medallion(point: Vector2, figure: int) -> int:
	var d := point.abs()
	var outer := maxf(d.x,d.y)
	var inner := minf(d.x,d.y)
	var radius := point.length()
	if outer==7:
		return 2 if inner==7 else (3 if inner<2 else -1)
	if outer==6 and inner==5:
		return 3
	match figure:
		0, 1:
			# Four-lobed crabapple window, then a plum blossom.
			var petal := cos(point.angle()*(4.0 if figure==0 else 5.0))
			if radius<1.5:
				return 1
			if radius<3.83+petal:
				return 1 if petal< -0.2 else 0
			if radius<4.75+petal:
				return 2
			if radius<6.25 and petal< -0.36:
				return 3
		2:
			# 方胜, two interlocking diamonds.
			var near := absf(d.x-2)+d.y
			var far := d.x+2+d.y
			if near==4 or far==4:
				return 2
			if near==3 or far==3:
				return 0
			if near==0:
				return 1
		3:
			# A lattice window inside a circular frame.
			if radius>4.5 and radius<6.2:
				return 2 if radius>5.1 else 0
			if outer==3 and inner<2 or inner==1 and outer<3:
				return 2
			if inner==2 and outer==2:
				return 1
			if outer<3:
				return 3
		4:
			# A pierced coin.
			if outer==1 or radius>=5.2 and radius<6.1:
				return 2
			if outer==2 or radius>=4.4 and radius<5.2:
				return 0
			if outer>2 and radius<4.4:
				return 1
		5:
			# A carp between two ripples.
			if point==Vector2(3,-1):
				return 2
			var body := Vector2((point.x-1)*0.71,point.y).length()
			if point.x>=-2 and body<3.35:
				return 0 if body<2.4 else 1
			if point.x< -2 and point.x>=-5 and d.y<=-point.x-3:
				return 1
			if d.y==4 and d.x<4 or d.y==3 and d.x==4:
				return 3
	return -1

## Flagstones of random running lengths. Layout `ground`: {"style": "paving", "stones": [...],
## "worn": [...], "bed": hex, "moss": hex} gives a town its own stone (绮云镇's 青石).
func paving(cell: Vector2i, cells: Dictionary[Vector2i,String], painted: Dictionary[Vector2i,bool], style: Dictionary = {}) -> void:
	var p: Vector3 = _point(cell)
	var width: int = rng.randi_range(1,3)
	var depth: int = rng.randi_range(1,2)
	# Random running lengths, with staggered joints and no stones over a doorway footprint.
	for extent: Vector2i in [Vector2i(width,depth), Vector2i(width,1), Vector2i(1,1)]:
		var free: bool = true
		for y: int in extent.y:
			for x: int in extent.x:
				var next := cell+Vector2i(x,y)*16
				free = free and cells.get(next,"")==cells[cell] and not painted.has(next) and not covered(next) and _same_style(next,cells[cell],style)
		if free:
			width = extent.x
			depth = extent.y
			break
	for y: int in depth:
		for x: int in width:
			painted[cell+Vector2i(x,y)*16] = true
	p += Vector3((width-1)*0.25,0,(depth-1)*0.25)
	shapes.box(parent,p-Vector3(0,0.075,0),Vector3(width*0.5+0.01,0.12,depth*0.5+0.01),mortar_color(style,true))
	var worn: float = wear(p)
	if worn>0.25:
		_sediment(p,Vector3(width*0.48,0.012,depth*0.48),String(style.get("mud","81775f")),rng.randi())
	if style.get("rough",false):
		_rough_stone(p,Vector3(width*0.5-0.02,0.09,depth*0.5-0.02),style,worn)
	elif worn<0.43 or rng.randf()<0.20:
		var size := Vector3(width*0.5-0.038,0.09,depth*0.5-0.038)
		var yaw := rng.randf_range(-0.017,0.017)/maxf(size.x,size.z)
		p += Vector3(rng.randf_range(-0.008,0.008),rng.randf_range(-0.016,0.01),rng.randf_range(-0.008,0.008))
		var stones: Array = style.get("stones",STONE)
		var tint: String = String(stones[rng.randi_range(0,stones.size()-1)])
		if worn>0.15:
			var worn_stones: Array = style.get("worn",["7b8b83","89958b","939c8e"])
			tint = String(worn_stones[rng.randi_range(0,worn_stones.size()-1)])
		var frame := shapes.frame
		shapes.frame = frame*Transform3D(Basis(Vector3.UP,yaw),p)
		var mark := rng.randi()
		shapes.flagstone(parent,Vector3.ZERO,size,tint,mark)
		if rng.randf()<0.08:
			_fissure(Vector3.UP*0.045,size*0.78,mark,style)
		if style.has("moss") and rng.randf()<float(style.get("moss_chance",0.12)):
			shapes.box(parent,Vector3(size.x*0.5,0.004,rng.randf_range(-0.2,0.2)*depth),Vector3(0.04,0.068,depth*0.4),String(style["moss"]))
		shapes.frame = frame
	if foliage != null and (rng.randf()<0.10 or worn>0.15 and rng.randf()<0.25):
		foliage.plant(p+Vector3(-width*0.25+0.03,0.03,depth*0.19),0,rng.randf_range(0.19,0.40),rng.randf()*TAU)

## `rough`: field stones laid by eye. Each has its own outline with the corners worn off, sits a
## little turned and a little off its bed, and leaves a broad earthen joint round itself.
func _rough_stone(p: Vector3, size: Vector3, style: Dictionary, worn: float) -> void:
	var stones: Array = style.get("worn",STONE) if worn>0.15 else style.get("stones",STONE)
	var at := p+Vector3(rng.randf_range(-0.025,0.025),rng.randf_range(-0.02,0.015),rng.randf_range(-0.025,0.025))
	var yaw := rng.randf_range(-0.065,0.065)
	shapes.shard(parent,at,size,String(stones[rng.randi_range(0,stones.size()-1)]),rng.randi(),yaw)
	if rng.randf()<float(style.get("cracks",0.08)):
		var line := Vector3(size.x*rng.randf_range(0.27,0.5),0.008,0.018)
		shapes.tilted_box(parent,at+Vector3(size.x*rng.randf_range(-0.2,0.2),0.047,0.04),line,String(style.get("crack",mortar_color(style,true))),Vector3(0,rng.randf_range(-0.6,0.6),0))


## A flag of a `rough` pavement: near enough a rectangle, but a little turned in an uneven joint,
## one in a few with its corners gone, some cracked, some broken in two and settled apart.
func _rough_flag(p: Vector3, span: Vector3, joint: float, tint: String, style: Dictionary) -> void:
	_mortar(p,span,style)
	var stone := Vector3(span.x-joint,0.09,span.z-joint)
	if rng.randf()<float(style.get("sunk",0.025)):
		_sediment(p,Vector3(stone.x,0.012,stone.z),String(style.get("mud","81775f")),rng.randi())
		return
	# A long flag turns less: its ends would ride over the next course.
	var turn := 0.05*minf(1.0,1.2/maxf(stone.x,stone.z))
	var lean := Vector3(rng.randf_range(-0.014,0.014)/stone.z,rng.randf_range(-turn,turn),rng.randf_range(-0.014,0.014)/stone.x)
	var at := p+Vector3(rng.randf_range(-0.022,0.022),rng.randf_range(-0.02,0.01),rng.randf_range(-0.022,0.022))
	var frame := shapes.frame
	shapes.frame = frame*Transform3D(Basis.from_euler(lean),at)
	if span.x>0.5 and rng.randf()<float(style.get("broken",0.10)):
		var cut := rng.randf_range(0.35,0.65)
		var left := stone.x*cut-0.02
		var right := stone.x*(1.0-cut)-0.02
		shapes.box(parent,Vector3((left-stone.x)*0.5,0,0),Vector3(left,stone.y,stone.z),tint)
		shapes.tilted_box(parent,Vector3((stone.x-right)*0.5,-0.012,0),Vector3(right,stone.y,stone.z),tint,Vector3(0,-lean.y*2.0,0))
	else:
		if rng.randf()<0.35:
			shapes.shard(parent,Vector3.ZERO,stone+Vector3(0.04,0,0.04),tint,rng.randi())
		else:
			shapes.box(parent,Vector3.ZERO,stone,tint)
		if rng.randf()<float(style.get("cracks",0.12)):
			var line := Vector3(stone.x*rng.randf_range(0.35,0.55),0.008,0.018)
			shapes.tilted_box(parent,Vector3(rng.randf_range(-0.2,0.2)*stone.x,0.046,0),line,String(style.get("crack",mortar_color(style))),Vector3(0,rng.randf_range(-0.6,0.6),0))
	if style.has("moss") and rng.randf()<float(style.get("moss_chance",0.08)):
		shapes.box(parent,Vector3(stone.x*0.5,0,0),Vector3(0.04,0.064,stone.z*0.58),String(style["moss"]))
	shapes.frame = frame
	if foliage != null and rng.randf()<float(style.get("tufts",0.10)):
		foliage.plant(p+Vector3(-stone.x*0.5,0.03,stone.z*0.5),0,rng.randf_range(0.19,0.36),rng.randf()*TAU)


## Keep the original centre for wear and weathering. Only the fitted edges move.
class DressedFlag:
	var bed: Rect2i
	var tint: String
	var joint: float
	var mark: int


## Old 大石板 (layout `ground`: {"style": "slabs", "lengths": [min, max] cells along a row,
## "depths": [min, max] cells deep, "stones": [...], "worn": [...], "bed": the joints,
## "cracks", "broken", "sunk": chances, "moss", "tufts"}): big flags laid long ago and walked on
## since (square.c: 整齐地铺著大石板); `rough` ones by eye (_rough_flag), `hewn` ones fitted close
## (_hewn_flag). A whole stretch is laid at once, row by row in random
## lengths and depths, so the joints wander instead of lining up; each stone is a little skewed,
## tilted and set high or low, worn at the corners, now and then cracked through, broken in two
## or sunk with mud and grass in the gap. No stone crosses a doorway, a building or other ground.
func slabs(cell: Vector2i, cells: Dictionary[Vector2i,String], painted: Dictionary[Vector2i,bool], style: Dictionary) -> void:
	var kind: String = cells[cell]
	var stretch: Dictionary[Vector2i,bool] = {cell: true}
	var queue: Array[Vector2i] = [cell]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for shift: Vector2i in [Vector2i(-16,0),Vector2i(16,0),Vector2i(0,-16),Vector2i(0,16)]:
			var next: Vector2i = at+shift
			if not stretch.has(next) and cells.get(next,"")==kind and not painted.has(next) and not covered(next) and _same_style(next,kind,style):
				stretch[next] = true
				queue.append(next)
	# Row by row, west to east: y first in the key the sort goes by.
	var order: Array[Vector2i] = []
	for at: Vector2i in stretch:
		order.append(Vector2i(at.y,at.x))
	order.sort()
	if style.has("waterside_rail"):
		# Only the banks over water get rails. Both approaches stay clear.
		var posts: Dictionary[Vector2i, bool] = {}
		var seat: Array = style.get("rail_seat", [])
		var seat_area := Rect2i()
		if seat.size() == 4:
			seat_area = Rect2i(seat[0], seat[1], seat[2] - seat[0], seat[3] - seat[1])
		for at: Vector2i in stretch:
			for side: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if cells.get(at + side * 16, "") != "water":
					continue
				if style.has("timber"):
					var mid := at + side * 8
					_timber_rail(mid, side, posts, style["waterside_rail"], seat_area.has_point(mid))
				else:
					_water_rail(at, side, cells, style["waterside_rail"])
	# A jointed run of dressed stone down each side of a processional way.
	if style.has("stone_ribbon"):
		for at: Vector2i in stretch:
			for side: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT]:
				if not stretch.has(at+side*16) and stretch.has(at-side*16):
					# Lap under the differently coloured court bed without a coplanar seam.
					_mortar(_point(at)-Vector3.UP*0.004,Vector3(0.5,0,0.5),style)
					_border_stone(at,side.x,style["stone_ribbon"])
					painted[at] = true
					break
	# Reserve the narrow drip course before the larger flags span its cells.
	if style.get("drain",[]).size()>=4:
		for at: Vector2i in stretch:
			for side: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var step := side*16
				if stretch.has(at+step) and covered(at+step*2):
					_channel_cover(at,side,style["drain"])
					painted[at] = true
					break
	var flags: Array[DressedFlag] = []
	var cuts: Dictionary[Vector2i,int] = {}
	for key: Vector2i in order:
		var start := Vector2i(key.y,key.x)
		if not painted.has(start):
			_flag(start,stretch,painted,style,flags,cuts)
	if not flags.is_empty():
		_fit_courses(flags,style)

## Each panel is centred on one deck/water boundary. Sharing the end posts
## closes both convex and re-entrant corners, even a one-cell return.
func _timber_rail(mid: Vector2i, side: Vector2i, posts: Dictionary[Vector2i, bool], lacquer: String, seat: bool) -> void:
	var along := Vector2i(absi(side.y), absi(side.x))
	var p := _point(mid)
	var run := Vector3(along.x, 0, along.y)
	var cross := Vector3(side.x, 0, side.y)
	var cap := Color(lacquer).lightened(0.12).to_html(false)
	var panel := Color(lacquer).darkened(0.26).to_html(false)
	for end: Vector2i in [mid - along * 8, mid + along * 8]:
		if posts.has(end):
			continue
		posts[end] = true
		var foot := _point(end)
		shapes.box(parent, foot + Vector3.UP * 0.43, Vector3(0.13, 0.9, 0.13), lacquer)
		shapes.box(parent, foot + Vector3.UP * 0.94, Vector3(0.105, 0.12, 0.105), cap)
	shapes.box(parent, p + Vector3.UP * 0.05, run * 0.37 + cross.abs() * 0.13 + Vector3.UP * 0.13, "5c3f2b")
	shapes.box(parent, p + Vector3.UP * 0.18, run * 0.37 + cross.abs() * 0.09 + Vector3.UP * 0.06, cap)
	shapes.box(parent, p + Vector3.UP * 0.41, run * 0.28 + cross.abs() * 0.06 + Vector3.UP * 0.42, panel)
	shapes.box(parent, p + Vector3.UP * 0.85, run * 0.37 + cross.abs() * 0.12 + Vector3.UP * 0.08, cap)
	if seat:
		shapes.box(parent, p + Vector3.UP * 0.44 - cross * 0.14, run * 0.5 + cross.abs() * 0.25 + Vector3.UP * 0.07, cap)
	else:
		shapes.box(parent, p + Vector3.UP * 0.41, run * 0.1 + cross.abs() * 0.08 + Vector3.UP * 0.1, cap)

## Stone curbs and a cap rail on the water side of the last flag. A
## post at each end, with intermediate posts clear of the end posts.
func _water_rail(at: Vector2i, side: Vector2i, cells: Dictionary[Vector2i,String], stone: String) -> void:
	var along := Vector2i(absi(side.y), absi(side.x))
	var p := _point(at) + Vector3(side.x, 0, side.y) * 0.34
	var run := Vector3(along.x, 0, along.y)
	var base := Color(stone)
	var cap := base.lightened(0.18).to_html(false)
	shapes.box(parent, p - Vector3.UP * 0.12, Vector3(0.22, 0.47, 0.22) + run * 0.28, stone)
	shapes.box(parent, p + Vector3.UP * 0.36, Vector3(0.12, 0.09, 0.12) + run * 0.38, cap)
	var water := at + side * 16
	var end: bool = cells.get(water + along * 16, "") != "water" or cells.get(water - along * 16, "") != "water"
	var inside: bool = cells.get(water + along * 32, "") == "water" and cells.get(water - along * 32, "") == "water"
	if end or (inside and (at.x * along.x + at.y * along.y) % 48 == 8):
		shapes.box(parent, p + Vector3.UP * 0.26, Vector3(0.18, 0.56, 0.18), stone)
		shapes.box(parent, p + Vector3.UP * 0.55, Vector3(0.25, 0.08, 0.25), cap)
		shapes.box(parent, p + Vector3.UP * 0.64, Vector3(0.14, 0.12, 0.14), stone)

## Close-set boards can use the same contiguous runs as paving. Each
## crosspiece has two narrow planks with a worn lip and recessed pegs.
func _deck(at: Vector3, span: Vector2i, timber: Array) -> void:
	var length := maxf(span.x, span.y)*0.5
	var width := minf(span.x, span.y)*0.5
	var along := Vector3.RIGHT if span.x >= span.y else Vector3.BACK
	var across := Vector3.BACK if span.x >= span.y else Vector3.RIGHT
	var wear_rng := Shapes.spot_rng(at, 242)
	for side: int in [-1,1]:
		var p := at + across*(width*side*0.25)
		var top := wear_rng.randf_range(0.013,0.039)
		var tint := Color(timber[wear_rng.randi_range(0,timber.size()-1)])
		var body := along*(length-0.026) + across*(width*0.5-0.019)
		shapes.box(parent,p+Vector3.UP*(top-0.052),body+Vector3.UP*0.104,tint.to_html(false))
		var lip := p+across*(width*0.25-0.029)+Vector3.UP*(top+0.004)
		shapes.box(parent,lip,along*(length-0.074)+across*0.038+Vector3.UP*0.012,tint.lightened(0.16).to_html(false))
		for end: int in [-1,1]:
			var peg := p+along*end*(length*0.5-0.099)+Vector3.UP*(top+0.009)
			shapes.box(parent,peg,Vector3(0.052,0.023,0.052),"483633")
			var split := wear_rng.randf_range(0.11,length*0.44)
			var nick := p + along*end*(length-split-0.028)*0.5 + across*wear_rng.randf_range(-0.074,0.055)
			shapes.box(parent,nick+Vector3.UP*top,along*split+across*0.023+Vector3.UP*0.014,tint.darkened(0.23).to_html(false))


## One flag of an old pavement from `start` (its north-west cell), as long and deep as the cells
## left free allow.
func _flag(start: Vector2i, stretch: Dictionary[Vector2i,bool], painted: Dictionary[Vector2i,bool], style: Dictionary, flags: Array[DressedFlag], cuts: Dictionary[Vector2i,int]) -> void:
	var lengths: Array = style.get("lengths",[2,3])
	var depths: Array = style.get("depths",[1,2])
	var across: int = rng.randi_range(int(lengths[0]),int(lengths[1]))
	var deep: int = rng.randi_range(int(depths[0]),int(depths[1]))
	while deep>1 and not _free(start,1,deep,stretch,painted):
		deep -= 1
	while across>1 and not _free(start,across,deep,stretch,painted):
		across -= 1
	for y: int in deep:
		for x: int in across:
			painted[start+Vector2i(x,y)*16] = true
	var p: Vector3 = _point(start)+Vector3((across-1)*0.25,0,(deep-1)*0.25)
	var hewn: bool = style.get("hewn",false) and not style.has("timber")
	if style.has("timber"):
		_mortar(p,Vector3(across*0.5,0,deep*0.5),style)
		_deck(p, Vector2i(across,deep), style["timber"])
		return
	var worn: float = wear(p)
	var stones: Array = style.get("stones",STONE)
	var tint: String = String(stones[rng.randi_range(0,stones.size()-1)])
	if worn>0.15:
		var worn_stones: Array = style.get("worn",stones)
		tint = String(worn_stones[rng.randi_range(0,worn_stones.size()-1)])
	var joint := float(style.get("joint",0.04))
	joint += rng.randf_range(0.0,0.016 if hewn else 0.035)
	if hewn:
		var flag := DressedFlag.new()
		flag.bed = Rect2i(start-Vector2i(8,8),Vector2i(across,deep)*16)
		flag.tint = tint
		flag.joint = joint
		flag.mark = Shapes.place_seed(roundi(p.x*32),roundi(p.z*32))
		flags.append(flag)
		return
	if style.get("rough",false):
		_rough_flag(p,Vector3(across*0.5,0,deep*0.5),joint,tint,style)
		return
	# Even fixed-size bricks were fitted by hand. Move the common cut only
	# when the next stone can take the full depth, never at a step or a door.
	var width := across*0.5
	if lengths[0]==lengths[1] and deep==int(depths[1]) and depths[0]==depths[1] and float(style.get("broken",0.1))>0.0:
		var east := start+Vector2i.RIGHT*across*16
		var west_cut: int = cuts.get(start,0)
		var east_cut := 0
		if _free(east,1,deep,stretch,painted):
			var limit := 2 if across==1 else 4
			east_cut = Shapes.place_seed(east.x,east.y)%(limit*2+1)-limit
			cuts[east] = east_cut
		p.x += (east_cut+west_cut)/64.0
		width += (east_cut-west_cut)/32.0
		if int(lengths[0])==1:
			joint *= 0.66
	_mortar(p,Vector3(width,0,deep*0.5),style)
	var stone := Vector3(width-joint,0.09,deep*0.5-joint)
	var mud: String = String(style.get("mud","81775f"))
	if worn>0.43 and rng.randf()>=0.20 or rng.randf()<float(style.get("sunk",0.025)):
		# A flag lifted or sunk: mud on the bed where a puddle can lie, grass at its edge.
		_sediment(p,Vector3(stone.x,0.012,stone.z),mud,rng.randi())
		if foliage != null:
			foliage.plant(p+Vector3(stone.x*0.4,0.02,-stone.z*0.3),0,rng.randf_range(0.3,0.55),rng.randf()*TAU)
		return
	# Limit the rise at a corner, not the angle: a gate slab can be six
	# cells long. Keep the split, soil and hairline cracks in its own frame.
	var drift := joint*0.18
	var at := p+Vector3(rng.randf_range(-drift,drift),rng.randf_range(-0.018,0.008),rng.randf_range(-drift,drift))
	var turn := joint*0.45/maxf(stone.x,stone.z)
	var lean := Vector3(rng.randf_range(-0.014,0.014)/stone.z,rng.randf_range(-turn,turn),rng.randf_range(-0.014,0.014)/stone.x)
	var frame := shapes.frame
	shapes.frame = frame*Transform3D(Basis.from_euler(lean),at)
	var surface := Vector3.UP*0.045
	var span := stone
	if across>1 and rng.randf()<float(style.get("broken",0.10)):
		var cut := rng.randf_range(0.35,0.65)
		var left := Vector3(stone.x*cut-0.016,stone.y,stone.z)
		var right := Vector3(stone.x*(1.0-cut)-0.016,stone.y,stone.z)
		var a := Vector3((left.x-stone.x)*0.5,0,0)
		var b := Vector3((stone.x-right.x)*0.5,-0.009,0)
		shapes.box(parent,a,left,tint)
		shapes.box(parent,b,right,tint)
		surface += a if cut>=0.5 else b
		span = left if cut>=0.5 else right
	elif rng.randf()<0.35:
		shapes.flagstone(parent,Vector3.ZERO,stone,tint,rng.randi())
	else:
		shapes.box(parent,Vector3.ZERO,stone,tint)
	if worn>0.3:
		_sediment(surface,Vector3(span.x*0.45,0.007,span.z*0.36),shapes.color(mud).lerp(shapes.color(tint),0.46).to_html(false),rng.randi())
	if rng.randf()<float(style.get("cracks",0.12)):
		var seed_at := Shapes.place_seed(roundi(rng.randf()*1024),roundi(rng.randf()*1024))
		_fissure(surface,span*0.78,seed_at,style)
	if style.has("moss") and rng.randf()<float(style.get("moss_chance",0.08)):
		shapes.box(parent,Vector3(stone.x*0.5,0,0),Vector3(0.04,0.064,stone.z*0.58),String(style["moss"]))
	shapes.frame = frame
	if foliage != null and rng.randf()<float(style.get("tufts",0.10)):
		# Grass in a joint, at a corner where feet seldom go.
		foliage.plant(p+Vector3(-stone.x*0.5,0.03,stone.z*0.5),0,rng.randf_range(0.19,0.36),rng.randf()*TAU)

## The recessed meander is only a few pixels wide at walking distance.
func _border_stone(cell: Vector2i, side: int, colors: Array) -> void:
	var seed_at := Shapes.place_seed(cell.x,cell.y)
	var centre := _point(cell)+Vector3.UP*(0.042+0.005*(seed_at%4))
	var grey := Color(String(colors[0])).darkened(0.027*(seed_at%4))
	shapes.box(parent,centre-Vector3.UP*0.052,Vector3(0.49,0.104,0.491),grey.to_html(false))
	var inner := centre-Vector3.RIGHT*side*0.194
	shapes.box(parent,inner,Vector3(0.052,0.023,0.484),colors[1])
	if seed_at%9==0:
		return
	var line := String(colors[2] if seed_at%3 else colors[1])
	for n: int in 2:
		var turn := 2*n-1
		var p := centre+Vector3(side*0.036,0.0,0)
		shapes.box(parent,p+Vector3(side*turn*0.11,0,turn*0.055),Vector3(0.044,0.019,0.35),line)
		shapes.box(parent,p+Vector3(-side*turn*0.034,0,turn*0.142),Vector3(0.24,0.02,0.044),line)

## Stone covers at the drip line. A dark slit under the worn lips opens out
## into a grate every few stones. Derive the run from the walls at either side.
func _channel_cover(cell: Vector2i, side: Vector2i, colors: Array) -> void:
	var p := _point(cell)
	var across := Vector3(absf(side.x),0,absf(side.y))
	var along := Vector3(across.z,0,across.x)
	var mark := Shapes.place_seed(cell.x,cell.y)
	shapes.box(parent,p-Vector3.UP*0.069,Vector3(0.5,0.12,0.5),colors[0])
	for sign_x: float in [-1.0,1.0]:
		var lip := p+across*0.15*sign_x
		shapes.box(parent,lip,along*0.47+across*0.19+Vector3.UP*0.068,colors[1+mark%2])
	if floori(p.dot(along)*2)%6==0:
		for i: int in range(-1,2):
			shapes.box(parent,p+along*i*0.15,across*0.13+along*0.062+Vector3.UP*0.046,colors[2])
	elif mark%4==0:
		shapes.box(parent,p+across*0.044,across*0.048+along*0.21+Vector3.UP*0.035,colors[3])


static func mortar_color(style: Dictionary, paving: bool = false) -> String:
	return String(style.get("bed","787c66" if paving else "6f6c5e"))


func _mortar(p: Vector3, span: Vector3, style: Dictionary) -> void:
	shapes.box(parent,p-Vector3.UP*0.075,Vector3(span.x+0.01,0.12,span.z+0.01),mortar_color(style))


func _fit_courses(flags: Array[DressedFlag], style: Dictionary) -> void:
	# Broad, well kept courses and ribboned processional ways keep their set-out.
	var damage := float(style.get("broken",0.11))
	var depths: Array = style.get("depths",[1,2])
	var variation := 0.0
	if not style.has("stone_ribbon") and (int(depths[0])<2 or damage>=0.1):
		variation = minf(1.0,0.2+damage*2+float(style.get("joint",0.04))*10)
		_shift_joints(flags,Vector2i.AXIS_Y,variation)
		_shift_joints(flags,Vector2i.AXIS_X,variation)
	for flag: DressedFlag in flags:
		var rect := flag.bed
		var span := _point(rect.size)
		var p := _point(rect.position)+span*0.5
		var gap := flag.joint+variation*0.005*((flag.mark>>9)%6)
		_mortar(p,span,style)
		_hewn_flag(p,span+Vector3(-gap,0.09,-gap),flag,style,variation)


## Match whole edges only, in map pixels. Shift the shared cut, never a loose
## stone. Rebuild the matches after changing course depths so T joints stay shut.
func _shift_joints(flags: Array[DressedFlag], axis: int, variation: float) -> void:
	var edges: Dictionary[Vector2i,DressedFlag] = {}
	var along := Vector2i.RIGHT if axis==Vector2i.AXIS_X else Vector2i.DOWN
	for flag: DressedFlag in flags:
		var rect := flag.bed
		var other: DressedFlag = edges.get(rect.position)
		var end := rect.position+along*rect.size[axis]
		edges[end] = flag
		if other==null or other.bed.size[1-axis]!=rect.size[1-axis]:
			continue
		var seed_at := Shapes.place_seed(rect.position.x,rect.position.y,axis)
		# Only occasional changes of row depth. Most of the variation is in length.
		if axis==Vector2i.AXIS_Y:
			var pair := rect.merge(other.bed)
			if pair.size.x>=32 and pair.size.y<=pair.size.x*1.5 and seed_at%100<variation*42:
				# A pair of stones laid crosswise ties two courses together.
				var cut := roundi(pair.size.x*0.5)
				other.bed = Rect2i(pair.position,Vector2i(cut,pair.size.y))
				flag.bed = Rect2i(pair.position+Vector2i(cut,0),Vector2i(pair.size.x-cut,pair.size.y))
				edges.erase(end)
				continue
			if seed_at%3!=0:
				continue
		var width := mini(other.bed.size[axis],rect.size[axis])
		# Keep at least three quarters of a cell, even between two shifted joints.
		var limit := mini(roundi(variation*14),width-12)
		var shift := along*((seed_at>>4)%(2*limit+1)-limit)
		other.bed.size += shift
		flag.bed = Rect2i(rect.position+shift,rect.size-shift)


## Each dressed flag has one continuous face. The weather shader bevels every
## box separately, so splitting the ends would draw false joints across it.
func _hewn_flag(p: Vector3, size: Vector3, flag: DressedFlag, style: Dictionary, variation: float) -> void:
	var mark := flag.mark
	var tint := flag.tint
	var axis := Vector3.RIGHT if size.x>=size.z else Vector3.BACK
	var across := Vector3.BACK if size.x>=size.z else Vector3.RIGHT
	var length := size.dot(axis)
	var width := size.dot(across)
	# Settle into the mortar (top -0.015) without opening gaps beneath the stones.
	var top := 0.029+0.004*(mark%5)+variation*0.004*(((mark>>5)%7)-3)
	var face := p+Vector3.UP*top
	shapes.box(parent,face-Vector3.UP*size.y*0.5,size,tint)
	if _ring != null:
		_ring.inlay(shapes,parent,face,size,mark)
	var side := across if mark&32 else -across
	if mark%100<float(style.get("broken",0.11))*100:
		_fissure(face,size,mark,style)
	if style.has("moss") and mark%997<float(style.get("moss_chance",0.1))*997:
		var joint := face-side*width*0.5-Vector3.UP*0.032
		shapes.box(parent,joint,axis*length*0.31+across*0.044+Vector3.UP*0.052,style["moss"])
		if foliage != null and mark%3!=0:
			foliage.plant(joint,0,0.2+0.03*(mark%6),float(mark%13)*0.5)


func _fissure(face: Vector3, size: Vector3, mark: int, style: Dictionary) -> void:
	var axis := Vector3.RIGHT if size.x>=size.z else Vector3.BACK
	var across := Vector3.BACK if size.x>=size.z else Vector3.RIGHT
	var side := across if mark&32 else -across
	var length := size.dot(axis)
	var width := size.dot(across)
	# A short, turned fissure from one edge.
	var pitch := minf(width*0.108,0.0625)
	var offset := ((mark>>8)%7-3)*length*0.1
	var start := face+side*width*0.5+axis*offset
	var turn := axis*pitch if mark&4096 else -axis*pitch
	var crack := String(style.get("crack","5e6968"))
	shapes.box(parent,start-side*pitch,axis*0.024+across*2*pitch+Vector3.UP*0.009,crack)
	shapes.box(parent,start-side*(pitch*2+0.012)+turn*0.5,axis*(pitch+0.024)+across*0.024+Vector3.UP*0.009,crack)
	shapes.box(parent,start-side*(pitch*3+0.024)+turn,axis*0.024+across*2*pitch+Vector3.UP*0.009,crack)

func _free(start: Vector2i, across: int, deep: int, stretch: Dictionary[Vector2i,bool], painted: Dictionary[Vector2i,bool]) -> bool:
	for y: int in deep:
		for x: int in across:
			var next: Vector2i = start+Vector2i(x,y)*16
			if not stretch.has(next) or painted.has(next):
				return false
	return true

func edge(cell: Vector2i, cells: Dictionary[Vector2i,String]) -> void:
	var kind: String = cells[cell]
	if kind not in PAVING and kind not in ["path","riverbank"] or kind in loose:
		return
	var paved: bool = kind in PAVING
	var p: Vector3 = _point(cell)
	for shift: Vector2i in [Vector2i(-16,0),Vector2i(16,0),Vector2i(0,-16),Vector2i(0,16)]:
		var neighbor: Vector2i = cell+shift
		if paved and not covered(neighbor) and cells.get(neighbor,"") in ["path","riverbank"]:
			if broad(cells,neighbor):
				_spill(p,Vector3(shift.x/16.0,0,shift.y/16.0))
			continue
		if covered(neighbor) or cells.get(neighbor,"") not in GRASS:
			continue
		var outward := Vector3(shift.x/16.0,0,shift.y/16.0)
		var along := Vector3(-outward.z,0,outward.x)
		var edge_at: Vector3 = p+outward*0.25
		var drift: float = noise.get_noise_2d(cell.x*2.2,cell.y*2.2)*0.30
		# An uneven soil shoulder overlaps both original tiles and hides their hard seam.
		var mud_at: Vector3 = edge_at+outward*drift
		_sediment(mud_at,Vector3(0.60,0.018,0.68),String(tints.get("mud","91805c" if paved else "ae9669")),rng.randi(),rng.randf())
		if not paved:
			var bank_at: Vector3 = edge_at+outward*(0.18+drift)+along*rng.randf_range(-0.13,0.13)
			_sediment(bank_at,Vector3(rng.randf_range(0.42,0.67),0.033,rng.randf_range(0.38,0.66)),String(tints.get("bank","718a50")),rng.randi(),rng.randf())
		if paved and rng.randf()<0.67:
			var curb_at: Vector3 = edge_at+outward*(0.10+drift)+along*rng.randf_range(-0.08,0.08)
			shapes.shard(parent,curb_at+Vector3(0,0.055,0),Vector3(0.24,0.14,rng.randf_range(0.32,0.49)),"8c9680",rng.randi(),atan2(outward.z,outward.x)+rng.randf_range(-0.12,0.12))
		for chip: int in rng.randi_range(2,4):
			var chip_at: Vector3 = edge_at+outward*rng.randf_range(-0.23,0.52)+along*rng.randf_range(-0.30,0.30)
			_scree_stone(chip_at,Vector3(rng.randf_range(0.06,0.17),0.08,rng.randf_range(0.07,0.2)),String(tints.get("chips",["89917a","a6aa8b","b1ab8e"])[chip%3]),false,1.0)
		for tuft: int in 2:
			var tuft_at: Vector3 = edge_at+outward*rng.randf_range(0.03,0.55)+along*rng.randf_range(-0.25,0.25)
			foliage.plant(tuft_at,1 if rng.randf()<0.17 else 0,rng.randf_range(0.32,0.73),rng.randf()*TAU)

## Where flags give way to a dirt path: earth trodden onto the stone's edge, a loose or broken
## stone kicked out onto the dirt, grit between, so neither surface ends in a ruled line.
func _spill(p: Vector3, outward: Vector3) -> void:
	var along := Vector3(-outward.z,0,outward.x)
	var edge_at: Vector3 = p+outward*0.25
	if rng.randf()<0.4:
		_sediment(edge_at-outward*rng.randf_range(0.02,0.12)+along*rng.randf_range(-0.15,0.15)+Vector3(0,0.046,0),Vector3(rng.randf_range(0.25,0.45),0.009,rng.randf_range(0.2,0.4)),String(tints.get("dust","ae976d")),rng.randi(),rng.randf())
	if rng.randf()<0.25:
		var size: float = rng.randf_range(0.14,0.3)
		shapes.shard(parent,edge_at+outward*rng.randf_range(0.08,0.4)+along*rng.randf_range(-0.2,0.2)+Vector3(0,size*0.15,0),Vector3(size*1.3,size*0.45,size),String(tints.get("chips",["89917a","a6aa8b","b1ab8e"])[rng.randi_range(0,2)]),rng.randi(),rng.randf()*TAU)
	for grit: int in rng.randi_range(0,2):
		shapes.shard(parent,edge_at+outward*rng.randf_range(-0.1,0.45)+along*rng.randf_range(-0.25,0.25)+Vector3(0,0.035,0),Vector3(rng.randf_range(0.05,0.11),0.05,rng.randf_range(0.05,0.12)),String(tints.get("grit","b8ad8b")),rng.randi(),rng.randf()*TAU)

## A clod has two worn edges at different offsets. Both are sunk into
## the bed, with just a low step showing at the edge of the grass.
func _sediment(at: Vector3, span: Vector3, tint: String, mark: int, cut: float = 0.5) -> void:
	var along := Vector3.RIGHT if span.x>=span.z else Vector3.BACK
	var across := Vector3(along.z,0,along.x)
	var width := span.dot(across)
	var length := span.dot(along)
	var depth := 0.04
	var ridge := at + Vector3.UP*(span.y-depth*0.5)
	var rise := Vector3.UP*depth
	var lip := width*(0.21+cut*0.14)
	shapes.box(parent,ridge,along*length+across*(width-2*lip)+rise,tint)
	for end: int in 2:
		var bits := mark>>(end*7)
		var start := length*0.06*(1+bits%5)
		var stop := length*0.06*(1+(bits>>4)%5)
		var centre := ridge+along*((start-stop)*0.5)+across*((end-0.5)*(width-lip))
		shapes.box(parent,centre-Vector3.UP*span.y*0.31,along*(length-start-stop)+across*lip+rise,tint)


## In a hollow the water lies level. The local wear field that sank the
## flags shapes the exposed shoulders, drying from the outside in.
func puddles() -> void:
	for patch: Dictionary in weather:
		var pos: Array = patch["at"]
		var radius: Array = patch["radius"]
		var center := Vector3(float(pos[0])/32,0,float(pos[1])/32)
		var size := Vector3(float(radius[0])/16,0.025,float(radius[1])/16)
		var water: bool = patch.get("water",false)
		var clay := Color(String(tints.get("mud","796b58")))
		var tones: Array[String] = [clay.lightened(0.14).to_html(false),clay.lightened(0.07).to_html(false),clay.darkened(0.04).to_html(false),"617579:gloss"]
		var levels: Array[float] = [0.017,0.026,0.021,0.032]
		# Offset the entire bed a quarter pixel. Its vertical faces would
		# otherwise coincide with the 16 px ground cells under the mud.
		var bed := center+Vector3(1,0,1)/128.0
		var width := ceili(size.x*4)
		var depth := ceili(size.z*4)
		for z: int in range(-depth,depth):
			# Join adjoining blocks of the same level in a row.
			var start := -width
			var band := -1
			for x: int in range(-width,width+1):
				var at := center+Vector3(x+0.5,0,z+0.5)*0.125
				var worn := wear(at) if x<width else 0.0
				var next := -1 if worn<0.22 else clampi(floori((worn-0.22)*10),0,3 if water else 2)
				if next==band:
					continue
				if band>=0:
					var p := bed+Vector3((start+x)*0.0625,levels[band]-0.025,(z+0.5)*0.125)
					shapes.box(parent,p,Vector3((x-start)*0.125,0.05,0.125),tones[band])
				start = x
				band = next
		if water:
			for glint: int in 4:
				var gleam := center+Vector3(size.x*rng.randf_range(-0.12,0.12),levels[3]+0.002,(glint-1.5)*size.z*0.077)
				shapes.box(parent,gleam,Vector3(size.x*rng.randf_range(0.035,0.11),0.004,0.032),"879e99")
		for pebble: int in 9:
			var angle: float = rng.randf()*TAU
			var pebble_at: Vector3 = center+Vector3(cos(angle)*size.x*0.41,0.016,sin(angle)*size.z*0.41)
			var side := 0.0625*(1+rng.randi()%2)
			shapes.box(parent,pebble_at,Vector3(side,0.071,0.09375),"8b927f")

func roots(at: Vector3, scale: float) -> void:
	shapes.shard(parent,at-Vector3(0,0.015,0),Vector3(1.8*scale,0.12,1.65*scale),"6e7250",rng.randi(),rng.randf()*TAU)
	for branch: int in rng.randi_range(3,5):
		var angle: float = branch*1.4+rng.randf_range(-0.3,0.3)
		for segment: int in 4:
			var distance: float = (0.23+segment*0.25)*scale
			var bend: float = angle+segment*0.11
			var thick: float = (0.22-segment*0.045)*scale
			shapes.tilted_box(parent,at+Vector3(cos(bend)*distance,thick*0.24,sin(bend)*distance),Vector3(0.38*scale,thick,thick),"6b6244",Vector3(0,-bend,0.025))
		if root_ferns:
			foliage.plant(at+Vector3(cos(angle)*1.1*scale,0,sin(angle)*1.1*scale),5,0.6,rng.randf()*TAU)

func dirt(cell: Vector2i) -> void:
	var p: Vector3 = _point(cell)
	var grain: float = noise.get_noise_2d(cell.x*1.7,cell.y*1.7)
	if grain>0.08:
		var chip := rng.randi()
		var reach := rng.randf()
		var span := Vector3(0.19+reach*0.29,0.007,0.11+0.24*grain)
		if chip&128:
			span = Vector3(span.z,span.y,span.x)
		var offset := Vector3((chip%5-2)*0.0625,0,((chip>>4)%5-2)*0.0625)
		_sediment(p+offset,span,String(tints.get("dust","ae976d")),chip,reach)
	if rng.randf()<0.32:
		var at: Vector3 = p+Vector3(rng.randf_range(-0.24,0.24),0.025,rng.randf_range(-0.24,0.24))
		var width := 0.0625 if rng.randi()%3 else 0.125
		shapes.box(parent,at-Vector3.UP*0.011,Vector3(width,0.039,0.0625),String(tints.get("grit","b8ad8b")))

## A forest floor (layout `ground`, style "litter"): a tile in broad tint patches strewn with
## fallen needles (`needles`: colours, `strew`: about how many to a tile), the odd cone,
## twig and cushion of moss.
func litter(cell: Vector2i, p: Vector3, colors: Array, growth: float, style: Dictionary) -> void:
	var tint: String = String(colors[clampi(roundi((growth+0.5)*(colors.size()-1)),0,colors.size()-1)])
	shapes.box(parent,p-Vector3(0,0.06,0),Vector3(0.5,0.12,0.5),tint)
	var needles: Array = style.get("needles",["8a5a36","9c6a3e","7a4f31","a8794a"])
	var strew: float = float(style.get("strew",1.2))
	while strew > 0.0:
		if rng.randf() < strew:
			var at: Vector3 = p+Vector3(rng.randf_range(-0.21,0.21),0.008,rng.randf_range(-0.21,0.21))
			shapes.tilted_box(parent,at,Vector3(rng.randf_range(0.12,0.22),0.014,0.024),String(needles[rng.randi_range(0,needles.size()-1)]),Vector3(0,rng.randf()*TAU,0))
		strew -= 1.0
	if rng.randf() < float(style.get("cones",0.03)):
		var at: Vector3 = p+Vector3(rng.randf_range(-0.18,0.18),0.05,rng.randf_range(-0.18,0.18))
		var cone := Vector3(0,rng.randf()*TAU,1.45)
		shapes.tilted_box(parent,at,Vector3(0.1,0.16,0.1),String(style.get("cone","6e4a2e")),cone)
		shapes.tilted_box(parent,at+Vector3(0,0.01,0),Vector3(0.13,0.07,0.13),String(style.get("cone_scales","8a5f3a")),cone)
	if rng.randf() < float(style.get("twigs",0.04)):
		shapes.tilted_box(parent,p+Vector3(rng.randf_range(-0.15,0.15),0.02,rng.randf_range(-0.15,0.15)),Vector3(0.42,0.035,0.035),"5d4634",Vector3(0,rng.randf()*TAU,0))
	if growth < float(style.get("moss_below",-0.1)) and rng.randf() < float(style.get("moss",0.18)):
		var moss: Array = style.get("moss_colors",["4f6b38","5d7a3f","6e8a47"])
		shapes.shard(parent,p+Vector3(rng.randf_range(-0.15,0.15),0.012,rng.randf_range(-0.15,0.15)),Vector3(rng.randf_range(0.2,0.4),0.03,rng.randf_range(0.18,0.34)),String(moss[rng.randi_range(0,moss.size()-1)]),rng.randi(),rng.randf()*TAU)

## A bough of a great tree walked along in the air (layout `ground`, style "bark"): thick
## grey-brown wood with ridged bark, sprigs of needles out over its edges.
func bark(cell: Vector2i, p: Vector3, colors: Array, cells: Dictionary[Vector2i,String], style: Dictionary) -> void:
	if style.get("bough",false):
		_bough(cell,p,colors,cells,style)
		return
	var thick: float = float(style.get("thickness",0.45))
	shapes.box(parent,p-Vector3(0,thick/2,0),Vector3(0.5,thick,0.5),String(colors[absi(cell.x*7+cell.y*3)/16%colors.size()]))
	if rng.randf() < 0.45:
		shapes.box(parent,p+Vector3(rng.randf_range(-0.16,0.16),0.012,0),Vector3(0.06,0.03,0.42),String(style.get("ridge","4a3a2e")))
	var sprigs: Array = style.get("sprigs",["2c4a36","3a5c40","4b6d48"])
	for shift: Vector2i in [Vector2i(-16,0),Vector2i(16,0),Vector2i(0,-16),Vector2i(0,16)]:
		if cells.get(cell+shift,"") == cells[cell]:
			continue
		var out := Vector3(shift.x,0,shift.y)/16.0
		shapes.box(parent,p+out*0.24-Vector3(0,thick*0.5,0),Vector3(0.5 if shift.x==0 else 0.06,thick*0.9,0.06 if shift.x==0 else 0.5),String(style.get("side","56443a")))
		if rng.randf() < float(style.get("sprig_chance",0.35)):
			var at: Vector3 = p+out*rng.randf_range(0.3,0.5)+Vector3(rng.randf_range(-0.15,0.15),-0.05,rng.randf_range(-0.15,0.15))
			shapes.box(parent,at,Vector3(rng.randf_range(0.2,0.36),0.14,rng.randf_range(0.2,0.36)),String(sprigs[rng.randi_range(0,sprigs.size()-1)]))

## Read the grain from the walkable branch itself. A neighbour votes for its axis,
## not its direction (double the angle so opposite ends of the limb agree). Wide
## forks have more wood underneath, narrow ends taper away from the walking plane.
func _bough(cell: Vector2i, p: Vector3, colors: Array, cells: Dictionary[Vector2i,String], style: Dictionary) -> void:
	var grain := Vector2.ZERO
	var width: int = 0
	for z: int in range(-3,4):
		for x: int in range(-3,4):
			if x*x+z*z>10 or cells.get(cell+Vector2i(x,z)*16,"")!=cells[cell]:
				continue
			grain += Vector2(x*x-z*z,2*x*z)
			width += 1
	var vary := Shapes.spot_rng(p,51)
	var mat: bool = cells[cell] in GRASS
	var yaw: float = -0.5*grain.angle()+vary.randf_range(-0.15,0.15)
	var along := Vector3(cos(yaw),0,-sin(yaw))
	var across: Vector3 = along.cross(Vector3.UP)
	var thick: float = float(style.get("thickness",0.45))*(0.62+width*0.055)
	var side := String(style.get("side","503324"))
	var ridge := String(style.get("ridge","39231c"))
	var sprigs: Array = style.get("sprigs",["254935","466d38","77904b"])
	var tone: int = clampi(floori((noise.get_noise_2d(cell.x,cell.y)+0.5)*colors.size()),0,colors.size()-1)
	# A continuous dark core under overlapping, slightly twisted strips of bark.
	shapes.box(parent,p-Vector3.UP*(thick*0.5+0.04),Vector3(0.5,thick,0.5),side)
	for i: int in 2:
		var at: Vector3 = p+across*(i-0.5)*0.23-Vector3.UP*vary.randf_range(0.04,0.08)
		var shade: int = clampi(tone+vary.randi_range(-1,1),0,colors.size()-1)
		var size := Vector3(vary.randf_range(0.51,0.82),0.15,vary.randf_range(0.25,0.36))
		shapes.tilted_box(parent,at,size,String(colors[shade]),Vector3(vary.randf_range(-0.2,0.2),yaw,vary.randf_range(-0.055,0.055)))
	if not mat and vary.randf()<0.71:
		var split: Vector3 = p+across*vary.randf_range(-0.16,0.16)
		var length: float = vary.randf_range(0.23,0.66)
		shapes.tilted_box(parent,split,Vector3(length,0.076,0.042),ridge,Vector3(0,yaw,0))
		if vary.randf()<0.12:
			# The dark heart and raised collar of a lost twig.
			shapes.tilted_box(parent,split,Vector3(0.26,0.094,0.18),String(colors.back()),Vector3(0,yaw,0))
			shapes.tilted_box(parent,split,Vector3(0.16,0.11,0.09),ridge,Vector3(0,yaw+0.21,0))
		else:
			var turn: float = yaw+vary.randf_range(-0.48,0.48)
			var kink: Vector3 = split+along*length*0.46+Vector3(cos(turn),0,-sin(turn))*length*0.2
			shapes.tilted_box(parent,kink,Vector3(length*0.46,0.069,0.023),ridge,Vector3(0,turn,0))
	# Moss on the wood, flattened sprays on the softer footing out to either side.
	if vary.randf()<(0.8 if mat else 0.13):
		var at: Vector3 = p+across*vary.randf_range(-0.2,0.2)+Vector3.UP*0.041
		for i: int in 3:
			var tint := String(sprigs[vary.randi_range(0,sprigs.size()-1)])
			shapes.tilted_box(parent,at+along*(i-1)*0.11,Vector3(0.26-i*0.04,0.068,0.1),tint,Vector3(0,yaw+vary.randf_range(-0.9,0.9),0.15))
	for shift: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		var next: Vector2i = cell+shift*16
		if cells.get(next,"")==cells[cell]:
			continue
		if style_at.is_valid() and cells.has(next) and (style_at.call(next,cells[next]) as Dictionary).get("bough",false):
			continue
		var out := Vector3(shift.x,0,shift.y)
		var turn: float = atan2(-out.z,out.x)
		var edge: Vector3 = p+out*vary.randf_range(0.19,0.28)
		# Roll the lip down, darkening as the wood curves back under the limb.
		shapes.tilted_box(parent,edge-Vector3.UP*0.13,Vector3(0.35,0.24,0.53),String(colors[tone]),Vector3(0,turn,-0.52))
		shapes.tilted_box(parent,edge-Vector3.UP*thick*0.55,Vector3(0.24,thick*0.74,0.51),side,Vector3(0,turn,-0.27))
		if vary.randf()<float(style.get("sprig_chance",0.35)):
			turn += vary.randf_range(-0.67,0.67)
			out = Vector3(cos(turn),0,-sin(turn))
			var size: float = vary.randf_range(0.36,0.91)
			var tip: Vector3 = edge+out*size-Vector3.UP*0.08
			shapes.tilted_box(parent,tip-out*size*0.5-Vector3.UP*size*0.12,Vector3(size*1.1,0.12,0.12),ridge,Vector3(0,turn,0.24))
			for i: int in 3:
				var off: Vector3 = out.cross(Vector3.UP)*(i-1)*0.13+out*vary.randf_range(-0.12,0.08)
				shapes.tilted_box(parent,tip+off,Vector3(0.44,0.17,0.22),String(sprigs[i%sprigs.size()]),Vector3(0,turn-(i-1)*0.44,0.4))

## 稻田 (layout `ground`, style "paddy"; field.c: 一片绿油油的稻田): a flooded plot, rows of rice
## (the meadow's tufts, so they bend in the wind and part round a walker) with the sky in the water
## between them, earth bunds (田埂) wandering round each plot. `plots`: [cells across, cells down],
## `row`: cells between rows, `water`, `mud`, `bund`, `size`: [low, high] of a tuft.
## `harvest` gives the crop drooping ears and the exposed banks crumbling clods.
func paddy(cell: Vector2i, p: Vector3, style: Dictionary) -> void:
	var plots: Array = style.get("plots",[14,10])
	var across: float = float(plots[0])*16.0
	var down: float = float(plots[1])*16.0
	var wander := Vector2(noise.get_noise_2d(float(cell.y)*1.3,31.0),noise.get_noise_2d(float(cell.x)*1.3,77.0))*36.0
	var bund: bool = fposmod(cell.x+wander.x,across) < 16.0 or fposmod(cell.y+wander.y,down) < 16.0
	var harvest := bool(style.get("harvest",false))
	shapes.box(parent,p-Vector3(0,0.09,0),Vector3(0.5,0.12,0.5),String(style.get("mud","4e4a34")))
	if bund:
		var earth := String(style.get("bund","7a6a46"))
		if harvest:
			_rice_bank(p,earth)
		else:
			shapes.shard(parent,p+Vector3(0,0.03,0),Vector3(0.54,0.14,0.54),earth,rng.randi(),rng.randf_range(-0.08,0.08))
		if foliage != null and rng.randf() < 0.35:
			foliage.plant(p+Vector3(rng.randf_range(-0.16,0.16),0.09,rng.randf_range(-0.16,0.16)),0,rng.randf_range(0.4,0.7),rng.randf()*TAU)
		return
	var water := String(style.get("water","6f9a9c"))
	shapes.box(parent,p-Vector3(0,0.03,0),Vector3(0.5,0.02,0.5),water+":gloss")
	var in_row := posmod(floori(cell.y/16.0),int(style.get("row",2))) == 0
	if harvest and not in_row:
		# Narrow strips of reflected sky in the open water between rows.
		var mark := Shapes.place_seed(cell.x,cell.y)
		if mark%5 == 0:
			var gleam := Color(water).lightened(0.34).to_html(false)+":gloss"
			var at := p+Vector3(-0.0625,-0.016,0.0625*((mark>>4)%5-2))
			shapes.box(parent,at,Vector3(0.1875,0.012,0.0625),gleam)
			if mark&4:
				shapes.box(parent,at+Vector3(0.15625,0,0.0625),Vector3(0.125,0.012,0.0625),gleam)
	if foliage == null or not in_row:
		return
	var sizes: Array = style.get("size",[0.85,1.25])
	# A plot's rice is of an age: the tufts of one plot grow alike.
	var age: float = float(posmod(floori((cell.x+wander.x)/across)*7+floori((cell.y+wander.y)/down)*3,5))/4.0
	for shoot: int in 2:
		if rng.randf() < 0.92:
			var root := p+Vector3(-0.125+shoot*0.25+rng.randf_range(-0.02,0.02),-0.02,rng.randf_range(-0.03,0.03))
			var height := lerpf(float(sizes[0]),float(sizes[1]),age)*rng.randf_range(0.92,1.08)
			foliage.plant(root,VoxelFoliage.RICE if harvest else 0,height,rng.randf()*TAU)

func _rice_bank(p: Vector3, earth: String) -> void:
	var vary := Shapes.spot_rng(p,101)
	for x: float in [-0.125,0.125]:
		for z: float in [-0.125,0.125]:
			var top := 0.068+vary.randi_range(0,4)*0.014
			var at := p+Vector3(x,top,z)
			shapes.box(parent,at-Vector3.UP*0.083,Vector3(0.25,0.166,0.25),Shapes.tinted(earth,vary,0.06))
			if vary.randf()<0.12:
				shapes.box(parent,at,Vector3(0.125,0.064,0.094),Shapes.tinted("a79c75",vary))

## Corners of a floor cell in winding order, in 2D map pixels.
const CORNERS: Array[Vector2i] = [Vector2i(-8,-8),Vector2i(8,-8),Vector2i(8,8),Vector2i(-8,8)]
var _planks: Dictionary[Vector2i,Array] = {}
var _polish: Dictionary[Vector2i,float] = {}

## Ground style "planks". Collect only the cells left after cutting the floor openings.
## VoxelLife then tells us where the walk from doors to tables has worn the grain smooth.
func plank(cell: Vector2i, colors: Array) -> void:
	_planks[cell] = colors if not colors.is_empty() else ["79503a","996344","b17e53"]

func polish_floor(cell: Vector2i, amount: float) -> bool:
	if not _planks.has(cell) and not loess.cells.has(cell) and not limestone.cells.has(cell):
		return false
	for offset: Vector2i in CORNERS:
		var corner := cell+offset
		_polish[corner] = maxf(_polish.get(corner,0.0),amount)
	return true

## One material per palette. Lay each continuous run from its west edge so that inserting
## furniture over the boards cannot change their lengths, joints or figure.
func finish_surfaces(wet: VoxelWetGround) -> void:
	loess.finish(parent,CORNERS,_polish,wet)
	limestone.finish(parent,CORNERS,_polish,wet,preload("res://presentation/voxel/shaders/limestone.gdshader"))
	var surfaces: Dictionary[Array,Dictionary] = {}
	for start: Vector2i in _planks:
		var colors: Array = _planks[start]
		if _planks.get(start-Vector2i(16,0)) == colors:
			continue
		if not surfaces.has(colors):
			surfaces[colors] = {}
		var count := 1
		while _planks.get(start+Vector2i(count*16,0)) == colors:
			count += 1
		# The cut edge visible under the threshold, down to the plinth.
		shapes.box(parent,_point(start)+Vector3((count-1)*0.25,-0.066,0),Vector3(count*0.5,0.1,0.5),String(colors[0]))
		_lay_boards(surfaces[colors],start,count)
	for colors: Array in surfaces:
		var material := ShaderMaterial.new()
		material.shader = PLANKS
		material.set_shader_parameter("dark_wood",Color(String(colors[0])))
		material.set_shader_parameter("timber",Color(String(colors[colors.size()/2])))
		material.set_shader_parameter("worn_wood",Color(String(colors[-1])))
		for surface: SurfaceTool in surfaces[colors].values():
			var floorboards := MeshInstance3D.new()
			floorboards.name = "Planks"
			surface.index()
			floorboards.mesh = surface.commit()
			floorboards.material_override = material
			floorboards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(floorboards,true)
	_planks.clear()
	_polish.clear()

func _lay_boards(chunks: Dictionary, start: Vector2i, count: int) -> void:
	var vary := Shapes.spot_rng(_point(start),109)
	var x := 0
	while x < count:
		var span := vary.randi_range(2 if x==0 else 5,10)
		if count-x < span+3:
			span = count-x
		var board := Vector2(span*0.5,vary.randi_range(1,1023))
		var origin := start+Vector2i(16*x-8,-8)
		for i: int in span:
			var cell := start+Vector2i(16*(x+i),0)
			# Mobile budgets eight local lights per instance. Split every eight metres,
			# but keep the same board coordinates and seed across an instance boundary.
			var chunk := Vector2i(floori(cell.x/256.0),floori(cell.y/256.0))
			if not chunks.has(chunk):
				var part := SurfaceTool.new()
				part.begin(Mesh.PRIMITIVE_TRIANGLES)
				part.set_normal(Vector3.UP)
				chunks[chunk] = part
			var surface: SurfaceTool = chunks[chunk]
			surface.set_uv2(board)
			for j: int in [0,1,2,0,2,3]:
				var corner := cell+CORNERS[j]
				surface.set_uv(Vector2(corner-origin)/32.0)
				surface.set_color(Color(_polish.get(corner,0.0),0,0))
				surface.add_vertex(_point(corner))
		x += span

## The ice over the lake's rock. Only cells the terrain actually laid are in
## the sheet, so its frost follows the shores of pools and the feet of cliffs.
var _ice_corners: Dictionary[Vector2i,int] = {}
var _sheets: Dictionary[Array,Array] = {}

## Staggered sheets of ice. The interior is left unbroken, with short
## hairlines on the edges where the blocks touch and air has frozen in.
func _ice_course(cell: Vector2i, p: Vector3, colors: Array, growth: float, style: Dictionary) -> void:
	var row := floori(cell.y / 32.0)
	var shift := Shapes.place_seed(row, 171)
	var span := 2 + shift % 3
	var col := floori(cell.x / 16.0) + shift % span
	var block := Shapes.place_seed(floori(float(col) / span), row, 287)
	var shade := growth * 0.64 + 0.48 + (block % 7 - 3) * 0.032
	var index := roundi(clampf(shade, 0.0, 1.0) * (colors.size() - 1))
	shapes.box(parent, p - Vector3.UP * 0.06, Vector3(0.5, 0.12, 0.5), colors[index])
	if posmod(cell.y, 32) == 8 or posmod(col, span) == 0:
		var horizontal := posmod(cell.y, 32) == 8
		var edge := Vector3.RIGHT if horizontal else Vector3.BACK
		var inward := Vector3.BACK if horizontal else Vector3.RIGHT
		var start := p - inward * 0.238
		var cut := Shapes.spot_rng(p, 160)
		if cut.randf() < float(style.get("cracks", 0.42)):
			var size := edge * cut.randf_range(0.18, 0.49) + Vector3.UP * 0.006 + inward * 0.019
			shapes.box(parent, start + Vector3.UP * 0.003, size, style.get("crack", "558697"))
		if cut.randf() < float(style.get("frost", 0.23)):
			var flake := start + Vector3.UP * 0.011 - edge * 0.18
			for i: int in cut.randi_range(2, 5):
				var size := Vector3(cut.randf_range(0.039, 0.096), 0.013, cut.randf_range(0.042, 0.082))
				shapes.box(parent, flake, size, style.get("frost_color", "b4dce6"))
				flake += edge * cut.randf_range(0.041, 0.091) + inward * cut.randf_range(-0.026, 0.053)


## 玄冰 (layout `ground`, style "ice"; lakebottom1.c: 冰的色泽纯正洁白): a floor of ice, polished by
## nothing but cold, pale in broad patches, frost in specks and hair cracks running through it.
func ice(cell: Vector2i, p: Vector3, colors: Array, growth: float, style: Dictionary) -> void:
	if style.get("courses", false):
		_ice_course(cell, p, colors, growth, style)
		return
	if style.get("glacier",false):
		if not _sheets.has(colors):
			_sheets[colors] = []
		_sheets[colors].append(cell)
		for offset: Vector2i in CORNERS:
			var corner := cell+offset
			_ice_corners[corner] = _ice_corners.get(corner,0)+1
		return
	var tint: String = String(colors[clampi(roundi((growth+0.5)*(colors.size()-1)),0,colors.size()-1)])
	shapes.box(parent,p-Vector3(0,0.06,0),Vector3(0.5,0.12,0.5),tint+":gloss")
	if rng.randf() < float(style.get("cracks",0.14)):
		shapes.tilted_box(parent,p+Vector3(rng.randf_range(-0.1,0.1),0.006,rng.randf_range(-0.1,0.1)),Vector3(rng.randf_range(0.3,0.6),0.004,0.016),String(style.get("crack","a8c8d8")),Vector3(0,rng.randf()*TAU,0))
	if rng.randf() < float(style.get("frost",0.3)):
		shapes.box(parent,p+Vector3(rng.randf_range(-0.2,0.2),0.008,rng.randf_range(-0.2,0.2)),Vector3(rng.randf_range(0.06,0.16),0.012,rng.randf_range(0.06,0.14)),String(style.get("frost_color","f4fbff")))

## One opaque surface per palette (deep ice, clear ice, frost). Neighbouring
## cells share corners, including the weight of the rim. UV is in map metres.
func finish_glacier() -> void:
	for colors: Array in _sheets:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_normal(Vector3.UP)
		var indices: Dictionary[Vector2i,int] = {}
		for cell: Vector2i in _sheets[colors]:
			for i: int in [0,1,2,0,2,3]:
				var corner := cell+CORNERS[i]
				if not indices.has(corner):
					indices[corner] = indices.size()
					var at := _point(corner)
					surface.set_uv(Vector2(at.x,at.z))
					surface.set_color(Color.WHITE if _ice_corners[corner]<4 else Color.BLACK)
					surface.add_vertex(at)
				surface.add_index(indices[corner])
		var material := ShaderMaterial.new()
		material.shader = GLACIER
		material.set_shader_parameter("deep_ice",Color(String(colors[0])))
		material.set_shader_parameter("clear_ice",Color(String(colors[colors.size()/2])))
		material.set_shader_parameter("frost",Color(String(colors[-1])))
		var sheet := MeshInstance3D.new()
		sheet.name = "Glacier"
		sheet.mesh = surface.commit()
		sheet.material_override = material
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(sheet)
	_sheets.clear()
	_ice_corners.clear()

## Loose ground on a wild map (layout `ground`, style "scree"): a tile in broad tint
## patches, scattered gravel and the odd half-buried stone. `wet` adds slick glints.
func scree(cell: Vector2i, p: Vector3, colors: Array, growth: float, style: Dictionary, cells: Dictionary[Vector2i,String]) -> void:
	var shade := clampf(growth+0.5,0.0,1.0)*(colors.size()-1)
	var tint := String(colors[roundi(shade)])
	# A worn strip between flagstones shares the path tile with dirt spurs.
	# At a bend it can occupy two adjacent rows.
	if style.has("inlaid_rut"):
		var north := cell+Vector2i.UP*16
		var south := cell+Vector2i.DOWN*16
		if cells.get(north,"")==cells[cell]:
			north += Vector2i.UP*16
		if cells.get(south,"")==cells[cell]:
			south += Vector2i.DOWN*16
		if cells.get(north,"")=="street" and cells.get(south,"")=="street":
			_wheel_rut(cell,p,Color(String(style["inlaid_rut"]["bed"])),style["inlaid_rut"])
			return
	if style.has("wheel_rut"):
		_wheel_rut(cell,p,Color(tint),style["wheel_rut"])
		return
	var packed := bool(style.get("packed",false)) or style.has("paddock") or style.has("lava")
	var shoulder := 0.0
	if packed:
		shoulder = _shoulder(cell,cells)
		if style.has("lava"):
			_lava(cell,colors,style["lava"],shoulder)
		elif style.has("shale"):
			_shale(cell,colors,shoulder,style["shale"])
		elif style.has("paddock"):
			_paddock(cell,colors,shoulder,style["paddock"])
		else:
			_packed_earth(cell,colors,shoulder)
			if style.has("treads"):
				_treads(cell, style["treads"], shoulder)
			if shoulder==1.0 and not style.get("verge",[]).is_empty():
				_turf_edge(cell,cells,style["verge"],colors)
	else:
		var depth := 0.06
		if style.get("loess",false) or style.get("limestone",false):
			var sheet := limestone if style.get("limestone",false) else loess
			sheet.collect(cell,Color(tint),CORNERS)
			depth += 0.016 # Hide the plinth under the continuous surface.
		elif not is_equal_approx(shade,roundf(shade)):
			# Half-tones between neighbouring ochres soften the large steps
			# in a loose track. Keep the sharper faces of the chips on top.
			var from := Color(String(colors[floori(shade)]))
			var to := Color(String(colors[ceili(shade)]))
			tint = from.lerp(to,snappedf(shade-floorf(shade),0.25)).to_html(false)
		shapes.box(parent,p-Vector3(0,depth,0),Vector3(0.5,0.12,0.5),tint)
	var pebbles: Array = style.get("pebbles",["9a8d72","847a64","b0a283","6f6656"])
	var density: float = float(style.get("gravel",0.7))
	for i: int in 3:
		if rng.randf()<density*(0.6 if i else 1.0):
			var at: Vector3 = p+Vector3(rng.randf_range(-0.22,0.22),0.02,rng.randf_range(-0.22,0.22))
			var size: float = rng.randf_range(0.05,0.13)
			_scree_stone(at,Vector3(size*rng.randf_range(0.8,1.5),size*0.6,size),String(pebbles[rng.randi_range(0,pebbles.size()-1)]),packed,shoulder)
	if rng.randf()<float(style.get("stones",0.05)):
		var size: float = rng.randf_range(0.18,0.34)
		_scree_stone(p+Vector3(rng.randf_range(-0.12,0.12),size*0.18,rng.randf_range(-0.12,0.12)),Vector3(size*1.3,size*0.7,size),String(pebbles[rng.randi_range(0,pebbles.size()-1)]),packed,shoulder)
	if style.get("wet",false) and rng.randf()<float(style.get("wet_chance",0.12)):
		# A short wet seam in a depression, broken by the raised stones.
		var where := p+Vector3(rng.randf_range(-0.15,0.15),0,rng.randf_range(-0.15,0.15))
		var span := Vector3(rng.randf_range(0.18,0.4),0.016,rng.randf_range(0.09,0.19))
		var mark := rng.randi()
		var damp := rng.randf()
		if mark&128:
			span = Vector3(span.z,span.y,span.x)
		if growth<0.11 or damp<0.24:
			_sediment(where,span,String(style.get("sheen","4c5a5c"))+":gloss",mark,damp)


## Traffic packs the middle flat. Loose soil banks up against the actual
## building footprints and verges, including the inside of a bend.
func _shoulder(cell: Vector2i, cells: Dictionary[Vector2i,String]) -> float:
	for distance: int in range(1,7):
		for side: Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var near := cell+side*distance*16
			if cells.get(near,"")!=cells[cell] or covered(near):
				return (7-distance)/6.0
	return 0.0


## Trace the pair of wheels on the same 8-pixel grid as the clods. A
## cut takes priority over earth pushed up by the neighbouring wheel.
func press_wheels(points: Array, gauge: float) -> void:
	var path := Curve2D.new()
	for point: Array in points:
		path.add_point(Vector2(point[0],point[1]))
	if path.point_count < 2:
		return
	var length := path.get_baked_length()
	for i: int in range(0,ceili(length),4):
		var centre := path.sample_baked(i)
		var normal := (path.sample_baked(minf(i+4,length))-centre).normalized().orthogonal()
		var drift := sin(i*0.032)*2.8 + cos(i*0.013)*5.0
		for side: int in [-1,1]:
			var tread := centre+normal*(drift+side*gauge*0.5)
			var pressure := sin(i*0.019+side*2.3)+sin(i*0.078)*0.5
			var cell := Vector2i((tread/8.0).floor())*8+Vector2i(4,4)
			for offset: Vector2i in [Vector2i.ZERO,Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
				var at := cell+offset*8
				var distance := Vector2(at).distance_to(tread)
				if distance<4.4+pressure:
					_wheel_marks[at] = -2 if pressure>0.3 else -1
				elif distance<9.0 and pressure>0.1 and not _wheel_marks.has(at):
					_wheel_marks[at] = 1


## Cooled lava. The same cellular field gives each plate its own tone and
## the difference between the two nearest distances marks a fracture.
## Keep the field continuous across tiles, independent of the scatter RNG.
var _plates: FastNoiseLite
var _fractures: FastNoiseLite

func _lava(cell: Vector2i, colors: Array, lava: Array, shoulder: float) -> void:
	if _plates == null:
		_plates = FastNoiseLite.new()
		_plates.noise_type = FastNoiseLite.TYPE_CELLULAR
		_plates.fractal_type = FastNoiseLite.FRACTAL_NONE
		_plates.frequency = 1.0/39.0
		_plates.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
		_plates.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
		_fractures = _plates.duplicate() as FastNoiseLite
		_fractures.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	# Two-pixel steps for narrow cracks. Combine identical rows and runs
	# so an unbroken stretch of rock still takes just one box per tile.
	# The outer three tiles cool and close up towards the bank.
	var rim := maxf(0.0,shoulder*2.0-1.0)
	var rows: Array[PackedInt32Array] = []
	for z: int in range(-7,8,2):
		var samples := PackedInt32Array()
		for x: int in range(-7,8,2):
			samples.append(_crust(Vector2(cell+Vector2i(x,z)),colors.size(),lava.size(),rim))
		rows.append(samples)
	var north := 0
	for south: int in range(1,rows.size()+1):
		var row := rows[north]
		if south<rows.size() and rows[south]==row:
			continue
		var start := 0
		while start<row.size():
			var tone := row[start]
			var end := start+1
			while end<row.size() and row[end]==tone:
				end += 1
			var at := _point(cell+Vector2i(start+end-8,north+south-8))
			var size := Vector3((end-start)/16.0,0.14,(south-north)/16.0)
			var top := clampf((tone-1)*0.007,-0.012,0.028)
			var tint: String = lava[-tone-1] if tone<0 else colors[tone]
			shapes.box(parent,at+Vector3.UP*(top-0.07),size,tint)
			start = end
		north = south


## Non-negative tones run from the bed to the lifted lip. Negative tones
## pick from the lava palette, from banked coals to an incandescent core.
func _crust(at: Vector2, stone_count: int, heat_count: int, rim: float) -> int:
	var chip := noise.get_noise_2dv(at*1.9)
	var sample_at := Vector2(at.x*0.8-at.y*0.23,at.y+at.x*0.34) + Vector2(4,3)*chip
	var gap := 1.0 + _fractures.get_noise_2dv(sample_at)
	if gap<0.077+chip*0.02-rim*0.026:
		var heat := noise.get_noise_2dv(at*0.76)-rim*0.21
		if heat_count==0 or heat<0.045:
			return 0
		var core := clampf(heat*1.95-gap*4.0,0.0,1.0)
		return -1-roundi(core*(heat_count-1))
	var grade := 0.56+_plates.get_noise_2dv(sample_at)*0.27+chip*0.13
	if gap<0.16 and chip>-0.05:
		grade += 0.17
	return clampi(roundi(grade*(stone_count-1)),0,stone_count-1)


## Broad shelves of split rock exposed through the worn track. Sample the
## grain in world space, so a fracture can cross the trail and its verges.
func _shale(cell: Vector2i, colors: Array, shoulder: float, rock: Array) -> void:
	for z: int in [-6,-2,2,6]:
		for x: int in [-4,4]:
			var at := cell + Vector2i(x,z)
			var grain := noise.get_noise_2d(at.x*0.79,at.y*0.79)
			var chip := noise.get_noise_2d(at.x*2.6,at.y*2.6)
			var seam := (at.y + at.x*0.28 + grain*24.0 + chip*3.2) / 29.0
			var row := floori(seam)
			var cross := (at.x - at.y*0.35 + row*37.0 + grain*24.0) / 53.0
			var mark := Shapes.place_seed(floori(cross),row)
			var split := fposmod(seam,1.0)
			var edge := split < 0.10 or fposmod(cross,1.0) < 0.047
			var broken := mark%11 < 2 or grain + shoulder*0.23 < -0.18
			var palette := colors if broken else rock
			var grade := 0.54 + 0.27*grain + 0.12*chip - 0.22*shoulder
			var top := 0.0
			if not broken:
				grade += 0.045*((mark>>4)%7-3)
				top = 0.012 + 0.01*((mark>>9)%3)
				if edge:
					top -= 0.021
					grade -= 0.26
				elif split < 0.22:
					grade += 0.13
					top += 0.012
			var tint := String(palette[clampi(roundi(grade*(palette.size()-1)),0,palette.size()-1)])
			shapes.box(parent,_point(at)+Vector3.UP*(top-0.07),Vector3(0.25,0.14,0.125),tint)


## Four adjoining clods per ground cell. Sample across the cell boundaries
## so the tread reads as connected patches, with no joints between them.
func _packed_earth(cell: Vector2i, colors: Array, shoulder: float) -> void:
	for x: int in [-4,4]:
		for y: int in [-4,4]:
			var at := cell+Vector2i(x,y)
			var mark := Shapes.place_seed(at.x,at.y)
			var bank := noise.get_noise_2d(at.x,at.y)
			var grit := noise.get_noise_2d(at.x*3.5,at.y*3.5)
			var value := 0.69+0.39*bank+0.16*grit-0.47*shoulder
			var index := clampi(roundi(value*(colors.size()-1)),0,colors.size()-1)
			var top := 0.015*roundi(1.6*shoulder+grit*1.35+0.2)
			var tread: int = _wheel_marks.get(at,0)
			if tread!=0:
				index = clampi(index+tread,0,colors.size()-1)
				top += 0.014*tread
			var p := _point(at)
			shapes.box(parent,p+Vector3.UP*(top-0.06),Vector3(0.25,0.12,0.25),colors[index])
			if mark%8==0:
				var face := Vector3(1 if mark&8 else -1,0,1 if mark&16 else -1)
				var fleck := clampi(index+(1 if mark&32 else -1),0,colors.size()-1)
				shapes.box(parent,p+face*0.0625+Vector3.UP*top,Vector3(0.125,0.025,0.125),colors[fleck])


## Flat pieces of local rock pressed into earth. Give each tile a few
## samples of the same staggered bed, so worn tops and chipped corners
## can cross cell boundaries without drawing beyond the path.
func _treads(cell: Vector2i, stone: Array, shoulder: float) -> void:
	for z: int in [-6, -2, 2, 6]:
		for x: int in [-6, -2, 2, 6]:
			var at := cell + Vector2i(x, z)
			var bank := noise.get_noise_2d(at.x, at.y)
			var row := floori((at.y + bank * 9.0) / 21.0)
			var col := floori((at.x + row * 17) / 35.0)
			var seed := Shapes.place_seed(col, row, 391)
			var chip := noise.get_noise_2d(at.x * 4.0, at.y * 4.0)
			var wear := bank * 0.72 + chip * 0.18 - shoulder * 0.42
			if wear + float(seed % 11) * 0.057 < 0.35:
				continue
			var u := absf(at.x + row * 17 - (col + 0.5) * 35.0) / 17.0
			var v := absf(at.y + bank * 9.0 - (row + 0.5) * 21.0) / 10.5
			var rim := maxf(maxf(u, v), (u + v) * 0.63) + chip * 0.14
			if rim > 0.94:
				continue
			var level := 0.63 + 0.047 * ((seed >> 4) % 7 - 3) + chip * 0.16
			var top := 0.053 + 0.006 * ((seed >> 9) % 4)
			if rim > 0.78:
				level -= 0.29
				top -= 0.018
			elif rim > 0.64:
				level += 0.12
			var face := clampi(roundi(level * (stone.size() - 1)), 0, stone.size() - 1)
			shapes.box(parent, _point(at) + Vector3.UP * (top - 0.05), Vector3(0.125, 0.1, 0.125), stone[face])


## Broken turf beside packed soil. Follow the real grass boundary, never
## extend over a doorway or take draws from the map's scatter sequence.
func _turf_edge(cell: Vector2i, cells: Dictionary[Vector2i,String], turf: Array, earth: Array) -> void:
	for side: Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
		var neighbor := cell+side*16
		if cells.get(neighbor,"") not in GRASS or covered(neighbor):
			continue
		var outward := Vector3(side.x,0,side.y)
		var along := Vector3(-side.y,0,side.x)
		var rim := _point(cell)+outward*0.25
		for i: int in 4:
			var p := rim+along*((i-1.5)*0.125)
			var mark := Shapes.place_seed(roundi(p.x*32),roundi(p.z*32))
			var growth := noise.get_noise_2d(p.x*64,p.z*64)
			var reach := clampi(roundi(growth*5)+mark%3-1,-4,4)
			var offset := 0.0625*reach
			var width := 0.125+absf(offset)
			var tint: String = turf[(mark>>6)%turf.size()] if reach<=0 else earth[(mark>>6)%mini(2,earth.size())]
			var at := p+outward*(offset*0.5)
			# Crossed corners of a bend cannot share a coplanar top.
			var lift := 0.023+0.009*absi(side.x)+0.003*(mark%3)
			shapes.box(parent,at+Vector3.UP*lift,outward.abs()*width+along.abs()*0.125+Vector3.UP*0.066,tint)
			if foliage!=null and mark%6==1:
				foliage.plant(p+outward*(offset+0.0625),0,0.22+0.045*((mark>>7)%6),float(mark%13)*0.5)


## A dusty yard. Hooves clear a lighter strip through the earth. The straw
## settles in little windrows along its flanks and against the walls.
func _paddock(cell: Vector2i, colors: Array, shoulder: float, yard: Dictionary) -> void:
	var paths: Array = yard.get("hoofprints",[])
	if not is_same(paths,_hoof_paths):
		_hoof_paths = paths
		_trodden.clear()
		_hoof_depth.clear()
		for path: Array in paths:
			_hoof_trail(path)
	var chaff: Array = yard.get("chaff",[])
	for x: int in [-4,4]:
		for y: int in [-4,4]:
			var at := cell+Vector2i(x,y)
			var patch := noise.get_noise_2d(at.x,at.y)
			var grit := noise.get_noise_2d(at.x*4.5,at.y*4.5)
			var tread: float = _trodden.get(at,0.0)
			var value := 0.57+0.37*patch+0.17*grit-0.26*shoulder+0.18*tread
			var tone := clampi(roundi(value*(colors.size()-1)),0,colors.size()-1)
			var top := 0.012*roundi(1.4*shoulder+grit*(1.0-tread))
			if _hoof_depth.has(at):
				_hoof_cut(at,colors,tone,top,_hoof_depth[at])
				continue
			var p := _point(at)+Vector3.UP*top
			shapes.box(parent,p-Vector3.UP*0.06,Vector3(0.25,0.12,0.25),colors[tone])
			var mark := Shapes.place_seed(at.x,at.y)
			if mark%9==0:
				var edge := Vector3(0.0625 if mark&16 else -0.0625,0,0.0625 if mark&32 else -0.0625)
				var tint := clampi(tone+(1 if mark&64 else -1),0,colors.size()-1)
				shapes.box(parent,p+edge,Vector3(0.125,0.023,0.125),colors[tint])
			if not chaff.is_empty() and tread<0.5 and mark%1000<12+37*shoulder+33*grit:
				var vary := Shapes.spot_rng(p,23)
				var yaw := vary.randf_range(-1.2,0.35)
				for i: int in vary.randi_range(2,5):
					var straw := p+Vector3(vary.randf_range(-0.12,0.12),0.009+i*0.003,vary.randf_range(-0.12,0.12))
					var size := Vector3(vary.randf_range(0.11,0.33),0.023,0.032)
					shapes.tilted_box(parent,straw,size,chaff[vary.randi_range(0,chaff.size()-1)],Vector3(0,yaw+vary.randf_range(-0.6,0.6),0))


## Each run is a polyline in map pixels. Carry the stride and the alternating
## foot through the bends. Only clods touched by a hoof need a finer grid.
func _hoof_trail(points: Array) -> void:
	var stride := 7.0
	var side := 1.0
	for i: int in points.size()-1:
		var a := Vector2(points[i][0],points[i][1])
		var b := Vector2(points[i+1][0],points[i+1][1])
		var along := a.direction_to(b)
		var length := a.distance_to(b)
		while stride<length:
			var step := a+along*stride
			var mark := Shapes.place_seed(roundi(step.x),roundi(step.y))
			var centre := step+along.orthogonal()*side*(3.0+mark%3)
			_stamp_hoof(centre,along.rotated((mark%11-5)*0.04),mark%7!=0)
			stride += 15+(mark>>4)%6
			side = -side
		stride -= length


func _stamp_hoof(centre: Vector2, toe: Vector2, deep: bool) -> void:
	var origin := Vector2i((centre/8.0).floor())*8+Vector2i(4,4)
	for y: int in range(-4,5):
		for x: int in range(-4,5):
			var at := origin+Vector2i(x,y)*8
			var delta := Vector2(at)-centre
			var distance := delta.length()
			if distance>=32.0:
				continue
			_trodden[at] = maxf(_trodden.get(at,0.0),1.0-distance/32.0)
			if distance>10.0 or not deep:
				continue
			var depths := PackedByteArray()
			depths.resize(16)
			for j: int in 16:
				var offset := delta+Vector2(j%4*2-3,(j>>2)*2-3)
				var forward := offset.dot(toe)
				var radius := offset.length()
				if forward>=-2.6 and radius<4.1:
					# The open heel and the softer centre take less of the weight.
					depths[j] = 1 if radius<2.2 or forward<0.0 and absf(offset.cross(toe))<1.6 else 2
			if depths.has(2):
				_hoof_depth[at] = depths


func _hoof_cut(at: Vector2i, colors: Array, tone: int, top: float, depths: PackedByteArray) -> void:
	for j: int in 16:
		var centre := at+Vector2i(j%4*2-3,(j>>2)*2-3)
		var height := top-depths[j]*0.012
		var tint := maxi(0,tone-depths[j]*2)
		shapes.box(parent,_point(centre)+Vector3.UP*(height-0.06),Vector3(0.0625,0.12,0.0625),colors[tint])


func _scree_stone(at: Vector3, size: Vector3, tint: String, packed: bool, shoulder: float) -> void:
	# Use the same draws on all surfaces so dressing a road cannot move the trees.
	var mark := rng.randi()
	var scatter := rng.randf()
	# Cut by the same veins across neighbouring cells. Some stretches
	# are swept bare. Gather the larger pieces on their own beds of chips.
	var bed := noise.get_noise_2d(at.x*54.0,at.z*54.0)
	var share := 0.27+0.71*shoulder if packed else 0.57+0.26*shoulder
	if (packed or size.z<0.18) and scatter>share+bed*0.85:
		return
	var chip := size.snapped(Vector3(0.0625,0.03125,0.0625))
	chip.y = clampf(chip.y,0.0625,0.15625)
	at = at.snapped(Vector3(0.0625,0.0,0.0625))
	at.y = 0.026*shoulder
	shapes.box(parent,at,chip,tint)
	if mark%5==0 or chip.x>0.2:
		var dir := Vector3.RIGHT if mark&16 else Vector3.BACK
		if mark&32:
			dir = -dir
		var beside := at+dir*(chip.dot(dir.abs())*0.5+0.0625)
		shapes.box(parent,beside,Vector3(0.125,chip.y*0.72,0.125),tint)
		if chip.x>0.2:
			shapes.box(parent,beside+Vector3(dir.z,0,dir.x)*0.09375,Vector3(0.0625,0.055,0.0625),tint)


## The groove follows the transport lane's own cells. Stone shoulders
## break away on either side, leaving a dark, polished tread between them.
func _wheel_rut(cell: Vector2i, p: Vector3, soil: Color, rut: Dictionary) -> void:
	var axis := Vector3.RIGHT if rut.get("axis","x")=="x" else Vector3.BACK
	var across := Vector3(axis.z,0,axis.x)
	var mark := Shapes.place_seed(cell.x,0,cell.y)
	var rock := Color(String(rut.get("stone","7e877f")))
	shapes.box(parent,p-Vector3.UP*0.078,Vector3(0.5,0.12,0.5),soil.darkened(0.15).to_html(false))
	for side: int in 2:
		var width := 0.077+0.019*((mark/(1+side*8))%5)
		var centre := p+across*(0.25-width/2)*(-1 if side==0 else 1)
		var size := axis*0.492+across*width+Vector3.UP*0.082
		shapes.box(parent,centre-Vector3.UP*0.036,size,rock.darkened(0.05*((mark+side)%4)).to_html(false))
	if mark%5!=0:
		var wet := String(rut.get("wet","526865"))
		shapes.box(parent,p-Vector3.UP*0.012,axis*0.49+across*0.16+Vector3.UP*0.014,wet+":gloss")
	if mark%3==1:
		shapes.box(parent,p+across*0.112,Vector3(0.072,0.046,0.062),rock.lightened(0.15).to_html(false))
