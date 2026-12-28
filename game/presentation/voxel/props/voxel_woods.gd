extends RefCounted

## The woods and their waters (美术规划 group B): a great old pine, mossy rocks and fallen
## trunks, ferns, mushrooms and the tracks of beasts, dappled sun, an arched stone bridge,
## a waterfall, a plank road pinned to a cliff, hanging vines and the reeds round a pool.
## Sizes and colours come from the data; what stands on walkable ground is a blocked box
## in the map layout, and the rest stands on rock or hangs in the air.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Boughs = preload("res://presentation/voxel/terrain/voxel_boughs.gd")
const Bamboo = preload("res://presentation/voxel/terrain/voxel_bamboo.gd")
const FALLING = preload("res://presentation/voxel/shaders/falling_water.gdshader")
var s: Shapes
var root: Node3D
var rng: RandomNumberGenerator
var ambience: VoxelAmbience
var tree_shapes: VoxelTree
var _bamboo: Bamboo
## Tops of the pillar roots grounded by the layout, in map space.
var pillar_tops := PackedVector3Array()
## 落叶: where a tree placed by hand sheds its leaves too; null where nothing grows.
var leaf_fall: VoxelLeafFall
var water: VoxelWater
var data: Dictionary
var _flecks: Dictionary[String, StandardMaterial3D] = {}

func draw(shapes: Shapes, parent: Node3D, look: Dictionary, w: float, d: float) -> bool:
	s = shapes
	root = parent
	data = look
	match String(look["kind"]):
		"great_pine", "great_tree": _great_pine()
		"pillar_root": _pillar_root()
		"pine_trunk": _pine_trunk()
		"needle_pad": _needle_pad(w,d)
		"mossy_rock": _mossy_rock(w,d)
		"mossy_log": _mossy_log(w,d)
		"mushrooms": _mushrooms(w,d)
		"ferns": _ferns(w,d)
		"tracks": _tracks()
		"sun_flecks": _sun_flecks(w,d)
		"stone_bridge": _stone_bridge(w,d)
		"waterfall": _waterfall(w,d)
		"plank_road": _plank_road()
		"vines": _vines(w)
		"reeds": _reeds(w,d)
		"bubbles": _bubbles()
		"stump": _stump(w)
		"tree": _lone_tree()
		"notice_post": _notice_post(w)
		"thicket": _thicket(w,d)
		"far_ground": _far_ground(w,d)
		"great_stump": _great_stump(w,d)
		"paper_slip": _paper_slip()
		_:
			return false
	return true

func _colors(key: String, fallback: Array) -> Array:
	return data.get(key,fallback)

func _pick(colors: Array) -> String:
	return String(colors[rng.randi_range(0,colors.size()-1)])

func _local(at: Array) -> Vector3:
	return Vector3(float(at[0])/32.0,0,float(at[1])/32.0)-root.position

## A beam of wood between two points, `thick` square.
func _beam(from: Vector3, to: Vector3, thick: float, hex: String) -> void:
	var along: Vector3 = to-from
	var length: float = along.length()
	if length<0.01:
		return
	var up: Vector3 = along/length
	var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.z)<0.9 else Vector3.RIGHT).normalized()
	s._instance(root,Transform3D(Basis(side,up,side.cross(up)).scaled_local(Vector3(thick,length,thick)),(from+to)/2.0),hex,s.cube)

