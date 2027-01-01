extends Node3D

## A first look under the ice, then the roll call. The watch uses the actual
## people at the landing. Only the picture draws them into staggered files.
const Pose := preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const UP := Vector3.UP
const FILES := 5

var pose: Callable
var focus := Vector3.INF
var size := 0.0
var company: Array[StringName] = []
var bearer: StringName
var ice := Vector3.INF
var gleam: Node3D
var lamp: OmniLight3D
var _vein: MeshInstance3D
var _watch: WorldMapStaging.Run
var _marks: Dictionary[StringName, Vector3] = {}
var _landing: Transform3D
var _cut: String
var _occlusion: VoxelOcclusion
var _show: Dictionary


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	size = 0.0
	var watch := stage.last_take(&"gather_watch") if live else null
	if watch != _watch:
		if _watch != null:
			_clear()
			if not view.staged and not view.placing():
				view.cut_to_anchor()
		if watch != null:
			_gather(view, watch)
	if _watch == null:
		return
	var takes := stage.takes()
	var run: WorldMapStaging.Run = null if takes.is_empty() else takes.front()
	var act := run.act if run != null else &""
	var p := run.progress() if run != null else 1.0
	var called := stage.shot_speaker()
	var player := view.map.player_body.character_id
	if gleam != null:
		gleam.hide()
	if lamp != null:
		lamp.hide()
		_vein.hide()
	_answer(view, player, called, act, p)
	if act == &"dim_ice" and ice.is_finite():
		_fade(p)
	else:
		_frame(view, stage, player, called, act, p)
	# Stay on the same side of the line when turning from one reply to
	# the next. Cut across the water instead of panning over empty shore.
	var key := stage.shot_key() + ("/ice" if act == &"dim_ice" else "")
	if key != _cut:
		_cut = key
		view.cut_to_anchor(focus)
		view.set_zoom(size / maxf(view.base_size(), 0.001))


func _gather(view: WorldVoxelView, watch: WorldMapStaging.Run) -> void:
	var zone := view.map.physical_zone(watch.room)
	var player := view.map.player_body.character_id
	if zone == null or not view.actors.has(watch.id) or not view.actors.has(player):
		return
	_watch = watch
	var data := SceneStage.part("gather_watch")
	var right := view.camera.basis.x.normalized()
	# Dress the ranks on the dry side, clear of the boats by the water.
	var bank := zone.global_rect()
	var centre := bank.get_center() + Vector2.RIGHT * bank.size.x * 0.185
	_landing = Transform3D(Basis(right, UP, right.cross(UP)), VoxelMapGeometry.point(centre, 0.02))
	var cast: Array[Node3D] = [view.actors[watch.id], view.actors[player]]
	for npc: NpcRuntimeState in view.map.npc_runtimes():
		var id := npc.character_id
		if id == watch.id or not view.actors.has(id) or not npc.exists_in_map:
			continue
		if not String(npc.spawn_point_id).begins_with(data["company"]) or npc.world_location() == null or npc.world_location().zone_id != watch.room:
			continue
		if String(npc.definition_id) in data["bearers"]:
			# Keep the blade side of a swordsman open through the whole turn.
			bearer = id
			company.push_front(id)
		else:
			company.append(id)
		cast.append(view.actors[id])
	# Leave the front pair a clear view through the centre of the rank.
	_marks[watch.id] = _landing * Vector3(1.31, 0, 1.95)
	_marks[player] = _landing * Vector3(-1.31, 0, 1.95)
	for i: int in company.size():
		var row := floori(float(i) / FILES)
		var count := mini(FILES, company.size() - row * FILES)
		# A full file needs to clear the gunwale on either side of the landing.
		var gap := 1.51 if company.size() >= FILES else 1.68
		var across := (i % FILES - (count - 1) * 0.5) * gap
		if company.size() >= FILES:
			across += 0.52
		if row > 0 and count % 2 == 1:
			across -= gap * 0.5
		_marks[company[i]] = _landing * Vector3(across, 0.0, -0.4 - 1.95 * row)
	_occlusion = view.occlusion
	_occlusion.hold_show(global_transform * _landing, Rect2(-4.6, -5.8, 9.2, 8.5), 0.18, 2.08, cast)
	_occlusion.lend_figure(view.geometry.ambience)
	_show = _occlusion.show
	for prop: Dictionary in view.geometry.staged_props:
		var look: Dictionary = prop["look"]
		var sheet: Node3D = prop["node"]
		if sheet.visible and look["kind"] == "black_ice" and look.get("light", false):
			ice = to_local(sheet.global_position)
			lamp = OmniLight3D.new()
			lamp.light_color = Color(look.get("glow", "b8e0f0"))
			lamp.omni_range = 3.9
			lamp.set_meta(&"own_energy", true)
			add_child(lamp)
			lamp.position = ice + UP * 0.62
			_vein = _frost()
			add_child(_vein)
			_vein.position = ice + UP * 0.112
			break


