class_name VoxelOcclusion
extends RefCounted

## Only the pixels between a subject and the fixed camera open, as a screen-door pattern of
## dots (owner 2026-11-10, after pixel-art games' dithered see-through). The rest of each
## object, its collision and its shadow remain intact. State belongs to this map.
const SHADER = preload("res://presentation/voxel/shaders/local_occlusion.gdshader")
const PLAIN = preload("res://presentation/voxel/shaders/local_occlusion_plain.gdshader")
const LIMIT: int = 16
## Side of a cell of the screen-plane grid that finds the occluders a subject may be behind
## (plain_when_clear), and the slack around each surface's box (flames sway a little; the
## camera's angle is matched to four decimals).
const CELL: float = 3.0
const PAD: float = 0.25
## Maximum displacement of a crown in crown_sway.gdshaderinc (lean, rock and ripple).
const CROWN_PAD: float = 1.32
## Feather out from the body to this fraction of the map's reveal reach.
const FEATHER: float = 0.56
## Keep one fine dot in thirty-two across the figure, two on the rim of a fight's stage.
const HOLES: float = 0.97
const ROOM_WALL = preload("res://presentation/voxel/shaders/room_wall.gdshader")
const ROOM_REVEAL = preload("res://presentation/voxel/shaders/room_wall_reveal.gdshader")
var materials: Dictionary[String, ShaderMaterial] = {}
var wash: bool = false
var subjects := PackedVector4Array()
var roots: Array[Node3D] = []
## 战斗演出 (owner, 2026-11-12: the gorge's walls hid the fight in it): a show's space — a
## fight's stage over the map, from its foot to over the fighters' heads — that every occluder
## standing in it or between it and the eye gives way to outright, with a rim of dots
## (occlusion_mask: show_reveal). Empty: none.
var show: Dictionary = {}
## Painted words on a board or flag use the font renderer, outside the mesh shader.
var _inscriptions: Dictionary[Label3D, Vector2] = {}
## Other materials sharing the same openings (the meadow's grass).
var _sharing: Array[ShaderMaterial] = []
## Plain occluders (DECISIONS「手机画质」; the view sets it from the 画质): an occluder no subject
## can stand behind draws with its plain material — the same surface without the see-through, so
## a phone's GPU neither searches the subjects for every pixel of every building nor loses its
## early depth test to the dots' discard; only the surfaces a subject may be behind wear the
## see-through, and every one does while the camera turns. While a show is held, so do those
## that reach into its space or stand before it (a fight's stage clears them; the rest of the map
## stays plain through the fight). False: every occluder wears it (the desktop).
var plain_when_clear: bool = false:
	set(value):
		plain_when_clear = value
		if not value:
			_reveal_all()
