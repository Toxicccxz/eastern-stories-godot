class_name KnockService
extends WorldService

## Native (京师·门; DECISIONS「叩门」): a shut door answers. ES2 has nothing here: a door the player
## cannot go through says nothing, so a town's houses and shut shops are scenery. The context
## button knocks; whoever is behind the door answers by the kind of house and the hour
## (DoorAnswerTable, the door's own answers first), the same wording all through one phase of the
## day, and a second knock in that phase gets the table's `again_say`. A knock decides nothing,
## costs nothing and saves nothing. A door with a keeper (a street counter's, home for the night)
## is there to knock at only while they are indoors (WorldService.keeper_allows()); an answer that
## `serves` opens the keeper's shop page through the door (the 药铺 at night).

## The phase of the day this door last answered in; &"" not yet (this visit of the map).
var _answered_phase: StringName = &""
var last_line: String = ""


func reset_answer() -> void:
	_answered_phase = &""


func verb() -> String:
	# TRANSLATORS: native (DECISIONS「叩门」): the verb on a shut door's button (人家 · 叩门).
	return tr("叩门")


func interact() -> void:
	if not in_reach() or map.session == null:
		return
	var phase_id: StringName = map.session.day_phase_id()
	var table: DoorAnswerTable = GameContent.catalog().door_answers(definition.knock.answers_id)
	var holds: Callable = map.session.quest_condition_test()
	var answer: DoorAnswerTable.Answer = DoorAnswerTable.pick(definition.knock.own, phase_id, holds)
	if answer == null and table != null:
		answer = DoorAnswerTable.pick(table.answers, phase_id, holds)
	var serves: bool = answer != null and answer.serves
	if answer == null or (_answered_phase == phase_id and not serves):
		last_line = "" if table == null else tr(table.again_say)
	else:
		last_line = tr(DoorAnswerTable.line(answer, service_id(), phase_id))
	_answered_phase = phase_id
	if not last_line.is_empty():
		map.session.shared_ui().append_log_lines([last_line])
	if serves:
		_serve()


## The keeper's shop page, through the door.
func _serve() -> void:
	var npc: NpcRuntimeState = keeper()
	if npc == null:
		return
	for service: WorldService in map.service_nodes:
		var vendor: VendorService = service as VendorService
		if vendor != null and vendor.npc == npc:
			vendor.through = self
			vendor.interact()
			return
