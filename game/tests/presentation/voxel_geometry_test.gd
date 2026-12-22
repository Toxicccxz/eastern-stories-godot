extends RefCounted

func run_all(_tree: SceneTree) -> Dictionary:
	var failures: Array[String] = []
	var union := VoxelCellSurface.new()
	union.cells[Vector3i.ZERO] = Color.RED
	union.cells[Vector3i.RIGHT] = Color.GREEN
	var mesh: ArrayMesh = union.mesh()
	if union.face_count!=10:
		failures.append("adjacent differently coloured leaves must not retain their shared faces")
	var arrays: Array = mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var correct_winding: bool = true
	for i: int in range(0,vertices.size(),3):
		correct_winding = correct_winding and (vertices[i+2]-vertices[i]).cross(vertices[i+1]-vertices[i]).dot(normals[i])>0
	if not correct_winding:
		failures.append("union faces must face outward for opaque and shadow rendering")
	var canopy := VoxelCellSurface.new()
	canopy.ellipsoid(Vector3(0,2,0),Vector3.ONE,["54885a","8aaa68"],71)
	canopy.mesh()
	var original_faces: int = canopy.face_count
	canopy.ellipsoid(Vector3(0,2,0),Vector3.ONE,["cf8bab","eeb3c7"],71)
	canopy.mesh()
	if canopy.face_count!=original_faces:
		failures.append("overlapping crowns must overwrite occupancy instead of duplicating coplanar surfaces")
	var land := VoxelLandmass.new()
	var source: Dictionary[Vector2i,String] = {
		Vector2i(-24,-24):"grass",Vector2i(8,8):"street",
		Vector2i(800,800):"boundary",Vector2i(8,984):"path"}
	var required: Array[Rect2] = [Rect2(-128,-64,96,64)]
	land.build(source,required,{})
	var terrain: Dictionary[Vector2i,String] = land.terrain(source)
	if terrain.get(Vector2i(-24,-24))!="grass" or terrain.get(Vector2i(8,984))!="path" or not land.supports(Vector2(-80,-32),20):
		failures.append("authored terrain and building footprints stay supported, including negative coordinates")
	if land.contains(Vector2(8,480)) or land.contains(Vector2(800,800)) or terrain.has(Vector2i(800,800)):
		failures.append("unrelated scenery cannot fill the entire bounds between distant map sections")
	var finite: bool = true
	for cell: Vector2i in land.patches:
		var center: Vector2 = (Vector2(cell)+Vector2.ONE*0.5)*32
		finite = finite and (Rect2(-272,-208,448,384).has_point(center) or Rect2(-128,832,288,288).has_point(center))
	if not finite:
		failures.append("the scenery extension must stay within its bounded shoulder")
	var holder := Node3D.new()
	land.make_base(holder)
	var base := holder.get_child(0) as MeshInstance3D
	var base_arrays: Array = base.mesh.surface_get_arrays(0)
	var positions: PackedVector3Array = base_arrays[Mesh.ARRAY_VERTEX]
	var base_normals: PackedVector3Array = base_arrays[Mesh.ARRAY_NORMAL]
	var edges: Dictionary[String,int] = {}
	var base_winding: bool = true
	for i: int in range(0,positions.size(),3):
		base_winding = base_winding and (positions[i+2]-positions[i]).cross(positions[i+1]-positions[i]).dot(base_normals[i])>0
		for j: int in 3:
			var a: String = str(positions[i+j])
			var b: String = str(positions[i+(j+1)%3])
			var key: String = a+"/"+b if a<b else b+"/"+a
			edges[key] = edges.get(key,0)+1
	var closed: bool = true
	for count: int in edges.values():
		closed = closed and count==2
	if not closed or not base_winding:
		failures.append("the irregular soil base must be closed and face outward, including its stepped corners")
	holder.free()
	# 大石板: a whole 6×4-cell square is laid at once from any of its cells, every cell once,
	# round a doorway's footprint; the stones are long (several cells), not cobbles.
	var ground := VoxelGround.new()
	ground.shapes = preload("res://presentation/voxel/props/voxel_shapes.gd").new()
	ground.parent = Node3D.new()
	ground.rng = RandomNumberGenerator.new()
	ground.rng.seed = 3
	ground.noise = FastNoiseLite.new()
	ground.footprints = [Rect2(64,48,16,16)]
	var square: Dictionary[Vector2i,String] = {}
	for y: int in 4:
		for x: int in 6:
			square[Vector2i(8+x*16,8+y*16)] = "town_ground"
	var painted: Dictionary[Vector2i,bool] = {}
	ground.slabs(Vector2i(40,40),square,painted,{"lengths":[2,3],"depths":[1,2],"sunk":0.0,"broken":0.0})
	var beds: int = 0
	for entry: Dictionary in ground.shapes.batches.values():
		beds += (entry.get("transforms",[]) as Array).size() if String(entry.get("color","")) == "6f6c5e" else 0
	if painted.size()!=23 or painted.has(Vector2i(72,56)) or beds<6 or beds>14:
		failures.append("old slabs cover the stretch once, round the doorway, in long stones: %d cells, %d stones" % [painted.size(),beds])
	# Where the slabs meet another style (the 官道's 青石板), neither runs its stones into the other.
	var slab_style: Dictionary = {"style":"slabs","size":[3,2]}
	var road_style: Dictionary = {"style":"paving"}
	ground.style_at = func(cell: Vector2i, _kind: String) -> Dictionary: return slab_style if cell.x>=56 else road_style
	ground.rng.seed = 7
	var seam_ok: bool = true
	for road_first: bool in [true,false]:
		var laid: Dictionary[Vector2i,bool] = {}
		for pass_road: bool in [road_first,not road_first]:
			for cell: Vector2i in square.keys():
				if laid.has(cell) or (cell.x<56)!=pass_road:
					continue
				var before: Array = laid.keys()
				if pass_road:
					ground.paving(cell,square,laid,road_style)
				else:
					ground.slabs(cell,square,laid,slab_style)
				for done: Vector2i in laid:
					if not done in before:
						seam_ok = seam_ok and (done.x<56)==pass_road
	if not seam_ok:
		failures.append("slabs and other paving stop at the line between their styles")
	# The eaves course occupies a single row, with the flags stopping at each lip.
	ground.shapes = preload("res://presentation/voxel/props/voxel_shapes.gd").new()
	ground.style_at = Callable()
	var courses: Dictionary[Vector2i,bool] = {}
	ground.slabs(Vector2i(40,40),square,courses,{"hewn":true,"drain":["2e4547","516362","677776","798941"]})
	var hewn_boxes := true
	var flag_heights: Dictionary = {}
	var mortar: Dictionary[Vector2,Transform3D] = {}
	var flags: Array[Transform3D] = []
	var drip_cells: Array[Vector2i] = []
	for entry: Dictionary in ground.shapes.batches.values():
		hewn_boxes = hewn_boxes and entry["mesh"]==ground.shapes.cube
		for pose: Transform3D in entry["transforms"]:
			hewn_boxes = hewn_boxes and pose.basis==Basis.from_scale(pose.basis.get_scale())
			if entry["color"]=="6f6c5e":
				mortar[Vector2(pose.origin.x,pose.origin.z)] = pose
			if is_equal_approx(pose.basis.y.y,0.09):
				flags.append(pose)
				flag_heights[roundi(pose.origin.y*1000)] = true
			if entry["color"]=="2e4547":
				drip_cells.append(Vector2i(roundi(pose.origin.x*32),roundi(pose.origin.z*32)))
	if courses!=painted or not hewn_boxes or drip_cells.size()!=2 or not drip_cells.has(Vector2i(40,56)) or not drip_cells.has(Vector2i(72,24)):
		failures.append("hewn flags and recessed drains fill the same floor in axis-aligned blocks: %s" % [drip_cells])
	if flag_heights.size()<3:
		failures.append("cut flagstones settle at different heights")
	# Each extra box gets a separate weathered rim. One face per bed, seated in it.
	if flags.size()!=mortar.size():
		failures.append("hewn flags have one continuous surface per mortar bed")
	for flag: Transform3D in flags:
		var center := Vector2(flag.origin.x,flag.origin.z)
		if not mortar.has(center):
			failures.append("hewn flags stay centered over their beds")
			break
		var bed := mortar[center]
		mortar.erase(center)
		if flag.origin.y-flag.basis.y.y*0.5>bed.origin.y+bed.basis.y.y*0.5:
			failures.append("even the highest hewn flag must touch the mortar")
			break
	_check_courses(ground,square,failures,true)
	_check_courses(ground,square,failures,false)
	_check_old_flags(ground,failures)
	_check_rough_flags(ground,square,failures)
	_check_rough_scale(ground,failures)
	# Switching from loose gravel to packed dirt must not move any later scenery.
	var soil_levels: Dictionary = {}
	var gravel_state: int = 0
	for packed: bool in [false,true]:
		ground.shapes = preload("res://presentation/voxel/props/voxel_shapes.gd").new()
		ground.rng.seed = 7
		for cell: Vector2i in square:
			if not ground.covered(cell):
				ground.scree(cell,ground._point(cell),["765433","9c8348","bd9864"],0.0,{"packed":packed},square)
		if not packed:
			gravel_state = ground.rng.state
	if ground.rng.state!=gravel_state:
		failures.append("packed and loose road surfaces must leave the same scenery random stream")
	var all_boxes := true
	for entry: Dictionary in ground.shapes.batches.values():
		all_boxes = all_boxes and entry["mesh"]==ground.shapes.cube
		for pose: Transform3D in entry["transforms"]:
			all_boxes = all_boxes and pose.basis==Basis.from_scale(pose.basis.get_scale())
			if is_equal_approx(pose.basis.y.y,0.12):
				soil_levels[roundi((pose.origin.y+pose.basis.y.y/2)*1000)] = true
	if not all_boxes or soil_levels.size()<2:
		failures.append("the dirt road and its chips use square faces with a stepped surface")
	# A grass verge on one side, a blocked plot on the other. Adding the
	# verge must neither cover that plot nor change later scenery.
	var lane: Dictionary[Vector2i,String] = {Vector2i(40,56):"grass",Vector2i(56,56):"path",Vector2i(72,56):"grass"}
	var road_cell := Vector2i(56,56)
	var road_rng: int = 0
	for verge: Array in [[],["5b7635"]]:
		ground.shapes = preload("res://presentation/voxel/props/voxel_shapes.gd").new()
		ground.rng.seed = 21
		ground.scree(road_cell,ground._point(road_cell),["765433","9c8348"],0.0,{"packed":true,"verge":verge,"gravel":0.0,"stones":0.0},lane)
		if verge.is_empty():
			road_rng = ground.rng.state
	var fringe: int = 0
	var west_only := true
	for entry: Dictionary in ground.shapes.batches.values():
		for pose: Transform3D in entry["transforms"]:
			if is_equal_approx(pose.basis.y.y,0.066):
				fringe += 1
				west_only = west_only and pose.origin.x<ground._point(road_cell).x and pose.basis==Basis.from_scale(pose.basis.get_scale())
	if fringe==0 or not west_only or road_rng!=ground.rng.state:
		failures.append("turf steps into the road only along open grass and preserves scenery draws")
	_check_soil(ground,square,failures)
	ground.parent.free()
	# Seams between road surfaces wander within two cells either side; a one-cell rut keeps its line.
	var geometry := VoxelMapGeometry.new()
	geometry.seam_noise.seed = 3511
	geometry.seam_noise.frequency = 0.03
	var road: Dictionary[Vector2i,String] = {}
	for y: int in 24:
		for x: int in 24:
			road[Vector2i(8+x*16,8+y*16)] = "street" if x < 12 else "path"
	for y: int in 24:
		road[Vector2i(8+4*16,8+y*16)] = "riverbank"
	var original: Dictionary[Vector2i,String] = road.duplicate()
	geometry._fray_seams(road)
	var into_path: int = 0
	var into_street: int = 0
	var far: int = 0
	var rut: int = 0
	for cell: Vector2i in road:
		var column: int = (cell.x-8)/16
		if road[cell] != original[cell]:
			into_path += 1 if original[cell] == "street" and column != 4 else 0
			into_street += 1 if original[cell] == "path" else 0
			far += 1 if column < 9 or column > 14 else 0
			rut += 1 if column in [3,4,5] else 0
	if into_path < 4 or into_street < 4 or far > 0 or rut > 0:
		failures.append("the street/path seam interlocks within two cells (%d into the path, %d into the street, %d too far) and the rut stays (%d)" % [into_path,into_street,far,rut])
	geometry.indoor = true
	geometry.ground_styles = {"floor_shop":{"style":"slabs"},"floor_yard":{"style":"slabs"}}
	var floors: Dictionary[Vector2i,String] = {
			Vector2i(-8,8):"boundary",Vector2i(8,8):"blocked",Vector2i(24,8):"floor_shop",
			Vector2i(8,88):"floor_yard",Vector2i(24,88):"blocked"}
	geometry._ground_under_blocks(floors)
	if floors[Vector2i(8,8)]!="floor_shop" or floors[Vector2i(24,88)]!="floor_yard":
		failures.append("the counter and the cart take their own room's stone, never the outside boundary")
	geometry.life.geometry = geometry
	geometry.ground = VoxelGround.new()
	var track: Dictionary[Vector2i,bool] = {Vector2i(8,8):true}
	var polish: Dictionary[Vector2i,float] = {Vector2i(8,8):1.0}
	var room_rng := RandomNumberGenerator.new()
	room_rng.seed = 19
	var test_room := {"rng":room_rng,"life":{"grime":0.0,"cobwebs":0.0}}
	geometry.ground_styles["floor_shop"]["bed"] = "262532"
	geometry.life._floor(test_room,track,floors,polish,[])
	var bedded := false
	for batch: Dictionary in geometry.shapes.batches.values():
		for mark: Transform3D in batch["transforms"]:
			bedded = mark.origin.y<0.0 and mark.origin.y-mark.basis.y.y*0.5<=-0.015 and Color(batch["color"]).v<0.3
	if not bedded:
		failures.append("a polished path cannot show pale board-coloured strips through stone joints")
	geometry.free()
	# Trees in clumps: of each spacing cluster's cells one is chosen by the cluster's place, the
	# same every time and not always in its first row; the roll is shaded by a slow noise, so a
	# wood of chance 1 still has clearings, and none once the shading is off.
	var planter := VoxelMapGeometry.new()
	planter.flora = {"tree_chance":1.0}
	var sites: Dictionary = {}
	for cy: int in 30:
		for cx: int in 30:
			var cluster := Vector3i(cx,cy,64)
			sites[cluster] = []
			for y: int in 4:
				for x: int in 4:
					(sites[cluster] as Array).append(Vector2i(cx*64+8+x*16,cy*64+8+y*16))
	var first: Dictionary = planter._tree_sites(sites)
	var again: Dictionary = planter._tree_sites(sites)
	var top_row: int = 0
	var same: bool = first.size()==again.size()
	for cluster: Vector3i in first:
		top_row += 1 if (first[cluster] as Vector2i).y == cluster.y*64+8 else 0
		same = same and again.get(cluster)==first[cluster]
	if not same or first.size() < 360 or first.size() > 870 or top_row == 0 or top_row*2 > first.size():
		failures.append("tree sites repeat exactly, leave clearings (%d of 900 planted) and spread over the cluster's rows (%d in the first)" % [first.size(),top_row])
	planter.flora = {"tree_chance":1.0,"grove_contrast":0.0}
	if planter._tree_sites(sites).size() != 900:
		failures.append("without grove contrast every cluster of a chance-1 wood gets its tree")
	planter.free()
	# Every region's outdoor maps have, under their region's flora.json, four or more grass and
	# flower colours (the foliage indexes them) and crown colours for every species their tree
	# lists name, so the code's own greens are only a fallback.
	var thin: Array[String] = []
	for region: String in DirAccess.get_directories_at("res://data"):
		var dir: String = "res://data/%s/voxel" % region
		if not DirAccess.dir_exists_absolute(dir):
			continue
		if not FileAccess.file_exists(dir+"/flora.json"):
			thin.append(region+": no flora.json")
			continue
		var defaults: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir+"/flora.json"))
		for file: String in DirAccess.get_files_at(dir):
			if file in ["flora.json","light.json"]:
				continue
			var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir+"/"+file))
			if layout.get("indoor",false) and not layout.get("courtyard",false):
				continue
			var merged: Dictionary = VoxelMapGeometry.merge_flora(defaults,layout.get("flora",{}))
			if merged.get("grass_colors",[]).size() < 4 or merged.get("flower_colors",[]).size() < 4:
				thin.append("%s/%s: grass or flower colours" % [region,file])
			var parts: Array = [merged]+merged.get("areas",[])+(merged.get("zones",{}) as Dictionary).values()
			for part: Dictionary in parts:
				var local: Dictionary = VoxelMapGeometry.merge_flora(merged,part)
				var named: Array = part.get("tree_types",[])+part.get("cliff_tree_types",[])
				for band: Dictionary in part.get("bands",[]):
					named.append_array(band.get("types",[]))
				for species: String in named:
					if species != "dead" and not local.get("crown_colors",{}).has(species):
						thin.append("%s/%s: no crown colours for %s" % [region,file,species])
	if not thin.is_empty():
		failures.append("every outdoor map has its region's full flora: %s" % [thin])
	# A prop varies by where it stands, the same every build: two stone lanterns at one spot
	# draw alike, at another spot not.
	var garden: RefCounted = preload("res://presentation/voxel/props/voxel_garden.gd").new()
	var forms: Array[String] = []
	for spot: Vector3 in [Vector3(4,0,6),Vector3(4,0,6),Vector3(9,0,2)]:
		var into: RefCounted = preload("res://presentation/voxel/props/voxel_shapes.gd").new()
		garden.rng = RandomNumberGenerator.new()
		garden.rng.seed = 5
		var stand := Node3D.new()
		stand.position = spot
		garden.draw(into,stand,{"kind":"stone_lantern"},0.5,0.5)
		var form: Array[String] = []
		for entry: Dictionary in into.batches.values():
			for transform: Transform3D in entry["transforms"]:
				form.append(String(entry["color"])+str(transform))
		form.sort()
		forms.append(",".join(form)+str(stand.rotation))
		stand.free()
	if forms[0] != forms[1] or forms[1] == forms[2]:
		failures.append("a stone lantern's variations follow its place: alike at one spot, unlike at another")
	# A building's facade keys (三镇立面分化): a house written without them draws as it did before
	# they existed (its forms pinned); each of them adds or recolours forms, the same every build.
	var house: Dictionary = {"wall":"c8c4b8","roof":"5c6468","timber":"6a4a38","construction":"plaster","height":3.2,"roof_form":"gable","rise":1.2,"porch":"tiled","goods":"none","lanterns":false,"bay":5}
	var stage := Node3D.new()
	_tree.root.add_child(stage)
	# A house built with its door at `door`; returns its forms, their colours and where its wall
	# hangings went (and which it had no room for).
	var built_at: Callable = func(data: Dictionary, door: Vector3) -> Array:
		var into: RefCounted = preload("res://presentation/voxel/props/voxel_shapes.gd").new()
		var architecture: RefCounted = preload("res://presentation/voxel/props/voxel_architecture.gd").new()
		var site := Node3D.new()
		stage.add_child(site)
		architecture.shapes = into
		architecture.parent = site
		architecture.rng = RandomNumberGenerator.new()
		architecture.rng.seed = 11
		architecture.noise = FastNoiseLite.new()
		architecture.build(Vector3(20,0,12),6.0,5.0,data,[door] as Array[Vector3])
		var colours: Dictionary = {}
		var count: int = 0
		var top: float = 0.0
		for entry: Dictionary in into.batches.values():
			count += entry["transforms"].size()
			colours[entry["color"]] = true
			for transform: Transform3D in entry["transforms"]:
				top = maxf(top,transform.origin.y)
		var curved_roofs := site.find_children("PanTiles*","MeshInstance3D",true,false).size()
		site.queue_free()
		return [count,colours,architecture.facade.placed,architecture.facade.unknown,top,curved_roofs]
	var built: Callable = func(data: Dictionary) -> Array: return built_at.call(data,Vector3(0,0,2.5))
	var plain: Array = built.call(house)
	var twice: Array = built.call(house)
	if plain[0] != 697 or twice[0] != plain[0]:
		failures.append("a house written without the facade keys draws its %d forms as before" % plain[0])
	# The same footprint and tile colour give different silhouettes even at a distance.
	var pan := house.merged({"stepped_tiles":true,"roof_tiles":"pan_tiles","porch":"none"},true)
	var ridge: Array = built.call(pan)
	var porch: Array = built.call(pan.merged({"porch":"tiled","worn":0.3,"worn_colors":[]},true))
	if porch[0]<=ridge[0] or porch[5]!=0:
		failures.append("a tiled entrance must inherit the solid courses of the main roof")
	var roll: Array = built.call(pan.merged({"roof_form":"juanpeng"},true))
	var steps: Array = built.call(pan.merged({"roof_form":"fire_gable","overhang":0.19},true))
	var vent: Array = built.call(pan.merged({"roof_form":"vented_gable"},true))
	if roll[4] >= ridge[4] or steps[4] <= ridge[4] or vent[4] <= steps[4]:
		failures.append("卷棚 has no ridge cap, the fire wall clears the ridge, the smoke hood stands taller still")
	var temple := house.merged({"stepped_tiles":true,"roof_tiles":"swept_slate","roof_form":"xieshan","porch":"none"},true)
	var bare_roof: Array = built.call(temple)
	var ornamented_roof: Array = built.call(temple.merged({"ridge_ends":"876d46","ridge_beasts":{"count":3,"color":"85714c"}}))
	if ornamented_roof[0] != bare_roof[0]+18 or not ornamented_roof[1].has("876d46") or not ornamented_roof[1].has("85714c"):
		failures.append("a stepped temple roof keeps both curled finials and six small ridge beasts")
	# Check just the roof. A door or a hanging flag elsewhere can quite properly tilt.
	for style: String in ["gable","juanpeng","fire_gable","vented_gable","hip","xieshan","shed","saltbox","pyramid","thatch"]:
		var builder := VoxelArchitecture.new()
		builder.shapes = preload("res://presentation/voxel/props/voxel_shapes.gd").new()
		var roof_site := Node3D.new()
		stage.add_child(roof_site)
		var spec: Dictionary = temple if style in ["hip","xieshan","shed"] else pan
		if style in ["saltbox","pyramid"]:
			spec = pan.merged({"roof_tiles":"slate","slates":["617e75","798879"]},true)
		elif style=="thatch":
			spec = pan.merged({"roof_tiles":"thatch","straw":["b28042"],"holes":0.2},true)
		builder._roof(roof_site,Vector3.ZERO,6.0,5.0,3.2,spec.merged({"roof_form":"gable" if style=="thatch" else style},true))
		var square_tiles := roof_site.find_children("*","MeshInstance3D",true,false).is_empty()
		var levels: Dictionary = {}
		var highest := Vector3.ZERO
		var broad_lap := false
		var rolled_mouth := false
		var eave_z := (5.0+float(spec.get("overhang",0.7)))*0.5
		for batch: Dictionary in builder.shapes.batches.values():
			for pose: Transform3D in batch["transforms"]:
				if pose.origin.y>highest.y:
					highest = pose.origin
				square_tiles = square_tiles and pose.basis.is_equal_approx(Basis.from_scale(pose.basis.get_scale()))
				if is_equal_approx(pose.origin.y-pose.basis.y.y/2,3.2):
					levels[roundi(pose.basis.y.y*100)] = true
				# Sample the foot of the front slope, clear of ridge and hip caps.
				if absf(pose.origin.x)<1.0 and pose.origin.z>eave_z*0.6 and pose.origin.y>3.2:
					var tile := pose.basis.get_scale()
					if tile.y<0.15 and tile.z>0.2 and tile.x>1.5*tile.z:
						broad_lap = true
					if pose.origin.z>eave_z and tile.y>0.14 and tile.x>tile.z:
						rolled_mouth = true
		if not square_tiles or levels.size()<4:
			failures.append("%s: solid, axis-aligned courses must step up from the eaves" % style)
		if spec["roof_tiles"]=="swept_slate" and (not broad_lap or rolled_mouth):
			failures.append("%s: broad thin slates overlap at the eave" % style)
		if spec["roof_tiles"]=="pan_tiles" and (not rolled_mouth or broad_lap):
			failures.append("%s: the rolled mouths of the 筒瓦 project beyond the eave" % style)
		if style=="saltbox" and highest.z<=0.5:
			failures.append("the ridge of the asymmetric roof must leave a longer slope in front")
		roof_site.free()
	var worn: Array = built.call(house.merged({"worn":0.3,"worn_colors":["8e9088","7a8a6a"]}))
	if worn[0] != plain[0] or not worn[1].has("8e9088") or not worn[1].has("7a8a6a"):
		failures.append("`worn` recolours a share of the tiles pale and mossy without adding forms")
	var beasts: Array = built.call(house.merged({"ridge_beasts":{"count":3,"color":"3e3f3a"}}))
	var xieshan: Array = built.call(house.merged({"roof_form":"xieshan"},true))
	var peeled: Array = built.call(house.merged({"whitewash":0.5,"peel":["9a8a78"]}))
	var dado: Array = built.call(house.merged({"wall_bands":{"color":"6b6e66","height":1.0}}))
	if beasts[0] != plain[0]+12 or not beasts[1].has("3e3f3a"):
		failures.append("`ridge_beasts` sits a file of three beasts at each end of the ridge (%d forms over %d)" % [beasts[0],plain[0]])
	if xieshan[0] == plain[0] or not xieshan[1].has("6a4a38"):
		failures.append("歇山: a gable over a hip, its 山花 walls set in from the ends (%d forms over %d)" % [xieshan[0],plain[0]])
	if peeled[0] <= plain[0] or not peeled[1].has("9a8a78") or dado[0] <= plain[0] or not dado[1].has("6b6e66"):
		failures.append("`whitewash` peels to the brick under it and `wall_bands` paints a dado along the foot of the wall")
	# 雪亭镇立面 (voxel_facade.gd): each detail key adds its own forms, the same on every build;
	# the house without them keeps its pinned count above.
	var details: Dictionary = {"damp":{"height":0.7},"stains":1.0,"patches":1.0,"cracks":1.0,"foot_weeds":1.0,"notices":1.0,
		"soot":{"eaves":1.0,"door":true},"windows":{"style":"propped","share":1.0,"sill":"pots","sill_share":1.0},"eave_tiles":true,
		"ridge_tips":true,"roof_weeds":1.0,"couplets":{"lintel":true},"steps":{"count":2},"door_stones":{"kind":"drum"},
		"blade_sign":{"text":"药"},"door_glow":{},"wall_hangings":[{"kind":"string_hang","wall":"south","at":0.9},{"kind":"broom","wall":"east","at":0.5}]}
	var bare: Array[String] = []
	for key: String in details:
		var once: Array = built.call(house.merged({key:details[key]}))
		var twice_built: Array = built.call(house.merged({key:details[key]}))
		if once[0] <= plain[0] or once[0] != twice_built[0]:
			bare.append("%s (%d forms, again %d)" % [key,once[0],twice_built[0]])
	var shutters: Array = built.call(house.merged({"windows":{"style":"shutters","share":1.0}}))
	var shut: Array = built.call(house.merged({"doorway":"shut"}))
	var papered: Array = built.call(house.merged({"doorway":"shut","door_paper":{"kind":"gods"}}))
	if not bare.is_empty() or shutters[0] <= plain[0] or papered[0] <= shut[0]:
		failures.append("every facade detail adds its forms, the same every build: %s" % [bare])
	# A share of 0 draws nothing.
	var none: Array = built.call(house.merged({"damp":{"height":0.7,"share":0.0},"stains":0.0}))
	if none[0] != plain[0]:
		failures.append("a share of 0 draws nothing (%d forms over %d)" % [none[0],plain[0]])
	# Nothing is drawn on a face turned north (both views look from the south): a string of
	# chillies on the south wall adds forms, the same on the north wall none; the couplets and
	# steps of a door in the north wall none either. Two strings asked for one spot hang on two
	# panels, and a wall with no room for a thing says so.
	var wide_bays: Dictionary = house.merged({"bay":6},true)
	var bays: Array = built.call(wide_bays)
	var south: Array = built.call(wide_bays.merged({"wall_hangings":[{"kind":"string_hang","wall":"south","at":0.9}]}))
	var north: Array = built.call(wide_bays.merged({"wall_hangings":[{"kind":"string_hang","wall":"north","at":0.9}]}))
	var pair: Array = built.call(wide_bays.merged({"wall_hangings":[{"kind":"string_hang","wall":"south","at":0.9},{"kind":"string_hang","wall":"south","at":0.9}]}))
	var crowded: Array = built.call(house.merged({"bay":1,"wall_hangings":[{"kind":"string_hang","wall":"south","at":0.9}]},true))
	var back_door: Array = built_at.call(wide_bays,Vector3(0,0,-2.5))
	var back_dressed: Array = built_at.call(wide_bays.merged({"couplets":{"lintel":true},"steps":{"count":2}}),Vector3(0,0,-2.5))
	if south[0] <= bays[0] or north[0] != bays[0] or back_dressed[0] != back_door[0]:
		failures.append("a hanging on the south wall shows (%d forms over %d), on the north wall none (%d), nor a north door's dressing (%d over %d)" % [south[0],bays[0],north[0],back_dressed[0],back_door[0]])
	if (pair[2] as Array).size() != 2 or pair[2][0] == pair[2][1] or (crowded[3] as Array).is_empty():
		failures.append("two hangings take two panels (%s); a wall without room says so (%s)" % [pair[2],crowded[3]])
	# 绮云镇立面: the dyed cloth and the butcher's ox head hang on a wall like the household's
	# things; a wide thing takes its neighbours' panels, so the next one hangs clear of it.
	var cloth: Array = built.call(wide_bays.merged({"wall_hangings":[{"kind":"dyed_cloth","wall":"east","at":0.5},{"kind":"ox_head","wall":"south","at":0.2}]}))
	var wide: Array = built.call(wide_bays.merged({"wall_hangings":[{"kind":"notices","wall":"south","at":0.5,"width":1.2},{"kind":"broom","wall":"south","at":0.5}]}))
	var apart: bool = (wide[2] as Array).size() == 2 and absi(int(String(wide[2][0]).substr(5))-int(String(wide[2][1]).substr(5))) >= 2
	# A wide thing never lies across a post: asked for on the post at panel 6 (bay 6) of the east
	# wall, the 1.2-wide board (two panels) moves until neither of its panels is the post's.
	var over_post: Array = built.call(wide_bays.merged({"wall_hangings":[{"kind":"notices","wall":"east","at":0.5,"width":1.2}]}))
	var off_post: bool = false
	if (over_post[2] as Array).size() == 1:
		var middle: int = int(String(over_post[2][0]).substr(4))
		off_post = middle%6 != 0 and (middle+1)%6 != 0
	if cloth[0] <= bays[0] or not (cloth[3] as Array).is_empty() or (cloth[2] as Array).size() != 2 or not apart or not off_post:
		failures.append("the dyed cloth and ox head hang on the walls (%s, unknown %s); a broom asked for under a wide board hangs two panels off (%s); a wide board lies across no post (%s)" % [cloth[2],cloth[3],wide[2],over_post[2]])
	# 番坊立面: the glass merchant's bead strings (a few beads glowing) and the coppersmith's wares
	# hang on a wall like the rest, the same every build.
	var wares: Array = built.call(wide_bays.merged({"wall_hangings":[{"kind":"bead_strings","wall":"south","at":0.15},{"kind":"copper_wares","wall":"south","at":0.85}]}))
	var wares_again: Array = built.call(wide_bays.merged({"wall_hangings":[{"kind":"bead_strings","wall":"south","at":0.15},{"kind":"copper_wares","wall":"south","at":0.85}]}))
	var glowing: bool = false
	for colour: String in wares[1]:
		glowing = glowing or colour.ends_with(":glow")
	if wares[0] <= bays[0]+20 or wares[0] != wares_again[0] or not (wares[3] as Array).is_empty() or (wares[2] as Array).size() != 2 or not glowing:
		failures.append("bead strings and copper wares hang on the wall (%d forms over %d, placed %s, unknown %s, glowing %s)" % [wares[0],bays[0],wares[2],wares[3],glowing])
	# A 幌杆 (voxel_fixtures.gd `pole_banner`, a layout look) stands its banner over any roof.
	var fixtures: RefCounted = preload("res://presentation/voxel/props/voxel_fixtures.gd").new()
	var pole_forms: RefCounted = preload("res://presentation/voxel/props/voxel_shapes.gd").new()
	var pole := Node3D.new()
	stage.add_child(pole)
	fixtures.draw(pole_forms,pole,{"kind":"pole_banner","text":"布庄","height":7.5},0.5,0.5)
	var pole_top: float = 0.0
	for entry: Dictionary in pole_forms.batches.values():
		for transform: Transform3D in entry["transforms"]:
			pole_top = maxf(pole_top,transform.origin.y)
	if pole_top < 7.0 or pole.find_children("*","Label3D",true,false).size() != 2:
		failures.append("a pole banner rises to %.1f units with its name on both faces" % pole_top)
	pole.queue_free()
	stage.queue_free()
	return {"assertions":59,"failures":failures}


