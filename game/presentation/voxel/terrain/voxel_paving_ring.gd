extends RefCounted

## A segmented stone inlay centred on a furnishing. Cut each run to the
## individual flag, leaving the mortar and the chipped corners exposed.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const PITCH := 0.14
var centre: Vector2
var inner: float
var outer: float
var bays: int
var jade: String
var inset: String
var ochre: String


func _init(at: Vector2, pattern: Dictionary) -> void:
	centre = at
	inner = float(pattern["inner"])
	outer = float(pattern["outer"])
	bays = int(pattern["bays"])
	jade = pattern["jade"]
	inset = pattern["inset"]
	ochre = pattern["ochre"]


func inlay(s: Shapes, into: Node3D, face: Vector3, size: Vector3, axis: Vector3, left: float, right: float, mark: int) -> void:
	var p := Vector2(face.x, face.z) - centre
	var extent := Vector2(size.x, size.z) * 0.5
	var r := p.length()
	if minf(absf(r - inner), absf(r - outer)) > extent.length() + 0.54:
		return
	var along := Vector2(axis.x, axis.z)
	var low := p - extent + along * left
	var high := p + extent - along * right
	# Use a common grid on all the stones, even when a row is laid off-centre.
	for iz: int in range(floori(low.y / PITCH), ceili(high.y / PITCH)):
		for ix: int in range(floori(low.x / PITCH), ceili(high.x / PITCH)):
			var tile := Vector2(ix, iz) * PITCH
			var lo := tile.max(low)
			var hi := (tile + Vector2.ONE * PITCH).min(high)
			var span := hi - lo
			if minf(span.x, span.y) < 0.025:
				continue
			var q := tile + Vector2.ONE * PITCH * 0.5
			var tint := _stone(q)
			if tint.is_empty() or absi(mark + ix * 7 + iz * 41) % 29 == 0:
				continue
			var at := centre + (lo + hi) * 0.5
			s.box(into, Vector3(at.x, face.y + 0.003, at.y), Vector3(span.x, 0.009, span.y), tint)


func _stone(q: Vector2) -> String:
	var r := q.length()
	var rim := r - outer
	var foot := r - inner
	var side := fposmod(atan2(q.x, q.y) * bays / TAU + 0.5, 1.0) - 0.5
	# The central band has nine recessed lozenges. A matching tongue of
	# darker stone lies just inside each socket on the outer band.
	if absf(foot) < 0.48:
		var cut := absf(foot) + absf(side * 1.7)
		if cut < 0.14:
			return ochre
		if cut < 0.38:
			return inset
		if absf(foot) < 0.22:
			return jade
		if absf(absf(foot) - 0.39) < 0.061:
			return inset
	if absf(rim) < 0.55:
		var cut := absf(rim) + absf(side * 5.4)
		if cut < 0.23:
			return ochre
		if cut < 0.53:
			return inset
		if absf(rim) < 0.13:
			return jade
		if absf(rim + 0.36) < 0.064 and absf(side) < 0.42:
			return inset
	return ""
