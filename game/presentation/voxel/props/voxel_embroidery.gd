extends RefCounted

## A small table frame, its silk stretched between two rollers. The right-hand
## bud is still a dotted outline. Each mark is one raised stitch on the cloth.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const PEONY := [
	"........................",
	"........hhp.............",
	"....ppphppPr.ph...oo.o..",
	"..hpphPrrRhhpPPP.o....o.",
	"..pPrRPpppRRrPhpp..oo.o.",
	"ppPrrrPhrrhpPrPPPr....o.",
	"pprRrpRPhPrRppRrpP..o...",
	"hPPrRPryYYyrPPhhPPr.g...",
	".PprRPryYyYrRprRPPp.g...",
	".pPrRhhryyhppRrPrPgg....",
	"..hppRrrrRPrrrrPhpg..g..",
	".g.ppRrPPhPrRrrPpg..gGg.",
	".gg.pppPPrRppPPhg..gGG..",
	".gGg..ggpppppgg...gGG...",
	".gGGgg..GGGggg..ggGg....",
	"..ggGgg..GGGg.ggGgg.ggg.",
	"...ggGGgg.GGggg...ggGg..",
	"....gggGGgggg....gGGg...",
	"..ggGGgg.ggg.gggGGg.....",
	"..gGg.....gg.gg.........",
	".........gG.............",
]

var s: Shapes
var root: Node3D


func desk(shapes: Shapes, parent: Node3D, look: Dictionary, w: float, d: float) -> void:
	s = shapes
	root = parent
	var wood := String(look.get("wood", "7d4735"))
	var silk := String(look.get("silk", "b55359"))
	var saved := s.frame
	s.frame = saved.scaled_local(Vector3(w * 0.5, 1.0, d))
	_table(wood)
	_papers()
	_lamp(String(look.get("lamp", "ffb35d")))
	_frame(wood, String(look.get("cloth", "e8cf9d")), Color(silk))
	_tools(silk)
	s.frame = saved


func _table(wood: String) -> void:
	var dark := Color(wood).darkened(0.29).to_html(false)
	for x: float in [-0.88, 0.88]:
		for z: float in [-0.386, 0.386]:
			s.box(root, Vector3(x, 0.45, z), Vector3(0.109, 0.9, 0.114), dark)
			s.box(root, Vector3(x, 0.065, z), Vector3(0.136, 0.122, 0.14), wood)
		s.box(root, Vector3(x, 0.31, 0), Vector3(0.073, 0.09, 0.77), wood)
	s.box(root, Vector3(0, 0.843, 0), Vector3(1.91, 0.191, 0.875), dark)
	s.box(root, Vector3(0, 0.839, 0.44), Vector3(1.47, 0.136, 0.046), wood)
	for x: float in [-0.44, 0.44]:
		s.box(root, Vector3(x, 0.843, 0.466), Vector3(0.101, 0.082, 0.029), "b2864a")
		s.box(root, Vector3(x, 0.838, 0.484), Vector3(0.055, 0.042, 0.031), "5b4632")
	for i: int in 3:
		s.box(root, Vector3(0, 0.958, (i - 1) * 0.333), Vector3(2, 0.084, 0.325),
			Color(wood).lightened(0.033 * i).to_html(false))


func _papers() -> void:
	for sheet: int in 4:
		s.tilted_box(root, Vector3(-0.666, 1.011 + sheet * 0.022, 0.163), Vector3(0.476, 0.022, 0.479),
			["c0935e", "eece86", "cfa162", "f2d596"][sheet], Vector3(0, (sheet - 3) * 0.045, 0))
	for column: int in 5:
		for mark: int in (4 if column == 4 else 6):
			var at := Vector3(-0.521 - column * 0.073, 1.093, 0.002 + mark * 0.062)
			s.box(root, at, Vector3(0.022 + ((column + mark) % 3) * 0.007, 0.01, 0.043), "635245")
	s.box(root, Vector3(-0.828, 1.094, 0.34), Vector3(0.059, 0.012, 0.062), "a34232")