func _clear() -> void:
	if _occlusion != null and is_same(_occlusion.show, _show):
		_occlusion.clear_show()
	_occlusion = null
	_show = {}
	for part: Node3D in get_children():
		part.hide()
		part.queue_free()
	lamp = null
	_vein = null
	gleam = null
	_watch = null
	_cut = ""
	_marks.clear()
	company.clear()
	bearer = &""
	ice = Vector3.INF


func _exit_tree() -> void:
	_clear()


## The water is opaque from above. Let a bloom of cold light show on
## its surface, with a blue edge where the frozen sheet diffuses it.
func _frost() -> MeshInstance3D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.06, 0.19, 0.48, 1.0])
	gradient.colors = PackedColorArray([Color("edffff"), Color("78f6ff"), Color("3faeda"), Color("174d84"), Color.BLACK])
	var glow := GradientTexture2D.new()
	glow.gradient = gradient
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.5, 1.0)
	var tint := StandardMaterial3D.new()
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.albedo_texture = glow
	var halo := MeshInstance3D.new()
	halo.mesh = PlaneMesh.new()
	halo.material_override = tint
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return halo


func _fade(p: float) -> void:
	# The map's lamp stays beneath the black slabs. Cast its diminishing
	# reflection across the broken surface, on the same clock as the page.
	var pulse := 0.5 + 0.5 * cos(TAU * 3.0 * (p - 0.12))
	var light := (0.075 + 0.925 * pulse) * (1.0 - smoothstep(0.21, 1.04, p))
	lamp.visible = GraphicsQuality.stage_lights()
	lamp.light_energy = 3.2 * light
	_vein.show()
	_vein.scale = Vector3(1.12, 1.0, 1.0) * (1.1 + 1.4 * light)
	(_vein.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, light)
	focus = ice
	size = 7.55 - 2.55 * smoothstep(0.0, 0.93, p)


func _answer(view: WorldVoxelView, player: StringName, called: StringName, act: StringName, p: float) -> void:
	var guest := _marks[player]
	var guide := _marks[_watch.id]
	var front := _landing.basis.z
	var towards := guide.direction_to(guest)
	var woman := Pose.named(&"rest").copy()
	var visitor := Pose.named(&"rest").copy()
	if act == &"gather_watch":
		woman.head.y = -0.38 * smoothstep(0.44, 0.95, p)
		woman.lead = Vector3(-0.1, -0.83, 0.51)
	elif called == _watch.id and act != &"face":
		# The villagers' glance leads back from the failed light to the line.
		towards = (towards - front * 0.83).normalized()
		woman.lead = Vector3(-0.43, -0.39, 0.72)
	var look := guest.direction_to(guide)
	if company.has(called):
		look = guest.direction_to(_marks[called])
	elif called == _watch.id and act.is_empty():
		look = guest.direction_to(_landing.origin)
	pose.call(player, guest, look, visitor)
	pose.call(_watch.id, guide, towards, woman)
	for id: StringName in company:
		var at := _marks[id]
		var face := front.lerp(at.direction_to(guest), 0.42).normalized()
		var body := Pose.named(&"rest").copy()
		var active := id == called
		var sword := id == bearer
		if active and act in [&"answer_watch", &"bow", &"reach", &"wheel_blade"]:
			var step := smoothstep(0.02, 0.39, p)
			var ease := smoothstep(0.73, 1.0, p)
			var plant := step - ease
			var effort := sin(PI * smoothstep(0.24, 0.88, p))
			at += front * (0.45 * plant)
			body.hip.y -= 0.07 * plant
			body.foot_lead += Vector3(0.0, 0.13 * sin(PI * plant), 0.12 * plant)
			body.foot_off.z -= 0.36 * plant
			body.head.x = 0.18 * effort
			body.lean = 0.1 * plant
			if act == &"bow":
				body.lean += 0.66 * effort
				body.lead = body.lead.lerp(Vector3(0.4, -0.05, 0.8), plant)
				body.off = body.off.lerp(Vector3(-0.43, -0.04, 0.69), plant)
			elif act == &"reach":
				body.lead = body.lead.lerp(Vector3(0.16, -0.12, 0.97), step)
			elif not sword:
				body.lead = body.lead.lerp(Vector3(0.51, -0.26, 0.39), plant)
		if sword:
			var wheel := active and act == &"wheel_blade"
			var lift := sin(PI * smoothstep(0.04, 0.91, p)) if active and not act.is_empty() else 0.0
			body.lead = Vector3(-0.49, -0.65 + 0.86 * lift, 0.52)
			var angle := -0.38 + (-TAU * smoothstep(0.23, 0.72, p) if wheel else lift * 1.18)
			body.blade = Pose.along(Vector3(-0.88 * cos(angle), sin(angle), 0.49), Vector3.BACK)
			body.turn = 0.23 * lift
		pose.call(id, at, face, body, "sword" if sword else "")
		if sword and active and act == &"wheel_blade":
			_flash(view, p)


