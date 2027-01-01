class_name WorldMapStaging
extends RefCounted
## 过场动作 (过场演出 B; DECISIONS「过场动作」): what a scene's steps show besides their words
## (SceneCue: `do`, `shot`, `fx`) — who walks where, who bows, kneels, draws, hands a thing over,
## how the camera frames it — timed with the page the player reads.
##
## The rules are WorldMapActs': a step is settled as ever when its act runs. This only decides
## when each thing is *shown*, and moves the bodies a walk moves (the 2D map's positions:
## collision, reach and the save follow them); the poses, the flying thing, the camera and the
## 主线场面 are told to the view (figure state, flights(), shot_*(), take_fx()), which draws them.
## - A line's own cue begins as its page shows in the dialogue box; a cue on another step begins
##   once the lines told before it in its act have been read (at once when there were none).
## - One press takes the page on, and every action under way is where it ends (finish()): nobody
##   stops half-way. Going on by itself, the box waits for them (left_seconds()).
## - Actions still under way when the box has closed hold the world as a page does (HOLD): no call
##   comes due, nobody attacks, the player stands; then the scene's next call comes at once.
## - A `leave` whose cue walks out or dissolves leaves when that has been shown; `comes` with an
##   `enter` walks in from its door; a `summon` or `comes` with `emerge` is unseen until it rises.
## - When the scene is over everyone who walked is back where it stood (walking back, or put back
##   at once when the scene was cut short), unless its walk said `stay`; every pose is let go.
## - Cut short (a fight, the player down or off the map, the box shut unread): settle() — what is
##   under way is at its end, what had not begun is not shown, and whoever was to leave has left.
## Off (SceneStage.on() false: the feel's scene_action_ms 0, the suites) nothing here is asked
## and every step is as it was. Not saved: a scene is not saved half-way.

## The hold while actions play on with no page open.
const HOLD: StringName = &"staging"
## The epilogue takes its hold before the last line is read. It waits for the box to close,
## which in turn waits for the last action. Only let that action play while the box is open.
const READING_HOLDS: Array[StringName] = [&"dialogue", HOLD, WorldSessionController.EPILOGUE_HOLD]
const PLAYING_HOLDS: Array[StringName] = [HOLD]
## A walk beside someone ends this far from them (tried in order).
const BESIDE: Array[int] = [44, 64, 96]
## A spot is taken when someone stands this close to it.
const STOOD_ON: float = 32.0

const POSE_BOW: StringName = &"bow"
const POSE_KNEEL: StringName = &"kneel"
const CHANNEL_STEAM: float = 0.60
const POSE_GUARD: StringName = &"guard"
const POSE_FALL: StringName = &"fall"
const POSE_REACH: StringName = &"reach"
const POSE_GIVE: StringName = &"give"
const POSE_CATCH: StringName = &"catch"
const POSE_SHIVER: StringName = &"shiver"
const POSE_PUNCH: StringName = &"punch"
const POSE_STUMBLE: StringName = &"stumble"


## One page of a scene (a line told): the dialogue box hands it back as the page shows and goes.
class Beat:
	extends RefCounted
	## Who says it (the camera's default, whom the player turns to); &"" nobody.
	var speaker_id: StringName = &""
	var room: StringName = &""
	## Shown with the page; begun as it is left.
	var own: Array[Bound] = []
	var after: Array[Bound] = []
	var shown: bool = false
	var left: bool = false


## A step's cue and whom the step is about, waiting to begin.
class Bound:
	extends RefCounted
	var cue: SceneCue
	## The step's own people: the speaker; who came, leaves or was summoned.
	var subject_ids: Array[StringName] = []
	var speaker_id: StringName = &""
	var room: StringName = &""
	## The subjects are gone for good once this has been shown (a `leave` that waited).
	var leaves: bool = false


## One action under way.
class Run:
	extends RefCounted
	var act: StringName = &""
	var id: StringName = &""
	var action: SceneCue.Action
	var room: StringName = &""
	var elapsed: float = 0.0
	var seconds: float = 0.0
	## A walk's way (walk, enter, exit); empty: timed.
	var path: PackedVector2Array = PackedVector2Array()
	var walks: bool = false
	## step_back: from and to.
	var from: Vector2 = Vector2.INF
	var to: Vector2 = Vector2.INF
	## hand / toss: who takes it.
	var other_id: StringName = &""
	## The guards still standing when the order reaches them, in entrance order.
	var guards: Array[StringName] = []
	var leaves: bool = false
	## rise: the pose it gets up from; punch, stumble: POSE_PUNCH when the arm was out already.
	var pose: StringName = &""
	## stumble: the hops begun on its way.
	var hopped: int = 0
	## Same action in a group (pursuers set off in order). Landmark and delayed strike effect.
	var index: int = 0
	var fx: String = ""
	var spot: Vector2 = Vector2.INF

	func progress() -> float:
		return 1.0 if seconds <= 0.0 else clampf(elapsed / seconds, 0.0, 1.0)


var _map: WorldMapController
## Pages told and not yet left, oldest first.
var _beats: Array[Beat] = []
var _runs: Array[Run] = []
## The page's actions, including those now resting at their last pose. Never a second clock.
var _takes: Array[Run] = []
## A pose or prop established on an earlier page, even if it passed before a render frame.
var _latest: Dictionary[StringName, Run] = {}
## Still at time zero until the first page actually starts its action.
var opening_pose: Run
## A lifted prop stays in hand between lines, until taken or carried away.
var carried: Run
## A line can be read without a render frame. Keep what it left in the
## picture until the next action removes it, even on consecutive presses.
var parked: Run
var table: Run
var hilt: Run
var roadblock: Run
var witness := Vector2.INF
var order: Run
var list_press: Run
var list_turn: Run
var list_name: Run
var lesson: Run
var shield: Run
var watcher: Run
var firewood: Run
var audience: Run
var rising: Run
var survey: Run
var wineskin: Run
var threshold: Run
var brush: Run
var tea: Run
var approach: Run
var offering: Run
var hush: Run
var beads: Run
var sword: Run
var receiving: Run
var dismissal: Run
var reading: Run
var mantle: Run
## The real dropped item waits unseen for the line that shows it falling.
var suspended_item: StringName = &""
## Who waits to leave by a cue not yet shown: {character_id: true}.
var _leaving: Dictionary[StringName, bool] = {}
## Where each one who walked stood before ([position, facing]); they go back there.
var _homes: Dictionary[StringName, Array] = {}
## The pose each keeps (kneeling, on guard, lying, reaching, shivering) until told otherwise.
var _held: Dictionary[StringName, StringName] = {}
## Summoned or come and not yet risen: unseen.
var _unseen: Dictionary[StringName, bool] = {}
## Come and not yet walked in: where the rule put it (beside the player).
var _entering: Dictionary[StringName, Vector2] = {}
## Everyone this scene has directed: nothing else turns or moves them (WorldMapNpcIdle).
var _directed: Dictionary[StringName, bool] = {}
## How many times each has started (the view shows the hop as the count changes).
var _hops: Dictionary[StringName, int] = {}
## The shot in force (null: the camera follows whoever speaks) and whose page it is.
var _shot: SceneCue.Shot = null
var _shot_speaker_id: StringName = &""
var _shot_room: StringName = &""
## Where the one a `near` shot is on was last seen (INF: not yet): the shot stays there once he is
## gone as his line says so, until the line is read.
var _shot_stood: Vector2 = Vector2.INF
## 主线场面 a step will play: the view keeps their own triggers quiet; and those due now.
var _fx_claimed: Dictionary[String, bool] = {}
var _fx_due: Array[String] = []
## Whether the stage's props wait for the scene's 主线场面 (过场演出 房间动作; DECISIONS「房间动作当过场」):
## the marks were all written as the act ran, and what they change in the picture (the black flame
## over the 封坛, the 旋风 gone) comes with the moment that shows it, not before the first line:
## with the last of the scene's 主线场面 to begin (`_fx_waited`: those still to come).
var _props_wait: bool = false
var _fx_waited: Dictionary[String, bool] = {}
## What goes on once the actions after the last page are over (the HUD hurrying the next call).
var _then: Callable = Callable()
var _holding: bool = false
## Something of a scene was told or under way at the last frame (its end is told to the scene once).
var _told: bool = false


