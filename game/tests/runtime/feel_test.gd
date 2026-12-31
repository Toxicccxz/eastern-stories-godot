extends RefCounted

## 现代化修正 III B「手感」(DECISIONS「手感」): pacing.json's feel knobs change only how a
## thing shows. The view fades round a walked passage under a world-time hold and names
## the place; the walk eases in and out on a round body that slides; the camera keeps
## inside the map; a ring and a prompt mark what A goes to; NPCs' lines show over their
## heads. Suites run with the feel off (TestFeel); this one turns it on.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const GANGSTER: StringName = &"cloud.npc.gangster"
const TOLL_SHOUT: String = "强盗喝道：呔！此山是我开，此树乃我栽。要想从此过，留下 买路财！"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_data()
	_test_camera_limits()
	await _test_body(tree)
	await _test_slide(tree)
	TestFeel.use()
	var session: WorldSessionController = Work.create_session(tree)
	await tree.process_frame
	session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY: nobody chats or wanders
	await _test_door(tree, session)
	await _test_passage(tree, session)
	await _test_banner_clear(tree, session)
	await _test_toll_bubble(tree, session)
	await _test_running(tree, session)
	session.free()
	TestFeel.restore()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


func _test_data() -> void:
	_check(is_equal_approx(GameContent.catalog().pacing().run_speed_scale, 1.6), "a held run is 160% of the walk")
	var bad_speed: Array[String] = []
	PacingDefinition.from_record(ContentRecordReader.new({"combat_round_ms": 1000, "run_speed_percent": 90}, "pacing", bad_speed))
	_check(bad_speed.size() == 1, "running slower than walking is refused")
	var feel: FeelDefinition = TestFeel.production
	_check(
		[feel.map_fade_out_seconds, feel.map_fade_in_seconds, feel.map_banner_seconds, feel.camera_follow_speed, feel.move_accel_seconds, feel.move_stop_seconds, feel.menu_fade_seconds] == [0.15, 0.2, 1.6, 6.0, 0.08, 0.06, 0.12],
		"pacing.json: 0.15 s dark, 0.2 s back, a 1.6 s banner, camera 6, 0.08 s to full speed, 0.06 s to a stop, the menu in 0.12 s",
	)
	_check(is_equal_approx(feel.bubble_seconds("短句"), 2.5) and is_equal_approx(feel.bubble_seconds("字".repeat(34)), 2.5 + 10 * 0.1), "a bubble 2.5 s, 0.1 s more a character past 24")
	var none: FeelDefinition = FeelDefinition.new()
	_check(none.map_fade_out_seconds == 0.0 and none.bubble_seconds("x") == 0.0 and none.camera_follow_speed == 0.0, "left out: 0, the old look (no fade, no bubble, camera stuck)")
	var errors: Array[String] = []
	PacingDefinition.from_record(ContentRecordReader.new({"combat_round_ms": 1000, "feel": {"map_fade_in_ms": -1, "bubbles": 1}}, "pacing", errors))
	_check(errors.size() == 2, "a negative time and an unknown knob are refused: %s" % [errors])
	_check(feel.phone_view_percent == 75, "pacing.json: a phone's camera rests at 75 % of a map's framing")
	errors.clear()
	PacingDefinition.from_record(ContentRecordReader.new({"combat_round_ms": 1000, "feel": {"phone_view_percent": 120}}, "pacing", errors))
	_check(errors.size() == 1, "a phone's camera never rests farther out than the map's framing: %s" % [errors])


