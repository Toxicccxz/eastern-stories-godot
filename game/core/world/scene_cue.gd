class_name SceneCue
extends RefCounted

## Native (过场演出 B; DECISIONS「过场动作」): what a scene's step shows besides its words — who does
## what (`do`), how the camera frames it (`shot`) and a 主线场面 played with it (`fx`). Any step
## of a ScriptedAct may carry them; the step's rule (its line, its gift, its mark, who comes and
## who leaves) is settled as ever. Words only: the map's staging (WorldMapStaging) moves the
## bodies and the view shows the poses; with the feel's scene_action_ms at 0 none of it is read.
##
## `do`: one action or a list. An action is a word alone ("kneel") or a record
## {act, who?, <place>?, item?, stay?, hold?}:
## - `who`: who does it — left out, the step's own NPC (the one speaking; the one who comes,
##   leaves or is summoned on those steps); "player"; or an NPC definition standing in the room.
## - a place is "player", an NPC definition (where one of them stands), a door of the map (its
##   doorway), a spawn point of the map (a marker) or a landmark of the map (the thing looked at:
##   the 封坛, the 旋风; 过场演出 房间动作).
## The words (WORDS):
## - face {toward}: turns to a place.
## - walk {to, stay?}: walks to a place (beside a person); back where it stood when the scene is
##   over unless `stay`.
## - bow {toward?}; kneel; rise (up from kneeling or lying); draw / sheathe (its weapon);
##   startle; shiver {hold?}; reach {toward?, hold?} (both hands out, feeling for something);
##   fall (down on its back, until `rise`).
## - sit_up: one lying on a mat sits up for the rest of the scene.
## - embrace {to, as?}: gather someone close, optionally touch a cheek, then let go.
## - fumble {as}: lose one's grip on a small prop. brandish {item}: raise an item before a toss.
## - cart_in / cart_out {toward, as?}: lead a cart with a second escort.
## - stay_block: hold the block back. seal_letter {as?}: write, fold, press the seal.
## - set_table: set up for a presentation. unroll {item, copy, to, as?}: open two documents side by side before someone.
## - leap_out {to}: spring out of sight above a place. charge {from}: rush in as a group.
## - grip_hilt {toward}: watch someone, hand on sword. surround {toward}: draw and close in.
## - bar_road and shove_barrow {toward}: block the way and push the cart aside. spring_out
##   {toward}: a summoned group leaps from cover. lay_sword: unbuckle a sword and leave it.
## - escort_out and cloak_out on a leave: under guard or in a cloak.
## - lead_children {by} on a leave: take the children home hand in hand.
## - close_journal / flinch_seated / show_key {toward}: receive a visitor and stand to guide them.
## - gather_watch / dim_ice / answer_watch / wheel_blade: watch the failing light, then reveal the sword.
## - open_ranks / dismiss_ranks {toward}: make way for one approaching the
##   speaker, or file out through the entrance, leaving the aisle clear.
## - unpack_book, chant, part_gate, file_out and welcome {toward}: read at a gate and receive
##   those who come through it.
## - dragon_sweep {as}: dragons rise to watch or sweep the ambushers into a rift.
## - ward_flame {item, toward}: spread a garment against a blast. burn_mantle: it burns to ash.
## - pierce {toward}: run a sword through a person from behind. channel {toward}: tend a wound.
## - hand / toss {item, to}: a small thing goes from its hand to another's — straight, or in an arc.
## - surface {toward}: cut from the witness to a figure rising from the water. hold_sword / give_order {toward}:
##   keep the sword down. wheel_round / press_in {toward}: the named watchers turn and close in.
## - press_list / turn_list {toward}: hold a folded sheet under a cup, turn it over.
##   name_list {as}: reveal the name only as it is read out.
## - escort_kin / follow_sheathed {toward}, grip_token, shelter_kin and return_together:
##   lead someone in, step between them and their judge, and lead them away.
## - set_staff {toward}, prostrate and open_eyes: a pupil's petition and the master's answer.
## - greet_at_altar / rise_at_altar {toward}: address the one seated at an altar, stand to answer.
## - press_armrest {toward}: walk to the chair and claim it with one hand before a witness.
## - guide_wrist / rest_shield / watch_lesson {toward}: lower a pupil's blade,
##   put a shield down to copy the stroke, watch from a distance.
## - drop_bundle / whittle / lift_arm {toward}: put down a load, or try the injured arm.
## - survey_lane / lift_wineskin {toward}: look around, unfasten a flask and offer it.
## - cross_sill / still_brush / raise_tea / approach_desk {toward}: hesitate at the threshold,
##   pause in writing, watch over a bowl, come the rest of the way into the room.
## - offer_leaf {toward, item} / hush_chant / lower_beads {toward}: lay down a leaf,
##   look up together, let the last bead fall still.
## - muster_guard / unroll_decree / read_decree / pause_decree {as} / close_decree:
##   a rank stands to attention, a silk scroll opens and the reader falters at a name.
## - conceal: out of sight until the next action. carry {item}: lift it in both hands.
##   snatch {from, item}: plunge down and wrest it away. vault {to, item}: spring away,
##   shedding a different thing the act has dropped. chase {by}: rush out on the call to go.
## - warn {toward}: put a hand up. slash / thrust {toward?}: a sword cut / downward stab.
## - step_back {from?}: a step away from a place (left out: from the player; the player, from
##   whoever speaks).
## - punch {toward?, hold?} (练功 五; DECISIONS「小师弟」): a blow at the empty air, the arm straight
##   out and the body gone after it (no place given: across the screen, seen from the side, on the
##   side the player does not stand on — the empty air).
##   With `hold` the arm stays out until that one's next action (to stay so after the scene, the
##   step puts the NPC in a mood with that pose: NpcMood.pose).
## - push {toward}: one hand out against someone standing by, and back.
## - stumble {from?}: half a step lurched away from a place (left out: the way it faces — its
##   weight was going there), the arms flung out, then standing again — looking where it looked.
## - on a `comes` step: enter {from} (walks in from a door or a point, not put beside the player).
## - on a `leave` step: exit {by} (walks to a door or a point, then is gone); dissolve (thins away
##   where it stands).
## - on a `summon` or `comes` step: emerge (rises out of the ground where it comes).
## - emerge and dissolve take {as}: one of the word's `looks` in scene_stage.json (set down or
##   carried off by the wind, a light going out); left out, the plain one (out of the ground,
##   black smoke).
## The player does only PLAYER_WORDS (they face whoever speaks by themselves).
## On a line nobody speaks (a room's own scene before any `by`: DECISIONS「房间动作当过场」) an action
## says `who`, and a `near` or `two` shot frames the player in the speaker's place.
##
## `shot`: "near" (pushed in on the speaker), "wide" (the whole room), {two: who} (the speaker and
## another, both in the picture) or {look: place} (the camera goes to a thing or a spot). Left
## out: the camera follows whoever speaks, as before.
##
## `fx`: a scene of story_fx.json, played now (its own trigger then stays quiet: once).

