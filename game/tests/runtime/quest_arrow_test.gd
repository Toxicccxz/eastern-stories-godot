extends RefCounted

## 朱红箭头 (DECISIONS「箭头指走得通的路」; the 2026-12 review found that no suite looked at where each
## step's arrow leads):
## 1. In the state of every step of every quest — the main story along each of its branches, the faction
##    lines, the regions' own — the way from where the step before was done, by day and by night, and from
##    a few towns, is one the player can walk: no 放弃, no gate that turns them away, no command that does
##    nothing, no yard one cannot leave by the door the arrow names. The walk is made here zone by zone,
##    not asked of WorldRoute. Where a way may stop all the same is in OPENED_THERE, each with what opens it.
## 2. The arrow stands where the step is done: on the map of somebody or something that writes its mark
##    (DONE_ELSEWHERE: the few that are not, and why).
## 3. What the newcomer's 建议 points at can be walked to on the first day.
## 4. The arrow itself on the running map, at the places that review saw it lead astray.
const Decree := preload("res://tests/runtime/sword_decree_test.gd")
const Reach := preload("res://tests/core/story_reach_test.gd")
const F := preload("res://tests/support/story_fixtures.gd")

const NOON: StringName = &"noon"
const MIDNIGHT: StringName = &"midnight"
const TOWNS: Array[StringName] = [&"snow.square", &"choyin.entrance", &"city.wumen"]
## Rules that hold nobody back for long (luck on the moss, a weapon to put away, a road to be tried a few
## times), or stop nobody.
const PASSING: Array[ZoneExitRuleDefinition.Condition] = [
	ZoneExitRuleDefinition.Condition.WEAPON_IN_HAND, ZoneExitRuleDefinition.Condition.KAR_SLIP, ZoneExitRuleDefinition.Condition.NEVER,
	ZoneExitRuleDefinition.Condition.TAKES_BACK, ZoneExitRuleDefinition.Condition.HELD, ZoneExitRuleDefinition.Condition.TRIES,
]

## A gate, a clue's door or a room's command the way to a step may stop at → the quests it may on, since
## what opens it is done there: the step's text says so, or the one at the gate does.
const OPENED_THERE: Dictionary[String, Array] = {
	# 门房收了钱放人进一回；客房前的护院认的也是这一声。
	"city.shangshu.gate.porter": ["faction.celestial", "faction.maoshan", "faction.buxuan"],
	"city.shangshu.road2.trainer_east": ["faction.celestial"],
	# 骆云舟的名帖叩开相国府。
	"city.xiangguo_gate.shut": ["faction.buxuan"],
	# 三条路进皇城，都开得了养心殿（第九章）。
	"city.wumen.iron_gate": ["main.chapter9"],
	"imperial.yangxin_gate.shut": ["main.chapter9"],
	"imperial.yangxin_gate.window_shut": ["main.chapter9"],
	"imperial.front_hall.study": ["main.chapter9"],
	# 门军认程不平的信。
	"guanbei.palace.gate": ["main.chapter6"],
	# 子时前殿北门从里面闩着，玄冥子教人拨开。
	"niling.front.north_barred": ["faction.niling"],
	# 装车的时候才藏得进贡品车；绳子要押车的道士倒了才看得见。
	"goathill.mroad4.tarp": ["faction.niling"],
	# 对上诗的，骆云舟让开东边的路。
	"choyin.entrance.taolin": ["region.taolin_cottage", "region.taolin_ink"],
	"choyin.taolin.new_note": ["region.taolin_ink"],
	# 寻到了风息，才躺得下去。
	"lancheng.calm_west.lie_down": ["main.chapter10"],
	"lancheng.calm_north.lie_down": ["main.chapter10"],
	"lancheng.calm_east.lie_down": ["main.chapter10"],
	# 约在夜里：天黑了船才走。
	"choyin.wupeng_boat.mooring": ["region.lake_night"],
	"fanfang.dock.west_jetty": ["region.typhoon_night"],
}

## Steps none of whose ends is written on the map their arrow leads to → why it stands where it does.
const DONE_ELSEWHERE: Dictionary[String, String] = {
	"main.chapter3/way": "written on the road in; the arrow is up for the moment one lands there",
	"main.chapter3/hall": "the door one goes in by; behind it the step is done",
	"main.chapter3/dungeon": "the stairs one goes down by; at their foot the step is done",
	"main.chapter3/choice": "back to the dungeon or on through the black door: the altar between the two",
	"main.chapter6/sneak": "郭承 comes along and says it at the sheds",
	"main.chapter9/way": "three ways into the palace: its gate",
	"faction.fonxan/bamboo": "done by the book in hand; the marks are for one who has given it away",
}