## The same stone stock, fitted tight in a hall and patched on an old road.
func _check_courses(ground: VoxelGround, cells: Dictionary[Vector2i,String], failures: Array[String], hewn: bool) -> void:
	var stream: int = 0
	for worn: bool in [false,true]:
		ground.shapes = VoxelGround.Shapes.new()
		ground.rng.seed = 7
		var laid: Dictionary[Vector2i,bool] = {}
		var style := {"hewn":hewn,"lengths":[2,2],"depths":[2,2],"crack":"5e6968","broken":0.22 if worn else 0.0}
		ground.slabs(Vector2i(8,8),cells,laid,style)
		var fitted := false
		var covered := true
		var area := 0
		var beds: Array[Rect2i] = []
		for batch: Dictionary in ground.shapes.batches.values():
			if batch["color"]!="6f6c5e":
				continue
			for pose: Transform3D in batch["transforms"]:
				# Remove the mortar's small overlap to recover the cut in map pixels.
				var size := Vector2i(roundi(pose.basis.x.x*32),roundi(pose.basis.z.z*32))
				var center := Vector2(pose.origin.x,pose.origin.z)*32
				var rect := Rect2i(Vector2i((center-Vector2(size)*0.5).round()),size)
				fitted = fitted or size.x%16!=0 or size.y%16!=0
				covered = covered and Rect2i(0,0,96,64).encloses(rect) and not rect.intersects(Rect2i(ground.footprints[0]))
				for prior: Rect2i in beds:
					covered = covered and not rect.intersects(prior)
				area += rect.get_area()
				beds.append(rect)
		if not covered or area!=23*16*16:
			failures.append("shared cuts leave no overlaps, holes or stone in the doorway")
		# No loose dark squares on the faces: they read as dirt lying on the floor.
		var faces := 0
		for batch: Dictionary in ground.shapes.batches.values():
			if batch["color"]=="6f6c5e" or batch["color"]=="5e6968":
				continue
			for pose: Transform3D in batch["transforms"]:
				faces += 1 if is_equal_approx(pose.basis.y.length(),0.09) else 1000
		if hewn and faces!=beds.size():
			failures.append("a hewn course is its stones and their cracks, nothing laid on top")
		if fitted!=worn:
			failures.append("old courses break the grid while formal stone keeps it")
		if hewn and worn and stream!=ground.rng.state:
			failures.append("moving the joints does not reshuffle later scenery")
		stream = ground.rng.state