func _init(controller: WorldMapController) -> void:
	_map = controller


# --- what the act tells (WorldMapActs) ---


## Whether a scene's cues are shown now: the feel has them, a scene of this map is being told to
## a player who reads it in the dialogue box.
func directs() -> bool:
	var session: WorldSessionController = _map.session
	return (
		SceneStage.on() and session != null and session.active_map() == _map and _map.hud() != null
		and _map.npc_life.scene_running() and not _map.npc_life.teller.is_empty()
		and GameContent.catalog().pacing().feel.shows_dialogue_box()
	)


## A line of the scene `speaker` tells in `room`, with its step's `cue` (null: none): the page it
## will be read on.
func line(cue: SceneCue, speaker: NpcRuntimeState, room: StringName) -> Beat:
	var beat := Beat.new()
	beat.speaker_id = &"" if speaker == null else speaker.character_id
	beat.room = room
	if cue != null:
		beat.own.append(_bind(cue, [] if speaker == null else [speaker], speaker, room))
		for action: SceneCue.Action in cue.actions:
			if action.act == &"vault":
				suspended_item = _map.floor_item_of(action.item, room)
	_beats.append(beat)
	return beat


## The `cue` of a step that is no line, about `subjects` (who came, was summoned; else the act's
## NPC), `speaker` the act's NPC: shown once `beat` (the last line told before it; null: none)
## has been read, else now.
func after(cue: SceneCue, subjects: Array[NpcRuntimeState], speaker: NpcRuntimeState, room: StringName, beat: Beat, summoned: bool = false) -> void:
	if cue == null:
		return
	var bound: Bound = _bind(cue, subjects, speaker, room)
	_prepare(bound)
	# A summoned group acts on the line describing its arrival.
	if summoned and cue.actions.any(func(a: SceneCue.Action) -> bool: return a.act in [&"draw", &"charge", &"surround", &"spring_out"] and a.who.is_empty()):
		_with_line(bound, beat)
	else:
		_queue(bound, beat)


## `npc` leaves for good by the step's `cue` (an exit, a dissolve) once that has been shown: until
## then it stands where it stood.
func leave_after(npc: NpcRuntimeState, cue: SceneCue, speaker: NpcRuntimeState, room: StringName, beat: Beat) -> void:
	var bound: Bound = _bind(cue, [npc], speaker, room)
	bound.leaves = true
	_leaving[npc.character_id] = true
	# The departure begins on the line describing it.
	if cue.actions.any(func(a: SceneCue.Action) -> bool: return a.act in [&"chase", &"escort_out", &"cloak_out", &"lead_children"]):
		_with_line(bound, beat)
	else:
		_queue(bound, beat)


func _with_line(bound: Bound, beat: Beat) -> void:
	if beat != null and not beat.left and _beats.has(beat):
		# A change of speaker may already have put the page on screen in this act.
		if beat.shown:
			_begin(bound)
		else:
			beat.own.append(bound)
	else:
		_queue(bound, beat)


func _bind(cue: SceneCue, subjects: Array, speaker: NpcRuntimeState, room: StringName) -> Bound:
	var bound := Bound.new()
	bound.cue = cue
	for subject: NpcRuntimeState in subjects:
		if subject != null:
			bound.subject_ids.append(subject.character_id)
			_directed[subject.character_id] = true
	bound.speaker_id = &"" if speaker == null else speaker.character_id
	bound.room = room
	if not cue.fx.is_empty():
		_fx_claimed[cue.fx] = true
		# Only a room's own told act settles its marks before the lines that tell them: an NPC's
		# scene sets them as it goes, and its props change with them as ever.
		if _map.npc_life.act_scene:
			_fx_waited[cue.fx] = true
			_props_wait = true
	return bound


func _queue(bound: Bound, beat: Beat) -> void:
	if beat != null and not beat.left and _beats.has(beat):
		beat.after.append(bound)
	else:
		_begin(bound)


## What a cue needs before it begins: one that will rise is unseen until then; one that will walk
## in waits at its door.
func _prepare(bound: Bound) -> void:
	for action: SceneCue.Action in bound.cue.actions:
		if not action.who.is_empty():
			continue
		for id: StringName in bound.subject_ids:
			var body: WorldCharacterBody2D = _body(id)
			if body == null:
				continue
			if action.act in [&"emerge", &"charge", &"surround", &"spring_out"]:
				_unseen[id] = true
			elif action.act == &"enter":
				var from: Vector2 = _stand_near(_spot(action.place, bound.room))
				if from.is_finite():
					_entering[id] = body.global_position
					body.global_position = from
					body.placed()


# --- what the dialogue box tells (through the HUD) ---


## The page of `beat` shows: the camera and the player turn to who says it, its own cue begins.
func page_shown(beat: Beat) -> void:
	if beat == null or beat.shown or not _beats.has(beat):
		return
	beat.shown = true
	_takes.assign(_runs)
	var speaker: NpcRuntimeState = null if beat.speaker_id.is_empty() else _map.npcs.find_resident_npc(beat.speaker_id)
	if speaker != null and speaker.exists_in_map:
		_map.npc_life.scene_look_at(speaker)
		var body: WorldCharacterBody2D = _body(beat.speaker_id)
		if body != null and _map.player_body != null:
			_map.player_body.face_toward(body.global_position)
	# A page without a shot of its own is framed as before (whoever speaks).
	_shot = null
	for bound: Bound in beat.own:
		_begin(bound)


