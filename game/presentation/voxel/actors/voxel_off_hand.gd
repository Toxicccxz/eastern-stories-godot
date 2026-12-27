extends RefCounted
## The player's left hand. A second weapon leaves its sheath on guard. A shield
## stays on the arm, with its grip behind the boss and its face towards the blow.

const Gear := preload("res://presentation/voxel/actors/voxel_player_gear.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const SHIELD_SIZE := 0.69

var weapon: Node3D
var shield: Node3D
var _catch_distance: float
var _grip: Vector3


func clear() -> void:
	if weapon != null:
		weapon.free()
	if shield != null:
		shield.free()


func _init(gear: Gear, hand: Node3D, grip: Vector3, reach: Array, shapes: Shapes) -> void:
	_grip = grip
	if gear.secondary != null:
		weapon = Node3D.new()
		weapon.name = "SecondWeapon"
		hand.add_child(weapon)
		weapon.position = grip
		weapon.visible = false
		var edge := gear.wield(weapon, Vector2(reach[0], reach[1]), null, true)
		# A sword catches near its guard. The edge of an axe lies to
		# the side of its haft, only its outer corner is on the tip axis.
		match gear.second_skill:
			"axe":
				_catch_distance = edge.y
			"hammer":
				_catch_distance = 0.8*edge.y
			_:
				_catch_distance = clampf(0.31, edge.x, edge.y)
	if not gear.shield_look().is_empty():
		shield = Node3D.new()
		shield.name = "Shield"
		hand.add_child(shield)
		VoxelItemLook.build(shield, gear.shield_look())
		# The grip and two links from the knuckles to the back of the shield.
		shapes.box(shield, Vector3(0, 0, -0.19), Vector3(0.05, 0.35, 0.05), "583a23")
		for y: float in [-0.15, 0.15]:
			shapes.box(shield, Vector3(0, y, -0.105), Vector3(0.05, 0.05, 0.17), "583a23")
		lower()


func lower() -> void:
	if shield != null:
		_place_shield(Basis(Vector3.UP, 1.05))


func _place_shield(turn: Basis) -> void:
	shield.basis = turn.scaled(Vector3.ONE*SHIELD_SIZE)
	# Both slots can be occupied if the shield was donned last. In that
	# case the strap sits further up the forearm, leaving the fingers free.
	var at := _grip if weapon == null else _grip + Vector3(0, 0.17, -0.02)
	shield.position = at + shield.basis.z*0.19


## A sweeping counter-motion to the leading blade. The off hand comes out
## first, then draws clear of the strike. Only the lead deals the game's blow.
func pose(p: VoxelFightPose) -> VoxelFightPose:
	var held := p.copy()
	var wind := maxf(-p.support.x, 0.0)
	var cut := maxf(p.support.x, 0.0)
	var block := p.support.y
	var high := clampf(p.lead.y, -0.55, 0.42)
	if shield != null:
		held.off = Vector3(-0.19, -0.19, 0.87).lerp(Vector3(-0.36, -0.06, 0.9), wind)
		held.off = held.off.lerp(Vector3(0.36, -0.5, 0.5), cut)
		held.off = held.off.lerp(Vector3(-0.54, high, 0.81), block)
		held.lead = held.lead.lerp(Vector3(-0.22, -0.42, 0.5), block)
		held.blade = held.blade.slerp(VoxelFightPose.along(Vector3(-0.16, 0.72, 0.66), Vector3.RIGHT), block)
	else:
		held.off = Vector3(-0.12, 0.0, 0.88).lerp(Vector3(-0.27, 0.1, 0.94), wind)
		held.off = held.off.lerp(Vector3(0.52, -0.44, -0.51), cut)
		held.off = held.off.lerp(Vector3(-0.27, high - 0.2, 0.87), block)
		held.lead = held.lead.lerp(Vector3(0.29, high - 0.18, 0.81), block)
		held.blade = held.blade.slerp(VoxelFightPose.along(Vector3(0.69, 0.55, 0.47), Vector3.RIGHT), block)
	held.off_elbow = Vector3(0.85, -0.65, -0.2)
	held.pin = 0.0
	return held


## Orient the equipment in the body's frame after the arm has bent. Otherwise
## flexing the elbow rolls the shield flat and points the second blade down.
func turn(forearm: Basis, support: Vector2, awake: float) -> void:
	var wind := maxf(-support.x, 0.0)
	var cut := maxf(support.x, 0.0)
	var block := support.y
	if shield != null:
		var yaw := lerpf(0.21 - 0.18*wind + 0.67*cut, 0.0, block)
		var up := -0.08 - 0.12*wind - 0.08*block
		var out := forearm.inverse()*Basis.from_euler(Vector3(up, yaw, -0.18*cut))
		_place_shield(Basis(Vector3.UP, 1.05).slerp(out, awake))
	if weapon != null:
		# Sweep out round the hip, never straight through the wrist when
		# changing from a forward guard to a trailing point.
		var yaw := -0.06 - 0.17*wind + 2.68*cut
		var pitch := 0.24 - 0.58*wind - 0.34*cut
		var blade := Basis.from_euler(Vector3(pitch, yaw, -0.35*cut))
		blade = blade.slerp(Basis(VoxelFightPose.along(Vector3(-0.69, 0.55, 0.47), Vector3.RIGHT)), block)
		if shield != null:
			blade = Basis.from_euler(Vector3(-0.45, 1.8 + 0.5*cut, 0))
		weapon.basis = forearm.inverse()*blade


## Meeting point used by the exchange, its sparks and the incoming trail.
func contact() -> Vector3:
	if shield != null:
		return shield.to_global(Vector3(0, 0, 0.08))
	return weapon.to_global(Vector3(0, 0, _catch_distance))
