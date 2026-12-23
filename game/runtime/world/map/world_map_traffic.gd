class_name WorldMapTraffic
extends RefCounted

## Temporary 2D anchors, not character bodies. They cannot block a route, fight,
## count as witnesses or reach a save. A flight ends at the next street corner.
class Foot:
	var body: Node2D
	var walker: StreetSchedule.Walker
	var greeted: bool
	var running: bool
	var start_zone: WorldPhysicalZoneArea2D
	var travelled: float
	var stride: float
	var turned: float
	var pass_side: float


var book: StreetSchedule
var feet: Dictionary[StringName, Foot] = {}
var _map: WorldMapController
var _seed: int
var _gone: Dictionary[StringName, bool] = {}
var _heard_calls: Dictionary[StringName, bool] = {}
var _heard: Dictionary[int, bool] = {}
var _answer: StreetSchedule.Exchange
var _delay: float
var _cooldown: float
var _last_time: float = -1.0
var _phase: StringName
var _combat: bool
var _challenged: bool
var artist: NpcRuntimeState
var elapsed: float
var duration: float


func _init(map: WorldMapController) -> void:
	_map = map


func arrive() -> void:
	var paths: Node = _map.get_node_or_null("Walks")
	# A standalone map coordinator has no world clock or encounters.
	if paths == null or _map.session == null:
		return
	if book == null:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s/passersby.json" % _map.region_id()))
		var points: Dictionary[String, PackedVector2Array] = {}
		for key: StringName in paths.get_meta_list():
			points[String(key)] = paths.get_meta(key)
		book = StreetSchedule.read(data, points, _map.map_id())
	var source: WorldInteractionRandomSource = _map.world_interaction_random_source()
	var stream: RandomStreamSnapshot = source.capture_random_state() if source != null and source.has_method(&"capture_random_state") else null
	_seed = stream.seed if stream != null else 0
	advance(0.0)


func leave() -> void:
	artist = null
	for id: StringName in feet.keys():
		_drop(id)
	_answer = null
	_cooldown = 0.0
	_last_time = -1.0
	_combat = false


func _drop(id: StringName) -> void:
	feet[id].body.queue_free()
	feet.erase(id)


func reset_hour() -> void:
	_last_time = -1.0
	_challenged = false
	_heard_calls.clear()
	_heard.clear()
	_answer = null
	_gone.clear()


func body_for(id: StringName) -> Node2D:
	return feet[id].body if feet.has(id) else null


func _near(foot: Foot) -> bool:
	return not foot.running and foot.body.global_position.distance_to(_map.player_body.global_position) <= WorldMapSelection.NEARBY_REACH


func nearby(found: Array[WorldNearbyThing]) -> void:
	for foot: Foot in feet.values():
		if _near(foot):
			found.append(WorldNearbyThing.new(WorldNearbyThing.Kind.PASSER, foot.walker.id, foot.walker.role.title, foot.body.global_position.distance_to(_map.player_body.global_position)))


func address(id: StringName, threaten: bool = false) -> void:
	var foot: Foot = feet.get(id)
	if foot == null or not _near(foot) or not _map.can_act(false) or _map.scene_running():
		return
	if not threaten:
		_speak(foot)
		return
	_run(foot)
	if _map.hud() != null:
		_map.hud().speech_bubbles.show_over(id, tr(book.cries[absi(hash(id)) % book.cries.size()]), false, true)
	for npc: NpcRuntimeState in _map.npc_runtimes():
		if npc.definition_id == book.guard and _present(npc, 280.0):
			_say(npc, book.warning)
			break


func _speak(foot: Foot) -> void:
	foot.greeted = true
	_cooldown = 2.8
	if _map.hud() != null:
		_map.hud().speech_bubbles.show_over(foot.walker.id, tr(foot.walker.line), foot.walker.role.emote)


func _run(foot: Foot) -> void:
	foot.running = true
	foot.start_zone = _map._zone_at(foot.body.global_position)
	foot.travelled = foot.walker.distance


func _present(npc: NpcRuntimeState, reach: float) -> bool:
	if npc == null or not npc.exists_in_map or npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE or not _map.player_sees(npc):
		return false
	var body: WorldCharacterBody2D = _map.runtime_body_for_character(npc.character_id)
	return body != null and body.global_position.distance_to(_map.player_body.global_position) <= reach


