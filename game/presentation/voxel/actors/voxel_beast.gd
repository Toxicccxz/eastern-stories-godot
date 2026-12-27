class_name VoxelBeast
extends Node3D

## 打斗动作 (DECISIONS「打斗动作」): what every beast's figure can do in a fight, whatever its shape: hold a
## moment of it (VoxelBeastPose) and say where its jaws, its paw, its breast are then. Out of an exchange it
## moves as it always does (`fight` null). Each shape answers with what it has: one without paws strikes
## with its head. Presentation only: BattleBeastPart moves it.

## The moment it is held in (null: it lives as ever).
var fight: VoxelBeastPose
var _leaves: Tween


## Held in `pose` from here on, shown at once; null: let go.
func show_fight(pose: VoxelBeastPose) -> void:
	if _leaves != null:
		_leaves.kill()
		_leaves = null
	_hold(pose)


## Let go within `seconds`, from however it is held now.
func leave_fight(seconds: float) -> void:
	if fight == null or _leaves != null:
		return
	if seconds <= 0.0 or not is_inside_tree():
		show_fight(null)
		return
	_leaves = create_tween()
	_leaves.tween_method(_ease_off.bind(fight), 0.0, 1.0, seconds)
	_leaves.tween_callback(show_fight.bind(null))


func _ease_off(share: float, from: VoxelBeastPose) -> void:
	_hold(VoxelBeastPose.mix(from, VoxelBeastPose.named(&"rest"), share))


func _hold(pose: VoxelBeastPose) -> void:
	fight = pose
	_take_pose()


## How big its look has it (the view's word; the show leans and sinks it from that).
func size() -> float:
	return get_meta(&"size", 1.0)


## How far before and behind its middle its feet are (0: it lies along the ground, or flies: its nose does not go up
## and down with the whole of it).
func stands_on() -> float:
	return 0.0


## Whether its teeth and claws ring on steel.
func is_hard() -> bool:
	return true


## The figure's joints as `fight` has them (or at rest). Each shape's own.
func _take_pose() -> void:
	pass


## Where that part of it is now, in the world: &"jaws", &"paw", &"hoof" (a hind foot), &"crown" (what a blow from
## above lands on), &"breast".
func part_at(_part: StringName) -> Vector3:
	return global_position


## The edge of it a blow with `_part` draws in the air: [the node, from, to], in that node's space (none: []).
func strike_edge(_part: StringName) -> Array:
	return []


## How high it can leap, and how far down it can drop (a flying one), in the world's units.
func leaps() -> float:
	return 0.6 * size()


func drops() -> float:
	return 0.0
