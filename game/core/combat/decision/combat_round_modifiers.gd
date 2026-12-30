class_name CombatRoundModifiers
extends RefCounted

## The decision layer's standing modifiers for this round (DECISIONS「战斗决策」): per
## character, the percents the stance and a 守 move put on their attack power, damage,
## dodge and parry power, and the tag of the move they hold this round (the counter ring
## reads the defender's). The scheduler fills it each round; CombatSliceProjectionBuilder
## copies the values into the attack snapshots (inputs), the resolver applies them at
## combatd.c's percent sites. Empty: nothing changes.


class Fighter:
	extends RefCounted
	var attack_percent: int = 0
	var damage_percent: int = 0
	var dodge_percent: int = 0
	var parry_percent: int = 0
	## 守 (DECISIONS「守改折中」): this much off the damage of every blow at this fighter, on the
	## striker's damage percent (CombatAttackerSnapshot.damage_percent_bonus).
	var taken_percent: int = 0
	var move_tag: StringName = &""
	## 战斗拍数 E: this fighter's beat runs now — its own blow is the beat's (CombatAttackerSnapshot.beat_blow).
	var beat_blow: bool = false
	## 小野兽: the player's own blows missed in a row before this beat's (CombatAttackerSnapshot.misses_in_row).
	var misses_in_row: int = 0
	## An image catches only a paid heavy aimed at this fighter. Private openings
	## belong to attackers by id and never stack with a stronger public opening.
	var missed_heavy: bool = false
	var guarded_by_image: bool = false
	var exposed_percent: int = 0
	var private_openings: Dictionary[StringName, int] = {}

	func extra_opening(attacker_id: StringName) -> int:
		return maxi(private_openings.get(attacker_id, 0) - exposed_percent, 0)

	## 师娘彩蛋第二批 Z2: the kind of move (快 / 重 / 虚 / 守) the blow of this fighter's special
	## strikes with — a perform that strikes with what beats its target's move (「长亭送人远」);
	## the special's attack takes their first move of that kind (CombatSpecialAttackSource). &"": any.
	var strike_tag: StringName = &""
	## 师娘彩蛋 番坊 T2 (DECISIONS「盾娘与展翼」): the special's blow takes the attacker's heaviest move of
	## `strike_tag` (the most damage) instead of its first (「展翼」's 盾下一剑).
	var strike_heaviest: bool = false
	## 师娘彩蛋 番坊 T2: the kind this fighter's blow counts as on the counter ring and for its aim (a
	## 守 for 「展翼」), its damage leaning as its move's own kind; &"": its move's.
	var ring_tag: StringName = &""
	## 师娘彩蛋第二批 B1 (DECISIONS「顾停云与回锋」): this fighter stands guard though busy (「回锋」 in
	## 「玄羽乱舞」's busy): a blow at them meets their dodge and parry as one not busy
	## (CombatDefenderSnapshot.busy false: no combatd.c `dp /= 3`, `pp /= 3`).
	var steady: bool = false
	## 师娘彩蛋 花紫会 H2 (DECISIONS「七娘与解缆」): this fighter's blows draw no blood (as a lesson's,
	## `harmless`) while the other side's do: a trial's player (七娘's 讨三手 is the player's 讨, not a
	## fight to win: she takes their blows, only hers count).
	var harmless: bool = false

	func add(p_attack: int, p_damage: int, p_dodge: int, p_parry: int) -> Fighter:
		attack_percent += p_attack
		damage_percent += p_damage
		dodge_percent += p_dodge
		parry_percent += p_parry
		return self


var _sides: Dictionary[StringName, Fighter] = {}
## 战斗拍数 D: a lesson's blows (CombatEncounterMode.LESSON) land but draw no blood: the
## resolver takes the damage to 0 and rolls no wound (CombatAttackerSnapshot.harmless).
var harmless: bool = false
## A story trial's blows (NpcTrial.inner_force_percent / lethal, DECISIONS「考验三招」): only
## this percent of the force hook's bonus (and its force wound) counts, and no blow of the
## exchange leaves a wound or a condition: what would have wounded takes kee instead, so the one
## who fails falls and wakes, and a full rest makes them whole.
var inner_force_percent: int = 100
var spare_life: bool = false
## A judged spar stops on the first would-be damaging hit. Neither side earns experience.
var point_spar: bool = false


func clear() -> void:
	_sides.clear()


func side(character_id: StringName) -> Fighter:
	if not _sides.has(character_id):
		_sides[character_id] = Fighter.new()
	return _sides[character_id]


## The side as it stands, or an empty one (never stored).
func read(character_id: StringName) -> Fighter:
	return _sides.get(character_id, Fighter.new())


func set_move_tag(character_id: StringName, tag: StringName) -> void:
	side(character_id).move_tag = tag


func is_empty() -> bool:
	return _sides.is_empty()