const PLAYER: StringName = &"player"

## Each word: `place` the key its place is written under ("" none), `needs` whether it must be
## there, `item` whether it carries a thing, `as` an optional look (`prop` requires one),
## `stay` / `hold` whether it may say so, `on` the step
## kinds it belongs to ([] any), `person` whether its place must be someone (not a door or a spot).
const WORDS: Dictionary[StringName, Dictionary] = {
	&"face": {"place": "toward", "needs": true},
	&"walk": {"place": "to", "needs": true, "stay": true},
	&"bow": {"place": "toward"},
	&"kneel": {},
	&"sit_up": {},
	&"rise": {},
	&"draw": {},
	&"sheathe": {},
	&"startle": {},
	&"shiver": {"hold": true},
	&"reach": {"place": "toward", "hold": true},
	&"fall": {},
	&"embrace": {"place": "to", "needs": true, "person": true, "as": true},
	&"pierce": {"place": "toward", "needs": true, "person": true},
	&"channel": {"place": "toward", "needs": true, "person": true},
	&"fumble": {"prop": true},
	&"brandish": {"item": true},
	&"cart_in": {"place": "toward", "needs": true, "person": true, "as": true},
	&"cart_out": {"place": "toward", "needs": true, "person": true},
	&"stay_block": {},
	&"seal_letter": {"as": true},
	&"set_table": {},
	&"unroll": {"place": "to", "needs": true, "person": true, "item": true, "copy": true, "as": true},
	&"leap_out": {"place": "to", "needs": true},
	&"charge": {"place": "from", "needs": true, "on": ["summon"]},
	&"grip_hilt": {"place": "toward", "needs": true, "person": true},
	&"surround": {"place": "toward", "needs": true, "person": true, "on": ["summon"]},
	&"bar_road": {"place": "toward", "needs": true, "person": true},
	&"shove_barrow": {"place": "toward", "needs": true, "person": true},
	&"spring_out": {"place": "toward", "needs": true, "person": true, "on": ["summon"]},
	&"lay_sword": {},
	&"lead_children": {"place": "by", "needs": true, "on": ["leave"]},
	&"close_journal": {"place": "toward", "needs": true, "person": true},
	&"flinch_seated": {"place": "toward", "needs": true, "person": true},
	&"show_key": {"place": "toward", "needs": true, "person": true},
	&"gather_watch": {},
	&"dim_ice": {},
	&"answer_watch": {},
	&"wheel_blade": {},
	&"escort_out": {"on": ["leave"]},
	&"cloak_out": {"on": ["leave"]},
	&"open_ranks": {"place": "toward", "needs": true},
	&"dismiss_ranks": {"place": "toward", "needs": true},
	&"unpack_book": {"place": "toward", "needs": true},
	&"chant": {"place": "toward", "needs": true},
	&"part_gate": {"place": "toward", "needs": true},
	&"file_out": {"place": "toward", "needs": true},
	&"welcome": {"place": "toward", "needs": true},
	&"dragon_sweep": {"prop": true},
	&"ward_flame": {"place": "toward", "needs": true, "item": true, "as": true},
	&"burn_mantle": {},
	&"surface": {"place": "toward", "needs": true, "person": true},
	&"hold_sword": {"place": "toward", "needs": true, "person": true, "as": true},
	&"give_order": {"place": "toward", "needs": true, "person": true},
	&"wheel_round": {"place": "toward", "needs": true, "person": true},
	&"press_in": {"place": "toward", "needs": true, "person": true},
	&"press_list": {"place": "toward", "needs": true, "person": true},
	&"turn_list": {"place": "toward", "needs": true, "person": true},
	&"name_list": {"prop": true},
	&"escort_kin": {"place": "toward", "needs": true, "person": true},
	&"follow_sheathed": {"place": "toward", "needs": true, "person": true},
	&"grip_token": {},
	&"shelter_kin": {},
	&"return_together": {},
	&"set_staff": {"place": "toward", "needs": true, "person": true},
	&"prostrate": {},
	&"open_eyes": {},
	&"greet_at_altar": {"place": "toward", "needs": true, "person": true},
	&"rise_at_altar": {"place": "toward", "needs": true, "person": true},
	&"press_armrest": {"place": "toward", "needs": true, "person": true},
	&"guide_wrist": {"place": "toward", "needs": true, "person": true},
	&"rest_shield": {"place": "toward", "needs": true, "person": true},
	&"watch_lesson": {"place": "toward", "needs": true, "person": true},
	&"drop_bundle": {"place": "toward", "needs": true, "person": true},
	&"whittle": {"place": "toward", "needs": true, "person": true},
	&"lift_arm": {"place": "toward", "needs": true, "person": true},
	&"survey_lane": {"place": "toward", "needs": true, "person": true},
	&"lift_wineskin": {"place": "toward", "needs": true, "person": true},
	&"cross_sill": {"place": "toward", "needs": true, "person": true},
	&"still_brush": {"place": "toward", "needs": true, "person": true},
	&"raise_tea": {"place": "toward", "needs": true, "person": true},
	&"approach_desk": {"place": "toward", "needs": true, "person": true},
	&"offer_leaf": {"place": "toward", "needs": true, "person": true, "item": true},
	&"hush_chant": {"place": "toward", "needs": true, "person": true},
	&"lower_beads": {"place": "toward", "needs": true, "person": true},
	&"muster_guard": {},
	&"unroll_decree": {},
	&"read_decree": {},
	&"pause_decree": {"prop": true},
	&"close_decree": {},
	&"conceal": {},
	&"carry": {"item": true},
	&"snatch": {"place": "from", "needs": true, "person": true, "item": true},
	&"vault": {"place": "to", "needs": true, "item": true},
	&"chase": {"place": "by", "needs": true, "on": ["leave"]},
	&"warn": {"place": "toward", "needs": true},
	&"slash": {"place": "toward"},
	&"thrust": {"place": "toward"},
	&"hand": {"place": "to", "needs": true, "item": true, "person": true},
	&"toss": {"place": "to", "needs": true, "item": true, "person": true},
	&"step_back": {"place": "from"},
	&"punch": {"place": "toward", "hold": true},
	&"push": {"place": "toward", "needs": true, "person": true},
	&"stumble": {"place": "from"},
	&"enter": {"place": "from", "needs": true, "on": ["comes"]},
	&"exit": {"place": "by", "needs": true, "on": ["leave"]},
	&"dissolve": {"on": ["leave"], "as": true},
	&"emerge": {"on": ["summon", "comes"], "as": true},
}
## What the player's own figure may be told to do.
const PLAYER_WORDS: Array[StringName] = [&"face", &"bow", &"kneel", &"rise", &"step_back", &"startle", &"shiver", &"reach", &"draw", &"push", &"slash", &"thrust", &"pierce", &"hand", &"unroll", &"ward_flame", &"burn_mantle"]
## The words after which the one who leaves is gone (a `leave` step waits for them).
const LEAVING: Array[StringName] = [&"exit", &"dissolve", &"chase", &"escort_out", &"cloak_out", &"lead_children"]
const FRAMES: Array[StringName] = [&"near", &"wide", &"two", &"look"]
## The kinds of step that show nothing of their own: one that waits on the player (what follows
## their answer is told outside the scene's pages) and one that takes them elsewhere.
const NO_CUE: Array[String] = ["questions", "choose", "move", "reincarnate", "epilogue"]