func _say(npc: NpcRuntimeState, text: String) -> void:
	if _map.hud() != null:
		_map.hud().speech_bubbles.show_over(npc.character_id, tr(text))


func _converse(delta: float) -> void:
	# A distant cry belongs to a street, even if the nearest walker is
	# still around the corner. Hear it once per phase, also on arrival by coach.
	for cry: StreetSchedule.Call in book.calls:
		if _heard_calls.has(cry.zone) or not cry.phases.has(_phase):
			continue
		if _map.player_runtime().world_location().zone_id == cry.zone and _map.hud() != null:
			_heard_calls[cry.zone] = true
			_map.hud().append_log_lines([tr(cry.line)])
			_cooldown = 2.8
			return
	_cooldown -= delta
	if _answer != null:
		_delay -= delta
		if _delay <= 0.0:
			var second: NpcRuntimeState = _map.npcs.npc_at_point(_answer.second)
			if _present(second, 320.0):
				_say(second, _answer.answer)
			_answer = null
		return
	if _cooldown > 0.0:
		return
	if not _challenged and _phase in [&"night", &"midnight"] and not book.challenge.is_empty():
		for npc: NpcRuntimeState in _map.npc_runtimes():
			if npc.definition_id == book.guard and _present(npc, 124.0):
				_say(npc, book.challenge)
				_challenged = true
				_cooldown = 3.0
				return
	for i: int in book.exchanges.size():
		var pair: StreetSchedule.Exchange = book.exchanges[i]
		if _heard.has(i) or not pair.phases.has(_phase):
			continue
		var first: NpcRuntimeState = _map.npcs.npc_at_point(pair.first)
		if _present(first, 205.0) and _present(_map.npcs.npc_at_point(pair.second), 260.0):
			_say(first, pair.ask)
			_heard[i] = true
			_answer = pair
			_delay = 1.8
			_cooldown = 5.0
			return
	for foot: Foot in feet.values():
		if not foot.greeted and _near(foot):
			_speak(foot)
			return


func advance(delta: float) -> void:
	if book == null or _map.session.active_map() != _map:
		return
	if _map.scene_running() or _map.session.scene_held():
		leave()
		return
	var battle: bool = _map.session.combat_encounter_coordinator().has_active_encounter()
	if battle:
		artist = null
		if not _combat:
			for foot: Foot in feet.values():
				if not foot.running:
					_run(foot)
		_combat = true
		for id: StringName in feet.keys():
			_flee(feet[id], delta)
		return
	_combat = false
	if delta > 0.0 and (not _map.gameplay_open() or _map.session.world_time_held() or _map.session.presentation_frozen()):
		return
	var phase: StringName = _map.session.day_phase_id()
	var now: float = _map.session.day_clock().day_minutes() * GameContent.catalog().pacing().day_length_minutes * 60.0 / DayClock.DAY_MINUTES
	if _phase != phase:
		_phase = phase
		reset_hour()
	if _last_time != now:
		_refresh(now, delta)
		_last_time = now
	if delta > 0.0:
		if artist == null:
			_converse(delta)
		else:
			_advance_show(delta)


func _flee(foot: Foot, delta: float) -> void:
	var walk: StreetSchedule.Walker = foot.walker
	foot.travelled += delta * maxf(196.0, walk.route.speed * 2.1)
	walk.place(foot.travelled)
	if (not walk.route.loop and foot.travelled >= walk.route.length) or foot.start_zone == null or not foot.start_zone.contains_center(walk.at):
		_gone[walk.id] = true
		_drop(walk.id)
	else:
		_move(foot, walk)


