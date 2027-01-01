extends RefCounted

## 过场演出 B (DECISIONS「过场动作」): what a scene's steps show besides their words — in the 逆灵宫
## 后殿, with 商玦 and 玄冥子 standing there (the 唤首 scene itself stopped before its first line,
## then played whole at the end):
## - every action word: where it starts and where it ends (the 2D body for what moves, the pose
##   told to the view for the rest), the player's own figure turning to whoever speaks;
## - one press takes a line on and everything under way is at its end; a line that goes on by
##   itself waits for its action; actions after the last line hold the world, then the scene goes on;
## - who walked is back where it stood when the scene is over, unless told to stay; cut short
##   (the box shut, the map left, a fight) everyone is where they belong at once and who was to
##   leave has left;
## - the shots (near, two, look, wide), their light, and a fight keeping the camera;
## - a 主线场面 named by a step plays once, with its step, and its own trigger still works alone;
## - the feel off: nothing is shown and every step is as it was;
## - 唤首 pressed through: each beat shown, the same people gone and come as before.

const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Still := preload("res://tests/runtime/snow_south_road_test.gd")
const MapPlaces := preload("res://tests/support/map_places.gd")
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const SHANG: StringName = &"native.npc.shang_jue"
const XUAN: StringName = &"native.npc.xuan_mingzi"
const SHADE: StringName = &"native.npc.headless_shade"
const RUNNER: StringName = &"native.npc.hell_runner"
const KEY: StringName = &"native:niling/cell_key"
const ALTAR: StringName = &"niling.altar"
const SOUTH_DOOR: StringName = &"niling.altar.door"
const NORTH_DOOR: StringName = &"niling.master.door"
const BEHIND: StringName = &"niling.altar.master_return"
const SCENE_MARK: String = "见过唤首"

var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	TestFeel.use()
	var session: WorldSessionController = await _altar(tree, true)
	if session != null:
		_check_words(session)
		_check_things(session)
		await _check_moves(tree, session)
		_check_press(session)
		await _check_auto(tree, session)
		await _check_home(tree, session)
		await _check_shots(tree, session)
		await _check_figures(tree, session)
		await _check_contact(tree, session)
		await _check_escape(tree, session)
		await _check_fx(tree, session)
		await _check_come_and_go(tree, session)
		# (It frees this session and goes on in a fresh one: its people are spent by then.)
		await _check_cut_short(tree, session)
	await tree.process_frame
	await _check_fight(tree)
	await _check_the_scene(tree)
	await _check_snatch(tree)
	await _check_charge(tree)
	await _check_props(tree, &"green.path0", &"green.path0.cave_return", [&"embrace", &"lead_children"])
	await _check_props(tree, &"village.seal_altar", &"village.seal_altar.pool_arrival", [&"surface"])
	await _check_props(tree, &"niling.yard", &"niling.yard.hall_return", [&"hold_sword", &"give_order", &"wheel_round", &"press_in"])
	await _check_props(tree, &"cloud.god2", &"", [&"press_list", &"turn_list", &"name_list"])
	await _check_props(tree, &"choyin.n_gate", &"choyin.n_gate.road_arrival", [&"drop_bundle"])
	await _check_props(tree, &"choyin.n_gate", &"choyin.n_gate.road_arrival", [&"whittle", &"lift_arm"])
	await _check_props(tree, &"latemoon.latemoon1", &"latemoon.latemoon1.dance_arrival", [&"escort_kin", &"follow_sheathed", &"grip_token", &"shelter_kin", &"return_together"])
	await _check_props(tree, &"latemoon.latemoon1", &"latemoon.latemoon1.dance_arrival", [&"escort_kin", &"follow_sheathed", &"shelter_kin", &"return_together"])
	await _check_props(tree, &"green.cavehall", &"green.cavehall.stoneroom_arrival", [&"set_staff", &"prostrate", &"open_eyes"])
	await _check_props(tree, &"temple.temple1", &"temple.temple1.square_entry", [&"greet_at_altar", &"rise_at_altar"])
	await _check_props(tree, &"waterfog.guildhall", &"", [&"press_armrest"])
	await _check_props(tree, &"choyin.n_street1", &"", [&"survey_lane", &"lift_wineskin"])
	await _check_props(tree, &"city.xiangguo_hall", &"", [&"cross_sill", &"still_brush", &"raise_tea", &"approach_desk"])
	await _check_props(tree, &"sanyen.temple", &"sanyen.temple.road1_entry", [&"offer_leaf", &"hush_chant", &"lower_beads"])
	await _check_props(tree, &"snow.innerhall", &"", [&"guide_wrist", &"rest_shield", &"watch_lesson"])
	await _check_props(tree, &"canyon.road", &"canyon.road.snow_arrival", [&"bar_road", &"shove_barrow", &"spring_out"])
	await _check_props(tree, &"canyon.camp8", &"", [&"lay_sword", &"escort_out", &"cloak_out"])
	await _check_props(tree, &"niling.winch", &"niling.winch.rope_arrival", [&"unpack_book", &"chant", &"part_gate", &"file_out", &"welcome"])
	await _check_props(tree, &"choyin.s_street2", &"choyin.s_street2.hotel1_return", [&"grip_hilt", &"surround"])
	await _check_props(tree, &"fanfang.shield_yard", &"fanfang.shield_yard.gate_arrival", [&"enter"])
	await _check_props(tree, &"village.lakebottom2", &"village.lakebottom2.pool_return", [&"dragon_sweep"])
	await _check_props(tree, &"choyin.yamen", &"choyin.yamen.hall_entry", [&"stay_block", &"seal_letter"])
	await _check_props(tree, &"guanbei.steppe_road", &"guanbei.steppe_road.worksite_return", [&"cart_in", &"cart_out"])
	await _check_props(tree, &"imperial.throne_hall", &"imperial.throne_hall.square_entry", [&"set_table", &"unroll"])
	await _check_props(tree, &"imperial.throne_hall", &"imperial.throne_hall.square_entry", [&"open_ranks", &"hand", &"dismiss_ranks"])
	await _check_props(tree, &"imperial.throne_hall", &"imperial.throne_hall.square_entry", [&"dismiss_ranks"])
	await _check_props(tree, &"imperial.front_hall", &"", [&"close_journal", &"show_key"])
	await _check_props(tree, &"imperial.front_hall", &"", [&"flinch_seated", &"show_key"])
	TestFeel.restore()
	await _check_feel_off(tree)
	return {"assertions": assertions, "failures": failures}


# --- each word, where it starts and ends ---