## Exercise real physics clear of traffic with the same player, a wall and a gate.
func _test_running(tree: SceneTree, session: WorldSessionController) -> void:
	session.process_mode = Node.PROCESS_MODE_DISABLED
	var body := WorldCharacterBody2D.new()
	var wall := StaticBody2D.new()
	var gate := WorldSimulationGate.new()
	for node: PhysicsBody2D in [body, wall]:
		var collider := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(34, 34) if node == body else Vector2(20, 500)
		collider.shape = rect
		node.add_child(collider)
		tree.root.add_child(node)
	body.global_position = Vector2(-2000, -2000)
	wall.global_position = body.global_position + Vector2(160, 0)
	body.player_controlled = true
	body.bind_player(session.player_runtime())
	body.bind_world_simulation_gate(gate)
	Input.action_press(&"run")
	await tree.physics_frame
	await tree.physics_frame
	_check(not body.running and body.velocity == Vector2.ZERO, "run alone is still")
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	for frame: int in 6:
		await tree.physics_frame
	_check(body.running and is_equal_approx(body.velocity.length(), 352.0), "no diagonal gain: %s" % body.velocity)
	Input.action_release(&"run")
	Input.action_release(&"move_down")
	for frame: int in 7:
		await tree.physics_frame
	_check(not body.running and body.velocity == Vector2(220, 0), "release run while walking")
	Input.action_press(&"run")
	for frame: int in 6:
		await tree.physics_frame
	_check(body.running and body.velocity == Vector2(352, 0), "accelerate from a walk")
	for frame: int in 18:
		await tree.physics_frame
	_check(not body.running and body.global_position.x <= wall.global_position.x - 26.9, "solid wall stops the stride")
	Input.action_release(&"move_right")
	Input.action_press(&"move_left")
	for frame: int in 6:
		await tree.physics_frame
	_check(body.running, "turn away and run")
	gate.acquire(&"test")
	var paused: Vector2 = body.global_position
	await tree.physics_frame
	gate.release(&"test")
	await tree.physics_frame
	_check(not body.running and body.global_position == paused, "freeze interrupts run, thaw waits for direction release")
	Input.action_release(&"move_left")
	await tree.physics_frame
	_check(not body.movement_input_quarantined(), "the modifier alone does not keep movement locked")
	var state: CharacterState = session.player_runtime().state
	var art: QinggongRules = GameContent.catalog().pacing().qinggong
	state.skills.set_raw_level(SkillIds.DODGE, 0)
	_check(art.duration_ms(state) == 3000, "even a novice can skim for three seconds")
	state.skills.set_raw_level(SkillIds.DODGE, 40)
	_check(art.duration_ms(state) == 7000, "forty levels give four more seconds")
	Input.action_press(&"glide")
	Input.action_press(&"move_left")
	for frame: int in 9:
		await tree.physics_frame
	_check(body.gliding and not body.running and body.velocity == Vector2(-550, 0), "glide takes priority over run")
	_check(body.stamina_fraction() < 1.0, "travel drains stamina")
	state.counters[QinggongRules.SPENT] = QinggongRules.FULL - 1
	for frame: int in 9:
		await tree.physics_frame
	_check(not body.gliding and body.running and body.stamina_fraction() == 0.0, "exhausted runner lands and cannot recover on the run")
	Input.action_release(&"run")
	for frame: int in 9:
		await tree.physics_frame
	_check(not body.gliding and body.stamina_fraction() > 0.0, "walking recovers without repeated takeoffs")
	Input.action_release(&"move_left")
	for frame: int in 8:
		await tree.physics_frame
	var left := body.stamina_fraction()
	art.advance(state, 1.0, false, false, true)
	_check(is_equal_approx(body.stamina_fraction(), left + 0.1), "a ten-second walk restores one bar")
	art.advance(state, 3.0, false, false, false)
	_check(not state.counters.has(QinggongRules.SPENT), "three seconds at rest restore one full bar")
	Input.action_release(&"glide")
	await tree.physics_frame
	Input.action_press(&"move_right")
	Input.action_press(&"glide")
	for frame: int in 5:
		await tree.physics_frame
	_check(body.gliding, "release to take off again")
	for frame: int in 70:
		await tree.physics_frame
	_check(not body.gliding and body.global_position.x <= wall.global_position.x - 26.9, "no gliding through a wall")
	Input.action_release(&"glide")
	Input.action_release(&"move_right")
	body.free()
	wall.free()


func _test_camera_limits() -> void:
	var small: Rect2 = WorldMapController.camera_limits(Rect2(0, 0, 320, 256), Vector2(1152, 648))
	_check(small == Rect2(-416, -196, 1152, 648), "a map smaller than the view sits in its middle: %s" % [small])
	var wide: Rect2 = WorldMapController.camera_limits(Rect2(0, 0, 3000, 400), Vector2(1152, 648))
	_check(wide == Rect2(0, -124, 3000, 648), "wider than the view: its own edges that way, centred the other: %s" % [wide])


