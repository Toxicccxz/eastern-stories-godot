extends RefCounted

## 战斗界面重做 包 3 (build/plans, 计划四「近而低」): the picture interface's camera. Its three
## cases and their numbers (open ground, the camera's side against a wall, a crowd: each lower
## and nearer than the old camera, the steepest of those that apply); how much of a figure
## something tall stands before, by its height and how far off it is, a figure having a width;
## a fight set down where the least stands before it, the nearest place as ever when no cost is
## given or not everyone can stand; the show's space and what is before it. Then real fights
## from the battle lab: under the old panels the old camera and nothing lent; F9 puts the lens
## in its place and back; scenery that is no occluder gives way before the fighters (not what
## stands behind them, aside, or lies low), its shadow kept whole, and is as it was when the
## fight is over; one standing by before them gives way too and is no subject meanwhile; three
## on a side take the crowd's pitch; a narrow street the walled one; and the training show looks
## through the same lens, putting the camera and the scenery back when it ends — its own only: a
## fight that opened over it keeps its stage. What the map knows to stand high (furniture also
## outdoors, a wood, one standing by, a house but for those inside it); the trees the view drew
## one by one — the root of each kept, its stem standing in the cell it is rooted in as high as
## where its leaves begin (a great tree's bole as wide as it was built), the leaves a drum hung
## over the ground (VoxelCrown) that the eye looks under at who stands
## below it and over at who stands far behind, gathered for a piece of ground (those shown; not
## beside it, behind it, past the eye or under every sight line), and what a fight pays for
## where it is set down among them; only a plain surface is lent, with its own finish and glow;
## the key that turns the interface in the middle of an opening. Presentation only: nothing
## here changes a rule.

const BANDIT: String = "oldpine.npc.bandit"
## A colour no map uses, so the surfaces made here share no occluder's material.
const ODD := Color(0.123, 0.456, 0.789)

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	var turns: bool = BattlePace.manual_turns
	var opening: int = BattlePace.opening
	_cases()
	_cover()
	_hung()
	_setting_down()
	_roofs()
	_houses_and_cells()
	_crowns(tree)
	_show_space(tree)
	await _duel(tree)
	await _crowd_and_street(tree)
	BattleFace.turn(false)
	BattlePace.manual_turns = turns
	BattlePace.opening = opening
	return {"assertions": _count, "failures": _failures}


func _cases() -> void:
	var lens: Dictionary = BattleLens.data()
	var cases: Dictionary = lens.get("cases", {})
	_check(cases.has(BattleLens.OPEN) and cases.has(BattleLens.WALLED) and cases.has(BattleLens.CROWD), "the lens has its three cases")
	_check(not BattleFace.picture() and not BattleLens.on(), "the old panels: the lens is off")
	BattleFace.turn(true)
	_check(BattleLens.on(), "the picture interface: on")
	BattleFace.turn(false)
	var from: int = int(lens["crowd_from"])
	_check(BattleLens.case_of(false, 1) == BattleLens.OPEN and BattleLens.case_of(false, from - 1) == BattleLens.OPEN, "open ground, few fighters: the open case")
	_check(BattleLens.case_of(true, 1) == BattleLens.WALLED, "the camera's side against a wall: the walled case")
	_check(BattleLens.case_of(false, from) == BattleLens.CROWD, "%d on a side: the crowd's" % from)
	var steeper: String = BattleLens.WALLED if BattleLens.pitch(BattleLens.WALLED, false) > BattleLens.pitch(BattleLens.CROWD, false) else BattleLens.CROWD
	_check(BattleLens.case_of(true, from + 2) == steeper, "both: the steeper of the two (%s)" % steeper)
	var old: Dictionary = BattleArena.data()["camera"]
	var kept: Dictionary = old.duplicate(true)
	for key: String in [BattleLens.OPEN, BattleLens.WALLED, BattleLens.CROWD]:
		_check(BattleLens.pitch(key, false) < float(old["pitch_degrees"]) and BattleLens.pitch(key, true) < BattleLens.pitch(key, false), "%s: lower than the old camera, lower still while the blows are told" % key)
	_check(BattleLens.pitch(BattleLens.OPEN, false) < BattleLens.pitch(BattleLens.CROWD, false) and BattleLens.pitch(BattleLens.OPEN, false) < BattleLens.pitch(BattleLens.WALLED, false), "open ground is the lowest")
	var numbers: Dictionary = BattleLens.camera(BattleLens.WALLED)
	_check(is_equal_approx(float(numbers["size"]), float(lens["size"])) and is_equal_approx(float(numbers["near_size"]), float(lens["near_size"])) and float(lens["size"]) < float(old["size"]) and float(lens["near_size"]) < float(lens["size"]), "nearer than the old camera, nearer still for the blows")
	_check(is_equal_approx(float(numbers["pitch_degrees"]), BattleLens.pitch(BattleLens.WALLED, false)) and is_equal_approx(float(numbers["near_pitch_degrees"]), BattleLens.pitch(BattleLens.WALLED, true)) and is_equal_approx(float(numbers["small_pitch_degrees"]), BattleLens.pitch(BattleLens.WALLED, false)), "the case's pitches under the camera's own keys (a small room is the walled case)")
	_check(numbers["crowd_zoom"] == old["crowd_zoom"] and numbers["focus_in_ms"] == old["focus_in_ms"] and old == kept, "the rest is the old camera's, which is left as it was")
	_check(BattleLens.toward(0.0).is_equal_approx(Vector2(0, 1)) and BattleLens.toward(PI / 4.0).is_equal_approx(Vector2(1, 1).normalized()), "the way to the camera on the 2D map turns with its yaw")


func _cover() -> void:
	var one: Array[Vector2] = [Vector2.ZERO]
	var way := Vector2(0, 1)
	var open := func(_point: Vector2) -> float: return 0.0
	_check(is_zero_approx(BattleLens.covered(open, one, way, 20.0, 12.0)), "open ground hides nothing")
	# A wall 3.2 high, one unit toward the camera.
	var near_wall := func(point: Vector2) -> float: return 3.2 if point.y >= 32.0 and point.y < 48.0 else 0.0
	_check(is_equal_approx(BattleLens.covered(near_wall, one, way, 20.0, 12.0), 1.0), "a wall close before a figure hides it whole")
	_check(is_zero_approx(BattleLens.covered(near_wall, one, -way, 20.0, 12.0)), "one behind it hides nothing")
	# The same wall eight units off: the sight line has risen 8 * tan(20°) = 2.91 by then.
	var far_wall := func(point: Vector2) -> float: return 3.2 if point.y >= 256.0 and point.y < 272.0 else 0.0
	var share: float = BattleLens.covered(far_wall, one, way, 20.0, 12.0)
	_check(is_equal_approx(share, (3.2 - 8.0 * tan(deg_to_rad(20.0))) / BattleLens.FIGURE) and share > 0.1 and share < 0.25, "far off it hides the feet only (%.2f)" % share)
	_check(is_zero_approx(BattleLens.covered(far_wall, one, way, 28.0, 12.0)), "and nothing from a steeper camera")
	_check(is_zero_approx(BattleLens.covered(far_wall, one, way, 20.0, 6.0)), "nor is it looked for beyond the reach")
	var two: Array[Vector2] = [Vector2.ZERO, Vector2(400, 0)]
	var half_wall := func(point: Vector2) -> float: return 3.2 if point.y >= 32.0 and point.y < 48.0 and point.x < 200.0 else 0.0
	_check(is_equal_approx(BattleLens.covered(half_wall, two, way, 20.0, 12.0), 0.5), "one of two hidden: half")
	# A post narrower than a figure, before its shoulder.
	var post := func(point: Vector2) -> float: return 3.2 if point.y >= 32.0 and point.y < 48.0 and point.x >= 6.0 and point.x < 14.0 else 0.0
	_check(is_zero_approx(BattleLens.covered(post, one, way, 20.0, 12.0)) and is_equal_approx(BattleLens.covered(post, one, way, 20.0, 12.0, 10.0), 1.0 / 3.0), "a figure has a width: a post before one shoulder hides a third of it")
	_check(BattleLens.shoulder() > 0.0 and BattleLens.shoulder() < BattleArena.BODY * 2.0, "half a figure's width from the data (%.1f px)" % BattleLens.shoulder())


