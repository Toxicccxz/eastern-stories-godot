extends RefCounted

## The wall bounds include half a course on both sides. Keep the eaves
## inside them so two adjoining wings can lift independently.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Stepped = preload("res://presentation/voxel/props/voxel_stepped_roof.gd")
const TILES := {
	"hip": ["1c323d", "497273", "39525a", "45505b"],
	"scroll": ["294747", "62827a", "3e635b", "4b645c"],
	"gable": ["343447", "566276", "464153", "696675"],
	"vent": ["573b33", "745443", "583c2c", "49352f"],
	"shed": ["392e2d", "493838", "473b35", "302526"],
	"broken": ["3d4541", "444943", "41433c", "5b5948"]
}


static func build(s: Shapes, roof: Node3D, span: Vector2, look: Dictionary, air: VoxelAmbience) -> void:
	var form := String(look["tile_roof"])
	if form == "pyramid":
		# A hall can have the same glazed cap as a pavilion. Its walls
		# enclose the people under it until the whole roof lifts.
		const Joinery = preload("res://presentation/voxel/props/voxel_garden_joinery.gd")
		Joinery.new(s, roof, look).canopy(span.x, span.y, air)
		return
	var tiles: Array = look.get("tiles", TILES[form])
	var timber := "4e3026" if form in ["hip", "scroll", "gable"] else "37241e"
	_frame(s, roof, span, look, timber)
	var cover := span - Vector2.ONE * 0.38
	if form == "broken":
		_ruin(s, roof, cover, tiles)
		return
	var old := tiles.slice(1)
	var spec := {"roof": tiles[0], "timber": timber, "worn": 0.12, "worn_colors": old,
		"gable": look.get("wall", timber), "eave_tiles": true, "overhang": 0.74}
	match form:
		"hip":
			spec.merge({"roof_form": "hip", "roof_tiles": "court_pan", "rise": 2.62,
				"eave_lift": 0.33, "ridge_ends": "947044", "bell": "c09453",
				"tile_border": "264e52", "corner_beasts": "a68653"})
			spec["roof"] = String(tiles[0]) + ":gloss"
		"scroll":
			spec.merge({"roof_form": "juanpeng", "roof_tiles": "glazed_pan", "rise": 1.65,
				"eave_lift": 0.13, "bell": "99ab92", "tile_border": "365955"})
		"gable":
			spec.merge({"roof_form": "fire_gable", "rise": 2.20, "eave_lift": 0.04,
				"wall": look.get("wall", "efe4d1"), "bell": "92969a"})
		"vent":
			spec.merge({"roof_form": "vented_gable", "rise": 0.96, "eave_lift": 0.0})
		"shed":
			spec.merge({"roof_form": "shed", "roof_tiles": "bark", "rise": 0.78,
				"eave_lift": 0.0})
			spec["eave_tiles"] = false
	var courses := Stepped.new(s, roof, null, spec)
	courses.build(cover, 0.0)
	if form == "hip":
		courses.procession({"count": 3, "color": "867141"})
	elif form == "vent":
		_chimney(s, roof, span)
	elif form == "shed":
		_weights(s, roof, cover)


