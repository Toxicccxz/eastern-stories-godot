class_name NpcHooks
extends RefCounted

## An NPC's own functions that the game runs as data (d/choyin/npc/oldman.c's 采药老者,
## daemon/class/scholar/sword_soul.c's 风泉剑灵). Each is null when the NPC has none.
## - `receive_damage` (oldman.c): after a blow took kee from it, one above max_kee / `hurt_divisor`
##   says `hurt_say` and, when random(kee) is below the blow, walks out of the fight
##   (random_move()); then, while it has pills and its gin, kee or sen is below `pill_below`,
##   it says `pill_line` (in `pill_color`; say() lines, the NPC's name written in them), its gin, kee and sen come back to their eff_ and one
##   of its `pills` is gone. The pills are counted anew at its room's reset and when it wakes.
## - `kill_ob` (oldman.c): one who attacks it (kill.c's obj->kill_ob(me)) reads `lines`
##   ($N themselves) instead of a fight, and the NPC is gone (destruct()) until its room
##   makes a new one.
## - `revive` (oldman.c): when it wakes, combat_exp grows by a third (`exp_divisor`) and
##   `exp_plus`, and its reset() runs: the pills again, and the potential it gained since
##   the last time, a third each to apply/attack, apply/dodge and apply/damage.
## - `defeated_enemy` (oldman.c, combatd.c winner_reward() from damage.c unconcious()): what
##   it says when the player falls with it the last to hurt them.
## - `chant` (sword_soul.c chant()): from the moment it is made, `stages` follow one another,
##   each `after` seconds of world time: its say (and a line, $N itself) and combat_exp it
##   gains; after the last the first comes again `repeat_after` seconds later.
## - `fight_chant` (native, 势力线第三批 步玄 A; DECISIONS「打着念」): the chant said in a fight, in the
##   NPC's chat() (CombatNpcChat: one a round, as its round ends): every `every` of them the next of its
##   `stages` — its say (and a line, $N itself), `applies` it gains for the rest of the fight
##   (CharacterTimedApplies: attack, defense, damage, armor; they end with the fight), a `mark` set on the
##   player (one that lapses at the start of the day phase `mark_lapses_at`, if any:
##   ContentCatalog.marks_lapsing(), WorldSessionController), and with `ends_spar` true it wins the spar
##   there (combatd.c's friendly stop, the NPC the winner). Each fight begins it anew (the 问剑's 风泉剑灵:
##   剑气指天 … 剑神如意).
## - `ghost` (d/choyin/npc/ghost.c, shadow.c is_ghost()): char.c visible() hides it from one
##   who is no ghost: it is not drawn nor picked, and who fights it may miss their turn
##   (combatd.c fight(): random(100 + perception) < 100); chard.c make_corpse() leaves no
##   corpse, what it carried falls where it died.
## - `die_carries` (d/choyin/npc/lion.c die()): the `item` new()'d into it as it dies, so its
##   corpse holds it; with `master` it records its killer (set("master_id")): the item's
##   master form when the player struck last (ItemContentDefinition.MASTER_SUFFIX).
## - `die_marks_killer` (d/chuenyu/xiaojuan2.c die()): its killer, the player, gets that mark
##   (query_temp("last_damage_from")->set("marks/<mark>", 1)).
## - `die_marks` (native, 修补 Z; DECISIONS「倒在你这边的人手里」): the player gets that mark when it dies to
##   anyone on their side (they, one they called, one fighting it beside them), vanishing or not: a step
##   of a story that needs it fallen, not a murderer's mark.
## - `spar_won_mark` (native, 第九章 A's 武举: DECISIONS「第九章 A」): the player who wins a spar
##   against it gets that mark (the 校武场's three bouts, each a step).
## - `calls` (xiaojuan2.c, chuenyu.c init()): the call_outs its init() starts when the player
##   comes into its room, each `after` seconds (0: at once, as a plain init()) and started anew
##   by every arrival (remove_call_out()); when due it acts (a ScriptedAct, its conditions and
##   steps) if the player is still there and it is for them. `calls_hold` (owner, 鬼门关 plan
##   Q2): while they are pending it does not wander (npc.c random_move()), so the white
##   gargoyle's five lines are not cut short by his own walk; nor does it wander while the
##   player is on another map (WorldMapNpcLife._wanders()): it is in its room when they
##   come. A call with `reaction` true
##   answers the player's arrival and comes within pacing.json's reaction beat (小娟's cry);
##   one with `hurry` true is a line of a told sequence the player may hurry (继续: the
##   gargoyles' lines), DECISIONS「响应性」.
## - `moods` (d/village/npc/oldliu.c killhim()): {name: NpcMood}, put on by an act's `npc_mood`.
## - `attack_ask` with `attack_choice` (owner, 黑松山 plan F3): 攻击 asks this first (小娟, a
##   breath from death, whose death her father avenges).
## - `follows_every_way` (owner, F2): following the player (team.c set_leader()) it goes along
##   every way they lead, climbs, falls and other maps too; go.c follow_me() only took exits.
## - `fights_beside_player` (native, 关北 C; DECISIONS「关北 C」): the 天将's rule (heaven_soldier.c
##   invocation(): kill_ob() the caster's enemies) as a field. One `summon`ed by an act (the 王府's
##   six riders) comes in as the player's own summons: its kills are the player's, and it leaves
##   as the fight ends; one following the player (郭承) falls on whoever fights the player in the
##   place they stand, stays, and its kills are its own. Both come in as a fight the player is in
##   opens where they stand (WorldMapHostilities.announce_fight()). `fights_beside_leaves` (番坊 C)
##   is the line read as a summoned one goes ({npc} its name; the riders' 拨转马头走了), or the
##   plain 收了刀，走了 when the record has none; `fights_beside_leaves_many` what is read as several
##   of them go together (DECISIONS「退场的话」: one kind is told once; beside_parting_line()).
##   `fights_beside_here` (主线必打的仗第二轮): one
##   standing in its own place (no summons, not following) comes in too when the player's fight
##   opens there, and stays when it ends (the 湖畔's sword-bearer).
var hurt_divisor: int = 0
var hurt_say: String = ""
var hurt_color: StringName = ColoredLine.PLAIN
var pills: int = 0
var pill_below: int = 0
var pill_line: String = ""
var pill_color: StringName = ColoredLine.PLAIN
var kill_ob_lines: Array[NpcLine] = []
var revive_exp_divisor: int = 0
var revive_exp_plus: int = 0
var revive_apply_divisor: int = 0
var defeated_say: String = ""
var defeated_color: StringName = ColoredLine.PLAIN
var chant_stages: Array[Stage] = []
var chant_repeat_after: int = 0
var fight_chant_stages: Array[FightStage] = []
var fight_chant_every: int = 0
var ghost: bool = false
var die_item_id: StringName = &""
var die_item_master: bool = false
var die_marks_killer: String = ""
var die_marks: String = ""
var spar_won_mark: String = ""
## Native (师娘彩蛋 A; DECISIONS「师娘彩蛋 A」): the mark the player gets once a blow ended their
## spar with this NPC, whoever landed it (何守拙's 过了招).
var spar_over_mark: String = ""
var calls: Array[Call] = []
var calls_hold: bool = false
## Native (主线 A; DECISIONS「剧情演出」): `spared` {mood?, mark?}: 放过 as it lay puts it in
## that mood of its own (lasting or not, as the mood says) and marks the player (刘安禄
## spared: he talks; the 黑衣道士 spared: gone).
var spared_mood: String = ""
var spared_mark: String = ""
## `spared.leave`: once the fight is over it is gone for good (fled), with `spared.line` told:
## nobody goes without a word (DECISIONS「退场的话」). `spared.line_many` is the same told of several of
## its kind going together — told once, as `line` is of one (parting_line()); a card that stands
## somewhere as several has it (ContentCatalogBuilder._check_spawns()).
var spared_leave: bool = false
var spared_line: String = ""
var spared_line_many: String = ""
## Whether `spared` says `leave` at all, true or false. One a scene calls out to be beaten (a
## summoned spawn with a `cleared_mark` and no `until`) has to say it, and so has one the story
## stands on a map to be beaten (a spawn on its stage, no resident, with a `cleared_mark`, whose NPC
## falls on whoever comes by) (DECISIONS「被放过的打手退场」; ContentCatalogBuilder._check_spawns()):
## spared, it comes to in a hundred seconds and fights the player again, their helpers long gone
## or its mark saying it was beaten. `false` says that is meant; it changes nothing by itself
## (has_spared()).
var spared_leave_said: bool = false
## Native (逆灵宫 C; DECISIONS「逆灵宫 C」): `spared.drop`: an item (by definition) let fall where it
## lies as it is spared (玄冥子's 残卷, the jailer's key) — the spared keep nothing from the player.
var spared_drop: StringName = &""
## Native (逆灵宫 C): `vanishes` {line?}: it leaves no corpse when it dies (chard.c make_corpse()
## of a ghost: what it carried falls where it fell), the line told (鬼卒 散成黑烟). It is no ghost:
## it is seen and fought as anyone.
var vanishes: bool = false
var vanish_line: String = ""
## Native (主线 C; DECISIONS「刘安禄放过后开口」): `spared.only_in_mood`: 放过 changes it only
## while it is in that mood of its own (刘安禄 revealed as 血手刘三; the 门房 beaten for
## nothing and spared stays the 门房).
var spared_only_in_mood: String = ""
## Native (DECISIONS「退场的话」): `spared.not_in_mood`: 放过 changes nothing of it while it is in that mood
## of its own (the 地牢's day jailer dead drunk: the key is off his belt already and he scrambles
## nowhere: he lies where he fell, as before).
var spared_not_in_mood: String = ""
## Native (主线 A; DECISIONS「剧情演出」): the mark set on the player the moment its scene
## begins (its scene calls' `not_mark`): a scene cut short is not played again.
var scene_mark: String = ""
var moods: Dictionary[String, NpcMood] = {}
## Native (主线 第四章; DECISIONS「第四章 宝衣」): `trials`, the tests it puts an asker through
## outside any 拜师 (NpcTrial: 瑷伦's 三鞭 for the 宝衣), each a row on the interaction popup.
var trials: Array[NpcTrial] = []
var attack_ask: String = ""
var attack_choice: String = ""
var follows_every_way: bool = false
var fights_beside_player: bool = false
var fights_beside_leaves: String = ""
var fights_beside_leaves_many: String = ""
var fights_beside_here: bool = false
## Native (势力线第二批 振远 A; DECISIONS「车马行不拉」): `refuses_coach`, the line told (its {npc} the
## NPC's name) when the player would take a 车马行 ride while it follows them every way and stands in
## their room: the cart does not set off (振远's 镖车 goes by the road, its 趟子手 with it).
var refuses_coach: String = ""
## Native (势力线第二批 晚月 B; DECISIONS「总是只能击倒」): `always_kept`, knocked down and never killed
## whatever the quests (StoryKeeps' rule without a step to hang on): 第四章's night killer in 晚月庄's 前厅,
## who must live for 晚月 B (owner, 2026-11-16, 势力线第二批 Q4).
var always_kept: bool = false
## Native (势力线第二批 官府 B; DECISIONS「条件成立才只能击倒」): `kept_when`, a condition on the player (judged on their
## saved marks and quests): while it holds, knocked down and never killed, as `always_kept`; any other time as anyone
## (天驼关's 军师 once 整肃 was chosen and until he is taken: a step's `keeps` would keep an ES2 resident from New Game).
var kept_when: JournalEntryDefinition = null


