class_name VoxelLandmass
extends RefCounted

## A finite presentation footprint around authored terrain. It never defines
## walkability: the source TileMap and physical zones retain that authority.
const PATCH: int = 32
const TILE: int = 16
const DIRECTIONS: Array[Vector2i] = [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
## The first band of a side under the base: the foot begins here.
const FOOT: int = 5
var patches: Dictionary[Vector2i, bool] = {}
## Patches dropped for the open sea (`drop_water`): the slab shows no cut-away side toward them.
var sea: Dictionary[Vector2i, bool] = {}
var minimum_margin: float = 48.0
var maximum_margin: float = 112.0
var depth: float = 2.2
## Layout `edge`: "top", "bottom" and three "strata" colours (soil by default).
var colors: Dictionary = {}
var _contour := FastNoiseLite.new()

func build(source: Dictionary[Vector2i,String], required_rects: Array[Rect2], config: Dictionary) -> void:
	patches.clear()
	sea.clear()
	minimum_margin = maxf(16.0,float(config.get("minimum_margin",48.0)))
	maximum_margin = maxf(minimum_margin,float(config.get("maximum_margin",112.0)))
	depth = maxf(0.8,float(config.get("depth",2.2)))
	colors = config
	_contour.seed = 3927
	_contour.frequency = 0.009
	_contour.fractal_octaves = 2
	var required: Dictionary[Vector2i,bool] = {}
	for at: Vector2i in source:
		if source[at]!="boundary":
			required[_patch(Vector2(at))] = true
	for rect: Rect2 in required_rects:
		for y: int in range(floori(rect.position.y/PATCH),ceili(rect.end.y/PATCH)):
			for x: int in range(floori(rect.position.x/PATCH),ceili(rect.end.x/PATCH)):
				required[Vector2i(x,y)] = true
	var reach: int = ceili(maximum_margin/PATCH)+1
	var steps: Array[Vector2i] = []
	var gaps: Array[float] = []
	for y: int in range(-reach,reach+1):
		for x: int in range(-reach,reach+1):
			# Distance to the nearest required patch, not to its centre.
			var offset := Vector2(maxf(absf(x*PATCH)-PATCH*0.5,0),maxf(absf(y*PATCH)-PATCH*0.5,0))
			if offset.length()<=maximum_margin:
				steps.append(Vector2i(x,y))
				gaps.append(offset.length())
	var distances: Dictionary[Vector2i,float] = {}
	for core: Vector2i in required:
		for i: int in steps.size():
			var at: Vector2i = core+steps[i]
			if gaps[i]<distances.get(at,INF):
				distances[at] = gaps[i]
	for at: Vector2i in distances:
		var center: Vector2 = (Vector2(at)+Vector2.ONE*0.5)*PATCH
		var variation: float = clampf(0.5+_contour.get_noise_2dv(center)*1.5,0,1)
		var margin: float = lerpf(minimum_margin,maximum_margin,variation)
		if distances[at]<=margin:
			patches[at] = true

func _patch(at: Vector2) -> Vector2i:
	return Vector2i(floori(at.x/PATCH),floori(at.y/PATCH))

func contains(at: Vector2) -> bool:
	return patches.has(_patch(at))

func supports(at: Vector2, radius: float) -> bool:
	for y: int in range(floori((at.y-radius)/PATCH),floori((at.y+radius)/PATCH)+1):
		for x: int in range(floori((at.x-radius)/PATCH),floori((at.x+radius)/PATCH)+1):
			if not patches.has(Vector2i(x,y)):
				return false
	return true

func terrain(source: Dictionary[Vector2i,String]) -> Dictionary[Vector2i,String]:
	var result: Dictionary[Vector2i,String] = {}
	# Keep authored order so stone merging still follows the original map grid.
	for at: Vector2i in source:
		if contains(Vector2(at)):
			result[at] = source[at]
	for patch: Vector2i in patches:
		for y: int in 2:
			for x: int in 2:
				var at := patch*PATCH+Vector2i(x*TILE+8,y*TILE+8)
				if not result.has(at):
					result[at] = "boundary"
	return result

## Drops the patches all of whose cells are open sea (`water.open_sea`: water, or a pit with the
## sea at its foot): the sea runs on there with no slab under it, and the slab beside it shows
## no cut-away side toward it (the water's own banks and the cliff faces meet the sea).
func drop_water(cells: Dictionary[Vector2i,String], kinds: Array[String]) -> void:
	for patch: Vector2i in patches.keys():
		var dry: bool = false
		for cell: Vector2i in [patch*PATCH+Vector2i(8,8),patch*PATCH+Vector2i(24,8),patch*PATCH+Vector2i(8,24),patch*PATCH+Vector2i(24,24)]:
			dry = dry or not String(cells.get(cell,"")) in kinds
		if not dry:
			patches.erase(patch)
			sea[patch] = true
	# The open sea past the landmass too (cells no patch ever held): no soil face toward it either,
	# so the coast is the water's own bank or the cliff's face down to the sea, never a slab's side.
	for cell: Vector2i in cells:
		var spot: Vector2i = _patch(Vector2(cell))
		if patches.has(spot) or sea.has(spot) or not String(cells[cell]) in kinds:
			continue
		var open: bool = true
		for corner: Vector2i in [spot*PATCH+Vector2i(8,8),spot*PATCH+Vector2i(24,8),spot*PATCH+Vector2i(8,24),spot*PATCH+Vector2i(24,24)]:
			open = open and String(cells.get(corner,"")) in kinds
		if open:
			sea[spot] = true

## `holes`: sunken cells (a gorge) whose ground the base must not cover. The cut-away sides are in
## bands (DECISIONS「地图外面」): the turf's lip, a rim of the region's stone (`rim` of the edge's
## colours, else from its strata), three strata of earth; over them water stains and stones bedded
## in the earth ("LandmassWear"); under them a ragged, darker foot ("LandmassFoot") that the mist
## of VoxelOutside swallows.
func make_base(parent: Node3D, holes: Dictionary[Vector2i, bool] = {}) -> void:
	var surface := Quads.new()
	var wear := Quads.new()
	var foot := Quads.new()
	var top := Color(String(colors.get("top","6b7951")))
	var bottom := Color(String(colors.get("bottom","665e4b")))
	var strata: Array[Color] = []
	for strip: Variant in colors.get("strata",["8a805b","9b8966","786b54"]):
		strata.append(Color(String(strip)))
	var rim: Color = Color(String(colors["rim"])) if colors.has("rim") else strata[1].lerp(Color("a8a294"),0.55)
	var bands: Array[Color] = [top.darkened(0.16),rim,strata[0],strata[1],strata[2],strata[2].darkened(0.24),strata[2].darkened(0.42)]
	for patch: Vector2i in patches:
		var x: float = float(patch.x)
		var z: float = float(patch.y)
		var cut: bool = false
		for cell: Vector2i in [patch*PATCH+Vector2i(8,8),patch*PATCH+Vector2i(24,8),patch*PATCH+Vector2i(8,24),patch*PATCH+Vector2i(24,24)]:
			cut = cut or holes.has(cell)
		if not cut:
			_quad(surface,Vector3(x,-0.12,z),Vector3(x+1,-0.12,z),Vector3(x+1,-0.12,z+1),Vector3(x,-0.12,z+1),Vector3.UP,top)
		else:
			for cell: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
				if holes.has(patch*PATCH+cell*TILE+Vector2i(8,8)):
					continue
				var cx: float = x+cell.x*0.5
				var cz: float = z+cell.y*0.5
				_quad(surface,Vector3(cx,-0.12,cz),Vector3(cx+0.5,-0.12,cz),Vector3(cx+0.5,-0.12,cz+0.5),Vector3(cx,-0.12,cz+0.5),Vector3.UP,top)
		_quad(surface,Vector3(x,-depth,z),Vector3(x,-depth,z+1),Vector3(x+1,-depth,z+1),Vector3(x+1,-depth,z),Vector3.DOWN,bottom)
		for direction: Vector2i in DIRECTIONS:
			if patches.has(patch+direction) or sea.has(patch+direction):
				continue
			var normal := Vector3(direction.x,0,direction.y)
			var tangent := Vector3(-normal.z,0,normal.x)
			var center := Vector3(x+0.5,0,z+0.5)+normal*0.5
			var a: Vector3 = center-tangent*0.5
			var b: Vector3 = center+tangent*0.5
			var shade: float = _contour.get_noise_2d(x*58,z*58)
			# Where a pit lies past this side its own wall goes on down from the base: no foot there.
			var walled: bool = false
			for cell: Vector2i in [Vector2i(8,8),Vector2i(24,8),Vector2i(8,24),Vector2i(24,24)]:
				walled = walled or holes.has((patch+direction)*PATCH+cell)
			for band: int in FOOT if walled else bands.size():
				var top_a: Vector3 = a+Vector3.UP*_level(a,band)
				var top_b: Vector3 = b+Vector3.UP*_level(b,band)
				var low_a: Vector3 = a+Vector3.UP*_level(a,band+1)
				var low_b: Vector3 = b+Vector3.UP*_level(b,band+1)
				# The turf's lip and the rim keep their colour; the earth below is mottled patch by patch.
				var color: Color = bands[band] if band<2 else (bands[band].lightened(shade*0.12) if shade>0 else bands[band].darkened(-shade*0.14))
				_quad(surface if band<FOOT else foot,top_a,top_b,low_b,low_a,normal,color)
			_wear(wear,a,b,normal,tangent,strata[2],patch.x*127.1+patch.y*311.7+direction.x*74.7+direction.y*19.3)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	for part: Array in [["LandmassCutaway",surface],["LandmassWear",wear],["LandmassFoot",foot]]:
		if (part[1] as Quads).vertices.is_empty():
			continue
		var geometry := MeshInstance3D.new()
		geometry.name = part[0]
		geometry.mesh = (part[1] as Quads).commit()
		geometry.material_override = material
		parent.add_child(geometry)

## What the years left on one patch's side: dark runs of water from under the rim, and stones
## bedded in the earth, standing a little proud of it.
func _wear(surface: Quads, a: Vector3, b: Vector3, normal: Vector3, tangent: Vector3, earth: Color, key: float) -> void:
	for i: int in int(_roll(key,1.0)*2.6):
		var along: float = 0.12+_roll(key,2.0+i)*0.76
		var wide: float = 0.07+_roll(key,5.0+i)*0.09
		var from: float = _level(a,2)+0.02
		var to: float = maxf(from-0.7-_roll(key,8.0+i)*1.7,-depth)
		var at: Vector3 = a.lerp(b,clampf(along,wide+0.02,0.98-wide))+normal*0.012
		_quad(surface,at-tangent*wide+Vector3.UP*from,at+tangent*wide+Vector3.UP*from,at+tangent*wide*0.6+Vector3.UP*to,at-tangent*wide*0.6+Vector3.UP*to,normal,earth.darkened(0.40))
	for i: int in int(_roll(key,11.0)*2.4):
		var along: float = 0.16+_roll(key,12.0+i)*0.68
		var size := Vector2(0.16+_roll(key,15.0+i)*0.22,0.12+_roll(key,18.0+i)*0.16)
		# Under the rim and inside the base, whatever the depth.
		var height: float = clampf(-0.75-_roll(key,21.0+i)*maxf(depth-1.0,0.0),-depth+size.y*0.5+0.05,_level(a,2)-size.y*0.5-0.03)
		along = clampf(along,size.x*0.5+0.03,0.97-size.x*0.5)
		var stone: Color = Color("8f8b80").lerp(Color("6f6a60"),_roll(key,24.0+i))
		if colors.has("inclusions"):
			stone = Color(String(colors["inclusions"])).lerp(earth,_roll(key,24.0+i))
		var centre: Vector3 = a.lerp(b,along)+Vector3.UP*height
		var out: Vector3 = normal*0.07
		var left: Vector3 = tangent*size.x*0.5
		var up: Vector3 = Vector3.UP*size.y*0.5
		_quad(surface,centre-left+up+out,centre+left+up+out,centre+left-up+out,centre-left-up+out,normal,stone)
		_quad(surface,centre-left+up,centre+left+up,centre+left+up+out,centre-left+up+out,Vector3.UP,stone.lightened(0.16))
		_quad(surface,centre-left+up,centre-left+up+out,centre-left-up+out,centre-left-up,-tangent,stone.darkened(0.12))
		_quad(surface,centre+left+up+out,centre+left+up,centre+left-up,centre+left-up+out,tangent,stone.darkened(0.12))

## Where a side's band begins at `at`: the turf's lip, the rim, three strata (their two inner
## heights wander, the same at shared corners so the base stays watertight), then, under the base
## (FOOT on), the foot's two ragged steps.
func _level(at: Vector3, band: int) -> float:
	match band:
		0:
			return -0.12
		1:
			return -minf(0.22,depth*0.2)
		2:
			return -minf(0.52,depth*0.3)
		3, 4:
			# Between the rim's foot and the base, in order whatever the depth.
			return lerpf(-minf(0.52,depth*0.3),-depth,(0.16 if band==3 else 0.58)+_contour.get_noise_2d(at.x*46,at.z*46)*0.09)
		FOOT:
			return -depth
		6:
			return -depth-0.5-snappedf((0.5+_contour.get_noise_2d(at.x*31+90,at.z*31)*0.5)*1.0,0.5)
	return -depth-1.5-snappedf((0.5+_contour.get_noise_2d(at.x*23,at.z*23+50)*0.5)*1.5,0.5)

func _roll(key: float, salt: float) -> float:
	return fposmod(sin(key*0.731+salt*12.9898)*43758.5453,1.0)

func _quad(surface: Quads, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color) -> void:
	var linear: Color = color.srgb_to_linear()
	if (c-a).cross(b-a).dot(normal)>0:
		surface.vertices.append_array(PackedVector3Array([a,b,c,a,c,d]))
	else:
		surface.vertices.append_array(PackedVector3Array([a,c,b,a,d,c]))
	for corner: int in 6:
		surface.normals.append(normal)
		surface.colors.append(linear)

## The landmass's triangles, added as arrays: SurfaceTool is many calls per corner.
class Quads:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	func commit() -> ArrayMesh:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return mesh