func _mesh_node(mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	root.add_child(instance)
	return instance

## A mass of leaves a tree holds up: _mesh_node(), marked for whoever asks how far its crown
## reaches (VoxelCrown). The wood is not.
func _leaf_mesh(mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := _mesh_node(mesh, material)
	VoxelCrown.leaves(instance)
	return instance

## 巨松: the great pine in the clearing, 像平地上撑起一把大伞 — a trunk wide as a hut, roots
## gripping the ground, and limbs holding a broad, dark umbrella of needles over it all.
## `height` to the canopy, `canopy` its radius (units), `roots` how far its roots spread (a
## factor); a `great_tree` can also grow as an old 槐 (`species: locust`). A banyan
## (`aerial_roots`: how many) lets roots down from its limbs, the longest grown into pillars
## that hold its boughs up (像一座凉亭); `fallen`: what lies round its foot (leaves, not
## needles), `cones` false for none. The roots grown into pillars are layout pieces of their own
## (`pillar_root`, each on its blocked cell); these hang clear of the ground.
func _great_pine() -> void:
	var height: float = float(data.get("height",9.0))
	var radius: float = float(data.get("canopy",7.0))
	var trunk: float = float(data.get("trunk",0.9))
	VoxelCrown.bole(root,trunk)
	if data.get("ancient",false):
		_ancient_pine(height,radius,trunk)
		_pine_litter(radius,trunk)
		return
	if int(data.get("aerial_roots",0)) > 0:
		_banyan(height,radius,trunk)
		_pine_litter(radius,trunk)
		return
	if data.get("species","")=="camphor":
		const Camphor := preload("res://presentation/voxel/props/voxel_camphor.gd")
		Camphor.new(s,root,data).build(Vector3(radius,height,radius),trunk,tree_shapes,ambience)
		_pine_litter(radius,trunk)
		return
	if data.get("species","")=="locust":
		_old_locust(height,radius,trunk)
		_pine_litter(radius,trunk)
		return
	var bark: Array = _colors("bark",["5b4636","6b5341","4a392d","7a604a"])
	_trunk_column(0.0,height*0.92,trunk,bark)
	for i: int in 8:
		var a: float = i*TAU/8.0+0.3
		var reach: float = rng.randf_range(1.6,2.6)*float(data.get("roots",1.0))
		_beam(Vector3(cos(a)*trunk*0.6,0.5,sin(a)*trunk*0.6),Vector3(cos(a)*(trunk+reach),0.06,sin(a)*(trunk+reach)),0.42-i%2*0.1,_pick(bark))
		s.shard(root,Vector3(cos(a)*(trunk+reach*0.7),0.12,sin(a)*(trunk+reach*0.7)),Vector3(0.5,0.12,0.4),String(data.get("moss","56713f")),i,a)
	# The great limbs, then the canopy they hold up: a flattened dome with drooping edges.
	var crown := VoxelCellSurface.new()
	crown.cell_size = 0.42
	var greens: Array[String] = []
	for hex: Variant in _colors("needles",["1c3529","264530","345a3b","4a6f47"]):
		greens.append(String(hex))
	# Three tiers of cloud-like pads: a crown on top, a ring held on the great limbs, and a
	# drooping rim of smaller pads with gaps of sky between them.
	crown.ellipsoid(Vector3(0,height+1.5,0),Vector3(radius*0.42,0.95,radius*0.42),greens,1)
	for i: int in 6:
		var a: float = i*TAU/6.0+0.5
		var from: Vector3 = Vector3(0,height*(0.55+0.05*(i%3)),0)
		var to: Vector3 = Vector3(cos(a)*radius*0.55,height+0.3*(i%2),sin(a)*radius*0.55)
		_beam(from,to,0.4,_pick(bark))
		crown.ellipsoid(to+Vector3(0,0.3,0),Vector3(radius*0.34,0.72,radius*0.3),greens,i+2)
	for i: int in 9:
		var a: float = i*TAU/9.0+0.15
		var edge: Vector3 = Vector3(cos(a)*radius*0.84,height-0.5+0.25*(i%3),sin(a)*radius*0.84)
		_beam(Vector3(cos(a)*radius*0.45,height-0.1,sin(a)*radius*0.45),edge,0.18,_pick(bark))
		crown.ellipsoid(edge,Vector3(radius*0.2,0.5,radius*0.19),greens,i+9)
		var drop: Vector3 = edge+Vector3(rng.randf_range(-0.4,0.4),-0.6,rng.randf_range(-0.4,0.4))
		s.box(root,drop,Vector3(0.16,0.26,0.16),String(data.get("cone","7a5232")))
		if data.has("blossoms"):
			# Hanging sprays of flowers under the rim (a 槐's white blossom).
			for spray: int in 3:
				s.box(root,drop+Vector3(rng.randf_range(-0.6,0.6),-0.15-spray*0.12,rng.randf_range(-0.6,0.6)),Vector3(0.12,0.3,0.12),String(data["blossoms"]))
	_leaf_mesh(crown.mesh(),tree_shapes.still_material())
	_pine_litter(radius,trunk)

func _pine_litter(radius: float, trunk: float) -> void:
	# Needles and cones fallen round its foot, roots and all.
	var fallen: Array = _colors("fallen",["8a5a36","9c6a3e","7a4f31"])
	for i: int in 26:
		var a: float = rng.randf()*TAU
		var r: float = rng.randf_range(trunk+0.4,radius*0.9)
		s.tilted_box(root,Vector3(cos(a)*r,0.012,sin(a)*r),Vector3(0.2,0.014,0.03) if not data.has("fallen") else Vector3(0.16,0.014,0.11),_pick(fallen),Vector3(0,rng.randf()*TAU,0))
		if i%5==0 and data.get("cones",true):
			s.box(root,Vector3(cos(a)*r,0.06,sin(a)*r),Vector3(0.12,0.12,0.18),String(data.get("cone","7a5232")))

## 古槐 (cross.c). A squat bole, one fork cut short under the eaves and the
## other reaching over the notice. The eight roots, six forks and nine sprays
## use the same draws as the plain great tree so later scenery stays put.
func _old_locust(height: float, radius: float, trunk: float) -> void:
	var bark: Array = _colors("bark",["534133","684e35","3c3027","836746"])
	var moss := String(data.get("moss","687e40"))
	var wood := VoxelCellSurface.new()
	wood.cell_size = 0.14
	var crook := Vector3(trunk*0.23,height*0.26,-trunk*0.12)
	var fork := Vector3(-trunk*0.31,height*0.48,trunk*0.19)
	var leader := fork+Vector3(-radius*0.07,height*0.22,-radius*0.08)
	_locust_limb(wood,Vector3.ZERO,crook,trunk,bark[0])
	_locust_limb(wood,crook,fork,trunk*0.93,bark[-1])
	_locust_limb(wood,fork,leader,trunk*0.71,bark[0])
	for i: int in 8:
		var a := i*TAU/8.0+0.2
		var out := Vector3(cos(a),0,sin(a))
		var reach := rng.randf_range(1.6,2.6)*float(data.get("roots",1.0))
		var heel := out*trunk+Vector3.UP*0.14
		var start := crook*(0.8+0.21*(i%3))+out*trunk*0.65
		_locust_limb(wood,start,heel,trunk*0.33,_pick(bark))
		_locust_limb(wood,heel,heel+out*reach-Vector3.UP*0.19,0.12,bark[0])
		if i%3!=1:
			_locust_limb(wood,heel+out*0.14,start.lerp(heel,0.68)+out*0.18,0.09,moss)

	var canopy := VoxelCellSurface.new()
	canopy.cell_size = 0.26
	canopy.leafy = true
	var greens: Array[String] = []
	greens.assign(_colors("needles",["224936","376b46","528947","75a04b","a3bb61"]))
	var sunlit: Array[String] = greens.slice(1) if greens.size()>3 else greens
	var pivot := Vector3.UP*height*0.62
	var span := Vector3(radius,height,radius)
	var tips: Array[Vector3] = [
		Vector3(-0.69,0.85,0.12),Vector3(-0.32,0.85,0.58),Vector3(0.17,0.88,0.5),
		Vector3(-0.53,1.0,-0.38),Vector3(-0.05,1.06,-0.42),Vector3(-0.18,1.15,0.12)]
	for i: int in tips.size():
		var base := fork if i<3 else leader
		var tip := tips[i]*span
		var elbow := base.lerp(tip,0.63)+Vector3(0.08*(i%3),-0.44,0.21)
		_locust_limb(wood,base,elbow,trunk*0.48,_pick(bark))
		_locust_limb(wood,elbow,tip,trunk*0.27,bark[0])
		canopy.ellipsoid(tip-pivot,Vector3(radius*0.32,1.12,radius*0.31),sunlit if i>=3 else greens,i)

	# The lower ends spill out over the lane. A few higher, upright tufts
	# break the silhouette. The small cream flowers share the leaves' wind.
	var blooms := VoxelCellSurface.new()
	blooms.cell_size = 0.092
	var petals := Color(String(data.get("blossoms","fff0ba")))
	for i: int in 9:
		var parent := tips[i%tips.size()]*span
		var tone := _pick(bark)
		var out := Vector3(parent.x,0,parent.z).normalized()
		var side := out.cross(Vector3.UP)
		var offset := out*(0.68+rng.randf_range(-0.33,0.33))+side*rng.randf_range(-0.36,0.36)
		var tip := parent+offset+side*(0.72 if i<6 else -0.91)
		tip.y += -0.41 if i<3 else (0.15 if i<6 else 0.42)
		_locust_limb(wood,parent,tip,0.13,tone)
		canopy.ellipsoid(tip-pivot,Vector3(0.93,0.7,0.9),greens,i+9)
		if data.has("blossoms"):
			for spray: int in 3:
				var reach := rng.randf_range(0.34,0.79)
				var drift := rng.randf_range(-0.11,0.11)+0.28*(spray-1)
				if spray>i%3:
					continue
				var bud := tip-pivot+out*reach+side*drift
				if (spray+i)%3==1:
					bud.y += 0.53
				_locust_limb(blooms,tip-pivot,bud,0.08,greens[0])
				_locust_spray(blooms,bud,petals,i+spray)
	_mesh_node(wood.mesh(),tree_shapes.still_material()).name = "LocustWood"
	var leaves := _leaf_mesh(canopy.mesh(),tree_shapes.material())
	leaves.name = "LocustCrown"
	leaves.position = pivot
	if not blooms.cells.is_empty():
		var flowers := _leaf_mesh(blooms.mesh(),tree_shapes.material())
		flowers.name = "LocustFlowers"
		flowers.position = pivot
		flowers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Joined, tapered runs of solid voxels. All the branches share one surface.
func _locust_limb(wood: VoxelCellSurface, a: Vector3, b: Vector3, thick: float, tone: String) -> void:
	var tint := Color(tone)
	var bark: Array[String] = [tint.darkened(0.23).to_html(false),tone,tint.lightened(0.09).to_html(false)]
	var count := maxi(1,ceili(a.distance_to(b)/wood.cell_size))
	for i: int in count+1:
		var t := float(i)/count
		var r := maxf(wood.cell_size*1.05,thick*(1.0-0.27*t))
		wood.ellipsoid(a.lerp(b,t),Vector3.ONE*r,bark,i)

func _locust_spray(blooms: VoxelCellSurface, bud: Vector3, petals: Color, seed_value: int) -> void:
	var cell := Vector3i((bud/blooms.cell_size).round())
	var count := 5+seed_value%5
	for i: int in count:
		blooms.cells[cell] = petals.darkened(0.22 if i<2 else 0.06)
		if i<count-1:
			var side := Vector3i.RIGHT if i%2 else Vector3i.BACK
			blooms.cells[cell+side*(1 if i%4<2 else -1)] = petals
		cell += Vector3i.DOWN

## 古松. The trunk bends back on itself between forks. The lower arms reach far out to
## the sides, the front ones start higher so a climber is visible at the foot.
func _ancient_pine(height: float, radius: float, trunk: float) -> void:
	var bark: Array[String] = []
	bark.assign(_colors("bark",["38251f","5e3826","80472f","a46942"]))
	var wood: String = bark[1] if bark.size()>1 else bark[0]
	var vary: RandomNumberGenerator = Shapes.spot_rng(root.position,73)
	var spine: Array[Vector3] = [
		Vector3.ZERO,Vector3(-0.24*trunk,height*0.22,0.09*trunk),
		Vector3(0.34*trunk,height*0.41,-0.21*trunk),Vector3(-0.35*trunk,height*0.59,0.16*trunk),
		Vector3(0.74*trunk,height*0.78,-0.24*trunk),Vector3(0.17*radius,height*1.03,0.09*radius)]
	for i: int in spine.size()-1:
		_pine_limb(spine[i],spine[i+1],trunk*(0.97-0.18*i),bark,vary)
	# Fluted buttresses flatten into forked roots just above the ground.
	var moss := String(data.get("moss","687e40"))
	for i: int in 9:
		var angle: float = i*TAU/9.0+vary.randf_range(-0.15,0.15)
		var out := Vector3(cos(angle),0,sin(angle))
		var side: Vector3 = out.cross(Vector3.UP)
		var start: Vector3 = spine[1]*vary.randf_range(0.43,0.94)+out*trunk*0.58
		var bend: Vector3 = out*trunk*1.14+Vector3.UP*0.21
		var reach: float = float(data.get("roots",1.0))*vary.randf_range(1.1,2.3)
		var toe: Vector3 = bend+out*reach+side*vary.randf_range(-0.65,0.65)-Vector3.UP*0.21
		_pine_limb(start,bend,trunk*0.29,bark,vary)
		_beam(bend,toe,0.21,wood)
		_beam(bend.lerp(toe,0.54),toe-side*0.52,0.12,bark[0])
		_beam(bend+Vector3.UP*0.13,bend.lerp(toe,0.44)+Vector3.UP*0.1,0.11,moss)
		if i%3!=1:
			_beam(bend+out*0.26,start.lerp(bend,0.38)+out*0.27,0.12,moss)

	# Knot positions relative to the umbrella. Each bough forks into two smaller
	# clouds at different levels, leaving slits of sky between the fans of needles.
	var tips: Array[Vector3] = [
		Vector3(-0.80,0.67,0.06),Vector3(0.81,0.71,-0.13),Vector3(-0.13,0.69,-0.75),
		Vector3(-0.62,0.79,-0.49),Vector3(0.47,0.79,-0.62),Vector3(-0.35,0.91,0.57),
		Vector3(0.43,0.93,0.56),Vector3(0.03,0.83,0.43),Vector3(-0.25,0.94,-0.41),
		Vector3(0.64,0.91,0.14),Vector3(-0.53,0.99,0.06),Vector3(0.29,1.02,-0.33),
		Vector3(0.17,1.075,0.09)]
	var greens: Array[String] = []
	greens.assign(_colors("needles",["102e2b","154439","226247","41804b","73a84b","b1c961"]))
	var crown := VoxelCellSurface.new()
	crown.cell_size = 0.28
	crown.leafy = true
	# Wind bends by local height: anchor the needles just below the lowest fork.
	var pivot: Vector3 = Vector3.UP*height*0.55
	var cone := String(data.get("cone","9a6139"))
	for i: int in tips.size():
		var start: Vector3 = spine[2] if i<3 else (spine[3] if i<8 else spine[4])
		var tip: Vector3 = tips[i]*Vector3(radius,height,radius)
		var side: Vector3 = tip.cross(Vector3.UP).normalized()
		var elbow: Vector3 = start.lerp(tip,0.38)+side*vary.randf_range(-0.52,0.52)+Vector3.UP*0.51
		var fork: Vector3 = elbow.lerp(tip,0.6)-Vector3.UP*0.36
		_pine_limb(start,elbow,trunk*(0.36-0.012*i),bark,vary)
		_beam(elbow,fork,0.32,bark[0])
		_beam(fork,tip,0.17,wood)
		var spread: float = radius*vary.randf_range(0.235,0.31)
		var tones: Array[String] = greens.slice(1) if i>=8 and greens.size()>3 else greens
		crown.ellipsoid(tip-pivot,Vector3(spread,0.74,spread*0.84),tones,i)
		for sign_side: int in [-1,1]:
			var twig: Vector3 = tip.lerp(fork,0.3)+side*spread*sign_side*vary.randf_range(0.62,1.03)
			twig.y += vary.randf_range(-0.42,0.33)
			_beam(fork,twig,0.13,bark[0])
			crown.ellipsoid(twig-pivot,Vector3(spread*0.57,0.48,spread*0.54),tones,i*5+sign_side)
			if data.get("cones",true) and (i+sign_side)%3!=0:
				_beam(twig,twig-Vector3.UP*0.45,0.05,bark[0])
				s.tilted_box(root,twig-Vector3.UP*0.52,Vector3(0.17,0.29,0.17),cone,Vector3(0.19,float(i)*1.3,0))
				s.box(root,twig-Vector3.UP*0.67,Vector3(0.11,0.09,0.11),bark[0])
	_leaf_mesh(crown.mesh(),tree_shapes.material()).position = pivot

## Broken ridges of bark run along the grain, tapering towards each joint. All of
## the wood is batched with the roots and cones, separate from the swaying needles.
func _pine_limb(a: Vector3, b: Vector3, r: float, bark: Array[String], vary: RandomNumberGenerator) -> void:
	var up: Vector3 = a.direction_to(b)
	var across: Vector3 = up.cross(Vector3.BACK if absf(up.z)<0.95 else Vector3.RIGHT).normalized()
	var back: Vector3 = across.cross(up)
	_beam(a-up*r*0.18,b+up*r*0.12,r*1.35,bark[0])
	var count: int = 11 if r>0.49 else 5
	for i: int in count:
		var angle: float = i*TAU/count
		var out: Vector3 = across*cos(angle)+back*sin(angle)
		var base: Vector3 = a+out*r*0.79-up*r*0.16
		var end: Vector3 = b+out*r*0.58+up*r*0.13
		_beam(base,end,r*0.48,bark[(i%3+1)%bark.size()])
		if r>0.49:
			var chip: Vector3 = base.lerp(end,vary.randf_range(0.1,0.55))
			_beam(chip+out*r*0.24,chip.lerp(end,0.48)+out*r*0.24,r*0.15,bark[(i+2)%bark.size()])

## The banyan spreads like a pavilion. Keep the great tree's eight buttresses,
## six high forks and nine outer arms on the same random stream. All the finer
## detail varies locally so it cannot shift the stonework further down the road.
func _banyan(height: float, radius: float, trunk: float) -> void:
	var vary := Shapes.spot_rng(root.position,47)
	var bark: Array[String] = []
	bark.assign(_colors("bark",["493729","74523a","8a684a","a17b57"]))
	var moss := String(data.get("moss","56713f"))
	var low := Vector3(-trunk*0.16,height*0.23,trunk*0.09)
	var fork := Vector3(trunk*0.23,height*0.48,-trunk*0.17)
	var leader := Vector3(-trunk*0.41,height*0.78,trunk*0.23)
	_pine_limb(Vector3.ZERO,low,trunk*0.84,bark,vary)
	_pine_limb(low,fork,trunk*0.72,bark,vary)
	_pine_limb(fork,leader,trunk*0.53,bark,vary)
	for i: int in 8:
		var a := i*TAU/8.0+vary.randf_range(-0.17,0.17)
		var out := Vector3(cos(a),0,sin(a))
		var reach := rng.randf_range(1.6,2.6)*float(data.get("roots",1.0))
		var heel := out*trunk+Vector3.UP*0.14
		var start := low.lerp(fork,vary.randf_range(0.04,0.62))+out*trunk*0.46
		_beam(start,heel,0.28,_pick(bark))
		_beam(start.lerp(heel,0.57)+out*0.15,heel+out*0.08,0.1,moss)
		# Only shallow toes reach past the blocked trunk onto the paving.
		_beam(heel,heel+out*reach*0.6-Vector3.UP*0.13,0.12,bark[0])

	var greens: Array[String] = []
	greens.assign(_colors("needles",["17392d","25543c","397549","609448","94b44d"]))
	var sunlit: Array[String] = greens.slice(1) if greens.size()>4 else greens
	var crown := VoxelCellSurface.new()
	crown.cell_size = 0.31
	crown.leafy = true
	var pivot := Vector3.UP*height*0.72
	var peak := leader+Vector3(0.12*radius,height*0.39,-0.06*radius)
	_pine_limb(leader,peak,trunk*0.3,bark,vary)
	crown.ellipsoid(peak-pivot,Vector3(radius*0.31,0.96,radius*0.28),sunlit,0)
	for i: int in 6:
		var a := i*TAU/6.0+vary.randf_range(0.15,0.66)
		var out := Vector3(cos(a),0,sin(a))
		var tip := out*radius*vary.randf_range(0.32,0.49)+Vector3.UP*height*vary.randf_range(0.97,1.16)
		var bend := leader.lerp(tip,0.57)-Vector3.UP*0.48
		_pine_limb(leader,bend,trunk*0.24,bark,vary)
		_beam(bend,tip,0.19,_pick(bark))
		var span := radius*vary.randf_range(0.24,0.33)
		crown.ellipsoid(tip-pivot,Vector3(span,0.88,span*0.9),sunlit if i%3 else greens,i+1)

	# The outer ends turn up to meet the leaves. The long, nearly horizontal
	# arms between fork and tip carry both young roots and the old columns.
	var arms := PackedVector3Array()
	for i: int in 9:
		var a := i*TAU/9.0+vary.randf_range(-0.12,0.14)
		var out := Vector3(cos(a),0,sin(a))
		var side := out.cross(Vector3.UP)
		var tip := out*radius*0.73+Vector3(rng.randf_range(-0.4,0.4),height*vary.randf_range(0.91,1.02),rng.randf_range(-0.4,0.4))
		var start := fork.lerp(leader,vary.randf_range(0.0,0.54))
		var joint := start.lerp(tip,0.47)+side*vary.randf_range(-0.74,0.74)+Vector3.UP*0.45
		var knee := joint.lerp(tip,0.68)-Vector3.UP*0.33
		_pine_limb(start,joint,trunk*0.29,bark,vary)
		_pine_limb(joint,knee,trunk*0.18,bark,vary)
		_beam(knee,tip,0.18,bark[0])
		arms.append(joint)
		arms.append(knee)
		var twig := tip+side*(1.02 if i%2 else -1.13)-Vector3.UP*vary.randf_range(0.16,0.69)
		_beam(knee,twig,0.12,bark[0])
		var span := radius*vary.randf_range(0.2,0.265)
		crown.ellipsoid(tip-pivot,Vector3(span,0.77,span*0.92),greens,i+7)
		crown.ellipsoid(twig-pivot,Vector3(span*0.52,0.52,span*0.59),greens,i+16)
	var leaves := _leaf_mesh(crown.mesh(),tree_shapes.material())
	leaves.position = pivot
	leaves.name = "BanyanCrown"
	_aerial_roots(arms,radius,bark)

func _aerial_roots(arms: PackedVector3Array, radius: float, bark: Array[String]) -> void:
	# Join each grounded pillar to the nearest limb in the actual canopy.
	# No copy of their footprints, and no assumption about furnishing order.
	var local := root.transform.affine_inverse()
	for point: Vector3 in pillar_tops:
		var post := local*point
		if Vector2(post.x,post.z).length()>radius:
			continue
		var join := arms[0]
		for i: int in range(0,arms.size(),2):
			var candidate := Geometry3D.get_closest_point_to_segment(post,arms[i],arms[i+1])
			if candidate.distance_squared_to(post)<join.distance_squared_to(post):
				join = candidate
		_beam(post,join,0.24,bark[0])
		_beam(post-Vector3.UP*0.75,join,0.13,bark[-1])
	# Young roots hang in small groups. Even the longest tassel stays above
	# the heads of the people crossing the square.
	var strand := String(data.get("strands","7d6a4c"))
	for i: int in int(data["aerial_roots"]):
		# Advance five arms (two endpoints apiece) so neighbours sway out of phase.
		var arm := (i*10)%arms.size()
		var top := arms[arm].lerp(arms[arm+1],fposmod(0.46+i*0.618,1.0))
		var hang := rng.randf_range(0.38,1.0)*maxf(0.0,top.y-2.55)
		if hang<0.1:
			continue
		var node := Node3D.new()
		node.position = top
		root.add_child(node)
		var count := 2+i%3
		for j: int in count:
			var length := hang*(1.0-fposmod(j*0.37,0.64))
			var width := 0.067 if j==0 else 0.04
			var a := i+j*TAU/count
			var at := Vector3(0.09*cos(a),-length*0.5,0.09*sin(a))
			s.box(node,at,Vector3(width,length,width),strand)
		if data.has("wishes") and i % 2 == 0 and hang > 0.69:
			# A folded slip is tied to the young root, clear of the path below.
			# Keep this deterministic without consuming the canopy's random stream.
			var knot := Vector3(0.09*cos(i), -hang + 0.37, 0.09*sin(i))
			s.box(node, knot, Vector3(0.16,0.083,0.14), "bd8135")
			if i % 6 == 0:
				s.lantern(node, knot - Vector3.UP*0.263, false, "ff672a:glow", 0.78)
			else:
				var tag := Vector3(knot.x,knot.y-0.191,knot.z)
				s.box(node, tag, Vector3(0.196,0.32,0.087), "c79750")
				for j: int in 3:
					s.box(node, tag + Vector3(0,0.092-0.081*j,0), Vector3(0.079,0.031,0.091), "713125")
				for side: int in [-1,1]:
					var drop := 0.47 + 0.132 * ((i + side + 2) % 3)
					var tie := knot + Vector3(side*0.13, -drop*0.5, 0)
					s.tilted_box(node, tie, Vector3(0.087,drop,0.05), data["wishes"], Vector3(0.09*side,0,0.25*side))
		if ambience != null:
			ambience.sway(node,i*2.4,0.034)

## A banyan's root grown into a pillar (field0.c's banyan, 像一座凉亭): a column from the ground up
## to its bough (`height`), its foot spread into the ground, its top splayed where it joins the
## bough; it stands on its own blocked cell under the tree's canopy.
func _pillar_root() -> void:
	var bark: Array = _colors("bark",["6a5e4c","7a6d58","5a5042","857762"])
	var height: float = float(data.get("height",6.0))
	var thick: float = float(data.get("thick",0.24))
	_beam(Vector3(0,height,0),Vector3.ZERO,thick,_pick(bark))
	for toe: int in 3:
		var t: float = toe*TAU/3.0+float(data.get("seed",0))
		_beam(Vector3(0,0.5,0),Vector3(cos(t)*0.22,0.04,sin(t)*0.22),0.12,_pick(bark))
		_beam(Vector3(0,height-0.5,0),Vector3(cos(t+0.5)*0.3,height,sin(t+0.5)*0.3),0.1,_pick(bark))

func _trunk_column(from: float, to: float, trunk: float, bark: Array) -> void:
	var y: float = from
	var course: int = 0
	while y < to:
		var step: float = 0.8
		var wander := Vector3(sin(course*0.7)*0.08,0,cos(course*0.9)*0.08)
		s.box(root,wander+Vector3(0,y+step/2,0),Vector3(trunk*2.0,step+0.02,trunk*2.0),String(bark[course%2]))
		for plate: int in 5:
			var a: float = plate*TAU/5.0+course*0.6
			s.shard(root,wander+Vector3(cos(a)*trunk*0.98,y+step*0.5,sin(a)*trunk*0.98),Vector3(0.42,step*0.85,0.22),String(bark[2+(plate+course)%2]),plate+course,-a+PI/2)
		if course%3==1:
			# Old knots and footholds: the way up 手脚并用.
			var a: float = course*1.9
			s.box(root,wander+Vector3(cos(a)*trunk,y+0.3,sin(a)*trunk),Vector3(0.26,0.2,0.26),String(bark[2]))
		y += step
		course += 1

## The great pine's trunk seen from its own boughs: the column going down out of sight
## (into the haze far below) and up past the top bough to the crown.
func _pine_trunk() -> void:
	var foot := float(data.get("from",-24.0))
	var top := float(data.get("to",3.0))
	var trunk := float(data.get("trunk",0.9))
	if not data.get("ancient",false):
		_trunk_column(foot,top,trunk,_colors("bark",["5b4636","6b5341","4a392d","7a604a"]))
		return
	var bark: Array[String] = []
	bark.assign(_colors("bark",["38241f","573323","78472e","935d3b"]))
	var shade: Array[String] = bark.slice(0,2)
	var vary := Shapes.spot_rng(root.position,84)
	var spine: Array[Vector3] = [Vector3.UP*top]
	# The leader curls away over the rim. Anchor it to the last walkable
	# branch, keeping the climber's head free at the very top.
	var base: Vector3 = _spray_joint() if top > 0.0 else Vector3.UP * foot
	var count: int = maxi(2,ceili((top-foot)/2.6))
	for i: int in count:
		var depth: float = float(i+1)/count
		var angle: float = i*2.32+0.4
		var bend := Vector3(cos(angle),0,sin(angle))*trunk*vary.randf_range(0.45,0.69)
		var joint := spine[0].lerp(base, depth) + bend * (1.0 - depth if top > 0.0 else 1.0)
		var r: float = trunk*lerpf(0.94,1.32,depth)
		_pine_limb(joint,spine[i],r,shade if joint.y< -7.0 else bark,vary)
		spine.append(joint)
	# The leader above the path already has its crown. Two lower arms curl out
	# from under the landing, with a glimpse of the next layer of needles.
	if top>=0.0 or count<3:
		return
	var crown := VoxelCellSurface.new()
	crown.cell_size = 0.27
	crown.leafy = true
	var greens: Array[String] = ["0c2927","143f35","1e573e","3c7444","639342"]
	var pivot: Vector3 = spine[0]-Vector3.UP*trunk*4.4
	for i: int in 2:
		var tip: Vector3 = spine[0]+trunk*(Vector3(-3.8,-1.5,0.52) if i==0 else Vector3(3.1,-2.0,-1.17))
		var elbow: Vector3 = spine[i+1].lerp(tip,0.57)+Vector3.BACK*trunk*0.54
		_pine_limb(spine[i+1],elbow,0.34*trunk,bark,vary)
		_pine_limb(elbow,tip,0.19*trunk,bark,vary)
		var twig: Vector3 = elbow.lerp(tip,0.71)+Vector3(0,-0.26,1.04)*trunk
		_beam(elbow,twig,0.11*trunk,bark[0])
		crown.ellipsoid(tip-pivot,Vector3(1.45,0.57,1.14)*trunk,greens,i)
		crown.ellipsoid(twig-pivot,Vector3(0.84,0.42,0.68)*trunk,greens,i+2)
	_mesh_node(crown.mesh(),tree_shapes.material()).position = pivot

## A dense mass of needles at the end of a bough, cones hanging under it.
func _needle_pad(w: float, d: float) -> void:
	if data.get("sprays",false):
		_needle_sprays(w,d)
		return
	var pad := VoxelCellSurface.new()
	pad.cell_size = 0.3
	var greens: Array[String] = []
	for hex: Variant in _colors("needles",["1f3a2c","2b4b35","3b5e40","527550"]):
		greens.append(String(hex))
	var lift: float = float(data.get("height",0.4))
	pad.ellipsoid(Vector3(0,lift,0),Vector3(w*0.55,float(data.get("thick",0.55)),d*0.55),greens,rng.randi_range(0,9))
	pad.ellipsoid(Vector3(w*0.2,lift+0.3,-d*0.15),Vector3(w*0.35,0.4,d*0.3),greens,rng.randi_range(0,9))
	_mesh_node(pad.mesh(),tree_shapes.still_material())
	for cone: int in int(data.get("cones",4)):
		s.box(root,Vector3(rng.randf_range(-0.4,0.4)*w,lift-0.45,rng.randf_range(-0.4,0.4)*d),Vector3(0.14,0.24,0.14),String(data.get("cone","7a5232")))

## Reach back underneath the needles to the nearest wood. The branches are the
## painted walking surface, so moving a bough in the layout also moves the joint.
func _spray_joint() -> Vector3:
	var geometry := root.get_parent() as VoxelMapGeometry
	var joint := Vector3.DOWN*0.41
	if geometry == null or geometry.ground == null or not geometry.ground.style_at.is_valid():
		return joint
	var centre: Vector2 = Vector2(root.position.x,root.position.z)*VoxelMapGeometry.UNIT
	var reach: float = 4.0*VoxelMapGeometry.UNIT
	var nearest: float = reach*reach
	var region := Rect2(centre-Vector2.ONE*reach,Vector2.ONE*reach*2.0)
	for cell: Vector2i in VoxelMapGeometry.cells_within(region):
		var distance: float = Vector2(cell).distance_squared_to(centre)
		if distance>=nearest or not geometry.terrain_cells.has(cell):
			continue
		var kind: String = geometry.terrain_cells[cell]
		if kind in VoxelGround.GRASS or not (geometry.ground.style_at.call(cell,kind) as Dictionary).get("bough",false):
			continue
		nearest = distance
		joint = root.transform.affine_inverse()*VoxelMapGeometry.point(Vector2(cell),-0.32)
	return joint

func _needle_sprays(w: float, d: float) -> void:
	var vary := Shapes.spot_rng(root.position,93)
	var lift: float = float(data.get("height",0.4))
	var thick: float = float(data.get("thick",0.55))
	var greens: Array[String] = []
	greens.assign(_colors("needles",["102e2b","154439","226247","41804b","73a84b","b1c961"]))
	var joint: Vector3 = _spray_joint()
	var centre := Vector3(0,lift,0)
	var fork: Vector3 = joint.lerp(centre,0.69)
	fork.y = lift-thick*0.7 if lift>1.0 else minf(-0.48,lift-thick*0.65)
	fork.x += vary.randf_range(-0.18,0.18)
	_beam(joint,fork,0.19,"543323")
	_beam(fork,centre,0.13,"70412b")
	var pad := VoxelCellSurface.new()
	pad.cell_size = 0.26
	pad.leafy = true
	var pivot: Vector3 = centre-Vector3.UP*1.6
	pad.ellipsoid(centre-pivot,Vector3(w*0.53,thick,d*0.5),greens,vary.randi_range(0,99))
	var tips: Array[Vector3] = []
	var angle: float = vary.randf()*TAU
	for i: int in 4:
		angle += vary.randf_range(1.18,1.98)
		var tip := Vector3(cos(angle)*w*0.39,lift+vary.randf_range(-0.24,0.29),sin(angle)*d*0.38)
		_beam(fork,tip,0.078,"543323")
		tips.append(tip)
		pad.ellipsoid(tip-pivot,Vector3(w*0.27,thick*0.74,d*0.25),greens,vary.randi_range(0,99))
	_mesh_node(pad.mesh(),tree_shapes.material()).position = pivot
	var cone := String(data.get("cone","a46737"))
	for i: int in int(data.get("cones",4)):
		var tip: Vector3 = tips[i%tips.size()]
		var drop: Vector3 = tip+Vector3(vary.randf_range(-0.18,0.18),-thick*vary.randf_range(0.85,1.35),0.04)
		_beam(tip,drop,0.043,"543323")
		s.tilted_box(root,drop,Vector3(0.18,0.27,0.18),cone,Vector3(0.17,angle+i,0.13))
		s.box(root,drop-Vector3.UP*0.14,Vector3(0.13,0.12,0.13),"70412b")

## 青苔石: a rock furred with moss over its top, the moss creeping down its shaded side.
func _mossy_rock(w: float, d: float) -> void:
	var rock: Array = _colors("colors",["6f7068","7d7e74","62645d","8a8a7e"])
	var moss: Array = _colors("moss",["4b6a36","58773d","6a8a46","3f5c30"])
	var tall: float = float(data.get("tall",0.65))
	var h: float = tall*minf(w,d)
	if data.get("flowstone",false):
		preload("res://presentation/voxel/props/voxel_flowstone.gd").new(s,root,rock).pillar(w,d,h,moss)
		if data.get("fern",true):
			_fern_at(Vector3(-w*0.55,0,d*0.3),0.7)
		return
	s.shard(root,Vector3(0,h*0.42,0),Vector3(w,h,d),_pick(rock),rng.randi(),rng.randf()*TAU)
	s.shard(root,Vector3(w*0.3,h*0.25,d*0.25),Vector3(w*0.45,h*0.5,d*0.4),_pick(rock),rng.randi(),rng.randf()*TAU)
	s.shard(root,Vector3(0,h*0.9,0),Vector3(w*0.8,0.08,d*0.75),_pick(moss),rng.randi(),rng.randf()*TAU)
	for i: int in 4:
		var a: float = i*1.6+rng.randf()
		s.box(root,Vector3(cos(a)*w*0.38,h*rng.randf_range(0.3,0.75),sin(a)*d*0.38),Vector3(0.18,0.2,0.16),_pick(moss))
	if data.get("fern",true):
		_fern_at(Vector3(-w*0.55,0,d*0.3),0.7)

## 倒木: a fallen pine, mossy along its top, shelf fungus on its flank, its root plate torn
## up at one end.
## A fallen trunk: by its place thicker or thinner, lying at its own tilt, the moss, fungus
## and stubs along it where they happen to be.
func _mossy_log(w: float, d: float) -> void:
	var bark: Array = _colors("colors",["5d4b3c","6b5746","4f4034"])
	var moss: Array = _colors("moss",["4b6a36","58773d","6a8a46"])
	var vary: RandomNumberGenerator = Shapes.spot_rng(root.position)
	var r: float = float(data.get("thick",0.5))*vary.randf_range(0.88,1.12)
	s.tilted_box(root,Vector3(0,r*0.5,0),Vector3(w,r,r*1.05),String(bark[0]),Vector3(vary.randf_range(-0.04,0.04),0,vary.randf_range(-0.04,0.06)))
	for i: int in ceili(w/0.4):
		var x: float = -w/2+0.2+i*0.4
		if vary.randf()<0.7:
			s.box(root,Vector3(x,r+0.02,vary.randf_range(-0.08,0.08)),Vector3(0.38,0.07,r*0.8),String(moss[vary.randi_range(0,moss.size()-1)]))
		if vary.randf()<0.3:
			s.box(root,Vector3(x,r*0.5,r*0.55),Vector3(0.2,0.05,0.14),String(data.get("fungus","c9a46a")))
		if vary.randf()<0.25:
			s.tilted_box(root,Vector3(x,r*0.9,-r*0.3),Vector3(0.08,0.5,0.08),String(bark[1]),Vector3(-0.8,0,vary.randf_range(-0.4,0.4)))
	# The root plate: a disc of roots and earth stood on edge.
	if data.get("roots",true):
		var end := Vector3(w/2+0.08,0,0)
		s.box(root,end+Vector3(0,r*0.9,0),Vector3(0.18,r*2.2,r*2.4),String(data.get("earth","5a4a36")))
		for root_index: int in 6:
			var a: float = root_index*TAU/6.0
			s.tilted_box(root,end+Vector3(0.1,r*0.9+sin(a)*r*0.9,cos(a)*r*0.9),Vector3(0.08,0.6,0.08),String(bark[2]),Vector3(a,0,0.3))
	s.box(root,Vector3(-w/2,r*0.5,0),Vector3(0.04,r*0.9,r*0.95),"b29a74")

func _mushrooms(w: float, d: float) -> void:
	var caps: Array = _colors("colors",["b8432f","c9563a","d8c49c"])
	if data.get("caps",false):
		preload("res://presentation/voxel/props/voxel_mushrooms.gd").new().draw(s,root,caps,int(data.get("count",5)),w,d)
		return
	for i: int in int(data.get("count",5)):
		var at := Vector3(rng.randf_range(-0.4,0.4)*w,0,rng.randf_range(-0.4,0.4)*d)
		var tall: float = rng.randf_range(0.08,0.2)
		s.box(root,at+Vector3(0,tall/2,0),Vector3(0.04,tall,0.04),"e6dcc4")
		s.box(root,at+Vector3(0,tall+0.025,0),Vector3(0.13,0.05,0.13),_pick(caps))
		if i%2==0:
			s.box(root,at+Vector3(0.02,tall+0.053,0.02),Vector3(0.03,0.01,0.03),"f2eadb")

func _ferns(w: float, d: float) -> void:
	for i: int in int(data.get("count",3)):
		_fern_at(Vector3(rng.randf_range(-0.35,0.35)*w,0,rng.randf_range(-0.35,0.35)*d),rng.randf_range(0.7,1.1)*float(data.get("scale",1.0)))

func _fern_at(at: Vector3, size: float) -> void:
	# `fern`: its greens, or (on a mossy rock) just whether it has one.
	var greens: Array = data["fern"] if data.get("fern") is Array else ["3f6b3a","4f7d42","62914c"]
	for frond: int in 7:
		var a: float = frond*TAU/7.0+rng.randf()*0.4
		for leaf: int in 3:
			var r: float = (0.14+leaf*0.17)*size
			s.tilted_box(root,at+Vector3(cos(a)*r,(0.32-leaf*0.08)*size,sin(a)*r),Vector3(0.2*size,0.035,0.08*size),String(greens[(frond+leaf)%greens.size()]),Vector3(0,-a,0.35+leaf*0.2))

## Tracks pressed into soft ground along `points` (pixels): `print` "paw" (a wolf's),
## "hoof" or "boot"; `wet` leaves them dark and shining (epath3's 湿漉漉的脚印).
func _tracks() -> void:
	var points: Array = data.get("points",[])
	var print_kind: String = String(data.get("print","paw"))
	var color: String = String(data.get("color","4f4030"))+(":gloss" if data.get("wet",false) else "")
	var spacing: float = float(data.get("spacing",0.42))
	var index: int = 0
	for i: int in points.size()-1:
		var a: Vector3 = _local(points[i])
		var b: Vector3 = _local(points[i+1])
		var along: Vector3 = (b-a).normalized()
		var across := Vector3(-along.z,0,along.x)
		var yaw: float = atan2(along.x,along.z)
		var steps: int = maxi(1,floori(a.distance_to(b)/spacing))
		for k: int in steps:
			var at: Vector3 = a.lerp(b,(k+0.5)/steps)+across*(0.08 if index%2 else -0.08)+Vector3(0,0.008,0)
			index += 1
			match print_kind:
				"hoof":
					s.tilted_box(root,at,Vector3(0.11,0.012,0.12),color,Vector3(0,yaw,0))
					s.tilted_box(root,at+along*0.04,Vector3(0.05,0.013,0.05),"7a6a52",Vector3(0,yaw,0))
				"boot":
					s.tilted_box(root,at,Vector3(0.09,0.012,0.2),color,Vector3(0,yaw,0))
				_:
					s.tilted_box(root,at,Vector3(0.07,0.012,0.07),color,Vector3(0,yaw,0))
					for toe: int in 4:
						s.box(root,at+along*0.07+across*(toe-1.5)*0.035,Vector3(0.025,0.012,0.025),color)

## Dappled light through the canopy: warm patches of sun that fade at night or, with
## `night`, pale patches of moonlight that show only then.
func _sun_flecks(w: float, d: float) -> void:
	var moon: bool = data.get("night",false)
	var key: String = String(data.get("color","c6d6ff" if moon else "f3d98c"))+str(moon)
	if not _flecks.has(key):
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(key.left(6),0.0)
		material.set_meta("haze",[0.0,float(data.get("alpha",0.22))] if moon else [float(data.get("alpha",0.32)),0.0])
		_flecks[key] = material
	var cube := BoxMesh.new()
	cube.size = Vector3(1,0.01,1)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = cube
	multi.instance_count = int(data.get("count",12))
	for i: int in multi.instance_count:
		var size: float = rng.randf_range(0.25,0.75)
		multi.set_instance_transform(i,Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size,1,size*rng.randf_range(0.6,1.0))),Vector3(rng.randf_range(-0.5,0.5)*w,0.02+i*0.0005,rng.randf_range(-0.5,0.5)*d)))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = _flecks[key]
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(instance)