var _count: int = 0
var _failures: Array[String] = []
var _session: WorldSessionController
var _catalog: ContentCatalog
var _held: Dictionary[StringName, bool] = {}
var _worn: Dictionary[StringName, bool] = {}
var _temps: Dictionary[String, int] = {}
## In the state looked at now (_changed() forgets them): who stands in each room of a map, by
## "<map>/<phase>"; what a walk on one map met, by "<from>/<to>/<phase>".
var _standing: Dictionary[String, Dictionary] = {}
var _walked: Dictionary[String, Array] = {}
## Of the data, once: the zones beside each, what may stand between two of them, a map's spawns.
var _beside: Dictionary[StringName, Array] = {}
var _between: Dictionary[String, Array] = {}
var _spawns_on: Dictionary[StringName, Array] = {}
var _ways_looked_at: int = 0


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_catalog = GameContent.catalog()
	_test_done_where_it_points()
	_session = await Decree.new()._session(tree)
	_state().progression.combat_experience = 200000 # TEST-ONLY: past every experience gate
	_read_the_ground()
	_test_the_main_story()
	_test_the_faction_lines()
	_test_the_regions()
	_check(_ways_looked_at > 2000, "ways looked at: %d" % _ways_looked_at)
	_test_the_first_days_advice()
	_test_the_way_one_came_in()
	await _test_on_the_map(tree)
	await _test_the_ground(tree)
	_session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


func _state() -> CharacterState:
	return _session.player_runtime().state


func _read_the_ground() -> void:
	for map: MapDefinition in _catalog.maps():
		var zones: Array[ZoneDefinition] = _catalog.zones_for_map(map.map_id)
		for zone: ZoneDefinition in zones:
			_beside[zone.zone_id] = zones.map(func(other: ZoneDefinition) -> StringName: return other.zone_id).filter(
				func(other: StringName) -> bool: return other != zone.zone_id and _catalog.zones_adjacent(zone.zone_id, other))
		_spawns_on[map.map_id] = _catalog.spawns_for_map(map.map_id)
	# Two pieces of ground that a passage of the map's own joins (_test_the_ground()).
	for portal: PortalDefinition in _own_passages():
		_beside[portal.source_zone_id].erase(portal.destination_zone_id)
		_beside[portal.destination_zone_id].erase(portal.source_zone_id)
	for rule: ZoneExitRuleDefinition in _catalog.exit_rules():
		if not PASSING.has(rule.condition):
			_between.get_or_add("%s>%s" % [rule.from_zone_id, rule.to_zone_id], []).append(rule)
	for door: DoorDefinition in _catalog.doors():
		if not door.found_by.is_empty():
			var sides: Array[StringName] = door.zone_ids()
			_between.get_or_add("%s>%s" % [sides[0], sides[1]], []).append(door)
			_between.get_or_add("%s>%s" % [sides[1], sides[0]], []).append(door)


## The passages from one place of a map to another of the same map, but for a maze's (rooms of one name).
func _own_passages() -> Array[PortalDefinition]:
	return _catalog.portals().filter(func(portal: PortalDefinition) -> bool:
		var here: ZoneDefinition = _catalog.zone(portal.source_zone_id)
		var there: ZoneDefinition = _catalog.zone(portal.destination_zone_id)
		return here.map_id == there.map_id and here.display_name != there.display_name)


## No ground joins two places of a map that a passage of its own does, on the painted maps: the way
## between them is that passage.
func _test_the_ground(tree: SceneTree) -> void:
	var looked: Dictionary[StringName, bool] = {}
	for portal: PortalDefinition in _own_passages():
		var map: WorldMapController = MapPlaces.enter(_session, portal.destination_zone_id, portal.destination_spawn_point_id)
		_check(map != null, "%s: on the other side of it" % portal.portal_id)
		if map == null:
			continue
		if not looked.has(map.map_id()):
			looked[map.map_id()] = true
			await tree.physics_frame
			await tree.physics_frame
		var there: Vector2 = MapPlaces.zone_spot(map, portal.destination_zone_id)
		_check(MapRoute.path(map, MapPlaces.zone_spot(map, portal.source_zone_id), there).is_empty(), "%s: one walks from %s to %s without it" % [portal.portal_id, portal.source_zone_id, portal.destination_zone_id])
	_check(looked.size() >= 5, "maps with passages of their own: %s" % [looked.keys()])


## The player is another than a moment ago: what was seen of them is seen anew.
func _changed() -> void:
	_standing.clear()
	_walked.clear()


