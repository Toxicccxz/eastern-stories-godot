extends RefCounted

## A double-faced temple wall running along local Z. The coping stays
## within its bay, so adjoining sections can fade independently.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const BRICKS: Array[String] = ["303339", "393a3e", "343434", "464543", "282d32", "383e40"]
const MORTAR := "1c2025"
const SLATE := "233841"
const GLAZE := "446268" + Shapes.GLAZED_CLAY
const COPPER := "a77445"
const LACQUER := "8a3026"
const LEVELS: Array[float] = [2.59, 2.68, 2.81, 2.97]


static func build(s: Shapes, parent: Node3D, size: Vector2, look: Dictionary) -> void:
	var cap := String(look.get("cap", "run"))
	var wear := Shapes.spot_rng(parent.position, 863)
	_masonry(s, parent, size, wear, cap == "shrine")
	_coping(s, parent, size, wear, cap)
	if cap == "shrine":
		for side: int in [-1, 1]:
			_niche(s, parent, side, size.x * 0.32)
	elif cap == "end":
		_chiwen(s, parent, -size.y * 0.5)


static func _masonry(s: Shapes, parent: Node3D, size: Vector2, wear: RandomNumberGenerator, shrine: bool) -> void:
	var width := size.x * 0.64
	var half := size.y * 0.5
	s.box(parent, Vector3.UP * 1.16, Vector3(width - 0.12, 2.34, size.y), MORTAR)
	s.box(parent, Vector3.UP * 0.35, Vector3(width + 0.23, 0.12, size.y), "59554c")
	for row: int in 9:
		var foot := row == 0
		var at := 0.13 if foot else 0.29 + row * 0.24
		var pitch := 1.03 if foot else 0.64
		# Stop the brickwork at the jambs. The dark bedding is also the
		# back of the recess, visible between the wooden slats.
		var opening := shrine and row >= 2 and row <= 7
		var start := -half
		var stop := -0.55 if opening else half
		while start < half - 0.001:
			var run := pitch * wear.randf_range(0.84, 1.17)
			if row % 2 == 1 and start == -half:
				run *= 0.5
			if stop - start < run + 0.23:
				run = stop - start
			var depth := width + (0.15 if foot else wear.randf_range(-0.042, 0.037))
			var brick := Vector3(0, at, start + run * 0.5)
			var tone := BRICKS[wear.randi() % BRICKS.size()]
			s.box(parent, brick, Vector3(depth, 0.33 if foot else 0.222, run - 0.015), tone)
			if row in [0, 1, 2, 5, 7] and wear.randf() < (0.25 if row < 3 else 0.07):
				var face := (1 if wear.randf() < 0.5 else -1)
				var patch := brick + Vector3(face * depth * 0.5, 0.088, 0)
				s.box(parent, patch, Vector3(0.053, 0.074, run * 0.74), "505838")
				for i: int in 3:
					var base := patch + Vector3(face * 0.024, -i * 0.046, run * (0.14 - i * 0.043))
					s.box(parent, base, Vector3(0.048, 0.062, run * (0.44 - i * 0.12)), "78804c" if i == 0 else "495634")
			start += run
			if opening and start >= stop - 0.001 and stop < 0.0:
				start = -stop
				stop = half
	s.box(parent, Vector3.UP * 2.321, Vector3(width + 0.14, 0.126, size.y), "28232a")
	s.box(parent, Vector3.UP * 2.373, Vector3(width + 0.31, 0.102, size.y), "6c3026")


## The broad pan tiles share a continuous bed. Only the overlaps and
## rolled seams are individual tiles, catching a narrower band of light.
static func _coping(s: Shapes, parent: Node3D, size: Vector2, wear: RandomNumberGenerator, cap: String) -> void:
	var count := maxi(1, roundi(size.y / 0.33))
	var pitch := size.y / count
	var run := (size.x - 0.12) / 8.0
	for row: int in LEVELS.size():
		var width := run * (LEVELS.size() - row) * 2
		var y := LEVELS[row]
		s.box(parent, Vector3.UP * (y - 0.098), Vector3(width, 0.196, size.y), SLATE if row % 2 else "1d2c38")
		for face: int in [-1, 1]:
			var x := face * (width - run) * 0.5
			for i: int in count:
				var z := (i + 0.5) * pitch - size.y * 0.5
				var lift := 0.0
				if cap == "shrine" and absf(z) < 1.02:
					lift = 0.045 + 0.17 * z * z
				elif cap == "end" and i < 2:
					lift = 0.17 if i == 0 else 0.054
				var at := Vector3(x, y, z)
				if lift > 0:
					s.box(parent, at + Vector3.UP * lift * 0.5, Vector3(run, lift, pitch), SLATE)
				var tile := GLAZE if wear.randf() < 0.74 else "384e55" + Shapes.GLAZED_CLAY
				s.box(parent, at + Vector3.UP * (lift + 0.035), Vector3(run + 0.057, 0.096, 0.124), tile)
				if row == 0:
					var lip := at + Vector3(face * run * 0.5, lift - 0.038, 0)
					s.box(parent, lip, Vector3(0.109, 0.197, 0.15), "344950")
					s.box(parent, lip + Vector3.RIGHT * face * 0.048, Vector3(0.023, 0.083, 0.085), "78847c")
				elif wear.randf() < 0.057:
					s.box(parent, at + Vector3(0, lift + 0.019, pitch * 0.29), Vector3(run * 0.87, 0.051, pitch * 0.36), "62704e")
	s.box(parent, Vector3.UP * 3.018, Vector3(0.41, 0.156, size.y), "172029")
	for i: int in count:
		var z := (i + 0.5) * pitch - size.y * 0.5
		var high := 0.0
		if cap == "shrine" and absf(z) < 1.02:
			high = 0.08 + 0.23 * z * z
		var top := Vector3(0, 3.2 + high, z)
		s.box(parent, top - Vector3.UP * (0.088 + high * 0.5), Vector3(0.29, 0.176 + high, pitch - 0.012), GLAZE)
		if i % 5 == 2 and high == 0.0:
			s.box(parent, top - Vector3.UP * 0.07, Vector3(0.34, 0.177, 0.092), "675347")