## 小石桥: an old arched stone bridge, mossy, its parapet worn and broken in places. The
## span runs along the box's length; `height` is the deck's top (0 to walk on it, high for
## one seen from the gorge below), `arch` how far under the deck the arch springs.
func _stone_bridge(w: float, d: float) -> void:
	var ivy: bool = data.get("ivy",false)
	var stone: Array = _colors("colors",["717977","84908a","707973","89918b","958f7d","676e68"] if ivy else ["7c7a70","8a877b","6f6d64","959183"])
	var moss: Array = _colors("moss",["4b6a36","58773d","6a8a46","3f5c30"])
	var top: float = float(data.get("height",0.0))
	var arch: float = float(data.get("arch",3.0))
	var span: float = float(data.get("span",w))/2.0
	var deck: float = 0.34
	var steps: int = ceili(w/0.5)
	if ivy:
		_bridge_flags(w,d,top,deck,stone,moss)
	for i: int in steps:
		var x: float = -w/2+0.25+i*0.5
		if not ivy:
			for row: int in 3:
				var z: float = (row-1)*d/3.0
				s.shard(root,Vector3(x+rng.randf_range(-0.02,0.02),top-deck/2,z),Vector3(0.49,deck,d/3.0-0.02),_pick(stone),rng.randi(),rng.randf_range(-0.03,0.03))
				if rng.randf()<0.18:
					s.shard(root,Vector3(x,top+0.005,z+rng.randf_range(-0.1,0.1)),Vector3(rng.randf_range(0.2,0.4),0.02,rng.randf_range(0.15,0.3)),_pick(moss),rng.randi(),rng.randf()*TAU)
		# The arch below: the spandrel down to the curve, voussoirs along it.
		var t: float = clampf(absf(x)/span,0.0,1.0)
		var under: float = top-deck-arch*t*t
		if absf(x) <= span and under < top-deck-0.05:
			s.box(root,Vector3(x,(under+top-deck)/2.0,0),Vector3(0.5,top-deck-under,d*0.92),_pick(stone))
		if absf(x) <= span:
			var voussoir := String(data.get("voussoir","9a968a"))
			if ivy:
				# The stones fan out from the keystone, proud of the recessed spandrel.
				var angle: float = atan(-2.0*arch*x/(span*span))
				var depth: float = 0.54 if absf(x)<0.25 else 0.38
				s.tilted_box(root,Vector3(x,under-0.11,0),Vector3(0.485/cos(angle),depth,d+0.08),Shapes.tinted(voussoir,rng),Vector3(0,0,angle))
			else:
				s.box(root,Vector3(x,under-0.12,0),Vector3(0.48,0.24,d*0.96),voussoir)
			if not ivy and rng.randf()<0.3:
				s.box(root,Vector3(x,under-0.3-rng.randf()*0.4,rng.randf_range(-0.4,0.4)*d),Vector3(0.06,rng.randf_range(0.3,0.8),0.06),_pick(moss))
		# Parapets: low stone with posts, a stone gone here and there.
		for side: float in [-1.0,1.0]:
			var post := Vector3(x,top,side*(d/2+0.1))
			if data.get("parapet",true) and rng.randf()>0.12:
				var high: float = rng.randf_range(0.21,0.43) if ivy else 0.36
				s.shard(root,post+Vector3.UP*(high/2),Vector3(0.48,high,0.2),_pick(stone),rng.randi())
				if rng.randf()<0.25:
					s.box(root,post+Vector3.UP*(high+0.01),Vector3(0.4,0.04,0.22),_pick(moss))
			if i%3==0 and data.get("parapet",true):
				s.box(root,post+Vector3.UP*0.3,Vector3(0.26,0.6,0.26),_pick(stone))
				if ivy:
					s.shard(root,post+Vector3.UP*0.6,Vector3(0.39,0.13,0.37),_pick(stone),rng.randi())
					s.shard(root,post+Vector3.UP*0.09,Vector3(0.4,0.2,0.38),_pick(stone),rng.randi())
					if rng.randf()<0.56:
						_bridge_ivy(post,side,moss)
	# Piers where the arch meets the gorge's walls, going down into the dark.
	var piers: float = float(data.get("piers",0.0))
	if piers>0.0:
		for end: float in [-1.0,1.0]:
			var y: float = top-deck-arch
			while y > top-piers:
				s.shard(root,Vector3(end*span,y-0.35,rng.randf_range(-0.05,0.05)),Vector3(1.0,0.7,d*1.15),_pick(stone),rng.randi(),rng.randf_range(-0.1,0.1))
				y -= 0.65