## The page of `beat` goes (read, or taken on by a press): everything under way is at its end,
## and what waited for this line to be read begins.
func page_left(beat: Beat) -> void:
	if beat == null or beat.left or not _beats.has(beat):
		return
	page_shown(beat)
	beat.left = true
	_beats.erase(beat)
	finish()
	for bound: Bound in beat.after:
		_begin(bound)


## The dialogue box closed with its last page read: pages it never showed are gone through, and
## if actions are still under way `then` waits for them (true), the world held meanwhile. False:
## nothing to wait for (the caller goes on now).
func pages_read(then: Callable) -> bool:
	for beat: Beat in _beats.duplicate():
		page_left(beat)
	if _runs.is_empty():
		return false
	_then = then
	_hold(true)
	return true


## Seconds until every action under way is over (the page waits this long before it goes on by
## itself); 0: none is.
func left_seconds() -> float:
	var left: float = 0.0
	for run: Run in _runs:
		if run.walks:
			left = maxf(left, _way_left(run) / SceneStage.walk_speed())
		else:
			left = maxf(left, run.seconds - run.elapsed)
	return left


## Whether actions play on with no page open (the HUD's key takes them to their end).
func between() -> bool:
	return _holding


## Whether anything of a scene is still told or under way.
func busy() -> bool:
	return not _beats.is_empty() or not _runs.is_empty()


# --- the map's frame ---


func advance(delta: float) -> void:
	# The last 主线场面 of the scene has begun: the props change with it. (Judged as the frame turns,
	# not as the page shows: a page may show while the act that tells it is still being settled,
	# with only the first of its 主线场面 bound.)
	if _props_wait and _fx_waited.is_empty():
		_show_props()
	if busy() or _holding:
		_told = true
		_play(delta)
	# Nothing of the scene is told or under way any more: it may be over (its last line read, or
	# a fight took it), whether or not the world's time runs.
	if _told and not busy() and not _holding:
		_told = false
		_map.npc_life.scene_settled()


func _play(delta: float) -> void:
	if _cut_short():
		settle()
		return
	if paused() or not is_finite(delta) or delta <= 0.0:
		return
	for run: Run in _runs.duplicate():
		if _runs.has(run):
			_advance_run(run, delta)
	# With no page open what is under way holds the world, as a page does; over, the scene goes on.
	if _beats.is_empty():
		if not _runs.is_empty():
			_hold(true)
		elif _holding:
			_go_on()


## A fight took the screen, the player fell or is on another map: the scene's picture is over.
func _cut_short() -> bool:
	var session: WorldSessionController = _map.session
	var player: WorldPlayerRuntimeState = _map.player_runtime()
	return (
		session == null or session.active_map() != _map or player == null
		or player.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE
		or session.combat_encounter_coordinator().has_active_encounter()
	)


func _go_on() -> void:
	_hold(false)
	var then: Callable = _then
	_then = Callable()
	if not then.is_valid() or not bool(then.call()):
		_map.npc_life.hurry_scene()


func _hold(on: bool) -> void:
	if on == _holding:
		return
	_holding = on
	if _map.session != null:
		_map.session.hold_presentation(HOLD, on)


## Everything under way is where it ends, now (one press takes a line on; nobody stops half-way).
## With no page open the world it held is let go and the scene goes on.
func finish() -> void:
	for run: Run in _runs.duplicate():
		if _runs.has(run):
			_end_run(run, true)
	if _holding and _beats.is_empty() and _runs.is_empty():
		_go_on()


## The scene's picture is cut short (a fight, a fall, the map left, the box shut unread): what is
## under way is at its end, what had not begun is not shown — but whoever was to leave has left,
## who came stands where the rule put it, who was summoned is seen — and everyone who walked is
## put back where it stood at once, every pose let go. The scene itself may go on later (its
## calls still to come): what those show is staged afresh.
func settle() -> void:
	# Cut short, nothing goes on by it: the hold is let go first.
	_then = Callable()
	_hold(false)
	finish()
	_beats.clear()
	for id: StringName in _leaving.keys():
		_gone(id)
	_leaving.clear()
	for id: StringName in _entering.keys():
		var body: WorldCharacterBody2D = _body(id)
		if body != null:
			body.global_position = _entering[id]
			body.placed()
	_entering.clear()
	_unseen.clear()
	_shot = null
	_fx_due.clear()
	_show_props()
	_let_go(true)


## The scene is over (WorldMapNpcLife.end_scene()): every pose is let go and everyone who walked
## goes back where it stood — walking, or at once when the scene was cut short.
func close() -> void:
	if busy() or _holding or _cut_short():
		settle()
	else:
		_let_go(false)


## Everyone who walked goes back where it stood — put there `at_once`, else walking (the map's own
## walker, on the world's time) — looking where it looked; every pose, start and claim is let go
## and nobody is the scene's any more. One lying senseless is put back too (it walks nowhere).
func _let_go(at_once: bool) -> void:
	for id: StringName in _homes.keys():
		var body: WorldCharacterBody2D = _body(id)
		var home: Array = _homes[id]
		var npc: NpcRuntimeState = _map.npcs.find_resident_npc(id)
		if body == null or npc == null or not npc.exists_in_map or npc.life_status == CharacterRuntimeLifeStatus.Value.DEAD:
			continue
		var walks: bool = not at_once and npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and not npc.relationship.is_fighting()
		if not walks or body.global_position.distance_to(home[0]) < 2.0 or not _map.npc_life.npc_walker().walk_across(id, body, home[0]):
			body.global_position = home[0]
			body.placed()
			body.facing = home[1]
			body.queue_redraw()
	_homes.clear()
	for id: StringName in _directed:
		var body: WorldCharacterBody2D = _body(id)
		if body != null:
			body.facing_held = false
	if _map.player_body != null:
		_map.player_body.facing_held = false
	_held.clear()
	_takes.clear()
	_latest.clear()
	opening_pose = null
	carried = null
	parked = null
	table = null
	hilt = null
	roadblock = null
	witness = Vector2.INF
	order = null
	list_press = null
	list_turn = null
	list_name = null
	lesson = null
	shield = null
	watcher = null
	firewood = null
	audience = null
	rising = null
	survey = null
	wineskin = null
	threshold = null
	brush = null
	tea = null
	approach = null
	offering = null
	hush = null
	beads = null
	sword = null
	receiving = null
	dismissal = null
	reading = null
	mantle = null
	suspended_item = &""
	_directed.clear()
	_hops.clear()
	_unseen.clear()
	_leaving.clear()
	_fx_claimed.clear()
	_fx_due.clear()
	_shot = null
	_show_props()


