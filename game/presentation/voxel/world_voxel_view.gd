class_name WorldVoxelView
extends Node

## A 3D presentation of an existing physical map. It never moves actors, takes exits,
## grants items or changes a rule. Runtime bodies remain the single position authority.
const DAPPLE = preload("res://presentation/voxel/shaders/street_shade.gdshader")
const StreetLife = preload("res://presentation/voxel/voxel_street_life.gd")
const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
const ScenicDrift = preload("res://presentation/voxel/scenic_drift.gd")
const CanopyLight = preload("res://presentation/voxel/voxel_canopy_light.gd")
const Crawler = preload("res://presentation/voxel/actors/voxel_crawler.gd")
const Tiger = preload("res://presentation/voxel/actors/voxel_tiger.gd")
const Snake = preload("res://presentation/voxel/actors/voxel_snake.gd")
const Flyer = preload("res://presentation/voxel/actors/voxel_flyer.gd")
const Quadruped = preload("res://presentation/voxel/actors/voxel_quadruped.gd")
const States = preload("res://presentation/voxel/actors/voxel_states.gd")
const Town = preload("res://presentation/voxel/props/voxel_town.gd")
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const SlidingStone = preload("res://presentation/voxel/props/voxel_sliding_stone.gd")
const Remains = preload("res://presentation/voxel/actors/voxel_remains.gd")
const VIEW_ROTATION_SECONDS: float = 0.6
const VIEW_SIDE_ANGLE: float = PI/4.0
const VIEW_RADIUS: float = 30.0
## The camera's height over what it looks at (with VIEW_RADIUS, the map's own pitch, about 41°).
const VIEW_HEIGHT: float = 26.0
## Exploration keeps the map's pitch and cuts. Only the orthographic framing changes.
const CLOSE_SCALE: float = 1.6
const ZOOM_SECONDS: float = 0.4
const FOCUS_SHADER := preload("res://presentation/voxel/shaders/exploration_focus.gdshader")
## The exits' amber: the arrow over each way out and the frame round it on the ground.
const EXIT_GLOW: String = "f2a43a:glow"
## The exit arrows' size against the arrow as built (owner, 2026-11-09: smaller).
const ARROW_SCALE: float = 0.6
## The quest marker's arrow over a way out, against an exit arrow: a little larger, it stands in its place.
const QUEST_ARROW_SCALE: float = 1.25
## The quest marker over a person: a small red arrow turning over their head (radians a second).
const QUEST_SPIN: float = 2.4
@export_file("*.json") var layout_path: String
var map: WorldMapController
## The ways-out names over the map (their source name in meta entrance_title).
var _entrance_labels: Array[Label3D] = []
## 第十章 A: the guiding wind as shown, easing toward the rule's (WorldMapWinds.vector()).
var _wind_shown: Vector2 = Vector2.ZERO
## 风 (DECISIONS「风与落叶」): the air over the map; what grows, hangs, rises and falls moves on it.
var wind := VoxelWind.new()
var camera: Camera3D
var _street_life: StreetLife
var _shade: MeshInstance3D
var _shade_amount: float = 0.0
var _detail_bounds := Rect2()
var _performance_bounds := Rect2()
var _traffic := VoxelTraffic.new()
var _canopy: CanopyLight
var world: Node3D
var geometry: VoxelMapGeometry
var occlusion := VoxelOcclusion.new()
var layout: Dictionary
var lighting := VoxelLighting.new()
var _tone: VoxelSceneTone
## A frame held for a suite or a kit (set_frame()); "" follows the 昼夜 setting and the DayClock.
var held_frame: String = ""
## The hour the light shows instead of the clock's (minutes into the day; < 0: the clock's): the
## time a settled run went through, rolling by (TrainingProgress, DECISIONS「快结算」).
var shown_minutes: float = -1.0
## A cloud level held for a kit (set_cloud()); -1 follows the session's SkyState.
var held_cloud: int = -1
var left_view: bool = false
var actors: Dictionary[StringName, Node3D] = {}
var labels: Dictionary[StringName, Label3D] = {}
## Every word written over the map (names, ways out, marks): one face, one size on screen.
var words := VoxelLabels.new()
## 战斗拍数 C (DECISIONS「战斗拍数 C」): the camera's size as the layout set it, and the fight's
## push-in over it (set_zoom(); 1.0: the layout's). The picture only: nothing of the map moves.
var _camera_base_size: float = 24.0
var _zoom: float = 1.0
var _zoom_tween: Tween
## What the camera shows of it now (eased to _zoom), and a moment's nudge on top of it (战斗观感 B:
## a blow's punch-in — its own share, so whoever frames the fight may move the camera meanwhile).
var _zoom_shown: float = 1.0
var _nudge: float = 1.0
var _nudge_offset := Vector3.ZERO
var _nudge_tween: Tween
## 战斗观感 B: a blow's shake — the camera thrown `_shake_amount` units along `_shake_way` (the
## screen's right and up) and swinging back to rest over `_shake_seconds`.
## The pace falls run at (below 1: a felling blow in slow motion; the battle show sets it and puts it back).
var fall_pace: float = 1.0
var _shake_amount: float = 0.0
var _shake_seconds: float = 0.0
var _shake_age: float = 0.0
var _shake_way := Vector2.RIGHT
## How many times it swings across before it is still.
const SHAKE_SWINGS: float = 3.5
## A show works from the layout's size and gives the lens back to the player's chosen framing.
var exploration_close: bool = false
var _wide_zoom: float = 1.0
var rest_zoom: float = 1.0
var _focus_layer: MeshInstance3D
var _focus_amount: float = 0.0
## 胜景静坐: a temporary framing over the player's own zoom and side. No
## change to the exploration settings or to a fight's camera.
var _seated: Person
var _scenic_progress: float = 0.0
var _scenic_mix: float = 0.0
var _scenic_clock: float = 0.0
var _drift: ScenicDrift
var _drift_kind: String = ""
var _drift_gain: float = 0.0
## 战斗演出 B (DECISIONS「战斗演出 B」): the view staged for a show (a fight's opening) — the camera
## eased onto `_stage_target` instead of the player (_stage_blend 0 → 1), lower over it
## (_view_height under VIEW_HEIGHT: a flatter pitch), the exit arrows and the quest marker away.
## The picture only: the 2D map, the bodies and every rule stay as they are; unstage() gives the
## camera back. While staged the player stands (a fight holds them).
var staged: bool = false
## 战斗界面重做 包 3 (计划八.1): the stage is a quiet show's — 练功演出 under the fight's lens
## (BattleLens.hold()). The camera is a show's and what marks the way is away, but nobody is
## fighting: the street's own life goes on (fight_has_stage()). Set after stage(); stage() and
## unstage() clear it.
var stage_quiet: bool = false
var _stage_target: Vector3 = Vector3.ZERO
var _stage_blend: float = 0.0
var _view_height: float = VIEW_HEIGHT
var _stage_tween: Tween
## 战斗观感 A (DECISIONS「战斗观感 A」): figures shown somewhere other than their bodies (at their
## places in a fight's formation): id -> [where Vector3, facing yaw]. Each is drawn between its body's point
## and that place by `placed_blend` (0 at its body, 1 there), facing that way while placed; while any
## is placed, no name over a head (the fight's interface names the placed ones) and
## nothing on the floor is named (the map is the backdrop then). The body, its collision and
## everything saved stay where they are.
var _placed: Dictionary[StringName, Array] = {}
## The figures a show turns where they stand (turn_actor()): actor id -> the yaw it faces.
var _turned: Dictionary[StringName, float] = {}
var placed_blend: float = 0.0
## The red marks over the heads of NPCs whose 2D body shows its AlertMark (进门一起上).
var alert_marks: Dictionary[StringName, Label3D] = {}
var objects: Dictionary[StringName, Node3D] = {}
## 战斗肢体 (DECISIONS「战斗肢体」): how far each figure has fallen senseless (0 up .. 1 down; it
## topples over the feel's fall_ms and rises as slowly), and each person's look as it was drawn,
## kept after it is gone: the one killed lies there in its own clothes.
var _falls: Dictionary[StringName, float] = {}
var _looks: Dictionary[StringName, Dictionary] = {}
## Corpse -> the way its body fell, when it was seen to fall: it lies so while it rots.
var _lay_facing: Dictionary[StringName, float] = {}
## Whose fall waits (hold_fall()): the rules fell a fighter the moment its round is worked out, the
## fight's show tells the blow that did it a little later, and the figure stands until then. One
## killed meanwhile has its body hidden (or gone): its figure stays where it stood (`_lingering`),
## falls once it is let go, and only then makes way for what lies there.
var fall_holds: Dictionary[StringName, bool] = {}
## Each lingering figure and how long it still lies there once it is down (its landing's dust is
## its own), before what lies there takes its place.
var _lingering: Dictionary[StringName, float] = {}
const LINGER_AFTER: float = 0.5
## The way each figure that fell so was turned: what lies there lies the same way.
var _fell_facing: Dictionary[StringName, float] = {}
var entrances: Dictionary[StringName, Dictionary] = {}
var shutters: Dictionary[StringName, Node3D] = {}
## A door look's `open` look, shown instead of the shut one while its door is open (the
## pawnshop's leaves swung back with their 当 still read from the street).
var opened: Dictionary[StringName, Node3D] = {}
## The bobbing triangle over every exit (owner's map rule 2): a passage's points out of
## its room, a door's away from the side the player stands on.
var arrows: Dictionary[StringName, Node3D] = {}
var _arrow_clock: float = 0.0
## The quest marker (任务系统; DECISIONS「任务系统」「箭头」): a vermilion arrow with a 「目标」
## label in place of the amber one over the way out that leads towards the tracked quest's
## target map (WorldRoute), or, on that map, a small red arrow turning over the head of the one
## the step is about (else over the target zone). Presentation only: it reads the quest state and
## the 2D map and changes nothing.
const QUEST_GLOW: String = "d9452c"
var quest_marker: Node3D
## What the marker was placed for ("" none): the target and the quest ledger's size.
var _quest_key: String = ""
## The follower apart the marker points to first (WorldLeftBehind.follower_goal(); DECISIONS
## 「尸体和走散的同伴」), looked for every APART_LOOK_MS, not every frame (it reads every map).
var _apart: MapAtlas.Goal
## What the player carries and wears (_way_key()), looked at as often.
var _carried: String = ""
var _apart_looked_ms: int = -1
const APART_LOOK_MS: int = 500
## The twinkling points over what does something but may not look it (DECISIONS「交互闪光点」).
var glints: VoxelGlints
var _built: bool = false
## _build() is going on over several frames behind the loading screen (DECISIONS「加载画面」).
var _building: bool = false
var _active: bool = false
var _old_modulate: Color = Color.WHITE
var _old_msaa: Viewport.MSAA = Viewport.MSAA_DISABLED
## The 画质 (GraphicsQuality.revision) this view last applied (DECISIONS「画质」).
var _quality_applied: int = -1
## The slow-frame hint's watch (GraphicsQualityHint) and the last frame's real time.
var _slow_watch: GraphicsQualityHint
## The level _slow_watch watches for (a change of 画质 starts it again).
var _slow_level: int = -1
var _frame_usec: int = 0
## The slow-frame hint on 高, and on 低 (where only the 分辨率 is left: in fullscreen it draws
## the map with fewer pixels, GodotWindowModeCapability._draw_picture()).
const SLOW_HINT_HIGH: String = "画面卡顿时，可以在「设置」里把「画质」调低；全屏时调低「分辨率」也会更流畅"
const SLOW_HINT_LOW: String = "画面仍然卡顿时，可以在「设置」里调低「分辨率」：全屏时画面会更流畅"
## A phone has no 分辨率 to lower (DECISIONS「手机画质」): on 高 the 画质 alone, on 低 nothing.
const SLOW_HINT_PHONE: String = "画面卡顿时，可以在「设置」里把「画质」调低"
var _target: Vector3
var _offset := Vector3(21.213203,26,21.213203)
var _view_yaw: float = VIEW_SIDE_ANGLE
var _turn_from: float = VIEW_SIDE_ANGLE
var _turn_elapsed: float = VIEW_ROTATION_SECONDS
var _cutaway_left: bool = false
var _last_player: Vector2 = Vector2.INF
## A scene's camera pans (DECISIONS「剧情演出」) and pans back to the player after it.
var _panning: bool = false
var _context_names: bool = false
## 状态挂在身上 (DECISIONS「战斗运功」): seconds till the figures' conditions are read again.
var _states_wait: float = 0.0
## 世界演出 (DECISIONS「世界演出」): the rain over this map and the small motions of things touched
## (a door's swing, a thing flying to the hand, a start, a wader's splash); made with the world,
## gone with it. Whether each door was open at the last look, who had its alert mark up, and
## where each walker last splashed.
var weather: VoxelWeather
var touches: VoxelTouches
var _door_open: Dictionary[StringName, bool] = {}
var _alerted: Dictionary[StringName, bool] = {}
var _wade_from: Dictionary[StringName, Vector3] = {}
var _last_running_foot: int = -1
var _last_glide_step: int = -1
var _ground_layer: TileMapLayer
## 主线场面 (DECISIONS「主线场面」): a key moment of the main story on this map, shown as it
## happens (VoxelStoryFx; made with the world on a map that has such a scene); seconds till the
## player's marks and who stands here are read again.
var story_fx: VoxelStoryFx
var _story_wait: float = 0.0
## 过场动作 (DECISIONS「过场动作」): what a scene's steps do and how its shots frame, shown off the
## map's staging (made with the first scene that shows something).
var staging_show: VoxelStaging
## The map was just shown (or its rain just made): the rain is as the sky is, at once.
var _weather_fresh: bool = true

func _ready() -> void:
	map = get_parent() as WorldMapController
	process_priority = -20
	_wide_zoom = device_rest_zoom()
	set_exploration_close(exploration_close, false)


## The camera's wide framing on this device.
static func device_rest_zoom() -> float:
	var percent: int = GameContent.catalog().pacing().feel.phone_view_percent
	if percent <= 0 or not (OS.has_feature("android") or OS.has_feature("ios")):
		return 1.0
	return clampf(percent / 100.0, 0.3, 1.0)

func _exit_tree() -> void:
	_deactivate()
	if _building:
		release_world()

## The language changed mid-game (Settings): the ways out read their names again.
func _notification(what: int) -> void:
	if what != NOTIFICATION_TRANSLATION_CHANGED:
		return
	for label: Label3D in _entrance_labels:
		if is_instance_valid(label):
			label.text = tr(String(label.get_meta(&"entrance_title", ""))) + "  ›"

func _process(delta: float) -> void:
	if map == null or map.player_body == null or not map.player_body.player_controlled:
		_deactivate()
		return
	if not _built:
		if _building:
			geometry.next_slice.emit()
		else:
			_build()
		if not _built:
			return
	for stone: SlidingStone in geometry.wilds.sliders:
		stone.advance(map, delta if _active else 0.0)
	var arriving := not _active
	if arriving:
		_activate()
	if _quality_applied != GraphicsQuality.revision:
		_apply_quality()
	_watch_frames()
	_advance_view_rotation(delta)
	# SceneTree normally ticks tweens after _process. Step the paused exploration
	# tween here so picking, nameplates and the 2D projection use this frame's lens.
	if _zoom_tween != null and _zoom_tween.is_valid() and not _zoom_tween.is_running():
		if not _zoom_tween.custom_step(delta):
			_zoom_tween.kill()
	_advance_scenic(delta)
	_follow(delta)
	_open_roofs()
	_sync_actors(delta)
	for board: VoxelLife.FishBoard in geometry.life.fish_boards:
		board.advance(delta, VoxelMapGeometry.point(map.player_body.global_position))
	for game: VoxelLife.Dice in geometry.life.dice_games:
		game.advance(delta, actors, map.player_body.character_id, not placing() and not fight_has_stage())
	for animal: VoxelMapGeometry.Critter in geometry.critters:
		animal.observer = map.player_body.global_position
	_traffic.sync(world, map, _detail_bounds)
	if map.traffic.book != null:
		_traffic.show(actors, map.traffic, map.session.combat_encounter_coordinator().has_active_encounter())
	_sync_states(delta)
	_sync_objects()
	_sync_staging(delta)
	_sync_words()
	geometry.sync_passages(map)
	_reveal_entrances(arriving)
	_bob_arrows(delta)
	_sync_quest_marker()
	_sync_glints(delta)
	_update_occlusion()
	_sync_light()
	lighting.advance(delta,VoxelMapGeometry.point(map.player_body.global_position))
	if _tone != null:
		_tone.sync(lighting, camera, _stage_blend)
	geometry.water.set_dusk(lighting.weights["dusk"])
	_sync_wind(delta)
	geometry.water.set_breeze(wind, lighting.amount)
	if _street_life != null:
		_street_life.advance(delta, self, _traffic.models)
	_shade_street()
	if geometry.outside != null:
		geometry.outside.advance(delta,_target.lerp(_stage_target,_stage_blend) if _stage_blend > 0.0 else _target,camera,lighting.environment.background_color,wind.direction,wind.strength)
	_sync_weather(delta)
	if geometry.wet != null:
		geometry.water.set_weather(geometry.wet.amount)
	if _canopy != null:
		_canopy.update_light(lighting, wind, staged)
	_sync_story(delta)
	if geometry.foliage != null:
		geometry.foliage.advance(delta, _plant_contacts())
	geometry.ambience.night = lighting.amount
	geometry.ambience.camera = camera
	geometry.ambience.lamp_shadows = lighting.lamp_shadow_count() > 0
	geometry.ambience.observer = map.player_body.global_position
	geometry.ambience.light_liquids(lighting.carried)
	geometry.ambience.advance(delta, lighting.weights["dawn"], weather.amount if weather != null else 0.0)