## `rough`: flags laid by eye. Turned and off their beds, but each in its own, over the whole floor.
func _check_rough_flags(ground: VoxelGround, cells: Dictionary[Vector2i,String], failures: Array[String]) -> void:
	for seed_at: int in 12:
		ground.shapes = VoxelGround.Shapes.new()
		ground.rng.seed = seed_at
		var laid: Dictionary[Vector2i,bool] = {}
		ground.slabs(Vector2i(8,8),cells,laid,{"rough":1.0,"lengths":[1,3],"depths":[1,2],"stones":["8a7e6c"],"bed":"5c5243","crack":"000000","joint":0.045,"broken":0.0,"sunk":0.0,"tufts":0.0})
		var beds: Array[Transform3D] = []
		var flags: Array[Transform3D] = []
		for batch: Dictionary in ground.shapes.batches.values():
			if batch["color"]=="5c5243":
				beds.append_array(batch["transforms"])
			elif batch["color"]=="8a7e6c":
				flags.append_array(batch["transforms"])
		if laid.size()!=23 or flags.size()!=beds.size():
			failures.append("rough flags cover the floor once, a flag to a bed (%d cells, %d flags, %d beds)" % [laid.size(),flags.size(),beds.size()])
			return
		var turned := 0
		for flag: Transform3D in flags:
			turned += 1 if absf(flag.basis.x.normalized().z)>0.005 else 0
			var seated := false
			for bed: Transform3D in beds:
				var size := bed.basis.get_scale()
				var own := absf(flag.origin.x-bed.origin.x)<0.023 and absf(flag.origin.z-bed.origin.z)<0.023
				for x: float in [-0.5,0.5]:
					for z: float in [-0.5,0.5]:
						# A corner may lean over the joint, never into the next flag's middle.
						var foot := flag*Vector3(x,-0.5,z)
						own = own and foot.y<=bed.origin.y+size.y*0.5 and absf(foot.x-bed.origin.x)<size.x*0.5+0.05 and absf(foot.z-bed.origin.z)<size.z*0.5+0.05
				seated = seated or own
			if not seated:
				failures.append("a rough flag sits in the mortar of its own bed")
				return
		if turned*2<flags.size():
			failures.append("rough flags lie a little askew")
			return
		if ground.shapes.frame!=Transform3D.IDENTITY:
			failures.append("a rough flag leaves the next frame intact")
			return