func _refresh(now: float, delta: float) -> void:
	var at: Vector2 = _map.player_body.global_position
	var close: Array[StreetSchedule.Walker] = []
	var seen: Dictionary[StringName, bool] = {}
	for walk: StreetSchedule.Walker in book.walkers(_phase, now, _seed):
		if walk.at.distance_squared_to(at) <= book.radius * book.radius:
			close.append(walk)
	close.sort_custom(func(a: StreetSchedule.Walker, b: StreetSchedule.Walker) -> bool: return a.at.distance_squared_to(at) < b.at.distance_squared_to(at))
	var crossing: Array[StreetSchedule.Walker] = []
	var count: int = 0
	for walk: StreetSchedule.Walker in close:
		if _gone.has(walk.id) or count + walk.role.bodies > book.limit:
			continue
		count += walk.role.bodies
		seen[walk.id] = true
		var foot: Foot = feet.get(walk.id)
		if foot == null:
			foot = Foot.new()
			foot.body = Node2D.new()
			_map.add_child(foot.body)
			feet[walk.id] = foot
		if foot.running:
			_flee(foot, delta)
		else:
			crossing.append(walk)
	# Keep the choice of passers and their interaction order. Only the order
	# in which they yield is fixed: a chair goes first and two oncoming
	# walkers never swap priority as the camera follows the player.
	crossing.sort_custom(func(a: StreetSchedule.Walker, b: StreetSchedule.Walker) -> bool:
		return a.role.bodies > b.role.bodies if a.role.bodies != b.role.bodies else a.id < b.id)
	var occupied := PackedVector2Array()
	for npc: NpcRuntimeState in _map.npcs.residents:
		var body := _map.npcs.runtime_body_for_character(npc.character_id)
		if npc.exists_in_map and body != null and body.visible and at.distance_squared_to(body.global_position) < (PERSONAL_RANGE + 120.0) ** 2:
			occupied.append(body.global_position)
	for walk: StreetSchedule.Walker in crossing:
		var foot: Foot = feet[walk.id]
		_move(foot, walk, occupied)
		var centre := foot.body.global_position
		occupied.append(centre)
		if walk.role.bodies > 1:
			var half := walk.role.offset_px().rotated(-foot.turned)
			occupied.append(centre - half)
			occupied.append(centre + half)
	for id: StringName in feet.keys():
		if not seen.has(id):
			_drop(id)


const PASS_GAP: float = 37.0
const PERSONAL_RANGE: float = 768.0
## Lead a crossing by part of a second. Corrections can quicken a step
## but are still measured against how far the timetable moved.
const LOOK_AHEAD: float = 0.65
const MAX_PACE: float = 2.4


## A pair moves together. The space between the two bearers belongs to
## their chair. Use their current turn as the path rounds a bend.
func _passing_step(foot: Foot, walk: StreetSchedule.Walker, wish: Vector2, offset: Vector2, budget: float) -> Vector2:
	var player := _map.player_body.global_position
	var here := walk.at if foot.walker == null else foot.body.global_position
	var point := here.move_toward(wish, budget)
	# Traffic advances once per frame. The player may take several
	# physics steps before then. Leave room for the next one as well.
	var seconds := minf(0.05, budget / (MAX_PACE * walk.route.speed))
	var travel := _map.player_body.velocity * seconds
	if point == walk.at and point.distance_to(player) >= PASS_GAP + offset.length() + travel.length():
		return point
	var step := point - here
	var best := here
	var spread := offset.rotated(-foot.turned) if foot.walker != null else offset.rotated(-atan2(walk.facing.x, walk.facing.y))
	# When a shoulder runs into a wall, slide along it in short steps.
	for angle: float in [0.0, PI / 4, -PI / 4, PI / 2, -PI / 2, 3 * PI / 4, -3 * PI / 4, PI]:
		var candidate := here + step.rotated(angle)
		# A moving player can squeeze the passer against a wall. Keep
		# moving along the wall rather than waiting for a full gap.
		if walk.role.bodies == 1 and candidate.distance_to(player) > best.distance_to(player) and candidate.distance_to(player) < PASS_GAP and _open(candidate):
			best = candidate
		var near := candidate
		if spread != Vector2.ZERO and (walk.role.bodies > 1 or here.distance_to(player) >= PASS_GAP):
			near = Geometry2D.get_closest_point_to_segment(player, candidate - spread, candidate + spread)
		var radial := near - player
		var out := radial.normalized() if radial != Vector2.ZERO else walk.facing.orthogonal()
		var clearance := maxf(PASS_GAP, MapPlacementValidator.CHARACTER_FOOTPRINT.x + travel.dot(out))
		if radial.length() < clearance:
			candidate += out * (clearance - radial.length())
		# The player can turn into someone mid-stride. Even then, do not
		# carry that walker along with the player's shoulder.
		candidate = here.move_toward(candidate, budget)
		# At arm's length the player can start straight into a passer
		# faster than their normal step. Dart diagonally out of the way
		# instead of backing up along the player's path.
		if offset.is_zero_approx() and travel.length() > budget and travel.dot(out) > 0 and candidate.distance_to(player) < PASS_GAP - 0.05:
			var away := player.direction_to(here)
			var turn := signf(away.cross(step))
			var dodge := here + away.rotated(turn * PI / 4) * minf(1.25 * travel.length(), 1.6 * budget)
			if _open(dodge):
				return dodge
		if _open(candidate) and (walk.role.bodies == 1 or (_open(candidate - spread) and _open(candidate + spread))):
			return candidate
	return best