func _test_body(tree: SceneTree) -> void:
	var body: WorldNpcBody2D = (load("res://scenes/world/common/world_npc_body.tscn") as PackedScene).instantiate()
	tree.root.add_child(body)
	var circle: CircleShape2D = (body.get_node("CollisionShape2D") as CollisionShape2D).shape as CircleShape2D
	_check(circle != null and circle.radius == 17.0 and body.motion_mode == CharacterBody2D.MOTION_MODE_FLOATING, "a round body as wide as the square, sliding top-down")
	body._turn_to(Vector2(1.0, 0.1))
	var east: Vector2 = body.facing
	body._turn_to(Vector2(-1.0, 0.9))
	_check(east.is_equal_approx(Vector2.RIGHT) and body.facing.is_equal_approx(Vector2(-1.0, 1.0).normalized()), "it faces the way it went, one of eight: %s" % [body.facing])
	TestFeel.use()
	var step: float = 1.0 / 60.0
	var speeds: Array[int] = []
	for _frame: int in 5:
		body.velocity = body._eased_velocity(Vector2(220.0, 0.0), step)
		speeds.append(roundi(body.velocity.x))
	var stops: int = 0
	while body.velocity != Vector2.ZERO and stops < 10:
		body.velocity = body._eased_velocity(Vector2.ZERO, step)
		stops += 1
	_check(speeds == [46, 92, 138, 183, 220] and stops == 4, "full speed in 0.08 s, a stop in 0.06 s: %s, %d frames" % [speeds, stops])
	TestFeel.restore()
	body.velocity = Vector2.ZERO
	_check(body._eased_velocity(Vector2(220.0, 0.0), step) == Vector2(220.0, 0.0), "the feel off: full speed at once")
	body.free()
	await tree.process_frame


## corner_slide_px: into a wall the walk keeps its speed along it; nearly head-on into an
## edge it slips toward the side that is open within the knob's reach, and no further.
func _test_slide(tree: SceneTree) -> void:
	_check(is_equal_approx(TestFeel.production.corner_slide_px, 12.0), "pacing.json: a corner slide of 12 px")
	var wall := StaticBody2D.new()
	var block := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(64, 64)
	block.shape = rect
	wall.add_child(block)
	tree.root.add_child(wall)
	var body: WorldNpcBody2D = (load("res://scenes/world/common/world_npc_body.tscn") as PackedScene).instantiate()
	tree.root.add_child(body)
	body.global_position = Vector2(28, 50) # TEST-ONLY: just under the block, 4 px short of its east edge
	await tree.physics_frame
	await tree.physics_frame
	var step: float = 1.0 / 60.0
	var up := Vector2(0, -220)
	var slipped: Vector2 = body._slid_velocity(up, step, 12.0)
	_check(slipped.distance_to(Vector2(220, 0)) < 0.01, "head-on just short of the edge: it slips east round it at full speed: %s" % [slipped])
	_check(body._slid_velocity(up, step, 6.0) == up, "an edge further than the reach: it just pushes, as before")
	body.global_position = Vector2(0, 50)
	await tree.physics_frame
	_check(body._slid_velocity(up, step, 12.0) == up, "square under the block's middle: no side to slip to")
	var slant: Vector2 = Vector2(1, -1).normalized() * 220.0
	var along: Vector2 = body._slid_velocity(slant, step, 12.0)
	_check(along.distance_to(Vector2(220, 0)) < 0.01, "slanting into it: along the wall at full speed: %s" % [along])
	# With the feel on, frame after frame as _physics_process does it: slide, then ease.
	TestFeel.use()
	body.global_position = Vector2(-20, 50) # TEST-ONLY: under the block, well short of its east end
	body.velocity = Vector2.ZERO
	await tree.physics_frame
	for _frame: int in 10:
		body.velocity = body._eased_velocity(body._slid_velocity(slant, step, 12.0), step)
		body.move_and_slide()
	TestFeel.restore()
	_check(absf(body.velocity.x - 220.0) < 1.0, "eased frame by frame, the walk along the wall settles at full speed: %s" % [body.velocity])
	var other: WorldNpcBody2D = (load("res://scenes/world/common/world_npc_body.tscn") as PackedScene).instantiate()
	tree.root.add_child(other)
	other.global_position = Vector2(300, 300)
	body.global_position = Vector2(306, 336) # TEST-ONLY: just south of another body, a little east
	await tree.physics_frame
	await tree.physics_frame
	_check(body._slid_velocity(up, step, 12.0) == up, "into another body: no slip, the push stays (A5 step aside)")
	other.free()
	body.free()
	wall.free()
	await tree.process_frame