## Wide, staggered flagstones set into a dark mortar bed. The middle course
## is worn clear by feet. Fragments, moss and fallen needles gather at the rails.
func _bridge_flags(w: float, d: float, top: float, deck: float, stone: Array, moss: Array) -> void:
	var vary := Shapes.spot_rng(root.position,493)
	s.box(root,Vector3(0,top-deck*0.68,0),Vector3(w,deck*0.64,d),"444a3a")
	var rows: int = maxi(3,ceili(d/0.74))
	var width: float = d/rows
	for row: int in rows:
		var z: float = (row+0.5)*width-d/2
		var edge: bool = row == 0 or row == rows-1
		var x: float = -w/2
		while x < w/2:
			var length: float = vary.randf_range(0.68,1.28)
			if w/2-x < length+0.45:
				length = w/2-x
			var at := Vector3(x+length/2,top+vary.randf_range(-0.026,0.019),z)
			var color: String = stone[vary.randi()%stone.size()]
			s.shard(root,at-Vector3.UP*0.115,Vector3(length,0.23,width),color,vary.randi(),vary.randf_range(-0.045,0.045))
			x += length
			if vary.randf()<0.32:
				var tip := at+Vector3(-length*0.28,0.007,width*0.32)
				for k: int in 4:
					var next := tip+Vector3(vary.randf_range(-0.04,0.15),0,-width*0.15)
					_beam(tip,next,0.022,"42473c")
					if k==1:
						_beam(next,next+Vector3(length*0.16,0,0.04),0.016,"505348")
					tip = next
			if edge or vary.randf()<0.15:
				var joint := at+Vector3(length*0.37,0.006,signf(z)*width*0.22)
				for chip: int in vary.randi_range(2,5):
					var p := joint+Vector3(vary.randf_range(-0.18,0.08),0,vary.randf_range(-0.12,0.12))
					var green: bool = vary.randf()<0.68
					var tint: String = moss[vary.randi()%moss.size()] if green else color
					var size: float = vary.randf_range(0.11,0.29) if green else vary.randf_range(0.06,0.14)
					s.shard(root,p,Vector3(size,0.036 if green else 0.09,size*0.76),tint,vary.randi(),vary.randf()*TAU)
				for needle: int in vary.randi_range(2,6):
					var p := joint+Vector3(vary.randf_range(-0.31,0.04),0.023,vary.randf_range(-0.21,0.13))
					s.tilted_box(root,p,Vector3(0.18,0.014,0.021),"9b6a37" if needle%2 else "805535",Vector3(0,vary.randf()*TAU,0))

## Ferns take root in the joints by a post. A few trailing stems hang over
## the outer face of the bridge, their paired leaves thinning toward the tip.
func _bridge_ivy(post: Vector3, side: float, moss: Array) -> void:
	var vary := Shapes.spot_rng(root.position+post,494)
	var start := post+Vector3(0.12,0.07,-side*0.26)
	_fern_at(start,vary.randf_range(0.55,0.87))
	for strand: int in vary.randi_range(2,4):
		var p := post+Vector3(vary.randf_range(-0.28,0.28),0.16,side*0.15)
		var bend: float = vary.randf_range(-0.10,0.10)
		var count: int = vary.randi_range(4,13)
		for i: int in count:
			var q := p+Vector3(bend+sin(i*0.88+strand)*0.065,-0.18,side*vary.randf_range(-0.026,0.046))
			_beam(p,q,0.034,"475532")
			var lean: float = 1.0 if i%2 else -1.0
			var size: float = 0.23-0.11*i/count
			var leaf := q+Vector3(lean*size*0.38,-0.04,side*0.05)
			s.tilted_box(root,leaf,Vector3(size,0.08,size*0.62),moss[vary.randi()%moss.size()],Vector3(side*0.55,lean*0.3,-lean*0.56))
			p = q

## 瀑布: a white sheet (白练) pouring from `top` down to `bottom` (units), facing +z; foam
## where it leaves the lip and where it strikes, spray and mist rising at its foot.
func _waterfall(w: float, d: float) -> void:
	var top: float = float(data.get("top",8.0))
	var bottom: float = float(data.get("bottom",0.0))
	var cascade: bool = data.get("cascade",false)
	var material := ShaderMaterial.new()
	material.shader = preload("res://presentation/voxel/shaders/cascade.gdshader") if cascade else FALLING
	material.set_shader_parameter("speed",float(data.get("speed",3.0)))
	material.set_shader_parameter("water",Color(String(data.get("color","dceaee"))))
	material.set_shader_parameter("shade",Color(String(data.get("shade","8fb0ba"))))
	# Seen from behind, on the camera's side of a room, the sheet is thin enough to see through.
	material.set_shader_parameter("opacity",float(data.get("opacity",0.92)))
	if cascade:
		_cascade(w,d,top,bottom,material)
	else:
		if water != null:
			water.bind_shine(material)
		_waterfall_sheet(w,d,top,bottom,material)
	if not cascade and ambience != null:
		ambience.mist(root,Vector3(0,bottom,0.2),maxf(0.8,w*0.6),String(data.get("mist","e8f0f2")),int(data.get("puffs",10)))

func _waterfall_sheet(w: float, d: float, top: float, bottom: float, material: ShaderMaterial) -> void:
	var fall: float = top-bottom
	for layer: int in 2:
		var sheet := QuadMesh.new()
		sheet.size = Vector2(w*(1.0-layer*0.35),fall)
		var instance: MeshInstance3D = _mesh_node(sheet,material)
		instance.position = Vector3(0,bottom+fall/2.0,layer*0.12-d*0.3)
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var foam: Array = _colors("foam",["eef4f2","dfeae8","f7fbfa"])
	for i: int in ceili(w/0.3):
		var x: float = -w/2+0.15+i*0.3
		s.box(root,Vector3(x,top-0.05,-d*0.3),Vector3(0.32,0.16,0.3),_pick(foam))
		s.box(root,Vector3(x,top-0.05,-d*0.3-0.4),Vector3(0.32,0.06,0.5),String(data.get("lip","8fb3b0"))+":gloss")
		s.box(root,Vector3(x+rng.randf_range(-0.05,0.05),bottom+0.1,-d*0.1+rng.randf_range(-0.1,0.2)),Vector3(0.34,0.22,0.4),_pick(foam))
	# Ledges the water bounces off on the way down: white ribbons across the sheet.
	for ledge: Variant in data.get("ledges",[]):
		var y: float = float(ledge)
		for i: int in ceili(w/0.35):
			s.box(root,Vector3(-w/2+0.17+i*0.35,y,-d*0.2),Vector3(0.36,0.2,0.24),_pick(foam))
	var wet: Array = _colors("rock",["3d4a4c","4a5658","33403f"])
	for i: int in 10:
		var side: float = -1.0 if i%2 else 1.0
		s.shard(root,Vector3(side*(w/2+rng.randf_range(0.1,0.4)),bottom+rng.randf()*fall,-d*0.35),Vector3(0.5,0.4,0.4),_pick(wet)+":gloss",rng.randi(),rng.randf()*TAU)

## Each shelf catches the sheet and throws it a little further out. Keep the
## water, spray and wet rock in local space for the view from either side.
func _cascade(w: float, d: float, top: float, bottom: float, material: ShaderMaterial) -> void:
	if top <= bottom:
		return
	var vary := Shapes.spot_rng(root.position,491)
	var levels: Array[float] = [top,bottom]
	for ledge: Variant in data.get("ledges",[]):
		var y: float = float(ledge)
		if bottom < y and y < top and not levels.has(y):
			levels.append(y)
	levels.sort()
	levels.reverse()
	var reach: float = d*0.75/(levels.size()-1)
	var wet: Array = _colors("rock",["3d4a4c","4a5658","33403f"])
	var foam: Array = _colors("foam",["eef4f2","dfeae8","f7fbfa"])
	material.render_priority = 1
	material.set_shader_parameter("backlight",Color(String(data.get("backlight","000000"))))
	var count: int = ceili(w/0.27)
	for i: int in count:
		var lip := Vector3(w*((i+0.5)/count-0.5),top-0.05,-d*0.56)
		s.box(root,lip,Vector3(w/count+0.01,0.08,d*0.55),String(data.get("lip","8fb3b0"))+":gloss")
		s.shard(root,lip+Vector3(0,0.04,d*0.24),Vector3(0.33,vary.randf_range(0.09,0.22),0.26),foam[i%foam.size()],vary.randi())
	for tier: int in levels.size()-1:
		var drop: float = levels[tier]-levels[tier+1]
		var z: float = -d*0.3+tier*reach
		var flow := material.duplicate() as ShaderMaterial
		if water != null:
			water.bind_shine(flow)
		flow.set_shader_parameter("drop",drop)
		flow.set_shader_parameter("reach",reach)
		flow.set_shader_parameter("above_pool",levels[tier+1]-bottom)
		var sheet := QuadMesh.new()
		sheet.size = Vector2(w,drop)
		sheet.subdivide_width = ceili(w/0.10)
		sheet.subdivide_depth = ceili(drop/0.22)
		var instance := _mesh_node(sheet,flow)
		instance.position = Vector3(0,levels[tier]-drop*0.5,z)
		instance.extra_cull_margin = reach+0.2
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var at_pool: bool = tier == levels.size()-2
		var strike := Vector3(0,levels[tier+1],z+reach)
		for i: int in count:
			var x: float = (i+vary.randf_range(0.24,0.76))/count-0.5
			var at := strike+Vector3(w*x,0,vary.randf_range(-0.12,0.08))
			if absf(x)>0.31:
				var rock: String = wet[vary.randi()%wet.size()]
				s.shard(root,at+Vector3(x*0.42,-0.18,-0.31),Vector3(0.8,0.57,0.85),rock+":gloss",vary.randi(),vary.randf()*TAU)
			# The shelf catches the outer strands. Leave the middle running free.
			if absf(x)>0.24 or (at_pool and vary.randf()<0.45):
				var size := Vector3(vary.randf_range(0.17,0.29),vary.randf_range(0.07,0.17),0.24)
				s.shard(root,at+Vector3.UP*0.09,size,foam[vary.randi()%foam.size()],vary.randi(),vary.randf()*TAU)
	_cascade_spray(w,d,levels,reach,Color(String(foam[0])))

## One batch for the whole fall, including low drifting mist at the pool.
func _cascade_spray(w: float, d: float, levels: Array[float], reach: float, foam: Color) -> void:
	var vary := Shapes.spot_rng(root.position,492)
	var per_tier: int = ceili(w*25.0)
	var drops: int = per_tier*(levels.size()-1)
	var puffs: int = maxi(0,int(data.get("puffs",10))) if ambience != null else 0
	var multi := MultiMesh.new()
	multi.mesh = s.cube
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.instance_count = drops+puffs
	for tier: int in range(1,levels.size()):
		var at_pool: bool = tier == levels.size()-1
		for i: int in per_tier:
			var index: int = (tier-1)*per_tier+i
			var x: float = vary.randf_range(-0.48,0.48)
			var lift: float = vary.randf()
			var at := Vector3(w*x,levels[tier]+0.09,-d*0.3+tier*reach)
			if at_pool and lift<0.58:
				# Short arcs churn at the waterline. Only the longer ones roll away.
				at.z += vary.randf_range(0.2,0.7)*smoothstep(0.22,0.42,lift)
			elif not at_pool and absf(x)<0.23:
				at.x += signf(x)*w*0.22
			var yaw: float = vary.randf_range(-1.3,1.3)
			multi.set_instance_transform(index,Transform3D(Basis(Vector3.UP,yaw),at))
			multi.set_instance_custom_data(index,Color(vary.randf(),lift,vary.randf(),vary.randf_range(0.2,0.95)))
	for i: int in puffs:
		var at := Vector3(w*vary.randf_range(-0.46,0.46),levels[-1]+0.12,d*0.45+vary.randf_range(0.1,0.58))
		multi.set_instance_transform(drops+i,Transform3D(Basis(Vector3.UP,vary.randf_range(-1.4,1.4)),at))
		# Zero launch distance marks a wisp of mist rather than a flying drop.
		multi.set_instance_custom_data(drops+i,Color(vary.randf(),vary.randf(),vary.randf(),0.0))
	var material := ShaderMaterial.new()
	material.shader = preload("res://presentation/voxel/shaders/cascade_spray.gdshader")
	material.render_priority = 2
	material.set_shader_parameter("foam",foam)
	material.set_shader_parameter("mist",Color(String(data.get("mist","bddae2"))))
	material.set_shader_parameter("opacity",float(data.get("opacity",0.92)))
	var spray := MultiMeshInstance3D.new()
	spray.multimesh = multi
	spray.material_override = material
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.extra_cull_margin = 1.0
	root.add_child(spray)