## 2. Where a step is done, by the data's writers (story_reach_test's reading of them).
func _test_done_where_it_points() -> void:
	var reach: RefCounted = Reach.new()
	reach.scan(Reach.DATA_ROOT)
	var seen: Dictionary[String, bool] = {}
	for quest: StoryQuestDefinition in _catalog.story_quests():
		for step: StoryQuestDefinition.Step in quest.steps:
			if step.target == null:
				continue
			var there: Array[StringName] = [step.target.map_id]
			if step.target_after != null:
				there.append(step.target_after.map_id)
			var done_on: Dictionary[StringName, bool] = {}
			for condition: JournalEntryDefinition in ([step.condition] if step.options.is_empty() else step.options.map(func(option: StoryQuestDefinition.Option) -> JournalEntryDefinition: return option.condition)):
				_maps_of(condition, reach, done_on)
			var name: String = "%s/%s" % [quest.quest_id, step.step_id]
			var here: bool = done_on.is_empty() or there.any(func(map_id: StringName) -> bool: return done_on.has(map_id))
			if DONE_ELSEWHERE.has(name):
				seen[name] = true
				_check(not here, "%s is done where its arrow stands: strike it off DONE_ELSEWHERE" % name)
			else:
				_check(here, "%s: the arrow leads to %s, and the step is done on %s" % [name, there, done_on.keys()])
	_check(seen.size() == DONE_ELSEWHERE.size(), "every step of DONE_ELSEWHERE is one: %s" % [DONE_ELSEWHERE.keys().filter(func(name: String) -> bool: return not seen.has(name))])


## The maps `condition` can be met on, as far as the data says.
func _maps_of(condition: JournalEntryDefinition, reach: RefCounted, into: Dictionary[StringName, bool]) -> void:
	match condition.when:
		JournalEntryDefinition.When.ANY, JournalEntryDefinition.When.ALL:
			for part: JournalEntryDefinition in condition.parts:
				_maps_of(part, reach, into)
		JournalEntryDefinition.When.ZONE:
			into[_catalog.zone(StringName(condition.key)).map_id] = true
		JournalEntryDefinition.When.HEARD:
			_maps_of_npc(StringName(condition.key), into)
		JournalEntryDefinition.When.MARK:
			for source: Reach.Source in reach._writers.get(condition.key, []):
				if not source.zone.is_empty() and _catalog.zone(source.zone) != null:
					into[_catalog.zone(source.zone).map_id] = true
				elif not source.npc.is_empty():
					_maps_of_npc(source.npc, into)


func _maps_of_npc(npc_id: StringName, into: Dictionary[StringName, bool]) -> void:
	for spawn: NpcSpawnDefinition in _catalog.spawns():
		if spawn.npc_definition_id == npc_id:
			into[spawn.map_id] = true


