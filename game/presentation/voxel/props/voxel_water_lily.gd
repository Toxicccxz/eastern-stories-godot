extends Node3D

## A dragonfly rests on the first water lily. A walker on the bridge sends
## it skimming over the pads. Only the tip of its abdomen touches the lake.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")

var air: VoxelAmbience
var centre: Vector3
var body := Node3D.new()
var wings: Array[Node3D] = []
var rings := Node3D.new()
var lap: float
var rest: Vector3
var reach: Vector3
var last := -1.0
var start := -10.0
var near := false


func bed(s: Shapes, parent: Node3D, atmosphere: VoxelAmbience, w: float, d: float, look: Dictionary) -> void:
	name = "Skimmer"
	air = atmosphere
	var rng := Shapes.spot_rng(parent.position, 130)
	var level := float(look.get("level", -0.14))
	var pads: Array = look.get("colors", ["577956", "7c9446"])
	var flower := Color(String(look.get("flower", "efb6c2")))
	position.y = level
	parent.add_child(self)
	centre = parent.position + position
	reach = Vector3(minf(w * 0.39, 1.47), 0, minf(d * 0.41, 1.25))
	start = -rng.randf_range(0.0, 5.6)
	lap = rng.randf_range(6.4, 11.1)
	for i: int in int(look.get("count", 8)):
		var at := Vector3(rng.randf_range(-0.43, 0.43) * w, level + 0.013 + 0.004 * i, rng.randf_range(-0.43, 0.43) * d)
		if i == 0:
			at = Vector3.UP * (level + 0.06)
		var size := rng.randf_range(0.34, 0.72)
		var color: String = pads[rng.randi_range(0, pads.size() - 1)]
		for j: int in range(-2, 3):
			var span: float = size * [1.0, 0.82, 0.48][absi(j)]
			var notch := size * 0.42 if j == 0 else 0.0
			s.box(parent, at + Vector3(notch * 0.5, 0, size * 0.2 * j), Vector3(span - notch, 0.034, size * 0.2), color)
		s.box(parent, at + Vector3(0, 0.019, 0.08), Vector3(0.066, 0.015, 0.047), "cfede2:gloss")
		if i % 3 != 0:
			continue
		var height := rng.randf_range(0.18, 0.43)
		s.box(parent, at + Vector3.UP * height * 0.5, Vector3(0.033, height, 0.033), "57743b")
		var centrepiece := at + Vector3.UP * height
		for j: int in 8:
			var a := j * TAU / 8
			var outer := j % 2 == 0
			var offset := Vector3(sin(a), 0, cos(a)) * (0.135 if outer else 0.083)
			var tint := flower if outer else flower.lightened(0.45)
			s.tilted_box(parent, centrepiece + offset + Vector3.UP * (0.05 if outer else 0.135),
				Vector3(0.114, 0.094, 0.18), tint.to_html(false), Vector3(-0.51 if outer else -1.1, a, 0))
		s.box(parent, centrepiece + Vector3.UP * 0.186, Vector3(0.083, 0.064, 0.084), "ffc349")
		if i == 0:
			rest = Vector3.UP * (0.3 + height)
	add_child(body)
	body.position = rest
	var hue := String(look["skimmer"])
	s.box(body, Vector3.ZERO, Vector3(0.085, 0.082, 0.187), hue)
	s.box(body, Vector3(0, 0.015, 0.104), Vector3(0.147, 0.072, 0.079), "334441:gloss")
	for i: int in 5:
		s.box(body, Vector3(0, 0, -0.112 - i * 0.044), Vector3(0.049, 0.036, 0.044), hue if i != 3 else "f8b84d")
	for side: int in [-1, 1]:
		var wing := Node3D.new()
		body.add_child(wing)
		wing.position.y = 0.029
		wings.append(wing)
		for j: int in [-1, 1]:
			s.tilted_box(wing, Vector3(0.16 * side, 0, 0.075 * j), Vector3(0.285, 0.015, 0.073), "c8ede2:gloss", Vector3(0, -side * j * 0.29, 0))
	add_child(rings)
	rings.visible = false
	for j: int in 12:
		var a := TAU * j / 12
		s.tilted_box(rings, Vector3(sin(a), 0, cos(a)), Vector3(0.39, 0.012, 0.042), "c0ded4:gloss", Vector3(0, a, 0))


func _process(_delta: float) -> void:
	if not is_instance_valid(air):
		return
	visible = air.night < 0.56
	if not is_visible_in_tree() or (air.camera != null and not air._seen(centre, 2.3)):
		return
	var now := floorf(air.clock * 30.0) / 30.0
	if now == last:
		return
	last = now
	var distance := (air.observer / VoxelMapGeometry.UNIT).distance_to(Vector2(centre.x, centre.z))
	var passing := distance < 3.7
	if passing and not near and now - start > 3.6:
		start = now
	near = passing
	# Keep the local rhythm when several beds come back into view together.
	var t := fposmod(now - start, lap)
	var flight := clampf(t / 3.6, 0, 1)
	var arc := flight * TAU
	var up := sin(arc * 0.5)
	var dip := smoothstep(0.28, 0.49, flight) - smoothstep(0.5, 0.66, flight)
	var loop := Vector3(reach.x * (1.0 - cos(arc)) * 0.5, rest.y + up * 0.51, reach.z * sin(arc))
	loop.y = lerpf(loop.y, 0.156, dip)
	body.position = loop
	body.rotation = Vector3(-dip * 0.51, atan2(reach.x * 0.5 * sin(arc), reach.z * cos(arc)), 0.26 * up)
	var beat := 0.14 + sin(now * 39 + lap * 9.0) * minf(up * 4.0, 1.0) * 0.71
	wings[0].rotation.z = -beat
	wings[1].rotation.z = beat
	rings.visible = flight > 0.47 and flight < 0.72
	if rings.visible:
		var ripple := (flight - 0.47) * 4.0
		var r := 0.14 + 0.48 * ripple
		rings.position = Vector3(reach.x, 0.026 - 0.039 * ripple, 0.18)
		rings.scale = Vector3(r, 1, r)
