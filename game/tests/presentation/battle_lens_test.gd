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
## outdoors, a wood, one standing by, a house but for those inside it); a tree's crown as the
## view built it — the root of every tree set down by hand or grown by a cliff kept, its crown
## measured from its parts, over a wall as over open ground, none for one not shown; only a
## plain surface is lent, with its own finish and glow; the key that turns the interface in the
## middle of an opening. Presentation only: nothing here changes a rule.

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
		var measure: Dictionary = BattleLens.data()["heights"]["crown"]
		var on_rock: int = 0
		var tallest := Vector4.ZERO
		for root: Node3D in view.geometry.crowned:
			if cliffs != null and root.get_parent() == cliffs.root and root.has_meta("species"):
				on_rock += 1
				var crown: Vector4 = BattleLens._crown(root, float(measure["low"]), float(measure["fill"]))
				if crown.w > tallest.w:
					tallest = crown
		var nobody: Array[Vector2] = []
		var over: Callable = BattleLens.heights(view, lab.map, Vector2(tallest.x, tallest.y), 200.0, nobody, true)
		_check(on_rock > 0 and tallest.w > 1.0 and float(over.call(Vector2(tallest.x, tallest.y))) >= tallest.w - 0.001, "what the cliffs grew is kept (%d trees), the tallest standing over its ground as high as built (%s)" % [on_rock, tallest])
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
		# A tree's own box is its trunk: no furniture (here one the view drew no crown for).
		var trunk := Node2D.new()
		trunk.set_meta("look", {"kind": VoxelMapGeometry.CROWNED_KINDS[0]})
		trunk.set_meta("footprint", Vector2(32, 32))
		furnishings.add_child(trunk)
		trunk.global_position = places[0]
		_check(is_zero_approx(float(BattleLens.heights(view, lab.map, middle, 600.0, nobody, true).call(places[0]))), "a tree's own box is its trunk, which hides nobody")
		furnishings.remove_child(trunk)
		trunk.free()
	# One standing by, a house: put where the fighters' ground is open.
	var by: Array[Vector2] = [places[0]]
	_check(is_equal_approx(float(BattleLens.heights(view, lab.map, middle, 600.0, nobody, true, by).call(places[0] + Vector2(3, 3))), float(numbers["person"])) and is_zero_approx(float(BattleLens.heights(view, lab.map, middle, 600.0, nobody, false, by).call(places[0]))), "one standing by counts where a fight is set down, not for the walls")
	# The trees the map sets down by hand: the view keeps the root of each it drew, where the
	# tree stands, and the highest crown among them stands over its ground as high as built.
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
	for at: Vector2 in set_down:
		for root: Node3D in view.geometry.crowned:
			if (Vector2(root.global_position.x, root.global_position.z) * VoxelMapGeometry.UNIT).distance_to(at) < 1.0:
				kept += 1
				break
	_check(not set_down.is_empty() and kept == set_down.size(), "the view keeps the root of every tree the map sets down by hand (%d of %d)" % [kept, set_down.size()])
	var measure: Dictionary = numbers["crown"]
	var highest := Vector4.ZERO
	for root: Node3D in view.geometry.crowned:
		var crown: Vector4 = BattleLens._crown(root, float(measure["low"]), float(measure["fill"]))
		if crown.w > highest.w:
			highest = crown
	_check(highest.w > 2.0 and highest.z > 16.0 and float(all.call(Vector2(highest.x, highest.y))) >= highest.w - 0.001 and float(walls.call(Vector2(highest.x, highest.y))) < highest.w, "a crown of the map's own stands over its ground as high as it was built, and is no wall (%s)" % highest)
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


