## A wiping hand takes up a bowl once per visit. Keep both vessels on the
## wrists, but level them independently of the lift of each arm.
extends RefCounted

const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const SPOUT := Vector3(0.38, -0.078, 0.16)
const RIM := Vector3(0, 0.13, 0.1)
const FINISH := 3.4

var kettle := Node3D.new()
var bowl := Node3D.new()
var stream := Node3D.new()
var _tea := Node3D.new()
var _steam: Array[Node3D] = []
var _elapsed := 0.0
var _reach := 0.0
var _rest := Basis(Vector3.UP, -1.32)
var _settled := false


func _init(s: Shapes, body: Node3D, hands: Array[Node3D], grip: Vector3, iron: String) -> void:
	hands[0].add_child(kettle)
	kettle.position = grip
	kettle.basis = _rest
	# Soot-black foot, hammered shoulder, brass knob and a wrapped bail.
	s.box(kettle, Vector3(0, -0.235, 0.14), Vector3(0.32, 0.15, 0.29), iron)
	s.box(kettle, Vector3(0, -0.317, 0.14), Vector3(0.27, 0.035, 0.24), "282634")
	s.box(kettle, Vector3(0, -0.145, 0.14), Vector3(0.26, 0.05, 0.24), "717171")
	s.box(kettle, Vector3(0, -0.11, 0.14), Vector3(0.19, 0.035, 0.18), iron)
	s.box(kettle, Vector3(0, -0.074, 0.14), Vector3(0.067, 0.04, 0.065), "d39a50")
	for side: float in [-1.0, 1.0]:
		s.box(kettle, Vector3(0.14 * side, -0.083, 0.05), Vector3(0.032, 0.2, 0.036), "986638")
	s.box(kettle, Vector3(0, 0, 0.05), Vector3(0.32, 0.045, 0.045), "c89555")
	s.box(kettle, Vector3(0.19, -0.20, 0.16), Vector3(0.13, 0.082, 0.088), iron)
	s.box(kettle, Vector3(0.257, -0.14, 0.16), Vector3(0.073, 0.129, 0.07), iron)
	s.box(kettle, SPOUT - Vector3(0.053, 0, 0), Vector3(0.106, 0.058, 0.067), "b38a57")

	hands[1].add_child(bowl)
	bowl.position = grip
	bowl.hide()
	s.box(bowl, Vector3(0, 0.049, 0.076), Vector3(0.19, 0.07, 0.18), "859b91")
	s.box(bowl, RIM - Vector3(0, 0.042, 0), Vector3(0.25, 0.066, 0.23), "e6d8ab")
	bowl.add_child(_tea)
	s.box(_tea, Vector3.ZERO, Vector3(0.2, 0.012, 0.18), "c0782b:gloss")
	for i: int in 2:
		var puff := Node3D.new()
		bowl.add_child(puff)
		_steam.append(puff)
		s.box(puff, Vector3.ZERO, Vector3(0.054, 0.086, 0.049), "ffefc9:mist")
	body.add_child(stream)
	stream.hide()
	s.box(stream, Vector3.ZERO, Vector3(0.035, 0.035, 1), "ffb653:glow")


func advance(delta: float, available: bool, working: bool) -> void:
	if working or not available:
		_settled = false
	kettle.visible = available
	if not available:
		# A staged pose or fight takes both hands. Don't repeat an interrupted
		# pour if the same visitor is still here when the hands are free.
		_reach = 0.0
		if _elapsed > 0.0:
			_elapsed = FINISH
	else:
		_reach = move_toward(_reach, 0.0 if working else 1.0, delta * 3.0)
		if not working:
			_elapsed = minf(FINISH, _elapsed + delta)
	bowl.visible = _reach > 0.0
	stream.visible = not working and _reach >= 1.0 and _elapsed >= 0.84 and _elapsed < 1.52
	if not bowl.visible:
		if working:
			_elapsed = 0.0
		if not kettle.basis.is_equal_approx(_rest):
			kettle.basis = _rest


func offer(body: Node3D, hands: Array[Node3D]) -> void:
	if _settled:
		return
	var t := _elapsed
	_settled = t >= FINISH and _reach >= 1.0
	var reach := smoothstep(0.0, 1.0, _reach)
	var lift := (smoothstep(0.09, 0.76, t) - smoothstep(1.69, 2.33, t)) * reach
	var tip := (smoothstep(0.64, 0.94, t) - smoothstep(1.44, 1.76, t)) * reach
	var offer_bowl := smoothstep(1.65, 2.28, t)
	body.rotation = Vector3(0.07 * offer_bowl * reach, 0, 0)
	hands[0].rotation = Vector3(-0.28 * reach - 2.13 * lift, 0.24 * lift, 0)
	hands[1].rotation = Vector3(-1.1 + (0.21 - 0.48 * offer_bowl) * reach, -0.54 * reach, 0)
	var upright := (body.basis * hands[0].basis).inverse()
	kettle.basis = upright * _rest.slerp(Basis.IDENTITY, lift) * Basis(Vector3.BACK, -0.5 * tip)
	bowl.basis = (body.basis * hands[1].basis).inverse()
	_tea.visible = t >= 0.86
	_tea.position = RIM - Vector3(0, 0.009 * (1.0 - smoothstep(0.86, 1.55, t)), 0)
	if stream.visible:
		# Same space as the two shoulders, independent of facing and breathing.
		var start := hands[0].transform * kettle.transform * SPOUT
		var fall := hands[1].transform * bowl.transform * _tea.position - start
		var axis := Basis.looking_at(fall, Vector3.RIGHT).scaled_local(Vector3(1, 1, fall.length()))
		stream.transform = Transform3D(axis, start + fall * 0.5)
	for i: int in _steam.size():
		var age := (t - 1.45 - i * 0.58) / 1.32
		var puff := _steam[i]
		puff.visible = age > 0.0 and age < 1.0
		if puff.visible:
			puff.position = RIM + Vector3(0.055 * sin(age * 6 + i * PI), age * 0.32, 0)
			puff.scale = Vector3.ONE * sin(age * PI)
