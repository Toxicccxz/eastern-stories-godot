class_name ExertContext
extends RefCounted

## What an exert function file's exert(me, me) works on: the character, its
## query_skill("force"), whether it is fighting and its busy state. The function
## writes its lines here (write(), message_vision() as the character sees it), or
## sets its notify_fail() line and returns false. A message_vision() line also goes
## to `vision_lines` as the others in the room read it ($N is `actor_id`): an NPC's
## exert is seen, not read.
var character: CharacterState
var numbers: Dictionary = {}
var force_level: int
var is_fighting: bool
var busy: ActionBusyState
var actor_id: StringName
var lines: Array[ColoredLine] = []
var vision_lines: Array[VisionLine] = []
var fail_line: String = ""
## MudOS random(n) (n <= 0 gives 0 without a draw); none draws 0.
var random: Callable
## all_inventory(environment(me)) without me: the others in the room, the fight's
## and the bystanders' (roar.c), each with its fight and whether it is living().
var room: Array[SpecialSide] = []
## me->unconcious() (powerfade.c in a fight): set when the file knocked its user out.
var fainted: bool = false
## A landed interruption names its actual victim, including a picked target.
var interrupt_target: StringName
## Those the file had kill_ob() me (roar.c), in the room's order.
var killers: Array[StringName] = []
## std/sserver.c offensive_target(me) for the files that aim at an enemy (chillgaze.c),
## or the target the command named: returns a SpecialSide (SpecialContext.offensive_target()
## or target_or_offensive()); none: no target.
var offensive: Callable
## The one `exert <function> <target>` names (lifeheal.c), its name as the character
## reads it in `target_name`; null when the command names none.
var target: SpecialSide
var target_name: String = ""
## (character_id) -> String: another's name as the character reads it, for the lines it
## reads ($n of vision_at(), $N of vision_by()); none leaves it out (an NPC's lines are
## seen through `vision_lines`).
var name_of: Callable


func _init(
	p_character: CharacterState, p_force_level: int, p_is_fighting: bool, p_busy: ActionBusyState,
	p_actor_id: StringName = &"", p_random: Callable = Callable(), p_room: Array[SpecialSide] = [],
) -> void:
	character = p_character
	force_level = p_force_level
	is_fighting = p_is_fighting
	busy = p_busy
	actor_id = p_actor_id
	random = p_random
	room = p_room


## message_vision(template, me): the line as the character reads it ($N is 你) and
## as everyone else does.
func vision(template: String, color: StringName = ColoredLine.PLAIN) -> void:
	lines.append(ColoredLine.new(MessageGrammar.capitalize(ExertFunction._as_actor(template)), color))
	vision_lines.append(VisionLine.new(template, actor_id, &"", color))


## random(n) as the file draws it.
func legacy_random(n: int) -> int:
	return random.call(n) if random.is_valid() and n > 0 else 0


## offensive_target(me), or null.
func pick_offensive_target() -> SpecialSide:
	return offensive.call() as SpecialSide if offensive.is_valid() else null


## message_vision(template, me, target): $N the character, $n `target`. As the character
## reads it, $N is 你 and $n `target_name` (its short() as shown).
func vision_at(target: SpecialSide, template: String, color: StringName = ColoredLine.PLAIN, target_name: String = "") -> void:
	var text: String = ExertFunction._as_actor(template, _role(target)).replace("$n", _name(target, target_name))
	lines.append(ColoredLine.new(MessageGrammar.capitalize(text), color))
	vision_lines.append(VisionLine.new(template, actor_id, target.character_id, color))


## message_vision(template, target, me): $N is `target`, $n the character (你 as it reads it).
func vision_by(target: SpecialSide, template: String, color: StringName = ColoredLine.PLAIN, target_name: String = "") -> void:
	var text: String = MessageGrammar.resolve(ExertFunction._t(template), _role(target), MessageGrammar.you())
	# TRANSLATORS: message_vision(): the character an exert line names as its $n.
	lines.append(ColoredLine.new(MessageGrammar.capitalize(text.replace("$N", _name(target, target_name)).replace("$n", ExertFunction._t("你"))), color))
	vision_lines.append(VisionLine.new(template, target.character_id, actor_id, color))


static func _role(target: SpecialSide) -> MessageGrammar.Role:
	return MessageGrammar.other(&"" if target == null or target.state == null else target.state.gender)


func _name(target: SpecialSide, target_name: String) -> String:
	if not target_name.is_empty() or not name_of.is_valid() or target == null:
		return target_name
	return String(name_of.call(target.character_id))