## `rough` is a scale: a palace's flags lie nearly true with every corner whole, a poor room's
## askew with some worn round. The rounded ones fill their joint and stop at the next stone.
func _check_rough_scale(ground: VoxelGround, failures: Array[String]) -> void:
	var cells: Dictionary[Vector2i,String] = {}
	for y: int in 24:
		for x: int in 24:
			cells[Vector2i(x*16-184,y*16+8)] = "street"
	var askew: Array[float] = []
	var rounded: Array[int] = []
	var after: Array[int] = []
	for rough: float in [0.15,1.0]:
		ground.shapes = VoxelGround.Shapes.new()
		ground.rng.seed = 23
		var laid: Dictionary[Vector2i,bool] = {}
		ground.slabs(Vector2i(-184,8),cells,laid,{"rough":rough,"lengths":[2,4],"depths":[1,2],"stones":["726553"],"bed":"5c5243","crack":"412f25","joint":0.04,"sunk":0.0,"broken":0.0,"cracks":1.0,"tufts":0.0})
		var beds: Array[Transform3D] = []
		var cracks: Array[Transform3D] = []
		var turn := 0.0
		var count := 0
		var round_ones := 0
		var over := 0.0
		for batch: Dictionary in ground.shapes.batches.values():
			if batch["color"]=="5c5243":
				beds.append_array(batch["transforms"])
			elif batch["color"]=="412f25":
				cracks.append_array(batch["transforms"])
		for batch: Dictionary in ground.shapes.batches.values():
			if batch["color"]!="726553":
				continue
			var faces: PackedVector3Array = (batch["mesh"] as Mesh).get_faces()
			for flag: Transform3D in batch["transforms"]:
				turn += absf(flag.basis.x.normalized().z)
				count += 1
				if batch["mesh"]!=ground.shapes.cube:
					round_ones += 1
				var bed: Transform3D = beds[0]
				for other: Transform3D in beds:
					if flag.origin.distance_squared_to(other.origin)<flag.origin.distance_squared_to(bed.origin):
						bed = other
				var half := bed.basis.get_scale()*0.5
				for vertex: Vector3 in faces:
					var foot := flag*vertex-bed.origin
					over = maxf(over,maxf(absf(foot.x)-half.x,absf(foot.z)-half.z))
				for crack: Transform3D in cracks:
					var middle := flag.affine_inverse()*crack.origin
					if absf(middle.x)>0.5 or absf(middle.z)>0.5:
						continue
					for end: float in [-0.5,0.5]:
						var tip := flag.affine_inverse()*(crack*Vector3(end,0.0,0.0))
						over = maxf(over,1.0 if absf(tip.x)>0.5 or absf(tip.z)>0.5 else 0.0)
		askew.append(turn/count)
		rounded.append(round_ones)
		after.append(ground.rng.state)
		if over>0.095:
			failures.append("at rough %s every flag and crack keeps to its own bed (%.3f over)" % [rough,over])
	if askew[0]*3.0>askew[1] or rounded[0]>0 or rounded[1]<10:
		failures.append("`rough` sets how far flags lie askew and wear round: turns %s, rounded %s" % [askew,rounded])
	if after[0]!=after[1]:
		failures.append("changing `rough` moves nothing drawn after the floor")


