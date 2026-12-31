extends RefCounted

const Work = preload("res://tests/runtime/snow_work_income_test.gd")
const Still = preload("res://tests/runtime/snow_south_road_test.gd")
const Interiors = preload("res://tests/presentation/voxel_interiors_test.gd")
var assertions: int = 0
var failures: Array[String] = []

func run_all(tree: SceneTree) -> Dictionary:
	var session: WorldSessionController = Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree,4)
	var map := session.active_map() as WorldMapController
	var view := map.get_node("MapView") as WorldVoxelView
	var button := session.shared_ui().find_child("ViewSide",true,false) as VoxelViewSideButton
	var waiter: WorldCharacterBody2D = map.runtime_body_for_spawn_point(&"snow.inn.main_floor.inn.waiter.1")
	_check(map.place_player(&"snow.inn.main_floor",Vector2(0,-105)),"place within waiter reach")
	await _frames(tree,3)
	# Feed render deltas explicitly: headless speed must not skip the middle of a turn.
	view.set_process(false)
	session.set_process(false)
	var saved: String = GameSaveJsonCodec.encode(Work.capture(session)).text
	var before: Vector2 = map.player_body.global_position
	var focus: Vector3 = VoxelMapGeometry.point(before,0.7)
	var previous: float = _yaw(view)
	Interiors.new()._click(tree,button)
	_check(button.left_view and is_equal_approx(_yaw(view),previous),"click starts a turn without jumping to its destination")
	for i: int in 6:
		view._process(0.1)
		var angle: float = _yaw(view)
		_check(angle<previous and angle>=-PI/4.0-0.001,"left turn advances without overshoot, sample %d" % i)
		var offset: Vector3 = view.camera.position-focus
		_check(absf(Vector2(offset.x,offset.z).length()-30.0)<0.001 and absf(offset.y-26.0)<0.001,"orbit keeps distance and elevation, sample %d" % i)
		_check(view.geometry.side_walls[1].visible==(angle<0.0),"cutaway follows current camera side, sample %d" % i)
		_check_projection(map,view,waiter)
		previous = angle
	_check(absf(_yaw(view)+PI/4.0)<0.001,"turn settles at the exact left preset")
	view._process(1.0)
	_check(is_equal_approx(_yaw(view),previous),"camera remains fixed after the animation")
	_check(map.player_body.global_position==before and GameSaveJsonCodec.encode(Work.capture(session)).text==saved,"a full animated turn changes no physical position, save state or gameplay RNG")
	# Reverse an in-progress turn, starting at its current position rather than a preset.
	Interiors.new()._click(tree,button)
	view._process(0.2)
	var partial: float = _yaw(view)
	_check(partial>-PI/4.0 and partial<0.0,"reverse setup is between the two presets")
	Interiors.new()._click(tree,button)
	_check(is_equal_approx(_yaw(view),partial),"a second click does not snap the camera")
	view._process(0.3)
	_check(_yaw(view)<partial and _yaw(view)>-PI/4.0,"a repeated click turns smoothly back from the current angle")
	view._process(0.3)
	_check(absf(_yaw(view)+PI/4.0)<0.001,"reversal reaches the requested side")
	_check_scenic(map, view, waiter)
	_check(map.player_body.global_position == before and GameSaveJsonCodec.encode(Work.capture(session)).text == saved, "scenic framing changes no position, save state or gameplay RNG")
	# A handoff during a turn inherits its destination, including on a cached return.
	Interiors.new()._click(tree,button)
	view._process(0.2)
	view.set_process(true)
	session.set_process(true)
	_wheel(tree, MOUSE_BUTTON_WHEEL_UP)
	_wheel(tree, MOUSE_BUTTON_WHEEL_UP)
	_check(view.exploration_close and is_equal_approx(view.camera.size, view.base_size()), "wheel up chooses close once, without snapping")
	view._process(0.2)
	_check_projection(map, view, waiter)
	_check(GameSaveJsonCodec.encode(Work.capture(session)).text == saved, "turning and zooming together changes no saved state or RNG")
	var def: MapDefinition = GameContent.catalog().map(MapPlaces.map_of(&"snow.bank"))
	var bank := MapPlaces.enter(session,&"snow.bank",def.entry_spawn_id)
	await _frames(tree,4)
	var bank_view := bank.get_node("MapView") as WorldVoxelView
	_check(not bank_view.left_view and absf(_yaw(bank_view)-PI/4.0)<0.001,"new map immediately inherits the chosen destination")
	_check(bank_view.exploration_close and is_equal_approx(bank_view.camera.size, bank_view.base_size() / WorldVoxelView.CLOSE_SCALE), "new map opens at its own close size")
	bank_view.stage(bank_view.looked_at(), WorldVoxelView.VIEW_HEIGHT, 0.5, 0.0)
	_wheel(tree, MOUSE_BUTTON_WHEEL_DOWN)
	_check(bank_view.exploration_close and is_equal_approx(bank_view.zoom(), 0.5), "the wheel leaves a staged shot alone")
	bank_view.unstage(0.0)
	_check(is_equal_approx(bank_view.zoom(), bank_view.rest_zoom), "unstaging returns to the chosen stop")
	_wheel(tree, MOUSE_BUTTON_WHEEL_DOWN)
	_check(not bank_view.exploration_close, "wheel down chooses far")
	def = GameContent.catalog().map(&"snow.inn")
	map = MapPlaces.enter(session,&"snow.inn.main_floor",def.entry_spawn_id)
	await _frames(tree,4)
	view = map.get_node("MapView") as WorldVoxelView
	_check(absf(_yaw(view)-PI/4.0)<0.001,"returning to a cached map cannot resume an old partial turn")
	_check(not view.exploration_close and is_equal_approx(view.camera.size, view.base_size()), "the cached inn takes the new stop immediately")
	# V / the right stick pressed turns it too (owner 2026-11-22: the button had no key).
	var side_key := InputEventAction.new()
	side_key.action = &"view_side"
	side_key.pressed = true
	var was_left: bool = button.left_view
	Input.parse_input_event(side_key)
	await _frames(tree,2)
	_check(button.left_view != was_left and view.left_view == button.left_view,"the view key turns the view to the other side")
	_check(InputGlyphs.key_names(&"view_side") == PackedStringArray(["V"]) and InputGlyphs.pad_names(&"view_side",InputDevices.PadStyle.XBOX) == PackedStringArray(["RS"]),"the view key is V and the right stick pressed")
	session.free()
	await _frames(tree,2)
	return {"assertions":assertions,"failures":failures}