## 栈道: a broken plank road pinned to a rock face along `points` ([x, y, height] px and
## units); `out` [x, z] is the way off the face. Beams driven into the rock carry planks,
## some gone; a rope rail sags along the outer edge.
func _plank_road() -> void:
	var points: Array = data.get("points",[])
	var out_dir: Array = data.get("out",[0,1])
	var out := Vector3(float(out_dir[0]),0,float(out_dir[1])).normalized()
	var wood: Array = _colors("colors",["7a6a55","6b5c49","877660","5e5142"])
	var width: float = float(data.get("width",0.9))
	var index: int = 0
	for i: int in points.size()-1:
		var a: Vector3 = _local(points[i])+Vector3(0,float(points[i][2]),0)
		var b: Vector3 = _local(points[i+1])+Vector3(0,float(points[i+1][2]),0)
		var steps: int = maxi(1,ceili(a.distance_to(b)/0.3))
		var along: Vector3 = (b-a).normalized()
		var yaw: float = atan2(along.x,along.z)
		for k: int in steps:
			var at: Vector3 = a.lerp(b,(k+0.5)/steps)
			index += 1
			if index%5==3 or rng.randf()<float(data.get("gaps",0.12)):
				continue
			s.tilted_box(root,at+out*width*0.5,Vector3(width,0.06,0.24),_pick(wood),Vector3(0,yaw+PI/2,rng.randf_range(-0.06,0.06)))
			if index%4==0:
				# A beam into the rock and a strut braced beneath it.
				_beam(at-Vector3(0,0.06,0)-out*0.3,at-Vector3(0,0.06,0)+out*width*1.05,0.1,String(wood[3]))
				_beam(at-Vector3(0,0.9,0)-out*0.1,at-Vector3(0,0.08,0)+out*width*0.8,0.07,String(wood[1]))
			if index%6==0 and data.get("rail",true):
				s.box(root,at+out*width+Vector3(0,0.35,0),Vector3(0.07,0.7,0.07),String(wood[2]))
		var rope: Vector3 = out*width+Vector3(0,0.62,0)
		for k: int in steps:
			var at: Vector3 = a.lerp(b,(k+0.5)/steps)+rope-Vector3(0,sin(float(k)/steps*PI)*0.12,0)
			s.box(root,at,Vector3(0.035,0.035,0.32),String(data.get("rope","a08e62")))

## Vines hanging down a rock face or from a bridge, from `height` down `length` units,
## spread along the box's width; each sways on its own.
func _vines(w: float) -> void:
	var leaves: Array = _colors("colors",["3e6a37","4f7d40","5f8f48","2f5530"])
	var top: float = float(data.get("height",3.0))
	var lengths: Array = data.get("length",[2.0,4.0])
	if data.has("loop"):
		_vine_loop(w, top, lengths, leaves)
		return
	if data.has("runner"):
		_wall_ivy(w,top,lengths,leaves)
		return
	for i: int in int(data.get("count",5)):
		var vine := Node3D.new()
		vine.position = Vector3(-w/2+(i+0.5)*w/float(data.get("count",5))+rng.randf_range(-0.1,0.1),top,rng.randf_range(-0.05,0.05))
		root.add_child(vine)
		var length: float = rng.randf_range(float(lengths[0]),float(lengths[1]))
		var y: float = 0.0
		var leaf: int = 0
		while y < length:
			s.box(vine,Vector3(sin(y*1.7)*0.05,-y-0.15,0),Vector3(0.04,0.3,0.04),String(data.get("stem","4a5a32")))
			var side: float = 1.0 if leaf%2 else -1.0
			s.box(vine,Vector3(side*0.08+sin(y*1.7)*0.05,-y-0.1,0.02),Vector3(0.14,0.06,0.1),String(leaves[leaf%leaves.size()]))
			y += 0.28
			leaf += 1
		if i == (int(data.get("count",5)) >> 1) and data.has("cord"):
			_tie(vine, minf(length*0.62,top*0.53),String(data["cord"]))
		if ambience != null:
			ambience.sway(vine,i*1.3,float(data.get("swing",0.06)))


## A sun-bleached knot at the middle tendril, two ribbons of unequal
## length left on it. The knot and tails ride the same strand.
func _tie(vine: Node3D, drop: float, dye: String) -> void:
	var p := Vector3(sin(drop*1.7)*0.05,-drop,0.088)
	for side: int in [-1,1]:
		var loop := p+Vector3(side*0.18,0.062,0.0)
		for j: int in 12:
			var a := TAU*j/12.0
			s.box(vine,loop+Vector3(0.15*cos(a),0.088*sin(a)+side*0.084*cos(a),0),Vector3(0.091,0.069,0.089),dye)
		for i: int in (12 if side<0 else 9):
			var tail := Vector3(side*(0.045+0.11*sin(i*0.30)),-0.1*i,0.062*sin(i*0.69))
			s.box(vine,p+tail,Vector3(0.107,0.115,0.056),"ce693e" if i==7 else dye)
	s.box(vine,p,Vector3(0.204,0.173,0.19),"ac3926")
	s.box(vine,p+Vector3(0,0,0.1),Vector3(0.114,0.048,0.034),"ffa65a")


## A thick creeper hangs from the crook of a splintered trunk. Its
## load-bearing loop and the finer shoots swing from the same branch.
func _vine_loop(w: float, top: float, lengths: Array, leaves: Array) -> void:
	var bark := String(data.get("stem", "674733"))
	var rind := s.color(bark).darkened(0.34).to_html(false)
	var gold := String(data["loop"])
	var sway := float(data.get("swing", 0.05))
	var count := int(data.get("count", 4))
	var socket := Vector3(0, top, 0.0)
	var radius := minf(w * 0.38, 0.24)
	# Rooted behind the hanging grip, within the blocked footprint.
	for k: int in 16:
		var t := float(k) / 15.0
		var z := 0.59 - 0.16 * t + sin(t * 7.0) * 0.06
		var at := Vector3(radius * sin(t * 4.3) * 0.41, (k + 0.5) * top / 16, z)
		var width := radius * (1.83 - t * 0.91)
		s.box(root, at, Vector3(width, top / 16 + 0.021, width * 1.24), rind if k % 3 else bark)
		s.box(root, at + Vector3(width * 0.48, 0, -0.012), Vector3(width * 0.29, top / 16, width * 0.49), bark)
		if k % 3 == 1:
			s.box(root, at + Vector3(0, 0.043, -width * 0.59), Vector3(width, 0.12, 0.17), leaves[k % leaves.size()])
	s.box(root, socket + Vector3(0, -0.04, 0.19), Vector3(radius, 0.22, 0.97), bark)
	s.box(root, socket + Vector3(0.014, 0.091, 0.36), Vector3(radius * 1.3, 0.105, 0.51), leaves[1])
	for i: int in count:
		var main := i == 0
		var angle := i * 2.4
		var vine := Node3D.new()
		vine.position = socket + Vector3(sin(angle) * radius * 0.54, 0.04, -0.2 if main else 0.05 + 0.19 * cos(angle))
		root.add_child(vine)
		var drop := float(lengths[1]) if main else rng.randf_range(lengths[0], lengths[1])
		var steps := ceili(drop / 0.13)
		var h := drop / steps
		for j: int in steps:
			var t := (j + 0.5) / steps
			var twist := angle + t * 11.0
			var at := Vector3(radius * sin(twist) * 0.47, -t * drop, 0.078 * sin(0.64 * twist + angle))
			var size := 0.092 if main else 0.047
			s.box(vine, at, Vector3(size, h + 0.024, size), rind if main else bark)
			if main:
				var spread := smoothstep(0.58, 0.77, t) - smoothstep(0.81, 1.0, t)
				var offset := Vector3(0.063 * cos(2.0 * twist), 0.0, -0.065 * sin(2.0 * twist) - spread * 0.37)
				s.box(vine, at + offset, Vector3(0.09, h + 0.039, 0.11), gold)
			if j % 3 != i % 3 or (main and t > 0.48):
				continue
			var side := 1.0 if j % 2 else -1.0
			var fan := at + Vector3(0.077 * side, -0.02, 0)
			var hue := (i + j) % leaves.size()
			s.box(vine, fan, Vector3(0.18, 0.09, 0.18), leaves[hue])
			s.box(vine, fan + Vector3(0.09 * side, -0.05, 0), Vector3(0.086, 0.054, 0.104), leaves[mini(hue + 1, leaves.size() - 1)])
		if ambience != null:
			ambience.sway(vine, angle, sway * (0.45 if main else 1.0))


## A woody runner gripping masonry. Root the whole patch over the coping.
## The oldest stem reaches the foot in the centre. Shorter shoots spread
## along the joints, with daylight between the fans of leaves.
func _wall_ivy(w: float, top: float, lengths: Array, leaves: Array) -> void:
	var vary := Shapes.spot_rng(root.position,532)
	var count := int(data.get("count",5))
	var bark := String(data.get("stem","68432d"))
	var dry := s.color(bark).lightened(0.18).to_html(false)
	var thick := float(data["runner"])
	for i: int in count:
		var main := i==0
		var reach := float(lengths[1]) if main else vary.randf_range(lengths[0],lengths[1])
		var x := 0.0 if main else ((i-vary.randf_range(0.11,0.89))/(count-1)-0.5)*w
		var step := vary.randf_range(-0.17,0.17)
		var width := thick if main else vary.randf_range(0.035,0.071)
		var p := Vector3(x,top+0.04,vary.randf_range(0.0,0.046))
		_beam(p+Vector3(step,0.0,-0.39),p,width,bark)
		_ivy_spray(p,leaves,vary,1.12)
		var joints := maxi(2,roundi(reach/vary.randf_range(0.28,0.41)))
		var bare := not main and vary.randf()<0.19
		var bud := vary.randf_range(0.28,0.79)
		for j: int in joints:
			var t := float(j+1)/joints
			step = step*0.62+vary.randf_range(-0.14,0.14)
			var next_x := clampf(p.x+step,x-0.44,x+0.44)
			if main:
				next_x *= 1.0-t*t*t
			var q := Vector3(next_x,top-reach*t,vary.randf_range(-0.04,0.034))
			var girth := width*(1.0-t*(0.28 if main else 0.55))
			_beam(p,q,girth,bark)
			var side := -1.0 if vary.randi()%2 else 1.0
			if main and thick>0.14:
				# A thinner strand winds round the exposed climbing stem.
				var angle := float(j)*1.45
				_beam(p+Vector3(cos(angle),0,sin(angle))*width*0.43,q+Vector3(cos(angle+1.45),0,sin(angle+1.45))*width*0.43,width*0.33,dry)
			if t<0.91 and vary.randf()<0.18:
				var fork := q+Vector3(side*vary.randf_range(0.15,0.35),-0.11,0.04)
				_beam(q,fork,0.047,dry)
				_beam(fork,fork+Vector3(side*0.093,-0.21,0.02),0.027,bark)
				if not bare:
					_ivy_spray(fork,leaves,vary,0.74)
			if not bare and (t<0.26 or absf(t-bud)<0.14 or vary.randf()<0.21):
				var size := (1.0-0.53*t)*vary.randf_range(0.78,1.36)
				_ivy_spray(q,leaves,vary,size)
			p = q


## The lit edge catches on the youngest leaves, above the darker old pair.
func _ivy_spray(p: Vector3, leaves: Array, vary: RandomNumberGenerator, size: float) -> void:
	var side := -1.0 if vary.randi()%2 else 1.0
	var centre := p+Vector3(side*0.105,-0.03,0.047)*size
	var last := leaves.size()-1
	var tone := vary.randi_range(0,maxi(0,last-2))
	s.box(root,centre,Vector3(0.34,0.21,0.17)*size,leaves[tone])
	s.box(root,centre+Vector3(side*0.12,-0.10,0.045)*size,Vector3(0.19,0.17,0.14)*size,leaves[mini(tone+1,last)])
	s.box(root,centre+Vector3(-side*0.047,0.092,0.079)*size,Vector3(0.18,0.10,0.12)*size,leaves[mini(tone+2,last)])
	if vary.randf()<0.48:
		s.box(root,centre+Vector3(-side*0.20,-0.09,0.015)*size,Vector3(0.18,0.15,0.17)*size,leaves[tone])

## Strange reeds round a pool (lake.c's 黄色叶子的怪草): clumps of tall, pale-yellow blades.
func _reeds(w: float, d: float) -> void:
	var blades: Array = _colors("colors",["c9b44a","b39a3a","d8c86a","9e8a34"])
	var tall: float = float(data.get("height",0.9))
	for clump: int in int(data.get("count",6)):
		var at := Vector3(rng.randf_range(-0.45,0.45)*w,0,rng.randf_range(-0.45,0.45)*d)
		for blade: int in 6:
			var a: float = blade*TAU/6.0+rng.randf()*0.5
			var h: float = tall*rng.randf_range(0.6,1.1)
			s.tilted_box(root,at+Vector3(cos(a)*0.06,h/2,sin(a)*0.06),Vector3(0.05,h,0.03),String(blades[(blade+clump)%blades.size()]),Vector3(sin(a)*0.25,a,cos(a)*0.25))

func _bubbles() -> void:
	if ambience != null:
		ambience.bubbles(root,Vector3(0,float(data.get("level",-0.22)),0),float(data.get("radius",1.5)),String(data.get("color","c9d8c4")),int(data.get("count",8)))

## A sawn or broken stump, rings on its top, moss at its foot.
## A stump: by its place cut higher or lower, turned, its roots and moss its own.
func _stump(w: float) -> void:
	var bark: Array = _colors("colors",["5d4b3c","6b5746","4f4034"])
	var vary: RandomNumberGenerator = Shapes.spot_rng(root.position)
	var tall: float = float(data.get("height",0.5))*vary.randf_range(0.85,1.15)
	var turn: float = vary.randf()*TAU
	s.tilted_box(root,Vector3(0,tall/2,0),Vector3(w*0.7,tall,w*0.7),String(bark[0]),Vector3(0,turn,0))
	s.tilted_box(root,Vector3(0,tall+0.01,0),Vector3(w*0.6,0.03,w*0.6),String(data.get("rings","b39a72")),Vector3(0,turn,0))
	for i: int in vary.randi_range(3,5):
		var a: float = i*TAU/4.0+0.4+turn+vary.randf_range(-0.3,0.3)
		s.tilted_box(root,Vector3(cos(a)*w*0.42,0.08,sin(a)*w*0.42),Vector3(0.3*vary.randf_range(0.8,1.2),0.14,0.14),String(bark[1]),Vector3(0,-a,0.3))
	var moss_at: float = vary.randf()*TAU
	s.shard(root,Vector3(cos(moss_at)*w*0.3,0.03,sin(moss_at)*w*0.3),Vector3(0.4,0.05,0.3),String(data.get("moss","58773d")),vary.randi())
	if data.get("axe",false):
		# A chopping stump: the axe left in it, chips about.
		s.tilted_box(root,Vector3(0.05,tall+0.3,0),Vector3(0.06,0.7,0.06),"7a5a3e",Vector3(0,0,0.5))
		s.tilted_box(root,Vector3(-0.08,tall+0.06,0),Vector3(0.22,0.14,0.04),"8a8e8a",Vector3(0,0,0.5))
		for chip: int in 5:
			s.box(root,Vector3(cos(chip*1.3)*w*0.6,0.02,sin(chip*1.9)*w*0.6),Vector3(0.12,0.03,0.06),"c9ad7c")

## 树王坟 (tree_tomb.c: 一截巨大的树桩, 少说有三, 四十人合抱那么粗, 树桩中间有一个大洞): a stump as
## wide as the box, its bark in deep ridges, the top broken off unevenly at `height`, the hole
## black in its middle, roots spreading out over the stones, moss and bracket fungus on it.
func _great_stump(w: float, d: float) -> void:
	var bark: Array = _colors("colors",["5a4836","6a5642","4a3a2c","7a6450"])
	var tall: float = float(data.get("height",1.4))
	var r: float = minf(w,d)*0.46
	var segments: int = 18
	for i: int in segments:
		var a: float = i*TAU/segments
		var h: float = tall*(0.78+0.22*absf(sin(i*2.3)))
		var wide: float = r*0.42
		s.tilted_box(root,Vector3(cos(a)*r*0.86,h/2,sin(a)*r*0.86),Vector3(wide,h,wide*0.9),String(bark[i%bark.size()]),Vector3(0,-a,0))
		if i%3==0:
			s.tilted_box(root,Vector3(cos(a)*r*1.02,h*0.3,sin(a)*r*1.02),Vector3(wide*0.5,h*0.6,wide*0.5),String(bark[(i+2)%bark.size()]),Vector3(0,-a,0))
	# The top: pale ring of wood, the black hole in the middle (a body can go down it).
	s.box(root,Vector3(0,tall*0.7,0),Vector3(r*1.5,tall*0.2,r*1.5),String(data.get("rings","9a8460")))
	s.box(root,Vector3(0,tall*0.8+0.01,0),Vector3(r*1.1,0.03,r*1.1),String(data.get("rings","9a8460")))
	s.box(root,Vector3(0,tall*0.5,0),Vector3(r*0.7,tall*0.7,r*0.7),"0d0b0a")
	# Roots over the stones, moss, fungus shelves.
	for i: int in 10:
		var a: float = i*TAU/10.0+0.3
		_beam(Vector3(cos(a)*r*0.9,0.3,sin(a)*r*0.9),Vector3(cos(a)*(r+1.2+0.4*(i%3)),0.05,sin(a)*(r+1.2+0.4*(i%3))),0.3-0.06*(i%2),_pick(bark))
		if i%2==0:
			s.shard(root,Vector3(cos(a)*(r+0.6),0.1,sin(a)*(r+0.6)),Vector3(0.5,0.1,0.4),String(data.get("moss","56713f")),i,a)
	for shelf: int in 5:
		var a: float = shelf*1.9+0.4
		s.box(root,Vector3(cos(a)*r*1.06,tall*(0.3+0.1*shelf),sin(a)*r*1.06),Vector3(0.22,0.05,0.18),["d8c8a0","c0a880"][shelf%2])