## The stage's props are shown as they now stand, if they waited (the view judges them again).
func _show_props() -> void:
	_fx_waited.clear()
	if not _props_wait:
		return
	_props_wait = false
	var view: Node = _map.get_node_or_null("MapView")
	if view != null and view.has_method("restage"):
		view.call("restage")


# --- what the view reads ---


func takes() -> Array[Run]:
	return _takes


func last_take(word: StringName) -> Run:
	return _latest.get(word)


func scene_live() -> bool:
	return _map != null and _map.scene_running() and SceneStage.on() and not _cut_short()


func paused() -> bool:
	if _map.session == null:
		return false
	var box_open: bool = _map.session.presentation_held(&"dialogue")
	return _map.session.world_time_held_besides(READING_HOLDS if box_open else PLAYING_HOLDS)


## Whether the picture's staged props stay as they were for now (the view's restage() waits).
func props_wait() -> bool:
	return _props_wait


## Whether the scene shows anything of its own now (the view asks the rest only then).
func shows() -> bool:
	if not _directed.is_empty() or not _unseen.is_empty() or not _runs.is_empty() or not _held.is_empty():
		return true
	for npc: NpcRuntimeState in _map.npcs.residents:
		if not mood_pose(npc).is_empty():
			return true
	return false


## Whether `id` is one the scene directs: nothing else turns it or sends it strolling.
func directed(id: StringName) -> bool:
	return _directed.has(id)


## 练功 五 (DECISIONS「小师弟」): the pose `npc` holds for as long as its mood lasts (NpcMood.pose: an arm
## left out after a blow), whatever scene is or is not running; &"" none. It is the NPC's own state
## (the mood's flag, saved with it): the picture shows it, the NPC's idle life leaves it standing.
static func mood_pose(npc: NpcRuntimeState) -> StringName:
	if npc == null or not npc.exists_in_map or npc.life_status != CharacterRuntimeLifeStatus.Value.ACTIVE:
		return &""
	var hooks: NpcHooks = npc.definition().hooks()
	if hooks == null or hooks.moods.is_empty():
		return &""
	var mood: NpcMood = npc.mood()
	return &"" if mood == null else StringName(mood.pose)


## Set the opening tableau before even the first line is due. Only unconditional
## directions on the opening line can be known without settling the act early.
func prepare_opening(act: ScriptedAct, room: StringName, teller: StringName) -> void:
	if not SceneStage.on() or not GameContent.catalog().pacing().feel.shows_dialogue_box() or act.steps.is_empty():
		return
	var first: ScriptedAct.Step = act.steps.front()
	if first.cue == null or first.only_when != null or not first.only_present.is_empty():
		return
	for action: SceneCue.Action in first.cue.actions:
		if action.act in [&"close_journal", &"flinch_seated"]:
			var reader := teller if action.who.is_empty() else _person(action.who, room)
			if not reader.is_empty():
				opening_pose = _new_run(action, reader, room)
				_directed[reader] = true
		elif action.act == &"cart_in":
			var lead := teller if action.who.is_empty() else _person(action.who, room)
			var escort := _person(action.place, room, lead)
			if not lead.is_empty() and not escort.is_empty():
				_unseen[lead] = true
				_unseen[escort] = true
		elif action.act in [&"conceal", &"bar_road", &"surface"]:
			var id := teller if action.who.is_empty() else _person(action.who, room)
			if not id.is_empty():
				_unseen[id] = true
				if action.act == &"surface":
					witness = _spot(action.place, room)


## A scene begins (WorldMapNpcLife): whoever stands in a mood's pose is in it as the scene opens and
## keeps it until its own next action — though a step of the scene ends the mood (steps are settled
## at once; what they show comes page by page).
func opening() -> void:
	for npc: NpcRuntimeState in _map.npcs.residents:
		var pose: StringName = mood_pose(npc)
		if not pose.is_empty() and not _held.has(npc.character_id):
			_held[npc.character_id] = pose


## Whether `id` has left by the rules and only waits for its way out to be shown: nothing of the
## act that follows finds it any more (WorldMapNpcs.first_npc_in_zone()).
func leaving(id: StringName) -> bool:
	return _leaving.has(id)


## Summoned or come and not yet risen: not seen.
func unseen(id: StringName) -> bool:
	return _unseen.has(id)


## How far `id` has risen out of the ground (1: it stands).
func emerged(id: StringName) -> float:
	if _unseen.has(id):
		return 0.0
	for run: Run in _runs:
		if run.id == id and run.act == &"emerge":
			return smoothstep(0.0, 1.0, run.progress())
	return 1.0


## How far `id` has thinned away (0: whole).
func dissolved(id: StringName) -> float:
	for run: Run in _runs:
		if run.id == id and run.act == &"dissolve":
			return run.progress()
	return 0.0


## As which of scene_stage.json's looks `id` rises (`word` emerge) or thins away (dissolve) now
## (&"": the plain one, or it does neither).
func look_of(id: StringName, word: StringName) -> StringName:
	for run: Run in _runs:
		if run.id == id and run.act == word:
			return run.action.look
	return &""


## The pose `id` is in by the scene (&"": none of its own) and how far into it (0..1).
func pose(id: StringName) -> StringName:
	return _pose(id)[0]


func pose_amount(id: StringName) -> float:
	return _pose(id)[1]


func shivers(id: StringName) -> bool:
	if _held.get(id, &"") == POSE_SHIVER:
		return true
	for run: Run in _runs:
		if run.id == id and run.act == &"shiver":
			return true
		if run.other_id == id and run.act == &"channel" and run.progress() >= CHANNEL_STEAM and run.progress() < 0.73:
			return true
		# One hanging off its balance trembles until its feet go.
		if run.id == id and run.act == &"stumble" and run.progress() >= SceneStage.stumble_times()[0] and run.progress() < SceneStage.stumble_times()[1]:
			return true
	return false


## How many times `id` has started in this scene.
func hops(id: StringName) -> int:
	return int(_hops.get(id, 0))


## The weapon `id` draws (its wielded weapon's skill; "" bare hands).
func weapon_of(id: StringName) -> String:
	var npc: NpcRuntimeState = _map.npcs.find_resident_npc(id)
	if npc != null:
		return String(npc.character_state.equipment.primary_weapon_skill_type())
	var player: WorldPlayerRuntimeState = _map.player_runtime()
	return String(player.state.equipment.primary_weapon_skill_type()) if player != null and player.character_id == id else ""


## The things in the air now: [from id, to id, item definition, word (hand / toss), how far 0..1].
func flights() -> Array[Array]:
	var flying: Array[Array] = []
	var look: Dictionary = SceneStage.part("flight")
	var from: float = float(look.get("from", 0.3))
	var to: float = float(look.get("to", 0.8))
	for run: Run in _runs:
		if run.act in [&"hand", &"toss"] and not run.other_id.is_empty():
			var t: float = run.progress()
			if t >= from and t < to:
				flying.append([run.id, run.other_id, run.action.item, run.act, (t - from) / maxf(0.001, to - from)])
	return flying