## TEST-ONLY: drive the view between physics ticks. The runtime tests cover
## where a seat is offered, how the player rests there and what interrupts it.
func _check_scenic(map: WorldMapController, view: WorldVoxelView, waiter: WorldCharacterBody2D) -> void:
	var spot := ScenicSpot.new()
	spot.zone_id = &"snow.inn.main_floor"
	spot.drift = "petals"
	spot.night_drift = "fireflies"
	var ordinary := view.camera.size
	var side := _yaw(view)
	var frame := view.held_frame
	var me := map.player_body.character_id
	var actor: Node3D = view.actors[me]
	var nameplate: Label3D = view.labels[waiter.character_id]
	TestFeel.use()
	view.set_night(false, true)
	map.scenic_rest = spot
	view._process(0.3)
	var near := view.camera.size
	_check(near < ordinary and not nameplate.visible and not view.labels[me].visible, "the push-in clears the names")
	_check(view._seated != null and view._seated.sitting and not view.staged, "the player sits without taking the battle stage")
	view._process(1.3)
	var close := view.camera.size
	_check(close < near and close >= 5.5 and view._focus_layer != null and view._focus_layer.visible, "the close view has depth and leaves room for scenery")
	_check(view._drift != null and view._drift.position.is_equal_approx(actor.position) and view._drift_kind == "petals", "daytime petals are centred on the seat")
	var turned := _yaw(view)
	view._process(1.0)
	_check(absf(turned - _yaw(view)) > 0.01 and absf(_yaw(view) - side) < 0.25 and view.left_view, "a slow arc keeps the chosen side")
	_check_projection(map, view, waiter)
	view.set_night(true, true)
	view._process(1.0)
	view._process(0.5)
	_check(view._drift_kind == "fireflies" and view._drift_gain > 0.0, "the shown night changes the air over the seat")
	map.scenic_rest = null
	view._process(0.2)
	_check(view._seated == null and view.camera.size > close and view.camera.size < ordinary, "stand at once while the camera pulls back")
	view._process(0.4)
	_check(is_equal_approx(view.camera.size, ordinary) and is_equal_approx(_yaw(view), side) and not view._focus_layer.visible, "the wide view and original side are restored")
	_check(view._drift == null and nameplate.visible, "drift released and nearby names back")
	# A battle can take the camera at any point in the orbit.
	view.set_exploration_close(true, false)
	map.scenic_rest = spot
	view._process(0.6)
	map.scenic_rest = null
	view.stage(view.looked_at(), WorldVoxelView.VIEW_HEIGHT, 0.5, 0.0)
	_check(view._drift == null and view._seated == null and not view._focus_layer.visible and is_equal_approx(view.camera.size, ordinary * 0.5), "a staged shot immediately owns the lens")
	view.unstage(0.0)
	view._process(0.1)
	_check(view._focus_layer.visible and is_equal_approx(view.camera.size, ordinary / WorldVoxelView.CLOSE_SCALE) and is_equal_approx(_yaw(view), side), "the close exploration setting survives both shots")
	view.set_exploration_close(false, false)
	view.set_frame(frame, true)
	TestFeel.restore()


func _wheel(tree: SceneTree, direction: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = direction
	event.position = tree.root.get_visible_rect().get_center()
	event.pressed = true
	tree.root.push_input(event, true)
	event.pressed = false
	tree.root.push_input(event, true)

func _check_projection(map: WorldMapController, view: WorldVoxelView, waiter: WorldCharacterBody2D) -> void:
	var world_at := Vector2(40,-50)
	var projected: Vector2 = view.camera.unproject_position(VoxelMapGeometry.point(world_at))
	_check(projected.distance_to(map.view_ground*world_at)<0.01,"ground canvas follows intermediate camera angle")
	var basis: Transform2D = map.player_body.movement_basis
	var right: Vector2 = map.view_ground.basis_xform(basis.x)
	var down: Vector2 = map.view_ground.basis_xform(basis.y)
	_check(right.x>0 and absf(right.y)<0.001 and down.y>0 and absf(down.x)<0.001,"movement stays screen-relative while rotating")
	var actor: Node3D = view.actors[waiter.character_id]
	_check(view.pick_at(view.camera.unproject_position(actor.position+Vector3.UP))==waiter.character_id,"NPC picking follows intermediate camera angle")

func _yaw(view: WorldVoxelView) -> float:
	return atan2(view.camera.basis.z.x,view.camera.basis.z.z)

func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.physics_frame
		await tree.process_frame

func _check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures.append(label)