var plain_materials: Dictionary[String, ShaderMaterial] = {}
## The surfaces that stir in the wind (crowns), see-through and plain: `set_wind`.
var _swaying: Array[ShaderMaterial] = []
## The plain swaying surface of crowns that are no occluders (`stir`).
var _stirring: ShaderMaterial
## Every occluder surface: its node, its see-through and its plain material, and whether it may
## move (a door's leaf: always see-through).
var surfaces: Array[Dictionary] = []
## The surfaces wearing their plain material now (index -> true).
var plain: Dictionary[int, bool] = {}
## The surfaces a subject may be behind at the last choice; false until a choice has set every
## surface (after a registration, a turn of the camera, a show): then only changes are worn.
var _behind: Dictionary[int, bool] = {}
var _chosen: bool = false
## Screen-plane cells -> surface indices for the camera's angle `_grid_key`, kept per angle.
var _grid: Dictionary[Vector2i, Array] = {}
var _grid_key: String = ""
var _extents := PackedVector4Array()
var _grids: Dictionary[String, Array] = {}
var _last_key: String = ""
## The held show's space in the world: its box's eight corners, out to the dots' outer rim
## (show_space.gdshaderinc: 0.7). Empty: none.
var _show_corners := PackedVector3Array()
const SHOW_RIM: float = 0.7
## The roughness the shapes give a plain surface, which is the shaders' own (`surface_roughness`).
const PLAIN_ROUGHNESS: float = 0.93
## Where a figure standing by is asked whether it is before a show (figure_before_show()): its
## middle and its head (units over its feet), at its own place and either shoulder (units aside).
const FIGURE_HEIGHTS: Array[float] = [0.9, 1.6]
const FIGURE_SIDES: Array[float] = [0.0, -0.3, 0.3]
## No further than this from its middle (the first height, where it stands) is any of them.
const FIGURE_SPAN: float = 0.8
## On a crown stir() set stirring: its material as built.
const STIRRED: StringName = &"stirred_from"
## 战斗界面重做 包 3 (计划四「前景让开」): scenery that hides nobody at the map's own pitch is no
## occluder (a tree set by hand, a burner, a lamp stand), yet under a fight's close, low lens
## it stands before the fighters. While a show is held it borrows the see-through (lend()): the
## geometry of `_loose` that reaches into the show's space or stands toward the eye of it, and
## the figures of those standing by there (lend_figure()), each put back as it was when the
## show is over (give_back(), clear_show()). Nothing is borrowed outside a show, so walking
## the map draws exactly as before.
## Every surface under the map that is no occluder and that the see-through can stand in for
## (stands_in()): {"node", "original" (its material as built), "at" and "box" (where it was when
## last asked, and its box in the world there)}.
var _loose: Array[Dictionary] = []
## The see-through of a colour no occluder has, kept between shows; in no per-frame work
## unless something of it is lent.
var _borrowed: Dictionary[String, ShaderMaterial] = {}
var _borrowed_in_use: Array[ShaderMaterial] = []
## What is lent now: {"node", "worn" (its material before), "cast", "shadow" (its twin)}.
var _lent: Array[Dictionary] = []
## The figures lent now (node id -> their surfaces, as _lent's).
var _lent_figures: Dictionary[int, Array] = {}
## The show and the reach the scenery was last lent for ("" none).
var _lent_for: String = ""
## The figures the held show is about and does not place itself (练功演出's two, standing where
## they are): never lent, by node id. Told with each hold_show().
var _cast: Dictionary[int, bool] = {}
var _night: float = 0.0
## What update() last gave the materials, for one borrowed in the middle of a frame.
var _eye: Array = []

## `moves`: a part that swings or slides (a door's leaf, a shutter) keeps the see-through always,
## its box not being where it was built.
func register(root: Node3D, moves: bool = false) -> void:
	roots.append(root)
	for node: Node in root.find_children("*", "GeometryInstance3D", true, false):
		if node is Label3D:
			var label := node as Label3D
			_inscriptions[label] = Vector2(label.modulate.a, label.outline_modulate.a)
			continue
		if not (node is MultiMeshInstance3D or node is MeshInstance3D):
			continue
		var mesh := node as GeometryInstance3D
		var original := mesh.material_override as StandardMaterial3D
		# Smoke, mist and other transparent effects retain their own blending.
		if original == null or original.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		# A crown's leaves stir in the wind (VoxelTree's material): a surface of their own.
		var sways: bool = original.get_meta("sways",false)
		var key: String = _key_of(original)
		if not materials.has(key):
			materials[key] = _surface(original, SHADER)
			plain_materials[key] = _surface(original, PLAIN)
		# The opening's dots must not punch holes in sunlight shadows as the player moves.
		if mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			var shadow: GeometryInstance3D
			if mesh is MultiMeshInstance3D:
				shadow = MultiMeshInstance3D.new()
				(shadow as MultiMeshInstance3D).multimesh = (mesh as MultiMeshInstance3D).multimesh
			else:
				shadow = MeshInstance3D.new()
				(shadow as MeshInstance3D).mesh = (mesh as MeshInstance3D).mesh
			# A crown's shadow stirs with it: cast by its plain surface, which sways and has no dots.
			shadow.material_override = plain_materials[key] if sways else original
			shadow.transform = mesh.transform
			shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			mesh.get_parent().add_child(shadow)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.material_override = materials[key]
		var moving := moves or mesh.get_parent().has_meta("swinging")
		surfaces.append({"node": mesh, "reveal": materials[key], "plain": plain_materials[key], "moves": moving, "sways": sways})
	_grid_key = ""
	_grids.clear()
	_chosen = false

## What tells one occluder surface from another: the material's colour, glow and finish.
## `exact` (a surface lent for a show: it must look the same in the see-through as in its own
## material): any finish of its own counts, and its glow is _glow_of()'s.
static func _key_of(original: StandardMaterial3D, exact: bool = false) -> String:
	var emission: Color = _glow_of(original, exact)
	var key: String = original.albedo_color.to_html()+str(original.vertex_color_use_as_albedo)+emission.to_html()+str(original.get_meta("night_only",false))+("sways" if original.get_meta("sways",false) else "")
	if original.emission_enabled and original.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY:
		key += "multiply"
	if original.has_meta("room_bounds"):
		key += "room_wall"
	if _finished(original, exact):
		key += "finish%s/%s" % [original.roughness, original.metallic]
	return key