## Whether a gang is about to fall on the player (the beat of 进门一起上, begun as a scene's
## 动手 ends): the scene's picture — its shot, its bars — is kept until the fight takes it, not
## given back for half a second and taken again (DECISIONS「战斗界面 · 图画」).
func fight_nears() -> bool:
	return _map.hostilities.alert_runs()


## The shot's frame now (&"": the camera follows whoever speaks).
func shot_frame() -> StringName:
	return &"" if _shot == null else _shot.frame


func shot_speaker() -> StringName:
	return _shot_speaker_id


func shot_place() -> StringName:
	return &"" if _shot == null else _shot.place


## What tells this shot from the last one ("": none): its frame, whose page it is, what it names.
func shot_key() -> String:
	return "" if _shot == null else "%s|%s|%s" % [_shot.frame, _shot_speaker_id, _shot.place]


## Where the shot looks (INF: at whoever speaks): the thing or spot looked at, the middle of the
## two framed, the room's middle.
func shot_anchor() -> Vector2:
	if _shot == null:
		return Vector2.INF
	match _shot.frame:
		&"near":
			# Gone as the line says so (thinned away, walked out): the camera does not swing off to
			# someone else in the middle of the line.
			var npc: NpcRuntimeState = _map.npcs.find_resident_npc(_shot_speaker_id)
			var speaker: WorldCharacterBody2D = _body(_shot_speaker_id)
			if npc != null and npc.exists_in_map and speaker != null:
				_shot_stood = speaker.global_position
				return Vector2.INF
			return _shot_stood
		&"look":
			return _spot(_shot.place, _shot_room)
		&"two":
			var points: PackedVector2Array = shot_points()
			return (points[0] + points[1]) / 2.0 if points.size() == 2 else Vector2.INF
		&"wide":
			var zone: WorldPhysicalZoneArea2D = _map.physical_zone(_shot_room)
			return zone.global_rect().get_center() if zone != null else Vector2.INF
	return Vector2.INF


## The two a `two` shot keeps in the picture (where they stand); empty otherwise.
func shot_points() -> PackedVector2Array:
	var points := PackedVector2Array()
	if _shot == null or _shot.frame != &"two":
		return points
	# A line nobody speaks (a room's own scene): the player stands in the speaker's place.
	var speaker: WorldCharacterBody2D = _body(_shot_speaker_id if not _shot_speaker_id.is_empty() else _player_id())
	var other: Vector2 = _spot(_shot.place, _shot_room)
	if speaker != null and other.is_finite():
		points.append(speaker.global_position)
		points.append(other)
	return points


## The 主线场面 steps of this scene will play by name (their own triggers stay quiet).
func fx_claimed() -> Dictionary[String, bool]:
	return _fx_claimed


## Whether a 主线场面 is due now.
func has_fx() -> bool:
	return not _fx_due.is_empty()


## The 主线场面 due now, taken (the view plays each once).
func take_fx() -> Array[String]:
	var due: Array[String] = _fx_due
	_fx_due = []
	return due


# --- the actions ---


func _begin(bound: Bound) -> void:
	if bound.cue.shot != null:
		_shot = bound.cue.shot
		_shot_speaker_id = bound.speaker_id
		_shot_room = bound.room
		_shot_stood = Vector2.INF
	var effect: String = bound.cue.fx
	var left: Dictionary[StringName, bool] = {}
	for action: SceneCue.Action in bound.cue.actions:
		for id: StringName in _doers(action, bound):
			var run: Run = _start(action, id, bound)
			if run != null and run.act in [&"slash", &"thrust"] and not effect.is_empty():
				run.fx = effect
				effect = ""
			if run != null and run.leaves:
				left[id] = true
	_play_effect(effect)
	# One who was to leave by a cue that names no way out of its own leaves as the cue begins.
	if bound.leaves:
		for id: StringName in bound.subject_ids:
			if not left.has(id):
				_leaving.erase(id)
				_gone(id)


func _play_effect(effect: String) -> void:
	if not effect.is_empty():
		_fx_due.append(effect)
		_fx_waited.erase(effect)


func _doers(action: SceneCue.Action, bound: Bound) -> Array[StringName]:
	if action.who.is_empty():
		return bound.subject_ids
	var doers: Array[StringName] = []
	if action.who == SceneCue.PLAYER:
		if _map.player_runtime() != null:
			doers.append(_map.player_runtime().character_id)
	else:
		var npc: NpcRuntimeState = _map.npcs.first_npc_in_zone(action.who, bound.room, true, &"", true)
		if npc != null:
			doers.append(npc.character_id)
	return doers


func _new_run(action: SceneCue.Action, id: StringName, room: StringName) -> Run:
	var run := Run.new()
	run.act = action.act
	run.id = id
	run.action = action
	run.room = room
	run.seconds = SceneStage.seconds(action.act)
	return run