## A faded cinnabar seal backed by slats. Both the jambs and sill project
## beyond the masonry, with a narrow, upturned drip edge over the paper.
static func _niche(s: Shapes, parent: Node3D, side: int, face: float) -> void:
	var out := Vector3.RIGHT * side
	var seat := out * face + Vector3.UP * 1.32
	for i: int in range(-3, 4):
		s.box(parent, seat + Vector3.BACK * (i * 0.14), Vector3(0.13, 1.36, 0.13), "472722" if i % 2 else "38201c")
	for sign_z: int in [-1, 1]:
		var jamb := seat + Vector3.BACK * sign_z * 0.546
		s.box(parent, jamb + out * 0.087, Vector3(0.27, 1.49, 0.158), "572622")
		s.box(parent, jamb + out * 0.22, Vector3(0.024, 1.36, 0.077), LACQUER)
		for level: float in [-0.52, 0.49]:
			s.box(parent, jamb + out * 0.232 + Vector3.UP * level, Vector3(0.057, 0.089, 0.088), COPPER)
		var corner := seat + out * 0.14 + Vector3(0, 0.827, sign_z * 0.766)
		s.box(parent, corner, Vector3(0.57, 0.155, 0.196), GLAZE)
		s.box(parent, corner + Vector3.UP * 0.107, Vector3(0.41, 0.094, 0.112), COPPER)
	s.box(parent, seat + out * 0.123 + Vector3.DOWN * 0.675, Vector3(0.52, 0.157, 1.48), "4a3931")
	s.box(parent, seat + out * 0.101 + Vector3.UP * 0.607, Vector3(0.38, 0.176, 1.42), LACQUER)
	s.box(parent, seat + out * 0.14 + Vector3.UP * 0.735, Vector3(0.55, 0.124, 1.49), SLATE)
	var paper := seat + out * 0.096
	s.box(parent, paper, Vector3(0.075, 0.97, 0.338), "dbb569")
	var mark := paper + out * 0.043
	s.box(parent, mark, Vector3(0.029, 0.72, 0.048), LACQUER)
	for i: int in 4:
		var stroke := mark + Vector3(0, 0.32 - i * 0.158, 0.029 * (1 if i % 2 else -1))
		s.box(parent, stroke, Vector3(0.029, 0.061, 0.194), LACQUER)
	s.box(parent, mark + Vector3.DOWN * 0.315, Vector3(0.034, 0.148, 0.153), LACQUER)


## A glazed fish-dragon at the -Z end, jaws turned back along the ridge.
## A pair of swept fins leave daylight inside the curl of the tail.
static func _chiwen(s: Shapes, parent: Node3D, north: float) -> void:
	var jaw := Vector3(0, 3.274, north + 0.63)
	s.box(parent, jaw, Vector3(0.48, 0.177, 1.1), SLATE)
	s.box(parent, jaw + Vector3(0, 0.155, 0.127), Vector3(0.328, 0.173, 0.707), "692c25")
	s.box(parent, jaw + Vector3(0, 0.29, 0.068), Vector3(0.456, 0.193, 0.954), GLAZE)
	s.box(parent, jaw + Vector3(0, 0.416, 0.477), Vector3(0.341, 0.123, 0.18), "69837e")
	s.box(parent, jaw + Vector3(0, 0.367, -0.174), Vector3(0.526, 0.457, 0.573), SLATE)
	for side: int in [-1, 1]:
		var eye := jaw + Vector3(side * 0.27, 0.396, 0.002)
		s.box(parent, eye, Vector3(0.101, 0.176, 0.187), COPPER)
		s.box(parent, eye + Vector3(side * 0.056, 0, 0.025), Vector3(0.057, 0.089, 0.08), MORTAR)
		s.box(parent, eye + Vector3(0, 0.126, -0.041), Vector3(0.134, 0.095, 0.377), GLAZE)
		s.box(parent, jaw + Vector3(side * 0.17, 0.158, 0.413), Vector3(0.082, 0.143, 0.091), "c2b998")
		for i: int in 3:
			var fin := jaw + Vector3(side * 0.238, 0.2 + i * 0.106, -0.232 - i * 0.082)
			s.box(parent, fin, Vector3(0.125, 0.157, 0.354), GLAZE if i != 1 else "53706d")
	for i: int in 5:
		var curl := jaw + Vector3(0, 0.554 + i * 0.113, -0.458 + 0.036 * i * i)
		s.box(parent, curl, Vector3(0.33 - 0.04 * i, 0.185, 0.308), GLAZE if i < 4 else COPPER)

