extends RefCounted

## The leaves a tree holds up, as the builders drew them (VoxelCrown): the drum round the
## masses a builder marked — a mesh by its own box, a batch by the box its builder gives, wood
## and what lies fallen left out — its middle, how far across, from how high to how high; the
## same for a tree turned round, as much greater as the tree is, once and kept; nothing for a
## tree that holds none up; a mesh that holds wood too says where its leaves are; what the wind
## swings is measured at rest. Then every form the tree builders draw: each one with leaves gives a
## drum that begins where its leaves do (over a great tree's bole, over a bamboo's canes),
## a tree of boughs the one round all its masses, a banana its broad leaves; a bare, a burnt
## and a dead tree give none. A great tree's builder says how wide its bole is, a common
## tree's says nothing. No renderer is asked for any of it.

const Woods = preload("res://presentation/voxel/props/voxel_woods.gd")
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Boughs = preload("res://presentation/voxel/terrain/voxel_boughs.gd")
## Eight leaf colours, as a tree of boughs takes (dark to light).
const EIGHT: Array = ["1d3a2a", "27482f", "315838", "3f6a3f", "517d47", "68914f", "86a85c", "a8c070"]

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_around()
	_drum(tree)
	_forms(tree)
	return {"assertions": _count, "failures": _failures}


func _around() -> void:
	var poses: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY.scaled(Vector3(9, 9, 9)), Vector3(40, 40, 40)),
		Transform3D(Basis.IDENTITY, Vector3(1, 2, 3)),
		Transform3D(Basis.IDENTITY.scaled(Vector3(2, 4, 6)), Vector3(-1, 5, 0)),
	]
	_check(VoxelCrown.around(poses, 1).is_equal_approx(AABB(Vector3(-2, 1.5, -3), Vector3(3.5, 5.5, 6.5))), "the box round a batch's cubes, from the one asked (%s)" % VoxelCrown.around(poses, 1))
	_check(VoxelCrown.around(poses).end.is_equal_approx(Vector3(44.5, 44.5, 44.5)) and not VoxelCrown.around(poses, 3).has_volume(), "all of them where none is named, and nothing for none")
	# A cube turned a quarter of the way round is wider across.
	var turned: Array[Transform3D] = [Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3.ZERO)]
	_check(is_equal_approx(VoxelCrown.around(turned).size.x, sqrt(2.0)) and is_equal_approx(VoxelCrown.around(turned).size.y, 1.0), "a cube turned is boxed as it lies")


## A tree made by hand at `at`: a bole from the ground to 5.0, litter six units across, a mesh
## of leaves from 0.5 west to 1.5 east and 3.0 to 5.0 up, a batch of them from 1.0 west to the
## bole and 3.5 to 5.5 up, two units deep.
func _tree(parent: Node3D, at: Vector3) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = at
	_mesh(root, Vector3(0, 2.5, 0), Vector3(0.4, 5.0, 0.4))
	_mesh(root, Vector3(0, 0.05, 0), Vector3(6.0, 0.1, 6.0))
	VoxelCrown.leaves(_mesh(root, Vector3(0.5, 4.0, 0), Vector3(2.0, 2.0, 1.0)))
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = MultiMesh.new()
	root.add_child(batch)
	batch.position = Vector3(-0.5, 4.5, 0)
	VoxelCrown.leaves(batch, AABB(Vector3(-0.5, -1.0, -1.0), Vector3(1.0, 2.0, 2.0)))
	return root


