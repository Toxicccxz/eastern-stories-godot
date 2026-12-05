class_name VoxelCellSurface
extends RefCounted

## One occupied cell, one colour. Emit only union boundary faces: intersecting
## crowns cannot leave two differently coloured surfaces at the same depth.
var cells: Dictionary[Vector3i, Color] = {}
var cell_size: float = 0.28
var face_count: int = 0
## How a crown's masses are made of leaves (试样, owner to pick one): "" the plain lumps;
## "ragged" the same lumps, their skin broken up (holes, loose leaves, lit tops and shaded
## hollows); "clusters" each lump as a handful of small tufts round a dark heart, gaps between
## them; "tiers" each lump as flat pads one over another, dark under each. All but "" get the
## broken skin. Set before the first `ellipsoid`; clusters and tiers are drawn in finer cells
## (`_step`).
var form: String = ""
## Finer leaves for the forms made of small masses.
const FINE: float = 0.78
const DIRECTIONS: Array[Vector3i] = [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.UP,Vector3i.DOWN,Vector3i.BACK,Vector3i.FORWARD]
## Each cell's palette and its shade in it (the broken skin moves a cell a shade up or down;
## one below the darkest and one over the lightest are made from them).
var _palettes: Array = []
var _shades: Dictionary[Vector3i, Vector2i] = {}

## A cell's side as drawn.
func _step() -> float:
	return cell_size*(FINE if form in ["clusters","tiers"] else 1.0)

func ellipsoid(center: Vector3, radius: Vector3, palette: Array[String], seed_value: int) -> void:
	var slot: int = _palettes.find(palette)
	if slot < 0:
		slot = _palettes.size()
		_palettes.append(palette)
	var least: float = minf(radius.x,minf(radius.y,radius.z))
	if form == "clusters" and least >= 0.45:
		_clusters(center,radius,slot,seed_value)
	elif form == "tiers" and radius.y >= 0.55:
		_tiers(center,radius,slot,seed_value)
	else:
		_mass(center,radius,slot,seed_value)

## One lump: every cell within the ellipsoid, its edge a little uneven, darker below.
func _mass(center: Vector3, radius: Vector3, slot: int, seed_value: int, lift: int = 0) -> void:
	var palette: Array = _palettes[slot]
	var step: float = _step()
	var first := Vector3i((center-radius)/step)-Vector3i.ONE
	var last := Vector3i((center+radius)/step)+Vector3i.ONE
	for y: int in range(first.y,last.y+1):
		for x: int in range(first.x,last.x+1):
			for z: int in range(first.z,last.z+1):
				var cell := Vector3i(x,y,z)
				var relative: Vector3 = (Vector3(cell)*step-center)/radius
				var variation: int = absi(x*73+y*31+z*53+seed_value*17)%13
				if relative.length_squared()>0.90+variation*0.012:
					continue
				var shade: int = clampi(floori((relative.y+1.0)*1.15)+int(relative.x< -0.25)+int(variation==2)+lift,0,palette.size()-1)
				cells[cell] = Color(String(palette[shade]))
				_shades[cell] = Vector2i(slot,shade)

## A lump as tufts: a dark heart, and small masses set round it (more of them above than
## below), each lit on its own top, with gaps between them that show the heart and the limbs.
func _clusters(center: Vector3, radius: Vector3, slot: int, seed_value: int) -> void:
	_mass(center,radius*0.52,slot,seed_value,-1)
	var count: int = 9
	for i: int in count:
		# Evenly round the lump (the golden angle), from just under its middle to its top.
		var up: float = lerpf(-0.35,0.92,(i+0.5)/count)
		var turn: float = i*2.39996+seed_value*1.3
		var ring: float = sqrt(1.0-up*up)
		var out := Vector3(cos(turn)*ring,up,sin(turn)*ring)
		var size: float = 0.40+0.10*sin(i*1.7+seed_value)
		_mass(center+out*radius*0.62,radius*size,slot,seed_value+i*5)

## A lump as pads: flat masses one over another, each set a little to one side, narrower
## towards the top; every pad is dark underneath and lit on top.
func _tiers(center: Vector3, radius: Vector3, slot: int, seed_value: int) -> void:
	var count: int = 3
	for i: int in count:
		var t: float = float(i)/(count-1)
		var turn: float = i*2.1+seed_value*0.9
		var aside := Vector3(cos(turn),0,sin(turn))*radius*0.22
		var span: float = lerpf(1.0,0.62,t)
		_mass(center+aside+Vector3(0,lerpf(-0.6,0.62,t)*radius.y,0),Vector3(radius.x*span,maxf(radius.y*0.3,_step()*1.1),radius.z*span),slot,seed_value+i*3)