## A narrow way out cut into a return wall. Its opening follows the
## passage width. Both wings and the turned leaf sit beyond the threshold.
static func postern(s: Shapes, parent: Node3D, size: Vector2) -> void:
	var portal := Node3D.new()
	portal.position.z = size.y + 0.52
	parent.add_child(portal)
	var half := 0.5 * size.x
	var width := size.x + 1.56
	var wear := Shapes.spot_rng(parent.position, 155)
	for side: int in [-1, 1]:
		var x := side * (half + 0.19)
		s.box(portal,Vector3(x,1.22,0),Vector3(0.39,2.44,0.54),"372225")
		s.box(portal,Vector3(x,0.23,0),Vector3(0.55,0.46,0.72),"655f5e")
		for y: float in [0.52,1.83,2.24]:
			s.box(portal,Vector3(x,y,0),Vector3(0.45,0.093,0.61),SLATE)
			s.box(portal,Vector3(x,y,0),Vector3(0.081,0.072,0.693),COPPER)
		for i: int in 3:
			s.box(portal,Vector3(x,2.39+0.12*i,0),Vector3(0.58+0.13*i,0.12,0.96+i*0.27),LACQUER if i==1 else "452123")
		var wing := 2.52 if side < 0 else 1.39
		var mid := x + side * (0.21 + wing * 0.5)
		for row: int in 8:
			var count := (3 if side < 0 else 2) + row % 2
			var span := wing / count
			for i: int in count:
				var p := Vector3(mid+(i+0.5)*span-wing*0.5,0.125+row*0.25,0)
				s.box(portal,p,Vector3(span-0.019,0.239,0.59),BRICKS[wear.randi_range(0,5)])
		s.box(portal,Vector3(mid,2.03,0),Vector3(wing,0.175,0.89),SLATE)
		for i: int in roundi(wing*4):
			s.box(portal,Vector3(mid-wing*0.5+0.125+i*0.25,2.15,0),Vector3(0.11,0.08,0.92),GLAZE)
	# Single patched door folded against the inside of the jamb.
	var leaf := Node3D.new()
	portal.add_child(leaf)
	leaf.position = Vector3(-half,0,0.24)
	leaf.rotation.y = -1.17
	for i: int in 6:
		s.box(leaf,Vector3((i+0.5)*size.x/6,1.16,0),Vector3(size.x/6-0.01,2.32,0.13),"532a21" if i%3==1 else "402325")
	for y: float in [0.24,1.16,2.05]:
		s.box(leaf,Vector3(half,y,0),Vector3(size.x,0.125,0.16),"33282a")
		for x: float in [0.12,size.x-0.12]:
			s.box(leaf,Vector3(x,y,0),Vector3(0.073,0.077,0.19),COPPER)
	s.box(portal,Vector3(0,0.08,0),Vector3(size.x,0.15,0.34),"624434")
	s.box(portal,Vector3(0,2.47,0),Vector3(size.x,0.32,0.46),"5d2521")
	s.box(portal,Vector3(0,2.45,0),Vector3(0.38,0.38,0.53),"b07946")
	s.box(portal,Vector3(0,2.45,0),Vector3(0.22,0.22,0.58),"28212a")
	# Overlapping wooden shingles held down by two stone-weighted runners.
	for tier: int in 5:
		var z := (tier-2)*0.32
		for j: int in 10:
			var x := ((j+0.5)/10-0.5)*width
			var y := 2.95 - tier*0.085 + (0.06 if j in [0,9] else 0.0)
			var shade: String = ["53413e","63493f","473835","493938","73604b"][wear.randi_range(0,4)]
			s.box(portal,Vector3(x,y,z),Vector3(width*0.1-0.008,0.118,0.406),shade)
			if j in [1,8]:
				s.box(portal,Vector3(x,y+0.09,z),Vector3(0.11,0.084,0.384),"29272b")
				if tier in [1,3]:
					s.shard(portal,Vector3(x,y+0.195,z),Vector3(0.34,0.16,0.265),"636067",j+tier)