## 画质 (DECISIONS「画质」): what this view holds of it — the viewport's MSAA, the sun shadow's
## splits, how many lamps cast, the lights' halo by night, the wet ground's pools and streaks.
## The renderer's own part GraphicsQuality.apply() has set.
func _apply_quality() -> void:
	_quality_applied = GraphicsQuality.revision
	if is_instance_valid(weather):
		weather.queue_free()
		weather = null
	lighting.lamp_shadow_limit = GraphicsQuality.lamp_shadows()
	lighting.lamp_light_limit = GraphicsQuality.lamp_lights()
	lighting.halo = GraphicsQuality.night_halo()
	if geometry.wet != null:
		geometry.wet.mirror = GraphicsQuality.wet_reflections()
	occlusion.plain_when_clear = GraphicsQuality.plain_occluders()
	if lighting.sun != null:
		lighting.sun.directional_shadow_mode = GraphicsQuality.sun_shadow_mode()
		lighting.sun.directional_shadow_max_distance = GraphicsQuality.sun_shadow_distance()
	if _active:
		get_viewport().msaa_3d = GraphicsQuality.msaa()

## DECISIONS「画质」: a run of slow seconds (real time, not the game's; GraphicsQualityHint) says
## that 画质 can go lower and the 分辨率 too (on 高, once ever), or, already on 低, that the
## 分辨率 is what is left (once a run). Never in a headless run.
func _watch_frames() -> void:
	var now: int = Time.get_ticks_usec()
	var real: float = 0.0 if _frame_usec == 0 else float(now-_frame_usec)/1000000.0
	_frame_usec = now
	var due: int = GraphicsQuality.slow_hint_due()
	if GraphicsQuality.phone and due == GraphicsQuality.Value.LOW:
		due = -1
	if due < 0 or map.session == null or DisplayServer.get_name() == "headless":
		return
	if _slow_watch == null or _slow_level != due:
		_slow_watch = GraphicsQualityHint.new()
		_slow_level = due
	if _slow_watch.advance(real):
		map.session.shared_ui().toasts().push(tr(SLOW_HINT_PHONE if GraphicsQuality.phone else SLOW_HINT_HIGH if due == GraphicsQuality.Value.HIGH else SLOW_HINT_LOW))
		GraphicsQuality.note_slow_hint_told()

## 第十章 A (DECISIONS「风」): a map's guiding wind (WorldMapWinds) shown: the long grass leans along
## it, hard in a gust, upright in the calm, wild when it veers; the dust that follows it drifts. The
## direction eases round (presentation only; the rule is the 2D map's).
func _sync_wind(delta: float) -> void:
	var guided: bool = map.winds.wind() != null
	if guided:
		var target: Vector2 = map.winds.vector()
		if map.winds.gusty():
			target = target.rotated(sin(Time.get_ticks_msec()/180.0)*1.2)
		_wind_shown = _wind_shown.lerp(target, clampf(delta*1.6, 0.0, 1.0))
		geometry.ambience.guiding_wind = _wind_shown
	# The map's own air (VoxelWind), the guiding wind where there is one: the crowns stir on it, the
	# grass bends to it, the trees shed their leaves into it, what hangs swings and smoke leans.
	wind.indoor = geometry.indoor
	wind.advance(delta, _wind_shown, guided and map.winds.gusty(), clampf(float(_sky_level())/4.0, 0.0, 1.0))
	if not guided and geometry.flora.has("prevailing"):
		geometry.ambience.guiding_wind = wind.direction*wind.strength
	occlusion.set_wind(wind.clock, wind.strength, wind.direction)
	geometry.ambience.wind_blow = wind.strength
	geometry.ambience.wind_heading = wind.direction
	if geometry.foliage != null and geometry.foliage.material != null:
		if guided:
			var strength: float = _wind_shown.length()
			geometry.foliage.material.set_shader_parameter("gust", 0.05 + strength*(1.3 if map.winds.gusty() else 0.9))
			if strength > 0.05:
				geometry.foliage.material.set_shader_parameter("gust_dir", _wind_shown.normalized())
		else:
			geometry.foliage.material.set_shader_parameter("gust", maxf(geometry.foliage.gust, wind.strength*0.7))
			geometry.foliage.material.set_shader_parameter("gust_dir", wind.direction)
	if geometry.leaf_fall != null and GameContent.catalog().pacing().feel.world_fx_seconds > 0.0:
		geometry.leaf_fall.advance(delta, wind, _target)
		if geometry.drifts != null:
			var foot := VoxelMapGeometry.point(map.player_body.global_position)
			geometry.drifts.advance(delta, foot, wind, geometry.wet.amount if geometry.wet != null else 0.0)

## The frame the view holds the light at (a held one, else the layout's `hold`), "" when it
## follows the hour; the sounds go with the picture.
func shown_frame() -> String:
	return held_frame if not held_frame.is_empty() else String(layout.get("hold",{}).get("frame",""))


## The sky's level the view shows, 0 clear .. 4 its darkest: a held one, the layout's, else the
## session's.
func shown_sky_level() -> int:
	return _sky_level()


func _sky_level() -> int:
	var hold: Dictionary = layout.get("hold",{})
	var level: int = held_cloud if held_cloud >= 0 else int(hold.get("cloud",-1))
	if level < 0:
		level = map.session.sky_level() if map.session != null else 0
	return level


## With the feel's map_loading_slice_ms this goes on over several frames, the session held and
## the loading screen over it; otherwise it is over when it returns. Either way the same world.
func _build() -> void:
	var slice: float = GameContent.catalog().pacing().feel.map_loading_slice_seconds
	var covered: bool = slice > 0.0 and map.session != null
	_building = covered
	if covered:
		map.session.set_world_building(true)
	layout = JSON.parse_string(FileAccess.get_file_as_string(layout_path))
	layout["flora"] = VoxelMapGeometry.merge_flora(_region_file("flora.json"),layout.get("flora",{}))
	_judge_config_props()
	world = Node3D.new()
	world.name = "VoxelWorld"
	add_child(world)
	geometry = VoxelMapGeometry.new()
	geometry.slice_usec = map.session.world_building_slice_usec() if covered else 0
	world.add_child(geometry)
	# The screen goes dark first: the first long piece of work comes after a frame of it.
	await geometry.breathe(true)
	await geometry.make(map,layout)
	occlusion.finish = geometry.finish
	geometry.set_view_side(_cutaway_left)
	camera = Camera3D.new()
	# This camera is already smoothed in _process; engine physics interpolation would
	# interpolate its first projection from a stale transform during map handoff.
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera_base_size = float(layout.get("camera_size",24.0))
	_zoom_shown = _zoom
	camera.size = _camera_base_size*_zoom_shown*_nudge
	camera.near = 0.1
	camera.far = 160.0
	_focus(1.0 if exploration_close else 0.0)
	world.add_child(camera)
	camera.position = _offset
	camera.look_at(Vector3.ZERO,Vector3.UP)
	_make_entrances()
	_make_shutters()
	await geometry.breathe()
	for entry: Dictionary in geometry.occluders:
		occlusion.register(entry["node"])
		await geometry.breathe()
	# A cutaway opens the view, not a hole in the shade over the seats.
	# Keep the static shadow copies on the frame, outside the lifted roof.
	for entry: Dictionary in geometry.cutaway_roofs:
		var roof: Node3D = entry["node"]
		if entry.has("enclosure"):
			# The moving smoke needs its own translucent material. Add it
			# after registering the solid roof with the occlusion shader.
			var vent := roof.get_node_or_null(^"Vent") as Node3D
			if vent != null:
				geometry.ambience.smoke(vent, Vector3.ZERO, "b4a99e", 7, 0.22)
			continue
		for shadow: GeometryInstance3D in roof.find_children("*","GeometryInstance3D",true,false):
			if shadow.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				shadow.reparent(roof.get_parent(),true)
	for shutter: Node3D in shutters.values()+opened.values():
		occlusion.register(shutter, true)
	for stair: Node3D in geometry.fixtures.stairs.values():
		occlusion.register(stair, true)
	if layout.has("street_life"):
		var street: Dictionary = layout["street_life"]
		var district: WorldPhysicalZoneArea2D = map.physical_zone(StringName(street["zone"]))
		if district != null:
			# Dress approaching figures well before they enter the frame.
			var roads: Dictionary = street.get("roads", {})
			var extent := district.global_rect()
			var approach := float(street.get("approach", 320))
			# Only use tighter cutaways around the crowd watching the performance.
			_performance_bounds = extent.grow(approach)
			for zone_id: String in roads.get("clearings", []):
				var lane := map.physical_zone(StringName(zone_id))
				if lane != null:
					extent = extent.merge(lane.global_rect())
			_detail_bounds = extent.grow(approach)
			if geometry.wet != null and street.has("pool_margin"):
				geometry.wet.reflect_street(world, extent.grow(float(street["pool_margin"])))
			if street.has("dapple"):
				_build_shade(district.global_rect().get_center(), float(street["dapple"]), roads)
			_street_life = StreetLife.new()
			world.add_child(_street_life)
			_street_life.build(street)
			occlusion.register(_street_life, true)
	elif layout.has("sunbreaks"):
		var light: Dictionary = layout["sunbreaks"]
		var r: Array = light["rect"]
		_detail_bounds = Rect2(r[0], r[1], r[2]-r[0], r[3]-r[1])
		if geometry.wet != null and float(light.get("stone_wear", 0.0)) > 0.0:
			geometry.wet.reflect_street(world, _detail_bounds)
		_build_shade(_detail_bounds.get_center(), float(light["amount"]), light)
	# The crowns that hide nobody stir in the wind too.
	occlusion.stir(geometry)
	# One clock for the grass and the crowns (a world built again starts where the wind is), so the
	# wave that bends the one bends the other.
	if geometry.foliage != null:
		geometry.foliage.clock = wind.clock
	var heading: Array = geometry.flora.get("prevailing", [])
	var prevailing: Vector2 = VoxelWind.PREVAILING if heading.is_empty() else Vector2(heading[0], heading[1]).normalized()
	if prevailing != wind.prevailing:
		wind.prevailing = prevailing
		wind.direction = prevailing
	# A world built again after a release has a new VoxelOcclusion: the 画质's part again.
	occlusion.plain_when_clear = GraphicsQuality.plain_occluders()
	if geometry.foliage != null:
		occlusion.share_show(geometry.foliage.material)
	await geometry.breathe()
	var indoor: bool = layout.get("indoor",false)
	lighting.build(world, occlusion, indoor, VoxelLighting.merge_profile(_region_light(indoor), layout.get("light", {})), layout.get("finish", {}))
	lighting.open_air = geometry.open_air
	if geometry.finish != null and (layout["finish"]["style"] != "clear" or geometry.finish.has_local_style()):
		_tone = VoxelSceneTone.new(geometry.finish, indoor and not layout.get("courtyard", false), float(layout["finish"].get("haze_scale", 1.0)))
		add_child(_tone)
	_sync_light(true)
	if layout.has("canopy_light"):
		_canopy = CanopyLight.new()
		_canopy.build(layout["canopy_light"])
		world.add_child(_canopy)
		_canopy.update_light(lighting, wind, staged)
	if geometry.wet != null:
		geometry.wet.gather(world,lighting.lamps,lighting.carried)
	# The figures of everyone here, under the loading screen too: made on the first frame shown,
	# a town's dozens of them stalled it (a phone's for seconds). Hidden until that frame, which
	# shows each as first seen (one lying is down already, VoxelPerson).
	for body: WorldCharacterBody2D in _bodies():
		if not actors.has(body.character_id):
			_make_actor(body)
			actors[body.character_id].visible = false
			await geometry.breathe()
	# The phone's plain occluders find who is behind what by a grid for the camera's angle.
	if occlusion.plain_when_clear and camera != null:
		occlusion.prepare(camera)
	_built = true
	_building = false
	# Also judge visual variants carried by one permanent furnishing on initial entry.
	if not geometry.staged_props.is_empty():
		restage()
	if covered:
		map.session.set_world_building(false)

## Frees the built world (the session keeps only the last `voxel_worlds_kept` maps' worlds,
## DECISIONS「固定俯视体素地图」): every 3D node, the occlusion materials and the lights go;
## the chosen side, the held frame and the camera's yaw stay. Nothing of the 2D map, its
## bodies or the save changes. The next _process() on this map builds it again as at first.
## A build under way stops with it (the map left the tree meanwhile): it waits on the geometry,
## which goes too, and the next _process() here begins again.
## The config's own staged props (DECISIONS「舞台道具」) judged against the player before the build.
func _judge_config_props() -> void:
	if map == null or map.session == null or map.session.player_runtime() == null:
		return
	var session: WorldSessionController = map.session
	var player: WorldPlayerRuntimeState = session.player_runtime() as WorldPlayerRuntimeState
	for prop: Dictionary in layout.get("props",[]):
		if WorldStoryPresence.is_staged_look(prop):
			prop["staged_off"] = not WorldStoryPresence.look_on_stage(prop,player,session.player_held_item_ids(),session.player_worn_item_ids(),session.day_phase_id())

## The stage judged again (WorldStoryPresence.stage()): each staged prop shown or hidden as it now stands.
## While a scene's 主线场面 is still to play the props stay as they were (WorldMapStaging.props_wait():
## the black flame comes with the moment that shows it); the staging asks again then.
func restage() -> void:
	if not _built or geometry == null or map == null or map.session == null or map.session.player_runtime() == null:
		return
	if map.staging != null and map.staging.props_wait():
		return
	var session: WorldSessionController = map.session
	var player: WorldPlayerRuntimeState = session.player_runtime() as WorldPlayerRuntimeState
	for entry: Dictionary in geometry.staged_props:
		(entry["node"] as Node3D).visible = WorldStoryPresence.look_on_stage(entry["look"],player,session.player_held_item_ids(),session.player_worn_item_ids(),session.day_phase_id())

## Whether a voxel world stands here or is being built (release_world() lets it go).
func holds_world() -> bool:
	return _built or _building


func release_world() -> void:
	if not _built and not _building:
		return
	if _building:
		_building = false
		map.session.set_world_building(false)
	_deactivate()
	actors.clear()
	_traffic.models.clear()
	_street_life = null
	_shade = null
	_canopy = null
	_detail_bounds = Rect2()
	_performance_bounds = Rect2()
	_falls.clear()
	fall_holds.clear()
	_lingering.clear()
	_fell_facing.clear()
	_looks.clear()
	_lay_facing.clear()
	labels.clear()
	alert_marks.clear()
	objects.clear()
	entrances.clear()
	shutters.clear()
	opened.clear()
	arrows.clear()
	if quest_marker != null:
		quest_marker.queue_free()
	quest_marker = null
	_quest_key = ""
	if glints != null:
		glints.queue_free()
	glints = null
	occlusion = VoxelOcclusion.new()
	if _tone != null:
		_tone.queue_free()
		_tone = null
	lighting.release()
	# The next build makes a new sun (four splits by default): 画质 is applied to it again.
	_quality_applied = -1
	geometry = null
	_focus_layer = null
	_focus_amount = 0.0
	camera = null
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_zoom = rest_zoom
	if _stage_tween != null and _stage_tween.is_valid():
		_stage_tween.kill()
	staged = false
	stage_quiet = false
	_stage_blend = 0.0
	nudge(1.0)
	_view_height = VIEW_HEIGHT
	release_placed()
	remove_child(world)
	world.queue_free()
	world = null
	layout = {}
	_last_player = Vector2.INF
	_built = false
	_door_open.clear()
	_alerted.clear()
	_wade_from.clear()
	_last_running_foot = -1
	_last_glide_step = -1
	_ground_layer = null

## A region-wide default beside the map's config (data/<region>/voxel/<name>); {} without one.
func _region_file(name: String) -> Dictionary:
	var path: String = layout_path.get_base_dir().path_join(name)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}

## The region's default light (data/<region>/voxel/light.json, DECISIONS「昼夜」): its
## "outdoor" or "indoor" section, under the layout's own `light`.
func _region_light(indoor: bool) -> Dictionary:
	var section: Variant = _region_file("light.json").get("indoor" if indoor else "outdoor",{})
	return section if section is Dictionary else {}

## Where the light comes from: a held frame, else the 昼夜 setting (一直白天 / 一直夜晚),
## else the session's DayClock.
func _sync_light(immediate: bool = false) -> void:
	var hold: Dictionary = layout.get("hold",{})
	var frame: String = held_frame if not held_frame.is_empty() else String(hold.get("frame",""))
	if not frame.is_empty():
		lighting.set_frame(frame,immediate)
	elif DayNightPreference.mode == DayNightPreference.Value.DAY:
		lighting.set_frame("day",immediate)
	elif DayNightPreference.mode == DayNightPreference.Value.NIGHT:
		lighting.set_frame("night",immediate)
	elif map != null and map.session != null:
		lighting.set_time(map.session.day_clock().day_minutes() if shown_minutes < 0.0 else shown_minutes,immediate)
	else:
		lighting.set_frame("day",immediate)
	# The cloud (DECISIONS「天气」) is the world's whatever the setting holds the hour at.
	var cloud: int = held_cloud if held_cloud >= 0 else int(hold.get("cloud",-1))
	if cloud >= 0:
		lighting.set_cloud_level(cloud,immediate)
	elif map != null and map.session != null:
		lighting.set_cloud_level(map.session.sky_level(),immediate)
	else:
		lighting.set_cloud_level(0,immediate)
	if immediate and _tone != null:
		_tone.sync(lighting, camera, _stage_blend)