## 字条 (taolin.c: 一些先行者在桃树枝上挂了些字条以指示道路): a paper slip on a string from a bough,
## at `height`, turning in the wind.
func _paper_slip() -> void:
	var slip := Node3D.new()
	slip.position = Vector3(0,float(data.get("height",2.3)),0)
	root.add_child(slip)
	s.box(slip,Vector3(0,0.15,0),Vector3(0.012,0.3,0.012),"8a7a5a")
	s.box(slip,Vector3(0,-0.2,0),Vector3(0.16,0.4,0.012),String(data.get("paper","efe6cc")))
	for mark: int in 4:
		s.box(slip,Vector3(0,-0.06-mark*0.08,0.008),Vector3(0.07,0.03,0.004),"3a3430")
	if ambience != null:
		ambience.flutter(slip,root.position.x*0.3)

## The willow walks (road7–9.c). A map's willow_sprays palette dresses its
## planted trees. Leave the distant, batched grove willows to VoxelTree.
func _weeping_willow(variant: int) -> void:
	root.set_meta("species", "willow")
	var local := Shapes.spot_rng(root.position, variant)
	var tones: Array[String] = []
	tones.assign(tree_shapes.palettes["willow_sprays"])
	var leaves := PackedColorArray()
	for hex: String in tones:
		leaves.append(Color(hex).srgb_to_linear())
	var bark: Array = tree_shapes.barks.get("willow", VoxelTree.BARKS["willow"])
	var turn := local.randf_range(0.0, TAU)
	var lean := Vector3(cos(turn), 0.0, sin(turn))
	var rise := local.randf_range(0.90, 1.18)
	var crook := Vector3.UP * (1.06 * rise) - lean * 0.14
	var fork := Vector3.UP * (2.16 * rise) + lean * 0.21
	_beam(Vector3.DOWN * 0.12, crook + Vector3.UP * 0.14, 0.38, bark[0])
	_beam(crook, fork + Vector3.UP * 0.18, 0.30, bark[1])
	for k: int in 5:
		var angle := k * TAU / 5.0 + turn
		var foot := Vector3(cos(angle), 0, sin(angle)) * 0.34
		_beam(foot, crook * 0.61, 0.135, bark[k % bark.size()])
	# Broken bark at the bend. The damp buttresses carry a little moss.
	for k: int in 8:
		var angle := k * PI * 0.25 + turn
		var ridge := Vector3(cos(angle), 0, sin(angle))
		var top := 0.46 + 0.26 * sin(k * 2.7 + turn)
		_beam(ridge * 0.25, crook * top + ridge * 0.18, 0.062, tones[0] if k % 3 == 0 else bark[k % bark.size()])
		_beam(crook + ridge * 0.17, crook.lerp(fork, top) + ridge * 0.15, 0.047, bark[(k + 1) % bark.size()])
	var crown := VoxelCellSurface.new()
	crown.leafy = true
	crown.cell_size = 0.204
	var sunlit: Array[String] = tones.slice(1)
	crown.ellipsoid(fork + Vector3.UP * 1.08, Vector3(0.72, 0.56, 0.66), sunlit, variant)
	for i: int in 6:
		var a := turn + i * 2.40 + local.randf_range(-0.24, 0.24)
		var out := Vector3(cos(a), 0.0, sin(a))
		var bend := fork + out * 0.47 + Vector3.UP * (0.19 + i * 0.09)
		var tip := fork + out * local.randf_range(0.81, 1.19) + Vector3.UP * (0.57 + i * 0.13)
		_beam(fork, bend + out * 0.05, 0.154, bark[0])
		_beam(bend, tip, 0.088, bark[1])
		crown.ellipsoid(tip, Vector3(0.72, 0.49, 0.70), sunlit if i >= 3 else tones, variant + i)
		_willow_spray(tip, out, leaves, local)
	_leaf_mesh(crown.mesh(), tree_shapes.still_material())
	if leaf_fall != null:
		leaf_fall.plant(root.position, "willow", root.scale, crown.tones())

## One pendulous fan per fork. Crooked stems with alternating narrow leaves
## are a single coloured batch, swinging from the point where they join
## the crown. Only the leafy crown and the wood need cast shadows.
func _willow_spray(tip: Vector3, out: Vector3, leaves: PackedColorArray, local: RandomNumberGenerator) -> void:
	var poses: Array[Transform3D] = []
	var shades := PackedColorArray()
	var across := out.cross(Vector3.UP)
	var reach := local.randf_range(0.72, 1.0)
	for i: int in 7:
		var side := (i - 3) * 0.156
		var drop := (tip.y - 0.51) * reach * local.randf_range(0.55, 1.0)
		var bow := local.randf_range(0.24, 0.59)
		var phase := local.randf_range(0.0, TAU)
		var previous := across * side * 0.38
		var steps := ceili(drop / 0.21)
		for j: int in steps:
			var t := float(j + 1) / steps
			var wave := sin(t * 5.7 + phase)
			var at := across * (side * (0.38 + 0.91 * sqrt(t)) + wave * 0.062)
			at += out * (bow * sin(2.3 * t) + 0.16 * sqrt(t)) + Vector3.DOWN * drop * t
			var along := previous.direction_to(at)
			var left := along.cross(out).normalized()
			var frame := Basis(left, along, left.cross(along))
			var length := previous.distance_to(at)
			var width := lerpf(0.052, 0.024, t)
			poses.append(Transform3D(frame.scaled_local(Vector3(width, length + 0.018, width)), (at + previous) * 0.5))
			shades.append(leaves[i % 2])
			var tilt := (0.42 + wave * 0.21) * (1.0 if j % 2 else -1.0)
			var leaf := frame * Basis(Vector3.UP, phase + t * 1.2) * Basis(Vector3.BACK, tilt)
			var size := local.randf_range(0.24, 0.38) * (1.0 - t * 0.36)
			poses.append(Transform3D(leaf.scaled_local(Vector3(size * 0.29, size, 0.055)), at + leaf.y * size * 0.27))
			var shade := clampf(0.36 + wave * 0.18 + 0.7 * (bow - 0.3) + t * 0.12, 0.0, 1.0)
			shades.append(leaves[roundi(shade * (leaves.size() - 1))])
			previous = at
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = s.cube
	batch.instance_count = poses.size()
	for k: int in poses.size():
		batch.set_instance_transform(k, poses[k])
		batch.set_instance_color(k, shades[k])
	var fan := MultiMeshInstance3D.new()
	fan.position = tip
	fan.multimesh = batch
	fan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fan.material_override = tree_shapes.still_material()
	root.add_child(fan)
	VoxelCrown.leaves(fan, VoxelCrown.around(poses), true)
	if ambience != null:
		ambience.sway(fan, local.randf_range(0.0, TAU), local.randf_range(0.043, 0.072))

## Old trees over a precipice. Jointed branches bend back into the wind,
## fork into thinner wood and sometimes carry a paper votive on a cord.
func _bare_limb(base: Vector3, axis: Vector3, length: float, thick: float, generation: int, bark: Array, random: RandomNumberGenerator) -> void:
	var p := base
	var direction := axis
	var next := p
	for i: int in 3:
		direction = (direction+Vector3(random.randf_range(-0.35,0.35),random.randf_range(-0.14,0.24),random.randf_range(-0.32,0.32))).normalized()
		next = p + direction*length/3
		var width := thick*(1.0-i*0.18)
		_beam(p-direction*width*0.14,next+direction*width*0.12,width,String(bark[0]))
		if generation>=2:
			var ridge := direction.cross(Vector3.FORWARD).normalized()*width*0.43
			_beam(p+ridge,next+ridge,width*0.23,String(bark[1]))
		if generation>0:
			var a := i*2.4+random.randf_range(-0.48,0.48)
			var fork := (direction*0.55+Vector3(cos(a),random.randf_range(-0.33,0.63),sin(a))).normalized()
			_bare_limb(next,fork,length*random.randf_range(0.46,0.74),width*0.51,generation-1,bark,random)
		p = next
	if generation==1 and data.has("ties") and random.randf()<0.42:
		var strip := Node3D.new()
		root.add_child(strip)
		strip.position = p
		strip.rotation.y = random.randf_range(-1.3,1.3)
		var colors: Array = data["ties"]
		var dye := String(colors[random.randi_range(0,colors.size()-1)])
		var drop := random.randf_range(0.28,0.75)
		s.box(strip,Vector3(0,-0.12,0),Vector3(0.016,0.25,0.018),"997956")
		s.box(strip,Vector3(0,-0.25-drop*0.5,0),Vector3(0.135,drop,0.03),dye)
		s.box(strip,Vector3(0,-0.27,0),Vector3(0.16,0.048,0.047),"b5915a")
		if ambience != null:
			ambience.sway(strip,random.randf_range(0,TAU),0.17)

## Thin shelves of needles on an old mountain pine. The low boughs reach
## sideways and the leader bends back over the trunk, leaving gaps of sky.
func _cloud_pine(variant: int) -> void:
	var vary := Shapes.spot_rng(root.position,variant)
	var bark: Array[String] = ["37251f","613b29","805736","452c24"]
	var greens: Array[String] = ["173937","22553f","3a7745","669640","9fbc50","d9d980"]
	if not data.get("colors",[]).is_empty():
		greens.assign(data["colors"])
	var ribbons: Array = data.get("ties",[])
	var turn := Basis(Vector3.UP,variant*PI+sin(variant*1.7)*0.56)
	var spine: Array[Vector3] = [
		Vector3.ZERO,Vector3(0.19,0.96,0.07),Vector3(-0.11,1.83,-0.08),Vector3(0.64,2.54,0.02),
		Vector3(0.21,3.13,0.13),Vector3(0.74,3.72,-0.17),Vector3(0.39,4.38,0.06)]
	for i: int in range(1,spine.size()):
		spine[i] = turn*spine[i]
		_pine_limb(spine[i-1],spine[i],0.266-0.03*i,bark,vary)
	for i: int in 6:
		var angle := i*TAU/6+variant
		var toe := Vector3(cos(angle),0,sin(angle))*vary.randf_range(0.42,0.69)
		_beam(spine[1]*0.59,toe*0.64+Vector3.UP*0.11,0.155,bark[i%4])
		_beam(toe*0.49+Vector3.UP*0.158,toe+Vector3.UP*0.032,0.104,bark[0])
		s.box(root,toe*0.65+Vector3.UP*0.165,Vector3(0.148,0.092,0.17),greens[mini(2,greens.size()-1)])
	var tips: Array[Vector3] = [
		Vector3(-1.56,2.66,0.24),Vector3(1.82,2.78,-0.12),
		Vector3(0.73,3.25,1.06),Vector3(-0.58,3.42,-1.05),
		Vector3(1.47,3.81,-0.59),Vector3(-0.64,3.94,0.42)]
	var crown := VoxelCellSurface.new()
	crown.cell_size = 0.17
	crown.leafy = true
	var pivot := Vector3.UP*2.1
	for i: int in tips.size():
		var start: Vector3 = spine[2+i/2]
		var tip: Vector3 = turn*tips[i]+Vector3.UP*vary.randf_range(-0.14,0.14)
		var side := (tip-start).cross(Vector3.UP).normalized()
		var elbow := start.lerp(tip,0.48)+side*vary.randf_range(-0.36,0.36)+Vector3.UP*0.21
		var wrist := elbow.lerp(tip,0.69)-Vector3.UP*0.19
		_pine_limb(start,elbow,0.116-i*0.008,bark,vary)
		_beam(elbow,wrist,0.112,bark[1])
		_beam(wrist,tip,0.08,bark[0])
		var tones: Array[String] = greens.slice(1) if i>=3 and greens.size()>3 else greens
		crown.ellipsoid(tip-pivot,Vector3(0.82,0.264,0.61),tones,variant+i)
		for sign_side: float in [-1.0,1.0]:
			var fan := wrist.lerp(tip,0.45)+side*sign_side*vary.randf_range(0.48,0.77)+Vector3.UP*vary.randf_range(-0.11,0.19)
			_beam(wrist,fan,0.065,bark[0])
			crown.ellipsoid(fan-pivot,Vector3(0.512,0.195,0.417),tones,variant+i*7)
		if i<4 and not ribbons.is_empty():
			var knot := elbow.lerp(wrist,vary.randf_range(0.12,0.76))
			var silk := Node3D.new()
			silk.position = knot
			root.add_child(silk)
			var length := vary.randf_range(0.46,0.71)+0.115*i
			var dye := String(ribbons[posmod(i+variant,ribbons.size())])
			s.box(root,knot,Vector3(0.182,0.175,0.181),dye)
			s.box(root,knot-Vector3.UP*0.091,Vector3(0.138,0.042,0.099),"ebb64b")
			s.tilted_box(silk,Vector3(0.045,-length*0.5,0),Vector3(0.112,length,0.043),dye,Vector3(0,0,0.13))
			s.tilted_box(silk,Vector3(-0.083,-length*0.32,0.042),Vector3(0.078,length*0.64,0.044),dye,Vector3(0,0,-0.35))
			if ambience != null:
				ambience.sway(silk,vary.randf_range(0,TAU),0.18)
	crown.ellipsoid(spine[-1]-pivot,Vector3(1.076,0.39,0.855),greens.slice(maxi(0,greens.size()-4)),variant)
	_leaf_mesh(crown.mesh(),tree_shapes.material()).position = pivot

## An old cypress. Long bark plates twist around a crooked trunk. Its lower
## arms are almost bare, while the younger forks hold fans of upright sprays.
func _old_cypress(variant: int) -> void:
	root.set_meta("species","cypress")
	var vary := Shapes.spot_rng(root.position,variant)
	var greens: Array[String] = ["153330","205045","307053","55874e","85a64d","b5c861"]
	if not data.get("colors",[]).is_empty():
		greens.assign(data["colors"])
	var tips: Array[String] = greens.slice(1) if greens.size()>4 else greens
	var wood := VoxelCellSurface.new()
	wood.cell_size = 0.084
	var crown := VoxelCellSurface.new()
	crown.cell_size = 0.184
	crown.leafy = true
	var pivot := Vector3.UP*2.45
	var turn := Basis(Vector3.UP,variant*2.4)
	var lean := vary.randf_range(0.52,1.15)
	var spine: Array[Vector3] = [
		Vector3.ZERO,Vector3(0.03,0.86,0),Vector3(-0.10,1.9,0.08),
		Vector3(0.31,2.68,0.11),Vector3(0.11,3.55,-0.05),Vector3(0.62,4.17,-0.13),
		Vector3(0.45,5.03,0.09),Vector3(0.74,5.75,0.12),Vector3(0.54,6.49,0.22)]
	for i: int in spine.size():
		spine[i] = turn*(spine[i]*Vector3(lean,1.0,1.0))
	_cypress_bark(wood,spine,variant)

	# Dry snag below the living wood. The broken tip has weathered silver.
	var stub := spine[2]+turn*Vector3(-0.67,0.39,0.1)
	_locust_limb(wood,spine[2],stub,0.129,"573828")
	_locust_limb(wood,stub,stub+turn*Vector3(-0.22,0.29,-0.08),0.081,"a38d6c")
	for i: int in 8:
		var stem := spine[2+i/2].lerp(spine[3+i/2],0.28 if i%2==0 else 0.82)
		var angle := i*2.4+vary.randf_range(-0.35,0.35)
		var out := turn*Vector3(cos(angle),0,sin(angle))
		var side := out.cross(Vector3.UP)
		var reach := vary.randf_range(1.27,1.68)-0.095*i
		var elbow := stem+out*reach*0.46+Vector3.UP*0.47
		var joint := elbow+out*reach*0.43+side*vary.randf_range(-0.38,0.38)
		joint.y += -0.17+0.055*i
		_locust_limb(wood,stem,elbow,0.166-0.009*i,"503426")
		_locust_limb(wood,elbow,joint,0.113,"694432")
		for fan: int in range(-1,2):
			var tip := joint+side*fan*0.36+out*(0.31 if fan==0 else 0.12)
			tip.y += vary.randf_range(0.19,0.51)+0.042*i
			_locust_limb(wood,joint,tip,0.083,"53372d")
			var salt := variant*29+i*3+fan
			crown.ellipsoid(tip-pivot,Vector3(0.38,0.32,0.36),greens,salt)
			var shoot := tip+out*0.16+side*fan*0.12+Vector3.UP*vary.randf_range(0.21,0.42)
			crown.ellipsoid(shoot-pivot,Vector3(0.24,0.38,0.23),tips,salt+7)
	for i: int in 4:
		var fork := turn*Vector3(cos(i*2.4),0,sin(i*2.4))
		var top := spine[-1]-Vector3.UP*0.23*i+fork*0.14*i
		crown.ellipsoid(top-pivot,Vector3(0.39,0.51,0.38),tips,variant+i)
	_mesh_node(wood.mesh(),tree_shapes.still_material()).name = "CypressWood"
	var leaves := _leaf_mesh(crown.mesh(),tree_shapes.material())
	leaves.name = "CypressCrown"
	leaves.position = pivot


