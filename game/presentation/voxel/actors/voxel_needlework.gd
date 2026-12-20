extends Node3D

## A small fold of silk in the left hand. The point goes into the cloth,
## then the right arm rises and the thread draws taut from the same stitch.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const STITCH := Vector3(-0.214, 0.026, 0.074)

var _grip: Vector3
var _cloth := Node3D.new()
var _needle := Node3D.new()
var _thread := Node3D.new()
var _tail := Node3D.new()
var _intent := 1.0


func _init(shapes: Shapes, grip: Vector3, silk: String) -> void:
	name = "Needlework"
	visible = false
	_grip = grip
	add_child(_cloth)
	# Folded hem, a pair of leaves and the first few petals.
	shapes.box(_cloth, Vector3(-0.145, 0, 0.067), Vector3(0.376, 0.046, 0.242), "eed6a8")
	shapes.box(_cloth, Vector3(-0.15, -0.081, 0.172), Vector3(0.344, 0.187, 0.042), "dcb787")
	shapes.box(_cloth, Vector3(-0.15, -0.145, 0.194), Vector3(0.325, 0.024, 0.013), silk)
	shapes.box(_cloth, Vector3(-0.142, 0.023, 0.107), Vector3(0.062, 0.022, 0.031), "68855a")
	shapes.box(_cloth, Vector3(-0.231, 0.025, 0.128), Vector3(0.044, 0.021, 0.057), "749060")
	shapes.box(_cloth, STITCH, Vector3(0.112, 0.024, 0.044), silk)
	shapes.box(_cloth, STITCH + Vector3(0.019, 0.006, -0.023), Vector3(0.049, 0.026, 0.081),
		Color(silk).lightened(0.38).to_html(false))
	add_child(_needle)
	_needle.name = "Needle"
	shapes.box(_needle, Vector3(0, 0, 0.074), Vector3(0.021, 0.021, 0.224), "edf1ee:gloss")
	shapes.box(_needle, Vector3(0, 0, -0.026), Vector3(0.034, 0.032, 0.056), "cbaf63")
	add_child(_thread)
	_thread.name = "SilkThread"
	add_child(_tail)
	for length: Node3D in [_thread, _tail]:
		shapes.box(length, Vector3.ZERO, Vector3(0.018, 0.018, 1), Color(silk).lightened(0.25).to_html(false))


func stitch(body: Node3D, arms: Array[Node3D], time: float, delta: float, working: bool) -> void:
	# Shorter pulls while looking up at a visitor. Every few stitches
	# the other hand lifts the hem for a closer look.
	_intent = move_toward(_intent, 1.0 if working else 0.0, delta * 2.6)
	var row := fposmod(time * 0.52 + 0.08 * sin(time * 1.91), 3.9)
	var t := fmod(row, 1.0)
	var inspect := (smoothstep(3.0, 3.31, row) - smoothstep(3.54, 3.9, row)) * _intent
	var pull := 0.0
	if row < 3.0:
		pull = (smoothstep(0.11, 0.49, t) - smoothstep(0.56, 0.96, t)) * (0.92 + 0.08 * sin(time * 2.5))
		pull *= 0.37 + 0.63 * _intent
	body.rotation = Vector3((0.19 - 0.095 * pull) * _intent, 0.104 * pull, -0.036 * inspect)
	arms[0].rotation = Vector3(-1.18 - 0.97 * pull - 0.45 * inspect, 0.69 - 1.03 * pull, 0)
	arms[1].rotation = Vector3(-0.93 + 0.067 * pull - 0.42 * inspect, -0.31, 0)

	# All endpoints share the shoulders' space, even while turning to face someone.
	_cloth.position = arms[1].transform * _grip
	_cloth.rotation = Vector3(0.11 + 0.38 * inspect, 0.06 * sin(time), 0.09 * pull)
	var hole := _cloth.transform * STITCH
	var pinch := arms[0].transform * _grip
	var aim := (hole - pinch).normalized().lerp(Vector3(0.97, 0.24, 0), pull)
	_needle.transform = Transform3D(Basis.looking_at(aim, Vector3.UP, true), pinch)
	var eye := _needle.transform * Vector3(0, 0, -0.038)
	var slack := 0.11 * (1.0 - pull)
	var bend := eye.lerp(hole, 0.5) + Vector3(0, -slack, 0.6 * slack)
	_span(_thread, hole, bend)
	_span(_tail, bend, eye)


static func _span(part: Node3D, a: Vector3, b: Vector3) -> void:
	var axis := Basis.looking_at(b - a, Vector3.BACK)
	part.transform = Transform3D(axis.scaled_local(Vector3(1, 1, a.distance_to(b))), a.lerp(b, 0.5))