func _check_old_flags(ground: VoxelGround, failures: Array[String]) -> void:
	ground.shapes = VoxelGround.Shapes.new()
	ground.rng.seed = 17
	var cells: Dictionary[Vector2i,String] = {}
	for y: int in 16:
		for x: int in 6:
			cells[Vector2i(x*16-88,y*16+8)] = "street"
	var laid: Dictionary[Vector2i,bool] = {}
	var style := {"lengths":[6,6],"depths":[1,1],"stones":["726553"],"crack":"412f25",
			"joint":0.014,"sunk":0.0,"broken":0.0,"cracks":1.0}
	ground.slabs(Vector2i(-88,8),cells,laid,style)
	var flags: Array[Transform3D] = []
	var cracks: Array[Transform3D] = []
	var seated := true
	for batch: Dictionary in ground.shapes.batches.values():
		if batch["color"]=="726553":
			flags.append_array(batch["transforms"])
			# Even the high end of a long tilted slab touches the mortar and keeps to its course;
			# only the bulge of a worn-round one fills the joint.
			var reach := 0.25 if batch["mesh"]==ground.shapes.cube else 0.3
			for vertex: Vector3 in (batch["mesh"] as Mesh).get_faces():
				for flag: Transform3D in batch["transforms"]:
					var foot := flag*vertex
					seated = seated and (vertex.y>0.0 or foot.y<=-0.015) and absf(foot.z-flag.origin.z)<reach
		elif batch["color"]=="412f25":
			cracks.append_array(batch["transforms"])
	if flags.size()!=16 or not seated or ground.shapes.frame!=Transform3D.IDENTITY:
		failures.append("worn slabs stay seated in their course and leave the next frame intact")
	var attached := 0
	for crack: Transform3D in cracks:
		for flag: Transform3D in flags:
			var at := flag.affine_inverse()*crack.origin
			if absf(at.x)<0.5 and absf(at.z)<0.5 and is_equal_approx(at.y,0.5):
				attached += 1
				break
	if cracks.size()!=16 or attached!=16:
		failures.append("every fissure lies on the worn face, including its slope")
	var paving := {"style":"paving"}
	var gravel := {"style":"scree"}
	ground.style_at = func(cell: Vector2i, _kind: String) -> Dictionary: return paving if cell.x==-88 else gravel
	laid.clear()
	for cell: Vector2i in cells:
		if cell.x==-88 and not laid.has(cell):
			ground.paving(cell,cells,laid,paving)
	if laid.size()!=16:
		failures.append("paving stops at gravel even on the same street")
	ground.style_at = Callable()