func _test_the_main_story() -> void:
	_quest("first day", func() -> void: pass, &"main.prologue", [], &"snow.inn.main_floor")
	_quest("", func() -> void: F.prologue_done(_session), &"main.chapter1", [], &"canyon.canyon1")
	_quest("", func() -> void: F.chapter1_done(_session), &"main.chapter2", [], &"oldpine.caves.mouth")
	_quest("in the cart", func() -> void: F.chapter2_done(_session), &"main.chapter3", ["sneak"], &"waterfog.forehall")
	_quest("the taoists down", func() -> void: F.chapter2_done(_session), &"main.chapter3", ["force", "chase"], &"waterfog.forehall")
	_quest("the yard", func() -> void: F.chapter3_yard_done(_session), &"main.chapter3")
	_quest("the dungeon", func() -> void: F.chapter3_dungeon_done(_session), &"main.chapter3", ["chase"])
	_quest("rescued", func() -> void: F.chapter3_rescued(_session), &"main.chapter4", [], &"goathill.temple1")
	_quest("chased", func() -> void: F.chapter3_chased(_session), &"main.chapter4", ["nan", "take"], &"niling.cliff_path")
	_quest("the robe kept", func() -> void: F.chapter4_kept(_session), &"main.chapter5", [], &"latemoon.room.eastroom")
	_quest("the robe taken", func() -> void: F.chapter4_taken(_session), &"main.chapter5", ["release"], &"latemoon.latemoon1")
	_quest("escorted", func() -> void: F.chapter5_escorted(_session), &"main.chapter6", ["raid"], &"choyin.yamen")
	_quest("released", func() -> void: F.chapter5_released(_session), &"main.chapter6", ["sneak"], &"choyin.yamen")
	_quest("踏平", func() -> void: F.chapter6_planned(_session, true), &"main.chapter6", ["raid"])
	_quest("潜入", func() -> void: F.chapter6_planned(_session, false, true), &"main.chapter6", ["sneak"])
	_quest("踏平", func() -> void: F.chapter6_done(_session, true), &"main.chapter7", ["rome"], &"guanbei.market")
	_quest("潜入", func() -> void: F.chapter6_done(_session, false, true), &"main.chapter7", ["ronin"], &"guanbei.market")
	_quest("大秦人", func() -> void: F.chapter7_sided(_session, true), &"main.chapter7", ["rome"])
	_quest("浪人", func() -> void: F.chapter7_sided(_session, false), &"main.chapter7", ["ronin"])
	_quest("大秦人", func() -> void: F.chapter7_done(_session, true), &"main.chapter8", ["pull"], &"fanfang.shield_yard")
	_quest("浪人", func() -> void: F.chapter7_done(_session, false), &"main.chapter8", ["keep"], &"fanfang.fire_hall")
	_quest("the sword kept", func() -> void: F.chapter8_done(_session, false), &"main.chapter9", ["exam", "expose"], &"village.seal_altar")
	_quest("the sword drawn", func() -> void: F.chapter8_done(_session, true), &"main.chapter9", ["memorial", "deal"], &"village.lakeside")
	for way: String in ["exam", "memorial", "sneak"]:
		_quest(way, func() -> void: F.chapter9_entered(_session, way), &"main.chapter9", [way, "uncle"])
	_quest("compared", func() -> void: F.chapter9_compared(_session), &"main.chapter9", ["uncle"])
	for side: String in ["expose", "deal", "uncle"]:
		_quest(side, func() -> void: F.chapter9_done(_session, side), &"main.chapter10", [], &"waterfog.guildhall" if side == "uncle" else &"city.wumen")
	_quest("arrived", func() -> void: F.chapter10_arrived(_session), &"main.chapter10")
	_quest("asked", func() -> void: F.chapter10_asked(_session), &"main.chapter10")
	_quest("", func() -> void: F.chapter10_done(_session), &"main.finale", [], &"lancheng.whirl")
	_quest("dived", func() -> void: F.finale_dived(_session), &"main.finale")
	_quest("fought", func() -> void: F.finale_fought(_session), &"main.finale")
	_quest("ended", func() -> void: F.finale_ended(_session, "slay"), &"main.finale")


func _test_the_faction_lines() -> void:
	var lines: Dictionary[StringName, Array] = {
		&"faction.fonxan": [F.fonxan_joined, ["father", "orthodox"], ["daughter", "north"]],
		&"faction.celestial": [F.celestial_joined, ["pan", "side_pan"], ["chen", "side_yan"]],
		&"faction.dongfang": [F.dongfang_joined, ["truth"], ["cover", "spare", "side_zhu"]],
		&"faction.niling": [func(session: WorldSessionController) -> void: F.niling_entered(session, "night"), ["remnant"], ["remnant", "pardon"]],
		&"faction.zhenyuan": [F.zhenyuan_joined, ["hand"], ["free", "dig"]],
		&"faction.latemoon": [F.latemoon_joined, ["kept"], ["carried", "grove"]],
		&"faction.huazi": [F.huazi_joined, ["huazi"], ["out", "manager"]],
		&"faction.court": [F.court_joined, ["purge"], ["expose"]],
		&"faction.maoshan": [F.maoshan_joined, ["burn"], ["keep"]],
		&"faction.buxuan": [F.buxuan_joined, ["testify"], ["home"]],
		&"faction.sanyen": [F.sanyen_helper, ["heal"], ["rule", "guard"]],
		&"faction.juechen": [F.juechen_guest, ["guard"], ["leave"]],
		&"faction.assembly": [func(_nobody: WorldSessionController) -> void: pass, [], []],
	}
	for quest: StoryQuestDefinition in _catalog.story_quests():
		if quest.line == StoryQuestDefinition.LINE_FACTION:
			_check(lines.has(quest.quest_id), "%s: its fixture is known here" % quest.quest_id)
	for quest_id: StringName in lines:
		var joined: Callable = lines[quest_id][0]
		for picks: Array in lines[quest_id].slice(1):
			_quest(",".join(picks), func() -> void:
				F.finale_done(_session)
				joined.call(_session), quest_id, picks)


func _test_the_regions() -> void:
	for quest: StoryQuestDefinition in _catalog.story_quests():
		if quest.line != StoryQuestDefinition.LINE_REGION:
			continue
		for last: bool in [false, true]:
			var picks: Array = []
			for step: StoryQuestDefinition.Step in quest.steps:
				if step.is_branch():
					picks.append(String(step.options[-1 if last else 0].option_id))
			_quest(",".join(picks), func() -> void: F.finale_done(_session), quest.quest_id, picks)