func _activate() -> void:
	# 主线场面: what is true as the map is shown happened before the player's eyes were here.
	if is_instance_valid(story_fx):
		story_fx.reset()
	# 世界演出: a world kept while the player was away takes the doors and the sky as they are now
	# (a door changed meanwhile does not swing as the map is shown, nor the rain fade).
	_door_open.clear()
	_weather_fresh = true
	_old_modulate = map.modulate
	map.modulate.a = 0.0
	_old_msaa = get_viewport().msaa_3d
	get_viewport().msaa_3d = GraphicsQuality.msaa()
	(map.player_body.get_node("Camera2D") as Camera2D).enabled = false
	world.visible = true
	if _tone != null:
		_tone.show()
	camera.current = true
	_target = VoxelMapGeometry.point(map.player_body.global_position,0.7)
	_active = true
	map.projected_view = true
	set_view_side(left_view,true)

func _update_movement_basis() -> void:
	var right := Vector2(camera.basis.x.x,camera.basis.x.z).normalized()
	var down := Vector2(camera.basis.z.x,camera.basis.z.z).normalized()
	map.player_body.movement_basis = Transform2D(right,down,Vector2.ZERO)

func _deactivate() -> void:
	if not _active:
		return
	_end_scenic()
	_active = false
	_slow_watch = null
	_frame_usec = 0
	map.projected_view = false
	map.modulate = _old_modulate
	map.player_body.movement_basis = Transform2D.IDENTITY
	world.visible = false
	if _tone != null:
		_tone.hide()
	if is_instance_valid(staging_show):
		staging_show.silence()
	# Leaving by a passage removes the map: its camera has left the tree before this
	# view's _exit_tree, so restore unless another map's 3D view already took over.
	var viewport: Viewport = get_viewport()
	var other: Camera3D = null if viewport == null else viewport.get_camera_3d()
	if viewport != null and (other == null or other == camera):
		if camera.is_inside_tree():
			camera.current = false
		viewport.canvas_transform = Transform2D.IDENTITY
		viewport.msaa_3d = _old_msaa

## Holds `frame` (DayPhaseDefinition.FRAMES) whatever the clock and setting say; "" lets go.
## For suites and kits: the game's own light follows the 昼夜 setting.
func set_frame(frame: String, immediate: bool = false) -> void:
	held_frame = frame
	if _built:
		_sync_light(immediate)

## Day or night held (the older two-frame call).
func set_night(enabled: bool, immediate: bool = false) -> void:
	set_frame("night" if enabled else "day",immediate)

## Holds the cloud at `level` (SkyState's 0 .. 4) whatever the session's sky says; -1 lets go.
## For kits: the game's own cloud follows the session.
func set_cloud(level: int, immediate: bool = false) -> void:
	held_cloud = level
	if _built:
		_sync_light(immediate)

## Orbit between two fixed angles, sharing the same height and distance to the player.
## Nothing in the map, reach, collision or saved location rotates with the camera.
func set_view_side(left: bool, immediate: bool = false) -> void:
	left_view = left
	_turn_from = _view_yaw
	_turn_elapsed = 0.0
	# A new/reactivated map inherits the chosen side without replaying a stale turn.
	if immediate or not _active:
		_advance_view_rotation(VIEW_ROTATION_SECONDS)
		if _active:
			_follow(0.0)
			_update_occlusion()

func _advance_view_rotation(delta: float) -> void:
	if _turn_elapsed>=VIEW_ROTATION_SECONDS:
		return
	_turn_elapsed = minf(_turn_elapsed+delta,VIEW_ROTATION_SECONDS)
	var progress: float = smoothstep(0.0,1.0,_turn_elapsed/VIEW_ROTATION_SECONDS)
	_view_yaw = lerpf(_turn_from,-VIEW_SIDE_ANGLE if left_view else VIEW_SIDE_ANGLE,progress)
	_offset = Vector3(sin(_view_yaw)*VIEW_RADIUS,_view_height,cos(_view_yaw)*VIEW_RADIUS)
	# Swap the cutaway when the camera crosses the centre, not when the button is hit.
	var near_left: bool = _view_yaw<0.0
	if near_left!=_cutaway_left:
		_cutaway_left = near_left
		if _built:
			geometry.set_view_side(near_left)

## One slow arc to either side of the ordinary angle keeps the cutaway on
## the same side. A shot or battle takes over at once, even during the pullback.
func _advance_scenic(delta: float) -> void:
	var spot := map.scenic_rest
	if spot == null and _seated == null and _scenic_progress == 0.0:
		return
	if staged or placing() or map.scene_running() or _outlook_box != null or not map.staging.shot_frame().is_empty():
		_end_scenic()
		return
	if spot != null and not is_instance_valid(_seated):
		var actor: Node3D = actors.get(map.player_body.character_id)
		if actor == null or not actor.get_child(0) is Person:
			return
		_seated = actor.get_child(0) as Person
		_seated.meditate(true)
		if _drift == null and GameContent.catalog().pacing().feel.world_fx_seconds > 0.0:
			_drift = ScenicDrift.new()
			world.add_child(_drift)
		if _drift != null:
			_drift.position = actor.position
	elif spot == null and is_instance_valid(_seated):
		_seated.meditate(false)
		_seated = null
	_scenic_clock += delta
	if spot != null:
		_scenic_progress = move_toward(_scenic_progress, 1.0, delta / 1.5)
	else:
		_scenic_progress = move_toward(_scenic_progress, 0.0, delta / 0.55)
		if _scenic_progress == 0.0:
			_end_scenic()
			return
	_scenic_lens(smoothstep(0.0, 1.0, _scenic_progress))
	if _drift != null:
		# Even a long sit can see dusk. Fade from petals to fireflies with the
		# light actually shown, including the player's day/night setting.
		var kind := _drift_kind
		if spot != null:
			kind = spot.night_drift if lighting.amount >= 0.5 and not spot.night_drift.is_empty() else spot.drift
		_drift_gain = move_toward(_drift_gain, 1.0 if kind == _drift_kind else 0.0, delta)
		if kind != _drift_kind and _drift_gain == 0.0:
			if _drift_kind.is_empty():
				_drift_gain = 1.0
			_drift_kind = kind
			_drift.setup(kind)
		_drift.advance(delta, _scenic_mix * _drift_gain)


func _scenic_lens(amount: float) -> void:
	if amount != _scenic_mix:
		_scenic_mix = amount
		_show_zoom(_zoom_shown)
		_focus(_focus_amount)


func _end_scenic() -> void:
	if is_instance_valid(_seated):
		_seated.meditate(false)
	_seated = null
	if is_instance_valid(_drift):
		_drift.visible = false
		_drift.queue_free()
	_drift = null
	_drift_kind = ""
	_drift_gain = 0.0
	_scenic_clock = 0.0
	_scenic_progress = 0.0
	_scenic_lens(0.0)


func _follow(delta: float) -> void:
	# Large changes are placements/arrivals; never pan across the whole map after restore.
	# A scene's camera pans to whoever speaks and back to the player once it is over.
	var at: Vector2 = map.view_anchor()
	var wanted: Vector3 = VoxelMapGeometry.point(at,0.7)
	if map.scene_running():
		_panning = true
	if map.scene_running() and not staged and not placing() and is_instance_valid(staging_show) and staging_show.motion.focus.is_finite():
		var motion: VoxelSceneMotion = staging_show.motion
		_target = _target.lerp(motion.focus, 1.0 - exp(-delta * (42.0 if motion.impact > 0.0 else 9.0)))
	elif _panning:
		_target = _target.lerp(wanted,1.0-exp(-delta*5.0))
		if not map.scene_running() and _target.distance_to(wanted)<0.3:
			_panning = false
	elif not _last_player.is_finite() or at.distance_to(_last_player)>96:
		_target = wanted
	else:
		_target = _target.lerp(wanted,1.0-exp(-delta*8.0))
	_last_player = at
	_offset.y = _view_height
	var looked: Vector3 = _target.lerp(_stage_target,_stage_blend) if _stage_blend > 0.0 else _target
	looked += _nudge_offset
	var offset := _offset
	if _scenic_mix > 0.0:
		# Leave room for the skyline above the seated figure. Keep the focus
		# plane on the player even though the framing looks a little higher.
		looked.y += 0.85 * _scenic_mix
		offset.y = lerpf(offset.y, 20.0, _scenic_mix)
		offset = offset.rotated(Vector3.UP, 0.24 * sin(_scenic_clock * 0.18) * _scenic_mix)
	camera.position = looked+offset
	camera.look_at(looked,Vector3.UP)
	if _shake_amount > 0.0:
		_shake_age += delta
		camera.position += shake_offset()
		if _shake_age >= _shake_seconds:
			_shake_amount = 0.0
	camera.position = on_pixels(camera.position)
	if _focus_layer != null and _focus_layer.visible:
		# The camera trails a runner. Keep focus on the person, not the smoothed centre.
		var depth: float = camera.basis.z.dot(camera.position - wanted)
		(_focus_layer.material_override as ShaderMaterial).set_shader_parameter("focus_depth", depth)
	_update_movement_basis()
	# Reproject on resize; orientation stays fixed between explicit side switches.
	var zero: Vector2 = camera.unproject_position(Vector3.ZERO)
	var projection := Transform2D(
		camera.unproject_position(Vector3.RIGHT/VoxelMapGeometry.UNIT)-zero,
		camera.unproject_position(Vector3.BACK/VoxelMapGeometry.UNIT)-zero,zero)
	# A minimized/new viewport can briefly have no projectable area. Keep the last
	# valid transform rather than hand the UI an uninvertible canvas for that frame.
	if absf(projection.determinant())<0.000001:
		return
	map.view_ground = projection
	map.view_up = camera.unproject_position(Vector3.UP/VoxelMapGeometry.UNIT)-zero
	get_viewport().canvas_transform = map.view_ground

## `at` (the camera's place, turned as it is) moved across the screen onto the picture's pixel
## grid: the camera eases after the player, and an orthographic view moved by part of a pixel
## draws every small thing (a pebble, a petal, a rut's edge) a little differently each frame, so
## the ground shimmers while the camera moves and settles only when it stops (owner, 2026-11-12:
## the forest path). Moved by whole pixels, the picture only shifts: nothing in it changes.
## `lines`: the picture's height in pixels (picture_lines()).
func on_pixels(at: Vector3, lines: float = picture_lines()) -> Vector3:
	if camera == null or camera.projection != Camera3D.PROJECTION_ORTHOGONAL or lines < 1.0 or camera.size <= 0.0:
		return at
	var pixel: float = camera.size/lines
	var right: Vector3 = camera.basis.x.normalized()
	var up: Vector3 = camera.basis.y.normalized()
	var across: float = at.dot(right)
	var rise: float = at.dot(up)
	return at+right*(roundf(across/pixel)*pixel-across)+up*(roundf(rise/pixel)*pixel-rise)

## How many pixels high the 3D picture is drawn (the window's, times the 3D scale); 0 where none is
## drawn (headless: a stand-in texture of a few pixels).
func picture_lines() -> float:
	var viewport: Viewport = get_viewport() if is_inside_tree() else null
	if viewport == null or DisplayServer.get_name() == "headless":
		return 0.0
	return float(viewport.get_texture().get_size().y)*viewport.scaling_3d_scale

## The nearest the camera pushes in: this many units of the world down the screen (战斗观感 B: a
## duel fills the screen on a town's wide map as in a small room — a share of the layout's size
## would leave them small on the wide one).
const MIN_SIZE: float = 3.6

## Choosing the same stop with the wheel must not restart a push. On a map handoff
## the new view takes the stop immediately, even if its 3D world has yet to build.
func set_exploration_close(close: bool, animated: bool = true) -> void:
	if animated and close == exploration_close:
		return
	exploration_close = close
	rest_zoom = _wide_zoom / CLOSE_SCALE if close else _wide_zoom
	if camera != null and (staged or placing() or _outlook_box != null or not map.staging.shot_frame().is_empty()):
		return
	_frame_at(rest_zoom, ZOOM_SECONDS if animated else 0.0, true)


## Allocate on the first push-in. With the wide lens the pass is entirely off.
func _focus(ordinary: float) -> void:
	_focus_amount = ordinary
	var amount := lerpf(ordinary, 0.85, _scenic_mix)
	if _focus_layer == null:
		if amount <= 0.0:
			return
		_focus_layer = MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(2.0, 2.0)
		_focus_layer.mesh = quad
		_focus_layer.extra_cull_margin = 16384.0
		_focus_layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lens := ShaderMaterial.new()
		lens.shader = FOCUS_SHADER
		lens.render_priority = Material.RENDER_PRIORITY_MIN
		lens.set_shader_parameter("focus_depth", Vector2(VIEW_RADIUS, VIEW_HEIGHT).length())
		_focus_layer.material_override = lens
		world.add_child(_focus_layer)
	_focus_layer.visible = amount > 0.0
	(_focus_layer.material_override as ShaderMaterial).set_shader_parameter("amount", amount)

## 战斗拍数 C: the camera pushes in to `factor` of the layout's size (below 1: nearer) over
## `seconds` (0: at once); rest_zoom brings it back. The ground's projection follows in _follow().
func set_zoom(factor: float, seconds: float = 0.0) -> void:
	_frame_at(clampf(factor,minf(MIN_SIZE/maxf(_camera_base_size,0.001),1.0),1.0), seconds)


## The page holds world time. Either reading it through or leaving early restores the lens.
var _outlook_box: WorldDialogueBox


func look_out(share: float, box: WorldDialogueBox) -> void:
	if _outlook_box != null:
		_end_outlook()
	_outlook_box = box
	box.read_out.connect(_end_outlook)
	box.closed_unread.connect(_end_outlook)
	_frame_at(share, 0.75)


func _end_outlook(_teller: StringName = &"") -> void:
	_outlook_box.read_out.disconnect(_end_outlook)
	_outlook_box.closed_unread.disconnect(_end_outlook)
	_outlook_box = null
	set_zoom(rest_zoom, 0.45)