func _open(point: Vector2) -> bool:
	var zone := _map._zone_at(point)
	return zone != null and MapPlacementValidator.is_valid_character_position(_map, zone.zone_id, point)


## Keep the side already taken until clear of a crossing. Steer the
## desired point only; the player, the walls and the step limit still win.
static func _give_way(foot: Foot, point: Vector2, side: Vector2, occupied: PackedVector2Array, offset: Vector2) -> Vector2:
	var here := point if foot.walker == null else foot.body.global_position
	var width := 30.0 + offset.x
	var reach := (56.0 + offset.length()) ** 2
	for other: Vector2 in occupied:
		if point.distance_squared_to(other) >= reach:
			continue
		var gap := point - other
		var along := absf(gap.cross(side)) - offset.y
		var across := gap.dot(side)
		if absf(across) >= width or along >= 52.0:
			continue
		var shoulder := (here - other).dot(side)
		var sign_side := -1.0 if shoulder < -0.5 else 1.0
		point += side * (width * sign_side - across) * (1.0 - smoothstep(17, 52, along))
	return point


## A pillar or the player can funnel both walkers onto the same side.
## Slide around the first walker without sending the second through the player.
func _separate(foot: Foot, point: Vector2, occupied: PackedVector2Array, route: Vector2, budget: float) -> Vector2:
	# Ease back onto the timetable past a queue: otherwise a line of
	# oncoming pedestrians can keep somebody pinned against the shop.
	var clearance := 25.0 * (1.0 - smoothstep(68, 100, point.distance_to(route)))
	for other: Vector2 in occupied:
		if point.distance_squared_to(other) >= clearance * clearance:
			continue
		var away := (point - other).normalized()
		var turn := signf(away.cross(route - other))
		for angle: float in [0.17, -0.17, 0.0]:
			var to := other + clearance * away.rotated(turn * angle)
			if foot.walker != null:
				to = foot.body.global_position.move_toward(to, budget)
			var player := _map.player_body.global_position
			var near := to
			if foot.walker != null and not foot.walker.role.load_kind.is_empty():
				var pole := Vector2(0, StreetSchedule.Role.BASKET.y).rotated(-foot.turned)
				near = Geometry2D.get_closest_point_to_segment(player, to - pole, to + pole)
			if near.distance_squared_to(player) >= PASS_GAP ** 2 and _open(to):
				point = to
				break
	return point


func _pass_player(foot: Foot, walk: StreetSchedule.Walker, gap: Vector2, offset: Vector2) -> Vector2:
	# Step across the *relative* path. When the player is crossing the
	# street this means passing ahead or behind them, not moving across
	# the whole street with them. Look farther ahead when closing fast.
	var relative := walk.facing * walk.route.speed
	if not foot.running:
		relative -= _map.player_body.velocity
	var approach := walk.facing if relative.is_zero_approx() else relative.normalized()
	var side := approach.orthogonal()
	var across := gap.dot(side)
	var spread := offset.rotated(-atan2(walk.facing.x, walk.facing.y))
	var width := PASS_GAP + absf(spread.dot(side))
	if not foot.running and not walk.role.load_kind.is_empty():
		width += StreetSchedule.Role.BASKET.x
	var reach := maxf(78.0, LOOK_AHEAD * relative.length())
	var weight := 1.0 - smoothstep(10, reach, absf(gap.dot(approach)) - absf(spread.dot(approach)))
	if weight <= 0.0 or absf(across) >= width:
		foot.pass_side = 0.0
		return walk.at
	# Turning or stopping can flip the relative path. Stay on
	# the side already reached instead of crossing back through the player.
	if not foot.running and foot.pass_side != 0.0:
		var shoulder := (foot.body.global_position - _map.player_body.global_position).dot(side)
		if shoulder * foot.pass_side < -6.0 and across * foot.pass_side < 6.0:
			foot.pass_side = -foot.pass_side
	if foot.pass_side == 0.0:
		foot.pass_side = -1.0 if across < -0.5 else 1.0
		if absf(across) <= 0.5 and side.dot(walk.facing) < -0.5:
			foot.pass_side = -1.0
		# Check the wall where the two paths will meet, not where
		# the player was when we first saw them.
		var until := maxf(0.0, -gap.dot(approach) / maxf(1.0, relative.length()))
		var meeting := _map.player_body.global_position + _map.player_body.velocity * minf(until, LOOK_AHEAD)
		if not foot.running and not _open(meeting + side * width * foot.pass_side):
			foot.pass_side = -foot.pass_side
	var room := width - (absf(across) if foot.running else maxf(0.0, across * foot.pass_side))
	var shifted := walk.at + side * room * weight * foot.pass_side
	return shifted if not foot.running or _open(shifted) else walk.at