## The view goes dark, the map changes once it is, comes back with the place's name;
## world time and the walk hold meanwhile.
func _test_passage(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var portal: PortalDefinition = null
	var area: WorldPassageArea2D = null
	for candidate: PortalDefinition in GameContent.catalog().portals_for_map(map.map_id()):
		# A door (into or out of a building's own map) is _test_door()'s.
		if candidate.destination_map_id == candidate.source_map_id or WorldResidentMapCoordinator.is_door(candidate):
			continue
		for node: Node in map.find_children("*", "WorldPassageArea2D", true, false):
			if (node as WorldPassageArea2D)._portal == candidate:
				portal = candidate
				area = node
		if portal != null:
			break
	if not _check(portal != null, "a passage to another map on %s" % map.map_id()):
		return
	player.set_world_location(map.location_for_zone(portal.source_zone_id))
	map.player_body.global_position = area.global_position # TEST-ONLY: standing in the passage
	await tree.physics_frame
	var overlay: WorldViewOverlay = session.shared_ui().view_overlay
	map.passage_requested.emit(portal)
	await tree.process_frame
	_check(session.active_map() == map and session.world_time_held() and map.player_body.walk_paused, "first the view darkens: the same map, world time held, the player standing")
	await tree.create_timer(0.1).timeout
	_check(overlay.shade_alpha() > 0.3 and session.active_map() == map, "going dark: %.2f" % overlay.shade_alpha())
	await tree.create_timer(0.1).timeout
	var arrived: WorldMapController = session.active_map() as WorldMapController
	_check(arrived.map_id() == portal.destination_map_id and session.world_time_held(), "dark: the new map, world time still held while the view comes back")
	await tree.create_timer(0.3).timeout
	var region: String = GameContent.catalog().region(player.world_location().region_id).display_name
	_check(overlay.banner_text().begins_with(region) or overlay.banner_text() == GameContent.catalog().zone(player.world_location().zone_id).display_name, "the place's name: %s" % overlay.banner_text())
	_check(overlay.shade_alpha() == 0.0 and not session.world_time_held() and not arrived.player_body.walk_paused and not map.player_body.walk_paused, "back: world time runs, the player walks")


## The place's name and the room's text come together on arrival: neither covers the other or
## the status card, whatever the 界面缩放 and however long the name.
func _test_banner_clear(tree: SceneTree, session: WorldSessionController) -> void:
	var hud: SharedGameplayUI = session.shared_ui()
	var overlay: WorldViewOverlay = hud.view_overlay
	var banner: Control = overlay.get_node("MapBanner")
	var room: Control = overlay.get_node("RoomText")
	_check(hud.visible, "the HUD shows, the card counts")
	# TEST-ONLY: the journey's own opening scroll would open among these; only the one below is wanted.
	hud.growth_moments.take_in()
	hud.growth_moments.held = true
	for percent: int in ApplicationUiScale.PERCENTS:
		tree.root.content_scale_factor = ApplicationUiScale.factor(percent) # TEST-ONLY: what the setting does
		await tree.process_frame
		# A name wider than the screen (Spanish): on two lines, still on it.
		for name: String in ["", "长".repeat(14), "Pabellón Nevado · Campo de entrenamiento del Salón del Viento Puro"]:
			overlay._show_banner(1.0) # TEST-ONLY: the arrival's banner
			if not name.is_empty():
				overlay._banner_text.text = name # TEST-ONLY: wider than the gap beside the card
			hud.describe_again()
			await tree.process_frame
			await tree.process_frame
			var size: String = "%d%% %d wide" % [percent, banner.size.x]
			_check(not overlay.banner_text().is_empty() and not overlay.room_text().is_empty(), "%s: both show" % size)
			_check(not banner.get_rect().intersects(room.get_rect()), "%s: the name clear of the room's text: %s %s" % [size, banner.get_rect(), room.get_rect()])
			_check(not banner.get_rect().intersects(hud.card_rect()), "%s: and of the card: %s %s" % [size, banner.get_rect(), hud.card_rect()])
			_check(hud.get_viewport().get_visible_rect().encloses(banner.get_rect()), "%s: on the screen: %s" % [size, banner.get_rect()])
		var corner := room.position
		var scroll := hud.growth_moments.quest_banner
		scroll.fit_hud(hud.card_rect().end.x, 0.0)
		scroll.present("主线", "任务更新　寻剑令", "去镇前的广场。", HudArt.RED, 3.0, hud.player_objective, &"")
		overlay._place_room()
		_check(not room.get_rect().intersects(scroll.paper_rect()) and hud.get_viewport().get_visible_rect().encloses(room.get_rect()), "room note clear of the open objective: %s %s" % [room.get_rect(), scroll.paper_rect()])
		scroll.hide()
		overlay._place_room()
		_check(room.position == corner, "the room note returns to its corner")
	hud.growth_moments.held = false
	tree.root.content_scale_factor = 1.0
	await tree.process_frame


## Out of the inn by its door (a building's own map, DECISIONS「地图重构」): the shorter
## door_fade_* and no banner, the room's description names the place.
func _test_door(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var portal: PortalDefinition = GameContent.catalog().portal(&"snow.inn.east")
	var area: WorldPassageArea2D = MapPlaces.passage(map, portal.portal_id)
	if not _check(map.map_id() == SnowWorldDefinitions.INN_MAP_ID and area != null and WorldResidentMapCoordinator.is_door(portal), "in the inn, by its door"):
		return
	map.player_body.global_position = area.global_position # TEST-ONLY: standing in the doorway
	await tree.physics_frame
	var overlay: WorldViewOverlay = session.shared_ui().view_overlay
	map.passage_requested.emit(portal)
	await tree.process_frame
	_check(session.active_map() == map and session.world_time_held(), "the door darkens the view too, world time held")
	await tree.create_timer(0.15).timeout
	var arrived: WorldMapController = session.active_map() as WorldMapController
	_check(arrived.map_id() == SnowWorldDefinitions.OUTDOOR_MAP_ID, "out on the square sooner than a map's fade (0.08 s, not 0.15)")
	await tree.create_timer(0.2).timeout
	_check(overlay.banner_text().is_empty(), "no banner through a door: %s" % overlay.banner_text())
	_check(overlay.shade_alpha() == 0.0 and not session.world_time_held(), "back in 0.12 s: world time runs")


## The robber's shout: over his head in red, after the ridge's description in the log; the
## ring and the prompt on him.
func _test_toll_bubble(tree: SceneTree, session: WorldSessionController) -> void:
	session.handoff_to(&"cloud.outdoor", &"cloud.dragonhill.nroad", &"cloud.dragonhill.nroad", &"cloud.dragonhill.nroad.snow_entry")
	await tree.create_timer(0.3).timeout
	var map: WorldMapController = session.active_map() as WorldMapController
	var hud: SharedGameplayUI = session.shared_ui()
	var robber: NpcRuntimeState = null
	for npc: NpcRuntimeState in map.resident_npcs():
		if npc.definition().definition_id == GANGSTER and npc.exists_in_map:
			robber = npc
			break
	if not _check(robber != null, "a robber on the ridge"):
		return
	var said: int = hud.log_lines().size()
	map.player_body.global_position = map.runtime_body_for_character(robber.character_id).global_position + Vector2(0, 60) # TEST-ONLY: in his reach
	session.player_runtime().set_world_location(map.location_for_zone(&"cloud.dragonhill.hummock"))
	await tree.physics_frame
	await tree.physics_frame
	map._process(0.05)
	var lines: Array[String] = hud.log_lines().slice(said)
	var shout: int = lines.find(TOLL_SHOUT)
	_check(shout > 0 and lines.slice(0, shout).any(func(line: String) -> bool: return line.begins_with("【")), "the ridge's description, then the shout: %s" % [lines])
	_check(hud.speech_bubbles.text_of(robber.character_id) == "呔！此山是我开，此树乃我栽。要想从此过，留下 买路财！", "over his head, without his name: %s" % hud.speech_bubbles.text_of(robber.character_id))
	hud.nearby.refresh()
	hud.focus_marker._process(0.2)
	var focus: WorldFocus = hud.focus_marker.focus()
	_check(focus != null and focus.thing != null and focus.thing.id == robber.character_id and hud.focus_marker.prompt_text() == "交互", "the prompt (交互) on him: %s" % hud.focus_marker.prompt_text())
	_check(WorldSpeechBubbles.bubble_text("店小二懒洋洋地打了个哈欠。") == "店小二懒洋洋地打了个哈欠。" and WorldSpeechBubbles.bubble_text("店小二说道：客官里边请。") == "客官里边请。", "a said line loses its speaker; something done keeps it")
	TestFeel.restore()
	hud.npc_says(robber, [ColoredLine.new("强盗喝道：站住！")], ["强盗喝道：站住！"])
	_check(hud.speech_bubbles.text_of(robber.character_id) != "站住！", "the feel off: no new bubble")
	TestFeel.use()
	map.player_body.global_position = map.physical_zone(&"cloud.dragonhill.nroad").global_rect().get_center()
	session.player_runtime().set_world_location(map.location_for_zone(&"cloud.dragonhill.nroad"))
	await tree.physics_frame


func _check(condition: bool, message: String) -> bool:
	_count += 1
	if not condition:
		_failures.append(message)
	return condition