## Shallow bronze saucer with the wick drawn up over its lip.
func _lamp(tint: String) -> void:
	var foot := Vector3(-0.759, 1, -0.269)
	s.box(root, foot + Vector3.UP * 0.032, Vector3(0.256, 0.064, 0.25), "605033")
	s.box(root, foot + Vector3.UP * 0.18, Vector3(0.092, 0.234, 0.096), "805c38")
	s.box(root, foot + Vector3.UP * 0.159, Vector3(0.154, 0.065, 0.15), "b68442")
	s.box(root, foot + Vector3.UP * 0.299, Vector3(0.224, 0.079, 0.221), "655330")
	s.box(root, foot + Vector3.UP * 0.351, Vector3(0.313, 0.053, 0.292), "af813b")
	s.box(root, foot + Vector3.UP * 0.379, Vector3(0.251, 0.015, 0.233), "523320:gloss")
	var wick := foot + Vector3(0.111, 0.4, 0.064)
	s.box(root, wick, Vector3(0.046, 0.05, 0.04), "302226")
	s.box(root, wick + Vector3.UP * 0.087, Vector3(0.096, 0.139, 0.094), tint + ":glow")
	s.box(root, wick + Vector3(0.015, 0.168, 0), Vector3(0.051, 0.094, 0.054), "fff3bb:glow")
	var glow := OmniLight3D.new()
	glow.name = "OilLamp"
	glow.position = s.frame * (wick + Vector3.UP * 0.16)
	glow.light_color = Color(tint)
	glow.omni_range = 4.8
	glow.set_meta("day_energy", 0.73)
	glow.set_meta("night_energy", 2.12)
	glow.set_meta("flicker", 0.1)
	root.add_child(glow)


func _frame(wood: String, cloth: String, dye: Color) -> void:
	var saved := s.frame
	var pivot := Vector3(0.307, 1.483, -0.076)
	for side: int in [-1, 1]:
		var x := pivot.x + 0.6 * side
		s.box(root, Vector3(x, 1.037, pivot.z), Vector3(0.112, 0.074, 0.596), "663623")
		s.box(root, Vector3(x, 1.292, pivot.z), Vector3(0.068, 0.479, 0.103), "99623c")
		s.box(root, pivot + Vector3.RIGHT * (side * 0.647), Vector3(0.063, 0.079, 0.082), "ba914c")
	s.frame = saved * Transform3D(Basis(Vector3.RIGHT, 0.854), pivot)
	s.box(root, Vector3.ZERO, Vector3(1.015, 0.025, 0.915), cloth)
	for side: int in [-1, 1]:
		s.box(root, Vector3(side * 0.55, 0, 0), Vector3(0.052, 0.058, 1.089), wood)
		s.box(root, Vector3(0, 0, side * 0.483), Vector3(1.258, 0.074, 0.087), "ad7143")
		s.box(root, Vector3(0, 0, side * 0.466), Vector3(1.012, 0.081, 0.064), "d0ac77")
		for i: int in 9:
			s.box(root, Vector3(side * 0.534, 0.01, (i - 4) * 0.096), Vector3(0.097, 0.047, 0.019), "ccb490")
	var palette := {
		"h": "f4bea2", "p": dye.lightened(0.32).to_html(false), "P": dye.to_html(false),
		"r": dye.darkened(0.24).to_html(false), "R": dye.darkened(0.44).to_html(false),
		"y": "e3a235", "Y": "fbe174", "g": "728153", "G": "3c6856", "o": "926656"
	}
	for j: int in PEONY.size():
		var row: String = PEONY[j]
		for i: int in row.length():
			var stitch := row.substr(i, 1)
			if stitch == ".":
				continue
			var at := Vector3((i - 11.5) * 0.041, 0.018, (j - 10) * 0.041)
			s.box(root, at, Vector3(0.038 if stitch != "o" else 0.021, 0.015, 0.041), palette[stitch])
	s.frame = saved


func _tools(silk: String) -> void:
	for i: int in 2:
		var spool := Vector3(0.09 + i * 0.174, 1.066, 0.395)
		s.box(root, spool, Vector3(0.112, 0.111, 0.108), silk if i == 0 else "57786b")
		for end: int in [-1, 1]:
			s.box(root, spool + Vector3.UP * (0.055 * end), Vector3(0.135, 0.022, 0.131), "cb9659")
	# The two eyes and crossed blades of a little pair of scissors.
	for side: int in [-1, 1]:
		var grip := Vector3(0.468, 1.018, 0.384 + side * 0.055)
		s.box(root, grip, Vector3(0.119, 0.027, 0.099), "cda359")
		s.box(root, grip + Vector3.UP * 0.012, Vector3(0.069, 0.017, 0.053), "63362a")
		s.tilted_box(root, Vector3(0.678, 1.021 + side * 0.009, 0.385), Vector3(0.356, 0.019, 0.033),
			"bdbaac", Vector3(0, side * 0.25, 0))
	s.box(root, Vector3(0.676, 1.042, 0.386), Vector3(0.039, 0.021, 0.041), "625046")