## `quest_id` from the state `setup` leaves to its end, one step after another, `picks` the options taken.
## The way to each step is walked from `from` (none: where the last step done was), then from there on.
func _quest(label: String, setup: Callable, quest_id: StringName, picks: Array = [], from: StringName = &"") -> void:
	var state: CharacterState = _state()
	for ledger: Dictionary in [state.quests, state.marks, state.milestones, state.seen_npcs, _held, _worn, _temps]:
		ledger.clear()
	_changed()
	var wrote: Dictionary = F.record(setup)
	for item_id: StringName in wrote["given"]:
		if not wrote["taken"].has(item_id):
			_held[item_id] = true
	var quest: StoryQuestDefinition = _catalog.story_quest(quest_id)
	if not StoryQuestLog.is_started(state, quest):
		F._write(state, StoryQuestLog.key_started(quest))
		_meet(quest.starts)
	var last: StringName = from
	for _step: int in quest.steps.size():
		var step: StoryQuestDefinition.Step = StoryQuestLog.current_step(state, quest)
		if step == null:
			break
		if last.is_empty():
			for each: StoryQuestDefinition.Step in quest.steps:
				if each == step:
					break
				if each.target != null and StoryQuestLog.step_done(state, quest, each):
					last = each.target_for(state.marks).zone_id
		# The step before its own turn (the person told of, then the place one is sent on to).
		for turn: int in 2:
			var target: StoryQuestDefinition.Target = step.target_for(state.marks)
			if target == null:
				break
			_look("%s/%s [%s]" % [quest_id, step.step_id, label], quest_id, target, last)
			last = target.zone_id
			if step.target_after == null or target == step.target_after:
				break
			state.marks[step.target_after_mark] = 1
			_changed()
		_finish(quest, step, picks)


## The ways to `target`: from `last` by day and by night, from the towns by day.
func _look(name: String, quest_id: StringName, target: StoryQuestDefinition.Target, last: StringName) -> void:
	if not last.is_empty():
		for phase: StringName in [NOON, MIDNIGHT]:
			_walk_to(name, quest_id, target, last, phase)
	for town: StringName in TOWNS:
		_walk_to(name, quest_id, target, town, NOON)


func _walk_to(name: String, quest_id: StringName, target: StoryQuestDefinition.Target, from: StringName, phase: StringName) -> void:
	_ways_looked_at += 1
	var stops: Array[String] = _stops(from, target, phase)
	var bad: Array[String] = stops.filter(func(stop: String) -> bool: return not OPENED_THERE.get(stop, []).has(String(quest_id)))
	_check(bad.is_empty(), "%s: from %s at %s the arrow leads to what stops one: %s" % [name, from, phase, bad])


## What the arrow's way from `from` to `target` stops at, walked with the player as they are.
func _stops(from: StringName, target: StoryQuestDefinition.Target, phase: StringName) -> Array[String]:
	var stops: Array[String] = []
	var at: StringName = from
	for hop: WorldRoute.Step in WorldRoute.guided(_catalog, _catalog.zone(from).map_id, target.map_id, {}, from, target.zone_id, _walker(phase)):
		stops.append_array(_on_foot(at, hop.zone_id(), phase))
		if hop.portal != null:
			if hop.portal.gives_up:
				stops.append("放弃 (%s)" % hop.portal.portal_id)
			at = hop.portal.destination_zone_id
			stops.append_array(_shut(hop.portal.source_zone_id, at, phase))
			continue
		at = _carried(hop.service, phase)
		if at.is_empty() or _catalog.zone(at).map_id != hop.to_map:
			stops.append(String(hop.service.service_id))
			for there: StringName in WorldWays.destinations(_catalog, hop.service):
				if _catalog.zone(there).map_id == hop.to_map:
					at = there
	if _catalog.zone(at).map_id != target.map_id:
		return stops + ["no way: it ends in %s" % at] as Array[String]
	stops.append_array(_on_foot(at, target.zone_id, phase))
	return stops


## What stands in the way from one zone to another on the same map, by the way with the least of it.
func _on_foot(from: StringName, to: StringName, phase: StringName) -> Array[String]:
	var walk: String = "%s/%s/%s" % [from, to, phase]
	if not _walked.has(walk):
		_walked[walk] = _walk(from, to, phase)
	return _walked[walk]