## `original`'s glow for the shaders' `emission_tint`. `exact`: a pane that glows by night alone
## and is no occluder has its energy set by the hour (VoxelLighting's windows), while the
## shaders dim such a pane by the night themselves: its glow at full night.
static func _glow_of(original: StandardMaterial3D, exact: bool) -> Color:
	if not original.emission_enabled:
		return Color.BLACK
	if exact and original.get_meta("night_only",false):
		return original.emission*VoxelLighting.WINDOW_ENERGY
	return original.emission*original.emission_energy_multiplier

## Whether `original`'s finish is told to the shaders: glazed or metal; `exact`, any that is
## not the plain one.
static func _finished(original: StandardMaterial3D, exact: bool) -> bool:
	return original.has_meta("glazed") or original.metallic > 0.0 or (exact and not is_equal_approx(original.roughness, PLAIN_ROUGHNESS))

## Whether the see-through can stand in for `original` with nothing else of it changed: an
## opaque, lit, one-sided surface of plain colour — no picture on it, not turned to the eye,
## not drawn over everything. (A glow that takes no light, a two-sided cloth, a plate with
## words on it keep their own material through a show.)
static func stands_in(original: StandardMaterial3D) -> bool:
	return original.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and original.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL and original.cull_mode == BaseMaterial3D.CULL_BACK and original.albedo_texture == null and original.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED and not original.no_depth_test

## `original`'s surface in `shader`: the see-through (SHADER) or the plain one (PLAIN). `exact`:
## _key_of()'s.
func _surface(original: StandardMaterial3D, shader: Shader, exact: bool = false) -> ShaderMaterial:
	var emission: Color = _glow_of(original, exact)
	var material := ShaderMaterial.new()
	if original.has_meta("room_bounds"):
		material.shader = ROOM_REVEAL if shader == SHADER else ROOM_WALL
		material.set_shader_parameter("room_bounds", original.get_meta("room_bounds"))
		material.set_shader_parameter("room_wear", original.get_meta("room_wear"))
		if shader == SHADER:
			material.set_shader_parameter("holes", HOLES)
			material.set_shader_parameter("feather", FEATHER)
			_show_on(material)
		return material
	material.shader = shader
	# A borrowed surface (e.g. a fighter's clothing) keeps its own finish.
	material.set_shader_parameter("wash", wash and not exact)
	material.set_shader_parameter("tint", original.albedo_color)
	material.set_shader_parameter("vertex_tint",original.vertex_color_use_as_albedo)
	material.set_shader_parameter("emission_tint",emission)
	material.set_shader_parameter("night_only",original.get_meta("night_only",false))
	if shader == SHADER:
		material.set_shader_parameter("holes", HOLES)
		material.set_shader_parameter("feather", FEATHER)
		_show_on(material)
	if original.emission_enabled and original.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY:
		material.set_shader_parameter("multiply_emission", true)
	if _finished(original, exact):
		material.set_shader_parameter("surface_roughness", original.roughness)
		material.set_shader_parameter("surface_metallic", original.metallic)
	if original.get_meta("sways",false):
		material.set_shader_parameter("sway",1.0)
		_swaying.append(material)
	return material