## `id` begins `action`; null when there is nothing to show (nobody there, no way).
func _start(action: SceneCue.Action, id: StringName, bound: Bound) -> Run:
	var body: WorldCharacterBody2D = _body(id)
	if body == null:
		return null
	_directed[id] = true
	# A new action lets go of what was only kept up (hands out, a shiver, an arm left out).
	var arm_out: bool = _held.get(id, &"") == POSE_PUNCH
	if _held.get(id, &"") in [POSE_REACH, POSE_SHIVER, POSE_PUNCH]:
		_held.erase(id)
	# One body moves by one action at a time: what moved it until now is at its end first.
	if action.act in [&"walk", &"enter", &"exit", &"step_back", &"stumble"]:
		for moving: Run in _runs.duplicate():
			if moving.id == id and (moving.walks or moving.act in [&"step_back", &"stumble"]) and _runs.has(moving):
				_end_run(moving, true)
		body = _body(id)
		if body == null or (id != _player_id() and _map.npcs.find_resident_npc(id) != null and not _map.npcs.find_resident_npc(id).exists_in_map):
			return null
	var run := opening_pose
	if run != null and run.action == action and run.id == id:
		opening_pose = null
	else:
		run = _new_run(action, id, bound.room)
	run.leaves = bound.leaves and SceneCue.LEAVING.has(action.act) and action.who.is_empty()
	var place: Vector2 = _spot(action.place, bound.room)
	run.spot = place
	if action.act in [&"snatch", &"bar_road", &"surface"]:
		_unseen.erase(id)
	match action.act:
		&"surface":
			witness = Vector2.INF
			run.from = body.global_position
			run.spot = _map.player_body.global_position
			body.face_toward(run.spot)
		&"hold_sword", &"give_order", &"press_list", &"turn_list", &"guide_wrist", &"rest_shield", &"watch_lesson", \
		&"escort_kin", &"follow_sheathed", &"set_staff", \
		&"close_journal", &"flinch_seated", &"show_key", \
		&"cross_sill", &"still_brush", &"raise_tea", &"approach_desk", \
		&"greet_at_altar", &"rise_at_altar", &"press_armrest", \
		&"drop_bundle", &"whittle", &"lift_arm", &"survey_lane", &"lift_wineskin", &"offer_leaf", &"hush_chant", &"lower_beads":
			run.other_id = _person(action.place, bound.room)
			if run.other_id.is_empty():
				return null
			_directed[run.other_id] = true
			if place.is_finite():
				body.face_toward(place)
			match action.act:
				&"hold_sword", &"give_order": order = run
				&"press_list": list_press = run
				&"turn_list": list_turn = run
				&"guide_wrist": lesson = run
				&"rest_shield": shield = run
				&"watch_lesson": watcher = run
				&"drop_bundle", &"whittle", &"lift_arm": firewood = run
				&"greet_at_altar", &"press_armrest": audience = run
				&"rise_at_altar": rising = run
				&"survey_lane": survey = run
				&"lift_wineskin": wineskin = run
				&"cross_sill": threshold = run
				&"still_brush": brush = run
				&"raise_tea": tea = run
				&"approach_desk": approach = run
				&"offer_leaf": offering = run
				&"hush_chant": hush = run
				&"lower_beads": beads = run
		&"wheel_round", &"press_in":
			var previous: StringName = &""
			for i: int in 2:
				var guard := _map.npcs.first_npc_in_zone(action.place, bound.room, true, &"", false, previous)
				if guard == null:
					break
				previous = guard.character_id
				run.guards.append(previous)
				_directed[previous] = true
		&"name_list":
			list_name = run
		&"conceal":
			_unseen[id] = true
		&"carry":
			carried = run
		&"snatch":
			run.other_id = _person(action.place, bound.room)
			if run.other_id.is_empty():
				return null
			_directed[run.other_id] = true
			carried = run
		&"vault":
			run.from = body.global_position
		&"chase", &"charge", &"surround", &"spring_out":
			_unseen.erase(id)
			if run.act in [&"surround", &"spring_out"]:
				run.other_id = _person(action.place, bound.room)
				if run.other_id.is_empty():
					return null
			if run.act in [&"charge", &"surround", &"spring_out"] and run.spot.is_finite():
				body.face_toward(run.spot)
			run.from = body.global_position
			for earlier: Run in _takes:
				if earlier.act == run.act:
					run.index += 1
		&"slash", &"thrust", &"ward_flame":
			for moving: Run in _runs:
				if moving.id == id and moving.walks:
					run.elapsed = -_way_left(moving) / SceneStage.walk_speed()
			if place.is_finite() and run.elapsed >= 0.0:
				body.face_toward(place)
		&"face":
			if place.is_finite():
				body.face_toward(place)
		&"bow", &"reach", &"push", &"warn":
			if place.is_finite():
				body.face_toward(place)
		&"punch":
			# No place given: the empty air is across the screen (seen from the side: at the camera a
			# blow is foreshortened to nothing), on the side the player does not stand on. The map
			# direction of the screen's right is the one the player's own steps go by, whichever
			# side the view looks from.
			if not place.is_finite() and not arm_out:
				var across: Vector2 = Vector2.RIGHT if _map.player_body == null else _map.player_body.movement_basis.x.normalized()
				if across == Vector2.ZERO:
					across = Vector2.RIGHT
				if id != _player_id() and _map.player_body != null and across.dot(body.global_position - _map.player_body.global_position) < 0.0:
					across = -across
				place = body.global_position + across * 64.0
			if place.is_finite() and not place.is_equal_approx(body.global_position):
				body.face_toward(place)
			# One whose arm is out already stays so: the blow is not struck again.
			if arm_out and action.hold:
				run.pose = POSE_PUNCH
		&"stumble":
			# No place given: the way it faces (its weight was going there already).
			var away: Vector2 = (body.global_position - place).normalized() if place.is_finite() else body.facing.normalized()
			if away == Vector2.ZERO:
				away = body.facing.normalized()
			if arm_out:
				run.pose = POSE_PUNCH
			run.from = body.global_position
			run.to = body.global_position + away * SceneStage.stumble_px()
			# Where it comes to it stays (no walk back: it was pushed there).
			if not MapPlacementValidator.is_valid_character_position(_map, _zone_of(id), run.to):
				run.to = run.from
			body.facing_held = true
		&"walk":
			var to: Vector2 = _beside(action.place, bound.room, place, body)
			if not _walk(run, body, to):
				return null
			if action.stay:
				_homes.erase(id)
		&"enter":
			var to: Vector2 = _entering.get(id, Vector2.INF)
			_entering.erase(id)
			if not to.is_finite() or not _walk(run, body, to, false):
				if to.is_finite():
					body.global_position = to
					body.placed()
				return null
		&"exit":
			# A departure already shown on the preceding line needs no second walk.
			if _unseen.has(id):
				return null
			if not _walk(run, body, place, false):
				# No way there: it is gone where it stands.
				_leaving.erase(id)
				_gone(id)
				return null
		&"emerge":
			_unseen.erase(id)
		&"rise":
			run.pose = _held.get(id, &"")
			if not run.pose in [POSE_KNEEL, POSE_FALL]:
				return null
		&"sheathe":
			if _held.get(id, &"") != POSE_GUARD:
				return null
			_held.erase(id)
		&"startle":
			_hops[id] = int(_hops.get(id, 0)) + 1
		&"cart_in", &"cart_out":
			# Two escorts can share a definition. Bind the other instance.
			run.other_id = _person(action.place, bound.room, id)
			if run.other_id.is_empty():
				return null
			_unseen.erase(id)
			_unseen.erase(run.other_id)
			_directed[run.other_id] = true
		&"hand", &"toss", &"embrace", &"pierce", &"channel", &"unroll", &"grip_hilt", &"bar_road", &"shove_barrow":
			if run.act in [&"bar_road", &"shove_barrow"] and place.is_finite():
				body.face_toward(place)
			run.other_id = _person(action.place, bound.room)
			var other: WorldCharacterBody2D = _body(run.other_id)
			if other == null:
				return null
			_directed[run.other_id] = true
		&"step_back":
			var away: Vector2 = place
			if not away.is_finite():
				var facing: Node2D = _map.npc_life.scene_focus_body() if id == _player_id() else _map.player_body
				away = facing.global_position if facing != null else Vector2.INF
			var back: Vector2 = (body.global_position - away).normalized() if away.is_finite() else -body.facing
			if back == Vector2.ZERO:
				back = -body.facing
			run.from = body.global_position
			run.to = body.global_position + back * SceneStage.step_back_px()
			if not MapPlacementValidator.is_valid_character_position(_map, _zone_of(id), run.to):
				run.to = run.from
			elif id != _player_id():
				_remember_home(id, body)
			# It steps back looking where it looked.
			if away.is_finite():
				body.face_toward(away)
			body.facing_held = true
	match run.act:
		&"cart_in":
			parked = run
		&"set_table", &"unroll":
			table = run
		&"grip_hilt":
			hilt = run
		&"bar_road":
			roadblock = run
		&"lay_sword":
			sword = run
		&"open_ranks", &"dismiss_ranks":
			run.from = body.global_position
			if run.act == &"open_ranks":
				receiving = run
			else:
				dismissal = run
		&"unpack_book", &"chant", &"part_gate", &"file_out", &"welcome":
			reading = run
		&"ward_flame":
			mantle = run
	_latest[run.act] = run
	_takes.append(run)
	if run.seconds <= 0.0 and not run.walks:
		_runs.append(run)
		_end_run(run, true)
		return run
	_runs.append(run)
	return run