func _walk(from: StringName, to: StringName, phase: StringName) -> Array[String]:
	var met: Dictionary[StringName, Array] = {from: [] as Array[String]}
	var open: Array[StringName] = [from]
	while not open.is_empty():
		var here: StringName = open.pop_front()
		if here == to:
			return met[here]
		for next: StringName in _beside[here]:
			var shut: Array[String] = _shut(here, next, phase)
			if met.has(next) and met[next].size() <= met[here].size() + shut.size():
				continue
			met[next] = met[here] + shut
			if shut.is_empty():
				open.push_front(next)
			else:
				open.push_back(next)
	return ["no ground from %s to %s" % [from, to]] as Array[String]


## The rule that turns the player back between two zones, the door they have found no clue to.
func _shut(from: StringName, to: StringName, phase: StringName) -> Array[String]:
	var stops: Array[String] = []
	for each: RefCounted in _between.get("%s>%s" % [from, to], []):
		var rule := each as ZoneExitRuleDefinition
		if rule == null:
			var door := each as DoorDefinition
			if not _state().marks.has(door.found_by):
				stops.append(String(door.door_id))
		elif rule.refuses(_leaver(), _guarded(rule, phase)):
			stops.append(String(rule.rule_id))
	return stops


func _leaver() -> ZoneExitRuleDefinition.Leaver:
	var leaver: ZoneExitRuleDefinition.Leaver = ZoneExitRuleDefinition.Leaver.of(_state())
	leaver.temps = _temps
	return leaver


func _guarded(rule: ZoneExitRuleDefinition, phase: StringName) -> bool:
	var guards: Array = [rule.present_npc_id] if rule.present_npc_ids.is_empty() else rule.present_npc_ids
	return guards.any(func(npc_id: StringName) -> bool: return _people(rule.from_zone_id, phase).has(npc_id))


## Where a room's command would put the player; "" when it would not move them.
func _carried(service: ServiceDefinition, phase: StringName) -> StringName:
	var act: ScriptedAct = service.act.act_for(_state().gender, _state().affiliation.class_id, _facts(service.zone_id, phase))
	return &"" if act == null else act.moves_to()


## The one who asks the way, as the running map makes them (WorldMapActs.walker()), on the data's stage.
func _walker(phase: StringName) -> WorldRoute.Walker:
	var walker := WorldRoute.Walker.new()
	walker.leaver = _leaver()
	walker.class_id = _state().affiliation.class_id
	walker.been = _state().visited_maps
	walker.facts = _facts(&"", phase)
	walker.look_into = func(zone_id: StringName, facts: ScriptedAct.Facts) -> void: facts.present_npcs = _people(zone_id, phase)
	walker.guarded = _guarded.bind(phase)
	return walker


func _facts(zone_id: StringName, phase: StringName) -> ScriptedAct.Facts:
	var facts := ScriptedAct.Facts.new()
	facts.marks.assign(_state().marks)
	facts.temps = _temps
	facts.phase_id = phase
	facts.numbers = {"force": 9999, "max_force": 9999, "force_factor": 999}
	facts.carried.assign(_held.keys().map(func(item_id: StringName) -> String: return String(item_id)))
	facts.holds = func(condition: JournalEntryDefinition) -> bool: return _holds(condition, phase, zone_id)
	if not zone_id.is_empty():
		facts.present_npcs = _people(zone_id, phase)
	return facts


func _holds(condition: JournalEntryDefinition, phase: StringName, zone_id: StringName = &"") -> bool:
	return JournalLog.holds(condition, _state(), _temps, _held, zone_id, _worn, phase)


## Who the data puts in `zone_id` now.
func _people(zone_id: StringName, phase: StringName) -> Array[StringName]:
	var map_id: StringName = _catalog.zone(zone_id).map_id
	var key: String = "%s/%s" % [map_id, phase]
	if not _standing.has(key):
		var rooms: Dictionary[StringName, Array] = {}
		for spawn: NpcSpawnDefinition in _spawns_on[map_id]:
			if spawn.summoned or (not spawn.cleared_mark.is_empty() and _state().marks.has(spawn.cleared_mark) and not spawn.remade_by_reset()):
				continue
			if (spawn.present != null and not _holds(spawn.present, phase)) or (spawn.until != null and _holds(spawn.until, phase)):
				continue
			rooms.get_or_add(spawn.zone_id, [] as Array[StringName]).append(spawn.npc_definition_id)
		_standing[key] = rooms
	return _standing[key].get(zone_id, [] as Array[StringName])


## `step` done, and what one went through on the way there with it: a gate it opens stays open.
func _finish(quest: StoryQuestDefinition, step: StoryQuestDefinition.Step, picks: Array) -> void:
	var state: CharacterState = _state()
	var option: StoryQuestDefinition.Option = null
	if step.is_branch():
		option = step.options[0]
		for each: StoryQuestDefinition.Option in step.options:
			if picks.has(String(each.option_id)):
				option = each
	_meet(step.condition if option == null else option.condition)
	F._write(state, StoryQuestLog.key_step(quest, step, option))
	for mark: String in (step.reward if option == null else option.reward).marks:
		state.marks[mark] = 1
	_changed()