func _frame_at(factor: float, seconds: float, exploring: bool = false) -> void:
	if not exploring and _scenic_progress > 0.0:
		_end_scenic()
	_zoom = factor
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	if camera == null:
		return
	# A fight (including its impact nudges) or a scripted close-up owns its own lens.
	var blur := 1.0 if exploration_close and not staged and is_equal_approx(factor, rest_zoom) else 0.0
	if seconds <= 0.0:
		_show_zoom(_zoom)
		_focus(blur)
		return
	_zoom_tween = create_tween()
	if exploring:
		_zoom_tween.pause()
	_zoom_tween.set_parallel().set_ease(Tween.EASE_IN_OUT if exploring else Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_zoom_tween.tween_method(_show_zoom,_zoom_shown,_zoom,seconds)
	if not is_equal_approx(_focus_amount, blur):
		_zoom_tween.tween_method(_focus, _focus_amount, blur, seconds)

func _show_zoom(shown: float) -> void:
	_zoom_shown = shown
	if camera != null:
		var ordinary := _camera_base_size * _zoom_shown * _nudge
		camera.size = lerpf(ordinary, minf(8.4, ordinary * 0.82), _scenic_mix)

## 战斗观感 B: the camera in to `share` of whatever size it is given (1: no nudge) over `seconds`
## (0: at once) — a blow's punch-in, a special's push; set_zoom() and stage() go on under it.
## In an orthographic view, shifting the camera the same fraction of the way to the pivot
## keeps that point in place on screen as the picture grows. In particular the fighter at
## the far side of a crowded formation stays visible. The opening still owns the frame.
func nudge(share: float, seconds: float = 0.0, pivot: Vector3 = Vector3.INF) -> void:
	if _nudge_tween != null and _nudge_tween.is_valid():
		_nudge_tween.kill()
	var to: float = clampf(share,0.3,1.0)
	var shift := Vector3.ZERO
	if staged and pivot.is_finite():
		shift = (pivot - _stage_target) * (1.0 - to)
	if seconds <= 0.0 or camera == null or not is_inside_tree():
		_nudge_offset = shift
		_show_nudge(to)
		return
	_nudge_tween = create_tween().set_parallel(true)
	_nudge_tween.tween_property(self, "_nudge_offset", shift, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_nudge_tween.tween_method(_show_nudge,_nudge,to,seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

func _show_nudge(share: float) -> void:
	_nudge = share
	_show_zoom(_zoom_shown)

## 战斗观感 B: the camera shaken — thrown `amount` units of the world along `way` (on the screen:
## x right, y up) and swinging back to rest over `seconds`. The picture only.
func shake(amount: float, seconds: float, way: Vector2 = Vector2.RIGHT) -> void:
	if amount <= 0.0 or seconds <= 0.0:
		_shake_amount = 0.0
		return
	_shake_amount = amount
	_shake_seconds = seconds
	_shake_age = 0.0
	_shake_way = way.normalized() if way.length() > 0.01 else Vector2.RIGHT

## Where the shake holds the camera off its place now (zero: still).
func shake_offset() -> Vector3:
	if _shake_amount <= 0.0 or _shake_seconds <= 0.0 or camera == null:
		return Vector3.ZERO
	var t: float = clampf(_shake_age/_shake_seconds,0.0,1.0)
	var swing: float = _shake_amount*pow(1.0-t,2.0)*cos(t*TAU*SHAKE_SWINGS)
	# Mostly the way the blow went, a third as much across it.
	var across: float = _shake_amount*0.35*pow(1.0-t,2.0)*sin(t*TAU*SHAKE_SWINGS*1.7)
	var right: Vector3 = camera.basis.x.normalized()
	var up: Vector3 = camera.basis.y.normalized()
	return (right*_shake_way.x+up*_shake_way.y)*swing+(right*-_shake_way.y+up*_shake_way.x)*across

## Whether the camera is being shaken now.
func shaking() -> bool:
	return _shake_amount > 0.0

## The nudge now (1: none).
func nudged() -> float:
	return _nudge

## The camera's push-in now (1.0: the layout's size; rest_zoom between shows).
func zoom() -> float:
	return _zoom

## 战斗演出 B: the camera eases onto `target` (a point in the world), `height` over it (the pitch:
## atan(height / VIEW_RADIUS)) and pushed in to `zoom_factor`, over `seconds` (0: at once).
func stage(target: Vector3, height: float, zoom_factor: float, seconds: float) -> void:
	staged = true
	stage_quiet = false
	_stage_target = target
	_ease_stage(1.0, height, seconds)
	set_zoom(zoom_factor, seconds)

## The point the fight's camera looks at before any close-up.
func stage_target() -> Vector3:
	return _stage_target

## The camera back on the player at the map's own pitch and size over `seconds`.
func unstage(seconds: float) -> void:
	staged = false
	stage_quiet = false
	if quest_marker != null:
		quest_marker.visible = true
	_ease_stage(0.0, VIEW_HEIGHT, seconds)
	shake(0.0, 0.0)
	fall_pace = 1.0
	nudge(1.0, seconds)
	set_zoom(rest_zoom, seconds)

func _ease_stage(blend: float, height: float, seconds: float) -> void:
	if _stage_tween != null and _stage_tween.is_valid():
		_stage_tween.kill()
	if seconds <= 0.0:
		_stage_blend = blend
		_view_height = height
		return
	_stage_tween = create_tween().set_parallel(true)
	_stage_tween.tween_property(self,"_stage_blend",blend,seconds).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	_stage_tween.tween_property(self,"_view_height",height,seconds).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)

## The camera's height over what it looks at now (VIEW_HEIGHT: the map's own pitch).
func view_height() -> float:
	return _view_height

## The camera's offset from what it looks at (its yaw is the chosen side's), and the size its
## layout gives it before any push-in.
func camera_offset() -> Vector3:
	return _offset

func base_size() -> float:
	return _camera_base_size

## Whether a show that takes the street has the stage: a fight, not a quiet one (stage_quiet).
func fight_has_stage() -> bool:
	return staged and not stage_quiet

## Whether the stage's move is done (the camera on its target at its height).
func stage_settled() -> bool:
	return _stage_tween == null or not _stage_tween.is_valid() or not _stage_tween.is_running()

## 战斗观感 A: `id`'s figure shown at `at` (a point in the world) facing `yaw`, as far as
## placed_blend takes it from its body.
func place_actor(id: StringName, at: Vector3, yaw: float) -> void:
	_placed[id] = [at, yaw]

## `id`'s figure back on its body (it left the show).
func unplace(id: StringName) -> void:
	_placed.erase(id)

## A school's drill (DECISIONS「请教一页」): `id`'s figure faces `yaw` where it stands, whatever way its body faces, until
## release_turn() (a master and a student drilling as a pair face each other). Only how it is
## drawn: the body's own facing is not touched.
func turn_actor(id: StringName, yaw: float) -> void:
	_turned[id] = yaw

## Whose figure the fight turns itself now (BattleSceneShow, for an exchange): left as it has it.
var led: Dictionary[StringName, bool] = {}

func release_turn(id: StringName) -> void:
	_turned.erase(id)

## 战斗肢体: `id`'s figure stands whatever befalls it, until release_fall() (the fight's show).
func hold_fall(id: StringName) -> void:
	fall_holds[id] = true


## A summoned fighter may leave no body or corpse when felled. Keep just its figure
## for the same fall as a resident's, until the show releases it at contact.
func linger_fallen(id: StringName) -> void:
	if fall_holds.has(id) and actors.has(id):
		_lingering[id] = LINGER_AFTER


## `id`, who lies there, keeps its figure for `seconds` (INF: until told again, or the fight is over) though it
## dies now, the blow that finishes it yet to be seen, or is let go and leaves the map: only then does what is
## left of it take its place, lying the same way. (0: it is up again.)
func keep_lying(id: StringName, seconds: float = LINGER_AFTER) -> void:
	if seconds <= 0.0:
		_lingering.erase(id)
	elif actors.has(id) and GameContent.catalog().pacing().feel.fall_seconds > 0.0:
		_lingering[id] = seconds


## `id` falls now if it has fallen (the blow that felled it is told).
func release_fall(id: StringName) -> void:
	fall_holds.erase(id)


## Everyone held who has fallen or is gone falls now (the fight's lines are all told), but for
## `waiting` (their felling blow is told and has yet to land); those still standing stay held.
## Returns who was let go.
func release_fallen(waiting: Dictionary[StringName, bool] = {}) -> Array[StringName]:
	var let_go: Array[StringName] = []
	for id: StringName in fall_holds.keys():
		if not waiting.has(id) and not stands(id):
			fall_holds.erase(id)
			let_go.append(id)
	return let_go


## Nobody's fall waits any more (the fight is over): a figure still lingering is down at once and
## makes way the next frame.
func release_falls() -> void:
	fall_holds.clear()
	for id: StringName in _lingering.keys():
		_lingering[id] = 0.0
		_falls[id] = 1.0


## Whether `id` was killed here: what is left of it lies on the map.
func _killed(id: StringName) -> bool:
	for corpse: CorpseState in map.corpses.corpse_states():
		if corpse.victim_character_id == id and map.corpses.corpse_is_live_in_world(corpse):
			return true
	return false


## Whether `id`, an NPC, is on the map and not dead.
func lives(id: StringName) -> bool:
	var npc: NpcRuntimeState = null if map == null else map.find_resident_npc(id)
	return npc != null and npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD


## Whether `id` is on the map and on its feet.
func stands(id: StringName) -> bool:
	if map == null:
		return false
	if map.player_body != null and id == map.player_body.character_id:
		return map.player_runtime().life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
	var npc: NpcRuntimeState = map.find_resident_npc(id)
	return npc != null and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and map.runtime_body_for_character(id) != null


## Every figure back on its body.
func release_placed() -> void:
	_placed.clear()
	placed_blend = 0.0

## Where `id`'s figure is shown placed, or null when it is not (tests).
func placed_at(id: StringName) -> Variant:
	return _placed[id][0] if _placed.has(id) else null

func placing() -> bool:
	return not _placed.is_empty() and placed_blend > 0.0

func _label(parent: Node3D, text: String, height: float = 2.2, size: int = 36) -> Label3D:
	return words.make(parent, text, height, size)

## The words over the map keep one small share of the picture, whatever the window, the map's
## framing or the shot (VoxelLabels): the camera's size against its resting one, the world a pixel
## of the 3D picture spans, and how many lines of them the picture is high.
func _sync_words() -> void:
	if camera == null or _camera_base_size <= 0.0 or _wide_zoom <= 0.0:
		return
	var window: Window = get_window() if is_inside_tree() else null
	# Counted in the 3D picture's own pixels (fewer than the window's where 分辨率 or 画质 draw it
	# smaller), so the letters' pixels stay square in it.
	var picture: float = 1.0 if window == null else clampf(window.scaling_3d_scale, 0.1, 1.0)
	var lines: float = 0.0 if window == null or DisplayServer.get_name() == "headless" else float(window.size.y)*picture
	# Only the device's own magnification grows names. Player zoom keeps them screen-sized.
	words.advance(camera.size/(_camera_base_size*_wide_zoom), 0.0 if lines < 1.0 else camera.size/lines, 0.0 if lines < 1.0 else lines/_wide_zoom)

## The player's body and every resident's here.
func _bodies() -> Array[WorldCharacterBody2D]:
	var bodies: Array[WorldCharacterBody2D] = [map.player_body]
	for npc: NpcRuntimeState in map.npc_runtimes():
		var body: WorldCharacterBody2D = map.runtime_body_for_character(npc.character_id)
		if body != null:
			bodies.append(body)
	return bodies


func _build_shade(centre: Vector2, amount: float, light: Dictionary = {}) -> void:
	_shade_amount = amount
	_shade = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	_shade.mesh = quad
	_shade.extra_cull_margin = 16384.0
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var layer := ShaderMaterial.new()
	layer.shader = DAPPLE
	layer.set_shader_parameter("centre", centre / VoxelMapGeometry.UNIT)
	layer.render_priority = VoxelBackdrop.OVER_BACKDROP - 3
	_shade.material_override = layer
	world.add_child(_shade)
	if not light.is_empty():
		var axis: Array = light["axis"]
		layer.set_shader_parameter("axis", Vector2(axis[0], axis[1]).normalized())
		layer.set_shader_parameter("focus_radius", float(light.get("focus_radius", 0.0)))
		layer.set_shader_parameter("shadow_tint", Color(String(light["shade"])))
		layer.set_shader_parameter("grit", float(light.get("grit", 0.0)))
		layer.set_shader_parameter("flecks", float(light.get("flecks", 0.0)))
		# Pools of light follow the open parts of a street as the map changes.
		var clearings := PackedVector4Array()
		for zone_id: String in light.get("clearings", []):
			var zone := map.physical_zone(StringName(zone_id))
			if zone == null:
				continue
			var bounds := zone.global_rect()
			var at := bounds.get_center() / VoxelMapGeometry.UNIT
			var span := bounds.size * 0.5 / VoxelMapGeometry.UNIT
			clearings.append(Vector4(at.x, at.y, span.x, span.y))
			if clearings.size() == 4:
				break
		if not clearings.is_empty():
			layer.set_shader_parameter("clearing_count", clearings.size())
			clearings.resize(4)
			layer.set_shader_parameter("clearings", clearings)


func _shade_street() -> void:
	if _shade == null:
		return
	var here: Vector2 = map.player_body.global_position
	var edge: Vector2 = (_detail_bounds.size * 0.5 - (here - _detail_bounds.get_center()).abs())
	var weight: float = smoothstep(0.0, 380.0, minf(edge.x, edge.y))
	_shade.visible = weight > 0.0 and GraphicsQuality.level != GraphicsQuality.Value.LOW and not staged
	if _shade.visible:
		var layer := _shade.material_override as ShaderMaterial
		layer.set_shader_parameter("amount", weight * _shade_amount)
		layer.set_shader_parameter("night", lighting.amount)
		layer.set_shader_parameter("wind_clock", wind.clock)


## The live act behind a target should still be visible while its prompt is up.
func performance_rect() -> Rect2:
	if _street_life == null or not _street_life.is_visible_in_tree():
		return Rect2()
	var centre: Vector2 = camera.unproject_position(_street_life.act.global_position + Vector3.UP)
	var span: float = get_viewport().get_visible_rect().size.y / camera.size
	return Rect2(centre - Vector2(2.6, 1.8) * span, Vector2(4.8, 3.6) * span)


## Someone actually here watching the same door. A lone watcher keeps
## looking at the doorway instead of turning towards an empty spawn point.
func _fellow_watcher(actor: Node3D, door_id: StringName) -> Vector3:
	for other: Node3D in actors.values():
		if other == actor or not other.visible or other.get_child_count() == 0:
			continue
		var person := other.get_child(0) as Person
		if person != null and person.at_ease and person.peek != null and person.peek.door_id == door_id:
			return other.position - actor.position
	return Vector3.ZERO


func _sync_actors(delta: float) -> void:
	# Keep clothing details across the thresholds surrounding a lit courtyard.
	var detail_area := _detail_bounds.grow(float(layout.get("sunbreaks", {}).get("detail_margin", 0.0)))
	var hovered: StringName = pick_at(get_viewport().get_mouse_position()) if _context_names else &""
	var bodies: Array[WorldCharacterBody2D] = [map.player_body]
	# Everyone here by id, once a frame (asking the map for each is a search through them all).
	var residents: Dictionary[StringName, NpcRuntimeState] = {}
	for npc: NpcRuntimeState in map.npc_runtimes():
		residents[npc.character_id] = npc
		var body: WorldCharacterBody2D = map.runtime_body_for_character(npc.character_id)
		if body != null:
			bodies.append(body)
	var seen: Dictionary[StringName,bool] = {}
	var fall_seconds: float = GameContent.catalog().pacing().feel.fall_seconds
	# At most one figure made a frame (several arriving at once stalled a phone's frame); the next
	# waits a frame, unseen.
	var made: bool = false
	for body: WorldCharacterBody2D in bodies:
		var id: StringName = body.character_id
		seen[id] = true
		var fresh: bool = not actors.has(id)
		if fresh:
			if made and body != map.player_body:
				continue
			made = true
			_make_actor(body)
		var actor: Node3D = actors[id]
		# Whether the figure was hidden until now (one dead and gone that is back: it stands at once).
		var hidden_before: bool = not actor.visible and not fresh
		var at: Vector2 = body.global_position
		actor.visible = body.visible and body.is_visible_in_tree() and (
			geometry.cutaway_roofs.is_empty() or body == map.player_body or staged or placing()
			or not _under_canvas(at))
		var next: Vector3 = VoxelMapGeometry.point(at,0.02)
		var model: Node3D = actor.get_child(0) as Node3D
		if model is Person:
			var height := -geometry.water.wading_depth(at)
			var lift := (model as Person).glide_blend
			if lift > 0.0 and _shallow(_ground_kind(at)):
				height = lerpf(height, geometry.water.surface_at(at), lift)
			next.y += height
		# 战斗观感 A: a placed figure is drawn toward its place (it stands there, not walking).
		var place: Array = _placed.get(id,[]) if placed_blend > 0.0 else []
		if not place.is_empty():
			next = next.lerp(place[0],placed_blend)
		var step: float = actor.position.distance_to(next)
		# On a stage already up, one coming or moving to a place there goes, not jumps.
		if not place.is_empty() and placed_blend >= 1.0 and step > 0.01:
			next = actor.position.lerp(next,minf(1.0,delta*10.0))
		actor.position = next
		if model is Person or model is Crawler or model is Snake or model is Flyer or model is Tiger:
			# Render frames may outnumber physics steps: a held direction must not flicker
			# between the walk and idle poses on the intervening frames.
			model.walking = (body.velocity.length_squared()>1.0 if body == map.player_body else step>0.003) and step<1.5 and place.is_empty()
		if model is Person:
			(model as Person).gliding = body.gliding and (model as Person).walking
			(model as Person).running = body.running and (model as Person).walking
			(model as Person).run_speed_px = body.get_real_velocity().length() if body == map.player_body else 0.0
			if _detail_bounds.has_area():
				(model as Person).set_detail(detail_area.has_point(at))
			# One attending to the player puts its work down (WorldMapNpcIdle); one fighting or lying
			# senseless neither works nor sits.
			(model as Person).working = not bool(body.get_meta(WorldMapNpcIdle.ATTENDING, false))
			var resident: NpcRuntimeState = residents.get(id)
			(model as Person).at_ease = resident == null or (resident.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and not resident.relationship.is_fighting())
		# A statue (神像) never turns or falls: its plinth and wings stay with it.
		if not (model is Person and not (model as Person).stone.is_empty()):
			var direction: float = atan2(body.facing.x,body.facing.y) if place.is_empty() else float(place[1])
			if place.is_empty() and _turned.has(id):
				direction = _turned[id]
			if model is Person and (model as Person).peek != null:
				var person := model as Person
				var peek := person.peek
				var door := map.door(peek.door_id)
				# The nearest person is selected even just walking past. ATTENDING already
				# interrupts the peek, but that person can still react to the door opening.
				var directed := fight_has_stage() or not place.is_empty() or _turned.has(id)
				if directed or door == null or not actor.visible or not person.can_peek() or not _door_open.has(peek.door_id):
					peek.interrupt()
				else:
					var toward := VoxelMapGeometry.point(door.wall_shape().global_position) - actor.position
					var opened_now: bool = door.is_open() and not _door_open[door.door_id]
					direction = peek.face(delta, direction, toward, _fellow_watcher(actor, door.door_id), person.working, door.is_open(), opened_now)
			# One lying at rest (VoxelPerson.LIE) keeps the way it was first laid: turning to the player
			# it attends to would swing the whole body about its heels across the floor.
			if model is Person and (model as Person).pose == Person.LIE and (model as Person).at_ease:
				if not model.has_meta(&"lie_turn"):
					model.set_meta(&"lie_turn", direction)
				direction = float(model.get_meta(&"lie_turn"))
			if not led.has(id):
				model.rotation.y = lerp_angle(model.rotation.y,direction,minf(1.0,delta*17))
			var npc: NpcRuntimeState = residents.get(id)
			var life: CharacterRuntimeLifeStatus.Value = map.player_runtime().life_status if body == map.player_body else (npc.life_status if npc != null else CharacterRuntimeLifeStatus.Value.ACTIVE)
			var dead: bool = life == CharacterRuntimeLifeStatus.Value.DEAD
			var felled: bool = dead or life == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS
			# 战斗肢体: it topples and rises over the feel's fall_ms (0: at once); one first seen
			# lying (its figure made this frame, or hidden until now) is down or up already. A
			# person falls on its back, its limbs slack (VoxelPerson.limp); a beast rolls onto
			# its side.
			var down: float = 1.0 if felled and (_falls.has(id) or not fall_holds.has(id)) else 0.0
			if hidden_before and not felled:
				_falls.erase(id)
			var fall: float = move_toward(float(_falls.get(id,down if fresh else 0.0)),down,delta*fall_pace/fall_seconds if fall_seconds > 0.0 else 1.0)
			if is_zero_approx(fall):
				_falls.erase(id)
			else:
				_falls[id] = fall
			if model is Tiger or (model is Flyer and model.swallowtail):
				model.proximity = 1.0-smoothstep(32.0,112.0,at.distance_to(map.player_body.global_position))
			if model is Person:
				(model as Person).limp = fall_turn(fall,felled)
				model.rotation.z = 0.0
			elif model is Snake and model.dragon:
				model.set_downed(fall>=0.5)
			elif model is Crawler and model.leech:
				model.proximity = 1.0-smoothstep(32.0,112.0,at.distance_to(map.player_body.global_position))
				model.set_downed(fall>=0.5)
			else:
				model.rotation.z = PI/2*fall_turn(fall,felled)
			# One killed (its body is hidden) keeps its figure while its fall waits, while it
			# falls and a moment after; then what lies there takes its place, lying the same way.
			# (One that left for good by an act's `leave` was not felled: its figure is simply gone.)
			if dead and fall_seconds > 0.0 and not fresh and not bool(body.get_meta(WorldMapNpcs.LEFT, false)):
				if fall_holds.has(id) or fall < 1.0:
					_lingering[id] = maxf(_lingering.get(id, 0.0), LINGER_AFTER)
				elif _lingering.has(id):
					_lingering[id] -= delta
					if _lingering[id] <= 0.0:
						_lingering.erase(id)
						_fell_facing[id] = model.rotation.y
				if _lingering.has(id):
					actor.visible = true
			elif _lingering.has(id) and not dead and not fall_holds.has(id):
				# (Let live, and still there: nothing was to take its place.)
				_lingering[id] -= delta
				if _lingering[id] <= 0.0:
					_lingering.erase(id)
		var name_label := body.get_node_or_null("NameLabel") as Label
		if name_label != null:
			var label: Label3D = labels[id]
			label.text = name_label.text
			var color: Color = name_label.get_theme_color("font_color")
			color.a *= float(label.get_meta("name_alpha",1.0))
			label.modulate = color
			var reveal_distance: float = float(label.get_meta("name_distance",-1.0))
			label.visible = (reveal_distance<0 or at.distance_squared_to(map.player_body.global_position)<=reveal_distance*reveal_distance or id==hovered or id==map.selected_character_id()) and not placing() and not _scene_has_screen()
		var mark := body.get_node_or_null("AlertMark") as Label
		var marked: bool = mark != null and mark.visible
		if marked and not alert_marks.has(id):
			# Over the name, whatever the body's size (a beast's name sits lower or higher).
			var alert: Label3D = _label(actor, mark.text, (labels[id].position.y if labels.has(id) else 2.2) + 0.55, 60)
			alert.modulate = mark.get_theme_color("font_color")
			alert_marks[id] = alert
		if alert_marks.has(id):
			alert_marks[id].visible = marked and (not placing() or _placed.has(id))
			alert_marks[id].text = mark.text if mark != null else alert_marks[id].text
		# 世界演出: the moment its mark comes up, it starts.
		if marked and not _alerted.get(id, false) and not placing() and _touches() != null:
			touches.startle(model, alert_marks.get(id))
		_alerted[id] = marked
		# A gliding foot touches the surface only between arcs. On release or
		# exhaustion it can land in the ford even if movement has already stopped.
		var skimming := model is Person and (model as Person).gliding
		var landed := body == map.player_body and _last_glide_step >= 0 and step < 1.5 and place.is_empty()
		if not skimming and not model is Flyer and (model.get(&"walking") == true or landed):
			_wade(id, body, next)
		if body == map.player_body and model is Person:
			_player_step(model as Person, body, next)
		_sync_watch_cone(actor, body)
	for id: StringName in actors.keys():
		if not seen.has(id):
			# 战斗肢体: one killed whose felling blow is not told yet stands where it stood; let
			# go, it falls, lies there a moment, and then it is gone. One that left the map alive
			# (a summoned helper going home) has nothing to wait for.
			var model: Node3D = actors[id].get_child(0) as Node3D if actors[id].get_child_count() > 0 else null
			if fall_holds.has(id):
				if _lingering.has(id) or _killed(id):
					if not _lingering.has(id):
						_lingering[id] = LINGER_AFTER
					continue
				fall_holds.erase(id)
			# (One whose body is only hidden lingers in the loop above.)
			if _lingering.has(id) and fall_seconds > 0.0:
				var fall: float = float(_falls.get(id,0.0))
				if fall < 1.0:
					fall = move_toward(fall,1.0,delta*fall_pace/fall_seconds)
					_falls[id] = fall
					if model is Person:
						(model as Person).limp = fall_turn(fall,true)
					elif model is Snake and model.dragon:
						model.set_downed(fall>=0.5)
					elif model is Crawler and model.leech:
						model.set_downed(fall>=0.5)
					elif model != null:
						model.rotation.z = PI/2*fall_turn(fall,true)
					continue
				_lingering[id] -= delta
				if _lingering[id] > 0.0:
					continue
			# What lies there lies the way this figure lay.
			if model != null and _falls.has(id):
				_fell_facing[id] = model.rotation.y
			_lingering.erase(id)
			_alerted.erase(id)
			_wade_from.erase(id)
			actors[id].queue_free()
			actors.erase(id)
			labels.erase(id)
			alert_marks.erase(id)
			_falls.erase(id)


## 世界演出: the things that move what the view drew (made on first use, with the world); null
## while the feel shows none of it.
func _touches() -> VoxelTouches:
	if GameContent.catalog().pacing().feel.world_fx_seconds <= 0.0 or world == null:
		return null
	if not is_instance_valid(touches):
		touches = VoxelTouches.new()
		touches.name = "Touches"
		world.add_child(touches)
	return touches


## 过场动作: the figures a scene poses, what flies from hand to hand, the shot's push-in and a
## 主线场面 a step plays by name (VoxelStaging), read off the map's staging.
func _sync_staging(delta: float) -> void:
	if world == null:
		return
	if not is_instance_valid(staging_show):
		var stage: WorldMapStaging = map.staging
		if not stage.shows() and stage.shot_frame().is_empty() and stage.fx_claimed().is_empty():
			return
		staging_show = VoxelStaging.new()
		staging_show.name = "Staging"
		world.add_child(staging_show)
	staging_show.sync(self, delta)


## The point the camera looks at now (the world's space).
func looked_at() -> Vector3:
	return _target


## The camera is on what the map looks at now, at once (a shot that cuts).
func cut_to_anchor() -> void:
	_target = VoxelMapGeometry.point(map.view_anchor(), 0.7)


## The view's 主线场面 player, made on first use; null while the feel shows none of it.
func story_node() -> VoxelStoryFx:
	if GameContent.catalog().pacing().feel.world_fx_seconds <= 0.0 or world == null or map.session == null:
		return null
	if not is_instance_valid(story_fx):
		story_fx = VoxelStoryFx.new()
		story_fx.name = "StoryFx"
		world.add_child(story_fx)
	story_fx.camera = camera
	return story_fx


## 主线场面: reads the player's marks and who stands on the map a few times a second; a scene of
## this map whose trigger came true since the last look is played where it happens.
func _sync_story(delta: float) -> void:
	if GameContent.catalog().pacing().feel.world_fx_seconds <= 0.0 or world == null or map.session == null:
		return
	_story_wait -= delta
	if _story_wait > 0.0:
		return
	_story_wait = maxf(0.05, float(VoxelStoryFx.data().get("check_seconds", 0.2)))
	var scenes: Dictionary = VoxelStoryFx.scenes_for(map.map_id())
	if scenes.is_empty():
		return
	story_node()
	var standing: Dictionary[StringName, bool] = {}
	for npc: NpcRuntimeState in map.npc_runtimes():
		if npc.exists_in_map and npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD:
			standing[npc.definition().definition_id] = true
	for name: String in story_fx.look(scenes, map.player_runtime(), map.session.player_held_item_ids(), map.session.player_worn_item_ids(), map.session.day_phase_id(), standing):
		story_fx.play(name, scenes[name], self)


## 世界演出: the rain. It falls while the sky the light follows (a held one, the layout's, else the
## session's) is at its darkest, outdoors, where the region and the map have rain (world_fx.json).
func _sync_weather(delta: float) -> void:
	if GameContent.catalog().pacing().feel.world_fx_seconds <= 0.0 or world == null:
		if is_instance_valid(weather):
			weather.visible = false
		# No rain shown: no wet ground either (the setting turned off under a wet sky).
		if geometry != null and geometry.wet != null and lighting != null:
			geometry.wet.advance(INF, 0.0, camera, lighting)
		return
	if not is_instance_valid(weather):
		weather = VoxelWeather.new()
		weather.name = "Weather"
		world.add_child(weather)
		weather.open_air = geometry.open_air
		weather.configure(VoxelWeather.kind_for(map.region_id(), map.map_id()),
			GraphicsQuality.level == GraphicsQuality.Value.LOW, geometry.rain_shelters)
		_weather_fresh = true
	var roofed := geometry.indoor and geometry.open_air.is_empty()
	var falling := VoxelWeather.falls(_sky_level(), roofed, not weather.kind.is_empty())
	weather.advance(INF if _weather_fresh else delta, falling, _target, _wind_shown if map.winds.wind() != null else wind.direction*wind.strength, -camera.global_basis.z if camera != null else Vector3.ZERO)
	if geometry.wet != null:
		geometry.wet.advance(INF if _weather_fresh else delta, weather.amount, camera, lighting)
	_weather_fresh = false


## 世界演出: `node` (the drawing of the floor thing `id`, just gone from the map) was beside the
## player as it went and is in their pack now: it flies to their hand. False: it is not shown so (the caller frees it).
func _taken_by_player(node: Node3D, id: StringName) -> bool:
	if bool(node.get_meta(&"corpse", false)) or _touches() == null or map.player_runtime().life_status != CharacterRuntimeLifeStatus.Value.ACTIVE:
		return false
	# It is the player's now (someone else's taking, a thing buried or gone off the stage is not;
	# nor one that merged into a pile the player held, which has no place of its own to fly to).
	if map.session == null or not _held(map.session.player_inventory_rows(), id):
		return false
	var mine: Node3D = actors.get(map.player_body.character_id)
	if mine == null or mine.position.distance_to(node.position) > float(VoxelWeather.part("pickup").get("reach", 2.2)):
		return false
	return touches.fly_to_hand(node, mine.position + Vector3.UP * 1.0)


## Whether `rows` (the player's pack, with what its containers hold) have the item instance `id`.
static func _held(rows: Array, id: StringName) -> bool:
	for row: PlayerInventoryRowProjection in rows:
		if row.item_instance_id == id or _held(row.contents, id):
			return true
	return false


## The planted foot changes once per running half cycle, or once per full arc
## of 轻功. A long render frame may miss the instant the toe grazed the surface.
func _player_step(person: Person, body: WorldCharacterBody2D, next: Vector3) -> void:
	if not person.running:
		_last_running_foot = -1
	if not person.gliding:
		_last_glide_step = -1
	if not (person.running or person.gliding) or person.saddle != 0.0 or not person.is_visible_in_tree():
		return
	var foot: int
	if person.gliding:
		var stride := floori(person.glide_steps)
		if stride == _last_glide_step:
			return
		_last_glide_step = stride
		_wade_from[body.character_id] = next
		foot = stride % 2
	else:
		foot = floori(person.pace / PI) % 2
		var previous: int = _last_running_foot
		_last_running_foot = foot
		if previous < 0 or previous == foot:
			return
	if _touches() == null:
		return
	var at: Vector3 = world.to_local(person.sole(foot))
	var ground := _ground_kind(body.global_position)
	if person.gliding and _shallow(ground):
		at.y = geometry.water.surface_at(body.global_position) + 0.02
		touches.splash(at, true)
		return
	at.y = 0.06
	var damp: bool = geometry.wet != null and geometry.wet.amount > 0.1
	touches.scuff(at, body.facing, ground, damp, person.gliding)


func _shallow(kind: String) -> bool:
	return (VoxelWeather.part("wade").get("kinds", []) as Array).has(kind)


## 世界演出: one walking through shallow water splashes every stride.
func _wade(id: StringName, body: WorldCharacterBody2D, at: Vector3) -> void:
	var look: Dictionary = VoxelWeather.part("wade")
	var last: Vector3 = _wade_from.get(id, Vector3.INF)
	if last != Vector3.INF and at.distance_to(last) < float(look.get("stride", 0.7)):
		return
	_wade_from[id] = at
	if last == Vector3.INF or _touches() == null:
		return
	if _shallow(_ground_kind(body.global_position)):
		# The drops start at the surface even when the feet are under it.
		at.y = geometry.water.surface_at(body.global_position) + 0.02
		if touches.splash(at):
			geometry.water.disturb(at,wind.clock)


## The ground's kind (the TerrainGround layer's `terrain`) under a 2D point; "" off the ground.
func _ground_kind(at: Vector2) -> String:
	if not is_instance_valid(_ground_layer):
		_ground_layer = map.find_child("TerrainGround", true, false) as TileMapLayer
		if _ground_layer == null:
			return ""
	var tile: TileData = _ground_layer.get_cell_tile_data(_ground_layer.local_to_map(_ground_layer.to_local(at)))
	return String(tile.get_custom_data("terrain")) if tile != null else ""


## 战斗肢体: how far over a figure is (0 upright .. 1 flat) when it is `fall` of the way down:
## falling, slowly at first, then fast, with a small bounce as it lands; rising, eased.
static func fall_turn(fall: float, falling: bool) -> float:
	if not falling:
		return smoothstep(0.0,1.0,fall)
	if fall < 0.8:
		return pow(fall/0.8,2.0)
	return 1.0 - 0.07*sin((fall - 0.8)/0.2*PI)


## A battle can start or change weapons between two checks of the walking figures.
## Use the same outfit before the guard pose takes a weapon out of its sheath.
func sync_player_outfit(id: StringName, person: Person) -> void:
	if map == null or map.player_body == null or id != map.player_body.character_id:
		return
	var player := map.player_runtime()
	if player != null and person.stone.is_empty():
		person.dress_player(PlayerOutfit.equipped(player))
		_looks[id] = person.look


## 状态挂在身上 (DECISIONS「战斗运功」): a few times a second each figure's conditions, its open
## wound and how worn it is are read off its character's state (the rules' own: this only shows
## them) and handed to the figure — the marks it wears (voxel_states.gd, a "States" node under
## its model, made when it first has any) and, for a person, its stoop, sway and shiver. One
## senseless or dead, or lying at rest, wears none.
func _sync_states(delta: float) -> void:
	_states_wait -= delta
	if _states_wait > 0.0:
		return
	_states_wait = float(States.data().get("check_seconds", 0.25))
	var residents: Dictionary[StringName, NpcRuntimeState] = {}
	for npc: NpcRuntimeState in map.npc_runtimes():
		residents[npc.character_id] = npc
	var player_id: StringName = map.player_body.character_id
	_redress(residents)
	for id: StringName in actors:
		var actor: Node3D = actors[id]
		if not is_instance_valid(actor) or actor.get_child_count() == 0:
			continue
		var model: Node3D = actor.get_child(0) as Node3D
		var state: CharacterState = null
		var life: int = CharacterRuntimeLifeStatus.Value.ACTIVE
		if id == player_id:
			state = map.player_runtime().state if map.player_runtime() != null else null
			life = map.player_runtime().life_status if map.player_runtime() != null else life
		elif residents.has(id):
			state = residents[id].character_state
			life = residents[id].life_status
		var person: Person = model as Person
		if person != null and not person.stone.is_empty():
			continue
		# During a fight the guard changes between blows. The rules may have
		# spent the last knife before its throw reaches the screen.
		if id == player_id and state != null and person != null and not person.fighting:
			sync_player_outfit(id, person)
		# One lying at rest (asleep on its bed) shows nothing rising off where it would stand.
		var up: bool = state != null and life == CharacterRuntimeLifeStatus.Value.ACTIVE and not (person != null and person.pose == Person.LIE and person.at_ease and not person.walking)
		var ids: Array[StringName] = []
		if up and state.conditions.size() > 0:
			ids = state.conditions.sorted_condition_ids()
		var open_wound: bool = up and States.wounded(state.vitality.effective, state.vitality.maximum)
		var worn: States = model.get_node_or_null(^"States") as States
		if worn != null or not ids.is_empty() or open_wound:
			if worn == null:
				worn = States.new()
				worn.name = "States"
				# The model carries the figure's own scale already: a low figure's marks go by
				# how tall its kind is, a person's by its own height and head.
				worn.height = float(actor.get_meta("mark_height", 1.0))
				if person != null:
					worn.body = person.neck
					worn.height = person.head_point(Vector3(0.0, 1.68, 0.035)).y / 1.68
					worn.head_lift = person.head_point(Vector3(0.0, 1.2, 0.035)).y - 1.2
					worn.head_scale = person.head_scale()
					worn.headless = person.headless
				model.add_child(worn)
			worn.wear(States.marks_for(ids, open_wound))
		if person != null:
			var bearing: Array[float] = States.bearing(ids)
			person.sway = bearing[0]
			person.shiver = bearing[1]
			person.weary = maxf(States.weariness(state.vitality.current, state.vitality.maximum), bearing[2]) if up else 0.0


## 第九章 B (DECISIONS「禁军夜巡」): a watcher's cone of sight on the ground (meta `watch_cone` the
## runtime sets: radius px, degrees, alarmed), faint, turned with the body; only at night, when
## it matters; gone when it stops watching (the meta cleared).
func _sync_watch_cone(actor: Node3D, body: WorldCharacterBody2D) -> void:
	var cone: MeshInstance3D = actor.get_node_or_null("WatchCone") as MeshInstance3D
	var data: Dictionary = body.get_meta("watch_cone", {}) if body.has_meta("watch_cone") else {}
	if data.is_empty() or not body.visible or (placing() and _placed.has(body.character_id)):
		if cone != null:
			cone.visible = false
		return
	if cone == null or float(cone.get_meta("radius", 0.0)) != float(data["radius"]) or int(cone.get_meta("degrees", 0)) != int(data["degrees"]):
		if cone != null:
			cone.queue_free()
		cone = _cone_mesh(float(data["radius"]), int(data["degrees"]))
		cone.name = "WatchCone"
		actor.add_child(cone)
	cone.visible = true
	cone.rotation.y = atan2(body.facing.x, body.facing.y)
	var material: StandardMaterial3D = cone.material_override as StandardMaterial3D
	material.albedo_color = Color(1.0, 0.35, 0.25, 0.22) if data.get("alarmed", false) else Color(1.0, 0.92, 0.7, 0.1)


func _cone_mesh(radius_px: float, degrees: int) -> MeshInstance3D:
	var radius: float = VoxelMapGeometry.point(Vector2(radius_px, 0), 0).x - VoxelMapGeometry.point(Vector2.ZERO, 0).x
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: int = maxi(6, degrees / 10)
	var half: float = deg_to_rad(float(degrees)) / 2.0
	for i: int in steps:
		var a: float = -half + (2.0 * half) * float(i) / float(steps)
		var b: float = -half + (2.0 * half) * float(i + 1) / float(steps)
		tool.add_vertex(Vector3(0, 0.03, 0))
		tool.add_vertex(Vector3(sin(a) * radius, 0.03, cos(a) * radius))
		tool.add_vertex(Vector3(sin(b) * radius, 0.03, cos(b) * radius))
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = false
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.set_meta("radius", radius_px)
	mesh.set_meta("degrees", degrees)
	return mesh


## A character's look (PersonLooks, DECISIONS「人物外观」): the person's card with the map's own
## entry for them over it; without a card that entry, else the map's default (a card does not take
## the default's keys); a role whose gender is drawn (旅客) by the one it drew; the player's card by
## their gender.
func _person_look(character_id: StringName) -> Dictionary:
	var actors_config: Dictionary = layout.get("actors",{})
	var look: Dictionary = actors_config.get("default",{})
	if map.player_body == null or character_id != map.player_body.character_id:
		var npc: NpcRuntimeState = map.npcs.find_resident_npc(character_id)
		if npc != null:
			var drawn: String = String(npc.character_state.gender) if npc.character_state != null else ""
			var unnamed: String = String(NpcDefinition.unnamed_id(npc.definition().definition_id))
			# The card worn now (沈疏雨's night clothes), with the map's own entry still over it.
			var dressed: String = _dressed(unnamed)
			look = PersonLooks.resolve(actors_config,unnamed,{} if dressed == PersonLooks.shown_id(unnamed) else PersonLooks.card(dressed),drawn)
	else:
		var gender: String = String(map.player_runtime().state.gender) if map.player_runtime() != null else ""
		look = PersonLooks.resolve({},"",PersonLooks.player(gender))
		if look.is_empty():
			look = {"coat":"397c87"}
	return look

## The card an NPC definition's person wears now (PersonLooks.dressed_in()).
func _dressed(unnamed: String) -> String:
	return PersonLooks.dressed_in(map.session if map != null else null, PersonLooks.shown_id(unnamed))


## A figure whose card changed since it was made (night fell on 沈疏雨's yard) goes, and the next
## frame makes it again in the other clothes.
func _redress(residents: Dictionary[StringName, NpcRuntimeState]) -> void:
	for id: StringName in actors.keys():
		var npc: NpcRuntimeState = residents.get(id)
		var actor: Node3D = actors[id]
		if npc == null or not is_instance_valid(actor) or not actor.has_meta("dressed"):
			continue
		if _dressed(String(NpcDefinition.unnamed_id(npc.definition().definition_id))) == String(actor.get_meta("dressed")):
			continue
		actor.queue_free()
		actors.erase(id)
		labels.erase(id)
		alert_marks.erase(id)
		_looks.erase(id)


## The look of the one a corpse was: as its figure was drawn, else as it would be (a body found on
## coming back, after a load), else a plain figure in a faded coat.
func _corpse_look(corpse: CorpseState) -> Dictionary:
	if _looks.has(corpse.victim_character_id):
		return _looks[corpse.victim_character_id]
	var look: Dictionary = _person_look(corpse.victim_character_id)
	if map.npcs.find_resident_npc(corpse.victim_character_id) == null:
		# One the room has replaced since (std/room.c reset(): `<point>.character.<n>`): the look of
		# who stands at that spawn point.
		var point: String = String(corpse.victim_character_id)
		point = point.left(point.find(".character")) if point.contains(".character") else ""
		for spawn: NpcSpawnDefinition in GameContent.catalog().spawns_for_map(map.map_id()):
			if StringName(point) in spawn.spawn_point_ids():
				look = PersonLooks.resolve(layout.get("actors",{}),String(NpcDefinition.unnamed_id(spawn.npc_definition_id)),{},String(corpse.victim_gender))
				break
	if look.is_empty():
		look = {"coat":"7a7058"}
	_looks[corpse.victim_character_id] = look
	return look

func _make_actor(body: WorldCharacterBody2D) -> void:
	var actor := Node3D.new()
	world.add_child(actor)
	actors[body.character_id] = actor
	var look: Dictionary = _person_look(body.character_id)
	# One whose card changes with the story or the hour (PersonLooks.dressed_id()): what it wore
	# when made, for _redress().
	var dressing: NpcRuntimeState = map.npcs.find_resident_npc(body.character_id) if body != map.player_body else null
	if dressing != null:
		var unnamed: String = String(NpcDefinition.unnamed_id(dressing.definition().definition_id))
		if PersonLooks.card(unnamed).has(PersonLooks.CHANGES):
			actor.set_meta("dressed", _dressed(unnamed))
	var model: Node3D
	var size: float = float(look.get("scale",1.0))
	var body_kind: String = String(look.get("body",""))
	var crawler: bool = body_kind in ["crawler","snake","flyer"]
	if body_kind=="crawler":
		model = Crawler.new()
		model.scale = Vector3.ONE*size
		model.colors = look.get("colors",model.colors)
		model.spots = String(look.get("spots",model.spots))
		model.leech = bool(look.get("leech",false))
		model.girth = float(look.get("girth",1.0))
		actor.add_child(model)
	elif body_kind=="snake":
		model = Snake.new()
		model.scale = Vector3.ONE*size
		model.colors = look.get("colors",model.colors)
		model.belly = String(look.get("belly",model.belly))
		model.bands = String(look.get("bands",""))
		model.crest = String(look.get("crest",""))
		model.rear = look.get("rear",false)
		model.scutes = String(look.get("scutes",""))
		model.dragon = bool(look.get("dragon",false))
		actor.add_child(model)
	elif body_kind=="flyer":
		model = Flyer.new()
		model.scale = Vector3.ONE*size
		model.wings = look.get("wings",model.wings)
		model.hover = float(look.get("hover",model.hover))
		model.swallowtail = bool(look.get("swallowtail",false))
		if model.swallowtail and geometry.foliage != null:
			model.flowers = geometry.foliage.flower_heads
		actor.add_child(model)
	elif body_kind=="tiger":
		model = Tiger.new()
		model.configure(look)
		actor.add_child(model)
	elif look.get("animal",false):
		model = Quadruped.new()
		model.scale = Vector3.ONE*size
		actor.add_child(model)
		model.build(look)
	elif body_kind=="statue":
		# 神像 (an NPC that is a statue: 晚月庄's 区冥, its 火神凤凰): the figure in one stone or
		# gilt (`stone`), never stirring, on a plinth (`plinth` high, `base`), wings spread
		# behind it (`wings`: their colours).
		var plinth: float = float(look.get("plinth",0.5))
		model = Person.new()
		model.stone = String(look.get("stone","e8e4d8"))
		model.coat = model.stone
		model.position.y = plinth
		actor.add_child(model)
		var s := Shapes.new()
		s.box(actor,Vector3(0,plinth/2,0),Vector3(0.95,plinth,0.8),String(look.get("base","8a7a6a")))
		s.box(actor,Vector3(0,plinth+0.03,0),Vector3(1.0,0.06,0.85),String(look.get("rim","c9a24a")))
		var wings: Array = look.get("wings",[])
		for i: int in wings.size()*3:
			for side: float in [-1.0,1.0]:
				var at := Vector3(side*(0.4+i*0.12),plinth+1.2+i*0.12,-0.25)
				s.tilted_box(actor,at,Vector3(0.12,0.9-i*0.07,0.05),String(wings[i%wings.size()]),Vector3(0,0,-side*(0.4+i*0.12)))
		if not wings.is_empty():
			for t: int in 5:
				s.tilted_box(actor,Vector3((t-2)*0.1,plinth+0.5,-0.45),Vector3(0.07,0.05,0.9),String(wings[t%wings.size()]),Vector3(0.9,0,0))
		s.flush()
	else:
		model = Person.new()
		model.coat = look.get("coat","817755")
		model.configure(look)
		if body == map.player_body and map.player_runtime() != null:
			(model as Person).dress_player(PlayerOutfit.equipped(map.player_runtime()))
			look = (model as Person).look
		# What the person does while it stands (DECISIONS「街上的人会动」): its work's gesture and tool,
		# a stool or the ground it sits on.
		var npc_life: NpcRuntimeState = map.npcs.find_resident_npc(body.character_id) if body != map.player_body else null
		var life: NpcLifeBook.Entry = null if npc_life == null else NpcLifeBook.entry(NpcDefinition.unnamed_id(npc_life.definition().definition_id))
		if life != null:
			(model as Person).activity(life.gesture, life.pose)
			if life.gesture == "hammer":
				(model as Person).irons = geometry.trade_props.irons
		actor.add_child(model)
		if layout.get("detailed_people", false):
			(model as Person).set_detail(true)
		# `mount` (关北 C; owner Q3: the 王府's riders sit a horse in the view only — the 2D rule
		# knows no mounts): a steppe pony under the figure, the rider up on its back, facing +z.
		if look.has("mount"):
			var mount: Dictionary = look.get("mount",{}) if look.get("mount") is Dictionary else {}
			var horse := Node3D.new()
			horse.name = "Horse"
			horse.position = Vector3(0,0,-0.1)
			var town := Town.new()
			var s := Shapes.new()
			town.s = s
			town.root = actor
			town.data = mount
			var coat: String = String(mount.get("coat","5a3a2a"))
			var mane: String = String(mount.get("mane","2a2420"))
			var body_h: float = town._horse_body(horse,1.8,coat,mane)
			town._horse_tail(horse,body_h,1.8,mane)
			s.box(horse,Vector3(0,body_h+0.28,-0.05),Vector3(0.56,0.06,0.5),String(mount.get("cloth","8a3a2a")))
			s.flush()
			(model as Person).mount(horse,body_h+0.32)
	var low: bool = crawler or look.get("animal",false)
	if low:
		# (As it is scaled itself: a tiger's size is inside it.)
		model.set_meta("size",model.scale.x)
	if body_kind != "statue":
		_looks[body.character_id] = look
	var label_height: float = (0.55*size+0.35 if crawler else 0.4+0.9*size) if low else 2.2+float(look.get("plinth",0.5) if body_kind=="statue" else 0.0)
	if body_kind=="snake" and model.dragon:
		label_height = 0.98*size+0.35
	if body_kind=="flyer":
		label_height = float(look.get("hover",1.1))*size+0.5
		if model.swallowtail:
			label_height += 0.27 * size
	labels[body.character_id] = _label(actor,"",label_height,int(look.get("name_font_size",36)))
	var label: Label3D = labels[body.character_id]
	label.set_meta("name_alpha",float(look.get("name_alpha",1.0)))
	label.set_meta("name_distance",float(look.get("name_distance",-1.0)))
	_context_names = _context_names or float(look.get("name_distance",-1.0))>=0
	actor.set_meta("pick_height",(0.5*size if crawler else 1.15*size) if low else 1.85)
	# 状态挂在身上: how tall the figure's kind is beside a person, before its own scale.
	actor.set_meta("mark_height",((0.5 if crawler else 1.15)/1.85) if low else 1.0)
	actor.set_meta("pick_width",maxf(10,20*size) if low else 20.0)

func _sync_objects() -> void:
	var seen: Dictionary[StringName,bool] = {}
	for id: StringName in map.floor_items.floor_item_ids():
		var item: WorldFloorItemView = map.floor_items.floor_item_view(id)
		if item != null:
			_object(id,item.global_position,item.display_name,false)
			seen[id] = true
	for corpse: CorpseState in map.corpses.corpse_states():
		var view: CombatSliceCorpseView = map.corpses.corpse_view_for(corpse.corpse_item_instance_id)
		# What lies there shows once the figure that stood there has fallen.
		if view != null and map.corpses.corpse_is_live_in_world(corpse) and not _lingering.has(corpse.victim_character_id):
			# 战斗肢体: one just killed lies there as it was dressed; it rots, then is bones
			# (VoxelRemains), redrawn as it goes from one to the next.
			var shown: Node3D = objects.get(corpse.corpse_item_instance_id)
			if shown != null and int(shown.get_meta(&"stage",-1)) != corpse.decay_stage:
				shown.queue_free()
				objects.erase(corpse.corpse_item_instance_id)
			if not objects.has(corpse.corpse_item_instance_id):
				# The way it fell when it was seen to fall, kept for each redrawing.
				var facing: float = float(_fell_facing.get(corpse.victim_character_id,NAN))
				_fell_facing.erase(corpse.victim_character_id)
				if not is_nan(facing):
					_lay_facing[corpse.corpse_item_instance_id] = facing
			_object(corpse.corpse_item_instance_id,view.global_position,map.corpses.corpse_name(corpse),true,_corpse_look(corpse),
				float(_lay_facing.get(corpse.corpse_item_instance_id,NAN)),corpse.decay_stage)
			seen[corpse.corpse_item_instance_id] = true
			# One felled in a fight lies at their place there until the fight is over.
			var place: Array = _placed.get(corpse.victim_character_id,[]) if placed_blend > 0.0 else []
			if not place.is_empty():
				var node: Node3D = objects[corpse.corpse_item_instance_id]
				node.position = node.position.lerp(place[0],placed_blend)
	for id: StringName in objects.keys():
		if not seen.has(id):
			var gone: Node3D = objects[id]
			objects.erase(id)
			_lay_facing.erase(id)
			# 世界演出: a thing the player took from beside them flies to their hand.
			if not _taken_by_player(gone, id):
				gone.queue_free()
	for id: StringName in shutters:
		var open: bool = map.doors_by_id[id].is_open()
		var leaf: Node3D = shutters[id]
		var swung: bool = opened.has(id)
		# 世界演出: a door that changed since the last look swings (one with an open form of its
		# own changes as it did); else its leaf is there while it is shut.
		if _door_open.has(id) and _door_open[id] != open and not swung and _touches() != null and touches.swing_door(id, leaf, open, VoxelMapGeometry.point(map.player_body.global_position)):
			_door_open[id] = open
			continue
		_door_open[id] = open
		if is_instance_valid(touches) and touches.swinging(id):
			continue
		leaf.visible = not open
		if swung:
			opened[id].visible = open

func _object(id: StringName, at: Vector2, title: String, corpse: bool, lying: Dictionary = {}, facing: float = NAN, stage: int = 0) -> void:
	if not objects.has(id):
		var node := Node3D.new()
		world.add_child(node)
		if corpse:
			# What is left of the one who died there, as far as it has gone (VoxelRemains): the
			# way it fell (`facing`) when it was seen to fall, else each turned its own way.
			Remains.build(node,lying,stage,facing,String(id).hash())
			node.set_meta(&"stage",stage)
		else:
			_draw_object(node,id)
		_label(node,title,0.7).name = "Title"
		node.set_meta(&"corpse", corpse)
		objects[id] = node
	objects[id].position = VoxelMapGeometry.point(at)
	objects[id].visible = id != map.staging.suspended_item
	# A corpse's name changes as it decays (obj/corpse.c).
	var label := objects[id].get_node_or_null("Title") as Label3D
	if label != null and label.text != title:
		label.text = title
	if label != null:
		label.visible = not placing() and not _scene_has_screen()

## A thing lying on the ground, drawn into `node`: a floor item by its look.
func _draw_object(node: Node3D, id: StringName) -> void:
	var s := Shapes.new()
	# A floor item may have a look of its own on this map (layout `items`: item definition
	# -> look), drawn by the props files; it goes when the item goes (a buried skeleton).
	# Any other thing that can be carried lies as its 背包 picture shows it, laid down
	# and sized for the world, each turned its own way (VoxelItemLook.lay()).
	var content: ItemContentDefinition = map.floor_items.floor_item_content(map.floor_items.floor_item_view(id))
	var look: Dictionary = {} if content == null else layout.get("items",{}).get(String(content.item_definition_id),{})
	var carried: Dictionary = {} if content == null or not look.is_empty() else VoxelItemLook.look(content.item_definition_id)
	if not carried.is_empty():
		var model := Node3D.new()
		model.name = "Look"
		node.add_child(model)
		VoxelItemLook.build(model,carried)
		VoxelItemLook.lay(model,carried,float(absi(String(id).hash())%360)*TAU/360.0)
	elif look.is_empty() or not geometry.draw_look(s,node,look,"floor item %s" % content.item_definition_id):
		s.box(node,Vector3(0,0.15,0),Vector3(0.4,0.3,0.35),"b5a079")
	s.flush()

func _make_entrances() -> void:
	_entrance_labels.clear()
	for node: Node in geometry.areas:
		var passage := node as WorldPassageArea2D
		if passage == null:
			continue
		var portal: PortalDefinition = GameContent.catalog().portal(passage.portal_id)
		var zone: ZoneDefinition = null if portal == null else GameContent.catalog().zone(portal.destination_zone_id)
		if zone == null:
			continue
		var settings: Dictionary = layout.get("entrances",{}).get(String(passage.portal_id),layout.get("entrance_defaults",{}))
		var title: String = tr(String(settings.get("title",zone.display_name)))
		var marker := Node3D.new()
		marker.position = VoxelMapGeometry.point(passage.global_position)
		world.add_child(marker)
		var label: Label3D = _label(marker,title+"  ›",float(settings.get("label_height",1.6)))
		# The source name, read again when the language changes (_notification).
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.set_meta(&"entrance_title", String(settings.get("title",zone.display_name)))
		_entrance_labels.append(label)
		label.modulate = Color("f6d98e")
		var s := Shapes.new()
		if settings.get("floor_guides",true):
			# A glowing frame on the ground round the way out, so it reads from across the map.
			var size := _passage_size(passage)
			for side: float in [-1.0,1.0]:
				s.box(marker,Vector3(side*size.x/2,0.04,0),Vector3(0.1,0.05,size.y),EXIT_GLOW)
				s.box(marker,Vector3(0,0.04,side*size.y/2),Vector3(size.x+0.1,0.05,0.1),EXIT_GLOW)
		s.flush()
		entrances[passage.portal_id] = {"passage":passage,"node":marker,"label":label}
		# Disconnected clearings can be close enough to share a corner of
		# the screen. Only show an exit while approaching its own clearing.
		if settings.has("zone_margin"):
			var source := map.physical_zone(portal.source_zone_id)
			if source != null:
				entrances[passage.portal_id]["bounds"] = source.global_rect().grow(float(settings["zone_margin"]))
		var arrow: Node3D = _arrow(marker,_outward(passage,portal))
		arrow.scale *= float(settings.get("arrow_scale", 1.0))
		arrow.set_meta("height", float(settings.get("arrow_height", 1.0)))
		arrows[passage.portal_id] = arrow
	for id: StringName in map.doors_by_id:
		var door: WorldDoor = map.doors_by_id[id]
		var holder := Node3D.new()
		holder.position = VoxelMapGeometry.point(door.wall_shape().global_position)
		world.add_child(holder)
		arrows[id] = _arrow(holder,Vector2.ZERO)
		var look: Dictionary = layout.get("door_looks",{}).get(String(id),{})
		arrows[id].set_meta("height",float(look.get("arrow_height",2.85)))
		# A building's door over the passage into it (one door, two maps): while the passage's own
		# arrow shows (the door open), the door's would stand over it, a second arrow on one way.
		var through: Array[StringName] = []
		var definition: DoorDefinition = GameContent.catalog().door(id)
		for portal_id: StringName in entrances:
			var portal: PortalDefinition = GameContent.catalog().portal(portal_id)
			if definition != null and definition.zone_ids().has(portal.source_zone_id) and definition.zone_ids().has(portal.destination_zone_id):
				through.append(portal_id)
		arrows[id].set_meta("passages",through)

## The way the exit leads: its original command's compass direction (diagonals too);
## for a verb without one (stairs, `enter`), across the passage's thin side, away from
## the middle of the room it belongs to.
func _outward(passage: WorldPassageArea2D, portal: PortalDefinition) -> Vector2:
	var shaped: Vector2 = _shape_outward(passage)
	var compass: Vector2 = VoxelMapGeometry.compass(portal.legacy_command)
	var settings: Dictionary = layout.get("entrances",{}).get(String(portal.portal_id),{})
	if settings.has("arrow"):
		var fixed: Array = settings["arrow"]
		return Vector2(float(fixed[0]),float(fixed[1])).normalized()
	# The command's compass unless the painted way out goes off another way (an "east"
	# exit drawn at the top of a north-south road): then the way the player walks out.
	return compass if compass != Vector2.ZERO and compass.dot(shaped) > 0.0 else shaped

func _shape_outward(passage: WorldPassageArea2D) -> Vector2:
	var at: Vector2 = passage.global_position
	var shape := passage.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var across: Vector2 = Vector2.DOWN
	if shape != null and shape.shape is RectangleShape2D:
		var size: Vector2 = (shape.shape as RectangleShape2D).size
		across = Vector2.RIGHT if size.x < size.y else Vector2.DOWN
	var room: Vector2 = at
	var nearest: float = INF
	for node: Node in geometry.areas:
		var zone := node as WorldPhysicalZoneArea2D
		if zone == null:
			continue
		var rect: Rect2 = zone.global_rect()
		var gap: float = 0.0 if rect.has_point(at) else rect.get_center().distance_to(at)
		if gap < nearest:
			nearest = gap
			room = rect.get_center()
	var side: float = signf((at-room).dot(across))
	return across*(side if side != 0.0 else 1.0)

## The size (units) of a passage's area on the ground.
func _passage_size(passage: WorldPassageArea2D) -> Vector2:
	var shape := passage.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape != null and shape.shape is RectangleShape2D:
		return (shape.shape as RectangleShape2D).size/VoxelMapGeometry.UNIT
	return Vector2(2.0,1.0)

func _arrow(parent: Node3D, direction: Vector2) -> Node3D:
	var arrow := Node3D.new()
	arrow.set_meta("direction",direction)
	parent.add_child(arrow)
	var s := Shapes.new()
	# Flat, so it reads the same from either fixed angle; the wide row trails, the tip leads. A dark
	# rim under it keeps it readable on pale ground.
	var rim := Node3D.new()
	arrow.add_child(rim)
	for row: int in 5:
		s.box(rim,Vector3(0,-0.04,-0.6+row*0.3),Vector3((0.95-row*0.21)*1.5+0.16,0.08,0.32),"3a2414")
	for row: int in 5:
		s.box(arrow,Vector3(0,0,-0.6+row*0.3),Vector3((0.95-row*0.21)*1.5,0.14,0.3),"f2a43a")
	s.flush()
	# A warm amber of its own: readable on pale ground by day and glowing by night.
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("f2a43a")
	glow.emission_enabled = true
	glow.emission = Color("e8902a")
	glow.emission_energy_multiplier = 0.55
	for mesh: Node in arrow.find_children("*","GeometryInstance3D",true,false):
		var instance := mesh as GeometryInstance3D
		if instance.get_parent() == arrow:
			instance.material_override = glow
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrow.scale = Vector3.ONE*ARROW_SCALE
	return arrow

func _bob_arrows(delta: float) -> void:
	_arrow_clock += delta
	var player: Vector2 = map.player_body.global_position
	for id: StringName in arrows:
		var arrow: Node3D = arrows[id]
		var direction: Vector2 = arrow.get_meta("direction")
		var near: bool
		if direction == Vector2.ZERO:
			var door: WorldDoor = map.doors_by_id[id]
			var wall: CollisionShape2D = door.wall_shape()
			var size: Vector2 = (wall.shape as RectangleShape2D).size
			var across: Vector2 = Vector2.RIGHT if size.x < size.y else Vector2.DOWN
			var side: float = signf((wall.global_position-player).dot(across))
			direction = across*(side if side != 0.0 else 1.0)
			near = wall.global_position.distance_to(player) < 600.0
			# A way found by a clue (DoorDefinition.found_by) shows no arrow until it is found.
			var definition: DoorDefinition = GameContent.catalog().door(id)
			if definition != null and not definition.found_by.is_empty() and not door.is_open():
				near = false
			for portal_id: StringName in arrow.get_meta("passages",[]):
				if (entrances[portal_id]["node"] as Node3D).visible:
					near = false
		else:
			near = (arrow.get_parent() as Node3D).visible
		# The way the quest marker leads by (or a door on it): its red arrow stands there instead.
		var way: StringName = &"" if quest_marker == null else quest_marker.get_meta("way",&"")
		if not way.is_empty() and (way == id or (arrow.get_meta("passages",[]) as Array).has(way)):
			near = false
		arrow.visible = near and not _marks_away()
		arrow.rotation.y = atan2(direction.x,direction.y)
		# A door's floats over its lintel, clear of the shut leaf; a passage's over the floor.
		arrow.position.y = float(arrow.get_meta("height",1.0))+sin(_arrow_clock*3.2)*0.2

## The glints, made once the world stands, beside it like the quest marker; away while staged.
func _sync_glints(delta: float) -> void:
	if glints == null:
		if world == null:
			return
		glints = VoxelGlints.new()
		add_child(glints)
		glints.build(map)
		# A command in the middle of a walk-in structure can share the player's
		# position. Keep its sparkle up on the beam, clear of the face.
		var heights: Dictionary = layout.get("glint_heights", {})
		for id: String in heights:
			var point: MeshInstance3D = glints.points.get(StringName(id))
			if point != null:
				point.position.y = float(heights[id])
	glints.advance(delta, _marks_away() or placing())

## The exit arrows and the quest marker are away: the view is staged for a show, or a scene has
## the screen.
func _marks_away() -> bool:
	return staged or _scene_has_screen()

## Keep names, exits and quest markers out of a scene's black bars and the
## scenic view. They follow their usual visibility rules again on return.
func _scene_has_screen() -> bool:
	if _scenic_mix > 0.0:
		return true
	var hud: SharedGameplayUI = map.hud()
	return hud != null and hud.scene_covered()

## The quest marker follows the player's 指路, else the tracked quest (MapAtlas.goal): placed
## anew when the goal or the ledger changes, or what leads there from where the player stands
## (_way_key()), bobbing with the exit arrows meanwhile; over a person it follows them. It stands beside the world (a child of the view, in the world's
## coordinates), not in it: the world is the map's portrait and is rebuilt the same whether a
## quest is on or not.
func _sync_quest_marker() -> void:
	var player: WorldPlayerRuntimeState = map.player_runtime()
	var state: CharacterState = null if player == null else player.state
	var goal: MapAtlas.Goal = null if state == null else MapAtlas.goal(GameContent.catalog(), state, _apart_goal())
	var key: String = "" if goal == null else "%s/%s/%s/%s/%d/%d/%s" % [goal.map_id, goal.zone_id, goal.waypoint, goal.npc_ids, state.quests.size(), state.visited_maps.size(), _way_key(player)]
	if key != _quest_key:
		_quest_key = key
		_place_quest_marker(goal, state)
	if quest_marker == null:
		return
	quest_marker.visible = not _marks_away()
	# A route arrow must not betray a covered exit before the clue it uses.
	var way: StringName = quest_marker.get_meta("way",&"")
	if geometry.fixtures.covers.has(way) and not geometry.fixtures.covers[way].revealed():
		quest_marker.visible = false
	var bob: float = sin(_arrow_clock * 3.2) * 0.2
	if quest_marker.has_meta("npc_ids"):
		_follow_quest_person(bob)
	else:
		quest_marker.position.y = float(quest_marker.get_meta("height", 0.0)) + bob
	var spinner: Node3D = quest_marker.get_node_or_null("Spinner") as Node3D
	if spinner != null:
		spinner.rotation.y = _arrow_clock * QUEST_SPIN


## What the way depends on beside the goal: which part of the map the player stands on, and what the
## gates and the rooms' commands ask (WorldRoute.Walker) — marks and flags, whose disciple they are,
## what they have been through, the weapon in hand, what they carry and wear, the time of day.
func _way_key(player: WorldPlayerRuntimeState) -> String:
	var state: CharacterState = player.state
	return "%d/%d/%d/%s/%s/%d/%s/%s/%s" % [
		GameContent.catalog().ways().part_of(player.world_location().zone_id), state.marks.hash(), player.temp_marks.hash(),
		state.family.family_id, state.apprenticeship.master_teacher_id, state.progression.combat_experience,
		state.equipment.is_primary_hand_empty(), _carried, &"" if map.session == null else map.session.day_phase_id(),
	]


func _apart_goal() -> MapAtlas.Goal:
	var now: int = Time.get_ticks_msec()
	if map.session != null and (_apart_looked_ms < 0 or now - _apart_looked_ms >= APART_LOOK_MS or now < _apart_looked_ms):
		_apart_looked_ms = now
		_apart = WorldLeftBehind.follower_goal(map.session)
		_carried = "%d/%d" % [map.session.player_held_item_ids().hash(), map.session.player_worn_item_ids().hash()]
	return _apart


## The quest marker over the nearest standing one of the people the step is about, else over its
## zone: one who walks off is followed, one who falls or leaves hands it back to the zone.
func _follow_quest_person(bob: float) -> void:
	var ids: Array = quest_marker.get_meta("npc_ids")
	var player: Vector2 = map.player_body.global_position
	var best: StringName = &""
	var nearest: float = INF
	for npc: NpcRuntimeState in map.npc_runtimes():
		if npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD or not actors.has(npc.character_id):
			continue
		var definition_id: StringName = npc.definition().definition_id
		if not ids.has(definition_id) and not ids.has(NpcDefinition.unnamed_id(definition_id)):
			continue
		var body: WorldCharacterBody2D = map.runtime_body_for_character(npc.character_id)
		if body == null or not actors[npc.character_id].visible:
			continue
		var distance: float = body.global_position.distance_squared_to(player)
		if distance < nearest:
			nearest = distance
			best = npc.character_id
	quest_marker.set_meta("over", best)
	# Over a person the arrow says it all; over an empty zone it is named.
	var label := quest_marker.get_node_or_null("Label") as Label3D
	if label != null:
		label.visible = best.is_empty()
	if best.is_empty():
		var point: Vector3 = quest_marker.get_meta("zone_point")
		quest_marker.position = point + Vector3(0, float(quest_marker.get_meta("height", 0.0)) + bob, 0)
		return
	# Over the name over the head, whatever the body's size.
	var head: float = (labels[best].position.y if labels.has(best) else 2.2) + 0.45
	quest_marker.position = actors[best].position + Vector3(0, head + bob, 0)


## The first of the ways that lead to `goal` from where the player stands (MapAtlas.way_to()), or
## its zone (the person the step is about) once one only walks there; nothing when there is no goal
## or no way.
func _place_quest_marker(goal: MapAtlas.Goal, state: CharacterState) -> void:
	if quest_marker != null:
		quest_marker.queue_free()
		quest_marker = null
	if goal == null or world == null:
		return
	var steps: Array[WorldRoute.Step] = MapAtlas.way_to(GameContent.catalog(), state, goal, map.map_id(), map.player_runtime().world_location().zone_id, map.acts.walker())
	if steps.is_empty():
		if goal.map_id == map.map_id():
			_place_quest_spinner(goal.zone_id, goal.waypoint, goal.npc_ids)
		return
	var step: WorldRoute.Step = steps[0]
	if step.portal != null and not entrances.has(step.portal.portal_id):
		# A way a landmark opens (a cliff to climb, a hole to go down) has no entrance to stand
		# over: over the landmark, else over the room it is taken from.
		var opener: Area2D = _landmark_opening(step.portal.portal_id)
		if opener != null:
			_quest_spinner_at(VoxelMapGeometry.point(VoxelGlints._middle(opener)), goal.waypoint)
			quest_marker.set_meta("way", step.portal.portal_id)
			return
		_place_quest_spinner(step.portal.source_zone_id, goal.waypoint, [])
		return
	if step.portal == null:
		# A room command that moves the player (the 铁索 down a cliff): over its service point, or over
		# the ground to look for it on, when finding it is the point (寻风).
		if not step.service.sought_in.is_empty():
			_place_quest_spinner(step.service.sought_in, goal.waypoint, [])
			return
		var point: WorldServicePoint = map.service_point(step.service.service_id)
		if point == null:
			return
		_quest_spinner_at(VoxelMapGeometry.point(point.global_position), goal.waypoint)
		quest_marker.set_meta("way", step.service.service_id)
		return
	# The exit's own amber arrow gives way to this one (_bob_arrows): one red arrow, in its place.
	var entrance: Dictionary = entrances[step.portal.portal_id]
	var direction: Vector2 = _outward(entrance["passage"], step.portal)
	quest_marker = Node3D.new()
	quest_marker.name = "QuestMarker"
	# Follow the exit arrow above raised entrances such as a well rim.
	var lift := float((arrows[step.portal.portal_id] as Node3D).get_meta("height", 1.0))
	quest_marker.position = (entrance["node"] as Node3D).position + Vector3.UP * lift
	quest_marker.set_meta("height", lift)
	quest_marker.set_meta("way", step.portal.portal_id)
	add_child(quest_marker)
	var arrow: Node3D = _arrow(quest_marker, direction)
	arrow.scale = (arrows[step.portal.portal_id] as Node3D).scale * QUEST_ARROW_SCALE
	arrow.rotation.y = atan2(direction.x, direction.y)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(QUEST_GLOW)
	glow.emission_enabled = true
	glow.emission = Color(QUEST_GLOW)
	glow.emission_energy_multiplier = 0.8
	for mesh: Node in arrow.find_children("*", "GeometryInstance3D", true, false):
		var instance := mesh as GeometryInstance3D
		if instance.get_parent() == arrow:
			instance.material_override = glow
	# Over the exit's own name (its label at 1.6 over the floor), clear of it.
	_quest_label(quest_marker, 1.55, goal.waypoint)


## On the target's map: the turning arrow over the person the step is about (`npc_ids`, followed
## by _follow_quest_person), else over the middle of the zone at a head's height.
func _place_quest_spinner(zone_id: StringName, waypoint: bool, npc_ids: Array) -> void:
	var zone: WorldPhysicalZoneArea2D = map.physical_zone(zone_id)
	if zone == null:
		return
	var point: Vector3 = VoxelMapGeometry.point(quest_ground(map, zone.global_rect()))
	_quest_spinner_at(point, waypoint)
	quest_marker.set_meta("target_zone", zone_id)
	if not npc_ids.is_empty():
		quest_marker.set_meta("npc_ids", npc_ids)
		quest_marker.set_meta("zone_point", point)
		_follow_quest_person(0.0)


## The landmark of this map whose use takes `portal_id` (the 山涧's cliff that is climbed).
func _landmark_opening(portal_id: StringName) -> Area2D:
	for landmark_id: StringName in map.landmark_areas:
		var landmark: WorldLandmarkDefinition = GameContent.catalog().landmark(landmark_id)
		if landmark != null and landmark.portal_ids().has(portal_id):
			return map.landmark_areas[landmark_id]
	return null


## Where in `rect` a marker over a room stands: its middle, or, when that is no ground to walk
## on (the 山涧's middle is the stream, a hall's may be a pillar), a walkable cell close by.
static func quest_ground(on: WorldMapController, rect: Rect2) -> Vector2:
	var middle: Vector2 = rect.get_center()
	var tiles: WorldMapStaticNodes = on.static_nodes()
	if tiles.walkable_tile(middle):
		return middle
	# Ring by ring out from the middle, one ring past the first that has ground (a nearer cell
	# may lie at a ring's corner): a long street is not searched end to end.
	var best: Vector2 = middle
	var nearest: float = INF
	var step: float = 16.0
	var rings: int = ceili(maxf(rect.size.x,rect.size.y)/step)
	var last: int = rings
	for ring: int in range(1,rings+1):
		if ring > last:
			break
		for i: int in range(-ring,ring+1):
			for cell: Vector2 in [Vector2(i,-ring),Vector2(i,ring),Vector2(-ring,i),Vector2(ring,i)]:
				var at: Vector2 = middle+cell*step
				if not rect.has_point(at):
					continue
				var gap: float = at.distance_squared_to(middle)
				if gap < nearest and tiles.walkable_tile(at):
					nearest = gap
					best = at
					last = mini(last,ring+1)
	return best


## A small red arrow pointing down, solid (it has a thickness, so it reads as a thing as it
## turns), over `at` at a head's height.
func _quest_spinner_at(at: Vector3, waypoint: bool) -> void:
	quest_marker = Node3D.new()
	quest_marker.name = "QuestMarker"
	quest_marker.position = at + Vector3(0, 2.4, 0)
	quest_marker.set_meta("height", 2.4)
	add_child(quest_marker)
	var spinner := Node3D.new()
	spinner.name = "Spinner"
	quest_marker.add_child(spinner)
	var s := Shapes.new()
	# The head, its rows widening from the tip at the bottom; the shaft over it.
	for row: int in 5:
		s.box(spinner, Vector3(0, 0.07 + row * 0.13, 0), Vector3(0.16 + row * 0.16, 0.13, 0.22), QUEST_GLOW)
	s.box(spinner, Vector3(0, 0.9, 0), Vector3(0.3, 0.5, 0.22), QUEST_GLOW)
	s.flush()
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(QUEST_GLOW)
	glow.emission_enabled = true
	glow.emission = Color(QUEST_GLOW)
	glow.emission_energy_multiplier = 0.6
	for mesh: Node in spinner.find_children("*", "GeometryInstance3D", true, false):
		var instance := mesh as GeometryInstance3D
		instance.material_override = glow
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spinner.scale = Vector3.ONE * 0.8
	_quest_label(quest_marker, 1.35, waypoint)


func _quest_label(parent: Node3D, height: float, waypoint: bool) -> void:
	# TRANSLATORS: the marker's label in the voxel view: where the player chose on the 地图 page (指路), or where the tracked quest leads (目标).
	var label: Label3D = _label(parent, tr("指路") if waypoint else tr("目标"), height)
	label.name = "Label"
	label.modulate = Color("ffd9c2")


## Gate leaves fold away from the standing spot. The reverse view from
## inside the courtyard has no exterior facade, just the far lip of the exit.
func _fit_gate(node: Node3D, id: StringName, size: Vector3, look: Dictionary) -> void:
	for portal_id: StringName in arrows[id].get_meta("passages",[]):
		var frame: Transform3D
		if geometry.portal_frames.has(portal_id):
			frame = geometry.portal_frames[portal_id]
			# A wide interaction shape can span the entire porch, beyond the jambs.
			var span := frame.basis.x.length()*VoxelMapGeometry.UNIT
			look["size"] = [minf(float(look["size"][0]),span),look["size"][1]]
		else:
			var outward := _shape_outward(entrances[portal_id]["passage"])
			var offset := (minf(size.x,size.z)+VoxelMapGeometry.Fixtures.GATE_POST_DEPTH)*0.5
			frame.origin = node.position+Vector3(outward.x,0,outward.y)*offset
			frame.basis = Basis(Vector3.UP,atan2(-outward.x,-outward.y))
		node.position = frame.origin
		look["rotation"] = rad_to_deg(atan2(frame.basis.z.x,frame.basis.z.z))
		return

func _make_shutters() -> void:
	for id: StringName in map.doors_by_id:
		var door: WorldDoor = map.doors_by_id[id]
		var collision: CollisionShape2D = door.wall_shape()
		var rect := collision.shape as RectangleShape2D
		var node := Node3D.new()
		node.position = VoxelMapGeometry.point(collision.global_position)
		world.add_child(node)
		var s := Shapes.new()
		var size := Vector3(rect.size.x/VoxelMapGeometry.UNIT,2.2,rect.size.y/VoxelMapGeometry.UNIT)
		var look: Dictionary = layout.get("door_looks",{}).get(String(id),{})
		if not look.is_empty():
			look = look.duplicate()
			look["size"] = look.get("size",[rect.size.x,rect.size.y])
			# A look is drawn across its own x: a door in a north-south wall (its shape taller
			# than wide) is turned a quarter, or it would lie across the doorway.
			if rect.size.y > rect.size.x and not look.has("rotation"):
				look["rotation"] = 90
				look["size"] = [rect.size.y,rect.size.x]
			if look["kind"]=="old_gate":
				_fit_gate(node,id,size,look)
			var open_keys: Variant = look.get("open",null)
			look.erase("open")
			geometry.draw_look(s,node,look,"door %s" % id)
			if open_keys is Dictionary or open_keys == true:
				# `open`: the look again, for the door standing open (true: the kind's own `open`;
				# a dictionary: keys over the shut look's), in the same place and turned the same way.
				var open: Dictionary = look.duplicate()
				open.merge(open_keys if open_keys is Dictionary else {"open":true},true)
				var swung := Node3D.new()
				swung.position = node.position
				swung.visible = false
				world.add_child(swung)
				var drawn := Shapes.new()
				geometry.draw_look(drawn,swung,open,"door %s standing open" % id)
				drawn.flush()
				opened[id] = swung
		elif geometry.indoor:
			_room_door(node,s,size)
		else:
			s.box(node,Vector3(0,1.1,0),size,"9d4d39")
		s.flush()
		shutters[id] = node
		# 世界演出: a plain leaf (a room's door, the plain shutter) swings — where it hangs shut and
		# half its width along the wall, from its hinge edge (a room door's is the one away from its
		# knob: its own -x, turned as it is). A drawn look (a boulder, a curtain, a gate with its
		# posts and lintel) changes as it did.
		if look.is_empty():
			var half: float = maxf(size.x, size.z)/2.0
			node.set_meta(VoxelTouches.DOOR_AT, node.position)
			node.set_meta(VoxelTouches.DOOR_TURN, node.rotation.y)
			node.set_meta(VoxelTouches.DOOR_SPAN, Vector3(half, 0.0, 0.0).rotated(Vector3.UP, node.rotation.y) if geometry.indoor else (Vector3(half, 0.0, 0.0) if size.x >= size.z else Vector3(0.0, 0.0, half)))

## An indoor 房门: a frame that always stands in the doorway, even in a cut-away wall,
## and a panelled leaf (the shutter node) that shows only while the door is shut.
func _room_door(leaf: Node3D, s: Shapes, size: Vector3) -> void:
	var across: bool = size.x>=size.z
	var width: float = size.x if across else size.z
	var frame := Node3D.new()
	frame.position = leaf.position
	frame.rotation.y = 0.0 if across else PI/2
	world.add_child(frame)
	leaf.rotation.y = frame.rotation.y
	for x: float in [-width/2+0.07,width/2-0.07]:
		s.box(frame,Vector3(x,1.2,0),Vector3(0.14,2.4,0.42),"5c3f2b")
	s.box(frame,Vector3(0,2.44,0),Vector3(width,0.16,0.46),"6e4d37")
	s.box(frame,Vector3(0,0.02,0),Vector3(width-0.14,0.04,0.44),"7a573c")
	s.box(leaf,Vector3(0,1.1,0),Vector3(width-0.18,2.2,0.16),"8f5a3a")
	for y: float in [0.62,1.52]:
		s.box(leaf,Vector3(0,y,0),Vector3(width-0.42,0.66,0.2),"a46a44")
	s.box(leaf,Vector3(width*0.28,1.1,0),Vector3(0.07,0.18,0.24),"c9a35e")

func _reveal_entrances(arriving: bool) -> void:
	var fixtures := geometry.fixtures
	for id: StringName in entrances:
		var entry: Dictionary = entrances[id]
		var passage: WorldPassageArea2D = entry["passage"]
		var visible_way := passage.is_open()
		if fixtures.stairs.has(id):
			fixtures.stairs[id].reveal(visible_way, arriving)
		if fixtures.covers.has(id):
			# The clue is learned immediately. Keep the motion for when the
			# inspection page no longer covers it, unless restoring the room.
			var cover := fixtures.covers[id]
			var hud := map.hud()
			if arriving or hud == null or not hud.details_shown():
				var player := map.player_runtime()
				var found := player != null and player.state != null and not VoxelGlints.still_teaches(fixtures.lessons[id], player.state.marks)
				cover.set_uncovered(found, arriving)
			visible_way = visible_way and cover.revealed()
		var distance: float = passage.global_position.distance_to(map.player_body.global_position)
		# The map is the backdrop while figures stand at their places in a fight.
		if entry.has("bounds") and not (entry["bounds"] as Rect2).has_point(map.player_body.global_position):
			visible_way = false
		(entry["node"] as Node3D).visible = visible_way and distance<900.0 and not placing() and not _scene_has_screen()

func _plant_contacts() -> PackedVector3Array:
	var contacts := PackedVector3Array()
	var player: Vector3 = VoxelMapGeometry.point(map.player_body.global_position)
	contacts.append(player)
	for id: StringName in actors:
		if id != map.player_body.character_id and actors[id].visible and actors[id].position.distance_squared_to(player)<400:
			contacts.append(actors[id].position)
	if geometry.foliage.sward != null:
		for animal: Node3D in geometry.critters:
			contacts.append(animal.position)
	return contacts

## People inside a closed tent are behind the fly. Open it before they
## come within reach, so neither a name nor a pick target leaks through.
func _under_canvas(at: Vector2) -> bool:
	for entry: Dictionary in geometry.cutaway_roofs:
		if entry.has("enclosure") and (entry["node"] as Node3D).visible and (entry["enclosure"] as Rect2).has_point(at):
			return true
	return false


func _open_roofs() -> void:
	var player := VoxelMapGeometry.point(map.player_body.global_position)
	# Open a pavilion as one piece when walking under its eaves. Keep the
	# columns, seats, lights and any staged parent visible independently.
	for entry: Dictionary in geometry.cutaway_roofs:
		var canopy: Node3D = entry["node"]
		var local := canopy.to_local(player)
		var half: Vector2 = entry["half"]
		var margin := 0.0 if canopy.visible else 0.24
		canopy.visible = absf(local.x)>half.x+margin or absf(local.z)>half.y+margin

func _update_occlusion() -> void:
	var targets := PackedVector4Array()
	var axes := PackedVector3Array()
	var visible: Rect2 = get_viewport().get_visible_rect().grow(64)
	var player: Vector3 = VoxelMapGeometry.point(map.player_body.global_position)

	# Everyone on screen, not only those near the player: an opening that appeared only as a
	# person came within a few steps popped in under the player's eyes (owner 2026-11-10).
	var nearby: Array[Node3D] = []
	for actor: Node3D in actors.values():
		if actor.visible:
			nearby.append(actor)
	nearby.sort_custom(func(a: Node3D,b: Node3D) -> bool: return a.position.distance_squared_to(player)<b.position.distance_squared_to(player))
	var aside: Dictionary[Node3D, bool] = _stand_aside()
	for actor: Node3D in nearby:
		if targets.size() >= VoxelOcclusion.LIMIT:
			break
		if aside.has(actor):
			continue
		var model := actor.get_child(0) as Node3D
		# The figure's root stays upright through sitting and falling. Follow the posed
		# frame and the actual head instead, including a child's shorter proportions.
		var centre := model.to_global(Vector3.UP * 0.5)
		var axis := Vector3.ZERO
		if model is Person:
			var person := model as Person
			var foot := person.frame.to_global(Vector3.UP * 0.22)
			var crown := person.torso.to_global(person.head_point(Vector3.UP * 1.78))
			axis = (crown - foot) * 0.5
			centre = foot + axis
		if visible.has_point(camera.unproject_position(centre)):
			# In dense street scenes clear the figure without cutting away
			# a neighbouring stall or string of lanterns as well.
			var reach := float(layout.get("npc_reveal",1.75))
			if actor == actors.get(map.player_body.character_id):
				reach = float(layout.get("player_reveal",1.75))
			if _street_life != null and _performance_bounds.has_point(Vector2(centre.x, centre.z) * VoxelMapGeometry.UNIT):
				reach = 1.25
			targets.append(Vector4(centre.x, centre.y, centre.z, reach))
			axes.append(axis)
	# The player's opening reveals an approached door too. An empty threshold must
	# not punch an independent ghost patch into a roof without a person behind it.
	occlusion.update(camera, targets, axes)

## 战斗界面重做 包 3 (计划四「前景让开」): while a show lends the see-through (a fight under the
## close lens), whoever stands by in its space or before it gives way as dots like the scenery
## (VoxelOcclusion.lend_figure()), and is no subject meanwhile; one who has walked clear is put
## back. Those the show places (its fighters) never. Empty, and no work, outside such a show.
func _stand_aside() -> Dictionary[Node3D, bool]:
	var aside: Dictionary[Node3D, bool] = {}
	if not occlusion.lending():
		return aside
	var to_eye: Vector3 = camera.global_basis.z
	var across: Vector3 = camera.global_basis.x
	for id: StringName in actors:
		var actor: Node3D = actors[id]
		if actor.visible and not _placed.has(id) and occlusion.figure_before_show(actor.position, to_eye, across):
			# (Not one the show is about: VoxelOcclusion.hold_show()'s cast.)
			occlusion.lend_figure(actor)
			if occlusion.figure_lent(actor):
				aside[actor] = true
		elif occlusion.figure_lent(actor):
			occlusion.return_figure(actor)
	return aside

## A projected click uses the same reach and permission checks as E and the old sprites.
func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	var mouse := event as InputEventMouseButton
	var touch := event as InputEventScreenTouch
	if (mouse == null or mouse.button_index != MOUSE_BUTTON_LEFT or not mouse.pressed) and (touch == null or not touch.pressed):
		return
	var at: Vector2 = mouse.position if mouse != null else touch.position
	var selected: StringName = pick_at(at)
	if not selected.is_empty():
		map.selection.on_thing_clicked(selected)
	# Do not pick the hidden flat sprite underneath a projected figure.
	get_viewport().set_input_as_handled()

func pick_at(at: Vector2) -> StringName:
	var nearest: float = INF
	var picked: StringName = &""
	var magnification: float = clampf(_wide_zoom / _zoom_shown, 1.0, CLOSE_SCALE) if _focus_amount > 0.0 else 1.0
	for id: StringName in actors:
		var actor: Node3D = actors[id]
		if id == map.player_body.character_id or not actor.visible:
			continue
		var feet: Vector2 = camera.unproject_position(actor.position)
		var head: Vector2 = camera.unproject_position(actor.position+Vector3.UP*float(actor.get_meta("pick_height",1.85)))
		var width: float = float(actor.get_meta("pick_width",20.0)) * magnification
		var bounds := Rect2(head-Vector2(width,8),Vector2(width*2,feet.y-head.y+16))
		var figure := actor.get_child(0) if actor.get_child_count() > 0 else null
		if (figure is Crawler and figure.leech) or (figure is Flyer and figure.swallowtail):
			var distance: float = figure.pick_distance(camera,at)
			if distance < nearest:
				nearest = distance
				picked = id
		# The muzzle projects outside the body when its neck turns.
		var model := figure as Node3D
		if model is Tiger or (model is Snake and model.dragon):
			var snout: Vector3 = model.muzzle() if model is Tiger else model.dragon_head()
			var face := camera.unproject_position(snout)
			var reach: float = model.pick_radius() if model is Tiger else model.scale.x*0.30
			var radius := face.distance_to(camera.unproject_position(snout+camera.global_basis.x*reach))
			var distance := at.distance_to(face)
			if distance < radius and distance < nearest:
				nearest = distance
				picked = id
		if bounds.has_point(at) and at.distance_to(head)<nearest:
			nearest = at.distance_to(head)
			picked = id
	if not picked.is_empty():
		return picked
	var nearby := map.selection.nearby()
	# A raised glint can be several body lengths from the ground projection.
	if glints != null and layout.has("glint_heights"):
		for thing: WorldNearbyThing in nearby:
			if not layout["glint_heights"].has(thing.id):
				continue
			var point: MeshInstance3D = glints.points.get(thing.id)
			if point != null and point.is_visible_in_tree() and camera.unproject_position(point.global_position).distance_to(at) < 30.0:
				return thing.id
	for thing: WorldNearbyThing in nearby:
		var focus: WorldFocus = map.selection.focus_of(thing,"")
		if focus == null:
			continue
		# A rope can swing far from its ground prompt. Only test the
		# projected line once the 2D selection has admitted the landmark.
		if geometry.shrine_props.pick_lines.has(thing.id):
			var line: Array = geometry.shrine_props.pick_lines[thing.id]
			var last := Vector2.INF
			for joint: Node3D in line:
				var here := camera.unproject_position(joint.global_position)
				if last.is_finite() and Geometry2D.get_closest_point_to_segment(at, last, here).distance_to(at) < 24.0:
					return thing.id
				last = here
		var base := map.screen_position(focus.at())
		if base.distance_to(at)<30:
			return thing.id
		# A board's lettering sits well above the foot of the post.
		if layout.has("prompt_height") and not layout.get("glint_heights", {}).has(thing.id):
			var top := map.screen_position(focus.at(), float(layout["prompt_height"]) * VoxelMapGeometry.UNIT)
			if Geometry2D.get_closest_point_to_segment(at, base, top).distance_to(at)<30:
				return thing.id
	return &""