## The words that pose a figure: the pose told to the view, how far, and what is kept after.
func _check_words(session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var stage: WorldMapStaging = map.staging
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var shang: NpcRuntimeState = _npc(map, SHANG)
	var xuan: NpcRuntimeState = _npc(map, XUAN)
	var me: StringName = session.player_runtime().character_id
	var player: WorldCharacterBody2D = map.player_body
	var xuan_body: WorldCharacterBody2D = map.runtime_body_for_character(xuan.character_id)
	var shang_body: WorldCharacterBody2D = map.runtime_body_for_character(shang.character_id)
	# face: he turns to the player; the player turns to whoever speaks, by themselves.
	_tell(map, xuan, [{"say": "一", "do": {"act": "face", "toward": "player"}}])
	_check(box.is_open() and stage.busy(), "a staged line is read in the box")
	_check(xuan_body.facing.is_equal_approx(_toward(xuan_body.global_position, player.global_position)), "face: 玄冥子 looks at the player: %s" % xuan_body.facing)
	_check(player.facing.is_equal_approx(_toward(player.global_position, xuan_body.global_position)), "the player turns to who speaks: %s" % player.facing)
	_check(is_equal_approx(stage.left_seconds(), SceneStage.seconds(&"face")) and stage.left_seconds() > 0.0, "the turn takes its time: %s" % stage.left_seconds())
	stage.advance(SceneStage.seconds(&"face") + 0.01)
	_check(is_zero_approx(stage.left_seconds()) and stage.busy(), "then it is over; the page is still read")
	_check(session.presentation_frozen() and not stage.between(), "the world held by the page, not by the staging")
	box.advance()
	_check(not box.is_open() and not stage.busy() and not stage.between(), "read out with nothing under way: nothing held")
	# bow: down and up again, toward the one bowed to.
	_tell(map, xuan, [{"say": "二", "do": {"act": "bow", "toward": String(SHANG)}}])
	_check(xuan_body.facing.is_equal_approx(_toward(xuan_body.global_position, shang_body.global_position)), "bow: turned to 商玦")
	_check(stage.pose(xuan.character_id) == WorldMapStaging.POSE_BOW and is_zero_approx(stage.pose_amount(xuan.character_id)), "bow begins upright")
	stage.advance(SceneStage.seconds(&"bow") * 0.5)
	_check(stage.pose(xuan.character_id) == WorldMapStaging.POSE_BOW and is_equal_approx(stage.pose_amount(xuan.character_id), 1.0), "half-way it is bent low: %s" % stage.pose_amount(xuan.character_id))
	stage.advance(SceneStage.seconds(&"bow") * 0.5 + 0.01)
	_check(stage.pose(xuan.character_id).is_empty() and is_zero_approx(stage.pose_amount(xuan.character_id)), "and up again when it is over")
	box.advance()
	# kneel stays until rise; the player's figure kneels when told to.
	_tell(map, xuan, [
		{"say": "三", "do": ["kneel", {"who": "player", "act": "kneel"}]},
		{"say": "四"},
		{"say": "五", "do": ["rise", {"who": "player", "act": "rise"}]},
	])
	stage.advance(SceneStage.seconds(&"kneel") * 0.5)
	_check(stage.pose(xuan.character_id) == WorldMapStaging.POSE_KNEEL and stage.pose_amount(xuan.character_id) > 0.3 and stage.pose_amount(xuan.character_id) < 0.7, "kneel: on the way down: %s" % stage.pose_amount(xuan.character_id))
	_check(stage.pose(me) == WorldMapStaging.POSE_KNEEL, "the player's figure kneels too")
	stage.advance(SceneStage.seconds(&"kneel"))
	_check(stage.pose(xuan.character_id) == WorldMapStaging.POSE_KNEEL and is_equal_approx(stage.pose_amount(xuan.character_id), 1.0) and is_zero_approx(stage.left_seconds()), "down, and it stays down")
	box.advance()
	_check(stage.pose(xuan.character_id) == WorldMapStaging.POSE_KNEEL and stage.pose(me) == WorldMapStaging.POSE_KNEEL, "still kneeling on the next line")
	box.advance()
	_check(stage.pose(xuan.character_id) == WorldMapStaging.POSE_KNEEL and is_equal_approx(stage.pose_amount(xuan.character_id), 1.0), "rise begins from the knees")
	stage.advance(SceneStage.seconds(&"rise") + 0.01)
	_check(stage.pose(xuan.character_id).is_empty() and stage.pose(me).is_empty(), "rise: both up")
	box.advance()
	# draw keeps the weapon out until sheathe.
	_tell(map, shang, [{"say": "六", "do": "draw"}, {"say": "七", "do": "sheathe"}])
	_check(stage.pose(shang.character_id) == WorldMapStaging.POSE_GUARD and stage.weapon_of(shang.character_id) == String(shang.character_state.equipment.primary_weapon_skill_type()), "draw: on guard, its own weapon: '%s'" % stage.weapon_of(shang.character_id))
	stage.advance(SceneStage.seconds(&"draw") + 0.01)
	_check(stage.pose(shang.character_id) == WorldMapStaging.POSE_GUARD, "the weapon stays out")
	box.advance()
	_check(stage.pose(shang.character_id).is_empty() and stage.left_seconds() > 0.0, "sheathe: put away, over its time")
	stage.advance(SceneStage.seconds(&"sheathe") + 0.01)
	box.advance()
	# fall lies until rise.
	_tell(map, xuan, [{"say": "八", "do": "fall"}, {"say": "九", "do": "rise"}])
	stage.advance(SceneStage.seconds(&"fall") + 0.01)
	_check(stage.pose(xuan.character_id) == WorldMapStaging.POSE_FALL and is_equal_approx(stage.pose_amount(xuan.character_id), 1.0), "fall: down on its back, and stays")
	_check(xuan.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE, "the picture only: he is not felled")
	box.advance()
	stage.advance(SceneStage.seconds(&"rise") + 0.01)
	_check(stage.pose(xuan.character_id).is_empty(), "rise: up from lying")
	box.advance()
	# startle, shiver, reach.
	_tell(map, xuan, [
		{"say": "十", "do": ["startle", {"who": "player", "act": "shiver"}]},
		{"say": "十一", "do": {"act": "reach", "hold": true}},
		{"say": "十二", "do": {"act": "shiver", "hold": true}},
		{"say": "十三", "do": {"act": "face", "toward": "player"}},
	])
	_check(stage.hops(xuan.character_id) == 1 and stage.shivers(me) and not stage.shivers(xuan.character_id), "startle: one start; the player shivers")
	stage.advance(SceneStage.seconds(&"shiver") + 0.01)
	_check(not stage.shivers(me), "a shiver passes")
	box.advance()
	stage.advance(SceneStage.seconds(&"reach") + 0.01)
	_check(stage.pose(xuan.character_id) == WorldMapStaging.POSE_REACH and is_equal_approx(stage.pose_amount(xuan.character_id), 1.0), "reach, kept up: hands still out")
	box.advance()
	_check(stage.pose(xuan.character_id).is_empty() and stage.shivers(xuan.character_id), "the next action lets the hands go; he shivers")
	stage.advance(SceneStage.seconds(&"shiver") + 0.01)
	_check(stage.shivers(xuan.character_id), "a shiver kept up goes on")
	box.advance()
	_check(not stage.shivers(xuan.character_id), "until his next action")
	box.advance()
	_check(stage.directed(xuan.character_id) and stage.directed(shang.character_id), "the scene's people are its own until it is over")
	_end(map, box)
	_check(not stage.shows() and not stage.directed(xuan.character_id) and stage.hops(xuan.character_id) == 0, "over: every pose let go, nobody directed")


## hand and toss: the thing in the air between two, nothing given by it.
func _check_things(session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var stage: WorldMapStaging = map.staging
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var shang: NpcRuntimeState = _npc(map, SHANG)
	var xuan: NpcRuntimeState = _npc(map, XUAN)
	var me: StringName = session.player_runtime().character_id
	var held: int = session.player_inventory_rows().size()
	var look: Dictionary = SceneStage.part("flight")
	for word: String in ["toss", "hand"]:
		_tell(map, shang, [{"emote": "抛", "do": {"act": word, "item": String(KEY), "to": String(XUAN)}}])
		var whole: float = SceneStage.seconds(StringName(word))
		_check(stage.flights().is_empty() and stage.pose(shang.character_id) == WorldMapStaging.POSE_GIVE, "%s begins with the giver's arm, the thing still in hand" % word)
		stage.advance(whole * (float(look["from"]) + float(look["to"])) / 2.0)
		var flying: Array[Array] = stage.flights()
		_check(flying.size() == 1 and flying[0][0] == shang.character_id and flying[0][1] == xuan.character_id and flying[0][2] == KEY and flying[0][3] == StringName(word), "%s: the key in the air from 商玦 to 玄冥子: %s" % [word, flying])
		_check(flying.size() == 1 and float(flying[0][4]) > 0.3 and float(flying[0][4]) < 0.7, "half-way across")
		_check(stage.pose(xuan.character_id) == WorldMapStaging.POSE_CATCH, "the other's hand comes up for it")
		stage.advance(whole)
		_check(stage.flights().is_empty() and stage.pose(shang.character_id).is_empty() and stage.pose(xuan.character_id).is_empty(), "%s over: nothing in the air, both at ease" % word)
		box.advance()
	# To the player too; nothing changes hands by it (a `give` step does that).
	_tell(map, shang, [{"emote": "递", "do": {"act": "hand", "item": String(KEY), "to": "player"}}])
	stage.advance(SceneStage.seconds(&"hand") * 0.5)
	_check(stage.flights().size() == 1 and stage.flights()[0][1] == me and stage.pose(me) == WorldMapStaging.POSE_CATCH, "handed to the player: their hand comes up")
	box.advance()
	_check(session.player_inventory_rows().size() == held, "the picture only: the player's pack is as it was")
	_end(map, box)


## What moves the body: a step back, a walk to a spot and beside someone; the 2D map's own.
func _check_moves(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var stage: WorldMapStaging = map.staging
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var shang: NpcRuntimeState = _npc(map, SHANG)
	var xuan: NpcRuntimeState = _npc(map, XUAN)
	var player: WorldCharacterBody2D = map.player_body
	var xuan_body: WorldCharacterBody2D = map.runtime_body_for_character(xuan.character_id)
	var shang_body: WorldCharacterBody2D = map.runtime_body_for_character(shang.character_id)
	var stood: Vector2 = xuan_body.global_position
	var player_stood: Vector2 = player.global_position
	# step_back: away from the player, eyes on them; the player from whoever speaks.
	_tell(map, xuan, [{"say": "一", "do": ["step_back", {"who": "player", "act": "step_back"}]}])
	stage.advance(SceneStage.seconds(&"step_back") * 0.5)
	var half: float = xuan_body.global_position.distance_to(stood)
	_check(half > 4.0 and half < SceneStage.step_back_px() - 4.0, "step_back: half a step: %s" % half)
	stage.advance(SceneStage.seconds(&"step_back"))
	_check(is_equal_approx(xuan_body.global_position.distance_to(stood), SceneStage.step_back_px()) and xuan_body.global_position.distance_to(player_stood) > stood.distance_to(player_stood), "a step away from the player: %s" % xuan_body.global_position)
	_check(xuan_body.facing.is_equal_approx(_toward(stood, player_stood)) and not xuan_body.facing_held, "still looking at them")
	_check(is_equal_approx(player.global_position.distance_to(player_stood), SceneStage.step_back_px()) and player.global_position.distance_to(stood) > player_stood.distance_to(stood), "the player a step away from who speaks: %s" % player.global_position)
	_check(MapPlacementValidator.is_valid_character_position(map, ALTAR, xuan_body.global_position) and MapPlacementValidator.is_valid_character_position(map, ALTAR, player.global_position), "both stand where a body may stand")
	box.advance()
	_end(map, box)
	map.npc_life.npc_walker().finish_all()
	map.place_player(ALTAR, player_stood)
	xuan_body.global_position = stood
	await _physics(tree, 3)
	# Pressed half-way: the step is at its end, and the body's own next steps do not turn it.
	_tell(map, xuan, [{"say": "一", "do": ["step_back", {"who": "player", "act": "step_back"}]}, {"say": "二"}])
	stage.advance(SceneStage.seconds(&"step_back") * 0.3)
	await _physics(tree, 2)
	box.advance()
	_check(is_equal_approx(xuan_body.global_position.distance_to(stood), SceneStage.step_back_px()), "pressed: the step is whole")
	await _physics(tree, 3)
	_check(xuan_body.facing.is_equal_approx(_toward(stood, player_stood)) and not xuan_body.facing_held, "he still looks at the player after his body's own steps: %s" % xuan_body.facing)
	_check(player.facing.is_equal_approx(_toward(player_stood, stood)) and not player.facing_held, "and the player at him: %s" % player.facing)
	box.advance()
	_end(map, box)
	_check(xuan_body.global_position.is_equal_approx(stood) or map.npc_life.npc_walker().is_walking(xuan.character_id), "over: 玄冥子 back where he stood (or on his way)")
	map.npc_life.npc_walker().finish_all()
	_check(xuan_body.global_position.distance_to(stood) < 2.0, "at his spot again: %s" % xuan_body.global_position)
	_check(player.global_position.distance_to(player_stood) > 4.0, "the player is not walked back: theirs to walk")
	map.place_player(ALTAR, player_stood)
	# walk to a spawn point: over the walkable ground, at the staged speed, ending on it.
	var behind: Vector2 = map.resolve_spawn_marker(BEHIND).global_position
	var from: Vector2 = shang_body.global_position
	_tell(map, shang, [{"emote": "走", "do": {"act": "walk", "to": String(BEHIND)}}])
	var whole: float = stage.left_seconds()
	_check(whole * SceneStage.walk_speed() >= from.distance_to(behind) and whole > 1.5, "walk: a way round the altar, %.1f s at the staged speed" % whole)
	stage.advance(1.0)
	_check(is_equal_approx(stage.left_seconds(), whole - 1.0) and shang_body.global_position.distance_to(from) > 40.0 and shang_body.global_position.distance_to(from) <= SceneStage.walk_speed() + 0.5, "a second on: %s px along" % shang_body.global_position.distance_to(from))
	await _frames(tree, 2)
	_check((shang_body.get_node("CollisionShape2D") as CollisionShape2D).disabled, "walking, he goes through people as any walker does")
	_check(not (shang_body.get_node("AggressionPresence/CollisionShape2D") as CollisionShape2D).disabled, "his presence is left alone: he notices and forgets nobody by a scene's walk")
	# Another window's hold (the menu) stops the walk where it is; the page's own does not.
	var held_at: Vector2 = shang_body.global_position
	session.hold_world_time(&"menu")
	stage.advance(1.0)
	_check(shang_body.global_position.is_equal_approx(held_at), "the menu open: he stands where he was")
	session.release_world_time(&"menu")
	stage.advance(whole)
	_check(shang_body.global_position.distance_to(behind) < 1.0 and is_zero_approx(stage.left_seconds()), "there: %s" % shang_body.global_position)
	await _frames(tree, 2)
	_check(not (shang_body.get_node("CollisionShape2D") as CollisionShape2D).disabled, "standing again, he is solid again")
	_check(shang.world_location().zone_id == ALTAR, "his room is the map's own")
	box.advance()
	# walk beside someone: a free spot by them, on the side he came from.
	_tell(map, shang, [{"emote": "走", "do": {"act": "walk", "to": String(XUAN)}}])
	stage.advance(60.0)
	var gap: float = shang_body.global_position.distance_to(xuan_body.global_position)
	_check(gap >= 40.0 and gap <= 100.0 and MapPlacementValidator.is_valid_character_position(map, ALTAR, shang_body.global_position), "walk to someone ends beside them: %s px" % gap)
	box.advance()
	_end(map, box)
	map.npc_life.npc_walker().finish_all()
	_check(shang_body.global_position.distance_to(from) < 2.0, "over: 商玦 back at his spot")
	await _frames(tree, 2)


# --- the page and the action ---


## One press takes the line on: what is under way is at its end at once.
func _check_press(session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var stage: WorldMapStaging = map.staging
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var shang: NpcRuntimeState = _npc(map, SHANG)
	var xuan: NpcRuntimeState = _npc(map, XUAN)
	var shang_body: WorldCharacterBody2D = map.runtime_body_for_character(shang.character_id)
	var behind: Vector2 = map.resolve_spawn_marker(BEHIND).global_position
	_tell(map, shang, [
		{"emote": "走", "do": [{"act": "walk", "to": String(BEHIND)}, {"who": String(XUAN), "act": "kneel"}, {"act": "toss", "item": String(KEY), "to": String(XUAN)}]},
		{"say": "二", "do": {"who": String(XUAN), "act": "bow"}},
		{"say": "三"},
	])
	stage.advance(0.3)
	_check(stage.left_seconds() > 1.0 and shang_body.global_position.distance_to(behind) > 60.0, "a walk, a kneel and a toss under way")
	box.advance()
	_check(shang_body.global_position.distance_to(behind) < 1.0, "pressed: he is at the walk's end, not half-way: %s" % shang_body.global_position)
	_check(stage.pose(xuan.character_id) == WorldMapStaging.POSE_BOW and stage.flights().is_empty(), "the kneel over (the next line's bow has begun), nothing left in the air")
	_check(is_equal_approx(stage.left_seconds(), SceneStage.seconds(&"bow")), "only the new line's action runs: %s" % stage.left_seconds())
	box.advance()
	_check(stage.pose(xuan.character_id) == WorldMapStaging.POSE_KNEEL and is_zero_approx(stage.left_seconds()), "pressed again: the bow over, he kneels as he was left")
	box.advance()
	_end(map, box)
	map.npc_life.npc_walker().finish_all()


## A line that goes on by itself waits for its action; what comes after the last line holds the
## world, and a press takes that to its end too.
func _check_auto(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var stage: WorldMapStaging = map.staging
	var hud: SharedGameplayUI = session.shared_ui()
	var box: WorldDialogueBox = hud.dialogue_box
	var shang: NpcRuntimeState = _npc(map, SHANG)
	var xuan: NpcRuntimeState = _npc(map, XUAN)
	var shang_body: WorldCharacterBody2D = map.runtime_body_for_character(shang.character_id)
	var xuan_body: WorldCharacterBody2D = map.runtime_body_for_character(xuan.character_id)
	var behind: Vector2 = map.resolve_spawn_marker(BEHIND).global_position
	var kept: FeelDefinition = GameContent.catalog().pacing().feel
	# pacing.json's reading (lines go on by themselves), the journey's start as the suites'.
	GameContent.catalog().pacing().feel = TestFeel.production.but({"map_loading_slice_ms": 0, "session_start_slice_ms": 0, "dialogue_press_guard_ms": 0})
	DialogueAuto.on = true
	_tell(map, shang, [{"emote": "走", "do": {"act": "walk", "to": String(BEHIND)}}, {"say": "到"}])
	var walk: float = stage.left_seconds()
	var read: float = box.auto_left()
	_check(read > 0.0 and walk > read + 0.5, "a short line (%.1f s to read) with a long walk (%.1f s)" % [read, walk])
	var seen: String = box.line()
	var waited: float = 0.0
	while box.is_open() and box.line() == seen and waited < walk + 3.0:
		await tree.process_frame
		waited += tree.root.get_process_delta_time()
		if waited > read + 0.3 and waited < walk - 0.3:
			_check_quiet(box.line() == seen and stage.left_seconds() > 0.0, "read long ago, the line waits for the walk")
	_check(box.is_open() and box.line() != seen and waited >= walk - 0.1, "it went on by itself once he arrived: %.1f s" % waited)
	_check(shang_body.global_position.distance_to(behind) < 1.0, "and he is there")
	box.advance()
	_end(map, box)
	map.npc_life.npc_walker().finish_all()
	# After the last line: someone walks out. The world holds for it as for a page.
	var from: Vector2 = xuan_body.global_position
	_tell(map, xuan, [{"say": "走了"}, {"mark": "t.staged"}, {"emote": "走", "present": "t.nobody"}, {"by": String(XUAN), "do": {"act": "walk", "to": String(SOUTH_DOOR), "stay": true}}])
	_check(xuan_body.global_position.is_equal_approx(from) and is_zero_approx(stage.left_seconds()), "a cue after a line waits for the line to be read")
	_check(session.player_runtime().state.marks.has("t.staged"), "its step's rule was settled at once all the same")
	box.advance()
	_check(not box.is_open() and stage.between() and session.presentation_frozen() and map.player_body.walk_paused, "read out: his walk holds the world as a page did")
	var minutes: float = session.day_clock().day_minutes()
	await _frames(tree, 12)
	_check(xuan_body.global_position.distance_to(from) > 10.0 and is_equal_approx(session.day_clock().day_minutes(), minutes), "he walks; the world's clock stands")
	_press(hud)
	_check(not stage.between() and not session.presentation_frozen() and xuan_body.global_position.distance_to(map.door(SOUTH_DOOR).wall_shape().global_position) < 60.0, "a press between two lines takes the walk to its end: %s" % xuan_body.global_position)
	session.player_runtime().state.marks.erase("t.staged")
	_end(map, box)
	xuan_body.global_position = from
	DialogueAuto.on = true
	GameContent.catalog().pacing().feel = kept
	await _frames(tree, 2)


## Who walked is back where it stood when the scene is over; one told to stay stays.
func _check_home(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var stage: WorldMapStaging = map.staging
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var shang: NpcRuntimeState = _npc(map, SHANG)
	var xuan: NpcRuntimeState = _npc(map, XUAN)
	var shang_body: WorldCharacterBody2D = map.runtime_body_for_character(shang.character_id)
	var xuan_body: WorldCharacterBody2D = map.runtime_body_for_character(xuan.character_id)
	var shang_home: Vector2 = shang_body.global_position
	var xuan_home: Vector2 = xuan_body.global_position
	var behind: Vector2 = map.resolve_spawn_marker(BEHIND).global_position
	_tell(map, shang, [{"emote": "走", "do": [{"act": "walk", "to": String(BEHIND)}, {"who": String(XUAN), "act": "walk", "to": String(SOUTH_DOOR), "stay": true}, {"who": String(XUAN), "act": "kneel"}]}])
	stage.advance(60.0)
	var xuan_at: Vector2 = xuan_body.global_position
	box.advance()
	_check(map.scene_running() and shang_body.global_position.distance_to(behind) < 1.0, "the line read, the scene not yet over: they stand where they walked")
	# The scene ends by itself once nothing of it is told or under way (the world runs again).
	for _i: int in 30:
		await tree.process_frame
		if not map.scene_running():
			break
	_check(not map.scene_running() and not session.scene_held(), "the scene over")
	_check(map.npc_life.npc_walker().is_walking(shang.character_id) or shang_body.global_position.distance_to(shang_home) < 2.0, "商玦 walks back (not put back: the scene ended as it should)")
	_check(not map.npc_life.npc_walker().is_walking(xuan.character_id), "玄冥子, told to stay, does not")
	for _i: int in 600:
		await tree.process_frame
		if not map.npc_life.npc_walker().is_walking(shang.character_id):
			break
	_check(shang_body.global_position.distance_to(shang_home) < 2.0, "商玦 where he stood: %s" % shang_body.global_position)
	_check(xuan_body.global_position.distance_to(xuan_at) < 1.0 and xuan_at.distance_to(xuan_home) > 40.0, "玄冥子 where he was told to stay: %s" % xuan_body.global_position)
	_check(stage.pose(xuan.character_id).is_empty() and not stage.shows(), "nobody kneels on after the scene")
	xuan_body.global_position = xuan_home
	await _frames(tree, 2)


# --- the camera ---


func _check_shots(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var stage: WorldMapStaging = map.staging
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var view: WorldVoxelView = map.get_node("MapView") as WorldVoxelView
	var shang: NpcRuntimeState = _npc(map, SHANG)
	var xuan: NpcRuntimeState = _npc(map, XUAN)
	var shang_body: WorldCharacterBody2D = map.runtime_body_for_character(shang.character_id)
	var xuan_body: WorldCharacterBody2D = map.runtime_body_for_character(xuan.character_id)
	var shots: Dictionary = SceneStage.part("shots")
	var wait: int = int(float(shots["seconds"]) * 60.0) + 12
	var rest: float = view.zoom()
	_check(is_equal_approx(rest, view.rest_zoom), "before: the map's own framing: %s" % rest)
	_tell(map, shang, [
		{"say": "一"},
		{"say": "二", "shot": "near"},
		{"say": "三", "shot": {"two": String(XUAN)}},
		{"say": "四", "shot": {"look": String(NORTH_DOOR)}},
		{"say": "五", "shot": "wide"},
		{"say": "六"},
	])
	await _frames(tree, wait)
	_check(stage.shot_frame().is_empty() and not stage.shot_anchor().is_finite() and map.view_anchor().is_equal_approx(shang_body.global_position) and is_equal_approx(view.zoom(), rest), "no shot: the camera on who speaks, as before")
	_check(not is_instance_valid(view.staging_show) or is_zero_approx(view.staging_show.light_energy()), "and no light of the scene's")
	box.advance()
	await _frames(tree, wait)
	_check(stage.shot_frame() == &"near" and map.view_anchor().is_equal_approx(shang_body.global_position), "near: still on who speaks")
	_check(is_equal_approx(view.zoom(), minf(rest, float(shots["near"]))) and view.zoom() < rest, "pushed in: %s" % view.zoom())
	# A gang about to fall on the player as the shot ends (a scene's 动手): the push-in is kept for
	# the fight to take, and given back if nobody comes.
	var near_zoom: float = view.zoom()
	var real_shot: SceneCue.Shot = stage._shot
	map.hostilities._alert_zone = &"scene_staging_test"
	stage._shot = null
	await _frames(tree, wait)
	_check(stage.fight_nears() and stage.shot_frame().is_empty() and is_equal_approx(view.zoom(), near_zoom), "a fight nears as the shot ends: the camera stays in: %s" % view.zoom())
	map.hostilities.clear_alert()
	await _frames(tree, wait)
	_check(not stage.fight_nears() and is_equal_approx(view.zoom(), rest), "nobody comes: given back: %s" % view.zoom())
	stage._shot = real_shot
	await _frames(tree, wait)
	_check(is_equal_approx(view.zoom(), near_zoom), "(and the shot again)")
	_check(view.staging_show.light_energy() > 0.0 or not GraphicsQuality.stage_lights(), "a soft light over them: %s" % view.staging_show.light_energy())
	box.advance()
	await _frames(tree, wait)
	var middle: Vector2 = (shang_body.global_position + xuan_body.global_position) / 2.0
	_check(stage.shot_frame() == &"two" and stage.shot_points().size() == 2 and map.view_anchor().is_equal_approx(middle), "two: the camera between the two: %s" % map.view_anchor())
	_check(view.zoom() >= float(shots["two_min"]) and view.zoom() < rest, "framed to hold both: %s" % view.zoom())
	box.advance()
	await _frames(tree, wait)
	var door: Vector2 = map.door(NORTH_DOOR).wall_shape().global_position
	_check(stage.shot_frame() == &"look" and map.view_anchor().is_equal_approx(door), "look: the camera on the 黑门: %s" % map.view_anchor())
	_check(is_equal_approx(view.zoom(), minf(rest, float(shots["look"]))), "at its own push-in: %s" % view.zoom())
	box.advance()
	await _frames(tree, wait)
	_check(stage.shot_frame() == &"wide" and map.view_anchor().is_equal_approx(map.physical_zone(ALTAR).global_rect().get_center()), "wide: over the room's middle")
	_check(is_equal_approx(view.zoom(), maxf(rest, float(shots["wide"]))) and (is_zero_approx(view.staging_show.light_energy()) or not GraphicsQuality.stage_lights()), "the map's own framing, the light off: %s" % view.zoom())
	box.advance()
	await _frames(tree, wait)
	_check(stage.shot_frame().is_empty() and is_equal_approx(view.zoom(), rest) and map.view_anchor().is_equal_approx(shang_body.global_position), "a line without a shot: as before again")
	box.advance()
	_end(map, box)
	# A fight has the camera (its stage is up): a shot neither pushes in nor gives anything back.
	view.staged = true
	view.set_zoom(0.8)
	_tell(map, shang, [{"say": "一", "shot": "near"}, {"say": "二"}])
	await _frames(tree, wait)
	_check(is_equal_approx(view.zoom(), 0.8), "the fight's camera is left alone: %s" % view.zoom())
	box.advance()
	await _frames(tree, wait)
	_check(is_equal_approx(view.zoom(), 0.8), "and nothing is given back that was not taken: %s" % view.zoom())
	box.advance()
	_end(map, box)
	view.staged = false
	view.set_zoom(view.rest_zoom)
	# A shot that cuts is there at once.
	view.set_exploration_close(true, false)
	var close: float = view.rest_zoom
	shots["move"] = "cut"
	_tell(map, shang, [{"say": "一", "shot": {"look": String(SOUTH_DOOR)}}])
	await _frames(tree, 3)
	var south: Vector3 = VoxelMapGeometry.point(map.door(SOUTH_DOOR).wall_shape().global_position, 0.7)
	_check(close < rest and is_zero_approx(view._focus_amount), "a cut to the door puts the exploration lens aside")
	_check(view.looked_at().distance_to(south) < 0.05 and is_equal_approx(view.zoom(), minf(rest, float(shots["look"]))), "cut: on the door within a frame or two: %s" % view.looked_at().distance_to(south))
	shots["move"] = "pan"
	box.advance()
	_end(map, box)
	await _frames(tree, wait)
	_check(is_equal_approx(view.zoom(), close) and is_equal_approx(view._focus_amount, 1.0), "over: back to the chosen close framing and focus")
	view.set_exploration_close(false, false)


## From the wrist to the ground. Skip the pestle while it is still in hand.
func _check_drops(tree: SceneTree, map: WorldMapController, view: WorldVoxelView, box: WorldDialogueBox, npc: NpcRuntimeState) -> void:
	var drops: Node3D = view.staging_show.motion.drops
	var actor: Node3D = view.actors[npc.character_id]
	var figure := actor.get_child(0) as Person
	var frames := SceneStage.seconds(&"fumble") * 60.0
	for kind: String in ["bowl", "ladle", "pestle"]:
		_tell(map, npc, [{"emote": "失手", "do": {"act": "fumble", "as": kind}}, {"say": "啊！"}])
		await _frames(tree, int(frames * 0.12))
		var drop := drops.get_node_or_null("Dropped_" + kind) as Node3D
		var ground := actor.global_position.y
		_check(drop != null and drop.global_position.distance_to(figure.limb(&"off")[1]) < 0.18 and drop.global_position.y > ground + 0.6, "%s held up at the wrist" % kind)
		if drop != null and kind != "pestle":
			var high := drop.global_position.y
			await _frames(tree, int(frames * 0.28))
			_check(drop.global_position.y < high - 0.12 and drop.global_position.y > ground + 0.15, "%s loose, still falling" % kind)
			await _frames(tree, int(frames * 0.22))
			if kind == "bowl":
				var pieces := drop.get_children().filter(func(piece: Node) -> bool: return (piece as Node3D).visible)
				_check(pieces.size() > 1 and not (drop.get_child(0) as Node3D).visible, "the bowl breaks into pieces on impact")
			else:
				_check(drop.global_position.y > ground + 0.15, "the ladle rebounds")
				var bent := PackedVector3Array()
				view.staging_show.motion.drops.bend_grass(bent, view.camera.basis.x)
				_check(not bent.is_empty() and bent[0].distance_to(drop.position) < 0.15, "the ladle parts grass on landing")
				var visible := false
				for point: Vector4 in view.occlusion.subjects:
					if Vector3(point.x, point.y, point.z).is_equal_approx(drop.global_position):
						visible = true
				_check(visible, "the cutaway keeps the falling ladle in sight")
		box.advance()
		await _frames(tree, 3)
		_check(is_instance_valid(drop) and absf(drop.global_position.y - ground) < 0.13 and figure.fight_pose == null, "%s stays on the ground on the next page, the hand released" % kind)
		_check(not view.staging_show.motion.drops.prop.is_finite(), "the next page releases the cutaway")
		_end(map, box)
		await _frames(tree, 3)
		_check(drops.get_child_count() == 0, "%s gone after the scene" % kind)


## What the view makes of it: the figure's pose, the thing in the air, the start.
func _check_figures(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var stage: WorldMapStaging = map.staging
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var view: WorldVoxelView = map.get_node("MapView") as WorldVoxelView
	var shang: NpcRuntimeState = _npc(map, SHANG)
	var xuan: NpcRuntimeState = _npc(map, XUAN)
	var figure: Person = view.actors[xuan.character_id].get_child(0) as Person
	var giver: Person = view.actors[shang.character_id].get_child(0) as Person
	_tell(map, xuan, [{"say": "一", "do": "kneel"}, {"say": "二", "do": "draw"}, {"say": "三", "do": ["sheathe", "rise", "startle"]}, {"say": "四", "do": {"act": "shiver", "hold": true}}, {"say": "五", "do": "fall"}])
	await _frames(tree, int(SceneStage.seconds(&"kneel") * 60.0) + 6)
	_check(figure.staged == "kneel" and is_equal_approx(figure.staged_amount, 1.0), "the figure kneels: %s %s" % [figure.staged, figure.staged_amount])
	_check(figure.legs[0].rotation.x > 1.0 and figure.torso.position.y < -0.2, "its legs behind it, its body down: %s %s" % [figure.legs[0].rotation.x, figure.torso.position.y])
	box.advance()
	await _frames(tree, 4)
	_check(figure.fighting and figure.staged.is_empty(), "draw: the figure on guard")
	box.advance()
	await _frames(tree, 4)
	_check(not figure.fighting and int(view.staging_show.begun.get("hop", 0)) == 1, "sheathe: at ease again; the start shown once")
	box.advance()
	await _frames(tree, 4)
	_check(figure.staged_shiver > 0.0, "the figure trembles")
	box.advance()
	await _frames(tree, int(SceneStage.seconds(&"fall") * 60.0) + 6)
	_check(is_zero_approx(figure.staged_shiver) and figure.limp > 0.9, "fall: the figure flat on its back: %s" % figure.limp)
	box.advance()
	_end(map, box)
	await _frames(tree, 30)
	_check(is_zero_approx(figure.limp) and figure.staged.is_empty() and is_zero_approx(figure.staged_amount), "over: the figure stands as ever")
	_tell(map, shang, [{"emote": "抱", "do": {"act": "embrace", "to": String(XUAN)}}])
	await _frames(tree, int(SceneStage.seconds(&"embrace") * 0.40 * 60.0))
	_check(giver.fight_pose != null and figure.fight_pose != null and giver.global_position.distance_to(figure.global_position) < 0.85, "both figures close the gap and lean in")
	box.advance()
	_end(map, box)
	await _frames(tree, 3)
	_check(giver.fight_pose == null and figure.fight_pose == null, "skipping the embrace releases both figures")
	await _check_drops(tree, map, view, box, shang)
	_tell(map, shang, [{"emote": "抛", "do": {"act": "toss", "item": String(KEY), "to": String(XUAN)}}])
	var seen: int = 0
	var highest: float = -INF
	var hands: float = maxf(giver.hand(0).y, figure.hand(1).y)
	for _i: int in int(SceneStage.seconds(&"toss") * 60.0) + 6:
		await tree.process_frame
		for child: Node in view.staging_show.get_children():
			if child.name.begins_with("Flying"):
				seen += 1
				highest = maxf(highest, (child as Node3D).global_position.y)
	_check(seen > 5 and highest > hands + 0.5, "the key is drawn in the air, arcing over their hands: %d frames, %.2f over %.2f" % [seen, highest, hands])
	_check(not view.staging_show.get_children().any(func(child: Node) -> bool: return child.name.begins_with("Flying") and not child.is_queued_for_deletion()), "and gone when caught")
	box.advance()
	_end(map, box)
	await _frames(tree, 2)


# --- a 主线场面 named by a step ---


func _check_fx(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var stage: WorldMapStaging = map.staging
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var view: WorldVoxelView = map.get_node("MapView") as WorldVoxelView
	var shang: NpcRuntimeState = _npc(map, SHANG)
	await _frames(tree, 20)
	var story: VoxelStoryFx = view.story_node()
	_check(story != null and story.played.count("shade_called") == 0, "the shade's scene not played yet")
	_tell(map, shang, [{"say": "一"}, {"summon": "niling.altar.shade", "do": "emerge"}, {"line": "二", "fx": "shade_called"}, {"say": "三"}])
	var shade: NpcRuntimeState = _npc(map, SHADE)
	_check(shade != null and shade.exists_in_map and stage.unseen(shade.character_id), "summoned by the rule at once; not seen until its line")
	await _frames(tree, 40)
	_check(story.played.count("shade_called") == 0 and stage.fx_claimed().has("shade_called"), "its trigger holds (the shade stands) and stays quiet: the step will play it")
	_check(view.actors.has(shade.character_id) and not view.actors[shade.character_id].visible, "the figure unseen")
	box.advance()
	_check(not stage.unseen(shade.character_id) and stage.emerged(shade.character_id) < 0.1, "its line: it begins to rise")
	await _frames(tree, 6)
	var rising: Node3D = view.actors[shade.character_id].get_child(0) as Node3D
	_check(story.played.count("shade_called") == 1 and view.actors[shade.character_id].visible and rising.position.y < -0.5, "played with its line, the figure coming up from under the ground: %s" % rising.position.y)
	await _frames(tree, int(SceneStage.seconds(&"emerge") * 60.0) + 40)
	_check(story.played.count("shade_called") == 1 and is_zero_approx(rising.position.y) and is_equal_approx(stage.emerged(shade.character_id), 1.0), "once; the figure stands on the ground")
	box.advance()
	box.advance()
	_end(map, box)
	await _frames(tree, 40)
	_check(story.played.count("shade_called") == 1 and stage.fx_claimed().is_empty(), "the scene over: still once")
	# Its own trigger alone still plays it (no step names it): the shade gone and come again.
	map.npcs.vanish(shade)
	await _frames(tree, 20)
	story.reset()
	await _frames(tree, 20)
	_check(not map.summon(&"niling.altar.shade").is_empty(), "the shade made anew, by no scene")
	await _frames(tree, 30)
	_check(story.played.count("shade_called") == 2, "its trigger plays it as before: %s" % [story.played])
	map.npcs.vanish(_npc(map, SHADE))
	await _frames(tree, 20)
	# Claimed by a scene that is cut before its step: its own trigger plays it after all.
	story.reset()
	await _frames(tree, 20)
	_tell(map, shang, [{"say": "一"}, {"summon": "niling.altar.shade", "do": "emerge"}, {"line": "二", "fx": "shade_called"}])
	await _frames(tree, 30)
	_check(story.played.count("shade_called") == 2, "claimed: quiet while the first line is read")
	box.close()
	_end(map, box)
	await _frames(tree, 30)
	_check(story.played.count("shade_called") == 3, "the scene cut before its step: the trigger plays it: %s" % [story.played])
	map.npcs.vanish(_npc(map, SHADE))
	await _frames(tree, 20)
	# Under a shot the 主线场面's own push-in is left out, and nothing zooms out over the shot.
	story.reset()
	await _frames(tree, 20)
	var near: float = minf(view.rest_zoom, float(SceneStage.part("shots")["near"]))
	_tell(map, shang, [{"say": "一", "shot": "near", "fx": "shade_called"}, {"say": "二"}])
	await _frames(tree, 60)
	_check(story.played.count("shade_called") == 4 and is_equal_approx(view.zoom(), near), "played under a near shot: the shot's framing stands: %s" % view.zoom())
	await _frames(tree, 200)
	_check(is_equal_approx(view.zoom(), near), "and still stands when the 主线场面 is over: %s" % view.zoom())
	box.advance()
	await _frames(tree, 60)
	_check(is_equal_approx(view.zoom(), view.rest_zoom), "the next line, without a shot: the map's own framing")
	box.advance()
	_end(map, box)
	await _frames(tree, 4)


# --- who comes and who goes ---


func _check_come_and_go(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var stage: WorldMapStaging = map.staging
	var hud: SharedGameplayUI = session.shared_ui()
	var box: WorldDialogueBox = hud.dialogue_box
	var view: WorldVoxelView = map.get_node("MapView") as WorldVoxelView
	var shang: NpcRuntimeState = _npc(map, SHANG)
	var xuan: NpcRuntimeState = _npc(map, XUAN)
	var xuan_body: WorldCharacterBody2D = map.runtime_body_for_character(xuan.character_id)
	var south: Vector2 = map.door(SOUTH_DOOR).wall_shape().global_position
	# comes with enter: the rule puts him beside the player; he is shown walking in from the door.
	_tell(map, shang, [{"comes": String(XUAN), "from": String(ALTAR), "do": {"act": "enter", "from": String(SOUTH_DOOR)}}, {"say": "来"}])
	_check(xuan_body.global_position.distance_to(south) < 70.0 or stage.left_seconds() > 0.0, "he starts at the door: %s" % xuan_body.global_position)
	_check(stage.left_seconds() > 0.2, "and walks in: %.1f s" % stage.left_seconds())
	stage.advance(60.0)
	var beside: float = xuan_body.global_position.distance_to(map.player_body.global_position)
	_check(beside < 110.0 and MapPlacementValidator.is_valid_character_position(map, ALTAR, xuan_body.global_position), "to the player's side, where the rule put him: %s px" % beside)
	box.advance()
	_end(map, box)
	map.npc_life.npc_walker().finish_all()
	# leave with exit: he stays until his way out has been shown, then is gone for good.
	_tell(map, xuan, [{"say": "走了"}, {"leave": true, "do": {"act": "exit", "by": String(SOUTH_DOOR)}}])
	_check(xuan.exists_in_map and not xuan.has_flag(NpcDefinition.FLAG_GONE), "he stands there while his last line is read")
	box.advance()
	_check(stage.between() and xuan.exists_in_map and stage.left_seconds() > 0.2, "read out: he walks to the door, the world held")
	await _frames(tree, 6)
	_check(xuan.exists_in_map and view.actors[xuan.character_id].visible, "on his way, still seen")
	stage.advance(60.0)
	_check(not xuan.exists_in_map and xuan.has_flag(NpcDefinition.FLAG_GONE) and bool(xuan_body.get_meta(WorldMapNpcs.LEFT, false)), "at the door he is gone for good")
	_check(not stage.between() and not session.presentation_frozen(), "and the world runs again")
	await _frames(tree, 4)
	_check(not view.actors.has(xuan.character_id) or not view.actors[xuan.character_id].visible, "his figure is simply gone (it does not fall as one killed)")
	_end(map, box)
	# summon with emerge, leave with dissolve.
	_tell(map, shang, [{"summon": "niling.altar.shade", "do": "emerge"}, {"line": "现"}, {"leave": String(SHADE), "do": "dissolve"}, {"line": "散"}])
	var shade: NpcRuntimeState = _npc(map, SHADE)
	_check(shade != null and not stage.unseen(shade.character_id) and stage.emerged(shade.character_id) < 0.05, "a summon with no line before it rises at once")
	stage.advance(SceneStage.seconds(&"emerge") * 0.5)
	_check(stage.emerged(shade.character_id) > 0.3 and stage.emerged(shade.character_id) < 0.7, "half-way up: %s" % stage.emerged(shade.character_id))
	stage.advance(SceneStage.seconds(&"emerge"))
	_check(is_equal_approx(stage.emerged(shade.character_id), 1.0) and shade.exists_in_map and is_zero_approx(stage.dissolved(shade.character_id)), "up; its dissolve waits for the line before it")
	box.advance()
	_check(shade.exists_in_map and stage.left_seconds() > 0.0, "the line read: it thins away, still there by the rules")
	stage.advance(SceneStage.seconds(&"dissolve") * 0.5)
	_check(stage.dissolved(shade.character_id) > 0.3 and stage.dissolved(shade.character_id) < 0.7, "half gone: %s" % stage.dissolved(shade.character_id))
	await _frames(tree, 3)
	var thinning: Node3D = view.actors[shade.character_id].get_child(0) as Node3D
	_check(thinning.scale.y < 0.75 and int(view.staging_show.begun.get("puff", 0)) >= 1, "the figure sinks, its smoke rising: %s" % thinning.scale.y)
	stage.advance(SceneStage.seconds(&"dissolve"))
	_check(not shade.exists_in_map and shade.has_flag(NpcDefinition.FLAG_GONE), "gone when the last of it is")
	box.advance()
	_end(map, box)
	await _frames(tree, 4)


# --- cut short ---


func _check_cut_short(tree: SceneTree, session: WorldSessionController) -> void:
	var map: WorldMapController = session.active_map() as WorldMapController
	var stage: WorldMapStaging = map.staging
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var view: WorldVoxelView = map.get_node("MapView") as WorldVoxelView
	var shang: NpcRuntimeState = _npc(map, SHANG)
	var shang_body: WorldCharacterBody2D = map.runtime_body_for_character(shang.character_id)
	var home: Vector2 = shang_body.global_position
	var facing: Vector2 = shang_body.facing
	var me: StringName = session.player_runtime().character_id
	# The box shut unread (as a fight or a fall shuts it): what was under way is at its end, what
	# had not begun is not shown, who was to leave has left, who was summoned is seen.
	_tell(map, shang, [
		{"emote": "走", "do": [{"act": "walk", "to": String(BEHIND)}, "kneel", {"who": "player", "act": "kneel"}]},
		{"summon": "niling.altar.hell_runners", "do": "emerge"},
		{"say": "二", "shot": "near", "fx": "shade_called"},
		{"leave": true, "do": {"act": "exit", "by": String(NORTH_DOOR)}},
	])
	stage.advance(0.4)
	var runners: Array[NpcRuntimeState] = _npcs(map, RUNNER)
	_check(runners.size() == 2 and stage.unseen(runners[0].character_id) and stage.unseen(runners[1].character_id), "two 鬼卒 summoned, not seen yet")
	_check(shang.exists_in_map and shang_body.global_position.distance_to(home) > 20.0 and stage.pose(me) == WorldMapStaging.POSE_KNEEL, "商玦 half-way, the player going down on their knees")
	box.close()
	_check(not stage.busy() and not stage.between() and not session.presentation_frozen(), "shut unread: nothing told, nothing under way, nothing held")
	_check(not shang.exists_in_map and shang.has_flag(NpcDefinition.FLAG_GONE), "商玦, who was to leave, has left")
	_check(not stage.unseen(runners[0].character_id) and not stage.unseen(runners[1].character_id) and runners[0].exists_in_map, "the 鬼卒 are seen: they are there")
	_check(stage.shot_frame().is_empty() and stage.take_fx().is_empty(), "no shot left, no 主线场面 owed")
	map.npc_life.end_scene()
	_check(stage.pose(me).is_empty() and not stage.shows(), "the scene ended: the player's figure up again")
	await _frames(tree, 3)
	_check(view.actors[runners[0].character_id].visible, "their figures show")
	# 过场演出 C: two of one kind sent off one after the other, each by its own way out. The first
	# only waits for its way out to be shown; by the rules it has left, so the second `by` finds
	# the one still here (the 隘口's two 武官 after「追！」), and both are gone in the end.
	_tell(map, runners[0], [
		{"say": "走"},
		{"leave": true, "do": {"act": "exit", "by": String(SOUTH_DOOR)}},
		{"by": String(RUNNER)},
		{"leave": true, "do": {"act": "exit", "by": String(SOUTH_DOOR)}},
	])
	_check(stage.leaving(runners[0].character_id) and stage.leaving(runners[1].character_id), "each of the two waits for its own way out")
	_check(runners[0].exists_in_map and runners[1].exists_in_map, "both still stand there while the line is read")
	_check(map.npcs.first_npc_in_zone(RUNNER, ALTAR, true) == null, "by the rules neither is found any more")
	_check(map.npcs.first_npc_in_zone(RUNNER, ALTAR, true, &"", true) != null, "the scene's own picture still finds them")
	box.advance()
	stage.advance(60.0)
	_check(not runners[0].exists_in_map and not runners[1].exists_in_map and runners[1].has_flag(NpcDefinition.FLAG_GONE), "both walked out and are gone for good")
	_check(not stage.leaving(runners[0].character_id) and not stage.between(), "nobody waits to leave, nothing held")
	_end(map, box)
	for runner: NpcRuntimeState in runners:
		if runner.exists_in_map:
			map.npcs.vanish(runner)
	var second: WorldSessionController = session
	var other: NpcRuntimeState = _npc(map, RUNNER)
	_check(other == null, "the 鬼卒 sent away (TEST-ONLY) before they fall on the player")
	await _frames(tree, 2)
	second.free()
	await tree.process_frame
	# Leaving the map (and a fight) on a fresh visit: who walked is back at once.
	var fresh: WorldSessionController = await _altar(tree, true)
	if fresh == null:
		return
	map = fresh.active_map() as WorldMapController
	stage = map.staging
	box = fresh.shared_ui().dialogue_box
	shang = _npc(map, SHANG)
	var xuan: NpcRuntimeState = _npc(map, XUAN)
	shang_body = map.runtime_body_for_character(shang.character_id)
	home = shang_body.global_position
	facing = shang_body.facing
	# Cut as a fight or a fall cuts it (settle()), the scene itself not over: everyone is where
	# they belong at once — put back, standing, solid, looking where they looked.
	_tell(map, shang, [{"emote": "走", "do": [{"act": "walk", "to": String(BEHIND)}, {"who": String(XUAN), "act": "kneel"}, {"who": "player", "act": "step_back"}]}, {"say": "二", "shot": "near"}])
	stage.advance(1.0)
	await _physics(tree, 2)
	_check(shang_body.global_position.distance_to(home) > 60.0 and shang_body.global_position.distance_to(map.resolve_spawn_marker(BEHIND).global_position) > 60.0, "under way: 商玦 half-way")
	stage.settle()
	_check(shang_body.global_position.is_equal_approx(home) and stage.pose(xuan.character_id).is_empty() and not stage.shows() and stage.shot_frame().is_empty(), "cut: 商玦 back at his spot at once, nobody posed, no shot")
	_check(not stage.busy() and not stage.between() and not fresh.presentation_frozen() or box.is_open(), "nothing under way, nothing held by the staging")
	await _physics(tree, 3)
	_check(shang_body.facing.is_equal_approx(facing) and not shang_body.facing_held and not map.player_body.facing_held, "looking where he looked, after his body's own steps: %s" % shang_body.facing)
	_check(not (shang_body.get_node("CollisionShape2D") as CollisionShape2D).disabled, "solid again")
	_end(map, box)
	await _frames(tree, 2)
	facing = shang_body.facing
	_tell(map, shang, [{"emote": "走", "do": [{"act": "walk", "to": String(BEHIND)}, {"who": String(XUAN), "act": "kneel"}]}, {"by": String(XUAN)}, {"leave": true, "do": {"act": "exit", "by": String(SOUTH_DOOR)}}])
	stage.advance(1.0)
	_check(shang_body.global_position.distance_to(home) > 60.0 and xuan.exists_in_map, "under way again: 商玦 walking, 玄冥子 to leave after the line")
	var rear: WorldMapController = map
	_check(MapPlaces.enter(fresh, &"niling.front", &"niling.front.altar_return") != null and fresh.active_map() != rear, "the player off the map (TEST-ONLY: put in the 前殿)")
	_check(not rear.scene_running() and not stage.busy() and not stage.shows() and not stage.between(), "the scene did not follow them: over, nothing held by it")
	_check(shang_body.global_position.is_equal_approx(home) and shang_body.facing.is_equal_approx(facing), "商玦 put back where he stood, looking where he looked: %s" % shang_body.global_position)
	_check(not rear.npc_life.npc_walker().is_walking(shang.character_id), "put back, not walking (nobody watches)")
	_check(not xuan.exists_in_map and xuan.has_flag(NpcDefinition.FLAG_GONE), "玄冥子 has left, as his step said")
	# The 前殿's view is built before the session goes (its build works on a thread).
	var hall_view: WorldVoxelView = (fresh.active_map() as WorldMapController).get_node_or_null("MapView") as WorldVoxelView
	for _i: int in 600:
		await tree.process_frame
		if hall_view == null or hall_view.actors.has(fresh.player_runtime().character_id):
			break
	await _frames(tree, 4)
	fresh.free()
	await tree.process_frame


## A staged act whose lines are not read in the box (they are a `kill`'s opening lines): no page is
## waited for that will never show; the scene is over at once and nothing of it is left.
func _check_fight(tree: SceneTree) -> void:
	var session: WorldSessionController = await _altar(tree, true)
	if session == null:
		return
	var map: WorldMapController = session.active_map() as WorldMapController
	var stage: WorldMapStaging = map.staging
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var shang: NpcRuntimeState = _npc(map, SHANG)
	var xuan: NpcRuntimeState = _npc(map, XUAN)
	var shang_body: WorldCharacterBody2D = map.runtime_body_for_character(shang.character_id)
	var home: Vector2 = shang_body.global_position
	_tell(map, xuan, [
		{"say": "一", "do": [{"who": String(SHANG), "act": "walk", "to": String(BEHIND)}, "draw"]},
		{"say": "二", "do": {"act": "face", "toward": "player"}, "shot": "near"},
		{"kill": true},
	])
	_check(not box.is_open() and not stage.busy(), "its lines open the fight, they are no pages of the box: no page is waited for")
	# (玄冥子 fights nobody in the 后殿: the lines go to 消息 and no fight begins. The 鬼卒's fight at
	# the end of 唤首 is the cut by a fight, below.)
	_check(xuan != null and session.shared_ui().log_lines().any(func(line: String) -> bool: return line.contains("一")), "the lines are in 消息")
	await _frames(tree, 3)
	_check(not stage.busy() and not stage.between() and not stage.shows() and stage.shot_frame().is_empty(), "nothing of the scene is left")
	_check(not map.scene_running() and not session.scene_held(), "the scene is over: the player is not held for a page that never shows")
	map.npc_life.npc_walker().finish_all()
	_check(shang_body.global_position.distance_to(home) < 2.0, "商玦 back where he stood: %s" % shang_body.global_position)
	await _frames(tree, 4)
	session.free()
	await tree.process_frame


## The shipped call crosses two changes of speaker. A press during contact, the leap
## or the shout must never strand a model, make a second prop or cost another press.
func _check_snatch(tree: SceneTree) -> void:
	var session: WorldSessionController = Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree, 4)
	var state: CharacterState = session.player_runtime().state
	for key: String in ["main.prologue#started", "main.prologue/waiter", "main.prologue/square/official"]:
		state.quests[key] = state.quests.size() + 1
	session.record_journal()
	const PASS := &"canyon.canyon1"
	var map := MapPlaces.enter(session, PASS, &"canyon.canyon1.chain_arrival")
	var hud := session.shared_ui()
	var box := hud.dialogue_box
	var stage := map.staging
	var view := map.get_node("MapView") as WorldVoxelView
	var pages: int = 0
	var last: String = ""
	var pursued: Array[StringName] = []
	var entrant := map.npcs.first_npc_in_zone(&"native.npc.black_taoist_pass", PASS, true)
	var hidden_before_line: bool = false
	var seized: bool = false
	var vault: bool = false
	var saw_case: bool = false
	for tick: int in 1800:
		await tree.process_frame
		if not box.is_open():
			if pages == 0 and map.scene_running() and entrant != null:
				hidden_before_line = stage.unseen(entrant.character_id)
			if pages > 0 and not map.scene_running():
				break
			continue
		if last == box.line() or box.guarded():
			continue
		last = box.line()
		pages += 1
		await _frames(tree, 3)
		if pages == 1 and stage.carried != null:
			saw_case = stage.carried.action.item == &"native:oldpine/stone_box"
			var thief := map.npcs.first_npc_in_zone(&"native.npc.black_taoist_pass", PASS, true)
			_check(thief != null and stage.unseen(thief.character_id), "the thief waits out of sight")
		if pages == 5:
			await _frames(tree, 34)
			seized = stage.carried != null and stage.carried.act == &"snatch" and stage.left_seconds() > 0.0
			_check(view.staging_show.motion.impact > 0.0, "the lens accents contact")
		if pages == 7:
			vault = not stage.suspended_item.is_empty() and not view.objects[stage.suspended_item].visible
		if pages == 8:
			for run: WorldMapStaging.Run in stage.takes():
				if run.act == &"chase":
					_check(run.index == pursued.size(), "pursuers stagger their strides")
					pursued.append(run.id)
		if pages == 9:
			for id: StringName in pursued:
				var npc := map.find_resident_npc(id)
				_check(npc == null or not npc.exists_in_map, "both gone on one press")
		_press(hud)
	_check(pages == 11 and saw_case and seized and vault, "the lifted case, snatch and falling strip on their pages (%d)" % pages)
	_check(hidden_before_line, "the waiting entrant never appears in the opening shot")
	_check(pursued.size() == 2 and pursued[0] != pursued[1], "both officers run on the shout")
	_check(not map.scene_running() and not session.scene_held() and stage.takes().is_empty() and stage.carried == null, "the scene releases every action")
	var item := map.floor_item_of(&"native:oldpine/cloth_strip", PASS)
	_check(state.marks.has("布条落了地") and view.objects.has(item) and view.objects[item].visible, "one real strip on the ground")
	session.queue_free()
	await _frames(tree, 3)


## Use 吕隼's actual 拿下 call. A press in mid-gallop must leave six mounted
## figures at the six positions the fight has had from the moment of summoning.
func _check_charge(tree: SceneTree) -> void:
	var session := Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree, 4)
	session.player_runtime().state.marks["借了兵"] = 1
	const GATE := &"guanbei.fence_gate"
	var map := MapPlaces.enter(session, GATE, &"guanbei.fence_gate.steppe_arrival")
	await _frames(tree, 30)
	var hud := session.shared_ui()
	var box := hud.dialogue_box
	var view := map.get_node("MapView") as WorldVoxelView
	var overseer := map.npcs.first_npc_in_zone(&"native.npc.lu_sun", GATE, true)
	var calls := overseer.definition().hooks().calls
	for i: int in calls.size():
		if calls[i].scene and calls[i].act.steps.any(func(step: ScriptedAct.Step) -> bool: return step.spawn_id == &"guanbei.fence_gate.riders"):
			map.npc_life._begin_scene(overseer)
			map.npc_life._own_call(overseer, i)
			break
	await _frames(tree, 15)
	var riders := _npcs(map, &"native.npc.huaiyang_rider")
	_check(box.line().contains("拿下") and riders.size() == 6, "the order summons all six")
	for rider: NpcRuntimeState in riders:
		_check(map.staging.unseen(rider.character_id), "the riders wait off screen for the hoofbeats")
	_press(hud)
	await _frames(tree, int(0.55 * SceneStage.seconds(&"charge") * 60.0))
	var homes: Dictionary[StringName, Vector2] = {}
	var positions: Dictionary[StringName, Vector3] = {}
	for run: WorldMapStaging.Run in map.staging.takes():
		if run.act != &"charge":
			continue
		_check(run.index == homes.size() and run.spot.is_finite(), "each rider has a place in the charge and an approach")
		homes[run.id] = run.from
		var actor: Node3D = view.actors[run.id]
		var person := actor.get_child(0) as Person
		_check(actor.visible and person.has_node("Gallop") and not (person.get_node("Horse") as Node3D).visible, "one running mount per rider")
		_check(map.runtime_body_for_character(run.id).global_position == run.from and actor.position.distance_to(VoxelMapGeometry.point(run.from)) > 0.5, "the picture rides in while the body stays at its post")
		positions[run.id] = actor.position
	_check(box.line().contains("马蹄声") and homes.size() == 6 and view.staging_show.motion.focus.is_finite(), "both wings ride on the line describing their arrival")
	await _frames(tree, 5)
	for id: StringName in homes:
		_check(view.actors[id].position.distance_to(positions[id]) > 0.1, "all six are moving")
	_press(hud)
	await _frames(tree, 3)
	_check(box.line().contains("二十年前") and not view.staging_show.motion.focus.is_finite(), "one press gives the shot to 裴照")
	for id: StringName in homes:
		var actor: Node3D = view.actors[id]
		var person := actor.get_child(0) as Person
		_check(actor.visible and not person.has_node("Gallop") and (person.get_node("Horse") as Node3D).visible, "the running model and its dust are gone")
		_check(map.runtime_body_for_character(id).global_position == homes[id] and actor.position.is_equal_approx(VoxelMapGeometry.point(homes[id], 0.02)), "each rider is back exactly at its post")
	session.queue_free()
	await _frames(tree, 3)


## Walk into the scenes with the chapter's own evidence. Read every page with
## one press, including the ones where the picture must last across a page turn.
func _check_props(tree: SceneTree, zone: StringName, point: StringName, expected: Array[StringName]) -> void:
	var session := Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree, 4)
	var state := session.player_runtime().state
	match zone:
		&"village.seal_altar":
			StoryFixtures.chapter7_done(session)
			for key: String in ["main.chapter8/lake", "main.chapter8/cave", "main.chapter8/pool"]:
				StoryFixtures._write(state, key)
			for mark: String in ["下了湖底", "到了冰龙厅", "看过封坛"]:
				state.marks[mark] = 1
		&"niling.yard":
			StoryFixtures.niling_ledger(session, "lin", true, 1)
			session.wear_player_item((session.active_map() as WorldMapController).give_new_item_to_player(&"native:niling/black_crown"))
		&"cloud.god2":
			StoryFixtures.chapter4_kept(session)
			StoryFixtures.dongfang_coppered(session, true, true)
		&"choyin.n_gate":
			StoryFixtures.sanyen_treated(session, expected.has(&"drop_bundle"))
			state.marks.erase("老葛谢过你")
		&"green.path0":
			state.marks["宝衣一章"] = 1
			StoryFixtures.juechen_guest(session)
			StoryFixtures._write(state, "faction.juechen#started")
			StoryFixtures._write(state, "faction.juechen/elder")
			for mark: String in ["村长说了山洞", "洞口的鬼卒倒了", "洞底的鬼卒倒了", "妇人喊了孩子", "阿牛跟着你"]:
				state.marks[mark] = 1
			WorldStoryPresence.stage(session, session.world_map_of(&"green.cave"))
		&"latemoon.latemoon1":
			var returned := not expected.has(&"grip_token")
			if returned:
				StoryFixtures.chapter4_taken(session)
			else:
				StoryFixtures.chapter4_kept(session)
			StoryFixtures.latemoon_guardian(session)
			StoryFixtures.latemoon_robe_settled(session, returned)
			StoryFixtures.latemoon_told(session)
			StoryFixtures.latemoon_token(session, not returned)
		&"green.cavehall":
			StoryFixtures.juechen_told(session)
			StoryFixtures._write(state, "faction.juechen/xuanchen")
			for mark: String in ["阿牛跟着你", "喂了樵夫药", "头陀进了流云轩", "龙若说了三十年前", "龙若说了玄尘", "龙若说了没点化玄尘", "头陀上了大殿", "山烟寺收了经", "了尘说了玄尘", "绝尘子认了玄尘"]:
				state.marks[mark] = 1
		&"temple.temple1":
			StoryFixtures.maoshan_booked(session)
			StoryFixtures._write(state, "faction.maoshan/home")
			state.marks["林忌看了符箓"] = 1
			state.marks["花匠离了花园"] = 1
			StoryFixtures._take(session, &"native:temple/talisman_book")
		&"waterfog.guildhall":
			StoryFixtures.celestial_escorted(session)
			for mark: String in ["潘军禅说了盟主的下落", "替南危水保密", "见过卫沧澜", "卫沧澜出了尚书府"]:
				state.marks[mark] = 1
		&"choyin.n_street1":
			state.marks["击了鼓"] = 1
			StoryFixtures.huazi_found(session)
			StoryFixtures.huazi_letter(session)
			StoryFixtures.huazi_rescued(session, true)
		&"city.xiangguo_hall":
			StoryFixtures.buxuan_copied(session)
			StoryFixtures._write(state, "faction.buxuan/home")
			state.marks["骆云舟听了抄本的事"] = 1
		&"sanyen.temple":
			StoryFixtures.sanyen_treated(session, true)
			for key: String in ["faction.sanyen/west", "faction.sanyen/leaf"]:
				StoryFixtures._write(state, key)
			for mark: String in ["龙若说了三十年前", "龙若说了玄尘", "头陀上了大殿"]:
				state.marks[mark] = 1
		&"snow.innerhall":
			StoryFixtures.fonxan_book_given(session, true)
			state.marks["大秦人留下了"] = 1
		&"canyon.road":
			state.marks["看过镖单"] = 1
			StoryFixtures.zhenyuan_taken(session)
			state.marks["镖车上了路"] = 1
			WorldStoryPresence.stage(session, session.world_map_of(&"cloud.biaoju_house"))
		&"canyon.camp8":
			StoryFixtures.court_admitted(session)
			StoryFixtures.court_split(session, false)
		&"niling.winch":
			StoryFixtures.maoshan_split(session, false)
			state.marks["终章"] = 1
			state.marks["花匠上了北麓"] = 1
		&"fanfang.shield_yard":
			StoryFixtures.chapter7_sided(session)
			state.marks["火前说了真话"] = 1
			state.marks["铜牒到手"] = 1
			StoryFixtures._give(session, &"native:fanfang/bronze_tablet")
		&"village.lakebottom2":
			StoryFixtures.finale_dived(session)
		&"choyin.yamen", &"choyin.s_street2":
			StoryFixtures.chapter4_kept(session)
			StoryFixtures._chapter5_things(session, false)
			state.marks["陈显祖跟你走了"] = 1
		&"guanbei.steppe_road":
			StoryFixtures.chapter6_site_done(session, false)
		&"imperial.front_hall":
			if expected.has(&"close_journal"):
				StoryFixtures.chapter9_entered(session, "exam")
			else:
				StoryFixtures.chapter8_done(session, false)
				StoryFixtures._write(state, "main.chapter9#started")
				for mark: String in ["从冷宫井上来", "钟嬷嬷见过你", "钟嬷嬷说了窗闩"]:
					state.marks[mark] = 1
		&"imperial.throne_hall":
			if expected.has(&"dismiss_ranks"):
				StoryFixtures.chapter8_done(session, false)
				StoryFixtures._write(state, "main.chapter9#started")
				state.marks["宫门放行"] = 1
				state.marks["进了皇城"] = 1
				state.marks["候了殿试" if expected.has(&"open_ranks") else "随相国上朝"] = 1
			else:
				StoryFixtures.chapter9_compared(session)
				StoryFixtures._give(session, &"native:city/courier_letter")
				StoryFixtures._give(session, &"native:niling/tribute_ledger")
				state.marks["要在朝上揭发"] = 1
	session.record_journal()
	var map: WorldMapController
	if point.is_empty():
		_check(ChapterStart.place(session, zone).is_empty(), "enter on open ground in %s" % zone)
		map = session.active_map() as WorldMapController
		if zone == &"waterfog.guildhall":
			var door := MapPlaces.doorway(map, &"waterfog.entrance", zone)
			_check(map.place_player(zone, door.move_toward(MapPlaces.zone_centre(map, zone), 9.0)), "enter at the front of the hall")
		if zone == &"canyon.camp8":
			var doorway := MapPlaces.doorway(map, &"canyon.camp7", zone)
			_check(map.place_player(zone, doorway.move_toward(MapPlaces.zone_centre(map, zone), 6.0)), "the player just crossed into the tent")
	else:
		map = MapPlaces.enter(session, zone, point)
	WorldStoryPresence.stage(session, map)
	if zone in [&"choyin.yamen", &"choyin.s_street2", &"canyon.road", &"green.path0"]:
		var point_id := &"cloud.biaoju.escort_runner.1" if zone == &"canyon.road" else &"choyin.hotel1.sergeant.1"
		var follower := MapPlaces.npc_at(session, &"green.cave2.kid.1" if zone == &"green.path0" else point_id)
		var from := session.world_map_of(follower.world_location().map_id)
		_check(session.bring_npc_onto(follower, from, map, zone), "%s: the follower arrives with the player" % zone)
		follower.set_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER, true)
		session.record_journal()
	if not map.scene_running():
		map.npc_life.arrival_zone_id = &""
	var holder := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, session.player_runtime().character_id)
	var before := map.inventory_state().direct_children(holder)
	var stood := map.player_body.global_position
	var view := map.get_node("MapView") as WorldVoxelView
	var motion: VoxelSceneMotion
	var hud := session.shared_ui()
	var box := hud.dialogue_box
	var seen: Array[StringName] = []
	var last: String = ""
	var concealed := false
	var seated := Vector3.INF
	for tick: int in 1800:
		await tree.process_frame
		if not box.is_open():
			if zone == &"imperial.front_hall" and map.staging.opening_pose != null and view.staging_show != null:
				var audience := view.staging_show.motion.confidence
				if audience.journal != null and not audience.focus.is_finite():
					seated = (view.actors[map.staging.opening_pose.id] as Node3D).position
			if zone == &"canyon.road" and last.is_empty() and map.scene_running():
				var bandit := map.npcs.first_npc_in_zone(&"native.npc.he_ping", zone)
				concealed = bandit != null and map.staging.unseen(bandit.character_id)
			if not last.is_empty() and not map.scene_running():
				break
			continue
		if last == box.line() or box.guarded():
			continue
		last = box.line()
		await _frames(tree, 3)
		if zone == &"village.seal_altar" and last.contains("念给我听"):
			var entrant := map.npcs.first_npc_in_zone(&"native.npc.shang_jue_lake", zone)
			concealed = entrant != null and map.staging.unseen(entrant.character_id) and not (view.actors[entrant.character_id] as Node3D).visible
		if view.staging_show != null:
			motion = view.staging_show.motion
		if zone == &"imperial.front_hall" and seen.is_empty():
			var reader := map.npcs.first_npc_in_zone(&"native.npc.yulan_zhao_private", zone)
			var actor := view.actors[reader.character_id] as Node3D
			_check(seated.is_finite() and seated.is_equal_approx(actor.position) and map.staging.opening_pose == null, "already reading in the chair before the first line, no jump on entry")
		if zone == &"latemoon.latemoon1" and not expected.has(&"grip_token"):
			_check(motion.kin.token == null, "the mother never holds a token that went back to the cult")
		if zone == &"waterfog.guildhall" and map.staging.shot_place() == &"native.npc.wei_canglan":
			var pair := map.staging.shot_points()
			var speaker := view.actors[map.staging.shot_speaker()] as Node3D
			var between := speaker.position.lerp(VoxelMapGeometry.point(pair[1], 0.02), 0.5)
			_check(is_instance_valid(motion.audience.book) and motion.audience.book.get_child(0).get_child_count() > 0 and motion.audience.focus.distance_to(between) < 1.1, "the two-shot follows the returning master when he is addressed")
		var act: StringName = &""
		for run: WorldMapStaging.Run in map.staging.takes():
			if motion != null and expected.has(run.act):
				act = run.act
				seen.append(act)
				await _check_prop_motion(tree, map, motion, run)
				# A page may pass between frames. The next sync must be able
				# to reconstruct its result without any previous render.
				if act == &"press_list":
					motion.names.sync(view, map.staging, false)
				elif act == &"unroll":
					motion.papers.sync(view, map.staging, false)
				elif act == &"lay_sword":
					motion.surrender.sync(view, map.staging, false)
				elif act == &"embrace":
					motion.siblings.sync(view, map.staging, false)
				elif act == &"unpack_book":
					motion.procession.sync(view, map.staging, false)
				elif act == &"cart_in":
					motion.cart.sync(view, map.staging, false)
				break
		_press(hud)
		await _frames(tree, 3)
		match act:
			&"embrace":
				var girl := motion.siblings.little
				_check(is_instance_valid(girl) and girl.global_position.y < 0.1, "one press brings the passenger safely down beside her brother")
			&"set_staff":
				_check(motion.petition.staff != null and motion.petition.staff.position.y < 0.09, "a single press leaves the bronze staff on the floor")
			&"prostrate":
				var pupil := (view.actors[map.staging.last_take(&"set_staff").id] as Node3D).get_child(0) as Person
				_check(pupil.fight_pose.lean > 1.0, "the pupil stays low to ask for leave")
			&"open_ranks":
				var player := view.actors[map.player_body.character_id] as Node3D
				_check((player.get_child(0) as Person).staged_amount > 0.99 and player.position.distance_to(VoxelMapGeometry.point(stood)) > 4.0, "one press puts the champion on a knee between the ranks")
			&"hand":
				_check(not motion.ranks.token.visible and not motion.ranks.tray.visible, "the next shot leaves the tray behind")
			&"close_journal":
				var attendant := map.staging.last_take(&"close_journal").other_id
				_check(not (view.actors[attendant] as Node3D).visible and motion.confidence.journal.visible, "after one press the usher is outside, the reader is still seated with the journal")
			&"dismiss_ranks":
				_check(box.line().contains("养心殿") and is_zero_approx(map.staging.left_seconds()), "one press brings the whisper after the last departure")
				for id: StringName in motion.ranks._file:
					_check(not (view.actors[id] as Node3D).visible, "the departing figure stays out of the whispered exchange")
			&"surface":
				_check(not motion.surface.visible and box.line().contains("拔了它"), "one press lands him and clears the spray")
			&"press_list":
				_check(motion.names.paper.visible and motion.names.cup.position.distance_to(motion.names.paper.position) < 0.5, "the cup holds the folded sheet after a cut")
			&"turn_list":
				_check(motion.names.cup.position.distance_to(motion.names.paper.position) > 1.0 and motion.names._name == null, "the sheet reaches the far side before a name is legible")
			&"drop_bundle":
				_check(motion.firewood.bundle != null and is_equal_approx(motion.firewood.bundle.position.y, 0.23), "one press leaves the bundle on the street")
			&"offer_leaf":
				_check(motion.sutra.leaf != null and motion.sutra.leaf.position.y < 1.0, "the offered leaf stays on the altar")
			&"lift_wineskin":
				_check(motion.wineskin.pouch != null and box.line().contains("龙头"), "the offering stays in both hands for the bow")
			&"cross_sill":
				var guest := (view.actors[map.staging.threshold.id] as Node3D).get_child(0) as Person
				var sill := VoxelMapGeometry.point(MapPlaces.doorway(map, &"city.xiangguo_yard", zone))
				var astride := (guest.sole(0).z - sill.z) * (guest.sole(1).z - sill.z) < 0.0
				_check(box.line().contains("大哥") and astride, "one press leaves one foot on either side of the sill")
			&"approach_desk":
				var entrant := view.actors[map.staging.threshold.id] as Node3D
				var writer := view.actors[map.staging.threshold.other_id] as Node3D
				_check(entrant.position.distance_to(writer.position) < 3.5 and motion.reunion.fan != null, "the brothers face each other at the table, the fan still folded")
			&"guide_wrist":
				_check(is_zero_approx(motion.lesson.blade.basis.z.y), "one press leaves the pupil's blade level")
			&"lay_sword":
				_check(motion.surrender.sword != null and motion.surrender.sword.visible, "the sword rests on the desk through the confession")
			&"escort_out":
				_check(motion.surrender.guards.is_empty() and _npcs(map, &"canyon.npc.adviser").is_empty(), "the escort leaves with the adviser")
			&"unpack_book":
				_check(motion.procession.book != null and motion.procession.book.visible, "the book stays open across the turn to the gate")
			&"shove_barrow":
				_check(motion.barrow.cart != null and motion.barrow.cart.visible, "the cart stays off to the side")
			&"grip_hilt":
				_check(map.staging.hilt != null and box.line().contains("二十年"), "陈显祖 holds his grip on the next line")
			&"dragon_sweep":
				_check(motion.dragons.guards.is_empty() and motion.dragons.crowns.is_empty() and motion.dragons.rift == null, "one press clears the ice and all the stand-ins")
			&"stay_block", &"seal_letter":
				_check(motion.bench.get_child_count() == 0, "%s: the desk is clear on the next page" % act)
			&"cart_in":
				_check(box.line().contains("让开") and motion.cart.cart != null and motion.cart.cart.visible, "one press parks the cart for the warning")
			&"unroll":
				var both := motion.papers.has_node("Original") and motion.papers.has_node("Copy")
				_check(box.line().contains("不得扰民") and both, "one press leaves the evidence in view as the court reads it")
				if both:
					var original := motion.papers.get_node("Original") as Node3D
					var copy := motion.papers.get_node("Copy") as Node3D
					_check(original.visible and copy.visible and not original.position.is_equal_approx(copy.position), "the two rolls lie side by side")
					var original_ink := original.find_children("*", "Label3D", true, false)
					var copy_ink := copy.find_children("*", "Label3D", true, false)
					_check(original_ink.size() == 1 and copy_ink.size() == 4, "the ministry has added three lines")
					for roll: Node3D in [original, copy]:
						_check(is_equal_approx((roll.get_node("Surface") as Node3D).scale.z, 1.0), "%s is fully open" % roll.name)
	_check(seen == expected and not map.scene_running(), "%s plays through its actions: %s" % [zone, seen])
	_check(map.staging.table == null and map.staging.parked == null and map.staging.hilt == null, "%s has no carried-over prop actions" % zone)
	_check(motion != null and motion.cart.cart == null and motion.bench.get_child_count() == 0 and motion.papers.get_child_count() == 0, "%s leaves no staged props" % zone)
	_check(map.player_body.global_position.is_equal_approx(stood), "%s never relocates the player" % zone)
	var after := map.inventory_state().direct_children(holder)
	match zone:
		&"green.path0":
			_check(state.marks.has("孩子回了家") and map.staging.last_take(&"embrace") == null and motion.siblings.little == null, "going home releases both children and the embrace")
			_check(map.npcs.first_npc_in_zone(&"native.npc.green_cave_kid", zone) == null and map.npcs.first_npc_in_zone(&"native.npc.green_mother", zone) == null, "a press sends the family off together")
		&"village.seal_altar":
			_check(concealed and state.marks.has("商玦劝过你") and not map.staging.witness.is_finite(), "the witness speaks before the entrance, then the scene clears")
		&"niling.yard":
			_check(map.staging.order == null and state.marks.has("被识破"), "the order passes to the fight")
		&"cloud.god2":
			_check(map.staging.list_press == null and map.staging.list_turn == null and map.staging.list_name == null and motion.names.paper == null, "the table is clear")
		&"choyin.n_gate":
			_check(map.staging.firewood == null and motion.firewood.bundle == null and motion.firewood.sling == null and motion.firewood.stool == null and motion.firewood.knife == null, "the gate is clear on either outcome")
		&"green.cavehall":
			_check(motion.petition.staff == null and not motion.petition.focus.is_finite() and map.staging.last_take(&"set_staff") == null, "the master and pupil leave the petition pose")
		&"latemoon.latemoon1":
			_check(motion.kin.veil == null and motion.kin.token == null and not motion.kin.focus.is_finite(), "no mask or token left in the hall")
		&"temple.temple1", &"waterfog.guildhall":
			_check(map.staging.audience == null and map.staging.rising == null and motion.audience.book == null and not motion.audience.focus.is_finite(), "the hall and its camera are released")
		&"choyin.n_street1":
			_check(map.staging.survey == null and map.staging.wineskin == null and motion.wineskin.pouch == null, "the flask returns to the belt")
		&"city.xiangguo_hall":
			_check(map.staging.threshold == null and map.staging.brush == null and map.staging.tea == null and map.staging.approach == null, "the reunion releases all four cues")
			_check(motion.reunion.get_child_count() == 0 and state.marks.has("骆家兄弟说完了话"), "the props clear before the choice")
		&"sanyen.temple":
			_check(map.staging.offering == null and map.staging.hush == null and map.staging.beads == null and motion.sutra.leaf == null and motion.sutra.beads == null and motion.sutra.monks.is_empty(), "the assembly disperses")
		&"snow.innerhall":
			_check(map.staging.lesson == null and map.staging.shield == null and map.staging.watcher == null and motion.lesson.blade == null and motion.lesson.shield == null, "the class and its weapons disperse")
		&"canyon.road":
			_check(concealed, "the masked man waits out of sight for the opening line")
			_check(map.staging.roadblock == null and state.marks.has("见过劫镖"), "the ambush passes to the fight")
		&"canyon.camp8":
			_check(map.staging.sword == null and motion.surrender.sword == null and motion.surrender.cloak == null, "the tent is clear")
			_check(state.marks.has("严廷殷交了关") and _npcs(map, &"canyon.npc.general").is_empty(), "the general has left for good")
		&"niling.winch":
			_check(map.staging.reading == null and motion.procession.walkers.is_empty() and motion.procession.book == null and motion.procession.gate == null, "the reading leaves no props or crowd")
			_check(view.occlusion.show.is_empty() and not view.occlusion.lending(), "the road is returned to passing figures")
			_check(state.marks.has("余孽有了去处") and state.marks.has("招安了余孽"), "the file reaches the gardener")
		&"choyin.yamen":
			var added := after.filter(func(id: StringName) -> bool: return not before.has(id))
			_check(state.marks.has("堂审过") and state.marks.has("陈显祖作了证"), "陈显祖 testifies at the hearing")
			_check(added.size() == 1 and map.item_instance_index().resolve(added[0]).item_definition_id == &"native:choyin/magistrate_letter", "the hearing gives exactly one real letter")
			for id: StringName in added:
				after.erase(id)
		&"guanbei.steppe_road":
			_check(state.marks.has("见过车路过") and _npcs(map, &"native.npc.passing_taoist").is_empty(), "both escorts leave with the cart")
		&"imperial.front_hall":
			_check(map.staging.last_take(&"close_journal") == null and map.staging.last_take(&"flinch_seated") == null and map.staging.last_take(&"show_key") == null and motion.confidence.journal == null and motion.confidence.key == null, "the audience lets go of the keys and book")
			var host := map.npcs.first_npc_in_zone(&"native.npc.yulan_zhao_private", zone)
			var guide := (view.actors[host.character_id] as Node3D).get_child(0) as Person
			_check(state.marks.has("见了皇帝") and guide.fight_pose == null and guide.pose == "stand", "the reader stays on his feet after both entrances")
		&"imperial.throne_hall":
			if expected.has(&"dismiss_ranks"):
				_check(map.staging.receiving == null and map.staging.dismissal == null and state.marks.has("见了福安"), "the file is released after 福安 speaks")
				if expected.has(&"open_ranks"):
					var added := after.filter(func(id: StringName) -> bool: return not before.has(id))
					_check(added.size() == 1 and map.item_instance_index().resolve(added[0]).item_definition_id == &"native:imperial/guard_token", "one real token at the audience")
					for id: StringName in added:
						after.erase(id)
			else:
				_check(state.marks.has("揭发过"), "the accusation reaches the drawn swords")
	_check(after == before, "%s keeps every original item in hand" % zone)
	session.queue_free()
	await _frames(tree, 3)


func _check_prop_motion(tree: SceneTree, map: WorldMapController, motion: VoxelSceneMotion, run: WorldMapStaging.Run) -> void:
	var body := map.runtime_body_for_character(run.id)
	var stood := body.global_position
	var view := map.get_node("MapView") as WorldVoxelView
	match run.act:
		&"embrace":
			var boy := (view.actors[run.other_id] as Node3D).get_child(0) as Person
			var girl := motion.siblings.little
			_check(girl != null and girl == boy.passenger and girl.global_position.y > 0.22, "the younger sibling is a passenger on the one follower")
			map.staging.advance(run.seconds * 0.61 - run.elapsed)
			await _frames(tree, 2)
			_check(girl != null and girl.global_position.y < 0.1 and girl.global_position.distance_to(boy.global_position) > 0.52, "both children reach the ground in the embrace")
		&"lead_children":
			var hug := map.staging.last_take(&"embrace")
			_check(map.staging.takes().filter(func(t: WorldMapStaging.Run) -> bool: return t.act == &"lead_children").size() == 2, "the two departures share one page")
			map.staging.advance(run.seconds * 0.58 - run.elapsed)
			await _frames(tree, 2)
			var boy := (view.actors[hug.other_id] as Node3D).get_child(0) as Person
			var mother := (view.actors[hug.id] as Node3D).get_child(0) as Person
			var girl := motion.siblings.little
			_check(girl != null and girl.fist(1).distance_to(mother.fist(0)) < 0.14 and boy.fist(0).distance_to(mother.fist(1)) < 0.14, "one child holds each hand on the way home")
		&"close_journal", &"flinch_seated", &"show_key":
			await _check_confidence(tree, map, motion, run)
			if run.act == &"show_key":
				# The guide's concurrent walk to the player really moves his body.
				return
		&"open_ranks":
			var player := view.actors[map.player_body.character_id] as Node3D
			var door := player.position
			map.staging.advance(run.seconds * 0.45 - run.elapsed)
			await _frames(tree, 2)
			var figure := player.get_child(0) as Person
			_check(figure.walking and is_zero_approx(figure.staged_amount) and player.position.distance_to(door) > 1.0, "the champion walks before kneeling")
		&"hand":
			_check(motion.ranks.tray != null and motion.ranks.token != null, "the token arrives on the tray")
			map.staging.advance(run.seconds * 0.55 - run.elapsed)
			await _frames(tree, 2)
			var receiver := (view.actors[map.player_body.character_id] as Node3D).get_child(0) as Person
			_check(receiver.shown_pose != null and receiver.shown_pose.hip.y < -0.3, "the champion receives the token on both knees")
			_check(not view.staging_show.has_node("Flying"), "only the token on the tray is shown")
		&"dismiss_ranks":
			_check(motion.ranks._file.size() == 6, "the four officials and both speakers file out")
			map.staging.advance(run.seconds * 0.58 - run.elapsed)
			await _frames(tree, 2)
			var gone := motion.ranks._file.filter(func(id: StringName) -> bool: return not (view.actors[id] as Node3D).visible)
			_check(not gone.is_empty() and gone.size() < motion.ranks._file.size(), "the nearest rank leaves before the last")
		&"surface":
			_check(motion.surface.visible and motion.surface.pool.is_finite() and not map.staging.unseen(run.id), "a disturbance in the real pool, no longer hidden")
			map.staging.advance(1.5 - run.elapsed)
			await _frames(tree, 2)
			var diver := view.actors[run.id] as Node3D
			_check(diver.position.y > 0.5 and stood == body.global_position, "the leap is only in the picture")
		&"hold_sword", &"give_order":
			_check(map.staging.order == run and motion.unmask.focus.is_finite(), "the waiting swordsman holds the frame")
		&"wheel_round", &"press_in":
			_check(run.guards.size() == 2 and run.guards[0] != run.guards[1], "a pair of distinct sentries turns to answer")
			if run.act == &"press_in":
				map.staging.advance(motion.unmask.LAND - run.elapsed)
				await _frames(tree, 2)
				_check(motion.unmask.impact > 0.0, "the first landing is accented")
		&"press_list":
			_check(motion.names.paper != null and not motion.names.paper.visible, "the paper starts inside a sleeve")
		&"turn_list":
			map.staging.advance(1.09 - run.elapsed)
			await _frames(tree, 2)
			_check(motion.names.paper.position.y > 0.28 and motion.names._name == null, "the sheet lifts and turns, still anonymous")
		&"name_list":
			_check(motion.names._name != null and motion.names._name.text == tr("瑷伦"), "the guardian's name arrives with the line")
		&"drop_bundle":
			_check(motion.firewood.bundle != null and motion.firewood.bundle.position.y > 1.1, "the load starts on the shoulder")
		&"whittle":
			_check(motion.firewood.knife != null and motion.firewood.sling != null and motion.firewood.stool != null and motion.firewood.bundle == null, "the wounded man sits to carve instead")
		&"lift_arm":
			map.staging.advance(1.05 - run.elapsed)
			await _frames(tree, 2)
			var lifted := motion.firewood.sling.position.y
			map.staging.advance(0.40)
			await _frames(tree, 2)
			_check(motion.firewood.sling.position.y < lifted - 0.08, "the failed lift settles into the sling")
		&"escort_kin":
			var old := view.actors[run.id] as Node3D
			var start := old.position
			map.staging.advance(0.73 * run.seconds - run.elapsed)
			await _frames(tree, 2)
			_check(old.position.distance_to(start) > 1.4 and body.global_position == stood, "the elder walks in without moving her body")
		&"follow_sheathed":
			_check(is_instance_valid(motion.kin.veil) and motion.kin.veil.get_child_count() > 0, "the daughter enters with her face covered")
		&"grip_token":
			_check(is_instance_valid(motion.kin.token) and motion.kin.token.get_child_count() > 0, "the token has a visible face")
		&"shelter_kin":
			var elder := view.actors[run.id] as Node3D
			var seat := view.actors[map.staging.last_take(&"escort_kin").other_id] as Node3D
			var gap := seat.position.distance_to(elder.position)
			map.staging.advance(0.80 * run.seconds - run.elapsed)
			await _frames(tree, 2)
			_check(elder.position.distance_to(seat.position) < gap - 0.45, "the mother steps forward to shield her daughter")
		&"return_together":
			var mother := view.actors[run.id] as Node3D
			var daughter := view.actors[map.staging.last_take(&"follow_sheathed").id] as Node3D
			var start := mother.position
			var behind := daughter.position
			map.staging.advance(0.74 * run.seconds - run.elapsed)
			await _frames(tree, 2)
			_check(mother.visible and daughter.visible and start.distance_to(mother.position) > 2.0 and behind.distance_to(daughter.position) > 1.0, "the returning pair remain on screen after HOME")
		&"set_staff":
			_check(motion.petition.staff != null and motion.petition.staff.position.y > 0.45, "the pupil brings the staff in upright")
		&"prostrate":
			_check(motion.petition.staff.position.y < 0.09, "the staff stays between them")
		&"open_eyes":
			var teacher := (view.actors[run.id] as Node3D).get_child(0) as Person
			var shut := teacher.eyes.scale.y
			map.staging.advance(0.90 * run.seconds - run.elapsed)
			await _frames(tree, 2)
			_check(teacher.eyes.scale.y > shut * 1.8 and absf(teacher.fight_pose.head.y) > 0.32, "the teacher opens his eyes and turns to the player")
		&"greet_at_altar":
			var master := view.actors[run.other_id] as Node3D
			var seat := motion.audience.to_local(master.global_position)
			var half_width := motion.audience._half.x
			_check(seat.z < 0.0 and seat.x > half_width and seat.x < half_width + 1.5, "the teacher waits behind the open end of the altar")
		&"rise_at_altar":
			var master := (view.actors[run.id] as Node3D).get_child(0) as Person
			_check(master.fight_pose != null and master.fight_pose.hip.y < -0.3, "still seated when addressed")
			map.staging.advance(1.44 - run.elapsed)
			await _frames(tree, 2)
			_check(master.fight_pose != null and is_zero_approx(master.fight_pose.hip.y) and body.global_position == stood, "the teacher rises in the picture only")
		&"press_armrest":
			var claimant := view.actors[run.id] as Node3D
			var from := claimant.position
			map.staging.advance(motion.audience.TOUCH + 0.04 - run.elapsed)
			await _frames(tree, 2)
			var elder := claimant.get_child(0) as Person
			var rail := motion.audience.to_local(elder.aim)
			var palm := elder.fist(elder.leads() if elder.aim_with == &"hand" else 1 - elder.leads())
			_check(palm.distance_to(elder.aim) < 0.05, "the palm reaches the wood")
			_check(from.distance_to(claimant.position) > 2.5 and body.global_position == stood, "the elder crosses to the chair without moving his body on the map")
			_check(rail.is_finite() and absf(rail.x) < 0.7 and rail.y > 1.0 and rail.y < 1.3 and absf(rail.z) < 0.5 and elder.aim_share > 0.99, "one hand on the armrest")
		&"survey_lane":
			_check(motion.wineskin.pouch != null and map.staging.wineskin == null, "the elder looks around before he is recognised")
		&"cross_sill":
			var arrival := view.actors[run.id] as Node3D
			var door := VoxelMapGeometry.point(MapPlaces.doorway(map, &"city.xiangguo_yard", run.room))
			_check(arrival.position.distance_to(door) < 0.6 and arrival.position.z > door.z and motion.reunion.fan != null, "the visitor waits just outside the real door")
			_check(stood == body.global_position, "only the visitor's picture stands at the door")
			motion.reunion.sync(view, map.staging, false)
		&"still_brush":
			var low := motion.reunion.brush.position.y
			map.staging.advance(run.seconds * 0.54 - run.elapsed)
			await _frames(tree, 2)
			_check(motion.reunion.brush.position.y > low + 0.12 and not motion.reunion.tea.visible, "the brush lifts away from the paper before the tea shot")
		&"raise_tea":
			var low := motion.reunion.tea.position.y
			map.staging.advance(run.seconds * 0.55 - run.elapsed)
			await _frames(tree, 2)
			_check(motion.reunion.tea.visible and motion.reunion.tea.position.y > low + 0.13, "the silent witness raises the bowl")
		&"approach_desk":
			map.staging.advance(run.seconds * 0.5 - run.elapsed)
			await _frames(tree, 2)
			var walker := view.actors[run.id] as Node3D
			_check(motion.reunion.to_local(walker.global_position).z < -2.0 and stood == body.global_position, "the visitor crosses the floor without moving either NPC body")
		&"lift_wineskin":
			var belt := motion.wineskin.pouch.global_position
			map.staging.advance(3.99 - run.elapsed)
			await _frames(tree, 2)
			var keeper := (view.actors[run.id] as Node3D).get_child(0) as Person
			_check(motion.wineskin.pouch.global_position.y > belt.y + 0.2 and not keeper.hip_gourd.visible, "one wineskin, lifted off the belt")
		&"offer_leaf":
			_check(motion.sutra.leaf != null and motion.sutra.leaf.position.y > 1.0 and motion.sutra.monks.size() == 5, "the guest carries the leaf past the seated monks")
		&"hush_chant":
			map.staging.advance(0.91 - run.elapsed)
			await _frames(tree, 2)
			var row := motion.sutra.monks
			_check(row.size() == 5 and row[0].shown_pose.head.x > 0.6 and row[-1].shown_pose.head.x < 0.0, "the monks look up in succession")
		&"lower_beads":
			var raised := motion.sutra.beads.position.y
			map.staging.advance(1.45 - run.elapsed)
			await _frames(tree, 2)
			_check(motion.sutra.beads.position.y < raised - 0.2, "the beads descend after the hall falls quiet")
		&"guide_wrist":
			var teacher := (view.actors[run.id] as Node3D).get_child(0) as Person
			var pupil := (view.actors[run.other_id] as Node3D).get_child(0) as Person
			map.staging.advance(1.37 - run.elapsed)
			await _frames(tree, 2)
			_check(teacher.fist(1).distance_to(pupil.fist(0)) < 0.21 and motion.lesson.blade.basis.z.y > 0.2, "the teacher takes the wrist before lowering the blade")
		&"rest_shield":
			var raised := motion.lesson.shield.position.y
			map.staging.advance(2.99 - run.elapsed)
			await _frames(tree, 2)
			_check(motion.lesson.shield.position.y < raised and is_zero_approx(motion.lesson.copy.basis.z.y), "the shield is down and the second bamboo blade level")
		&"watch_lesson":
			_check(map.staging.watcher == run and motion.lesson.focus.is_finite(), "the silent figure in the veranda")
		&"bar_road":
			_check(motion.barrow.mask != null and motion.barrow.cart != null, "a masked man rises ahead of the cart")
		&"shove_barrow":
			var wheel := motion.barrow.cart.get_node("Wheel") as Node3D
			var start := wheel.global_transform
			map.staging.advance(1.12 - run.elapsed)
			await _frames(tree, 2)
			_check(not wheel.global_basis.is_equal_approx(start.basis) and wheel.global_position.distance_to(start.origin) > 0.2, "the wheel turns as the barrow rolls")
		&"spring_out":
			var rush := map.staging.takes().filter(func(other: WorldMapStaging.Run) -> bool: return other.act == run.act)
			_check(rush.size() == 2 and rush[0].index == 0 and rush[1].index == 1 and rush[0].id != rush[1].id, "two distinct attackers break cover in sequence")
		&"lay_sword":
			map.staging.advance(run.seconds * 0.75 - run.elapsed)
			await _frames(tree, 2)
			var general := (view.actors[run.id] as Node3D).get_child(0) as Person
			_check(general.hip_sword != null and not general.hip_sword.visible and motion.surrender.sword != null and motion.surrender.sword.visible, "a single sword, now on the desk")
		&"escort_out":
			_check(run.leaves and motion.surrender.guards.size() == 2, "two guards for the real adviser")
		&"cloak_out":
			map.staging.advance(run.seconds * 0.48 - run.elapsed)
			await _frames(tree, 2)
			_check(run.leaves and motion.surrender.cloak != null and motion.surrender.cloak.visible, "the general leaves in his cloak")
			map.staging.advance(run.seconds * 0.78 - run.elapsed)
			await _frames(tree, 2)
			var witness := view.actors[map.player_body.character_id] as Node3D
			_check(witness.position.distance_to(view.actors[run.id].position) > 1.4, "the player yields the doorway to the general")
		&"unpack_book", &"chant":
			_check(motion.procession.book != null, "the book is in the picture")
		&"part_gate":
			_check(motion.procession.gate != null and motion.procession.walkers.is_empty(), "the gate moves before anyone comes through")
		&"file_out", &"welcome":
			_check(motion.procession.walkers.size() == 4 and motion.procession.mallet != null, "three children, then the reader with the mallet")
		&"enter":
			_check(run.action.place == &"fanfang.shield_yard.beside.2" and run.walks, "安敦 steps into view from the yard side of the doorway")
			return
		&"grip_hilt":
			map.staging.advance(1.95 - run.elapsed)
			await _frames(tree, 2)
			var witness := (view.actors[run.id] as Node3D).get_child(0) as Person
			_check(witness.hilt.is_finite() and witness.fist(1).distance_to(witness.torso.to_global(witness.hilt)) < 0.08, "the left palm meets the actual hilt")
			_check(witness.armed.is_empty(), "the witness has not drawn his sword")
		&"surround":
			map.staging.advance(2.1 - run.elapsed)
			await _frames(tree, 2)
			var count: int = 0
			for attacker: WorldMapStaging.Run in map.staging.takes():
				if attacker.act != run.act:
					continue
				var actor: Node3D = view.actors[attacker.id]
				_check(attacker.index == count and attacker.other_id == map.player_body.character_id, "a distinct approach targeting the player")
				_check(actor.visible and not (actor.get_child(0) as Person).armed.is_empty(), "each blade is out")
				_check(map.runtime_body_for_character(attacker.id).global_position == attacker.from, "the battle still starts from the authored positions")
				count += 1
			_check(count == 3, "all three approach together")
		&"dragon_sweep":
			map.staging.advance(run.seconds * 0.32 - run.elapsed)
			await _frames(tree, 2)
			var show := motion.dragons
			_check(show._dragons.size() == 6 and show.crowns.size() == 4 and show.focus.is_finite(), "all six rise over four black crowns")
			map.staging.advance(run.seconds * 0.44 - run.elapsed)
			await _frames(tree, 2)
			_check(show.impact > 0.0 and show.rift != null and show.rift.visible, "the rift opens on impact")
			map.staging.advance(run.seconds * 0.65 - run.elapsed)
			await _frames(tree, 2)
			_check(show.guards.all(func(guard: Person) -> bool: return not guard.visible), "the dive has swept everyone under")
		&"stay_block", &"seal_letter":
			_check(motion.bench.get_child_count() > 0, "%s: the magistrate has his writing desk" % run.act)
			if motion.bench.get_child_count() == 0:
				return
			if run.act == &"stay_block":
				var block := motion.bench.get_node("Block") as Node3D
				var resting := block.position.y
				map.staging.advance(run.seconds * 0.45 - run.elapsed)
				await _frames(tree, 2)
				_check(block.position.y > resting and is_zero_approx(motion.impact), "the block hangs in the air without a blow")
			else:
				var red := motion.bench.get_node("Vermilion") as Node3D
				_check(not red.visible, "the letter starts unsealed")
				map.staging.advance(run.seconds * 0.82 - run.elapsed)
				await _frames(tree, 2)
				_check(red.visible and motion.impact > 0.0, "the camera accents the stamp")
				map.staging.advance(run.seconds * 0.92 - run.elapsed)
				await _frames(tree, 2)
				_check(red.visible and is_zero_approx(motion.impact), "only the red impression lasts")
		&"cart_in", &"cart_out":
			var rear := map.runtime_body_for_character(run.other_id)
			var cart := motion.cart.cart
			_check(rear != null and rear != body and cart != null, "one cart between two distinct escorts")
			if rear == null or cart == null:
				return
			var behind := rear.global_position
			var start := cart.position
			var wheel := cart.get_node("Wheel0") as Node3D
			var angle := wheel.rotation.z
			map.staging.advance(run.seconds * 0.45 - run.elapsed)
			await _frames(tree, 2)
			_check(cart.position.x < start.x and not is_equal_approx(wheel.rotation.z, angle), "%s rolls west" % run.act)
			_check(rear.global_position == behind, "the rear escort moves only in the picture")
		&"unroll":
			_check(run.action.item == &"native:imperial/original_decree" and run.action.counterpart == &"native:imperial/war_ministry_copy", "the court compares the two documents fetched in chapter nine")
			map.staging.advance(2.45 - run.elapsed)
			await _frames(tree, 2)
			var original := motion.papers.get_node_or_null("Original") as Node3D
			var copy := motion.papers.get_node_or_null("Copy") as Node3D
			_check(original != null and original.visible and (copy == null or not copy.visible), "the original is laid out first")
		&"set_table":
			_check(motion.papers.get_child_count() == 1, "the empty table is there before the audience begins")
	_check(body.global_position == stood, "%s only moves the figure in the picture" % run.act)


# --- 唤首, whole ---


## The scene as shipped, each line taken on by a press once its action has begun: what is shown
## at each beat, and the same people gone and come as the rules had it.
func _check_the_scene(tree: SceneTree) -> void:
	var session: WorldSessionController = await _altar(tree, false)
	if session == null:
		return
	var map: WorldMapController = session.active_map() as WorldMapController
	var stage: WorldMapStaging = map.staging
	var hud: SharedGameplayUI = session.shared_ui()
	var box: WorldDialogueBox = hud.dialogue_box
	var view: WorldVoxelView = map.get_node("MapView") as WorldVoxelView
	var shang: NpcRuntimeState = _npc(map, SHANG)
	var xuan: NpcRuntimeState = _npc(map, XUAN)
	var shang_body: WorldCharacterBody2D = map.runtime_body_for_character(shang.character_id)
	var xuan_body: WorldCharacterBody2D = map.runtime_body_for_character(xuan.character_id)
	var player: WorldCharacterBody2D = map.player_body
	var shade_spot: Vector2 = map.resolve_spawn_marker(&"niling.altar.shade.1").global_position
	var behind: Vector2 = map.resolve_spawn_marker(BEHIND).global_position
	var xuan_stood: Vector2 = xuan_body.global_position
	var story: VoxelStoryFx = null
	var lines: Array[String] = []
	var frames: Dictionary[int, StringName] = {}
	var seen: Dictionary[String, bool] = {}
	var seen_line: String = ""
	var between: int = 0
	var fought: bool = false
	for _i: int in 60 * 240:
		await tree.process_frame
		if session.combat_encounter_coordinator().has_active_encounter():
			fought = true
			break
		if stage.between():
			between += 1
			if xuan.exists_in_map and lines.size() == 13:
				seen["xuan walks out"] = seen.get("xuan walks out", false) or xuan_body.global_position.distance_to(xuan_stood) > 20.0
			continue
		if not box.is_open():
			continue
		var line: String = box.line()
		if line != seen_line:
			seen_line = line
			lines.append(line)
			frames[lines.size()] = stage.shot_frame()
			var shade: NpcRuntimeState = _npc(map, SHADE)
			match lines.size():
				3:
					seen["xuan turns"] = xuan_body.facing.is_equal_approx(_toward(xuan_body.global_position, player.global_position))
				4:
					seen["xuan reports"] = xuan_body.facing.is_equal_approx(_toward(xuan_body.global_position, shang_body.global_position)) and stage.shot_points().size() == 2
				5:
					seen["shade waits"] = shade != null and stage.unseen(shade.character_id)
				6:
					seen["shade rises"] = shade != null and not stage.unseen(shade.character_id) and stage.emerged(shade.character_id) < 0.2 and map.view_anchor().is_equal_approx(shade_spot)
					seen["shade reaches"] = shade != null and stage.pose(shade.character_id) == WorldMapStaging.POSE_REACH
				7:
					seen["shade stops"] = shade != null and stage.pose(shade.character_id).is_empty() and stage.shivers(session.player_runtime().character_id)
				9:
					seen["toss begins"] = stage.pose(shang.character_id) == WorldMapStaging.POSE_GIVE and stage.left_seconds() > SceneStage.seconds(&"toss") - 0.1
				11:
					seen["shade thins"] = shade != null and shade.exists_in_map and stage.dissolved(shade.character_id) < 0.2 and stage.left_seconds() > 0.0
				13:
					seen["shade gone, xuan stays"] = shade == null and xuan.exists_in_map
				14:
					seen["xuan gone"] = not xuan.exists_in_map and xuan.has_flag(NpcDefinition.FLAG_GONE)
					seen["shang sets out"] = stage.left_seconds() > 1.0
				15:
					seen["shang at the door"] = shang_body.global_position.distance_to(behind) < 1.0 and shang.exists_in_map
				16:
					var runners: Array[NpcRuntimeState] = _npcs(map, RUNNER)
					seen["runners rise"] = runners.size() == 2 and stage.emerged(runners[0].character_id) < 0.2
					seen["shang walks out"] = shang.exists_in_map and stage.left_seconds() > 0.0 and stage.directed(shang.character_id)
			continue
		if lines.size() == 9 and not stage.flights().is_empty():
			seen["key flies"] = stage.flights()[0][2] == KEY and stage.flights()[0][1] == xuan.character_id
		if lines.size() == 6 and is_instance_valid(view.story_fx) and view.story_fx.played.has("shade_called"):
			story = view.story_fx
		# Each line taken on once what it shows has had a moment (a toss, until the key is caught).
		var hold: bool = (lines.size() == 9 and stage.left_seconds() > 0.1) or (lines.size() == 6 and story == null)
		if not hold and not box.typing():
			_press(hud)
	_check(lines.size() == 16, "sixteen lines, as before: %d" % lines.size())
	_check(fought, "the 鬼卒 fall on the player when it is over")
	for beat: String in ["xuan turns", "xuan reports", "shade waits", "shade rises", "shade reaches", "shade stops", "toss begins", "key flies", "shade thins", "shade gone, xuan stays", "xuan gone", "shang sets out", "xuan walks out", "shang at the door", "runners rise", "shang walks out"]:
		_check(seen.get(beat, false), "the beat is shown: %s" % beat)
	_check(between > 3, "玄冥子's way out is walked between two lines, the world held: %d frames" % between)
	_check(frames.get(1, &"") == &"wide" and frames.get(2, &"") == &"near" and frames.get(4, &"") == &"two" and frames.get(6, &"") == &"look" and frames.get(9, &"") == &"two" and frames.get(16, &"") == &"look", "the shots: %s" % [frames])
	_check(story != null and story.played.count("shade_called") == 1, "the shade's 主线场面 played once, with its line")
	_check(session.player_runtime().state.marks.has(SCENE_MARK), "the scene's mark")
	_check(not shang.exists_in_map and shang.has_flag(NpcDefinition.FLAG_GONE) and not xuan.exists_in_map and _npc(map, SHADE) == null and _npcs(map, RUNNER).size() == 2, "商玦, 玄冥子 and the shade gone; two 鬼卒 there")
	await _frames(tree, 4)
	_check(not map.scene_running() and not session.scene_held() and not stage.shows(), "the scene is over when the fight has begun")
	_check(not stage.busy() and not stage.between() and stage.shot_frame().is_empty(), "the staging is done: %s %s" % [stage.busy(), stage.between()])
	for runner: NpcRuntimeState in _npcs(map, RUNNER):
		_check(view.actors.has(runner.character_id) and not stage.unseen(runner.character_id), "a 鬼卒 is seen in the fight")
	session.free()
	await tree.process_frame


# --- the feel off ---


## The suites' feel: nothing is staged, a leave leaves at once, a comer is put beside the player.
func _check_feel_off(tree: SceneTree) -> void:
	_check(not SceneStage.on(), "the feel off")
	var session: WorldSessionController = await _altar(tree, true)
	if session == null:
		return
	var map: WorldMapController = session.active_map() as WorldMapController
	var stage: WorldMapStaging = map.staging
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var view: WorldVoxelView = map.get_node("MapView") as WorldVoxelView
	var shang: NpcRuntimeState = _npc(map, SHANG)
	var xuan: NpcRuntimeState = _npc(map, XUAN)
	var shang_body: WorldCharacterBody2D = map.runtime_body_for_character(shang.character_id)
	var xuan_body: WorldCharacterBody2D = map.runtime_body_for_character(xuan.character_id)
	var home: Vector2 = shang_body.global_position
	var facing: Vector2 = shang_body.facing
	_tell(map, shang, [
		{"say": "一", "do": [{"act": "walk", "to": String(BEHIND)}, "kneel", {"act": "face", "toward": "player"}], "shot": "near", "fx": "shade_called"},
		{"comes": String(XUAN), "from": String(ALTAR), "do": {"act": "enter", "from": String(SOUTH_DOOR)}},
		{"summon": "niling.altar.shade", "do": "emerge"},
		{"leave": true, "do": {"act": "exit", "by": String(SOUTH_DOOR)}},
	])
	_check(not stage.directs() and not stage.busy() and not stage.shows() and not box.is_open(), "nothing is staged, nothing read in a box")
	_check(shang_body.global_position.is_equal_approx(home) and shang_body.facing.is_equal_approx(facing) and stage.pose(shang.character_id).is_empty(), "商玦 neither walks nor kneels nor turns")
	_check(xuan_body.global_position.distance_to(map.player_body.global_position) < 110.0, "who comes is beside the player at once: %s" % xuan_body.global_position.distance_to(map.player_body.global_position))
	var shade: NpcRuntimeState = _npc(map, SHADE)
	_check(shade != null and shade.exists_in_map and not stage.unseen(shade.character_id), "who is summoned is there, seen")
	_check(not xuan.exists_in_map and xuan.has_flag(NpcDefinition.FLAG_GONE), "who leaves is gone at once")
	_check(stage.shot_frame().is_empty() and stage.fx_claimed().is_empty() and not map.view_anchor().is_equal_approx(Vector2.ZERO), "no shot, no 主线场面 claimed")
	await _frames(tree, 6)
	_check(not is_instance_valid(view.staging_show), "the view makes nothing for it")
	session.free()
	await tree.process_frame


# --- helpers ---


## A session in the 后殿 as chapter 3 comes to it (the story written by the fixture, the player put
## at the 北门's arrival point), its view built. `stopped`: the 唤首 scene is stopped before its
## first line, 商玦 and 玄冥子 left standing for the suite's own acts.
func _altar(tree: SceneTree, stopped: bool) -> WorldSessionController:
	var session: WorldSessionController = Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree, 4)
	StoryFixtures.chapter3_dungeon_done(session)
	session.record_journal()
	var map: WorldMapController = MapPlaces.enter(session, ALTAR, &"niling.altar.front_entry")
	_check(map != null and map.map_id() == &"niling.rear", "in the 后殿")
	if map == null:
		session.free()
		return null
	if stopped:
		for _i: int in 30:
			await tree.process_frame
			if map.scene_running():
				break
		_check(map.scene_running() and not session.shared_ui().dialogue_box.is_open(), "the 唤首 scene began; stopped before its first line (TEST-ONLY)")
		map.npc_life.npc_ambience().cancel_call(_npc(map, SHANG).character_id)
		map.npc_life.end_scene()
	var view: WorldVoxelView = map.get_node_or_null("MapView") as WorldVoxelView
	var me: StringName = session.player_runtime().character_id
	for _i: int in 600:
		if view != null and view.actors.has(me) and view.actors.has(_npc(map, SHANG).character_id) and view.actors.has(_npc(map, XUAN).character_id):
			break
		await tree.process_frame
	_check(view != null and view.actors.has(me) and _npc(map, SHANG) != null and _npc(map, XUAN) != null, "its view built, 商玦 and 玄冥子 standing")
	return session


## `npc` tells `steps` as a scene's call does: the scene held, the lines read in the box.
func _tell(map: WorldMapController, npc: NpcRuntimeState, steps: Array) -> void:
	var errors: Array[String] = []
	var act: ScriptedAct = ScriptedAct.from_record(ContentRecordReader.new({"steps": steps}, "t", errors))
	_check_quiet(errors.is_empty(), "the suite's act reads: %s" % [errors])
	var life: WorldMapNpcLife = map.npc_life
	if not life.scene_running():
		life._begin_scene(npc)
	life.teller = npc.character_id
	map.acts.run(act, npc, life.npc_ambience().random().legacy_random)
	life.teller = &""


## The suite's scene over: the box shut if it still shows, the scene ended as the map ends it.
func _end(map: WorldMapController, box: WorldDialogueBox) -> void:
	if box.is_open():
		box.close()
	map.npc_life.end_scene()


## The first of them standing in the 后殿, one who only waits for its way out to be shown too.
func _npc(map: WorldMapController, definition_id: StringName) -> NpcRuntimeState:
	return map.npcs.first_npc_in_zone(definition_id, ALTAR, true, &"", true)


func _npcs(map: WorldMapController, definition_id: StringName) -> Array[NpcRuntimeState]:
	var found: Array[NpcRuntimeState] = []
	for npc: NpcRuntimeState in map.npc_runtimes():
		if NpcDefinition.unnamed_id(npc.definition().definition_id) == definition_id and npc.exists_in_map and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE:
			found.append(npc)
	return found


## The way a body at `from` faces when it looks at `to` (one of eight).
func _toward(from: Vector2, to: Vector2) -> Vector2:
	return Vector2.from_angle(snappedf((to - from).angle(), PI / 4.0))


func _press(hud: SharedGameplayUI) -> void:
	var key := InputEventAction.new()
	key.action = &"interact"
	key.pressed = true
	hud._unhandled_input(key)


func _frames(tree: SceneTree, count: int) -> void:
	for _i: int in count:
		await tree.process_frame


func _physics(tree: SceneTree, count: int) -> void:
	for _i: int in count:
		await tree.physics_frame


func _check(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)


## A check made many times over (once a frame): counted once, failing once.
var _quiet: Dictionary[String, bool] = {}
func _check_quiet(condition: bool, label: String) -> void:
	if not _quiet.has(label):
		_quiet[label] = true
		assertions += 1
	if not condition and not failures.has(label):
		failures.append(label)


## Figure offsets never move the two bodies. A cut releases hands, heat and
## the push-in even when it happens on the frame of contact.
func _check_contact(tree: SceneTree, session: WorldSessionController) -> void:
	var map := session.active_map() as WorldMapController
	var stage: WorldMapStaging = map.staging
	var view := map.get_node("MapView") as WorldVoxelView
	var motion: VoxelSceneMotion = view.staging_show.motion
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var shang: NpcRuntimeState = _npc(map, SHANG)
	var xuan: NpcRuntimeState = _npc(map, XUAN)
	var actor := view.actors[shang.character_id].get_child(0) as Person
	var target := view.actors[xuan.character_id].get_child(0) as Person
	var home: Vector2 = map.runtime_body_for_character(xuan.character_id).global_position
	var start: Vector2 = map.player_body.global_position
	_tell(map, shang, [{"line": "一剑", "do": {"who": "player", "act": "pierce", "toward": String(XUAN)}}])
	await _frames(tree, 3)
	stage.advance(SceneStage.seconds(&"pierce") * 0.19)
	await _frames(tree, 2)
	_check(is_zero_approx(motion.impact) and target.fight_pose != null and is_zero_approx(target.fight_pose.lean), "the victim holds still until the thrust")
	stage.advance(SceneStage.seconds(&"pierce") * 0.19)
	await _frames(tree, 2)
	_check(motion.impact > 0.70 and target.fight_pose != null and target.fight_pose.lean > 0.0, "the point reaches the back before the stagger")
	_check(map.player_body.global_position == start and map.runtime_body_for_character(xuan.character_id).global_position == home, "the lunge and recoil leave the footprints alone")
	_end(map, box)
	await _frames(tree, 4)
	_check(target.fight_pose == null and is_zero_approx(motion.impact) and not motion.focus.is_finite(), "a cut releases the sword shot")
	var idle: String = target.pose
	target.pose = Person.LIE
	_tell(map, shang, [
		{"emote": "运功", "do": {"act": "channel", "toward": String(XUAN)}},
		{"emote": "坐起", "do": {"act": "sit_up", "who": String(XUAN)}},
		{"say": "好了。"},
	])
	await _frames(tree, 4)
	stage.advance(SceneStage.seconds(&"channel") * 0.60)
	await _frames(tree, 6)
	var palm := motion.get_node_or_null("Palm") as Node3D
	_check(palm != null and palm.global_position.distance_to(actor.limb(actor.aim_with)[1]) < 0.06, "the glow stays on the healer's palm")
	_check(target.staged_shiver > 0.0 and target.frame.rotation.x < -1.5 and not target.walking, "the shiver never stands the patient up")
	box.advance()
	await _frames(tree, 3)
	_check(not motion.has_node("Palm") and actor.fight_pose == null and is_zero_approx(target.staged_shiver), "skipping releases the hand and steam")
	box.advance()
	await _frames(tree, 4)
	_check(target.staged == "sit_up" and is_zero_approx(target.frame.rotation.x) and target.legs[0].rotation.x < -1.5, "the patient sits up with feet still on the mat")
	_end(map, box)
	await _frames(tree, 3)
	_check(target.staged.is_empty() and target.frame.rotation.x < -1.5, "no seated pose left after the scene")
	target.pose = idle
	await _frames(tree, 3)


## The seated thief stands with one tablet. The same hand keeps it through the turn
## and gives it up to the flight. Here nobody really leaves, so we can check the reset.
func _check_escape(tree: SceneTree, session: WorldSessionController) -> void:
	var map := session.active_map() as WorldMapController
	var view := map.get_node("MapView") as WorldVoxelView
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var stage: WorldMapStaging = map.staging
	var npc: NpcRuntimeState = _npc(map, SHANG)
	var actor: Node3D = view.actors[npc.character_id]
	var figure := actor.get_child(0) as Person
	var idle: String = figure.pose
	figure.pose = "sit_ground"
	var body: WorldCharacterBody2D = map.runtime_body_for_character(npc.character_id)
	var home: Vector2 = body.global_position
	var ground: Vector3 = actor.position
	var escape: Node3D = view.staging_show.motion.escape_show
	var tablet := "native:fanfang/bronze_tablet"
	var lift := {"emote": "亮牒", "do": {"act": "brandish", "item": tablet}}
	_tell(map, npc, [
		lift,
		{"line": "一声骂。", "do": {"act": "face", "toward": String(BEHIND)}},
		{"say": "拿着。走。", "do": {"act": "toss", "item": tablet, "to": "player"}},
		{"line": "纵身一跃。", "do": {"act": "leap_out", "to": String(BEHIND)}},
		{"line": "空了。"},
	])
	await _frames(tree, 3)
	var low: float = figure.hand(0).y
	stage.advance(SceneStage.seconds(&"brandish") * 0.75)
	await _frames(tree, 3)
	var held := escape.get_node_or_null("Held") as Node3D
	_check(held != null and not figure.at_ease and figure.hand(0).y > low + 0.35, "the raised hand clears the seated idle")
	box.advance()
	await _frames(tree, 3)
	_check(body.facing.is_equal_approx(_toward(home, map.resolve_spawn_marker(BEHIND).global_position)), "the thief turns toward the noise")
	_check(is_instance_valid(held) and held.visible and escape.get_child_count() == 1 and figure.fight_pose != null, "one tablet stays up through the turn")
	box.advance()
	await _frames(tree, 3)
	_check(is_instance_valid(held) and stage.flights().is_empty(), "the tablet is still in hand as the arm draws back")
	stage.advance(SceneStage.seconds(&"toss") * 0.44)
	await _frames(tree, 3)
	_check(escape.get_child_count() == 0 and stage.flights().size() == 1 and view.staging_show.has_node("Flying"), "one tablet in flight, none left in the hand")
	box.advance()
	stage.advance(SceneStage.seconds(&"leap_out") * 0.36)
	await _frames(tree, 3)
	_check(actor.visible and actor.position.y > ground.y + 1.0 and body.global_position.is_equal_approx(home), "the figure springs up without moving its body on the map")
	_check(not view.staging_show.has_node("Flying") and not figure.at_ease, "pressing past the toss clears the flight and keeps the figure off its seat")
	stage.advance(SceneStage.seconds(&"leap_out") * 0.36)
	await _frames(tree, 3)
	_check(not actor.visible and stage.left_seconds() > 0.0, "the figure clears the roof before the action ends")
	box.advance()
	await _frames(tree, 3)
	_check(stage.unseen(npc.character_id) and not actor.visible, "skipping the tail of the leap never brings the figure back")
	_end(map, box)
	await _frames(tree, 3)
	_check(actor.visible and actor.position.is_equal_approx(ground) and figure.at_ease and figure.fight_pose == null, "the scene lets go of the actor and its pose")
	_tell(map, npc, [lift])
	await _frames(tree, 3)
	box.advance()
	_end(map, box)
	await _frames(tree, 3)
	_check(escape.get_child_count() == 0 and not view.staging_show.motion.focus.is_finite() and figure.fight_pose == null, "skipping the lift releases the tablet, camera and hand")
	figure.pose = idle


func _check_confidence(tree: SceneTree, map: WorldMapController, motion: VoxelSceneMotion, run: WorldMapStaging.Run) -> void:
	var view := map.get_node("MapView") as WorldVoxelView
	var host := view.actors[run.id] as Node3D
	var man := host.get_child(0) as Person
	var show := motion.confidence
	if run.act == &"show_key":
		var body := map.runtime_body_for_character(run.id)
		var to := Vector2.INF
		for move: WorldMapStaging.Run in map.staging.takes():
			if move.id == run.id and move.walks and move.action.stay:
				to = body.global_position if move.path.is_empty() else move.path[-1]
		map.staging.advance(run.seconds * 0.47 - run.elapsed)
		await _frames(tree, 2)
		_check(is_instance_valid(show.key) and show.key.visible and man.shown_pose != null and is_zero_approx(man.shown_pose.hip.y), "on his feet he shows the key before joining the player")
		_check(body.global_position.is_equal_approx(to), "the guide's body ends precisely where his walk told him to stay")
		return
	_check(is_instance_valid(show.journal) and show.journal.visible and show.focus.is_finite() and man.shown_pose != null and man.shown_pose.hip.y < -0.2, "the boy reads seated on the throne")
	if run.act == &"close_journal":
		var aide := view.actors[run.other_id] as Node3D
		var at := aide.position
		map.staging.advance(run.seconds * 0.66 - run.elapsed)
		await _frames(tree, 2)
		_check(aide.visible and aide.position.distance_to(at) > 0.6 and show.focus.distance_to(aide.position) < 1.5, "after the book closes the camera follows the attendant out")
	else:
		map.staging.advance(run.seconds * 0.30 - run.elapsed)
		await _frames(tree, 2)
		_check(man.shown_pose != null and man.shown_pose.lean < -0.15, "a visitor from the well startles the boy")