## Cut the stem in horizontal sections. A dark seam winds up between each
## pair of pale strips, continuing over the bends and into the next section.
func _cypress_bark(wood: VoxelCellSurface, spine: Array[Vector3], variant: int) -> void:
	var bark: Array[Color] = [Color("352421"),Color("533326"),Color("764e39"),Color("94664a"),Color("a88665")]
	for i: int in range(1,spine.size()):
		var a := spine[i-1]/wood.cell_size
		var b := spine[i]/wood.cell_size
		for y: int in range(roundi(a.y),roundi(b.y)):
			var center := a.lerp(b,inverse_lerp(a.y,b.y,float(y)))
			var radius := maxf(1.4,3.23-0.029*y)+maxf(0.0,1.15-y*0.12)
			var ring := ceili(radius)
			for x: int in range(-ring,ring+1):
				for z: int in range(-ring,ring+1):
					var v := Vector2(x,z)
					var rib := v.angle()*9.0+y*0.16+variant
					var ridge := cos(rib)
					if v.length()>radius+ridge*0.35:
						continue
					var tone := 0 if ridge< -0.48 else (1+posmod(roundi(rib/TAU),3))
					if ridge>0.86 and y%17<6:
						tone = 4
					wood.cells[Vector3i(roundi(center.x)+x,y,roundi(center.z)+z)] = bark[tone]

## One tree placed by hand (a ring round a clearing, a pine marked by knives): `species`,
## `scale`, `variant`; `marks` cuts pale slashes in its bark toward +z (epath1.c's 记号).
func _lone_tree() -> void:
	var size: float = float(data.get("scale",1.0))
	root.scale = Vector3.ONE*size
	if data.get("species","")=="bare":
		var local := Shapes.spot_rng(root.position,int(data.get("variant",0)))
		var bark: Array = _colors("colors",["211f2b","424152"])
		var lean := Vector3(local.randf_range(-0.37,0.37),1.0,0.1).normalized()
		for i: int in 6:
			var out := Vector3(cos(i*2.4),0,sin(i*2.4))
			var foot := out*local.randf_range(0.36,0.74)
			var knee := foot+Vector3.UP*local.randf_range(0.56,0.84)
			_beam(lean*1.05,knee,0.19,String(bark[0]))
			_beam(knee,foot*1.52,0.135,String(bark[0]))
			s.shard(root,foot,Vector3(1.03,local.randf_range(1.25,1.9),0.95),String(bark[i%2]),i)
		_bare_limb(Vector3.ZERO,lean,float(data.get("height",3.6)),0.48,3,bark,local)
		return
	if data.get("charred",false):
		# What a fire left of it (第八章 B, DECISIONS「舞台道具」): the trunk black and split, a few bare
		# boughs standing out of it, no leaves, ash and fallen sticks at its foot.
		var char_colors: Array = _colors("colors",["1e1a17","2a2422","141210"])
		var tall: float = float(data.get("height",3.2))
		s.box(root,Vector3(0,tall*0.5,0),Vector3(0.34,tall,0.3),String(char_colors[0]))
		s.box(root,Vector3(0.1,tall*0.55,-0.08),Vector3(0.16,tall*0.9,0.14),String(char_colors[1]))
		for i: int in 4:
			var a: float = i*1.7+0.4
			s.tilted_box(root,Vector3(cos(a)*0.5,tall*0.78+i*0.18,sin(a)*0.5),Vector3(0.1,1.2,0.1),_pick(char_colors),Vector3(sin(a)*0.8,0,-cos(a)*0.8))
		for stick: int in 5:
			s.tilted_box(root,Vector3(rng.randf_range(-0.7,0.7),0.05,rng.randf_range(-0.7,0.7)),Vector3(0.06,0.06,rng.randf_range(0.3,0.7)),String(char_colors[stick%3]),Vector3(0,rng.randf()*TAU,0))
		s.box(root,Vector3(0,0.04,0),Vector3(1.2,0.08,1.1),"2a2622")
		return
	var variant: int = int(data.get("variant",rng.randi_range(0,5)))
	var species: String = String(data.get("species","tall_pine"))
	if species=="bamboo" and data.get("mottled",false):
		if _bamboo == null:
			_bamboo = Bamboo.new()
		_bamboo.plant(root,tree_shapes,data,variant,leaf_fall)
		return
	if species in ["mountain_pine","old_pine"] and data.get("layered",false):
		_cloud_pine(variant)
		return
	if species=="cypress" and data.get("layered",false):
		_old_cypress(variant)
		return
	if data.get("layered", false) and data.get("colors", []).size() == 8:
		Boughs.new().build(root, species, variant, data["colors"], ambience, leaf_fall)
		return
	if species == "willow" and tree_shapes.palettes.get("willow_sprays", []).size() >= 2:
		_weeping_willow(variant)
		return
	tree_shapes.build(root,s,species,variant,Transform3D.IDENTITY,null,data.get("colors",[]))
	if leaf_fall != null:
		leaf_fall.plant(root.position,species,root.scale,tree_shapes.leaf_tones(species,variant,data.get("colors",[])))
	if data.get("marks",false):
		for cut: int in 3:
			s.tilted_box(root,Vector3(-0.06+cut*0.07,1.0+cut*0.18,0.2),Vector3(0.04,0.3,0.03),"d9c39a",Vector3(0,0,0.5-cut*0.4))

## A thicket closing a way: a row of leafy clumps across the width, knee to chest high,
## a few twigs out of them (a door's look: it goes when the way is found). `colors` the
## leaves, `height` the tallest clump in metres.
func _thicket(w: float, d: float) -> void:
	var leaf: Array = _colors("colors",["3f5a2e","4b6a36","5a7a3f","6b8a46"])
	var vary: RandomNumberGenerator = Shapes.spot_rng(root.position)
	var tall: float = float(data.get("height",1.4))
	var clumps: int = maxi(3,int(round(w/0.9)))
	for i: int in clumps:
		var x: float = (-w/2.0+w*(i+0.5)/clumps)
		var size := Vector3(w/clumps*vary.randf_range(1.1,1.5),tall*vary.randf_range(0.6,1.0),d*vary.randf_range(0.9,1.3))
		var at := Vector3(x,size.y*0.45,vary.randf_range(-0.08,0.08)*d)
		s.box(root,at,size,_pick(leaf))
		s.box(root,at+Vector3(vary.randf_range(-0.15,0.15),size.y*0.3,vary.randf_range(-0.1,0.1)),size*Vector3(0.6,0.5,0.7),_pick(leaf))
		for twig: int in vary.randi_range(1,3):
			s.tilted_box(root,Vector3(x+vary.randf_range(-0.3,0.3),size.y*0.85,vary.randf_range(-0.2,0.2)*d),Vector3(0.035,0.5,0.035),"5d4a33",Vector3(vary.randf_range(-0.35,0.35),0,vary.randf_range(-0.35,0.35)))


## A notice on a post by a path (clearing.c's 牌子: 官府告示), its words in `text`.
func _notice_post(w: float) -> void:
	var wood: Array = _colors("colors",["6a5038","7d6044","8e7352"])
	# `tilt`: the post has settled askew; `worn`: 0..1, the board split and gone at its ends
	# (road3.c: 牌子看起来经过长时间的日晒雨淋，已破烂不堪), its roof gone.
	var tilt: float = float(data.get("tilt",0.0))
	if tilt != 0.0:
		root.rotation.z = tilt
	if data.has("trigram"):
		const TrigramPost = preload("res://presentation/voxel/props/voxel_trigram_post.gd")
		TrigramPost.new(s, root).build(data, wood)
		return
	var worn: float = float(data.get("worn",0.0))
	s.tilted_box(root,Vector3(0,0.75,0),Vector3(0.14,1.5,0.14),String(wood[0]),Vector3(0,0,0.04))
	s.box(root,Vector3(0,1.42,0.04),Vector3(maxf(w,0.9),0.62,0.08),String(wood[2]))
	s.box(root,Vector3(0,1.42,0.085),Vector3(maxf(w,0.9)-0.1,0.52,0.02),String(data.get("paper","d8ccaa")))
	if worn > 0.0:
		var vary: RandomNumberGenerator = Shapes.spot_rng(root.position)
		var hex: String = String(data.get("hole","3a2e22"))
		for i: int in ceili(worn*6.0):
			s.box(root,Vector3(vary.randf_range(-0.45,0.45)*maxf(w,0.9),1.42+vary.randf_range(-0.26,0.26),0.1),Vector3(vary.randf_range(0.1,0.28),vary.randf_range(0.03,0.1),0.012),hex)
	else:
		s.box(root,Vector3(0,1.78,0.04),Vector3(maxf(w,0.9)+0.12,0.08,0.14),String(wood[1]))
	if data.has("text"):
		var title := Label3D.new()
		title.text = VoxelLettering.words(data)
		title.position = Vector3(0,1.42,0.1)
		title.pixel_size = 0.0045
		title.font_size = 40
		title.width = 180.0
		title.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		# `blur` (road3.c: 模糊的字迹): the letters nearly gone into the wood.
		title.modulate = Color("3a2a1e",0.55 if data.get("blur",false) else 1.0)
		title.outline_size = 0
		VoxelLettering.lay(title,Vector2(maxf(w,0.9)-0.14,0.5))
		root.add_child(title)

## Low tilled rows in the field beyond a cut-away building. Each ridge
## has its own run of shoots, interrupted by small stretches of bare sand.
func _furrows(w: float, d: float, soil: Array) -> void:
	var local := Shapes.spot_rng(root.position, 649)
	var n := ceili(w/1.79)
	var span := w/n
	for i: int in n:
		var x := (i+0.5)*span-w/2
		var z := -d/2
		while z < d/2-0.01:
			var length := minf(d/2-z,local.randf_range(1.45,2.67))
			var bed := Vector3(x,0.024,z+length*0.5)
			z += length
			# The centre is under the building. Leave that part of the backdrop plain.
			if absf(x)+span*0.5 < w*0.2 and absf(bed.z)+length*0.5 < d*0.17:
				continue
			var width := span*local.randf_range(0.76,0.96)
			s.box(root,bed,Vector3(width,0.059,length),soil[local.randi_range(1,soil.size()-1)])
			var top := bed+Vector3(local.randf_range(-0.069,0.069),0.063,0)
			s.box(root,top,Vector3(width*0.746,0.079,length),soil[local.randi_range(1,soil.size()-1)])
			if local.randf() < 0.13:
				continue
			var runner := top+Vector3(local.randf_range(-0.33,0.33),0.057,0)
			s.box(root,runner,Vector3(0.068,0.042,length),"61742b")
			var leaves := local.randi_range(3,6)
			for j: int in leaves:
				var side := 2*(j%2)-1
				var start := runner+Vector3(side*local.randf_range(0.076,0.398),local.randf_range(0.017,0.084),(float(j)/leaves-0.5)*length)
				var angle := Vector3(0.22,local.randf_range(-0.78,0.78),side*0.19)
				var leaf: String = ["2c5429","395e24","50732d","688436","8d9a36"][local.randi_range(0,4)]
				s.tilted_box(root,start,Vector3(local.randf_range(0.34,0.66),0.066,0.362),leaf,angle)
				if j == 3:
					s.tilted_box(root,start+Vector3.UP*0.033,Vector3(0.257,0.073,0.421),leaf,angle)
				if j == 1 and local.randf()<0.127:
					s.box(root,start+Vector3.UP*0.061,Vector3(0.127,0.083,0.113),"efb02e")

## The ground far below (under a tree's crown, a ledge): a slab of forest floor and the
## tops of the trees on it, set down by `elevation` into the haze, a lighter `clearing` patch
## (`roofs`: that many little houses in it, a town far below).
func _far_ground(w: float, d: float) -> void:
	var floor_colors: Array = _colors("colors",["3f4a2e","465233","4d5a37"])
	if data.has("yurts"):
		_felt_camp(w, d, floor_colors)
		return
	if data.get("swells", false):
		if not data.get("shelves",[]).is_empty():
			_turf_shelves(data["shelves"])
		_grass_swells(w, d, floor_colors)
		return
	s.box(root,Vector3(0,-0.2,0),Vector3(w,0.4,d),String(floor_colors[0]))
	if data.get("furrows",false) and floor_colors.size() > 1:
		_furrows(w, d, floor_colors)
	if data.has("clearing"):
		var c: Array = data["clearing"]
		s.box(root,Vector3(float(c[0]),0.01,float(c[1])),Vector3(float(c[2]),0.04,float(c[3])),String(data.get("clearing_color","5f7a3e")))
	if data.get("hamlet", false) and data.has("clearing"):
		_hamlet(data["clearing"], int(data.get("roofs", 0)))
	elif data.has("clearing") and int(data.get("roofs",0)) > 0:
		# A town seen far down in its clearing (ladder3.c: 雪亭镇就在西边不远的山下): little
		# houses of pale walls under dark roofs, packed together.
		var c: Array = data["clearing"]
		for i: int in int(data["roofs"]):
			var size := Vector2(rng.randf_range(0.7,1.4),rng.randf_range(0.6,1.0))
			var at := Vector3(float(c[0])+rng.randf_range(-0.42,0.42)*float(c[2]),0,float(c[1])+rng.randf_range(-0.42,0.42)*float(c[3]))
			s.box(root,at+Vector3(0,0.3,0),Vector3(size.x,0.6,size.y),_pick(_colors("walls",["c8c0ac","b8b09c","d0c8b4"])))
			s.box(root,at+Vector3(0,0.68,0),Vector3(size.x+0.2,0.2,size.y+0.2),_pick(_colors("roof_colors",["4a4e50","3e4446","565a58"])))
	if data.has("lane"):
		preload("res://presentation/voxel/props/voxel_lane.gd").draw(s, root, ambience, data["lane"], w, d)
	var crowns: Array = _colors("crowns",["1f3a2c","2b4b35","264430","345a3b"])
	var pines: bool = data.get("pines", false)
	var grove := Shapes.spot_rng(root.position, 49)
	for i: int in int(data.get("trees",40)):
		var at := Vector3(rng.randf_range(-0.48,0.48)*w,0,rng.randf_range(-0.48,0.48)*d)
		if data.has("clearing"):
			var c: Array = data["clearing"]
			if absf(at.x-float(c[0]))<float(c[2])*0.5 and absf(at.z-float(c[1]))<float(c[3])*0.5:
				continue
		var size: float = rng.randf_range(0.8,1.6)
		if pines:
			# Higher stands emerge above the mist in loose groups. Only their
			# tapering tops can be seen from up here.
			var rise: float = sin(at.x * 0.38 + cos(at.z * 0.3)) + sin(at.z * 0.61)
			var h: float = size * (3.65 + rise * 0.65)
			var lean := Vector3(grove.randf_range(-0.38, 0.38), h, grove.randf_range(-0.38, 0.38))
			var hue: int = grove.randi_range(0, crowns.size() - 1)
			for j: int in 6:
				var t: float = float(j) / 6.0
				var radius: float = (1.86 - t * 1.51) * size
				var axis: float = grove.randf_range(0.0, PI)
				var patch := Vector3(radius, h * (0.49 - 0.24 * t), radius * 0.81)
				var rot := Vector3(grove.randf_range(-0.14, 0.14), axis, 0.13)
				s.tilted_box(root, at + lean * (0.22 + t * 0.82), patch, String(crowns[mini(hue + j / 4, crowns.size() - 1)]), rot)
			continue
		s.box(root,at+Vector3(0,size*0.9,0),Vector3(size*1.6,size*1.4,size*1.5),_pick(crowns))
		s.box(root,at+Vector3(0,size*1.8,0),Vector3(size*0.9,size*0.8,size*0.9),_pick(crowns))


