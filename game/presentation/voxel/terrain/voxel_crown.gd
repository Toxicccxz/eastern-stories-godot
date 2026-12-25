class_name VoxelCrown
extends RefCounted

## The leaves a tree holds up over the ground, for whoever looks across the map from low down
## (BattleLens: what a crown stands before). The builder marks each mass of leaves it draws
## (leaves()): wood, roots and what lies fallen round the foot are none of it. drum() gives the
## upright drum round all of one tree's. From the builders' own boxes, never the renderer's,
## and with what the wind swings taken at rest: a crown measures the same with a screen or
## without one, in a gust or a calm. A great tree's builder also says
## how wide its bole is (bole(), girth()): a common stem is thinner than a cell of the map.

## On a node that is leaves: their box in the node's own frame (no volume: its mesh's own).
## On a mesh that holds wood too (a clump of bamboo: canes and sprays in one): the box round
## its leaves alone.
const LEAVES: StringName = &"crown_leaves"
## On a node of leaves the wind turns about its own origin (VoxelAmbience.sway()).
const HUNG: StringName = &"crown_hung"
## On a tree's root: its drum, once measured.
const KEPT: StringName = &"crown_drum"
## On a great tree's root: half the width of its bole, in the root's own frame.
const BOLE: StringName = &"crown_bole"
## The cube every builder batches (a BoxMesh as it comes).
const CUBE := AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)


## Marks `node` as a mass of leaves. A mesh's box is its mesh's own (or what the mesh says of
## its leaves); a batch's is given (`extent`, in the node's own frame: around()). `hung`: the
## wind turns the node about its own origin, so it is measured as it hangs at rest, unturned.
static func leaves(node: GeometryInstance3D, extent: AABB = AABB(), hung: bool = false) -> void:
	node.set_meta(LEAVES, extent)
	if hung:
		node.set_meta(HUNG, true)


## Says how wide the bole of the tree under `root` is: `half` of it, in the root's own frame.
static func bole(root: Node3D, half: float) -> void:
	root.set_meta(BOLE, half)


## How wide the bole of the tree under `root` stands in the world (units); 0 where its builder
## gave none: a common stem.
static func girth(root: Node3D) -> float:
	return float(root.get_meta(BOLE, 0.0)) * 2.0 * root.global_transform.basis.x.length()


## The box round the cubes a batch places by `poses`, from the one numbered `from`.
static func around(poses: Array[Transform3D], from: int = 0) -> AABB:
	var box := AABB()
	for index: int in range(from, poses.size()):
		var cube: AABB = poses[index] * CUBE
		box = cube if index == from else box.merge(cube)
	return box


## The drum round the leaves under `root` (a tree's root, in the scene), as the box round it
## in the world (units): upright, its middle over the middle of the leaves, half as far across
## as their box is on average — taken in the tree's own frame, so a tree turned round measures
## the same — and from their underside to their top. No width: the tree holds up no leaves (a
## bare one, a burnt one, a stump). Measured once and kept on the root.
static func drum(root: Node3D) -> AABB:
	if root.has_meta(KEPT):
		return root.get_meta(KEPT)
	var box := AABB()
	var any: bool = false
	for piece: Node in root.find_children("*", "GeometryInstance3D", true, false):
		if not piece.has_meta(LEAVES):
			continue
		var extent: AABB = piece.get_meta(LEAVES)
		if not extent.has_volume() and piece is MeshInstance3D and (piece as MeshInstance3D).mesh != null:
			var mesh: Mesh = (piece as MeshInstance3D).mesh
			extent = mesh.get_meta(LEAVES, mesh.get_aabb())
		if not extent.has_volume():
			continue
		var frame: Transform3D = (piece as Node3D).transform
		if piece.has_meta(HUNG):
			frame = Transform3D(Basis.from_scale((piece as Node3D).scale), (piece as Node3D).position)
		var holder: Node = piece.get_parent()
		while holder != root and holder is Node3D:
			frame = (holder as Node3D).transform * frame
			holder = holder.get_parent()
		var part: AABB = frame * extent
		box = box.merge(part) if any else part
		any = true
	var kept := AABB()
	if any:
		var place: Transform3D = root.global_transform
		var middle: Vector3 = box.get_center()
		var across: float = (box.size.x * place.basis.x.length() + box.size.z * place.basis.z.length()) / 4.0
		var foot: Vector3 = place * Vector3(middle.x, box.position.y, middle.z)
		var top: Vector3 = place * Vector3(middle.x, box.end.y, middle.z)
		kept = AABB(Vector3(foot.x - across, foot.y, foot.z - across), Vector3(across * 2.0, top.y - foot.y, across * 2.0))
	root.set_meta(KEPT, kept)
	return kept