func _drum(tree: SceneTree) -> void:
	var ground := Node3D.new()
	tree.root.add_child(ground)
	var at := Vector3(10, 0, 20)
	var root: Node3D = _tree(ground, at)
	# The leaves: 1.0 west to 1.5 east, 3.0 to 5.5 up, 1.0 north to 1.0 south: 2.5 by 2.0.
	var drum: AABB = VoxelCrown.drum(root)
	var half: float = (2.5 + 2.0) / 4.0
	_check(drum.is_equal_approx(AABB(Vector3(10.25 - half, 3.0, 20.0 - half), Vector3(half * 2.0, 2.5, half * 2.0))), "the drum round the leaves a builder marked: over their middle, half their box across on average, from their underside to their top (%s)" % drum)
	_check(drum.position.y > 2.9 and drum.size.x < 3.0, "the bole and what lies fallen round the foot are none of it")
	var late: MeshInstance3D = _mesh(root, Vector3(0, 9.0, 0), Vector3.ONE)
	VoxelCrown.leaves(late)
	_check(root.has_meta(VoxelCrown.KEPT) and VoxelCrown.drum(root) == drum, "measured once, and kept on the root")
	late.free()
	# A batch whose builder gave it no box adds nothing: no renderer is asked for one.
	var plus: Node3D = _tree(ground, at)
	var loose := MultiMeshInstance3D.new()
	loose.multimesh = MultiMesh.new()
	plus.add_child(loose)
	loose.position = Vector3(5, 9, 0)
	VoxelCrown.leaves(loose)
	_check(VoxelCrown.drum(plus).is_equal_approx(drum), "a batch whose builder gave it no box adds nothing")
	# Turned round, it measures the same about its own middle.
	var turned: Node3D = _tree(ground, at)
	turned.rotation.y = deg_to_rad(37.0)
	var other: AABB = VoxelCrown.drum(turned)
	var swung: Vector3 = at + Basis(Vector3.UP, deg_to_rad(37.0)) * Vector3(0.25, 0, 0)
	_check(is_equal_approx(other.size.x, drum.size.x) and is_equal_approx(other.size.z, drum.size.z) and is_equal_approx(other.position.y, 3.0) and is_equal_approx(other.end.y, 5.5), "a tree turned round is as far across and as high")
	_check(Vector2(other.get_center().x, other.get_center().z).is_equal_approx(Vector2(swung.x, swung.z)) and not is_equal_approx(other.get_center().z, at.z), "and its middle turns with it (%s)" % other.get_center())
	# Grown, it is as much greater: across, and up from where it stands.
	var grown: Node3D = _tree(ground, at + Vector3(0, 2.0, 0))
	grown.scale = Vector3.ONE * 2.0
	var great: AABB = VoxelCrown.drum(grown)
	_check(is_equal_approx(great.size.x, drum.size.x * 2.0) and is_equal_approx(great.position.y, 2.0 + 6.0) and is_equal_approx(great.end.y, 2.0 + 11.0) and is_equal_approx(great.get_center().x, at.x + 0.5), "a tree grown is as much greater, from where it stands (%s)" % great)
	# Leaves under a part of the tree that is itself turned and moved: boxed where they are.
	var forked := Node3D.new()
	ground.add_child(forked)
	var bough := Node3D.new()
	forked.add_child(bough)
	bough.position = Vector3(0, 3.0, 0)
	bough.rotation.y = PI / 2.0
	VoxelCrown.leaves(_mesh(bough, Vector3(2.0, 0, 0), Vector3(2.0, 1.0, 1.0)))
	var hung: AABB = VoxelCrown.drum(forked)
	_check(Vector2(hung.get_center().x, hung.get_center().z).is_equal_approx(Vector2(0, -2.0)) and is_equal_approx(hung.position.y, 2.5) and is_equal_approx(hung.size.x, 1.5), "leaves on a bough are where the bough holds them (%s)" % hung)
	# A mesh that holds wood too (a clump of bamboo: canes and sprays in one) says where its
	# leaves are.
	var clump := Node3D.new()
	ground.add_child(clump)
	var canes: MeshInstance3D = _mesh(clump, Vector3.ZERO, Vector3(1.0, 6.0, 1.0))
	canes.mesh.set_meta(VoxelCrown.LEAVES, AABB(Vector3(-0.5, 1.0, -0.5), Vector3(1.0, 2.0, 1.0)))
	VoxelCrown.leaves(canes)
	_check(VoxelCrown.drum(clump).is_equal_approx(AABB(Vector3(-0.5, 1.0, -0.5), Vector3(1.0, 2.0, 1.0))), "a mesh of wood and leaves says where its leaves are (%s)" % VoxelCrown.drum(clump))
	# Leaves the wind swings about where they hang are measured at rest; leaves built turned,
	# as built.
	var fans: Array[AABB] = []
	for swings: bool in [true, false]:
		var breezy := Node3D.new()
		ground.add_child(breezy)
		var fan := MultiMeshInstance3D.new()
		fan.multimesh = MultiMesh.new()
		breezy.add_child(fan)
		fan.position = Vector3(0, 4.0, 0)
		fan.rotation = Vector3(0.3, 0, 0.2)
		VoxelCrown.leaves(fan, AABB(Vector3(-1.0, -2.0, -0.5), Vector3(2.0, 2.0, 1.0)), swings)
		fans.append(VoxelCrown.drum(breezy))
	_check(fans[0].is_equal_approx(AABB(Vector3(-0.75, 2.0, -0.75), Vector3(1.5, 2.0, 1.5))) and fans[1].size.y > 2.2, "leaves the wind swings are measured as they hang at rest (%s); leaves built turned, as built (%s)" % fans)
	# None: wood alone, and a batch whose builder gave no box (no renderer is asked for one).
	var bare := Node3D.new()
	ground.add_child(bare)
	_mesh(bare, Vector3(0, 2.0, 0), Vector3(0.4, 4.0, 0.4))
	var unknown := MultiMeshInstance3D.new()
	unknown.multimesh = MultiMesh.new()
	bare.add_child(unknown)
	unknown.position = Vector3(0, 4.0, 0)
	VoxelCrown.leaves(unknown)
	_check(is_zero_approx(VoxelCrown.drum(bare).size.x) and not VoxelCrown.drum(bare).has_volume(), "a tree that holds up no leaves has no drum")
	ground.free()