var actions: Array[Action] = []
## null: the camera follows whoever speaks.
var shot: Shot = null
var fx: String = ""
## An action-only line stays in 消息. The page shows the action for its duration.
var silent: bool = false


class Action:
	extends RefCounted
	var act: StringName = &""
	## &"": the step's own NPC; PLAYER; else an NPC definition.
	var who: StringName = &""
	## Where to, toward what, from where (the word's place); &"" none.
	var place: StringName = &""
	## hand / toss: the thing.
	var item: StringName = &""
	var counterpart: StringName = &""
	var stay: bool = false
	var hold: bool = false
	## Which of the word's `looks` in scene_stage.json (&"": the plain one).
	var look: StringName = &""


class Shot:
	extends RefCounted
	var frame: StringName = &""
	## two: the other one in the picture; look: where the camera goes.
	var place: StringName = &""


## Whether an action is the step's own NPC's to do (it names nobody): with nobody acting it shows nothing.
func needs_own() -> bool:
	return actions.any(func(action: Action) -> bool: return action.who.is_empty())


## Whether the one who leaves on this step goes by an action of its own (exit, dissolve).
func leaving() -> bool:
	return actions.any(func(action: Action) -> bool: return LEAVING.has(action.act) and action.who.is_empty())


## Every place the cue names, with the field it stands in (the catalog checks each exists).
func places() -> Array[Array]:
	var named: Array[Array] = []
	for action: Action in actions:
		if not action.place.is_empty():
			named.append(["do.%s" % String(WORDS[action.act].get("place", "")), action.place, bool(WORDS[action.act].get("person", false))])
	if shot != null and not shot.place.is_empty():
		named.append(["shot.%s" % shot.frame, shot.place, shot.frame == &"two"])
	return named