func _flash(view: WorldVoxelView, p: float) -> void:
	var k := smoothstep(0.45, 0.54, p) - smoothstep(0.54, 0.68, p)
	if k <= 0.0:
		return
	var actor: Node3D = view.actors.get(bearer)
	if not is_instance_valid(actor) or actor.get_child_count() == 0:
		return
	var person := actor.get_child(0) as Person
	var edge := person.strike_edge()
	if edge.is_empty():
		return
	if gleam == null:
		gleam = Node3D.new()
		add_child(gleam)
		var shapes := Shapes.new()
		shapes.box(gleam, Vector3.ZERO, Vector3(0.072, 0.072, 1.08), "edffff:glow")
		shapes.box(gleam, Vector3(0, 0, 0.31), Vector3(0.66, 0.032, 0.028), "e5fdff:glow")
		shapes.flush()
	var blade: Node3D = edge[0]
	gleam.show()
	gleam.global_transform = blade.global_transform.translated_local(edge[1].lerp(edge[2], 0.54))
	gleam.scale = Vector3(k, k, 0.79 + 0.49 * k)


func _frame(view: WorldVoxelView, stage: WorldMapStaging, player: StringName, called: StringName, act: StringName, p: float) -> void:
	var centre: Vector3 = _marks.get(called, _landing.origin)
	focus = centre + UP * 1.0
	size = 3.96
	if act == &"wheel_blade" or (called == bearer and not bearer.is_empty()):
		focus -= _landing.basis.x * 0.38
		size = 4.08 if act == &"wheel_blade" else 3.70
	elif stage.shot_frame() == &"two" and (called != _watch.id or company.size() <= FILES):
		var other := player
		if stage.shot_place() != SceneCue.PLAYER:
			var npc := view.map.npcs.first_npc_in_zone(stage.shot_place(), _watch.room)
			if npc != null and _marks.has(npc.character_id):
				other = npc.character_id
		focus = centre.lerp(_marks[other], 0.5) + UP * (1.92 if called == _watch.id else 1.0)
		size = 4.0 + centre.distance_to(_marks[other]) * 0.62
	elif stage.shot_frame() == &"look" or called == _watch.id:
		var axes := view.camera.basis
		var box := Rect2()
		for at: Vector3 in _marks.values():
			var offset := axes.inverse() * (at - _landing.origin)
			box = box.expand(Vector2(offset.x, offset.y))
		focus = _landing.origin + UP + axes.x * box.get_center().x + axes.y * box.get_center().y
		var picture := view.get_viewport().get_visible_rect().size
		size = maxf((box.size.y + 2.32) / 0.77, (box.size.x + 2.2) * picture.y / maxf(1.0, picture.x) / 0.86)
	elif act == &"answer_watch" or act == &"bow":
		size += 0.45 * (1.0 - smoothstep(0.0, 0.66, p))