## Native (练功 五; DECISIONS「小师弟」): `offers`, what the NPC lets the player do with it besides
## the popup's common rows: each a row of its own on the interaction popup (`label`, `hint` its
## hover) while its act is for the player (a ScriptedAct: its conditions, its steps; `scene` true:
## read in the dialogue box, as a room's own scene is). `direct` true: while it is offered, E / A
## on the NPC does it at once and the prompt over the NPC reads its label (a boy standing with
## his arm out is pushed, not asked what to do with him). `mood`: only while the NPC is in that
## mood of its own; `not_mood`: only while it is not in that one.
var offers: Array[Offer] = []


class Offer:
	extends RefCounted
	var label: String = ""
	var hint: String = ""
	var direct: bool = false
	var mood: String = ""
	var not_mood: String = ""
	var act: ScriptedAct


## One of init()'s call_outs (`calls`): when, and what it does.
class Call:
	extends RefCounted
	var after: float = 0.0
	var act: ScriptedAct
	## It answers the player's arrival: pacing.json's reaction beat at most.
	var reaction: bool = false
	## A line of a told sequence: 继续 brings it now.
	var hurry: bool = false
	## Native (主线 A; DECISIONS「剧情演出」): one of the NPC's scene. Its conditions are
	## judged once, when the player comes in and the scene begins; while any scene call is
	## still to come the player stands and watches (WorldMapNpcLife: the camera on whoever
	## speaks, E as 继续), and it comes whatever changed. A scene call is a told line (hurry).
	var scene: bool = false