func _move(foot: Foot, walk: StreetSchedule.Walker, occupied: PackedVector2Array = []) -> void:
	var gap := walk.at - _map.player_body.global_position
	var offset := Vector2.ZERO if foot.running else walk.role.offset_px()
	if not foot.running and not walk.role.load_kind.is_empty():
		offset.y = StreetSchedule.Role.BASKET.y
	var point := _pass_player(foot, walk, gap, offset)
	if not foot.running:
		# Share a distance budget across every correction (including
		# neighbouring walkers), independent of the display frame rate.
		var budget := PASS_GAP + offset.length() if foot.walker == null else walk.at.distance_to(foot.walker.at) * MAX_PACE
		if gap.length_squared() < PERSONAL_RANGE ** 2:
			point = _give_way(foot, point, walk.facing.orthogonal(), occupied, walk.role.offset_px())
		if offset.is_zero_approx() and budget < PASS_GAP:
			var ahead := (point - foot.body.global_position).dot(walk.facing)
			point += walk.facing * maxf(0.0, budget * 0.1 - ahead)
		point = _passing_step(foot, walk, point, offset, budget)
		if walk.role.bodies == 1 and gap.length_squared() < PERSONAL_RANGE ** 2:
			point = _separate(foot, point, occupied, walk.at, budget)
	var next: float = atan2(walk.facing.x, walk.facing.y)
	if foot.walker != null:
		var step: float = foot.body.global_position.distance_to(point)
		foot.stride += minf(step, 12.0)
		# A lone pedestrian turns into the step actually taken. Bearers
		# keep the orientation of their beam through a side step.
		if walk.role.bodies == 1 and walk.role.load_kind.is_empty():
			var motion := point - foot.body.global_position
			var facing := atan2(motion.x, motion.y)
			var lag := clampf(angle_difference(facing, foot.turned), -PI / 6, PI / 6)
			next = facing + lag * exp(-step / 6.0) if step > 0.01 else foot.turned
		else:
			next = lerp_angle(foot.turned, next, minf(1.0, step / 18.0))
	foot.turned = next
	foot.walker = walk
	foot.body.global_position = point


func offers(npc: NpcRuntimeState) -> bool:
	return book != null and book.show != null and npc.spawn_point_id == book.show.point and _present(npc, WorldMapSelection.NEARBY_REACH)


func watch(npc: NpcRuntimeState) -> void:
	if artist != null or not offers(npc) or not _map.can_act(false):
		return
	var skill: SkillDefinition = GameContent.catalog().skill(book.show.skill)
	if skill == null or skill.action_set() == null:
		return
	artist = npc
	elapsed = 0.0
	duration = book.show.beat * skill.action_set().actions().size()
	_say(artist, book.show.opening)


func _advance_show(delta: float) -> void:
	if not _present(artist, 160.0) or not _map.can_act(false):
		artist = null
		return
	elapsed += delta
	if elapsed < duration:
		return
	var show: StreetSchedule.Show = book.show
	artist = null
	var first: bool = MoveRecognition.demonstration(_map.player_runtime().state, GameContent.catalog().skill(show.skill), show.mark)
	if _map.hud() != null:
		var lines: Array[String] = [tr(show.finish)]
		if first:
			lines.append(tr(show.learn))
		_map.hud().append_log_lines(lines)


func tip(npc: NpcRuntimeState) -> void:
	if not offers(npc) or not _map.can_act(false) or _map.hud() == null:
		return
	if not _map.acts.pay(book.show.tip):
		_map.hud().append_log_lines([tr(book.show.short)])
		return
	_map.hud().append_log_lines([tr(book.show.paid)])
	_map.hud().speech_bubbles.say(npc, [tr(book.show.paid)])