## Every crown under `root` that is no occluder (a tree placed by hand that hides nobody) stirs in
## the wind as the occluding ones do: its leaves wear the plain swaying surface, its shadow too.
## What a show may borrow the see-through for is noted on the way (_loose): every surface that
## is no occluder, that the see-through can stand in for (stands_in()) and that is not the
## ground's own (`root`'s own children lie flat).
func stir(root: Node3D) -> void:
	_loose.clear()
	for node: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var original := (node as GeometryInstance3D).material_override as StandardMaterial3D
		# (Asked again: a crown already stirring is still what it was built as.)
		if original == null and _stirring != null and (node as GeometryInstance3D).material_override == _stirring:
			original = node.get_meta(STIRRED, null) as StandardMaterial3D
		if original != null and node.get_parent() != root and (node is MultiMeshInstance3D or node is MeshInstance3D) and stands_in(original) and (node as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			_loose.append({"node": node, "original": original})
		if original == null or not original.get_meta("sways",false):
			continue
		if _stirring == null:
			_stirring = ShaderMaterial.new()
			_stirring.shader = PLAIN
			_stirring.set_shader_parameter("wash", wash)
			_stirring.set_shader_parameter("tint", original.albedo_color)
			_stirring.set_shader_parameter("vertex_tint",original.vertex_color_use_as_albedo)
			_stirring.set_shader_parameter("sway",1.0)
			_swaying.append(_stirring)
		node.set_meta(STIRRED, original)
		(node as GeometryInstance3D).material_override = _stirring

## The wind now (VoxelWind), for the surfaces that stir in it: its clock, how hard it blows
## (0 still .. 1 a gale) and where to (a unit vector on the ground).
func set_wind(clock: float, strength: float, direction: Vector2) -> void:
	for material: ShaderMaterial in _swaying:
		material.set_shader_parameter("wind_clock",clock)
		material.set_shader_parameter("wind_strength",strength)
		material.set_shader_parameter("wind_dir",direction)

## Holds the show's space: `stage` the stage's transform in the world (its middle and foot, its
## turn), `footprint` in its own frame (units; x along its x, y along its z) and `low` .. `high`
## its height over the foot. `cast`: the figures the show is about where it does not place them
## itself (the view never asks for those it places): they do not give way (lend_figure()).
func hold_show(stage: Transform3D, footprint: Rect2, low: float, high: float, cast: Array[Node3D] = []) -> void:
	show = {"inverse": Projection(stage.affine_inverse()), "box": Vector4(footprint.position.x, footprint.position.y, footprint.end.x, footprint.end.y), "span": Vector2(low, high)}
	_cast.clear()
	for figure: Node3D in cast:
		return_figure(figure)
		_cast[figure.get_instance_id()] = true
	_show_corners = PackedVector3Array()
	for x: float in [footprint.position.x - SHOW_RIM, footprint.end.x + SHOW_RIM]:
		for y: float in [low - SHOW_RIM, high + SHOW_RIM]:
			for z: float in [footprint.position.y - SHOW_RIM, footprint.end.y + SHOW_RIM]:
				_show_corners.append(stage * Vector3(x, y, z))
	for material: ShaderMaterial in materials.values():
		_show_on(material)
	for material: ShaderMaterial in _sharing:
		_show_on(material)
	for material: ShaderMaterial in _borrowed_in_use:
		_show_on(material)

## The show is over: every occluder whole again (but where a person opens it).
func clear_show() -> void:
	give_back()
	_cast.clear()
	show = {}
	_show_corners = PackedVector3Array()
	for material: ShaderMaterial in materials.values():
		_show_on(material)
	for material: ShaderMaterial in _sharing:
		_show_on(material)

## A material including occlusion_mask gives way to both the show and the people.
func share_show(material: ShaderMaterial) -> void:
	if material != null and not _sharing.has(material):
		_sharing.append(material)
		material.set_shader_parameter("holes", HOLES)
		material.set_shader_parameter("feather", FEATHER)
		_show_on(material)

func _show_on(material: ShaderMaterial) -> void:
	material.set_shader_parameter("show_on", 0.0 if show.is_empty() else 1.0)
	if not show.is_empty():
		material.set_shader_parameter("show_inverse", show["inverse"])
		material.set_shader_parameter("show_box", show["box"])
		material.set_shader_parameter("show_span", show["span"])

## Whether a show is lending the see-through now (lend() until give_back()).
func lending() -> bool:
	return not _lent_for.is_empty()

## The held show lends the see-through to the scenery that is no occluder: every surface of
## `_loose` that reaches over the show's foot and into its footprint drawn out `reach` units
## toward the eye (the show's own +z: a fight's stage is turned to the camera), so what stands
## before the fighters gives way as an occluder does. Asked again for the same show and reach
## it does nothing; for another, what no longer stands there is put back first. Nothing without
## a show.
func lend(reach: float) -> void:
	if show.is_empty():
		return
	var box: Vector4 = show["box"]
	var span: Vector2 = show["span"]
	var asked: String = "%s|%s|%s|%.2f" % [show["inverse"], box, span, reach]
	if asked == _lent_for:
		return
	_return_scenery()
	_lent_for = asked
	var stage: Transform3D = Transform3D(show["inverse"] as Projection).affine_inverse()
	var space := AABB(Vector3(box.x - SHOW_RIM, span.x, box.y - SHOW_RIM), Vector3(box.z - box.x + SHOW_RIM * 2.0, 1000.0, box.w - box.y + SHOW_RIM + reach))
	var around: AABB = stage * space
	var inverse: Transform3D = stage.affine_inverse()
	for entry: Dictionary in _loose:
		var node := entry["node"] as GeometryInstance3D
		if not is_instance_valid(node) or not node.is_inside_tree():
			continue
		# (Registered as an occluder since: it gives way already, see-through or plain. A crown
		# that only stirs is still loose.)
		var worn := node.material_override as ShaderMaterial
		if worn != null and worn != _stirring:
			continue
		# (Where it is now: a thing that moves, an animal or a cart, is not where it was.)
		var at: Transform3D = node.global_transform
		if not entry.has("box") or entry["at"] != at:
			entry["at"] = at
			entry["box"] = at * node.get_aabb()
		var bounds: AABB = entry["box"]
		if bounds.intersects(around) and (inverse * bounds).intersects(space):
			_lent.append(_lend_surface(node, entry["original"]))

## The figure under `root` (someone standing by, before the show's space) lent the see-through,
## until return_figure() or the show's end. The view leaves it out of the subjects meanwhile
## (figure_lent()): it would open over itself. Not one of the show's own (hold_show()'s `cast`).
func lend_figure(root: Node3D) -> void:
	if show.is_empty() or _cast.has(root.get_instance_id()) or _lent_figures.has(root.get_instance_id()):
		return
	if _lent_for.is_empty():
		_lent_for = "figures"
	var entries: Array = []
	for node: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var original := (node as GeometryInstance3D).material_override as StandardMaterial3D
		if original == null or not (node is MultiMeshInstance3D or node is MeshInstance3D) or not stands_in(original) or (node as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		entries.append(_lend_surface(node as GeometryInstance3D, original))
	_lent_figures[root.get_instance_id()] = entries

func return_figure(root: Node3D) -> void:
	var id: int = root.get_instance_id()
	if not _lent_figures.has(id):
		return
	for entry: Dictionary in _lent_figures[id]:
		_return_surface(entry)
	_lent_figures.erase(id)

func figure_lent(root: Node3D) -> bool:
	return _lent_figures.has(root.get_instance_id())

## Whether `point` (in the world) stands in the held show's space or before it for an eye
## looking along -`to_eye`: what show_reveal() opens.
func before_show(point: Vector3, to_eye: Vector3) -> bool:
	if show.is_empty():
		return false
	var inverse := Transform3D(show["inverse"] as Projection)
	var at: Vector3 = inverse * point
	var space: AABB = _held_space()
	return space.has_point(at) or space.intersects_ray(at, inverse.basis * -to_eye) != null

## Whether the figure standing at `foot` (in the world) is in the held show's space or before
## it for that eye: its middle or its head, where it stands or at either shoulder (`across`:
## the eye's right, a unit long). A figure has a height and a width: one whose head hides a
## fighter's feet stands before the show as much as one that hides the fighter whole.
func figure_before_show(foot: Vector3, to_eye: Vector3, across: Vector3) -> bool:
	if show.is_empty():
		return false
	var inverse := Transform3D(show["inverse"] as Projection)
	var space: AABB = _held_space()
	var way: Vector3 = inverse.basis * -to_eye
	# (Asked of everyone on the map every frame of a show: most stand nowhere near it.)
	var near: AABB = space.grow(FIGURE_SPAN)
	var middle: Vector3 = inverse * (foot + Vector3.UP * FIGURE_HEIGHTS[0])
	if not near.has_point(middle) and near.intersects_ray(middle, way) == null:
		return false
	for height: float in FIGURE_HEIGHTS:
		for side: float in FIGURE_SIDES:
			var at: Vector3 = inverse * (foot + Vector3.UP * height + across * side)
			if space.has_point(at) or space.intersects_ray(at, way) != null:
				return true
	return false

## The held show's space in the show's own frame, a little wider than what its dots open.
func _held_space() -> AABB:
	var box: Vector4 = show["box"]
	var span: Vector2 = show["span"]
	return AABB(Vector3(box.x, span.x, box.y), Vector3(box.z - box.x, span.y - span.x, box.w - box.y)).grow(SHOW_RIM * 0.5)

## Everything lent is as it was: the scenery, the figures, their shadows.
func give_back() -> void:
	_return_scenery()
	for id: int in _lent_figures:
		for entry: Dictionary in _lent_figures[id]:
			_return_surface(entry)
	_lent_figures.clear()
	_borrowed_in_use.clear()
	_lent_for = ""

func _return_scenery() -> void:
	for entry: Dictionary in _lent:
		_return_surface(entry)
	_lent.clear()

## `node` on the see-through of `original`, its shadow cast by a twin in what it wore (the
## dots must not punch holes in the shade, as register()). The twin is under the surface
## itself: it goes where that goes (a limb, one that walks) and is shown only while that is.
func _lend_surface(node: GeometryInstance3D, original: StandardMaterial3D) -> Dictionary:
	var entry: Dictionary = {"node": node, "worn": node.material_override, "cast": node.cast_shadow, "shadow": null}
	if node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		var shadow: GeometryInstance3D
		if node is MultiMeshInstance3D:
			shadow = MultiMeshInstance3D.new()
			(shadow as MultiMeshInstance3D).multimesh = (node as MultiMeshInstance3D).multimesh
		else:
			shadow = MeshInstance3D.new()
			(shadow as MeshInstance3D).mesh = (node as MeshInstance3D).mesh
		shadow.material_override = node.material_override
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		node.add_child(shadow)
		entry["shadow"] = shadow
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = _borrow(original)
	return entry

func _return_surface(entry: Dictionary) -> void:
	var shadow: Variant = entry["shadow"]
	if is_instance_valid(shadow):
		(shadow as Node).free()
	var node: Variant = entry["node"]
	if is_instance_valid(node):
		(node as GeometryInstance3D).material_override = entry["worn"]
		(node as GeometryInstance3D).cast_shadow = entry["cast"]

## The see-through of `original`: an occluder's of the same colour, glow and finish where
## there is one, else one of the show's own.
func _borrow(original: StandardMaterial3D) -> ShaderMaterial:
	var key: String = _key_of(original, true)
	if not wash and materials.has(key):
		return materials[key]
	if not _borrowed.has(key):
		_borrowed[key] = _surface(original, SHADER, true)
	var material: ShaderMaterial = _borrowed[key]
	if not _borrowed_in_use.has(material):
		_borrowed_in_use.append(material)
		_show_on(material)
		material.set_shader_parameter("night_amount", _night)
		if not _eye.is_empty():
			var basis: Basis = _eye[0]
			material.set_shader_parameter("eye_right", basis.x)
			material.set_shader_parameter("eye_up", basis.y)
			material.set_shader_parameter("toward_eye", basis.z)
			material.set_shader_parameter("subjects", _eye[1])
			material.set_shader_parameter("spines", _eye[2])
			material.set_shader_parameter("subject_count", _eye[3])
	return material

## `glow`: how much brighter than usual what glows by night alone (a window) glows (VoxelLighting's `window_glow`).
func set_night(amount: float, glow: float = 1.0) -> void:
	_night = amount*glow
	for material: ShaderMaterial in _borrowed_in_use:
		material.set_shader_parameter("night_amount",_night)
	for material: ShaderMaterial in materials.values():
		material.set_shader_parameter("night_amount",amount*glow)
	for material: ShaderMaterial in plain_materials.values():
		material.set_shader_parameter("night_amount",amount*glow)

## Half the segment from foot to crown, and the inverse squared length of its
## projection. Compute it once per subject instead of once per pixel of every roof.
func update(camera: Camera3D, points: PackedVector4Array, axes: PackedVector3Array = PackedVector3Array()) -> void:
	subjects = points.slice(0, LIMIT)
	var padded: PackedVector4Array = subjects.duplicate()
	padded.resize(LIMIT)
	var spines := PackedVector4Array()
	spines.resize(LIMIT)
	for i: int in mini(axes.size(), subjects.size()):
		var axis := axes[i]
		var length_sq := axis.slide(camera.global_basis.z).length_squared()
		spines[i] = Vector4(axis.x, axis.y, axis.z, 1.0 / maxf(length_sq, 0.001))
	_fade_inscriptions(camera.global_basis, spines)
	_eye = [camera.global_basis, padded, spines, subjects.size()]
	for material: ShaderMaterial in materials.values() + _sharing + _borrowed_in_use:
		material.set_shader_parameter("eye_right", camera.global_basis.x)
		material.set_shader_parameter("eye_up", camera.global_basis.y)
		material.set_shader_parameter("toward_eye", camera.global_basis.z)
		material.set_shader_parameter("subjects", padded)
		material.set_shader_parameter("spines", spines)
		material.set_shader_parameter("subject_count", subjects.size())
	if plain_when_clear:
		_choose_materials(camera, spines)

## A flag's text must fade with the cloth, not float across a face. Project the
## moving lettering in the same orthographic view as the bodies. Leave labels
## on the far side of a person (and all interface and actor labels) alone.
func _fade_inscriptions(basis: Basis, spines: PackedVector4Array) -> void:
	if _inscriptions.is_empty():
		return
	var screen := Transform3D(basis.transposed(), Vector3.ZERO)
	var bodies: Array[AABB] = []
	for i: int in subjects.size():
		var point := subjects[i]
		var axis := spines[i]
		var half := (screen.basis * Vector3(axis.x, axis.y, axis.z)).abs()
		bodies.append(AABB(screen * Vector3(point.x, point.y, point.z) - half, half * 2.0))
	for label: Label3D in _inscriptions:
		if not is_instance_valid(label) or not label.is_visible_in_tree():
			continue
		var face := screen * label.global_transform
		var ink := face * label.get_aabb()
		var normal := face.basis.z.normalized()
		if normal.z < 0.0:
			normal = -normal
		var opacity := 1.0
		for body: AABB in bodies:
			# At a counter the lettering can project beside a customer's head while
			# the customer is on the front side of the board (local_reveal).
			if ink.end.z <= body.position.z + 0.12 or normal.dot(body.get_center() - face.origin) > 0.3:
				continue
			var gap := (ink.position - body.end).max(body.position - ink.end)
			opacity = minf(opacity, smoothstep(0.35, 0.78, maxf(gap.x, gap.y)))
		if not show.is_empty():
			# The same ray as show_reveal, accounting for the width of the lettering.
			var inverse := Transform3D(show["inverse"] as Projection)
			var letters := (inverse * label.global_transform) * label.get_aabb()
			var box: Vector4 = show["box"]
			var span: Vector2 = show["span"]
			var low := Vector3(box.x, span.x, box.y) - letters.size * 0.5
			var high := Vector3(box.z, span.y, box.w) + letters.size * 0.5
			if AABB(low, high - low).intersects_ray(letters.get_center(), inverse.basis * -basis.z) != null:
				opacity = 0.0
		var alpha := _inscriptions[label] * opacity
		if not is_equal_approx(label.modulate.a, alpha.x):
			label.modulate.a = alpha.x
		if not is_equal_approx(label.outline_modulate.a, alpha.y):
			label.outline_modulate.a = alpha.y


## plain_when_clear, under the loading screen: the grid for `camera`'s angle and every surface on
## its plain material (no one stands anywhere yet), so the first frame shown only puts the few a
## subject is behind on their see-through.
func prepare(camera: Camera3D) -> void:
	var basis: Basis = camera.global_basis
	var key: String = "%.4f,%.4f,%.4f" % [basis.z.x, basis.z.y, basis.z.z]
	if not _grids.has(key):
		_build_grid(basis)
		_grids[key] = [_grid, _extents]
	_grid = _grids[key][0]
	_extents = _grids[key][1]
	_grid_key = key
	_last_key = key
	for index: int in surfaces.size():
		_wear(index, true)
	_behind.clear()
	_chosen = true

## plain_when_clear: the see-through only on the surfaces a subject may be behind — its box in
## the camera's plane overlapping the subject's opening (both endpoints and the feather)
## and some of it nearer the eye than the far endpoint — and, while a show
## is held, on those its space clears (_mark_show). Every surface wears it while the camera turns
## (its angle not yet held for two frames).
func _choose_materials(camera: Camera3D, spines: PackedVector4Array) -> void:
	var basis: Basis = camera.global_basis
	var key: String = "%.4f,%.4f,%.4f" % [basis.z.x, basis.z.y, basis.z.z]
	var held: bool = key == _last_key
	_last_key = key
	if not held:
		_reveal_all()
		return
	if key != _grid_key:
		if not _grids.has(key):
			_build_grid(basis)
			_grids[key] = [_grid, _extents]
		_grid = _grids[key][0]
		_extents = _grids[key][1]
		_grid_key = key
	var behind: Dictionary[int, bool] = {}
	for i: int in subjects.size():
		var subject := subjects[i]
		var spine := spines[i]
		var axis := Vector3(spine.x, spine.y, spine.z)
		var at := Vector3(subject.x, subject.y, subject.z)
		var right: float = at.dot(basis.x)
		var up: float = at.dot(basis.y)
		var depth := at.dot(basis.z) - absf(axis.dot(basis.z))
		var reach := Vector2(absf(axis.dot(basis.x)), absf(axis.dot(basis.y))) + Vector2.ONE * subject.w * FEATHER
		for x: int in range(floori((right-reach.x)/CELL), floori((right+reach.x)/CELL)+1):
			for y: int in range(floori((up-reach.y)/CELL), floori((up+reach.y)/CELL)+1):
				for index: int in _grid.get(Vector2i(x, y), []):
					var span: Vector4 = _extents[index*2]
					if span.x <= right+reach.x and span.y >= right-reach.x and span.z <= up+reach.y and span.w >= up-reach.y and _extents[index*2+1].x > depth+0.1:
						behind[index] = true
	_mark_show(basis, behind)
	if not _chosen:
		_chosen = true
		for index: int in surfaces.size():
			_wear(index, not behind.has(index))
	else:
		for index: int in _behind:
			if not behind.has(index):
				_wear(index, true)
		for index: int in behind:
			if not _behind.has(index):
				_wear(index, false)
	_behind = behind

## A held show: every surface whose box meets the show's space in the camera's plane and comes
## nearer the eye than the space's far side — standing in it or before it, which the space clears
## (show_space.gdshaderinc: show_reveal) — wears the see-through; behind it or off to the side a
## surface stays plain.
func _mark_show(basis: Basis, behind: Dictionary[int, bool]) -> void:
	if _show_corners.is_empty():
		return
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var far: float = INF
	for corner: Vector3 in _show_corners:
		var at := Vector2(corner.dot(basis.x), corner.dot(basis.y))
		low = low.min(at)
		high = high.max(at)
		far = minf(far, corner.dot(basis.z))
	for x: int in range(floori(low.x/CELL), floori(high.x/CELL)+1):
		for y: int in range(floori(low.y/CELL), floori(high.y/CELL)+1):
			for index: int in _grid.get(Vector2i(x, y), []):
				var span: Vector4 = _extents[index*2]
				if span.x <= high.x and span.y >= low.x and span.z <= high.y and span.w >= low.y and _extents[index*2+1].x > far:
					behind[index] = true

## Surface `index` on its plain material (`flat`) or its see-through; a moving part always sees
## through.
func _wear(index: int, flat: bool) -> void:
	var surface: Dictionary = surfaces[index]
	if bool(surface["moves"]):
		flat = false
	if flat == plain.has(index):
		return
	var node := surface["node"] as GeometryInstance3D
	if not is_instance_valid(node):
		return
	node.material_override = surface["plain"] if flat else surface["reveal"]
	if flat:
		plain[index] = true
	else:
		plain.erase(index)

## Every surface back on its see-through material (the camera turning, a show, the switch off);
## the next choice sets them all again.
func _reveal_all() -> void:
	for index: int in plain:
		var node := surfaces[index]["node"] as GeometryInstance3D
		if is_instance_valid(node):
			node.material_override = surfaces[index]["reveal"]
	plain.clear()
	_behind.clear()
	_chosen = false

## Each surface's box in the camera's plane (right and up spans, and how near the eye it comes),
## and the cells of CELL it covers.
func _build_grid(basis: Basis) -> void:
	_grid = {}
	_extents = PackedVector4Array()
	_extents.resize(surfaces.size()*2)
	for index: int in surfaces.size():
		var node := surfaces[index]["node"] as GeometryInstance3D
		if not is_instance_valid(node):
			continue
		var box: AABB = node.global_transform*node.get_aabb()
		var centre: Vector3 = box.get_center()
		var half: Vector3 = box.size*0.5
		var pad := PAD + (CROWN_PAD if surfaces[index]["sways"] else 0.0)
		var spans: Array[float] = []
		for axis: Vector3 in [basis.x, basis.y, basis.z]:
			spans.append(centre.dot(axis))
			spans.append(absf(half.x*axis.x)+absf(half.y*axis.y)+absf(half.z*axis.z)+pad)
		var span := Vector4(spans[0]-spans[1], spans[0]+spans[1], spans[2]-spans[3], spans[2]+spans[3])
		_extents[index*2] = span
		_extents[index*2+1] = Vector4(spans[4]+spans[5], 0, 0, 0)
		for x: int in range(floori(span.x/CELL), floori(span.y/CELL)+1):
			for y: int in range(floori(span.z/CELL), floori(span.w/CELL)+1):
				var cell := Vector2i(x, y)
				if not _grid.has(cell):
					_grid[cell] = []
				(_grid[cell] as Array).append(index)