## Leaves hung over the ground (a Canopy's drums): the eye looks under them at who stands
## below, meets them before who stands close behind, and looks over them at who stands far
## behind, but for the legs — as far off as the eye stands, whatever the ground's reach. A
## figure has a width. With what stands on the ground, and with each other, no part of a figure
## is counted twice. Nothing past the eye.
func _hung() -> void:
	var one: Array[Vector2] = [Vector2.ZERO]
	var way := Vector2(0, 1)
	var open := func(_point: Vector2) -> float: return 0.0
	var rise: float = tan(deg_to_rad(20.0))
	var whole: float = BattleLens.FIGURE
	# Leaves from 2.0 to 4.0 up, two units across, their middle three units toward the camera:
	# their near edge 2 off, their far edge 4. The lines from below 2.0 - 4 * rise pass under.
	var before: BattleLens.Canopy = _canopy(Vector2(0, 96), 32.0, 2.0, 4.0)
	var share: float = BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, before)
	_check(is_equal_approx(share, (whole - (2.0 - 4.0 * rise)) / whole) and share > 0.6 and share < 0.8, "leaves hung close before a figure hide it down to where the eye looks under them (%.2f)" % share)
	_check(is_equal_approx(BattleLens.covered(open, one, way, 28.0, 12.0, 0.0, before), 1.0), "from steeper the eye no longer looks under them")
	_check(is_zero_approx(BattleLens.covered(open, one, -way, 20.0, 12.0, 0.0, before)), "those behind a figure hide nothing")
	_check(is_zero_approx(BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, _canopy(Vector2(40, 96), 32.0, 2.0, 4.0))), "nor those beside its sight line")
	_check(is_zero_approx(BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, BattleLens.Canopy.new())) and is_zero_approx(BattleLens.covered(open, [] as Array[Vector2], way, 20.0, 12.0, 0.0, before)), "no leaves, nothing hidden; nobody, nothing")
	# Under them: only what of the figure reaches up into the rim before it.
	var under: float = BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, _canopy(Vector2.ZERO, 32.0, 2.0, 4.0))
	_check(is_equal_approx(under, (whole - (2.0 - 1.0 * rise)) / whole) and under < 0.1, "one standing under a low crown is behind its rim only (%.2f)" % under)
	_check(is_zero_approx(BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, _canopy(Vector2.ZERO, 192.0, 5.0, 9.0))), "and under a great tree's not at all: the eye looks under it")
	# Far behind: the line from the feet has risen 9 * rise by the near edge.
	var behind: float = BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, _canopy(Vector2(0, 320), 32.0, 2.0, 4.0))
	_check(is_equal_approx(behind, (4.0 - 9.0 * rise) / whole) and behind > 0.3 and behind < 0.5, "far behind a crown the eye looks over it at all but the legs (%.2f)" % behind)
	_check(is_equal_approx(BattleLens.covered(open, one, way, 20.0, 6.0, 0.0, _canopy(Vector2(0, 320), 32.0, 2.0, 4.0)), behind), "leaves are met as far off as the eye stands, whatever the ground's reach")
	_check(is_zero_approx(BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, _canopy(Vector2(0, 400), 32.0, 2.0, 4.0))), "and from farther still the eye looks over all of it")
	# A figure has a width: leaves before one shoulder only (30 px off its line: a chord of them).
	var chord: float = sqrt(32.0 * 32.0 - 30.0 * 30.0)
	var third: float = BattleLens.covered(open, one, way, 20.0, 12.0, 10.0, _canopy(Vector2(40, 96), 32.0, 2.0, 4.0))
	_check(is_equal_approx(third, (whole - (2.0 - (96.0 + chord) / 32.0 * rise)) / whole / 3.0) and third > 0.15, "leaves before one shoulder hide that side of it (%.2f)" % third)
	# Nothing past the eye: a tower of leaves 31 units off, the eye 30 off — and 40 off.
	_check(is_zero_approx(BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, _canopy(Vector2(0, 992), 16.0, 0.0, 20.0, 30.0))) and is_equal_approx(BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, _canopy(Vector2(0, 992), 16.0, 0.0, 20.0, 40.0)), 1.0), "what stands past the eye hides nobody")
	var clipped: float = BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, _canopy(Vector2(0, 960), 64.0, 11.0, 20.0, 30.0))
	_check(is_equal_approx(clipped, (whole - (11.0 - 30.0 * rise)) / whole) and clipped < 0.99 and is_equal_approx(BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, _canopy(Vector2(0, 960), 64.0, 11.0, 20.0, 40.0)), 1.0), "leaves the eye stands among count as far as the eye (%.3f)" % clipped)
	# With what stands on the ground: the wall eight units off hides the feet, the leaves what
	# is over 2.0 - 4 * rise; between the two the figure shows.
	var far_wall := func(point: Vector2) -> float: return 3.2 if point.y >= 256.0 and point.y < 272.0 else 0.0
	var both: float = BattleLens.covered(far_wall, one, way, 20.0, 12.0, 0.0, before)
	_check(is_equal_approx(both, ((3.2 - 8.0 * rise) + whole - (2.0 - 4.0 * rise)) / whole) and both < 1.0, "what stands on the ground and what hangs over it add up (%.2f)" % both)
	# Never the same part twice: a thing one unit off hiding the figure to 1.0, the leaves from 0.54 up.
	var low_thing := func(point: Vector2) -> float: return 1.0 + rise if point.y >= 32.0 and point.y < 48.0 else 0.0
	_check(is_equal_approx(BattleLens.covered(low_thing, one, way, 20.0, 12.0, 0.0, before), 1.0), "a part behind both is counted once")
	var two: BattleLens.Canopy = _canopy(Vector2(0, 96), 32.0, 2.0, 4.0)
	_more(two, Vector2(0, 320), 32.0, 2.0, 4.0)
	_check(is_equal_approx(BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, two), 1.0), "two crowns standing before the same part hide it once")
	# One over the figure hiding its head (from 1.2 up), one far before it hiding its legs.
	var apart: BattleLens.Canopy = _canopy(Vector2.ZERO, 32.0, 1.2 + rise, 4.0)
	_more(apart, Vector2(0, 320), 32.0, 2.0, 4.0)
	var gap: float = BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, apart)
	_check(is_equal_approx(gap, ((4.0 - 9.0 * rise) + (whole - 1.2)) / whole) and gap < 0.8, "and what shows between two crowns still shows (%.2f)" % gap)
	# A shrub round the figure itself (leaves from 0.6 to 1.2, reaching a unit toward the eye and
	# two behind): its leaves count from where the figure stands, not from behind it.
	var shrub: float = BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, _canopy(Vector2(0, -16), 48.0, 0.6, 1.2))
	_check(is_equal_approx(shrub, (1.2 - (0.6 - 1.0 * rise)) / whole) and shrub < 0.6, "one standing in a shrub is behind what of it is before him, no more (%.2f)" % shrub)
	# Along the map's diagonal, where the game's eye always stands: the same.
	var slant: Vector2 = BattleLens.toward(PI / 4.0)
	var across := Vector2(-slant.y, slant.x)
	_check(is_equal_approx(absf(slant.x), absf(slant.y)) and is_equal_approx(BattleLens.covered(open, one, slant, 20.0, 12.0, 0.0, _canopy(slant * 96.0, 32.0, 2.0, 4.0)), share) and is_zero_approx(BattleLens.covered(open, one, slant, 20.0, 12.0, 0.0, _canopy(slant * 96.0 + across * 40.0, 32.0, 2.0, 4.0))) and is_zero_approx(BattleLens.covered(open, one, slant, 20.0, 12.0, 0.0, _canopy(slant * -96.0, 32.0, 2.0, 4.0))), "looked at along the map's diagonal, as the game looks: before, beside, behind")
	# The same crowns asked about from one side, then from another.
	var turned: BattleLens.Canopy = _canopy(slant * 96.0, 32.0, 2.0, 4.0)
	_check(is_zero_approx(BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, turned)) and is_equal_approx(BattleLens.covered(open, one, slant, 20.0, 12.0, 0.0, turned), share) and is_zero_approx(BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, turned)), "the same crowns looked at from another side are met where they then stand")
	_more(turned, Vector2(0, 96), 32.0, 2.0, 4.0)
	_check(is_equal_approx(BattleLens.covered(open, one, way, 20.0, 12.0, 0.0, turned), share), "and one hung among them since is met too")


func _setting_down() -> void:
	var local: Array[Vector2] = [Vector2(-38, 0), Vector2(38, 0)]
	var middle := Vector2(100, 100)
	var open := func(_point: Vector2) -> bool: return true
	var weight: float = float(BattleLens.data()["foreground"]["weight"])
	var limit: int = int(BattleLens.data()["foreground"]["candidates"])
	var asked: Array[int] = [0]
	# Something stands before whoever is set down east of x = 130: full cover.
	var east := func(places: Array[Vector2]) -> float:
		asked[0] += 1
		return weight if places.any(func(place: Vector2) -> bool: return place.x > 130.0) else 0.0
	_check(BattleArena.settle_on(open, middle, 0.0, local, 6) == middle, "no cost: the fight stays at its middle, as ever")
	_check(BattleArena.settle_on(open, middle, 0.0, local, 6, east) == Vector2(84, 100), "something before a fighter: the fight is set down one cell aside, where nothing is")
	_check(asked[0] <= 5, "and no further place is asked for once none could be better (%d asked)" % asked[0])
	# Half a cell's worth of cover is not worth a cell's walk.
	var slight := func(places: Array[Vector2]) -> float: return 0.5 if places.any(func(place: Vector2) -> bool: return place.x > 130.0) else 0.0
	_check(BattleArena.settle_on(open, middle, 0.0, local, 6, slight) == middle, "a little cover is not worth the walk: it stays")
	# Covered alike everywhere: the nearest, after no more than `candidates` places.
	asked[0] = 0
	var alike := func(_places: Array[Vector2]) -> float:
		asked[0] += 1
		return weight
	_check(BattleArena.settle_on(open, middle, 0.0, local, 6, alike) == middle and asked[0] == limit, "covered alike everywhere: the nearest, and the search stops at %d places (%d asked)" % [limit, asked[0]])
	# A wall east of x = 120: where everyone stands comes first, the cost among those.
	var wall := func(point: Vector2) -> bool: return point.x < 120.0
	_check(BattleArena.settle_on(wall, middle, 0.0, local, 6, alike) == BattleArena.settle_on(wall, middle, 0.0, local, 6) and BattleArena.settle_on(wall, middle, 0.0, local, 6) == Vector2(68, 100), "a wall where a place would be: where both stand free first, the cost only among such places")
	# Nowhere holds both: the cost is never asked, the place that frees the most as ever.
	asked[0] = 0
	var strip := func(point: Vector2) -> bool: return point.x > 60.0 and point.x < 80.0
	_check(BattleArena.settle_on(strip, middle, 0.0, local, 6, alike) == BattleArena.settle_on(strip, middle, 0.0, local, 6) and asked[0] == 0, "nowhere holds everyone: the cost is not asked")