## The near walls are cut low in the open room. Close their upper bays
## with the roof, leaving a generous doorway on either end of the wing.
static func _frame(s: Shapes, roof: Node3D, span: Vector2, look: Dictionary, timber: String) -> void:
	var drop := roof.get_parent_node_3d().position.y - 0.36
	var wall := String(look.get("wall", "52423a"))
	var boards := String(look.get("style", "")) == "boards"
	var band := "845039" if not boards else "48312a"
	s.box(roof, Vector3.DOWN * 0.16, Vector3(span.x - 0.72, 0.34, span.y - 0.72), "241b1c")
	for out: Vector3 in [Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		var across := Vector3(out.z, 0, -out.x).abs()
		var along := (span.x if out.z != 0.0 else span.y) - 1.0
		var at := out * ((span.y if out.z != 0.0 else span.x) - 1.0) * 0.5
		var face := out.abs()
		s.box(roof, at + Vector3.DOWN * 0.31, across * (along + 0.43) + face * 0.41 + Vector3.UP * 0.31, timber)
		s.box(roof, at + Vector3.DOWN * 0.45, across * along + face * 0.46 + Vector3.UP * 0.064, band)
		var opening := 0.0 if out.z != 0.0 else 2.5
		var half := along * 0.5
		var bays := maxi(1, roundi((half - opening) / (1.15 if boards else 3.25)))
		var pitch := (half - opening) / bays
		for sign_x: int in [-1, 1]:
			for i: int in bays + 1:
				var post := at + across * sign_x * (opening + i * pitch)
				if i < bays:
					var panel := post + across * sign_x * pitch * 0.5
					s.box(roof, panel + Vector3.DOWN * drop * 0.5, across * pitch + face * 0.14 + Vector3.UP * drop, wall)
				if sign_x < 0 and opening == 0.0 and i == 0:
					continue
				s.box(roof, post + Vector3.DOWN * drop * 0.5, Vector3(0.21, drop, 0.21), timber)
				s.box(roof, post + Vector3.DOWN * (drop - 0.14), Vector3(0.28, 0.30, 0.28), "514743")
				if not boards:
					s.box(roof, post + Vector3.DOWN * 0.66, across * 0.66 + face * 0.32 + Vector3.UP * 0.18, timber)
					s.box(roof, post + Vector3.DOWN * 0.52, across * 0.46 + face * 0.42 + Vector3.UP * 0.19, band)


## Warm vent slots tucked under a soot-black rain cap.
static func _chimney(s: Shapes, roof: Node3D, span: Vector2) -> void:
	var base := Vector3(span.x * 0.29, 0.0, -span.y * 0.19)
	var brick := ["754733", "8c5742", "844a39", "774437", "60352c", "4d312b", "392729"]
	s.box(roof, base + Vector3.UP * 1.04, Vector3(1.19, 2.08, 1.19), "443330")
	for i: int in brick.size():
		var course := base + Vector3.UP * (0.85 + i * 0.19)
		s.box(roof, course, Vector3(1.24, 0.176, 1.24), brick[i])
		var seam := Vector3.RIGHT * (-0.26 if i % 2 else 0.24)
		s.box(roof, course + seam, Vector3(0.032, 0.18, 1.26), "412e2d")
	s.box(roof, base + Vector3.UP * 2.12, Vector3(1.41, 0.14, 1.41), "342725")
	s.box(roof, base + Vector3.UP * 2.37, Vector3(0.88, 0.36, 0.88), "a34b2a:glow")
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			s.box(roof, base + Vector3(x * 0.52, 2.36, z * 0.52), Vector3(0.24, 0.39, 0.24), "412a24")
	s.box(roof, base + Vector3.UP * 2.60, Vector3(1.56, 0.14, 1.56), "2c2426")
	s.box(roof, base + Vector3.UP * 2.71, Vector3(1.24, 0.10, 1.24), "453d3b")
	var vent := Node3D.new()
	vent.name = "Vent"
	vent.position = base + Vector3.UP * 2.76
	roof.add_child(vent)


## Split timbers pinned with stone against the wind on a low lean-to.
static func _weights(s: Shapes, roof: Node3D, span: Vector2) -> void:
	for side: int in [-1, 1]:
		var z := side * span.y * 0.28
		var y := 0.27 + snappedf(0.78 * pow(0.5 - z / span.y, 1.46), Stepped.STEP)
		var at := Vector3(0, y, z)
		s.box(roof, at, Vector3(span.x - 0.32, 0.19, 0.27), "633c2a")
		for i: int in 4:
			var offset := (i - 1.5) * 0.268 + 0.013 * side
			var stone := at + Vector3(offset * span.x, 0.17, 0)
			s.box(roof, stone, Vector3(0.72, 0.21, 0.54), "595654")
			s.box(roof, stone + Vector3.UP * 0.131, Vector3(0.48, 0.085, 0.37), "81796a")


## Slipped tiles expose the timber in a hollow on the downhill face.
## A deep unlit soffit under the rafters keeps the ruin dark inside.
static func _ruin(s: Shapes, roof: Node3D, span: Vector2, tiles: Array) -> void:
	var cols := roundi(span.x / 0.49)
	var rows := roundi(span.y / 0.46)
	var dx := span.x / cols
	var dz := span.y / rows
	var seed := Shapes.place_seed(roundi(roof.global_position.x), roundi(roof.global_position.z))
	var peak := rows * 0.41
	var moss := ["465235", "57703f", "7d8246"]
	for i: int in cols:
		var x := (i + 0.5) * dx - span.x * 0.5
		for j: int in rows:
			var z := (j + 0.5) * dz - span.y * 0.5
			var mark := Shapes.place_seed(i, j, seed)
			var rise := minf(j / peak, (rows - 1 - j) / (rows - 1 - peak))
			var tear := Vector2(x / span.x + 0.12, z / span.y - 0.18).length()
			var rim := tear + 0.012 * (mark % 7) - 0.036
			var top := snappedf(1.35 * rise - 0.37 * (1.0 - smoothstep(0.11, 0.32, tear)), 0.11)
			var p := Vector3(x, top + 0.18, z)
			if rim < 0.184:
				# Only the surviving rafters carry the broken battens.
				if i % 3 == 1:
					s.box(roof, p + Vector3.DOWN * 0.24, Vector3(0.22, 0.23, dz), "573827")
				if j % 4 == 0 and (tear > 0.12 or i % 3 == 1):
					s.box(roof, p + Vector3.DOWN * 0.105, Vector3(dx, 0.16, 0.16), "886044")
				continue
			var color: String = tiles[mark % tiles.size()]
			var h := maxf(0.08, p.y + 0.04)
			s.box(roof, p + Vector3.DOWN * h * 0.5, Vector3(dx, h, dz), color)
			if i % 2 == 1 and mark % 13 != 0:
				s.box(roof, p + Vector3.UP * 0.04, Vector3(dx * 0.36, 0.11, dz), "615f51")
			if j == roundi(peak) and mark % 17 != 2:
				s.box(roof, p + Vector3.UP * 0.08, Vector3(dx, 0.22, dz), "37342d")
				s.box(roof, p + Vector3.UP * 0.21, Vector3(dx - 0.01, 0.095, dz * 0.71), "656356")
			# Lichen clusters around the break, with a second stain in
			# the shade of the gable. Leave the sunnier tiles alone.
			var damp := Vector2(x / span.x - 0.35, z / span.y + 0.24).length()
			if (rim < 0.241 or damp < 0.17) and mark % 4 != 2:
				s.box(roof, p + Vector3.UP * 0.065, Vector3(dx * 0.89, 0.15, dz * 0.78), moss[mark % 3])
				if mark % 3 == 1:
					s.box(roof, p + Vector3(0.13, 0.19, -0.12), Vector3(0.15, 0.15, 0.17), moss[2])
