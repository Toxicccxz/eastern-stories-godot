extends Node3D

## Loose straw raked off a flagstone. The view supplies the discovery state.
## All geometry is relative to the landing, with a spill towards the bed.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const CENTER := Vector3(-0.16, 0, -0.35)
const STRAW: Array[String] = ["81552b", "a67533", "bd883b", "d6a552", "f1cd82"]
const START: Array[Vector3] = [Vector3(-0.24, 0, -0.27), Vector3(0.23, 0, -0.23), Vector3(-0.22, 0, 0.24), Vector3(0.23, 0, 0.26)]
const END: Array[Vector3] = [Vector3(-0.72, 0, -0.45), Vector3(0.47, 0, -0.38), Vector3(-0.66, 0, 0.1), Vector3(0.46, 0, 0.34)]
var uncovered := false
var _span := Vector3.ONE
var _progress := 0.0
var _heaps: Array[Node3D] = []


func build(s: Shapes, data: Dictionary, w: float, d: float) -> void:
	name = "StrawCover"
	set_process(false)
	var rng := Shapes.spot_rng((get_parent() as Node3D).position, 163)
	_span = Vector3(w / 1.5, 1, d / 1.5)
	var saved := s.frame
	s.frame = saved.scaled_local(_span).translated_local(CENTER)
	s.compact[self] = true
	_slab(s, s.color(String(data.get("stone", "73685b"))), rng)
	# A few stalks stay where the stone meets the bedding and in the seam.
	for i: int in 45:
		var x := rng.randf_range(-0.86, 0.60)
		var z := rng.randf_range(-0.94, -0.58) if i < 31 else rng.randf_range(-0.4, 0.54)
		var h := 0.103 if absf(x) < 0.54 and absf(z) < 0.57 else 0.069
		var size := Vector3(0.024, 0.014, rng.randf_range(0.089, 0.312))
		s.tilted_box(self, Vector3(x, h, z), size, STRAW[i % 4], Vector3(0, rng.randf_range(-1.24, 1.24), 0))
	s.frame = saved.scaled_local(_span)
	for i: int in START.size():
		var heap := Node3D.new()
		add_child(heap)
		_heaps.append(heap)
		s.compact[heap] = true
		_straw(s, heap, rng, i)
	s.frame = saved
	_pose()


func _slab(s: Shapes, stone: Color, rng: RandomNumberGenerator) -> void:
	var face := stone.to_html(false)
	var worn := stone.lightened(0.24).to_html(false)
	var shade := stone.darkened(0.26).to_html(false)
	# A single flat stone worn pale along the edge. A shallow recess
	# interrupts the rim where fingers have taken hold of it.
	s.box(self, Vector3(0, 0.055, 0), Vector3(1.05, 0.044, 1.11), "282122")
	s.box(self, Vector3(0, 0.078, -0.04), Vector3(0.974, 0.032, 0.974), face)
	s.box(self, Vector3(-0.32, 0.078, 0.48), Vector3(0.334, 0.032, 0.078), face)
	s.box(self, Vector3(0.278, 0.078, 0.48), Vector3(0.418, 0.032, 0.078), face)
	s.box(self, Vector3(-0.046, 0.082, 0.46), Vector3(0.26, 0.011, 0.041), shade)
	s.box(self, Vector3(-0.047, 0.095, 0.427), Vector3(0.227, 0.008, 0.022), worn)
	for i: int in 12:
		var x := rng.randf_range(-0.43, 0.43)
		var z := rng.randf_range(-0.49, 0.37)
		s.box(self, Vector3(x, 0.095, z), Vector3(0.082, 0.005, 0.026), shade if i % 4 else worn)
	# Short swipes of fresh clay continue off the edge into the joint.
	for i: int in 19:
		var t := rng.randf()
		var x := -0.32 + t * 0.13 + rng.randf_range(-0.062, 0.064)
		var z := 0.285 + t * 0.388
		var h := 0.101 if z < 0.52 else (0.08 if z < 0.56 else 0.067)
		var mud := "9a5631:gloss" if i % 4 == 0 else "683a28"
		s.box(self, Vector3(x, h, z), Vector3(0.079 - t * 0.04, 0.013, 0.076), mud)


func _straw(s: Shapes, heap: Node3D, rng: RandomNumberGenerator, index: int) -> void:
	var grain := 0.91 * sin(index * 2.48 + 0.16)
	for strip: int in range(-2, 3):
		var h := 0.098 - absi(strip) * 0.026 + rng.randf_range(-0.013, 0.012)
		var x := strip * 0.094
		var z := rng.randf_range(-0.028, 0.028)
		s.box(heap, Vector3(x, h / 2, z), Vector3(0.095, h, rng.randf_range(0.39, 0.49)), STRAW[1])
		for i: int in 11:
			var at := Vector3(x + rng.randf_range(-0.046, 0.046), h + 0.006, z + rng.randf_range(-0.185, 0.185))
			var size := Vector3(0.047, 0.029, rng.randf_range(0.158, 0.342))
			var turn := Vector3(rng.randf_range(-0.18, 0.18), grain + rng.randf_range(-0.69, 0.69), 0)
			s.tilted_box(heap, at, size, STRAW[rng.randi_range(0, 3)], turn)
			if i % 3 == 0:
				s.tilted_box(heap, at + Vector3.UP * 0.018, size * Vector3(0.41, 0.49, 0.97), STRAW[4], turn)


func set_uncovered(value: bool, immediate: bool = false) -> void:
	if value == uncovered and not immediate:
		return
	uncovered = value
	if immediate:
		_progress = 1.0 if value else 0.0
		_pose()
	set_process(not immediate)


## Keep directions off the stone until the last bundle has settled.
func revealed() -> bool:
	return uncovered and not is_processing()


func _process(delta: float) -> void:
	var target := 1.0 if uncovered else 0.0
	_progress = move_toward(_progress, target, delta / 0.82)
	_pose()
	if _progress == target:
		set_process(false)


func _pose() -> void:
	for i: int in _heaps.size():
		var t := smoothstep(0.075 * i, 0.76 + 0.08 * i, _progress)
		var heap := _heaps[i]
		var at := START[i].lerp(END[i], t)
		var side := -1.0 if i % 2 == 0 else 1.0
		var hop := sin(t * PI)
		at.y = 0.09 - 0.025 * t + hop * (0.071 + 0.022 * sin(t * 13.0 + i))
		heap.position = (CENTER + at) * _span
		heap.rotation.y = side * (t * 0.13 + hop * 0.21)
		heap.scale.y = 1.0 + 0.44 * t