## `run` walks `body` to `to` over the map's walkable ground; false when no way leads there.
## `home`: it goes back where it stood when the scene is over.
func _walk(run: Run, body: WorldCharacterBody2D, to: Vector2, home: bool = true) -> bool:
	if not to.is_finite():
		return false
	var path: PackedVector2Array = _map.npc_life.npc_walker().path_across(body, to)
	if path.is_empty():
		return false
	if home and run.id != _player_id():
		_remember_home(run.id, body)
	# A room move or a stroll under way gives way to the scene's walk.
	_map.npc_life.npc_walker().cancel(run.id)
	run.path = path
	run.walks = true
	# Through people, as any walker goes; its presence (who it notices) is left alone.
	if body is WorldNpcBody2D:
		(body as WorldNpcBody2D).set_passing(true)
	return true


## Where `id` goes back to: where it stands now, or where the walk it is on would have ended (a
## walk home from the last scene, a room move).
func _remember_home(id: StringName, body: WorldCharacterBody2D) -> void:
	if not _homes.has(id):
		_homes[id] = [_map.npc_life.npc_walker().rest_position(id, body), body.facing]


func _advance_run(run: Run, delta: float) -> void:
	var body: WorldCharacterBody2D = _body(run.id)
	if body == null:
		# Nobody to move any more: the action is over, and one who was leaving by it has left.
		_end_run(run, true)
		return
	if run.elapsed < 0.0 and run.elapsed + delta >= 0.0 and run.spot.is_finite():
		body.face_toward(run.spot)
	run.elapsed += delta
	if not run.fx.is_empty() and run.progress() >= 0.52:
		_play_effect(run.fx)
		run.fx = ""
	if run.walks:
		var budget: float = SceneStage.walk_speed() * delta
		while not run.path.is_empty() and budget > 0.0:
			var step: float = body.global_position.distance_to(run.path[0])
			if step <= budget:
				body.global_position = run.path[0]
				budget -= step
				run.path.remove_at(0)
			else:
				body.global_position = body.global_position.move_toward(run.path[0], budget)
				budget = 0.0
		if run.path.is_empty():
			_end_run(run, false)
		return
	if run.act == &"step_back" and run.from.is_finite():
		body.global_position = run.from.lerp(run.to, smoothstep(0.0, 1.0, run.progress()))
	# Its feet go when it can hang there no longer; the rest is finding its balance where it came to.
	if run.act == &"stumble" and run.from.is_finite():
		var times: Array[float] = SceneStage.stumble_times()
		var gone: float = clampf((run.progress() - times[1]) / (times[2] - times[1]), 0.0, 1.0)
		body.global_position = run.from.lerp(run.to, gone if SceneStage.stumble_hops() > 0 else smoothstep(0.0, 1.0, gone))
		# Each hop begins as its share of the way does.
		while run.hopped < SceneStage.stumble_hops() and run.progress() > times[1] and gone >= float(run.hopped) / float(SceneStage.stumble_hops()):
			run.hopped += 1
			_hops[run.id] = int(_hops.get(run.id, 0)) + 1
	if run.elapsed >= run.seconds:
		_end_run(run, false)


## `run` is over: its body where the action ends, the pose it leaves kept, who left gone.
## `at_once`: it was taken to its end (a press, a cut).
func _end_run(run: Run, at_once: bool) -> void:
	_runs.erase(run)
	_play_effect(run.fx)
	run.fx = ""
	run.elapsed = maxf(run.elapsed, run.seconds)
	var body: WorldCharacterBody2D = _body(run.id)
	if body != null:
		if run.walks:
			if not run.path.is_empty():
				body.global_position = run.path[run.path.size() - 1]
				run.path = PackedVector2Array()
				if at_once:
					body.placed()
			if body is WorldNpcBody2D:
				(body as WorldNpcBody2D).set_passing(false)
			if run.act == &"walk" and run.action.stay:
				_stays(run.id, body)
		if run.act in [&"step_back", &"stumble"] and run.to.is_finite():
			body.global_position = run.to
			# No walk to turn by: it still looks at what it backed from.
			body.forget_step()
			body.facing_held = false
	match run.act:
		&"vault":
			carried = null
			suspended_item = &""
			_unseen[run.id] = true
		&"cart_out":
			parked = null
			_unseen[run.other_id] = true
			_unseen[run.id] = true
		&"leap_out":
			_unseen[run.id] = true
		&"kneel", &"sit_up":
			_held[run.id] = run.act
		&"fall":
			_held[run.id] = POSE_FALL
		&"draw", &"shove_barrow":
			_held[run.id] = POSE_GUARD
		&"rise":
			_held.erase(run.id)
		&"reach":
			if run.action.hold:
				_held[run.id] = POSE_REACH
		&"punch":
			if run.action.hold:
				_held[run.id] = POSE_PUNCH
		&"shiver":
			if run.action.hold:
				_held[run.id] = POSE_SHIVER
	if run.leaves:
		_leaving.erase(run.id)
		_gone(run.id)


## One who walked somewhere to stay is there by the map's own books: its room is the one it
## stands in.
func _stays(id: StringName, body: WorldCharacterBody2D) -> void:
	var npc: NpcRuntimeState = _map.npcs.find_resident_npc(id)
	if npc == null:
		return
	for zone: WorldPhysicalZoneArea2D in _map.physical_zones():
		if zone.contains_center(body.global_position):
			if zone.zone_id != npc.world_location().zone_id:
				npc.set_world_location(_map.location_for_zone(zone.zone_id))
			return


func _gone(id: StringName) -> void:
	var npc: NpcRuntimeState = _map.npcs.find_resident_npc(id)
	if npc != null:
		# Where it walked in the scene was the picture's: it leaves from where the rule had it (the
		# spot the save keeps for one gone, as with the scene untold; 过场演出 房间动作).
		var body: WorldCharacterBody2D = _body(id)
		if body != null and _homes.has(id):
			body.global_position = _homes[id][0]
			body.facing = _homes[id][1]
			body.placed()
		_map.npcs.leave_for_good(npc)
	if carried != null and carried.id == id:
		carried = null
	_held.erase(id)
	_homes.erase(id)
	_unseen.erase(id)
	_entering.erase(id)