## The cue of a step record of `kind` (the step's own key: "line", "leave", "comes", "summon" ...),
## null when it carries none. A word that is not one, a field a word does not take, a word on the
## wrong kind of step: each fails here.
static func read(reader: ContentRecordReader, kind: String) -> SceneCue:
	if not (reader.has("do") or reader.has("shot") or reader.has("fx") or reader.has("silent")):
		return null
	if NO_CUE.has(kind):
		for key: String in ["do", "shot", "fx"]:
			if reader.has(key):
				reader.fail(key, "a %s step shows nothing of its own: put it on the line before" % kind)
	var cue := SceneCue.new()
	if reader.is_text("do"):
		var action: Action = _word(reader, reader.text("do"), kind)
		if action != null:
			cue.actions.append(action)
	elif reader.is_object("do"):
		var action: Action = _action(reader.child("do"), kind)
		if action != null:
			cue.actions.append(action)
	elif reader.has("do"):
		for entry: Variant in reader.strings_or_children("do"):
			var action: Action = _word(reader, entry, kind) if entry is String else _action(entry, kind)
			if action != null:
				cue.actions.append(action)
		if cue.actions.is_empty():
			reader.fail("do", "names at least one action")
	cue.silent = reader.boolean("silent", false)
	if cue.silent and (kind != "line" or not reader.has("line") or cue.actions.is_empty()):
		reader.fail("silent", "only an action with a narrated line can play without a subtitle")
	if reader.is_text("shot"):
		cue.shot = Shot.new()
		cue.shot.frame = StringName(reader.text("shot"))
		if not cue.shot.frame in [&"near", &"wide"]:
			reader.fail("shot", "expected near, wide, {two: who} or {look: place}")
	elif reader.has("shot"):
		var framed: ContentRecordReader = reader.child("shot")
		if framed != null:
			cue.shot = Shot.new()
			var frames: Array[String] = framed.keys()
			if frames.size() != 1 or not frames[0] in ["two", "look"]:
				framed.fail("", "expected exactly one of two and look")
			else:
				cue.shot.frame = StringName(frames[0])
				cue.shot.place = StringName(framed.required_text(frames[0]))
			framed.finish()
	cue.fx = reader.text("fx")
	if reader.has("fx") and cue.fx.is_empty():
		reader.fail("fx", "names a scene of story_fx.json")
	return cue