## Every form the builders draw, as the maps ask for them.
func _forms(tree: SceneTree) -> void:
	var ground := Node3D.new()
	tree.root.add_child(ground)
	var woods := Woods.new()
	woods.rng = RandomNumberGenerator.new()
	woods.rng.seed = 7
	woods.tree_shapes = VoxelTree.new()
	# [what it is, its look, its leaves begin no lower than this, and no higher]
	var leafy: Array[Array] = [
		["a tree of the common kind", {"kind": "tree", "species": "maple", "variant": 1}, 0.8, 3.0],
		["a pine", {"kind": "tree", "species": "pine", "variant": 2}, 0.8, 3.0],
		["a shrub", {"kind": "tree", "species": "shrub", "variant": 0}, 0.0, 1.0],
		["a tree of boughs", {"kind": "tree", "species": "maple", "variant": 3, "layered": true, "colors": EIGHT}, 1.5, 4.5],
		["a cloud pine", {"kind": "tree", "species": "mountain_pine", "variant": 1, "layered": true}, 1.0, 4.0],
		["an old cypress", {"kind": "tree", "species": "cypress", "variant": 2, "layered": true}, 1.0, 4.5],
		["a clump of mottled bamboo", {"kind": "tree", "species": "bamboo", "variant": 1, "mottled": true}, 2.0, 3.5],
		["a great pine", {"kind": "great_pine"}, 4.0, 9.5],
		["an ancient pine", {"kind": "great_pine", "ancient": true}, 2.0, 9.0],
		["a banyan", {"kind": "great_tree", "aerial_roots": 5}, 2.0, 9.0],
		["a camphor", {"kind": "great_tree", "species": "camphor"}, 2.0, 9.0],
		["an old locust", {"kind": "great_tree", "species": "locust"}, 2.0, 9.0],
		["a banana plant", {"kind": "tree", "species": "banana", "variant": 0}, 1.0, 2.0],
	]
	for form: Array in leafy:
		var drum: AABB = VoxelCrown.drum(_draw(woods, ground, form[1]))
		_check(drum.size.x > 0.5 and drum.size.y > 0.3 and drum.position.y >= float(form[2]) and drum.position.y <= float(form[3]), "%s holds up leaves, which begin where they do (across %.1f, from %.1f to %.1f)" % [form[0], drum.size.x, drum.position.y, drum.end.y])
	# A banana's leaves are the broad ones drawn with its stem, not the furled one alone.
	var banana: AABB = VoxelCrown.drum(_draw(woods, ground, {"kind": "tree", "species": "banana", "variant": 1}))
	_check(banana.size.x >= 2.5 and banana.end.y > 2.5, "a banana plant's broad leaves count (across %.1f, to %.1f)" % [banana.size.x, banana.end.y])
	# A tree of boughs: the drum round all its masses of leaves (the builder's own, which cast
	# its shadow), each fan's where the fan is hung.
	var boughs := Boughs.new()
	var held := Node3D.new()
	ground.add_child(held)
	held.position = Vector3(3, 0, 4)
	boughs.build(held, "maple", 3, EIGHT, null, null)
	var masses: AABB = VoxelCrown.around(boughs._shadow)
	var half: float = (masses.size.x + masses.size.z) / 4.0
	var round: AABB = VoxelCrown.drum(held)
	_check(boughs._shadow.size() >= 50 and round.is_equal_approx(AABB(Vector3(3.0 + masses.get_center().x - half, masses.position.y, 4.0 + masses.get_center().z - half), Vector3(half * 2.0, masses.size.y, half * 2.0))), "a tree of boughs: the drum round all its masses of leaves, each fan's where the fan is hung (%s)" % round)
	# Its fans are what the wind swings: the same tree in a gust measures as in a calm.
	var gusty := Node3D.new()
	ground.add_child(gusty)
	gusty.position = Vector3(3, 0, 4)
	Boughs.new().build(gusty, "maple", 3, EIGHT, null, null)
	var fans: int = 0
	for fan: Node in gusty.find_children("*", "MultiMeshInstance3D", true, false):
		if fan.has_meta(VoxelCrown.LEAVES):
			fans += 1
			(fan as Node3D).rotation = Vector3(0.11, 0, -0.08)
	_check(fans >= 5 and VoxelCrown.drum(gusty).is_equal_approx(round), "a tree of boughs in a gust measures as in a calm (%d fans)" % fans)
	# The weeping willow of the willow walks: its crown, and the fans hung from it nearly to the ground.
	woods.tree_shapes.palettes["willow_sprays"] = ["2f4a2c", "3f6136", "557a40", "71924c", "93ad5c"]
	var weeping: Node3D = _draw(woods, ground, {"kind": "tree", "species": "willow", "variant": 2})
	var willow: AABB = VoxelCrown.drum(weeping)
	var sprays: Array[Node] = weeping.find_children("*", "MultiMeshInstance3D", true, false).filter(func(fan: Node) -> bool: return fan.has_meta(VoxelCrown.LEAVES))
	_check(sprays.size() >= 3 and sprays.all(func(fan: Node) -> bool: return fan.has_meta(VoxelCrown.HUNG)), "a weeping willow's fans are marked as what the wind swings (%d)" % sprays.size())
	woods.tree_shapes.palettes.erase("willow_sprays")
	var plain: AABB = VoxelCrown.drum(_draw(woods, ground, {"kind": "tree", "species": "willow", "variant": 2}))
	_check(willow.size.x > 1.5 and willow.position.y < 1.5 and willow.end.y > 3.0, "a weeping willow's fans hang nearly to the ground (from %.1f to %.1f)" % [willow.position.y, willow.end.y])
	_check(is_equal_approx(plain.position.y, 1.0) and plain.size.x >= 2.28 and plain.end.y > 3.0, "the plain one's curtain of strands counts, drawn with its wood (across %.1f, from %.1f to %.1f)" % [plain.size.x, plain.position.y, plain.end.y])
	# Jade bamboo, a wood's kind set down alone: its canes are no leaves either.
	var jade := VoxelTree.new()
	jade.jade_bamboo = true
	var stand := Node3D.new()
	ground.add_child(stand)
	jade.build(stand, Shapes.new(), "bamboo", 1)
	var culms: AABB = VoxelCrown.drum(stand)
	_check(culms.size.x > 0.5 and culms.position.y > 1.5 and culms.end.y > 4.0, "jade bamboo's leaves begin over its canes (from %.1f to %.1f)" % [culms.position.y, culms.end.y])
	# The same tree of boughs turned an eighth of the way round: as far across.
	var straight: AABB = VoxelCrown.drum(_draw(woods, ground, leafy[3][1]))
	var askew: AABB = VoxelCrown.drum(_draw(woods, ground, leafy[3][1], PI / 4.0))
	_check(is_equal_approx(straight.size.x, askew.size.x) and is_equal_approx(straight.position.y, askew.position.y) and not is_equal_approx(straight.get_center().x, askew.get_center().x), "a tree of boughs turned round is as far across (%.2f, %.2f)" % [straight.size.x, askew.size.x])
	# Half the size: half as far across, half as high.
	var small_look: Dictionary = (leafy[3][1] as Dictionary).merged({"scale": 0.5})
	var small: AABB = VoxelCrown.drum(_draw(woods, ground, small_look))
	_check(is_equal_approx(small.size.x, straight.size.x * 0.5) and is_equal_approx(small.end.y, straight.end.y * 0.5), "and at half the size, half as great")
	# A great tree's bole: twice the `trunk` its look gives (0.9 where it gives none), as much
	# greater as the tree is; a common tree's stem is not said.
	var bole: Node3D = _draw(woods, ground, {"kind": "great_pine"})
	var thick: Node3D = _draw(woods, ground, {"kind": "great_tree", "species": "locust", "trunk": 0.6})
	var scaled: Node3D = _draw(woods, ground, {"kind": "great_pine", "ancient": true, "trunk": 0.5})
	scaled.scale = Vector3.ONE * 2.0
	_check(is_equal_approx(VoxelCrown.girth(bole), 1.8) and is_equal_approx(VoxelCrown.girth(thick), 1.2) and is_equal_approx(VoxelCrown.girth(scaled), 2.0), "a great tree's builder says how wide its bole is (%.1f, %.1f, %.1f)" % [VoxelCrown.girth(bole), VoxelCrown.girth(thick), VoxelCrown.girth(scaled)])
	_check(is_zero_approx(VoxelCrown.girth(_draw(woods, ground, {"kind": "tree", "species": "maple", "variant": 1}))) and is_zero_approx(VoxelCrown.girth(_draw(woods, ground, leafy[3][1]))), "a common tree's stem is not said: thinner than a cell")
	var none: Array[Array] = [
		["a bare tree", {"kind": "tree", "species": "bare", "variant": 1}],
		["a burnt tree", {"kind": "tree", "charred": true}],
		["a dead tree", {"kind": "tree", "species": "dead", "variant": 0}],
	]
	for form: Array in none:
		_check(is_zero_approx(VoxelCrown.drum(_draw(woods, ground, form[1])).size.x), "%s holds up none" % form[0])
	ground.free()


## `look` drawn as the map would have it drawn, where every tree here stands, turned `turn`.
static func _draw(woods: Woods, ground: Node3D, look: Dictionary, turn: float = 0.0) -> Node3D:
	var root := Node3D.new()
	ground.add_child(root)
	root.position = Vector3(3, 0, 4)
	root.rotation.y = turn
	woods.draw(Shapes.new(), root, look, 0.5, 0.5)
	return root


static func _mesh(parent: Node3D, at: Vector3, size: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	parent.add_child(node)
	node.position = at
	return node


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append(label)
