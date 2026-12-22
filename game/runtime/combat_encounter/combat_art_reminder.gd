class_name CombatArtReminder
extends RefCounted

## The two names of a lesson share its cost. The preference follows the actual
## button, as do its cooldown and the room's restrictions. Never issue an order.
const ROAR: StringName = &"focused_roar"
const IMAGE: StringName = &"afterimage"

## A play preference like the stance, not a quest flag.
static var muted: Dictionary[StringName, bool] = {}


static func supports(id: StringName) -> bool:
	var move: PerformFunction = SpecialFunctions.perform(id)
	return id == ROAR or id == IMAGE or (move != null and not move.reminder_skill.is_empty() and move.cross_weapon_art.is_empty())


static func set_enabled(id: StringName, on: bool) -> void:
	if on:
		muted.erase(id)
	elif supports(id):
		muted[id] = true


## `threat`: the target announces a special or its next move is a heavy the player recognises (束啸
## answers either). `for_shadow`: that move is a heavy the shadow of 留形 would take.
static func available(scheduler: CombatEncounterScheduler, read: CombatEncounterRead, player: CombatSliceCharacterBinding, target: StringName, threat: bool, for_shadow: bool) -> StringName:
	var state: CharacterState = player.state
	if player.busy.is_busy() or target.is_empty() or not scheduler.can_target(player.character_id, target, read.bindings()):
		return &""
	var catalog: ContentCatalog = GameContent.catalog()
	if threat:
		if not muted.has(ROAR) and ExertService.offered(state, catalog, true).has(ROAR):
			var cost: Dictionary = catalog.skill(&"celestial").exert_numbers[ROAR]
			if state.recovery.inner_force.current >= cost["force"] and state.vitality.current > RoarExertFunction.KEE_COST:
				var roar: StringName = CombatExertTacticalPolicy.action_id_for(ROAR)
				if _ready(scheduler, read, roar, CombatTacticalRequest.Category.INTERNAL_FORCE):
					return roar
	if for_shadow and not muted.has(IMAGE) and CastService.offered(state, catalog).has(IMAGE) and not scheduler.has_image(player.character_id):
		var cost: Dictionary = catalog.skill(AfterimageSpell.SKILL).cast_numbers[IMAGE]
		if state.recovery.mana.current >= cost["mana"] and state.spirit.current >= cost["sen"]:
			var image: StringName = CombatCastTacticalPolicy.action_id_for(IMAGE)
			if _ready(scheduler, read, image, CombatTacticalRequest.Category.SPELL):
				return image
	for id: StringName in PerformService.offered(state, catalog):
		if not supports(id) or muted.has(id):
			continue
		var move: PerformFunction = SpecialFunctions.perform(id)
		if state.recovery.inner_force.current < catalog.skill(move.reminder_skill).perform_number(move.reminder_rule, "force"):
			continue
		if move.holds_till_blow or move.earns_on_next_blow:
			var opposing: CombatRoundBeats = read.beats_now(target)
			if opposing == null or not opposing.has_beats():
				continue
		var order: StringName = CombatPerformTacticalPolicy.action_id_for(id)
		if _ready(scheduler, read, order, CombatTacticalRequest.Category.MARTIAL_SPECIAL):
			return order
	return &""


static func _ready(scheduler: CombatEncounterScheduler, read: CombatEncounterRead, order: StringName, category: int) -> bool:
	var tactical: CombatTacticalRuntime = scheduler.player_tactics()
	if tactical == null or not tactical.can_order(order, scheduler.player_id()) or tactical.cooldown_left(order) > 0:
		return false
	var key: StringName = CombatEncounterScheduler.cost_key_of(category, order)
	return scheduler.unaffordable_action_reason(key, read.bindings(), order).is_empty()