## The same for every cell and `salt`, 0..99: which leaves are missing, which hang loose.
static func _roll(cell: Vector3i, salt: int) -> int:
	var h: int = cell.x*73856093^cell.y*19349663^cell.z*83492791^salt*2654435761
	h = (h^(h>>13))*1274126177
	return absi(h^(h>>16))%100

## Breaks up the skin of the masses into leaves: some of the outermost cells are left out
## (a hollow, the darker cells under it showing), some have a loose leaf out past them (a few
## of those clear of the crown), tops in the open are lit, cells under an overhang are shaded.
func _leaves() -> void:
	var skin: Array[Vector3i] = []
	for cell: Vector3i in cells:
		for direction: Vector3i in DIRECTIONS:
			if not cells.has(cell+direction):
				skin.append(cell)
				break
	var loose: Dictionary[Vector3i, Vector2i] = {}
	var hollows: Dictionary[Vector3i, bool] = {}
	for cell: Vector3i in skin:
		var roll: int = _roll(cell,1)
		if roll < 15:
			cells.erase(cell)
			_shades.erase(cell)
			hollows[cell] = true
			continue
		if roll >= 78:
			# A loose leaf: out through one of the cell's open sides, never straight down.
			var way: Vector3i = DIRECTIONS[_roll(cell,2)%6]
			if way == Vector3i.DOWN or cells.has(cell+way):
				continue
			var at: Vector3i = cell+way*(2 if roll >= 96 else 1)
			if not cells.has(at):
				loose[at] = _shades[cell]+Vector2i(0,1)
	for cell: Vector3i in loose:
		_shades[cell] = loose[cell]
	for cell: Vector3i in _shades:
		var shade: Vector2i = _shades[cell]
		if not loose.has(cell):
			# Under an overhang: open air over it, leaves again a little higher.
			var roofed: bool = false
			if not _shades.has(cell+Vector3i.UP):
				for rise: int in range(2,5):
					roofed = roofed or _shades.has(cell+Vector3i.UP*rise)
			var sunk: bool = false
			for direction: Vector3i in DIRECTIONS:
				sunk = sunk or hollows.has(cell+direction)
			if roofed or sunk:
				shade.y -= 1
			elif not _shades.has(cell+Vector3i.UP) and _roll(cell,3) < 45:
				shade.y += 1
		cells[cell] = _tone(shade)

## A palette's colour at `shade.y`; past its ends, one darker than its darkest, one lighter
## than its lightest.
func _tone(shade: Vector2i) -> Color:
	var palette: Array = _palettes[shade.x]
	if shade.y < 0:
		return Color(String(palette[0])).darkened(0.24)
	if shade.y >= palette.size():
		return Color(String(palette[palette.size()-1])).lightened(0.22)
	return Color(String(palette[shade.y]))

## The lighter half of every palette drawn with: the colours of the leaves a crown sheds.
func tones() -> PackedColorArray:
	var result := PackedColorArray()
	for palette: Array in _palettes:
		for shade: int in range(palette.size()/2,palette.size()):
			result.append(Color(String(palette[shade])))
	return result

func mesh() -> ArrayMesh:
	if form != "":
		_leaves()
	var step: float = _step()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	face_count = 0
	for cell: Vector3i in cells:
		for direction: Vector3i in DIRECTIONS:
			if cells.has(cell+direction):
				continue
			var normal := Vector3(direction)
			var tangent: Vector3 = Vector3.RIGHT if direction.y!=0 else Vector3.UP
			var across: Vector3 = normal.cross(tangent)
			var center: Vector3 = (Vector3(cell)+normal*0.5)*step
			var corners: Array[Vector3] = [center+(-tangent-across)*step*0.5,center+(tangent-across)*step*0.5,center+(tangent+across)*step*0.5,center+(-tangent+across)*step*0.5]
			surface.set_color(cells[cell].srgb_to_linear())
			surface.set_normal(normal)
			for index: int in [0,2,1,0,3,2]:
				surface.add_vertex(corners[index])
			face_count += 1
	return surface.commit()