class Stage:
	extends RefCounted
	var after: int = 0
	var say: String = ""
	var line: String = ""
	var combat_exp: int = 0


## One line of `fight_chant`.
class FightStage:
	extends RefCounted
	var say: String = ""
	var line: String = ""
	var applies: Dictionary[StringName, int] = {}
	var mark: String = ""
	## A day phase id: the mark lapses as that phase begins ("" never).
	var mark_lapses_at: StringName = &""
	var ends_spar: bool = false


func has_receive_damage() -> bool:
	return hurt_divisor > 0 or pills > 0


func has_kill_ob() -> bool:
	return not kill_ob_lines.is_empty()


func has_revive() -> bool:
	return revive_exp_divisor > 0


func has_chant() -> bool:
	return not chant_stages.is_empty()


func has_fight_chant() -> bool:
	return not fight_chant_stages.is_empty()


## receive_damage: a blow of `damage` kee says the hurt line.
func hurts(damage: int, max_kee: int) -> bool:
	@warning_ignore("integer_division")
	return hurt_divisor > 0 and damage > max_kee / hurt_divisor


## receive_damage: with `left` pills and gin, kee or sen below `pill_below`, it swallows one:
## all three come back to their eff_. True when it did (the caller counts the pill).
func takes_pill(state: CharacterState, left: int) -> bool:
	if left <= 0 or not (state.vitality.current < pill_below or state.essence.current < pill_below or state.spirit.current < pill_below):
		return false
	state.essence.current = state.essence.effective
	state.vitality.current = state.vitality.effective
	state.spirit.current = state.spirit.effective
	return true