## [pose, how far into it] of `id` now.
func _pose(id: StringName) -> Array:
	for run: Run in _runs:
		var t: float = run.progress()
		if run.id == id:
			match run.act:
				&"bow":
					return [POSE_BOW, _bell(t)]
				&"kneel", &"sit_up":
					return [run.act, smoothstep(0.0, 1.0, t)]
				&"fall":
					return [POSE_FALL, t]
				&"draw":
					return [POSE_GUARD, 1.0]
				&"rise":
					return [run.pose, 1.0 - smoothstep(0.0, 1.0, t)]
				&"reach":
					return [POSE_REACH, smoothstep(0.0, 0.2, t) if run.action.hold else _bell(t)]
				&"punch":
					if run.pose == POSE_PUNCH:
						return [POSE_PUNCH, 1.0]
					return [POSE_PUNCH, smoothstep(0.0, 0.3, t) if run.action.hold else _bell(t)]
				&"push":
					return [POSE_GIVE, _bell(t)]
				&"stumble":
					# As it stood until the hand is there (an arm left out is out still); then thrown
					# forward at once — a jolt, out of an arm held out — and gathered up again.
					var times: Array[float] = SceneStage.stumble_times()
					if t < times[0]:
						return [run.pose, 0.0 if run.pose.is_empty() else 1.0]
					var into: float = 1.0 if run.pose == POSE_PUNCH else smoothstep(times[0], times[0] + 0.08, t)
					return [POSE_STUMBLE, into * (1.0 - smoothstep(times[3], 1.0, t))]
				&"hand", &"toss":
					return [POSE_GIVE, _bell(clampf(t / maxf(0.001, float(SceneStage.part("flight").get("to", 0.8))), 0.0, 1.0))]
		elif run.other_id == id and run.act in [&"hand", &"toss"]:
			var from: float = float(SceneStage.part("flight").get("from", 0.3))
			return [POSE_CATCH, _bell(clampf((t - from) / maxf(0.001, 1.0 - from), 0.0, 1.0))]
	var kept: StringName = _held.get(id, &"")
	# Out of any scene, one in a mood that holds a pose stands so (NpcMood.pose).
	if kept.is_empty() and not _map.npc_life.scene_running():
		kept = mood_pose(_map.npcs.find_resident_npc(id))
	return [&"" if kept == POSE_SHIVER else kept, 1.0 if not kept.is_empty() else 0.0]


## Up over the first quarter, held, down over the last.
static func _bell(t: float) -> float:
	return smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.75, 1.0, t))


func _way_left(run: Run) -> float:
	var body: WorldCharacterBody2D = _body(run.id)
	if body == null or run.path.is_empty():
		return 0.0
	var way: float = body.global_position.distance_to(run.path[0])
	for index: int in range(1, run.path.size()):
		way += run.path[index - 1].distance_to(run.path[index])
	return way


# --- who and where ---


func _player_id() -> StringName:
	return &"" if _map.player_runtime() == null else _map.player_runtime().character_id


func _body(id: StringName) -> WorldCharacterBody2D:
	if id.is_empty():
		return null
	if id == _player_id():
		return _map.player_body
	var body: WorldCharacterBody2D = _map.npcs.runtime_body_for_character(id)
	return body if body != null and is_instance_valid(body) else null


func _zone_of(id: StringName) -> StringName:
	if id == _player_id():
		return _map.player_runtime().world_location().zone_id
	var npc: NpcRuntimeState = _map.npcs.find_resident_npc(id)
	return &"" if npc == null else npc.world_location().zone_id


## The character a place names (the player, or the first of an NPC definition in `room`); &"".
func _person(place: StringName, room: StringName, except_id: StringName = &"") -> StringName:
	if place == SceneCue.PLAYER:
		return _player_id()
	var npc: NpcRuntimeState = null if place.is_empty() else _map.npcs.first_npc_in_zone(place, room, false, &"", true, except_id)
	return &"" if npc == null else npc.character_id


## Where a place is on this map: the player, one of an NPC definition standing in `room`, a
## door's doorway, a spawn point's marker, a landmark; INF when it names nothing here.
func _spot(place: StringName, room: StringName) -> Vector2:
	if place.is_empty():
		return Vector2.INF
	var person: WorldCharacterBody2D = _body(_person(place, room))
	if person != null:
		return person.global_position
	var door: WorldDoor = _map.door(place)
	if door != null and door.wall_shape() != null:
		return door.wall_shape().global_position
	var marker: WorldSpawnMarker2D = _map.resolve_spawn_marker(place)
	if marker != null:
		return marker.global_position
	var landmark: WorldLandmarkArea2D = _map.landmark_areas.get(place)
	return landmark.global_position if landmark != null and is_instance_valid(landmark) else Vector2.INF


## Where a walk to `place` ends: beside a person (a free spot by them), else the spot itself —
## unless someone stands on that spot (the player at the thing they touched): then beside them.
func _beside(place: StringName, room: StringName, spot: Vector2, body: WorldCharacterBody2D) -> Vector2:
	if not spot.is_finite():
		return spot
	if _person(place, room).is_empty():
		var taken: Vector2 = _stood_on(spot, body)
		if not taken.is_finite():
			return spot
		spot = taken
	var location: WorldLocationState = _map.location_for_zone(room)
	if location == null:
		return spot
	# The side it comes from first: it stops short of them, not behind them.
	var toward: Vector2 = (body.global_position - spot).normalized()
	for distance: int in BESIDE:
		var near: Vector2 = spot + toward * distance
		if MapPlacementValidator.is_valid_character_position(_map, room, near):
			return near.round()
	return _map.floor_items.at_feet(location, spot, false, BESIDE)


## Where the one standing on `spot` stands (closer than a body's width to it; not `body` itself);
## INF when the spot is free. Only someone seen stands there: the body of one absent, dead, gone or
## not yet risen waits hidden on its own spawn point, which is where others are sent to stand.
func _stood_on(spot: Vector2, body: WorldCharacterBody2D) -> Vector2:
	for other: WorldCharacterBody2D in _map.npcs.character_bodies():
		if other != body and is_instance_valid(other) and other.is_inside_tree() and other.visible and other.global_position.distance_to(spot) < STOOD_ON:
			return other.global_position
	return Vector2.INF


## The spot nearest `spot` a body may stand on (a doorway's own cell is in its wall).
func _stand_near(spot: Vector2) -> Vector2:
	if not spot.is_finite():
		return Vector2.INF
	return _map.npc_life.npc_walker().stand_near(spot)