## A tree's crown as the view built it, on a geometry made by hand: measured from the parts
## under its root that stand over `low` (not what lies on the ground), once and kept; it stands
## over a wall as over open ground and is no wall for the walled case; a fight set down behind
## it pays for it; none for a root that is not shown, is gone, has nothing high, or stands too
## far off to reach this ground.
func _crowns(tree: SceneTree) -> void:
	var numbers: Dictionary = BattleLens.data()["heights"]["crown"]
	var low: float = float(numbers["low"])
	var fill: float = float(numbers["fill"])
	var view := WorldVoxelView.new()
	var geometry := VoxelMapGeometry.new()
	tree.root.add_child(geometry)
	view.geometry = geometry
	var wall_cell := Vector2i(200, 200)
	geometry.terrain_cells[wall_cell] = VoxelMapGeometry.WALLS[0]
	var grown := Node3D.new()
	geometry.add_child(grown)
	grown.global_position = VoxelMapGeometry.point(Vector2(200, 200))
	var foot: Vector3 = grown.global_position
	# Litter round its foot, then a crown of two boxes: from 1.0 west of the root to 1.5 east
	# of it, 1.0 north to 1.0 south, its top at 4.5.
	_box(grown, foot + Vector3(0, 0.1, 0), Vector3(6.0, 0.2, 6.0))
	_box(grown, foot + Vector3(0.5, 3.0, 0), Vector3(2.0, 2.0, 1.0))
	_box(grown, foot + Vector3(-0.5, 3.5, 0), Vector3(1.0, 2.0, 2.0))
	# (What drifts from it is no part of it: only meshes are measured.)
	var motes := GPUParticles3D.new()
	grown.add_child(motes)
	motes.position = Vector3(0, 9.0, 0)
	var reach: float = (2.5 + 2.0) / 4.0 * fill * VoxelMapGeometry.UNIT
	var centre := Vector2(200.0 + 0.25 * VoxelMapGeometry.UNIT, 200.0)
	var crown: Vector4 = BattleLens._crown(grown, low, fill)
	_check(low > 0.2 and low < 2.0 and fill > 0.5 and fill <= 1.0 and crown.is_equal_approx(Vector4(centre.x, centre.y, reach, 4.5)), "a crown is measured from the parts over `low`: its middle, `fill` of half their box, their top (%s)" % crown)
	var late: MeshInstance3D = _box(grown, foot + Vector3(0, 8.0, 0))
	_check(grown.has_meta(BattleLens.CROWN_KEPT) and BattleLens._crown(grown, low, fill) == crown, "measured once, and kept on its root")
	late.free()
	var nobody: Array[Vector2] = []
	var open := centre + Vector2(reach - 24.0, 0)
	var out := centre + Vector2(reach + 32.0, 0)
	var bare: Callable = BattleLens.heights(view, null, centre, 600.0, nobody, true)
	_check(is_zero_approx(float(bare.call(open))) and is_equal_approx(float(bare.call(Vector2(wall_cell))), geometry.wall_height) and geometry.wall_height < 4.5, "(a root the geometry does not keep is no tree: open ground, and a wall)")
	geometry.crowned.append(grown)
	var under: Callable = BattleLens.heights(view, null, centre, 600.0, nobody, true)
	_check(is_equal_approx(float(under.call(open)), 4.5) and is_equal_approx(float(under.call(centre)), 4.5) and is_zero_approx(float(under.call(out))), "a crown stands over the ground as far as it reaches, and no farther")
	_check(is_equal_approx(float(under.call(Vector2(wall_cell))), 4.5), "over a wall as over open ground")
	var walls: Callable = BattleLens.heights(view, null, centre, 600.0, nobody, false)
	_check(is_zero_approx(float(walls.call(open))) and is_equal_approx(float(walls.call(Vector2(wall_cell))), geometry.wall_height), "it is no wall: the walled case does not count it")
	# (A stage turned to yaw 0 is looked at from +y.)
	var weight: float = float(BattleLens.data()["foreground"]["weight"])
	var price: Callable = BattleLens.cost(view, null, centre, 200.0, 0.0, nobody)
	var behind: Array[Vector2] = [centre + Vector2(0, -64)]
	var before: Array[Vector2] = [centre + Vector2(0, 64)]
	_check(is_equal_approx(float(price.call(behind)), weight) and is_zero_approx(float(price.call(before))), "a fight set down behind a crown pays for it, one before it does not (%.2f, %.2f)" % [float(price.call(behind)), float(price.call(before))])
	grown.visible = false
	_check(is_zero_approx(float(BattleLens.heights(view, null, centre, 600.0, nobody, true).call(open))), "one not shown (the story has not set it out) stands before nobody")
	grown.visible = true
	var stump := Node3D.new()
	geometry.add_child(stump)
	stump.global_position = VoxelMapGeometry.point(Vector2(408, 200))
	_box(stump, stump.global_position + Vector3(0, 0.3, 0), Vector3(1.0, 0.6, 1.0))
	geometry.crowned.append(stump)
	_check(is_zero_approx(BattleLens._crown(stump, low, fill).w) and is_zero_approx(float(BattleLens.heights(view, null, centre, 600.0, nobody, true).call(Vector2(408, 200)))), "what has nothing over `low` holds no crown up (a stump, a trunk drawn into its neighbours' batch)")
	var far := Node3D.new()
	geometry.add_child(far)
	far.global_position = VoxelMapGeometry.point(centre + Vector2(600.0 + BattleLens.CROWN_REACH + 64.0, 0))
	_box(far, far.global_position + Vector3(0, 3.0, 0), Vector3(2.0, 2.0, 2.0))
	geometry.crowned.append(far)
	BattleLens.heights(view, null, centre, 600.0, nobody, true)
	_check(not far.has_meta(BattleLens.CROWN_KEPT) and stump.has_meta(BattleLens.CROWN_KEPT), "a tree too far off to reach this ground is not measured")
	far.free()
	_check(is_equal_approx(float(BattleLens.heights(view, null, centre, 600.0, nobody, true).call(open)), 4.5), "one that is gone is passed over")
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


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append(label)