## revive: combat_exp grows by a third and `exp_plus`; reset() gives the potential gained
## since the last time, a third each to apply/attack, apply/dodge and apply/damage.
func revive_growth(state: CharacterState) -> void:
	var progression: CharacterProgressionState = state.progression
	@warning_ignore("integer_division")
	progression.combat_experience += progression.combat_experience / revive_exp_divisor + revive_exp_plus
	var learn: int = progression.potential - progression.potential_spent
	if learn <= 0:
		return
	@warning_ignore("integer_division")
	var share: int = learn / revive_apply_divisor
	for key: String in ["attack", "dodge", "damage"]:
		state.applies[key] = int(state.applies.get(key, 0)) + share
	progression.potential_spent += share * revive_apply_divisor


static func _color(reader: ContentRecordReader, key: String) -> StringName:
	var color := StringName(reader.text(key))
	if color != ColoredLine.PLAIN and not ColoredLine.COLORS.has(color):
		reader.fail(key, "expected one of %s" % ", ".join(ColoredLine.COLORS))
	return color


## What a `fight_chant` stage's `applies` may raise: query_temp("apply/<key>") as combat reads it.
const FIGHT_CHANT_APPLIES: Array[String] = ["attack", "defense", "damage", "armor"]


## The NPC record's `receive_damage` {hurt?: {divisor, line, color?}, pills?: {count, below,
## line, color?}}, `kill_ob` {lines}, `revive` {exp_divisor, exp_plus, apply_divisor},
## `defeated_enemy` {line, color?} (each line as say() prints it, the NPC's name in it), `chant` {stages: [{after, say, line?, combat_exp?}],
## repeat_after}, `fight_chant` {every, stages: [{say, line?, applies?, mark?, mark_lapses_at?, ends_spar?}]}, `ghost` true, `die_carries` {item, master?}, `die_marks_killer` a mark, `die_marks` a mark, `spar_won_mark` a mark, `calls`
## [{after, ...ScriptedAct}], `calls_hold` true, `moods` {name: NpcMood}, `attack_ask` with `attack_choice` and
## `follows_every_way` true, `trials` [NpcTrial], `offers` [{label, hint?, direct?, mood?, not_mood?, ...ScriptedAct}]; null when it has none of them.
static func from_record(reader: ContentRecordReader) -> NpcHooks:
	var hooks := NpcHooks.new()
	var found: bool = false
	var damage: ContentRecordReader = reader.child("receive_damage")
	if damage != null:
		found = true
		var hurt: ContentRecordReader = damage.child("hurt")
		if hurt != null:
			hooks.hurt_divisor = hurt.required_integer("divisor")
			hooks.hurt_say = hurt.required_text("line")
			hooks.hurt_color = _color(hurt, "color")
			hurt.finish()
			if hooks.hurt_divisor <= 0:
				damage.fail("hurt", "divisor must be positive")
		var pills: ContentRecordReader = damage.child("pills")
		if pills != null:
			hooks.pills = pills.required_integer("count")
			hooks.pill_below = pills.required_integer("below")
			hooks.pill_line = pills.required_text("line")
			hooks.pill_color = _color(pills, "color")
			pills.finish()
			if hooks.pills <= 0 or hooks.pill_below <= 0:
				damage.fail("pills", "count and below must be positive")
		damage.finish()
		if not hooks.has_receive_damage():
			reader.fail("receive_damage", "needs hurt or pills")
	var killed: ContentRecordReader = reader.child("kill_ob")
	if killed != null:
		found = true
		for line: ContentRecordReader in killed.children("lines"):
			var parsed: NpcLine = NpcLine.from_record(line, true)
			line.finish()
			if parsed != null:
				hooks.kill_ob_lines.append(parsed)
		killed.finish()
		if hooks.kill_ob_lines.is_empty():
			reader.fail("kill_ob", "says what happens")
	var revive: ContentRecordReader = reader.child("revive")
	if revive != null:
		found = true
		hooks.revive_exp_divisor = revive.required_integer("exp_divisor")
		hooks.revive_exp_plus = revive.required_integer("exp_plus")
		hooks.revive_apply_divisor = revive.required_integer("apply_divisor")
		revive.finish()
		if hooks.revive_exp_divisor <= 0 or hooks.revive_apply_divisor <= 0:
			reader.fail("revive", "divisors must be positive")
	var defeated: ContentRecordReader = reader.child("defeated_enemy")
	if defeated != null:
		found = true
		hooks.defeated_say = defeated.required_text("line")
		hooks.defeated_color = _color(defeated, "color")
		defeated.finish()
	var chant: ContentRecordReader = reader.child("chant")
	if chant != null:
		found = true
		for record: ContentRecordReader in chant.children("stages"):
			var stage := Stage.new()
			stage.after = record.required_integer("after")
			stage.say = record.required_text("say")
			stage.line = record.text("line")
			stage.combat_exp = record.integer("combat_exp", 0)
			record.finish()
			if stage.after <= 0 or stage.combat_exp < 0:
				chant.fail("stages", "after is positive, combat_exp not negative")
			hooks.chant_stages.append(stage)
		hooks.chant_repeat_after = chant.required_integer("repeat_after")
		chant.finish()
		if hooks.chant_stages.is_empty() or hooks.chant_repeat_after <= 0:
			reader.fail("chant", "needs stages and a positive repeat_after")
	var fight_chant: ContentRecordReader = reader.child("fight_chant")
	if fight_chant != null:
		found = true
		hooks.fight_chant_every = fight_chant.required_integer("every")
		for record: ContentRecordReader in fight_chant.children("stages"):
			var stage := FightStage.new()
			stage.say = record.required_text("say")
			stage.line = record.text("line")
			stage.mark = record.text("mark")
			stage.mark_lapses_at = StringName(record.text("mark_lapses_at"))
			stage.ends_spar = record.boolean("ends_spar", false)
			var applies: ContentRecordReader = record.child("applies")
			if applies != null:
				for key: String in FIGHT_CHANT_APPLIES:
					if applies.has(key):
						stage.applies[StringName(key)] = applies.required_integer(key)
				applies.finish()
			record.finish()
			if not stage.mark_lapses_at.is_empty() and stage.mark.is_empty():
				fight_chant.fail("stages", "mark_lapses_at needs a mark")
			hooks.fight_chant_stages.append(stage)
		fight_chant.finish()
		if hooks.fight_chant_stages.is_empty() or hooks.fight_chant_every <= 0:
			reader.fail("fight_chant", "needs stages and a positive every")
	if reader.has("ghost"):
		found = true
		hooks.ghost = reader.boolean("ghost", false)
		if not hooks.ghost:
			reader.fail("ghost", "only a ghost says so")
	var dies: ContentRecordReader = reader.child("die_carries")
	if dies != null:
		found = true
		hooks.die_item_id = StringName(dies.required_text("item"))
		hooks.die_item_master = dies.boolean("master", false)
		dies.finish()
	if reader.has("die_marks_killer"):
		found = true
		hooks.die_marks_killer = reader.required_text("die_marks_killer")
	if reader.has("die_marks"):
		found = true
		hooks.die_marks = reader.required_text("die_marks")
	if reader.has("spar_won_mark"):
		found = true
		hooks.spar_won_mark = reader.required_text("spar_won_mark")
	if reader.has("spar_over_mark"):
		found = true
		hooks.spar_over_mark = reader.required_text("spar_over_mark")
	for record: ContentRecordReader in reader.children("calls"):
		found = true
		var call := Call.new()
		call.after = float(record.integer("after", 0))
		if call.after < 0.0:
			record.fail("after", "must not be negative")
		call.reaction = record.boolean("reaction", false)
		call.hurry = record.boolean("hurry", false)
		call.scene = record.boolean("scene", false)
		if call.scene:
			call.hurry = true
		if call.reaction and call.hurry:
			record.fail("hurry", "a reaction is no told line")
		call.act = ScriptedAct.from_record(record)
		hooks.calls.append(call)
	for record: ContentRecordReader in reader.children("offers"):
		found = true
		var offer := Offer.new()
		offer.label = record.required_text("label")
		offer.hint = record.text("hint")
		offer.direct = record.boolean("direct", false)
		offer.mood = record.text("mood")
		offer.not_mood = record.text("not_mood")
		if not offer.not_mood.is_empty() and not offer.mood.is_empty():
			record.fail("not_mood", "a row is for one mood or for every other")
		offer.act = ScriptedAct.from_record(record)
		hooks.offers.append(offer)
	if reader.has("calls_hold"):
		hooks.calls_hold = reader.boolean("calls_hold", false)
		if not hooks.calls_hold or hooks.calls.is_empty():
			reader.fail("calls_hold", "only an NPC with calls holds still for them")
	var moods: ContentRecordReader = reader.child("moods")
	if moods != null:
		found = true
		for mood_name: String in moods.keys():
			hooks.moods[mood_name] = NpcMood.from_record(mood_name, moods.child(mood_name))
		moods.finish()
	for record: ContentRecordReader in reader.children("trials"):
		found = true
		hooks.trials.append(NpcTrial.from_record(record))
	if reader.has("attack_ask") or reader.has("attack_choice"):
		found = true
		hooks.attack_ask = reader.required_text("attack_ask")
		hooks.attack_choice = reader.required_text("attack_choice")
	if reader.has("follows_every_way"):
		found = true
		hooks.follows_every_way = reader.boolean("follows_every_way", false)
		if not hooks.follows_every_way:
			reader.fail("follows_every_way", "only one that does says so")
	if reader.has("fights_beside_player"):
		found = true
		hooks.fights_beside_player = reader.boolean("fights_beside_player", false)
		if not hooks.fights_beside_player:
			reader.fail("fights_beside_player", "only one that does says so")
		hooks.fights_beside_leaves = reader.text("fights_beside_leaves", "")
		hooks.fights_beside_leaves_many = reader.text("fights_beside_leaves_many", "")
		if not hooks.fights_beside_leaves_many.is_empty() and hooks.fights_beside_leaves.is_empty():
			reader.fail("fights_beside_leaves_many", "goes with fights_beside_leaves")
		hooks.fights_beside_here = reader.boolean("fights_beside_here", false)
	elif reader.has("fights_beside_leaves") or reader.has("fights_beside_leaves_many") or reader.has("fights_beside_here"):
		reader.fail("fights_beside_here" if reader.has("fights_beside_here") else "fights_beside_leaves_many" if reader.has("fights_beside_leaves_many") else "fights_beside_leaves", "only one that fights beside the player says how it leaves or where it stands")
	if reader.has("refuses_coach"):
		found = true
		hooks.refuses_coach = reader.required_text("refuses_coach")
		if not hooks.follows_every_way:
			reader.fail("refuses_coach", "only one that follows the player every way could ride along")
	if reader.has("always_kept"):
		found = true
		hooks.always_kept = reader.boolean("always_kept", false)
		if not hooks.always_kept:
			reader.fail("always_kept", "only one that is always kept says so")
	if reader.has("kept_when"):
		found = true
		hooks.kept_when = JournalEntryDefinition.new()
		JournalEntryDefinition.read_when(reader, hooks.kept_when, "kept_when")
		if hooks.always_kept:
			reader.fail("kept_when", "one always kept is kept whatever holds")
	var spared: ContentRecordReader = reader.child("spared")
	if spared != null:
		found = true
		hooks.spared_mood = spared.text("mood")
		hooks.spared_mark = spared.text("mark")
		hooks.spared_leave = spared.boolean("leave", false)
		hooks.spared_leave_said = spared.has("leave")
		hooks.spared_line = spared.text("line")
		hooks.spared_line_many = spared.text("line_many")
		hooks.spared_only_in_mood = spared.text("only_in_mood")
		hooks.spared_not_in_mood = spared.text("not_in_mood")
		hooks.spared_drop = StringName(spared.text("drop"))
		spared.finish()
		if hooks.spared_mood.is_empty() and hooks.spared_mark.is_empty() and not hooks.spared_leave_said and hooks.spared_drop.is_empty():
			reader.fail("spared", "names a mood of the NPC's, a mark for the player, leave (true or false) or drop, or several")
		if not hooks.spared_line.is_empty() and not hooks.spared_leave:
			reader.fail("spared", "line goes with leave")
		if hooks.spared_leave and hooks.spared_line.is_empty():
			reader.fail("spared", "leave tells a line: what the player reads as it goes")
		if not hooks.spared_line_many.is_empty() and hooks.spared_line.is_empty():
			reader.fail("spared", "line_many goes with line")
		if not hooks.spared_mood.is_empty() and not hooks.moods.has(hooks.spared_mood):
			reader.fail("spared", "mood '%s' is none of its moods" % hooks.spared_mood)
		if not hooks.spared_only_in_mood.is_empty() and not hooks.moods.has(hooks.spared_only_in_mood):
			reader.fail("spared", "only_in_mood '%s' is none of its moods" % hooks.spared_only_in_mood)
		if not hooks.spared_not_in_mood.is_empty() and not hooks.moods.has(hooks.spared_not_in_mood):
			reader.fail("spared", "not_in_mood '%s' is none of its moods" % hooks.spared_not_in_mood)
		if not hooks.spared_not_in_mood.is_empty() and hooks.spared_not_in_mood == hooks.spared_only_in_mood:
			reader.fail("spared", "only_in_mood and not_in_mood name the same mood: 放过 would never change it")
	var vanishes: ContentRecordReader = reader.child("vanishes")
	if vanishes != null:
		found = true
		hooks.vanishes = true
		hooks.vanish_line = vanishes.text("line")
		vanishes.finish()
	if reader.has("scene_mark"):
		found = true
		hooks.scene_mark = reader.required_text("scene_mark")
		if not hooks.calls.any(func(call: Call) -> bool: return call.scene):
			reader.fail("scene_mark", "only an NPC with a scene marks its beginning")
	return hooks if found else null


## Whether 放过 changes anything of it (`spared`).
func has_spared() -> bool:
	return not spared_mood.is_empty() or not spared_mark.is_empty() or spared_leave or not spared_drop.is_empty()


## What is told as `count` of its kind who fought beside the player go home ({npc} their name): of
## several `fights_beside_leaves_many`, else `fights_beside_leaves`; empty when the record says
## nothing (the plain words then: WorldMapNpcs.dismiss_summoned()).
func beside_parting_line(count: int) -> String:
	return fights_beside_leaves_many if count > 1 and not fights_beside_leaves_many.is_empty() else fights_beside_leaves


## What is told as `count` of its kind go when the fight is over: of several, `spared.line_many`
## when the card has one.
func parting_line(count: int) -> String:
	return spared_line_many if count > 1 and not spared_line_many.is_empty() else spared_line