## `condition` made to hold.
func _meet(condition: JournalEntryDefinition) -> void:
	if condition == null:
		return
	match condition.when:
		JournalEntryDefinition.When.MARK:
			_state().marks[condition.key] = 1
		JournalEntryDefinition.When.QUEST:
			F._write(_state(), condition.key)
		JournalEntryDefinition.When.ITEM:
			_held[StringName(condition.key)] = true
		JournalEntryDefinition.When.WEARING:
			_held[StringName(condition.key)] = true
			_worn[StringName(condition.key)] = true
		JournalEntryDefinition.When.ANY:
			_meet(condition.parts[0])
		JournalEntryDefinition.When.ALL:
			for part: JournalEntryDefinition in condition.parts:
				_meet(part)


## 3. What the 建议 of the first days can point at (任务页「指路」).
func _test_the_first_days_advice() -> void:
	var state: CharacterState = _state()
	for ledger: Dictionary in [state.quests, state.marks, state.milestones, _held, _worn, _temps]:
		ledger.clear()
	_changed()
	var pointed: int = 0
	for chain: JournalChainDefinition in _catalog.journal_chains():
		for advice: JournalChainDefinition.Advice in chain.advice:
			if advice.target != null:
				pointed += 1
				var stops: Array[String] = _stops(&"snow.inn.main_floor", advice.target, NOON)
				_check(stops.is_empty(), "「%s」: from the inn the arrow leads to what stops one: %s" % [advice.text, stops])
				_the_same_way(&"snow.inn.main_floor", advice.target)
	_check(pointed > 0, "the 建议 has places to point at")
	# So does every quest's step from each town, for whoever has walked nowhere else.
	for quest: StoryQuestDefinition in _catalog.story_quests():
		for step: StoryQuestDefinition.Step in quest.steps:
			if step.target != null:
				for town: StringName in TOWNS:
					_the_same_way(town, step.target)


## 指路 to `target`, for one who has been on no map but the one they stand on, has a way where the quest's own
## arrow has one, and the same: no cliff to climb because the road is a new one.
func _the_same_way(from: StringName, target: StoryQuestDefinition.Target) -> void:
	var state: CharacterState = _state()
	var here: StringName = _catalog.zone(from).map_id
	var been: Dictionary[String, int] = state.visited_maps.duplicate()
	state.visited_maps.clear()
	state.visited_maps[String(here)] = 1
	var goal := MapAtlas.Goal.new()
	goal.map_id = target.map_id
	goal.zone_id = target.zone_id
	var ways: Array[Array] = []
	for asked: bool in [false, true]:
		goal.waypoint = asked
		ways.append(MapAtlas.way_to(_catalog, state, goal, here, from, _walker(NOON)).map(
			func(hop: WorldRoute.Step) -> StringName: return hop.portal.portal_id if hop.portal != null else hop.service.service_id))
	_check(ways[0] == ways[1], "指路 from %s to %s goes by %s, the quest's arrow by %s" % [from, target.zone_id, ways[1], ways[0]])
	state.visited_maps.assign(been)


## A way one had to find is a road to them from then on: whoever got into the palace by the well is led
## back to the 祭坛, not to the 午门 that never opened to them; whoever has never been that way is not.
func _test_the_way_one_came_in() -> void:
	var state: CharacterState = _state()
	F.chapter9_entered(_session, "sneak")
	for mark: String in ["看过床底的石板", "从冷宫井上来", "钟嬷嬷说了窗闩"]:
		state.marks[mark] = 1
	_changed()
	var hall: StoryQuestDefinition.Target = _catalog.story_quest(&"main.chapter9").steps[1].target
	var first: Callable = func() -> StringName:
		var way: Array[WorldRoute.Step] = WorldRoute.guided(_catalog, &"city.main", hall.map_id, {}, &"city.wumen", hall.zone_id, _walker(NOON))
		return &"" if way.is_empty() or way[0].portal == null else way[0].portal.portal_id
	_check(first.call() == &"city.wumen.north", "one who has not been down there is shown the palace gate: %s" % first.call())
	var been: Dictionary = state.visited_maps.duplicate()
	for zone_id: StringName in [&"city.midao1", &"imperial.well_bottom"]:
		state.visited_maps[String(_catalog.zone(zone_id).map_id)] = 1
	_check(first.call() == &"city.jitan.down" and _stops(&"city.wumen", hall, NOON).is_empty(), "one who came in by it is led back to it, all the way open: %s" % first.call())
	state.visited_maps.assign(been)