## The two sides of a lane are still legible through the cloud cover.
func _hamlet(c: Array, count: int) -> void:
	var walls := _colors("walls", ["c8c0ac", "b8b09c", "d0c8b4"])
	var tiles := _colors("roof_colors", ["394659", "304758", "504b54"])
	var columns := maxi(1, ceili(sqrt(count * float(c[2]) / float(c[3]))))
	var rows := ceili(float(count) / columns)
	var pitch := Vector2(float(c[2]) / columns, float(c[3]) / rows)
	for i: int in count:
		var row := i / columns
		var x := (i % columns + 0.5 + rng.randf_range(-0.09, 0.09)) * pitch.x
		var z := (row + (0.36 if row < rows / 2 else 0.64)) * pitch.y
		var at := Vector3(x + float(c[0]) - float(c[2]) / 2, 0, z + float(c[1]) - float(c[3]) / 2)
		var w := pitch.x * rng.randf_range(0.55, 0.77)
		var d := pitch.y * rng.randf_range(0.43, 0.64)
		var h := rng.randf_range(0.63, 0.94) + (0.75 if i % 5 == 2 else 0.0)
		var roof := _pick(tiles)
		s.box(root, at + Vector3.UP * h * 0.5, Vector3(w, h, d), _pick(walls))
		if i % 3 != 0:
			s.window(root, at + Vector3(0, h - 0.34, d * 0.5), Vector3(w * 0.57, 0.22, 0.04))
		for k: int in 4:
			var depth := (d + 0.23) * (1.0 - k * 0.26)
			s.box(root, at + Vector3.UP * (h + 0.057 + k * 0.114), Vector3(w + 0.21, 0.114, depth), roof)
		s.box(root, at + Vector3.UP * (h + 0.49), Vector3(w + 0.29, 0.08, 0.11), "697071")


## A glimpse of tents beyond the walkable land. Their offsets, like the
## clearing, are local to this patch. Use the same felt, roof seams,
## south-facing flaps and smoking crowns as the full-size yurts.
func _felt_camp(w: float, d: float, tones: Array) -> void:
	var circles := PackedVector3Array()
	for look: Dictionary in data["yurts"]:
		var offset: Array = look["offset"]
		var radius := float(look["radius"])
		var tent := Node3D.new()
		tent.position = Vector3(offset[0], 0, offset[1])
		root.add_child(tent)
		s.merge(tent, root)
		preload("res://presentation/voxel/props/voxel_yurt.gd").new().build(s, tent, ambience, radius, look)
		circles.append(Vector3(offset[0], radius, offset[1]))

	var local := Shapes.spot_rng(root.position, 71)
	var geometry := root.get_parent() as VoxelMapGeometry
	var clearing: Array = data.get("clearing", [])
	var earth := Color(String(data.get("clearing_color", "b69760")))
	var low := Color(String(tones[0]))
	var sage := Color(String(tones[mini(1, tones.size() - 1)]))
	var gold := Color(String(tones[mini(2, tones.size() - 1)]))
	# Stagger short banks of turf across the wind. Flatten the ground under
	# each tent and leave a broken line of trampled grass at the clearing.
	const PITCH := 0.375
	for row: int in ceili(d / PITCH):
		var z := (row + 0.5) * PITCH - d * 0.5
		var x := -w * 0.5
		while x < w * 0.5:
			var run := minf(PITCH * local.randi_range(1, 4), w * 0.5 - x)
			var u := x + run * 0.5
			x += run
			# Exposed corners crumble and step down like the actual landmass.
			var margin := Vector2(w, d) * 0.5 - Vector2(u, z).abs()
			var rim := minf(margin.x, margin.y) - 0.66 * maxf(0.0, 3.7 - margin.x - margin.y)
			rim += 0.59 * sin(1.74 * z + u * 0.84) + 0.23 * cos(3.6 * u - z * 0.88)
			if rim < -0.1:
				continue
			var bank := 1.0 - smoothstep(0.0, 1.45, rim)
			var edge := INF
			for circle: Vector3 in circles:
				edge = minf(edge, Vector2(u - circle.x, z - circle.z).length() - circle.y)
			if not clearing.is_empty():
				var dx := (u - float(clearing[0])) / (0.5 * float(clearing[2]))
				var dz := (z - float(clearing[1]) + 0.31 * sin(u * 1.5)) / (0.5 * float(clearing[3]))
				edge = minf(edge, Vector2(dx, dz).length() - 0.88)
			var swell := sin(z * 1.51 - u * 0.7 + cos(u * 0.86 + z * 0.32))
			var ripple := 0.61 * swell + 0.39 * sin(0.75 * u + z * 0.68)
			var rise := snappedf((0.10 + 0.20 * ripple) * smoothstep(0.8, 2.6, edge) - bank * 0.33, 0.075)
			var weight := snappedf(clampf(0.43 + 0.41 * ripple + local.randf_range(-0.12, 0.12), 0, 1), 0.125)
			var tint := low.lerp(sage, minf(1.0, weight * 2)).lerp(gold, maxf(0.0, weight * 2 - 1))
			if edge < local.randf_range(-0.34, 0.38):
				tint = earth.darkened(0.035 * local.randi_range(0, 4))
			if rim < 2.9:
				var depth := 1.6 + 0.29 * local.randi_range(0, 3)
				var soil := earth.darkened(0.45 + 0.065 * local.randi_range(0, 3))
				s.box(root, Vector3(u, -0.49 - depth * 0.5, z), Vector3(run, depth, PITCH), soil.to_html(false))
			s.box(root, Vector3(u, (rise - 0.5) * 0.5, z), Vector3(run, rise + 0.5, PITCH), tint.to_html(false))
			if edge > 0.22 and geometry != null and geometry.foliage != null and local.randf() < 0.52 + 0.28 * swell:
				var tuft := Vector3(u, rise, z + local.randf_range(-0.13, 0.13))
				var kind := VoxelFoliage.PLUME if ripple > 0.04 else 0
				geometry.foliage.plant(root.transform * tuft, kind, local.randf_range(0.58, 1.18), local.randf() * TAU)


## The hills beyond a grassland. A single low relief below the playable surface;
## its outer folds thin out into the drifting mist and the land further below.
func _grass_swells(w: float, d: float, tones: Array) -> void:
	var low := Color(String(tones[0])).srgb_to_linear()
	var grass := Color(String(tones[mini(1, tones.size() - 1)])).srgb_to_linear()
	var straw := Color(String(tones[mini(2, tones.size() - 1)])).srgb_to_linear()
	var geometry := root.get_parent() as VoxelMapGeometry
	var rim := Vector2.ZERO
	if geometry != null and geometry.landmass != null:
		var step := VoxelLandmass.PATCH / VoxelMapGeometry.UNIT
		for patch: Vector2i in geometry.landmass.patches:
			var center := (Vector2(patch) + Vector2(0.5, 0.5)) * step
			rim = rim.max((center - Vector2(root.position.x, root.position.z)).abs())
	if rim == Vector2.ZERO:
		rim = Vector2(w, d) * 0.16
	var plane := PlaneMesh.new()
	plane.size = Vector2(w, d)
	plane.subdivide_width = mini(ceili(w), 160)
	plane.subdivide_depth = mini(ceili(d * 1.4), 160)
	var arrays: Array = plane.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var shades := PackedColorArray()
	shades.resize(points.size())
	var tufts := PackedInt32Array()
	for i: int in points.size():
		var p := points[i]
		var warp := sin(p.x * 0.22 + p.z * 0.12) * 1.25 + cos(p.x * 0.61 - p.z * 0.13) * 0.65
		var wave := p.z - p.x * 0.27 + warp
		var crest := sin(wave * 0.60 + sin(p.x * 0.31)) * 0.57 + sin(p.x * 0.32 + p.z * 0.17) * 0.33
		crest += cos(wave * 1.41 + p.x * 0.18) * 0.10
		var t := clampf(0.51 + crest * 0.60 + sin(wave * 2.8 + p.x * 0.23) * 0.09, 0.0, 1.0)
		var tint := low.lerp(grass, minf(1.0, t * 2.0)).lerp(straw, maxf(0.0, t * 2.0 - 1.0))
		var beyond := (Vector2(p.x, p.z).abs() - rim).max(Vector2.ZERO).length()
		var mist := smoothstep(0.4, 14.0, beyond - crest * 2.7)
		var edge := maxf(absf(p.x) / w, absf(p.z) / d)
		tint.a = (0.89 - mist * 0.75) * (1.0 - smoothstep(0.38, 0.5, edge))
		p.y = minf(-0.72 - root.position.y, snappedf(crest * 0.55 - mist * 0.8, 0.11))
		points[i] = p
		shades[i] = tint
		if tint.a > 0.45 and (absf(p.x) > rim.x - 4.0 or absf(p.z) > rim.y - 4.0):
			tufts.append(i)
	# Tilt the normals to catch the raking sun on each side of a fold.
	var stride := plane.subdivide_width + 2
	for i: int in range(stride, points.size() - stride):
		if i % stride == 0 or i % stride == stride - 1:
			continue
		var slope := (points[i + 1] - points[i - 1]).cross(points[i + stride] - points[i - stride]).normalized()
		normals[i] = slope if slope.y > 0.0 else -slope
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	arrays[Mesh.ARRAY_COLOR] = shades
	var hills := ArrayMesh.new()
	hills.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = -7 # Above VoxelOutside's mist, under smoke and water.
	_mesh_node(hills, material).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not tufts.is_empty():
		_hill_brush(points, shades, tufts, low, material)


## Short ledges below the cut bank. Follow the generated landmass, including
## its exit trails, without extending the walkable area onto the distant hills.
func _turf_shelves(tones: Array) -> void:
	var terrain := root.get_parent() as VoxelMapGeometry
	if terrain==null:
		return
	var garden := terrain.landmass==null
	var grove: Array = data.get("grove",[])
	var planted: Array[Vector3] = []
	# Leave a crown's width on either side of the gate. Foliage fades for
	# the player, but the exit arrow needs to be visible on approach too.
	var clearings: Array[Rect2] = []
	if garden and not grove.is_empty():
		for area: Node in terrain.areas:
			if area is WorldPassageArea2D:
				clearings.append((area as WorldPassageArea2D).global_rect().grow(6.5*VoxelMapGeometry.UNIT))
	var bed := root
	if garden:
		bed = Node3D.new()
		bed.set_meta("no_shadow",true)
		root.add_child(bed)
	var seen := VoxelOutside.patches_of(terrain.terrain_cells) if garden else terrain.landmass.patches.duplicate()
	var rim: Array[Vector2i] = seen.keys()
	var unit := VoxelLandmass.PATCH/VoxelMapGeometry.UNIT
	var depth := 2.6 if garden else terrain.landmass.depth
	for row: int in (7 if garden else 4):
		var layer: Array[Vector2i] = []
		for patch: Vector2i in rim:
			for dir: Vector2i in VoxelLandmass.DIRECTIONS:
				var cell := patch+dir
				if seen.has(cell):
					continue
				seen[cell] = true
				layer.append(cell)
				var mark := Shapes.place_seed(cell.x,cell.y)
				var fall := 0.24+0.42*row+0.082*(mark%6)
				if garden:
					fall = 0.37+0.16*row+0.043*(mark%5)
				var top := Vector3(cell.x+0.5,0,cell.y+0.5)*unit-root.position-Vector3.UP*fall
				var h := maxf(0.16,depth-fall+0.34)
				s.box(bed,top-Vector3.UP*h*0.5,Vector3(unit,h,unit),tones[(mark>>5)%tones.size()])
				# Only the outer beds created here can carry these crowns. Never place
				# trunks on a floor, a passage or anywhere inside the painted footprint.
				if garden and not grove.is_empty() and row==2 and dir.x!=0 and mark%5<2:
					var spot := top+root.position
					var spaced := true
					for clearing: Rect2 in clearings:
						if clearing.has_point(Vector2(spot.x,spot.z)*VoxelMapGeometry.UNIT):
							spaced = false
							break
					for other: Vector3 in planted:
						if other.distance_squared_to(spot)<22.0:
							spaced = false
							break
					if spaced:
						planted.append(spot)
						var tree := Node3D.new()
						terrain.add_child(tree)
						tree.position = spot-Vector3.UP*0.27
						tree.rotation.y = -dir.x*PI/2.0+0.14*((mark>>2)%7-3)
						var choice: Dictionary = grove[(mark>>8)%grove.size()]
						tree.scale = Vector3.ONE*(0.84+0.056*((mark>>5)%9))*float(choice.get("scale",1.0))
						Boughs.new().build(tree,choice["species"],mark,choice["colors"],ambience,leaf_fall)
						terrain.occluders.append({"node":tree})
						terrain.crowned.append(tree)
				if garden and row>0 and mark%9<5:
					var lift := 0.17*(1+((mark>>6)%4))
					for tier: int in 3:
						var side := 1.13-0.22*tier
						var pos := top+Vector3(0.06*tier,(0.27+0.19*tier)*lift,0.04*tier)
						var tint := Color(String(tones[(mark>>9)%tones.size()])).lightened(0.032*tier)
						s.box(bed,pos,Vector3(side,lift*0.54,side*0.91),tint.to_html(false))
				if mark%3==0:
					continue
				for i: int in 3:
					var spot := top+Vector3((mark>>i)%6-2.5,0.52,i-1)*0.13
					s.box(bed,spot,Vector3(0.26,0.14+i*0.072,0.15),tones[(mark+i)%tones.size()])
				if mark%7==1:
					for i: int in 5:
						var angle := i*1.256
						var twig := Vector3(cos(angle)*0.13,0.15+0.08*(i%3),sin(angle)*0.15)
						s.tilted_box(bed,top+twig,Vector3(0.05,twig.y*2.2,0.075),"9b823c",Vector3(0,angle,-0.48))
		rim = layer


## Wind-combed streaks and broken clumps of scrub take their height from the
## relief itself. Both share one batch, without shadow passes below the map.
func _hill_brush(points: PackedVector3Array, shades: PackedColorArray, tufts: PackedInt32Array, low: Color, material: StandardMaterial3D) -> void:
	var local := Shapes.spot_rng(root.position, 59)
	var poses: Array[Transform3D] = []
	var colors := PackedColorArray()
	for i: int in tufts:
		if local.randf() > 0.14:
			continue
		var wind := Basis(Vector3.UP, local.randf_range(-0.42, -0.1))
		var blade := Vector3(local.randf_range(0.38, 1.2), 0.055, local.randf_range(0.08, 0.19))
		poses.append(Transform3D(wind.scaled_local(blade), points[i] + Vector3.UP * 0.025))
		var hue := shades[i].darkened(0.2) if local.randf() < 0.55 else shades[i].lightened(0.08)
		colors.append(hue)
	for j: int in int(data.get("trees", 40)):
		var i := tufts[local.randi_range(0, tufts.size() - 1)]
		var size := local.randf_range(0.25, 0.5)
		for k: int in local.randi_range(3, 6):
			var side := local.randf_range(-1.0, 1.0)
			var center := points[i] + Vector3(side, 0.22, local.randf_range(-0.35, 0.35)) * size
			var crown := Vector3(0.9, 0.95 - absf(side) * 0.58, 0.8) * size
			poses.append(Transform3D(Basis(Vector3.UP, side * 0.55).scaled_local(crown), center))
			var leaf := low.darkened(local.randf_range(0.24, 0.56))
			leaf.a = shades[i].a
			colors.append(leaf)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = s.cube
	batch.instance_count = poses.size()
	for i: int in poses.size():
		batch.set_instance_transform(i, poses[i])
		batch.set_instance_color(i, colors[i])
	var brush := MultiMeshInstance3D.new()
	brush.multimesh = batch
	brush.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var leaves := material.duplicate() as StandardMaterial3D
	leaves.render_priority = -6
	brush.material_override = leaves
	root.add_child(brush)