func _check_soil(ground: VoxelGround, cells: Dictionary[Vector2i,String], failures: Array[String]) -> void:
	ground.shapes = VoxelGround.Shapes.new()
	ground.rng.seed = 14
	for cell: Vector2i in cells:
		ground.scree(cell,ground._point(cell),["765433","9c8348"],0.0,{"wet":true,"wet_chance":1.0},cells)
		ground.dirt(cell)
	var loose := true
	var sheen := false
	for batch: Dictionary in ground.shapes.batches.values():
		loose = loose and batch["mesh"]==ground.shapes.cube
		sheen = sheen or String(batch["color"]).ends_with(":gloss")
		for pose: Transform3D in batch["transforms"]:
			loose = loose and pose.basis==Basis.from_scale(pose.basis.get_scale()) and pose.basis.determinant()>0
	if not loose or not sheen:
		failures.append("loose stone, wet seams and trodden dirt have solid, axis-aligned faces")
	# A wet hollow and a dry one across the origin. The mud steps down
	# in terraces but every stretch of the water has the same height.
	ground.shapes = VoxelGround.Shapes.new()
	ground.weather = [{"at":[-96,0],"radius":[44,24],"water":true},{"at":[96,0],"radius":[44,24]}]
	ground.puddles()
	var heights: Dictionary = {}
	var reaches: Dictionary = {}
	var dry := true
	for batch: Dictionary in ground.shapes.batches.values():
		if not String(batch["color"]).ends_with(":gloss"):
			continue
		for pose: Transform3D in batch["transforms"]:
			heights[roundi((pose.origin.y+pose.basis.y.y*0.5)*1000)] = true
			reaches[roundi(pose.basis.x.x*32)] = true
			dry = dry and pose.origin.x+pose.basis.x.x*0.5<0
	if heights.size()!=1 or reaches.size()<2:
		failures.append("one level pool fills the hollow in runs of unequal length")
	if not dry:
		failures.append("a hollow with no standing water stays matte")