## 4. The arrow over the ground.
func _test_on_the_map(tree: SceneTree) -> void:
	# 决战夜: the boat one is to take, not the water beyond it.
	await _arrow_at(tree, "决战夜", func() -> void:
		F.chapter10_done(_session)
		for key: String in ["main.finale#started", "main.finale/lake", "main.finale/gather"]:
			F._write(_state(), key)
		_state().marks["下了决战"] = 1, &"main.finale", &"village.lakeside", &"village.lakeside.boat_return", &"village.lakeside.paddle")
	# 第三章, the escort beaten: the rope they left hanging, not the oil-cloth nobody hauls up any more.
	await _arrow_at(tree, "the escort down", func() -> void:
		F.chapter3_entry_done(_session)
		# TEST-ONLY: leave_for_good stands for beaten.
		for map: WorldMapController in _session.world_maps():
			for npc: NpcRuntimeState in map.npc_runtimes():
				if npc.definition().definition_id == &"native.npc.tribute_taoist":
					map.npcs.leave_for_good(npc)
		_state().marks["押车道士倒了"] = 1, &"main.chapter3", &"goathill.mroad4", &"goathill.mroad4.rope_return", &"goathill.mroad4.rope")
	# 灵心观: the 书房 is behind the 大殿, and only its west door leads round to it.
	await _arrow_at(tree, "灵心观", func() -> void:
		F.finale_done(_session)
		F.maoshan_joined(_session), &"faction.maoshan", &"temple.square", _some_point(&"temple.square"), &"temple.square.north")
	# 番坊 lies beyond 忘情谷, on 玉螺湖村's map with no ground between: the passage in, not the valley's sky.
	await _arrow_at(tree, "忘情谷", func() -> void: F.chapter6_done(_session, true), &"main.chapter7", &"village.road6", _some_point(&"village.road6"), &"village.road6.west")
	# 寻风地带, been to 岚城 before: the 石林 the wind is looked for in, not the hollow it is found at.
	await _arrow_at(tree, "寻风地带", func() -> void: F.chapter10_arrived(_session), &"main.chapter10", &"lancheng.huanying", _some_point(&"lancheng.huanying"), &"", &"lancheng.stone_field")


## A point of the running world the player can be put on in `zone_id`: where some passage into it lands.
func _some_point(zone_id: StringName) -> StringName:
	for portal: PortalDefinition in _catalog.portals():
		if portal.destination_zone_id == zone_id:
			return portal.destination_spawn_point_id
	return &""


## The red arrow with the player on `point_id` of `zone_id` and `quest_id` on its step after `setup`: over
## the way `way`, or over the ground of `over_zone`.
func _arrow_at(tree: SceneTree, label: String, setup: Callable, quest_id: StringName, zone_id: StringName, point_id: StringName, way: StringName, over_zone: StringName = &"") -> void:
	var state: CharacterState = _state()
	for ledger: Dictionary in [state.quests, state.marks, state.milestones]:
		ledger.clear()
	setup.call()
	var quest: StoryQuestDefinition = _catalog.story_quest(quest_id)
	if not StoryQuestLog.is_started(state, quest):
		F._write(state, StoryQuestLog.key_started(quest))
	_check(StoryQuestLog.tracked(state, _catalog.story_quests()) == quest, "%s: %s is the one followed" % [label, quest_id])
	# Whoever set on the player at the place before holds the world: that fight ends where it stands.
	if _session.combat_encounter_coordinator().has_active_encounter():
		_session.combat_encounter_coordinator().stop_where_it_stands()
	var map: WorldMapController = MapPlaces.enter(_session, zone_id, point_id)
	_check(map != null, "%s: on %s: %s" % [label, zone_id, OldPineMapHandoffResult.Outcome.find_key(_session.last_map_handoff_result()._outcome)])
	if map == null:
		return
	var view := map.get_node("MapView") as WorldVoxelView
	for _frame: int in 600:
		if view._built:
			break
		await tree.process_frame
	for _frame: int in 4:
		await tree.physics_frame
	await tree.process_frame
	view._quest_key = ""
	view._sync_quest_marker()
	var arrow: Node3D = view.quest_marker
	_check(arrow != null, "%s: the arrow is up" % label)
	if arrow != null:
		_check(arrow.get_meta("way", &"") == way and arrow.get_meta("target_zone", &"") == over_zone, "%s: the arrow stands over %s: over %s%s" % [label, way if over_zone.is_empty() else over_zone, arrow.get_meta("way", &""), arrow.get_meta("target_zone", &"")])


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append(label)