## A word written alone: one that needs nothing more.
static func _word(reader: ContentRecordReader, word: String, kind: String) -> Action:
	var act := StringName(word)
	if not WORDS.has(act):
		reader.fail("do", "'%s' is no action (%s)" % [word, _words(WORDS.keys())])
		return null
	var rule: Dictionary = WORDS[act]
	if bool(rule.get("needs", false)) or bool(rule.get("item", false)) or bool(rule.get("prop", false)):
		var field: String = rule.get("place", "as" if rule.has("prop") else "item")
		reader.fail("do", "'%s' needs more than its word: {act, %s}" % [word, field])
		return null
	if not _fits(rule, kind):
		reader.fail("do", "'%s' belongs on a %s step" % [word, _words(rule["on"])])
		return null
	var action := Action.new()
	action.act = act
	return action


static func _action(reader: ContentRecordReader, kind: String) -> Action:
	if reader == null:
		return null
	var action := Action.new()
	action.act = StringName(reader.required_text("act"))
	if not WORDS.has(action.act):
		reader.fail("act", "'%s' is no action (%s)" % [action.act, _words(WORDS.keys())])
		return null
	var rule: Dictionary = WORDS[action.act]
	if not _fits(rule, kind):
		reader.fail("act", "'%s' belongs on a %s step" % [action.act, _words(rule["on"])])
	action.who = StringName(reader.text("who"))
	if action.who == PLAYER and not PLAYER_WORDS.has(action.act):
		reader.fail("who", "the player's figure does not '%s' (%s)" % [action.act, _words(PLAYER_WORDS)])
	if rule.has("on") and not action.who.is_empty():
		reader.fail("who", "'%s' is done by the one the step brings or sends off" % action.act)
	var key: String = String(rule.get("place", ""))
	if not key.is_empty():
		action.place = StringName(reader.required_text(key) if bool(rule.get("needs", false)) else reader.text(key))
	if bool(rule.get("item", false)):
		action.item = StringName(reader.required_text("item"))
	if bool(rule.get("copy", false)):
		action.counterpart = StringName(reader.required_text("copy"))
		if not action.counterpart.is_empty() and action.counterpart == action.item:
			reader.fail("copy", "must differ from item")
	if bool(rule.get("stay", false)):
		action.stay = reader.boolean("stay", false)
	if bool(rule.get("hold", false)):
		action.hold = reader.boolean("hold", false)
	if bool(rule.get("prop", false)):
		action.look = StringName(reader.required_text("as"))
	elif bool(rule.get("as", false)):
		action.look = StringName(reader.text("as"))
	reader.finish()
	return action


static func _fits(rule: Dictionary, kind: String) -> bool:
	return not rule.has("on") or (rule["on"] as Array).has(kind)


static func _words(words: Array) -> String:
	var listed: PackedStringArray = []
	for word: Variant in words:
		listed.append(String(word))
	return ", ".join(listed)