## The show's space on a bare VoxelOcclusion: what is before it, what is lent and put back.
func _show_space(tree: SceneTree) -> void:
	var occlusion := VoxelOcclusion.new()
	var to_eye := Vector3(0, 0.5, 1).normalized()
	_check(not occlusion.before_show(Vector3.ZERO, to_eye) and not occlusion.figure_before_show(Vector3.ZERO, to_eye, Vector3.RIGHT) and not occlusion.lending(), "no show: nothing is before it, nothing lent")
	occlusion.lend(24.0)
	_check(not occlusion.lending(), "nor can anything be lent without one")
	# A stage at the origin turned to +z, 2 x 1 units, from 0.3 to 2.2 over its foot.
	occlusion.hold_show(Transform3D.IDENTITY, Rect2(-1.0, -0.5, 2.0, 1.0), 0.3, 2.2)
	_check(occlusion.before_show(Vector3(0, 1, 0), to_eye), "one standing in the show's space")
	_check(occlusion.before_show(Vector3(0, 1.5, 3.0), to_eye), "one between it and the eye")
	_check(not occlusion.before_show(Vector3(0, 1, -4.0), to_eye), "not one behind it")
	_check(not occlusion.before_show(Vector3(6.0, 1, 3.0), to_eye), "nor one off to the side")
	_check(not occlusion.before_show(Vector3(0, 9.0, 3.0), to_eye), "nor what the eye looks under")
	# A figure has a height and a width: its head or a shoulder before the show is enough.
	_check(occlusion.figure_before_show(Vector3(0, 0, 2.0), to_eye, Vector3.RIGHT) and not occlusion.figure_before_show(Vector3(0, 0, -4.0), to_eye, Vector3.RIGHT), "a figure before the show; not one behind it")
	_check(not occlusion.before_show(Vector3(0, 0.9, 3.5), to_eye) and occlusion.figure_before_show(Vector3(0, 0, 3.5), to_eye, Vector3.RIGHT) and not occlusion.figure_before_show(Vector3(0, 0, 5.0), to_eye, Vector3.RIGHT), "one whose head is before the show though its middle is not; not one farther off")
	_check(not occlusion.before_show(Vector3(1.5, 0.9, 2.0), to_eye) and occlusion.figure_before_show(Vector3(1.5, 0, 2.0), to_eye, Vector3.RIGHT) and not occlusion.figure_before_show(Vector3(2.0, 0, 2.0), to_eye, Vector3.RIGHT), "or a shoulder; not one a step aside")
	var widest: float = 0.0
	for height: float in VoxelOcclusion.FIGURE_HEIGHTS:
		for side: float in VoxelOcclusion.FIGURE_SIDES:
			widest = maxf(widest, Vector2(height - VoxelOcclusion.FIGURE_HEIGHTS[0], side).length())
	_check(widest <= VoxelOcclusion.FIGURE_SPAN, "the quick look that turns away those far off reaches as far as a figure does")
	# Scenery under a map's root: lent by where it stands.
	var root := Node3D.new()
	tree.root.add_child(root)
	var holder := Node3D.new()
	root.add_child(holder)
	var ground: MeshInstance3D = _box(root, Vector3(0, 1.0, 3.0))
	var before: MeshInstance3D = _box(holder, Vector3(0, 1.0, 3.0))
	var behind: MeshInstance3D = _box(holder, Vector3(0, 1.0, -6.0))
	var aside: MeshInstance3D = _box(holder, Vector3(8.0, 1.0, 3.0))
	var low: MeshInstance3D = _box(holder, Vector3(0, 0.1, 3.0), Vector3(0.6, 0.1, 0.6))
	var beyond: MeshInstance3D = _box(holder, Vector3(0, 1.0, 40.0))
	var unlit: MeshInstance3D = _box(holder, Vector3(0.5, 1.0, 2.0))
	unlit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A crown set by hand: it stirs in the wind, and is loose all the same.
	var grove := Node3D.new()
	root.add_child(grove)
	var crown: MeshInstance3D = _box(grove, Vector3(-0.5, 1.6, 2.5))
	(crown.material_override as StandardMaterial3D).set_meta("sways", true)
	# What the see-through cannot stand in for, each before the show: a glow that takes no light,
	# a two-sided cloth, a plate with a picture on it.
	var glow: MeshInstance3D = _box(holder, Vector3(0.9, 1.0, 2.2))
	(glow.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var cloth: MeshInstance3D = _box(holder, Vector3(-0.9, 1.0, 2.2))
	(cloth.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	var plate: MeshInstance3D = _box(holder, Vector3(0.9, 1.0, 4.0))
	(plate.material_override as StandardMaterial3D).albedo_texture = PlaceholderTexture2D.new()
	# A finish and a glow of their own: a pot the shapes did not glaze, a pane that glows by
	# night alone, its energy where the hour has set it (VoxelLighting).
	var pot: MeshInstance3D = _box(holder, Vector3(-0.9, 1.0, 4.0))
	(pot.material_override as StandardMaterial3D).roughness = 0.35
	var pane: MeshInstance3D = _box(holder, Vector3(0.0, 1.6, 4.4))
	var lit := pane.material_override as StandardMaterial3D
	lit.emission_enabled = true
	lit.emission = Color(1.0, 0.8, 0.4)
	lit.emission_energy_multiplier = 0.2
	lit.set_meta("night_only", true)
	occlusion.stir(root)
	var stirring: Material = crown.material_override
	occlusion.stir(root)
	var worn: Material = before.material_override
	var children: int = holder.get_child_count()
	_check(VoxelOcclusion.stands_in(worn as StandardMaterial3D) and not VoxelOcclusion.stands_in(glow.material_override as StandardMaterial3D) and not VoxelOcclusion.stands_in(cloth.material_override as StandardMaterial3D) and not VoxelOcclusion.stands_in(plate.material_override as StandardMaterial3D), "the see-through stands in for a plain surface only")
	occlusion.set_night(0.4)
	occlusion.lend(24.0)
	var lent := before.material_override as ShaderMaterial
	_check(occlusion.lending() and lent != null and lent.shader == VoxelOcclusion.SHADER and is_equal_approx(float(lent.get_shader_parameter("show_on")), 1.0), "what stands before the show wears the see-through, the show held on it")
	_check(lent != null and (lent.get_shader_parameter("tint") as Color).is_equal_approx(ODD) and is_equal_approx(float(lent.get_shader_parameter("night_amount")), 0.4), "in its own colour, by the night it is")
	_check(before.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and before.get_child_count() == 1 and holder.get_child_count() == children, "its shadow cast by a twin under it")
	var twin := before.get_child(0) as MeshInstance3D
	_check(twin != null and twin.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and twin.material_override == worn and twin.mesh == before.mesh and twin.transform == Transform3D.IDENTITY, "whole, in what it wore, where it is")
	before.visible = false
	_check(twin != null and not twin.is_visible_in_tree(), "and gone with it while it is hidden")
	before.visible = true
	_check(unlit.material_override is ShaderMaterial and unlit.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and unlit.get_child_count() == 0, "what cast no shadow gets no twin")
	_check(glow.material_override is StandardMaterial3D and cloth.material_override is StandardMaterial3D and plate.material_override is StandardMaterial3D, "a glow that takes no light, a two-sided cloth, a plate with a picture: left in their own material")
	var glazed := pot.material_override as ShaderMaterial
	_check(glazed != null and is_equal_approx(float(glazed.get_shader_parameter("surface_roughness")), 0.35) and lent != null and lent.get_shader_parameter("surface_roughness") == null, "a finish of its own goes with it; a plain surface keeps the shader's")
	var window := pane.material_override as ShaderMaterial
	_check(window != null and bool(window.get_shader_parameter("night_only")) and (window.get_shader_parameter("emission_tint") as Color).is_equal_approx(Color(1.0, 0.8, 0.4) * VoxelLighting.WINDOW_ENERGY), "a pane that glows by night alone: its glow at full night, whatever the hour has set its energy to")
	var leaves := crown.material_override as ShaderMaterial
	_check(stirring is ShaderMaterial and (stirring as ShaderMaterial).shader == VoxelOcclusion.PLAIN and leaves != null and leaves != stirring and leaves.shader == VoxelOcclusion.SHADER and is_equal_approx(float(leaves.get_shader_parameter("sway")), 1.0), "a crown that stirs gives way too (asked to stir twice or once), stirring still")
	for kept: Array in [[behind, "behind the show"], [aside, "off to the side"], [low, "lying low"], [beyond, "beyond the reach"], [ground, "the ground's own"]]:
		_check((kept[0] as MeshInstance3D).material_override is StandardMaterial3D, "%s: left as it is" % kept[1])
	# The same show asked again: nothing more; a wider one: lent anew.
	occlusion.lend(24.0)
	_check(before.get_child_count() == 1 and before.get_child(0) == twin, "asked again for the same show: nothing more")
	# (What stood aside has come before the show meanwhile.)
	aside.position = Vector3(0.8, 1.0, 6.0)
	occlusion.lend(60.0)
	_check(beyond.material_override is ShaderMaterial and before.material_override is ShaderMaterial and before.get_child_count() == 1 and beyond.get_child_count() == 1, "a longer reach: what it now takes in is lent, the rest once")
	_check(aside.material_override is ShaderMaterial, "a thing that has moved is taken where it stands now")
	# A figure standing by.
	var figure := Node3D.new()
	root.add_child(figure)
	var limb: MeshInstance3D = _box(figure, Vector3(0, 1.0, 2.0))
	# (What it carries that takes no light, a lantern's flame, keeps its own material.)
	var flame: MeshInstance3D = _box(figure, Vector3(0.3, 1.0, 2.0))
	(flame.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	occlusion.lend_figure(figure)
	_check(occlusion.figure_lent(figure) and limb.material_override is ShaderMaterial and flame.material_override is StandardMaterial3D and flame.get_child_count() == 0, "one standing by wears it too, but for what takes no light")
	occlusion.return_figure(figure)
	_check(not occlusion.figure_lent(figure) and limb.material_override is StandardMaterial3D and limb.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "and is as before once put back")
	# One the show is about never gives way: held again with it in the cast, asked or not.
	occlusion.lend_figure(figure)
	occlusion.hold_show(Transform3D.IDENTITY, Rect2(-1.0, -0.5, 2.0, 1.0), 0.3, 2.2, [figure])
	_check(not occlusion.figure_lent(figure) and limb.material_override is StandardMaterial3D, "one the show is about is put back")
	occlusion.lend_figure(figure)
	_check(not occlusion.figure_lent(figure) and limb.material_override is StandardMaterial3D, "and is not lent while it is held")
	occlusion.hold_show(Transform3D.IDENTITY, Rect2(-1.0, -0.5, 2.0, 1.0), 0.3, 2.2)
	occlusion.lend_figure(figure)
	_check(occlusion.figure_lent(figure), "a show that names nobody lends it as anyone")
	# The show over: everything as it was.
	occlusion.clear_show()
	var restored: bool = not occlusion.lending() and holder.get_child_count() == children and figure.get_child_count() == 2 and not occlusion.figure_lent(figure)
	for node: MeshInstance3D in [before, beyond, limb, aside, pot, pane]:
		restored = restored and node.material_override is StandardMaterial3D and node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and node.get_child_count() == 0
	_check(restored and before.material_override == worn and unlit.material_override is StandardMaterial3D and unlit.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and crown.material_override == stirring and crown.get_child_count() == 0 and grove.get_child_count() == 1, "the show over: every surface in what it wore, its own shadow back, the twins gone")
	root.free()


## One real duel: the old camera, F9 to the lens and back, what gives way, the training show.
func _duel(tree: SceneTree) -> void:
	BattlePace.manual_turns = true
	BattlePace.opening = BattlePace.Opening.OFF
	var lab := BattleLabFight.new(tree)
	await lab.make_session()
	var ui: BattlePresentationController = lab.session.get_node("BattlePresentationLayer/BattleSurface")
	var spec: Dictionary = {"player": {"family": "", "level": 45}, "foes": [{"npc": BANDIT, "level": 30, "count": 1}], "seed": 4, "place": "latemoon.bamboo"}
	var ready: bool = await lab.setup(spec)
	_check(ready, "the duel is set up: " + lab.error)
	if not ready:
		await lab.close()
		return
	var view := lab.map.get_node_or_null("MapView") as WorldVoxelView
	for frame: int in 900:
		if view != null and view._built:
			break
		await tree.process_frame
		view = lab.map.get_node_or_null("MapView") as WorldVoxelView
	_check(view != null and view._built, "the map's voxel world is built")
	if view == null or not view._built:
		await lab.close()
		return
	await _training(tree, lab, view)
	var old: Dictionary = BattleArena.data()["camera"]
	_check(lab.start_live(), "the duel opens: " + lab.error)
	await _until_waiting(tree, ui)
	var opening: BattleStageOpening = ui.opening
	var old_pitch: float = _pitch(opening)
	var old_size: float = float(opening.frame()[2]) * view.base_size()
	_check(opening.lens_case().is_empty() and (is_equal_approx(old_pitch, float(old["pitch_degrees"])) or is_equal_approx(old_pitch, float(old["small_pitch_degrees"]))) and not view.occlusion.lending(), "the old panels: the old camera (%.1f°), nothing lent" % old_pitch)
	# F9: the lens with the picture interface.
	var f9 := InputEventKey.new()
	f9.keycode = BattleFace.KEY
	f9.pressed = true
	ui._unhandled_input(f9)
	await tree.process_frame
	var lens: Dictionary = BattleLens.data()
	_check(BattleFace.picture() and opening.lens_case() == BattleLens.OPEN and is_equal_approx(_pitch(opening), BattleLens.pitch(BattleLens.OPEN, false)), "F9: the lens in its place — open ground, %.1f°" % _pitch(opening))
	var size: float = float(opening.frame()[2]) * view.base_size()
	_check(size >= float(lens["size"]) - 0.001 and size < old_size, "nearer: %.2f units down the screen for %.2f" % [size, old_size])
	_check(view.occlusion.lending(), "and what stands before the fighters may borrow the see-through")
	_check(view.staged and not view.stage_quiet and view.fight_has_stage(), "a fight's stage takes the street")
	_heights(view, lab, opening)
	# Scenery of our own round the ring: before the fighters, behind them, aside, lying low.
	var stage: Transform3D = opening.arena.global_transform
	var holder := Node3D.new()
	view.geometry.add_child(holder)
	var before: MeshInstance3D = _box(holder, stage * Vector3(0, 1.0, 3.0))
	var behind: MeshInstance3D = _box(holder, stage * Vector3(0, 1.0, -7.0))
	var aside: MeshInstance3D = _box(holder, stage * Vector3(14.0, 1.0, 3.0))
	var low: MeshInstance3D = _box(holder, stage * Vector3(0, 0.1, 3.0), Vector3(0.6, 0.1, 0.6))
	var worn: Material = before.material_override
	view.occlusion.give_back()
	view.occlusion.stir(view.geometry)
	opening._hold_clear()
	var lent := before.material_override as ShaderMaterial
	_check(lent != null and lent.shader == VoxelOcclusion.SHADER and before.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "a thing between the fighters and the eye gives way as dots")
	_check(behind.material_override is StandardMaterial3D and aside.material_override is StandardMaterial3D and low.material_override is StandardMaterial3D, "what stands behind them, aside or lies low does not")
	await tree.process_frame
	_check(lent != null and (lent.get_shader_parameter("toward_eye") as Vector3).is_equal_approx(view.camera.global_basis.z) and is_equal_approx(float(lent.get_shader_parameter("show_on")), 1.0), "its dots follow the camera and the show")
	# One standing by before them (a figure of our own among the view's).
	var bystander := Node3D.new()
	view.world.add_child(bystander)
	var body: MeshInstance3D = _box(bystander, Vector3(0, 0.9, 0))
	var id: StringName = &"lens.bystander"
	view._update_occlusion()
	var others: int = view.occlusion.subjects.size()
	view.actors[id] = bystander
	# Behind the fighters it is as anyone on screen: a subject, nothing lent.
	bystander.position = stage * Vector3(0.5, 0.02, -2.0)
	view._update_occlusion()
	_check(view._stand_aside().is_empty() and not view.occlusion.figure_lent(bystander) and _subject_at(view, body) and view.occlusion.subjects.size() == others + 1, "one standing behind the fighters is as anyone: a subject, in its own colours")
	bystander.position = stage * Vector3(0.4, 0.02, 2.5)
	var stood: Dictionary[Node3D, bool] = view._stand_aside()
	_check(stood.has(bystander) and view.occlusion.figure_lent(bystander) and body.material_override is ShaderMaterial, "one standing by before the fighters gives way too")
	var fighters_aside: bool = false
	for fighter: StringName in opening.spots():
		fighters_aside = fighters_aside or stood.has(view.actors[fighter])
	_check(not fighters_aside and stood.size() == 1, "the fighters themselves never")
	view._update_occlusion()
	_check(not _subject_at(view, body) and view.occlusion.subjects.size() == others, "and opens nothing over itself meanwhile: the subjects are those there were")
	bystander.position = stage * Vector3(0.4, 0.02, -8.0)
	_check(view._stand_aside().is_empty() and not view.occlusion.figure_lent(bystander) and body.material_override is StandardMaterial3D, "walked clear: as before")
	view.actors.erase(id)
	bystander.free()
	# The blows told: nearer and lower still.
	opening.focus(ui._show_band(), true, 0.0)
	_check(is_equal_approx(_pitch(opening), BattleLens.pitch(BattleLens.OPEN, true)) and float(opening.frame()[2]) * view.base_size() < size, "while the blows are told: %.1f°, nearer" % _pitch(opening))
	opening.focus(ui._stage_band(), false, 0.0)
	# F9 again: the old camera, everything put back.
	ui._unhandled_input(f9)
	await tree.process_frame
	_check(not BattleFace.picture() and opening.lens_case().is_empty() and is_equal_approx(_pitch(opening), old_pitch) and not view.occlusion.lending() and before.material_override == worn and before.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "F9 again: the old camera, the scenery whole")
	ui._unhandled_input(f9)
	await tree.process_frame
	_check(before.material_override is ShaderMaterial and is_equal_approx(_pitch(opening), BattleLens.pitch(BattleLens.OPEN, false)), "and once more: the lens")
	# The fight's end: everything as it was.
	opening.close(0.0)
	_check(not view.occlusion.lending() and view.occlusion.show.is_empty() and before.material_override == worn and before.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and holder.get_child_count() == 4 and before.get_child_count() == 0, "the fight over: nothing lent, the scenery in what it wore, its shadow its own")
	await _turned_in_opening(tree, lab, ui)
	await lab.close()


## 练功演出 (计划八.1) through the lens, before the fight: the player and the other figure.
func _training(tree: SceneTree, lab: BattleLabFight, view: WorldVoxelView) -> void:
	var player: StringName = lab.session.player_runtime().character_id
	var other: StringName = lab.foes[0].character_id
	for frame: int in 30:
		if view.actors.has(player) and view.actors.has(other):
			break
		await tree.process_frame
	_check(view.actors.has(player) and view.actors.has(other), "both figures stand on the map")
	var rest: float = view.zoom()
	var settled := func() -> bool: return view.stage_settled() and is_equal_approx(view.zoom(), rest) and view.occlusion.show.is_empty()
	var show := TrainingShow.new()
	tree.root.add_child(show)
	# The old panels: the old push-in, the camera where it is.
	_check(show.begin(view, player, other, {"form": TrainingShow.FORM_STRIKE, "weapon": ""}) and not show.lensed() and not view.staged and view.occlusion.show.is_empty(), "the old panels: the training show pushes in as ever")
	show.end()
	await _until(tree, settled)
	BattleFace.turn(true)
	_check(show.begin(view, player, other, {"form": TrainingShow.FORM_STRIKE, "weapon": ""}) and show.lensed() and view.staged, "the picture interface: through the fight's lens")
	_check(view.stage_quiet and not view.fight_has_stage(), "a quiet stage: nobody is fighting, the street's own life goes on")
	await _until(tree, func() -> bool: return view.stage_settled() and view.zoom() < rest)
	await tree.process_frame
	var pitch: float = rad_to_deg(atan(view.view_height() / WorldVoxelView.VIEW_RADIUS))
	_check(is_equal_approx(snappedf(pitch, 0.1), BattleLens.pitch(BattleLens.OPEN, false)) and view.zoom() * view.base_size() >= float(BattleLens.data()["size"]) - 0.001 and view.zoom() < rest, "low and near: %.1f°, %.2f units" % [pitch, view.zoom() * view.base_size()])
	_check(not view.occlusion.show.is_empty() and view.occlusion.lending(), "what stands before the two gives way")
	var whole: bool = view._stand_aside().is_empty()
	for id: StringName in [player, other]:
		whole = whole and not view.occlusion.figure_lent(view.actors[id]) and _subject_at(view, (view.actors[id] as Node3D).get_child(0) as Node3D, 1.2)
	_check(whole, "never the two themselves: whole, and subjects as ever")
	var band: Rect2 = TrainingShow.lens_band()
	var screen: Vector2 = view.get_viewport().get_visible_rect().size
	var inside: bool = true
	for id: StringName in [player, other]:
		var head: Vector2 = view.camera.unproject_position((view.actors[id] as Node3D).position + Vector3.UP * 1.8)
		var foot: Vector2 = view.camera.unproject_position((view.actors[id] as Node3D).position)
		inside = inside and head.y / screen.y >= band.position.y - 0.02 and foot.y / screen.y <= band.end.y + 0.02 and foot.x / screen.x > band.position.x and foot.x / screen.x < band.end.x
	_check(inside, "both inside the band the window leaves them")
	show.end()
	_check(not view.staged and not view.stage_quiet and not show.lensed(), "the show over: the camera given back")
	await _until(tree, settled)
	_check(view.occlusion.show.is_empty() and not view.occlusion.lending() and is_equal_approx(view.zoom(), rest) and is_equal_approx(view.view_height(), WorldVoxelView.VIEW_HEIGHT), "and then everything whole, the map's own view")
	# A fight that opens over the show (one gone berserk, a toll run out): the show's end gives
	# back only what is its own.
	_check(show.begin(view, player, other, {"form": TrainingShow.FORM_STRIKE, "weapon": ""}) and show.lensed(), "the show again")
	var ring := Transform3D(Basis.IDENTITY, (view.actors[player] as Node3D).position)
	view.stage(ring.origin + Vector3.UP, 12.0, 0.5, 0.0)
	view.occlusion.hold_show(ring, Rect2(-1.0, -0.5, 2.0, 1.0), 0.3, 2.2)
	var fights: Dictionary = view.occlusion.show
	var pushed: float = view.zoom()
	show.end()
	for frame: int in ceili(float(GrowthFx.training().get("zoom_seconds", 0.0)) * 60.0) + 12:
		await tree.process_frame
	_check(view.staged and view.fight_has_stage() and is_same(view.occlusion.show, fights) and is_equal_approx(view.zoom(), pushed) and is_equal_approx(view.view_height(), 12.0), "a fight opened over the show keeps its stage, its clearing and its zoom when the show ends")
	view.unstage(0.0)
	view.occlusion.clear_show()
	await _until(tree, settled)
	BattleFace.turn(false)
	show.free()


## Three on a side take the crowd's pitch; a narrow street the walled one; in a gorge what the
## cliffs grew on their tops are trees as any: kept, and standing over the ground beside the rock.
func _crowd_and_street(tree: SceneTree) -> void:
	BattleFace.turn(true)
	BattlePace.manual_turns = true
	BattlePace.opening = BattlePace.Opening.OFF
	var lab := BattleLabFight.new(tree)
	await lab.make_session()
	var ui: BattlePresentationController = lab.session.get_node("BattlePresentationLayer/BattleSurface")
	var from: int = int(BattleLens.data()["crowd_from"])
	var crowd: Dictionary = {"player": {"family": "", "level": 45}, "foes": [{"npc": BANDIT, "level": 30, "count": from}], "seed": 4, "place": "latemoon.bamboo"}
	var started: bool = await lab.setup(crowd) and lab.start_live()
	_check(started, "a fight against %d opens: %s" % [from, lab.error])
	if started:
		await _until_waiting(tree, ui)
		var opening: BattleStageOpening = ui.opening
		_check(opening.lens_case() == BattleLens.CROWD and is_equal_approx(_pitch(opening), BattleLens.pitch(BattleLens.CROWD, false)), "%d on a side: the crowd's pitch (%.1f°)" % [from, _pitch(opening)])
	var street: Dictionary = {"player": {"family": "", "level": 45}, "foes": [{"npc": BANDIT, "level": 30, "count": 1}], "seed": 4, "place": "snow.mstreet3"}
	started = await lab.setup(street) and lab.start_live()
	_check(started, "a duel in the narrow street opens: " + lab.error)
	if started:
		ui = lab.session.get_node("BattlePresentationLayer/BattleSurface")
		await _until_waiting(tree, ui)
		var opening: BattleStageOpening = ui.opening
		var view: WorldVoxelView = opening.view
		_check(opening.lens_case() == BattleLens.WALLED and is_equal_approx(_pitch(opening), BattleLens.pitch(BattleLens.WALLED, false)), "houses close on the camera's side: the walled pitch (%.1f°)" % _pitch(opening))
		# The same fighters on the same ground: what stands high there, and what does not count.
		var places: Array[Vector2] = []
		var middle := Vector2(opening._anchor.x, opening._anchor.z) * VoxelMapGeometry.UNIT
		for id: StringName in opening._local:
			places.append(BattleArena.on_map(middle, opening._yaw, opening._local[id]))
		_check(BattleLens.walled(view, lab.map, places, opening._yaw) and not BattleLens.walled(view, lab.map, places, opening._yaw + PI), "walled toward the camera, and not looked at from the other side of this street")
		var tall: Callable = BattleLens.heights(view, lab.map, middle, 600.0, places, false)
		var open_here: bool = true
		for place: Vector2 in places:
			open_here = open_here and is_zero_approx(float(tall.call(place)))
		_check(open_here, "the fighters' own ground is open")
	var gorge: Dictionary = {"player": {"family": "", "level": 45}, "foes": [{"npc": BANDIT, "level": 30, "count": 1}], "seed": 4, "place": "oldpine.gorge.waterfall"}
	started = await lab.setup(gorge) and lab.start_live()
	_check(started, "a duel in the gorge opens: " + lab.error)
	if started:
		ui = lab.session.get_node("BattlePresentationLayer/BattleSurface")
		await _until_waiting(tree, ui)
		var view: WorldVoxelView = ui.opening.view
		var cliffs: VoxelCliffs = view.geometry.cliffs
		var on_rock: int = 0
		var tallest: Node3D = null
		# (Of those rooted alone in their cell, the one whose leaves reach highest.)
		var rooted: Dictionary[Vector2i, int] = {}
		for root: Node3D in view.geometry.crowned:
			var cell: Vector2i = BattleLens._cell(Vector2(root.global_position.x, root.global_position.z) * VoxelMapGeometry.UNIT)
			rooted[cell] = int(rooted.get(cell, 0)) + 1
		for root: Node3D in view.geometry.crowned:
			if cliffs != null and root.get_parent() == cliffs.root and root.has_meta("species"):
				on_rock += 1
				var cell: Vector2i = BattleLens._cell(Vector2(root.global_position.x, root.global_position.z) * VoxelMapGeometry.UNIT)
				if rooted[cell] == 1 and VoxelCrown.drum(root).size.x > 0.0 and (tallest == null or VoxelCrown.drum(root).end.y > VoxelCrown.drum(tallest).end.y):
					tallest = root
		_check(on_rock > 0 and tallest != null, "what the cliffs grew is kept (%d trees), and holds up leaves" % on_rock)
		if tallest != null:
			# It stands on its rock: its stem from there up to where its leaves begin, and the
			# leaves hung over that — no column to its top.
			var drum: AABB = VoxelCrown.drum(tallest)
			var stood := Vector2(tallest.global_position.x, tallest.global_position.z) * VoxelMapGeometry.UNIT
			var nobody: Array[Vector2] = []
			var rock: float = float(cliffs.heights.get(BattleLens._cell(stood), 0.0))
			var ground: float = float(BattleLens.heights(view, lab.map, stood, 200.0, nobody, true).call(stood))
			var over: BattleLens.Canopy = BattleLens.crowns(view, stood, 64.0, BattleLens.toward(ui.opening._yaw), BattleLens.pitch(BattleLens.OPEN, false))
			_check(rock > 1.0 and is_equal_approx(rock, tallest.global_position.y) and drum.position.y > rock and is_equal_approx(ground, drum.position.y) and ground < drum.end.y - 1.0 and _gathered(over, drum), "the tallest stands on its rock (%.1f), its stem up to where its leaves begin (%.1f), and holds them over it (to %.1f): no column to its top" % [rock, ground, drum.end.y])
	await lab.close()


func _until_waiting(tree: SceneTree, ui: BattlePresentationController, most: int = 300) -> void:
	for frame: int in most:
		if ui.awaits_move():
			return
		await tree.process_frame


## Frames until `met` (at most `most`).
func _until(tree: SceneTree, met: Callable, most: int = 240) -> void:
	for frame: int in most:
		if met.call():
			return
		await tree.process_frame


## A house's roof is over those outside it only.
func _roofs() -> void:
	var open := func(_point: Vector2) -> float: return 0.0
	var rects: Array[Rect2] = [Rect2(0, 0, 100, 100), Rect2(200, 0, 100, 100)]
	var tops := PackedFloat32Array([4.6, 3.0])
	var inside := Vector2(50, 50)
	var nobody: Array[Vector2] = []
	var one: Array[Vector2] = [Vector2(60, 40)]
	var outside: Array[Vector2] = [Vector2(150, 50)]
	# (One memory of the houses over each cell for all who ask, as where a fight is set down.)
	var over: Dictionary[Vector2i, PackedInt32Array] = {}
	var high := func(standing: Array[Vector2], point: Vector2) -> float:
		return float(BattleLens._roofed(open, rects, tops, standing, over).call(point))
	_check(is_equal_approx(float(high.call(nobody, inside)), 4.6) and is_equal_approx(float(high.call(outside, inside)), 4.6), "a house stands as high as its roof for those outside it")
	_check(is_zero_approx(float(high.call(one, inside))) and is_equal_approx(float(high.call(one, Vector2(250, 50))), 3.0), "one who stands inside has its roof off, the next house's on")
	_check(is_equal_approx(float(high.call(nobody, inside)), 4.6) and is_zero_approx(float(high.call(nobody, Vector2(150, 50)))), "asked again by one outside it is whole again; between the houses the ground is open")
	# (What is remembered of a cell is the houses over it, not what the first to ask saw of them.)
	var fresh := Vector2(30, 30)
	_check(is_zero_approx(float(high.call(one, fresh))) and is_equal_approx(float(high.call(nobody, fresh)), 4.6), "a cell first asked for by one inside is roofed for the next who stands outside")


## What the lens reads of a map's own data, on a view that holds a layout and nothing else: for
## the place a fight is set down a house the fighters would stand in has its roof off, and a
## height is its cell's.
func _houses_and_cells() -> void:
	var view := WorldVoxelView.new()
	var kind: String = (BattleLens.data()["walled"]["kinds"] as Array)[0]
	view.layout = {
		"buildings": [{"rect": [0, 0, 320, 320], "height": 3.4}],
		"props": [{"kind": kind, "at": [808, 8], "size": [8, 8], "height": 3.0}],
	}
	var nobody: Array[Vector2] = []
	var weight: float = float(BattleLens.data()["foreground"]["weight"])
	# (A stage turned to yaw 0 is looked at from +y.)
	var price: Callable = BattleLens.cost(view, null, Vector2(150, 150), 200.0, 0.0, nobody)
	var inside: Array[Vector2] = [Vector2(150, 150), Vector2(182, 150)]
	var behind: Array[Vector2] = [Vector2(150, -40), Vector2(182, -40)]
	var before: Array[Vector2] = [Vector2(150, 360), Vector2(182, 360)]
	_check(is_zero_approx(float(price.call(inside))), "a house the fighters would stand in has its roof off for them (%.2f)" % float(price.call(inside)))
	_check(is_equal_approx(float(price.call(behind)), weight), "it stands whole before those set down behind it (%.2f)" % float(price.call(behind)))
	_check(is_zero_approx(float(price.call(before))) and is_zero_approx(float(price.call(inside))), "and not before those on the camera's side of it; asked again, the same")
	var tall: Callable = BattleLens.heights(view, null, Vector2(808, 8), 200.0, nobody, false)
	_check(is_equal_approx(float(tall.call(Vector2(801, 1))), 3.0) and is_equal_approx(float(tall.call(Vector2(808, 8))), 3.0) and is_zero_approx(float(tall.call(Vector2(817, 8)))), "a height is its cell's, looked at in the cell's middle")
	view.free()


## What the map knows to stand high round a real fight (latemoon.bamboo): a wood, furniture,
## one standing by, the trees set down by hand (their roots kept, their crowns as built, their
## own boxes no furniture), a house.
func _heights(view: WorldVoxelView, lab: BattleLabFight, opening: BattleStageOpening) -> void:
	var numbers: Dictionary = BattleLens.data()["heights"]
	var middle := Vector2(opening._anchor.x, opening._anchor.z) * VoxelMapGeometry.UNIT
	var places: Array[Vector2] = []
	for id: StringName in opening._local:
		places.append(BattleArena.on_map(middle, opening._yaw, opening._local[id]))
	var nobody: Array[Vector2] = []
	var all: Callable = BattleLens.heights(view, lab.map, middle, 4000.0, nobody, true)
	var walls: Callable = BattleLens.heights(view, lab.map, middle, 4000.0, nobody, false)
	var open_here: bool = true
	for place: Vector2 in places:
		open_here = open_here and is_zero_approx(float(all.call(place)))
	_check(open_here, "the fighters' own ground is open")
	# A wood's ground.
	var wooded: Array = view.geometry.flora.get("tree_kinds", ["forest", "boundary"])
	var wood := Vector2.INF
	for cell: Vector2i in view.geometry.terrain_cells:
		if view.geometry.terrain_cells[cell] in wooded and is_zero_approx(float(walls.call(Vector2(cell)))):
			wood = Vector2(cell)
			break
	_check(wood != Vector2.INF and is_equal_approx(float(all.call(wood)), float(numbers["trees"])) and is_equal_approx(float(all.call(wood + Vector2(5, -6))), float(numbers["trees"])), "a wood's ground stands as high as its trees, anywhere in the cell")
	# Furniture: a blocked box of the map's own. Outdoors the view lays ground under it, so no
	# cell tells of it — as none tells of this piece of ours, set where the ground is open.
	var furnishings: Node = lab.map.get_node_or_null("Furnishings")
	_check(furnishings != null and not view.geometry.indoor, "the map keeps its furniture, and is outdoors")
	if furnishings != null:
		var piece := Node2D.new()
		piece.set_meta("look", {"kind": "lens_test_table"})
		piece.set_meta("footprint", Vector2(32, 32))
		furnishings.add_child(piece)
		piece.global_position = places[0]
		_check(is_equal_approx(float(BattleLens.heights(view, lab.map, middle, 600.0, nobody, true).call(places[0])), float(numbers["thing"])) and is_zero_approx(float(BattleLens.heights(view, lab.map, middle, 600.0, nobody, false).call(places[0]))), "furniture stands in the way where a fight is set down, outdoors too; it is no wall")
		furnishings.remove_child(piece)
		piece.free()
		# A tree's own box is the ground kept clear round it, no furniture: what stands there is
		# the stem of the tree the view drew — here none.
		var trunk := Node2D.new()
		trunk.set_meta("look", {"kind": VoxelMapGeometry.CROWNED_KINDS[0]})
		trunk.set_meta("footprint", Vector2(32, 32))
		furnishings.add_child(trunk)
		trunk.global_position = places[0]
		_check(is_zero_approx(float(BattleLens.heights(view, lab.map, middle, 600.0, nobody, true).call(places[0]))), "a tree's own box where the view drew no tree stands before nobody")
		# Indoors the cells under a blocked box stay blocked: still no furniture under a tree's.
		var under: Vector2i = BattleLens._cell(places[0])
		var was: String = view.geometry.terrain_cells.get(under, "")
		view.geometry.terrain_cells[under] = BattleLens.BLOCKED_KIND
		_check(is_zero_approx(float(BattleLens.heights(view, lab.map, middle, 600.0, nobody, true).call(places[0]))), "nor where the cells under it stay blocked")
		furnishings.remove_child(trunk)
		trunk.free()
		_check(is_equal_approx(float(BattleLens.heights(view, lab.map, middle, 600.0, nobody, true).call(places[0])), float(numbers["thing"])), "(a blocked cell under no tree is furniture)")
		if was.is_empty():
			view.geometry.terrain_cells.erase(under)
		else:
			view.geometry.terrain_cells[under] = was
	# One standing by, a house: put where the fighters' ground is open.
	var by: Array[Vector2] = [places[0]]
	_check(is_equal_approx(float(BattleLens.heights(view, lab.map, middle, 600.0, nobody, true, by).call(places[0] + Vector2(3, 3))), float(numbers["person"])) and is_zero_approx(float(BattleLens.heights(view, lab.map, middle, 600.0, nobody, false, by).call(places[0]))), "one standing by counts where a fight is set down, not for the walls")
	# The trees the map sets down by hand: the view keeps the root of each it drew, where the
	# tree stands. Of those, the one whose leaves begin highest: where it is rooted stands its
	# stem, as high as that (here clumps of bamboo: their canes, up to where the sprays begin) —
	# never as high as its top — it is no wall, and the lens gathers its leaves as built.
	var set_down: Array[Vector2] = []
	for prop: Dictionary in view.layout.get("props", []):
		if prop.get("kind", "") in VoxelMapGeometry.CROWNED_KINDS and prop.has("at") and not prop.has("stages"):
			set_down.append(Vector2(prop["at"][0], prop["at"][1]))
	if furnishings != null:
		for node: Node in furnishings.get_children():
			if node is Node2D and node.has_meta("look") and (node.get_meta("look") as Dictionary).get("kind", "") in VoxelMapGeometry.CROWNED_KINDS:
				var drawn: Dictionary = VoxelMapGeometry.furnishing(node as Node2D)
				set_down.append(Vector2(drawn["at"][0], drawn["at"][1]))
	var kept: int = 0
	var leafy: int = 0
	var highest: Node3D = null
	for at: Vector2 in set_down:
		for root: Node3D in view.geometry.crowned:
			if (Vector2(root.global_position.x, root.global_position.z) * VoxelMapGeometry.UNIT).distance_to(at) < 1.0:
				kept += 1
				var drum: AABB = VoxelCrown.drum(root)
				if drum.size.x > 0.0:
					leafy += 1
					if highest == null or drum.position.y > VoxelCrown.drum(highest).position.y:
						highest = root
				break
	_check(not set_down.is_empty() and kept == set_down.size(), "the view keeps the root of every tree the map sets down by hand (%d of %d)" % [kept, set_down.size()])
	_check(leafy > 0 and highest != null, "and they hold up leaves (%d of them)" % leafy)
	if highest != null:
		var drum: AABB = VoxelCrown.drum(highest)
		var stood := Vector2(highest.global_position.x, highest.global_position.z) * VoxelMapGeometry.UNIT
		var stem: float = float(all.call(stood))
		_check(drum.position.y > 1.0 and drum.end.y > BattleLens.FIGURE and is_equal_approx(stem, drum.position.y) and is_zero_approx(float(walls.call(stood))), "what stands where a tree is rooted is its stem, as high as where its leaves begin (%.1f; the leaves from %.1f to %.1f), and no wall" % [stem, drum.position.y, drum.end.y])
		var over: BattleLens.Canopy = BattleLens.crowns(view, stood, 64.0, BattleLens.toward(opening._yaw), BattleLens.pitch(BattleLens.OPEN, false))
		_check(_gathered(over, drum), "the lens gathers its leaves as they were built (%d crowns over that ground)" % over.discs.size())
	# A house over them: whole for those outside it, its roof off for those standing in it.
	var had: bool = view.layout.has("buildings")
	var houses: Array = view.layout.get("buildings", [])
	var with_house: Array = houses.duplicate()
	with_house.append({"rect": [middle.x - 120.0, middle.y - 120.0, middle.x + 120.0, middle.y + 120.0], "height": 3.4})
	view.layout["buildings"] = with_house
	_check(is_equal_approx(float(BattleLens.heights(view, lab.map, middle, 600.0, nobody, false).call(places[0])), 3.4 + float(numbers["roof"])) and is_zero_approx(float(BattleLens.heights(view, lab.map, middle, 600.0, places, false).call(places[0]))), "a house stands as high as its roof, but for those inside it")
	if had:
		view.layout["buildings"] = houses
	else:
		view.layout.erase("buildings")


## The trees the view drew one by one, on a geometry made by hand. Their leaves as the lens
## gathers them for a piece of ground (crowns()): each shown tree's drum, `fill` of it across,
## from where its leaves begin to their top — not one that is not shown or is gone, that stands
## beside that ground or behind it, so far before it that the eye looks over it, or past the
## eye; one too far off is not even measured. Their stems as the ground's heights: each in the
## cell it is rooted in, as high as where its leaves begin (as `trunk` for one that holds none
## up, by its size and from where it is rooted), the higher of two in one cell, a great tree's
## bole as wide as it was built; the box the map keeps clear round a tree is no height, and a
## stem no wall. And what a fight pays for where it is set down.
func _crowns(tree: SceneTree) -> void:
	var numbers: Dictionary = BattleLens.data()["heights"]
	var fill: float = float(numbers["crown"]["fill"])
	var trunk: float = float(numbers["trunk"])
	var pitch: float = BattleLens.pitch(BattleLens.OPEN, false)
	var rise: float = tan(deg_to_rad(pitch))
	var unit: float = VoxelMapGeometry.UNIT
	var view := WorldVoxelView.new()
	var geometry := VoxelMapGeometry.new()
	tree.root.add_child(geometry)
	view.geometry = geometry
	# (A stage turned to yaw 0 is looked at from +y.)
	var way: Vector2 = BattleLens.toward(0.0)
	var nobody: Array[Vector2] = []
	# A tree at (200, 200): its bole, what lies fallen round it, and leaves from 1.0 west of
	# the root to 1.5 east, 1.0 north to 1.0 south, 3.0 to 4.5 up.
	var grown: Node3D = _grow(geometry, Vector2(200, 200), 4.0, AABB(Vector3(-1.0, 3.0, -1.0), Vector3(2.5, 1.5, 2.0)))
	_box(grown, grown.global_position + Vector3(0, 0.1, 0), Vector3(6.0, 0.2, 6.0))
	var centre := Vector2(200.0 + 0.25 * unit, 200.0)
	var wide: float = (2.5 + 2.0) / 4.0 * fill * unit
	_check(fill > 0.5 and fill <= 1.0 and trunk > BattleLens.FIGURE, "(the lens's numbers: `fill` of a crown's box counts; a leafless stem stands over a figure)")
	_check(BattleLens.crowns(view, centre, 200.0, way, pitch).discs.is_empty(), "(a root the geometry does not keep is no tree)")
	geometry.crowned.append(grown)
	var over: BattleLens.Canopy = BattleLens.crowns(view, centre, 200.0, way, pitch)
	_check(over.discs.size() == 1 and over.discs[0].is_equal_approx(Vector3(centre.x, centre.y, wide)) and over.spans[0].is_equal_approx(Vector2(3.0, 4.5)) and is_equal_approx(over.far, WorldVoxelView.VIEW_RADIUS), "a tree's leaves are gathered as a drum: over their middle, `fill` of their box across, from their underside to their top, for an eye as far off as the view's (%s %s)" % [over.discs, over.spans])
	grown.visible = false
	_check(BattleLens.crowns(view, centre, 200.0, way, pitch).discs.is_empty(), "one not shown (the story has not set it out) hangs over nobody")
	grown.visible = true
	# Where the ground asked about lies: 64 px round `near`.
	var reach: float = 64.0
	var met := func(near: Vector2) -> int: return BattleLens.crowns(view, near, reach, way, pitch).discs.size()
	_check(met.call(centre + Vector2(reach + wide - 1.0, 0)) == 1 and met.call(centre + Vector2(reach + wide + 1.0, 0)) == 0 and met.call(centre - Vector2(reach + wide + 1.0, 0)) == 0, "one beside that ground is left out")
	_check(met.call(centre + Vector2(0, reach + wide - 1.0)) == 1 and met.call(centre + Vector2(0, reach + wide + 1.0)) == 0, "and one behind it")
	# The same along the map's diagonal, where the game's eye always stands.
	var slant: Vector2 = BattleLens.toward(PI / 4.0)
	var across := Vector2(-slant.y, slant.x)
	var met_slant := func(near: Vector2) -> int: return BattleLens.crowns(view, near, reach, slant, pitch).discs.size()
	_check(met_slant.call(centre + across * (reach + wide - 1.0)) == 1 and met_slant.call(centre + across * (reach + wide + 1.0)) == 0 and met_slant.call(centre - across * (reach + wide + 1.0)) == 0 and met_slant.call(centre + slant * (reach + wide - 1.0)) == 1 and met_slant.call(centre + slant * (reach + wide + 1.0)) == 0, "the same looked at along the map's diagonal: beside on either hand, behind")
	var looked_over: float = 4.5 / rise * unit + wide + reach
	_check(looked_over < WorldVoxelView.VIEW_RADIUS * unit and met.call(centre - Vector2(0, looked_over - 1.0)) == 1 and met.call(centre - Vector2(0, looked_over + 1.0)) == 0, "and one so far before it that every sight line has risen over its top")
	# A tower of leaves to 20 up: no sight line rises over it before the eye, 30 units off.
	var tower: Node3D = _grow(geometry, Vector2(200, 3000), 3.0, AABB(Vector3(-1.0, 3.0, -1.0), Vector3(2.0, 17.0, 2.0)))
	geometry.crowned.append(tower)
	var past: float = WorldVoxelView.VIEW_RADIUS * unit + 1.0 * fill * unit + reach
	_check(20.0 / rise > WorldVoxelView.VIEW_RADIUS and met.call(Vector2(200, 3000.0 - past + 1.0)) == 1 and met.call(Vector2(200, 3000.0 - past - 1.0)) == 0, "and one past the eye")
	_check(grown.has_meta(VoxelCrown.KEPT) and tower.has_meta(VoxelCrown.KEPT), "(each measured once, and kept on its root)")
	# One standing too far off to reach that ground is not measured at all; one that is gone is
	# passed over.
	var off := _grow(geometry, centre + Vector2(reach + BattleLens.CROWN_REACH + 64.0, 0), 3.0, AABB(Vector3(-1.0, 3.0, -1.0), Vector3(2.0, 2.0, 2.0)))
	geometry.crowned.append(off)
	_check(met.call(centre) == 1 and not off.has_meta(VoxelCrown.KEPT), "a tree too far off to hang over that ground is not measured")
	off.free()
	_check(met.call(centre) == 1, "one that is gone is passed over")
	# One that holds up no leaves: no drum.
	var bare: Node3D = _grow(geometry, Vector2(408, 200), 4.0)
	geometry.crowned.append(bare)
	_check(met.call(Vector2(408, 200)) == 0 and is_zero_approx(VoxelCrown.drum(bare).size.x), "a tree that holds up no leaves hangs over nobody")
	# Their stems, each in the cell it is rooted in, whatever box the map keeps clear round the
	# tree: as high as where its leaves begin; what it holds up is no height of the ground.
	view.layout = {"props": [
		{"kind": "tree", "at": [200, 200], "size": [48, 48]},
		{"kind": "tree", "at": [408, 200], "size": [32, 32]},
		{"kind": "tree", "at": [600, 200], "size": [32, 32]},
	]}
	var all: Callable = BattleLens.heights(view, null, centre, 600.0, nobody, true)
	_check(is_equal_approx(float(all.call(Vector2(200, 200))), 3.0) and is_equal_approx(float(all.call(Vector2(193, 207))), 3.0) and is_zero_approx(float(all.call(Vector2(216, 200)))) and is_zero_approx(float(all.call(Vector2(184, 216)))) and is_zero_approx(float(all.call(centre + Vector2(wide - 4.0, 0)))), "a tree's stem stands in the cell it is rooted in, as high as where its leaves begin: not over the box the map keeps clear round it, nor under all it holds up")
	_check(is_equal_approx(float(all.call(Vector2(408, 200))), trunk) and is_zero_approx(float(all.call(Vector2(392, 200)))), "one that holds up no leaves is all stem (`trunk`)")
	_check(is_zero_approx(float(all.call(Vector2(600, 200)))), "a box where the view drew no tree stands before nobody")
	var walls: Callable = BattleLens.heights(view, null, centre, 600.0, nobody, false)
	_check(is_zero_approx(float(walls.call(Vector2(200, 200)))) and is_zero_approx(float(walls.call(Vector2(408, 200)))), "a stem is no wall: the walled case does not count it")
	grown.visible = false
	_check(is_zero_approx(float(BattleLens.heights(view, null, centre, 600.0, nobody, true).call(Vector2(200, 200)))), "nor does the stem of one not shown stand")
	grown.visible = true
	# A leafless tree half the size; one rooted two units up; two in one cell, the leafless one
	# kept first, the other's leaves from 2.0; one whose leaves begin at 1.0, somebody standing
	# by in its cell; a great tree whose builder said its bole is two units wide (its leaves
	# from 6.0).
	var small: Node3D = _grow(geometry, Vector2(808, 200), 4.0)
	small.scale = Vector3.ONE * 0.5
	var perched: Node3D = _grow(geometry, Vector2(1000, 200), 4.0)
	perched.global_position.y = 2.0
	var twin: Node3D = _grow(geometry, Vector2(1400, 200), 4.0)
	var lower: Node3D = _grow(geometry, Vector2(1404, 204), 4.0, AABB(Vector3(-1.0, 2.0, -1.0), Vector3(2.0, 2.0, 2.0)))
	var great: Node3D = _grow(geometry, Vector2(1208, 200), 9.0, AABB(Vector3(-4.0, 6.0, -4.0), Vector3(8.0, 3.0, 8.0)))
	VoxelCrown.bole(great, 1.0)
	var low: Node3D = _grow(geometry, Vector2(1600, 200), 4.0, AABB(Vector3(-1.0, 1.0, -1.0), Vector3(2.0, 2.0, 2.0)))
	geometry.crowned.append_array([small, perched, twin, lower, great, low] as Array[Node3D])
	var more: Callable = BattleLens.heights(view, null, Vector2(1100, 200), 600.0, nobody, true)
	_check(trunk > 2.0 and is_equal_approx(float(more.call(Vector2(808, 200))), trunk * 0.5) and is_equal_approx(float(more.call(Vector2(1000, 200))), 2.0 + trunk), "a leafless tree half the size is half as high; one rooted on a height stands from there")
	_check(is_equal_approx(float(more.call(Vector2(1400, 200))), trunk), "of two rooted in one cell, the higher stem")
	var person: float = float(numbers["person"])
	var by: Array[Vector2] = [Vector2(1602, 202)]
	_check(person > 1.0 and is_equal_approx(float(more.call(Vector2(1600, 200))), 1.0) and is_equal_approx(float(BattleLens.heights(view, null, Vector2(1100, 200), 600.0, nobody, true, by).call(Vector2(1600, 200))), person), "and the higher of a stem and what else stands in its cell")
	_check(is_equal_approx(float(more.call(Vector2(1208, 200))), 6.0) and is_equal_approx(float(more.call(Vector2(1176, 200))), 6.0) and is_equal_approx(float(more.call(Vector2(1224, 216))), 6.0) and is_zero_approx(float(more.call(Vector2(1240, 200)))) and is_zero_approx(float(more.call(Vector2(1160, 200)))), "a great tree's bole is as wide as it was built, up to where its leaves begin")
	# What a fight pays: the cover at the open pitch — the ground within the foreground's
	# reach, a figure's width, the leaves as far as the eye — times the weight.
	var look: Dictionary = BattleLens.data()["foreground"]
	var weight: float = float(look["weight"])
	var price: Callable = BattleLens.cost(view, null, centre, 400.0, 0.0, nobody)
	var before: Array[Vector2] = [centre + Vector2(0, 96)]
	var below: Array[Vector2] = [Vector2(232, 200)]
	var by_stem: Array[Vector2] = [Vector2(200, 136)]
	var behind: Array[Vector2] = [centre + Vector2(0, -320)]
	_check(is_zero_approx(float(price.call(before))), "a fight set down on the camera's side of a tree pays nothing (%.2f)" % float(price.call(before)))
	_check(is_zero_approx(float(price.call(below))), "nor one under its leaves, beside the stem: the eye looks under them (%.2f)" % float(price.call(below)))
	_check(is_equal_approx(float(price.call(by_stem)), weight / 3.0), "close behind the stem it stands before a third of a figure's width (%.2f)" % float(price.call(by_stem)))
	var open := func(_point: Vector2) -> float: return 0.0
	var paid: float = float(price.call(behind))
	_check(float(look["reach"]) < 10.0 and is_equal_approx(paid, BattleLens.covered(open, behind, way, pitch, float(look["reach"]), BattleLens.shoulder(), over) * weight) and paid > weight * 0.5 and paid < weight * 0.8, "ten units behind it the leaves stand before all but the head, past the ground's reach (%.2f of %.0f)" % [paid, weight])
	# (The middle asked about 300 px beside the tree: the same fight, tried that far from it.)
	var aside: Callable = BattleLens.cost(view, null, centre + Vector2(300, 0), 400.0, 0.0, nobody)
	_check(is_equal_approx(float(aside.call(behind)), paid), "the leaves are gathered for every place a fight may be tried, not its first middle alone (%.2f)" % float(aside.call(behind)))
	# The middles a fight is tried on fill a square, and the game's eye stands on its diagonal:
	# a fighter at the corner (200 px along each axis from the middle asked about, so 283
	# across the way to the eye), eight units behind the tree: all of him behind its leaves.
	var corner: Array[Vector2] = [centre - slant * 256.0]
	var from: Vector2 = corner[0] - across * 200.0 * sqrt(2.0)
	var ground: Callable = BattleLens.heights(view, null, from, 1000.0, nobody, true)
	var exact: BattleLens.Canopy = BattleLens.crowns(view, corner[0], 16.0, slant, pitch)
	var at_corner: float = float(BattleLens.cost(view, null, from, 200.0, PI / 4.0, nobody).call(corner))
	_check(is_equal_approx(absf((corner[0] - from).x), 200.0) and is_equal_approx(absf((corner[0] - from).y), 200.0) and exact.discs.size() == 1 and is_equal_approx(at_corner, BattleLens.covered(ground, corner, slant, pitch, float(look["reach"]), BattleLens.shoulder(), exact) * weight) and at_corner > BattleLens.covered(ground, corner, slant, pitch, float(look["reach"]), BattleLens.shoulder()) * weight + weight * 0.5, "the leaves are gathered for a middle tried at the corner of the search too (%.2f of %.0f)" % [at_corner, weight])
	grown.visible = false
	_check(is_zero_approx(float(BattleLens.cost(view, null, centre, 400.0, 0.0, nobody).call(behind))), "and nothing where the tree is not shown")
	geometry.free()
	view.free()


## The development key in the middle of an opening: the opening ends as it began, and then the
## camera is the interface's that is on.
func _turned_in_opening(tree: SceneTree, lab: BattleLabFight, ui: BattlePresentationController) -> void:
	BattleFace.turn(false)
	BattlePace.opening = BattlePace.Opening.FULL
	var spec: Dictionary = {"player": {"family": "", "level": 45}, "foes": [{"npc": BANDIT, "level": 30, "count": 1}], "seed": 4, "place": "latemoon.bamboo"}
	var set_up: bool = await lab.setup(spec)
	# (Suites run with the feel off, and an opening takes no time then.)
	TestFeel.use()
	BattleStageOpening.fights_opened = 0
	var started: bool = set_up and lab.start_live()
	_check(started, "a duel with its opening opens: " + lab.error)
	if started:
		ui = lab.session.get_node("BattlePresentationLayer/BattleSurface")
		var opening: BattleStageOpening = ui.opening
		await _until(tree, func() -> bool: return opening.running(), 120)
		_check(opening.running() and opening.lens_case().is_empty(), "the opening runs under the old panels")
		var f9 := InputEventKey.new()
		f9.keycode = BattleFace.KEY
		f9.pressed = true
		ui._unhandled_input(f9)
		_check(BattleFace.picture() and opening.running() and ui._face_turned_in_opening, "F9 in the middle of it: the picture interface, the opening going on, the camera owed")
		await _until_waiting(tree, ui, 1200)
		_check(ui.awaits_move() and not opening.running() and not ui._face_turned_in_opening and opening.lens_case() == BattleLens.OPEN and is_equal_approx(_pitch(opening), BattleLens.pitch(BattleLens.OPEN, false)), "the opening over: the lens (%.1f°)" % _pitch(opening))
		# The camera follows at the opening's end itself, whether or not a line is told after it
		# (which moves the camera too): the same end with nothing after it.
		BattleFace.turn(false)
		opening.focus(ui._stage_band(), false, 0.0)
		var old_pitch: float = _pitch(opening)
		BattleFace.turn(true)
		ui._face_turned_in_opening = true
		ui._opening_finished()
		_check(not is_equal_approx(old_pitch, BattleLens.pitch(BattleLens.OPEN, false)) and is_equal_approx(_pitch(opening), BattleLens.pitch(BattleLens.OPEN, false)) and not ui._face_turned_in_opening, "the opening's end frames the camera for the interface that is on (%.1f° to %.1f°)" % [old_pitch, _pitch(opening)])
		opening.close(0.0)
	TestFeel.restore()
	BattleFace.turn(false)
	BattlePace.opening = BattlePace.Opening.OFF


## Whether the view's subjects hold the one it would make of a figure whose model is `model`
## (WorldVoxelView._update_occlusion(): half a unit up its model).
static func _subject_at(view: WorldVoxelView, model: Node3D, within: float = 0.05) -> bool:
	var centre: Vector3 = model.to_global(Vector3.UP * 0.5)
	for subject: Vector4 in view.occlusion.subjects:
		if Vector3(subject.x, subject.y, subject.z).distance_to(centre) < within:
			return true
	return false


static func _pitch(opening: BattleStageOpening) -> float:
	return snappedf(rad_to_deg(atan(float(opening.frame()[1]) / WorldVoxelView.VIEW_RADIUS)), 0.1)


## A box of scenery under `parent` at `at` (the world), in a colour no map uses.
static func _box(parent: Node3D, at: Vector3, size: Vector3 = Vector3(0.6, 0.6, 0.6)) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = ODD
	# (As the shapes make a plain surface: VoxelShapes.material().)
	material.roughness = VoxelOcclusion.PLAIN_ROUGHNESS
	node.material_override = material
	parent.add_child(node)
	node.global_position = at
	return node


## A tree under `geometry` at `at` (2D px): its bole `tall` high and, where `leaves` (in its
## own frame) has a volume, leaves filling that — marked as its builder would mark them.
static func _grow(geometry: Node3D, at: Vector2, tall: float, leaves: AABB = AABB()) -> Node3D:
	var root := Node3D.new()
	geometry.add_child(root)
	root.global_position = VoxelMapGeometry.point(at)
	_box(root, root.global_position + Vector3(0, tall / 2.0, 0), Vector3(0.4, tall, 0.4))
	if leaves.has_volume():
		VoxelCrown.leaves(_box(root, root.global_position + leaves.get_center(), leaves.size))
	return root


## One crown hung over the ground: its middle at `at` (2D px), `radius` px round it, its leaves
## from `low` to `high` (units), for an eye `far` units off.
static func _canopy(at: Vector2, radius: float, low: float, high: float, far: float = 30.0) -> BattleLens.Canopy:
	var over := BattleLens.Canopy.new()
	over.far = far
	_more(over, at, radius, low, high)
	return over


static func _more(over: BattleLens.Canopy, at: Vector2, radius: float, low: float, high: float) -> void:
	over.discs.append(Vector3(at.x, at.y, radius))
	over.spans.append(Vector2(low, high))


## Whether `over` holds `drum` (VoxelCrown.drum()) as the lens gathers one: over its middle,
## `crown.fill` of it across, from its underside to its top.
static func _gathered(over: BattleLens.Canopy, drum: AABB) -> bool:
	var fill: float = float(BattleLens.data()["heights"]["crown"]["fill"])
	var middle: Vector3 = drum.get_center()
	var disc := Vector3(middle.x, middle.z, drum.size.x / 2.0 * fill) * VoxelMapGeometry.UNIT
	for index: int in over.discs.size():
		if over.discs[index].is_equal_approx(disc) and over.spans[index].is_equal_approx(Vector2(drum.position.y, drum.end.y)):
			return true
	return false


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append(label)
