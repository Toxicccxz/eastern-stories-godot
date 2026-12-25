extends RefCounted

## The battle's pictures (战斗界面重做 包 1「图标一」): every picture the bake lists reads
## and takes the colours it is given, each ink its own; every move, a beast's too, and every
## 绝招 has its picture or waits on a list here; what is not drawn yet falls back to the tile
## of its basic skill; and no picture is left over from a move that is gone.
var assertions: int = 0
var failures: Array[String] = []

## The arts whose moves are not drawn yet (包 7「图标二」). The lists here are meant to shrink
## only: an art comes off in the change that draws its moves, all of them, and a new art is
## drawn with the change that adds it. What the suite holds: a thing with no picture that is
## on no list fails, so does a listed thing that has its picture, and each list's length is
## pinned where it is checked, so a list cannot grow without that number being raised too.
const ARTS_WAITING: Array[StringName] = [
	&"scratching", &"celestrike", &"six-chaos-sword", &"tenderzhi", &"snowshade-sword", &"mystsword", &"shortsong-blade",
	&"bloodystrike", &"black-flame-lash", &"palace-blade", &"guanbei-saber", &"shield-sword", &"ghost-hat-sword",
]
## The beasts' moves, by beast.c's verb (`default`: the blow of a beast that has none).
const BEASTS_WAITING: Array[StringName] = [&"bite", &"claw", &"hoof", &"poke", &"default"]
## The 绝招, 运功, 法术, 符 and 神通 not drawn yet.
const SPECIALS_WAITING: Dictionary[String, Array] = {
	BattlePictures.PERFORM: [
		&"hasten", &"backstroke", &"hiddenstroke", &"spread", &"wait_tide", &"wait_moon", &"furl",
	],
	BattlePictures.EXERT: [
		&"lifeheal", &"concentrate", &"powerup", &"powerfade", &"roar", &"focused_roar", &"chillgaze",
	],
	BattlePictures.CAST: [
		&"drainerbolt", &"feeblebolt", &"netherbolt", &"invocation", &"dun", &"saveme", &"afterimage", &"animate",
		&"astral_vision",
	],
	BattlePictures.SCRIBE: [&"haunt"],
	BattlePictures.CONJURE: [&"heart_sense", &"drift_sense", &"void_sense", &"silent_sense"],
}
## Signs with no list in the rules to stand against: the orders of the battle's own controls,
## 克 / 怕 / 平, and the two a stop's slip wears. A sign leaves here when its control does.
const FREE_SIGNS: Array[StringName] = [
	&"sign:rel.beats", &"sign:rel.loses", &"sign:rel.even",
	&"sign:order.exert", &"sign:order.cast", &"sign:order.pass", &"sign:order.hold", &"sign:order.charge",
	&"sign:order.cancel", &"sign:order.enforce", &"sign:order.auto", &"sign:order.speed", &"sign:order.lock",
	&"sign:order.choose", &"sign:order.flee", &"sign:order.surrender", &"sign:order.finish", &"sign:order.spare",
	&"sign:order.log", &"sign:order.more", &"sign:order.names", &"sign:order.attack",
	&"sign:reason.alarm", &"sign:reason.chance",
	&"sign:state.down", &"sign:state.dead",
]

## Colours no two of which can be mistaken, to see which ink a dot took.
const INK: Color = Color(1.0, 0.0, 0.0)
const THIN: Color = Color(0.0, 1.0, 0.0)
const LIGHT: Color = Color(0.0, 0.0, 1.0)
const ACCENT: Color = Color(1.0, 1.0, 0.0)
## The accent's place in BattlePictures.INK_LETTERS.
const ACCENT_INK: int = 3

var _pictures: BattlePictures
## Each picture as the bake wrote it: [its sheet's PNG read as a file, where it lies, its side].
var _drawn: Dictionary[StringName, Array] = {}
## The colour the sheets hold each ink in (rrggbb as a number) → its place in INK_LETTERS.
var _held: Dictionary[int, int] = {}


func run_all(tree: SceneTree) -> Dictionary:
	_pictures = BattlePictures.read()
	_read_the_bake()
	_test_every_picture_reads()
	_test_a_picture_takes_the_colours_it_is_given()
	_test_a_sign_keeps_its_own_accent()
	_test_textures_are_made_once()
	_test_basic_moves_are_drawn()
	_test_beasts_are_drawn_or_waiting()
	_test_arts_are_drawn_or_waiting()
	_test_the_two_staff_arts_share_their_pictures()
	_test_specials_are_drawn_or_waiting()
	_test_what_waits_shows_its_basic_skill()
	_test_signs_cover_the_rules()
	_test_no_picture_without_its_thing()
	_test_the_sample_sheets_show_every_picture(tree)
	return {"assertions": assertions, "failures": failures}


func _test_every_picture_reads() -> void:
	_check(_pictures.ids().size() >= 90, "the bake lists the pictures: %d" % _pictures.ids().size())
	_check(BattlePictures.shared() == BattlePictures.shared(), "the shared pictures are read once")
	var bad: Array[String] = []
	for id: StringName in _pictures.ids():
		var image: Image = _pictures.image(id, _inks())
		var side: int = _pictures.side(id)
		if image == null or image.get_size() != Vector2i(side, side) or side not in [16, 28]:
			bad.append("%s (no image of its size)" % id)
		elif _dots(image) < 8:
			bad.append("%s (%d dots)" % [id, _dots(image)])
	_check(bad.is_empty(), "every picture reads at its size with something drawn: %s" % [bad])
	_check(_pictures.image(&"es2:nothing/such", _inks()) == null and _pictures.side(&"es2:nothing/such") == 0,
		"a picture that is not drawn reads as none")


## Dot for dot against the sheets as the bake wrote them (the PNG files, not what the import
## made of them): the ink a dot was drawn in decides which colour it takes, and how thin it was
## painted how clear it is.
func _test_a_picture_takes_the_colours_it_is_given() -> void:
	_check(_drawn.size() == _pictures.ids().size() and _held.size() == BattlePictures.INK_LETTERS.size(),
		"the bake's own sheets read as files: %d pictures, %d inks" % [_drawn.size(), _held.size()])
	var deeper: Color = ACCENT.darkened(BattlePictures.DEEPER)
	var used: Dictionary[int, int] = {}
	var wrong: Array[String] = _mispainted(_pictures.ids(), _inks(), [INK, THIN, LIGHT, ACCENT, deeper], used)
	_check(wrong.is_empty(), "every dot takes the colour given to the ink it was drawn in: %s" % [wrong.slice(0, 6)])
	_check(used.size() == BattlePictures.INK_LETTERS.size(), "all five inks are in use: %s" % [used])
	# A colour out of range is held to it, not wrapped round into another.
	var loud := BattlePictures.Inks.new(Color(1.6, -0.4, 2.0), Color(3.0, 3.0, 3.0), LIGHT, Color(1.0, 1.0, 0.0, 1.8))
	var held: Array[String] = _mispainted([&"es2:adm/daemons/race/human/punch"], loud,
		[Color(1.0, 0.0, 1.0), Color.WHITE, LIGHT, ACCENT, deeper])
	_check(held.is_empty(), "a colour brighter than white is white, one clearer than clear is clear: %s" % [held.slice(0, 4)])
	# A dot keeps how thin it was painted, and thins with the ink it is shown in.
	var full: Image = _pictures.image(&"es2:daemon/skill/fonxansword/jin-guang-xie-di", _inks())
	var half: Image = _pictures.image(&"es2:daemon/skill/fonxansword/jin-guang-xie-di",
		BattlePictures.Inks.new(Color(INK, 0.5), Color(THIN, 0.5), Color(LIGHT, 0.5), Color(ACCENT, 0.5)))
	var thin_dots: int = 0
	var halved: bool = true
	for y: int in full.get_height():
		for x: int in full.get_width():
			var whole: float = full.get_pixel(x, y).a
			if whole > 0.0 and whole < 1.0:
				thin_dots += 1
			if absf(half.get_pixel(x, y).a - whole * 0.5) > 1.5 / 255.0:
				halved = false
	_check(thin_dots > 0, "金光泻地's light keeps the thin wash it was painted with")
	_check(halved, "a picture shown in half-clear inks is half as clear, dot for dot")


func _test_a_sign_keeps_its_own_accent() -> void:
	var poison: StringName = BattleConditionTags.sign_of(ConditionIds.POISON)
	var own: Color = _pictures.own_accent(poison)
	_check(own.a > 0.0, "毒's sign has its own colour")
	var plain := BattlePictures.Inks.new(INK, THIN, LIGHT)
	var used: Dictionary[int, int] = {}
	_check(_mispainted([poison], plain, [INK, THIN, LIGHT, own, own.darkened(BattlePictures.DEEPER)], used).is_empty() and used.get(ACCENT_INK, 0) > 0,
		"with no accent given, 毒's accent is its own colour (%d dots)" % used.get(ACCENT_INK, 0))
	_check(_has_colour(_pictures.image(poison, _inks()), ACCENT) and not _has_colour(_pictures.image(poison, _inks()), own),
		"an accent that is given wins over the sign's own")
	var quick: StringName = &"es2:adm/daemons/race/human/punch"
	_check(_pictures.own_accent(quick).a <= 0.0, "a move has no colour of its own: it takes its tag's")
	used.clear()
	_check(_mispainted([quick], plain, [INK, THIN, LIGHT, THIN, THIN.darkened(BattlePictures.DEEPER)], used).is_empty() and used.get(ACCENT_INK, 0) > 0,
		"with no accent at all, the accent's dots are thin ink (%d dots)" % used.get(ACCENT_INK, 0))


func _test_textures_are_made_once() -> void:
	var id: StringName = &"es2:daemon/skill/liuh-ken/gu-song-gua-yue"
	var first: Texture2D = _pictures.texture(id, _inks())
	_check(first != null and first.get_size() == Vector2(28, 28), "a picture comes as a texture of its size")
	_check(_pictures.texture(id, _inks()) == first, "the same picture in the same colours is the same texture")
	_check(_pictures.texture(id, BattlePictures.Inks.new(INK, THIN, LIGHT, Color.WHITE)) != first, "other colours make another")
	_check(_pictures.texture(&"es2:nothing/such", _inks()) == null, "none for a picture that is not drawn")


func _test_basic_moves_are_drawn() -> void:
	var missing: Array[String] = []
	var tables: CombatActionTables = GameContent.catalog().combat_actions()
	_check(not tables.race_ids().is_empty() and not tables.verb_actions().is_empty(), "the catalog lists the basic moves")
	for action: CombatActionDefinition in _basic_moves():
		if not _pictures.has(action.action_id):
			missing.append("%s %s" % [action.action_id, action.display_name])
	_check(missing.is_empty(), "every basic move (a race's own, weapond.c's verbs) has its picture: %s" % [missing])


func _test_beasts_are_drawn_or_waiting() -> void:
	var moves: Dictionary[StringName, CombatActionDefinition] = _beast_moves()
	var undrawn: Array[String] = []
	var drawn_but_listed: Array[String] = []
	for verb: StringName in moves:
		var drawn: bool = _pictures.has(moves[verb].action_id)
		if not drawn and verb not in BEASTS_WAITING:
			undrawn.append(String(verb))
		elif drawn and verb in BEASTS_WAITING:
			drawn_but_listed.append(String(verb))
	_check(moves.size() == BeastCombatActionDefinitions.VERBS.size() + 1 and not moves.values().has(null), "beast.c's verbs each have their move, and the beast with none its own")
	_check(undrawn.is_empty(), "a beast's move has its picture or waits in BEASTS_WAITING: %s" % [undrawn])
	_check(drawn_but_listed.is_empty(), "a beast's move that is drawn comes off BEASTS_WAITING: %s" % [drawn_but_listed])
	var gone: Array = BEASTS_WAITING.filter(func(verb: StringName) -> bool: return not moves.has(verb))
	_check(gone.is_empty(), "BEASTS_WAITING names moves the beasts have: %s" % [gone])
	_check(BEASTS_WAITING.size() == 5, "5 of the beasts' moves wait (the number only falls): %d" % BEASTS_WAITING.size())


func _test_arts_are_drawn_or_waiting() -> void:
	var half_drawn: Array[String] = []
	var undrawn: Array[String] = []
	var drawn_but_listed: Array[String] = []
	var arts: Array[StringName] = []
	var drawn: int = 0
	var moves: int = 0
	for skill_id: StringName in GameContent.catalog().skill_ids():
		var skill: SkillDefinition = GameContent.catalog().skill(skill_id)
		var actions: Array[CombatActionDefinition] = _moves_of(skill)
		if actions.is_empty():
			continue
		arts.append(skill_id)
		var have: int = 0
		for action: CombatActionDefinition in actions:
			have += 1 if _pictures.has(action.action_id) else 0
		moves += actions.size()
		drawn += have
		if have > 0 and have < actions.size():
			half_drawn.append("%s (%d of %d)" % [skill_id, have, actions.size()])
		elif have == 0 and skill_id not in ARTS_WAITING:
			undrawn.append("%s %s" % [skill_id, skill.display_name])
		elif have == actions.size() and skill_id in ARTS_WAITING:
			drawn_but_listed.append(String(skill_id))
	_check(half_drawn.is_empty(), "an art is drawn whole, every move of it: %s" % [half_drawn])
	_check(undrawn.is_empty(), "an art has its pictures (tools/ui/pictures/<art>.json) or waits in ARTS_WAITING: %s" % [undrawn])
	_check(drawn_but_listed.is_empty(), "an art that is drawn comes off ARTS_WAITING: %s" % [drawn_but_listed])
	var gone: Array = ARTS_WAITING.filter(func(id: StringName) -> bool: return id not in arts)
	_check(gone.is_empty(), "ARTS_WAITING names arts the game has: %s" % [gone])
	_check(drawn == 40 and moves - drawn == 76, "7 arts are drawn, %d moves of %d (76 wait)" % [drawn, moves])
	_check(ARTS_WAITING.size() == 13, "13 arts wait (the number only falls): %d" % ARTS_WAITING.size())


## 金刚杖法 and 流云杖法 have the same four moves, name for name (jingang-staff.c, cloudstaff.c):
## one picture each, so a stroke changed in one source is changed in the other.
func _test_the_two_staff_arts_share_their_pictures() -> void:
	var apart: Array[String] = []
	var cloud: Array[CombatActionDefinition] = _moves_of(GameContent.catalog().skill(&"cloudstaff"))
	for action: CombatActionDefinition in cloud:
		var twin := StringName(String(action.action_id).replace("/cloudstaff/", "/jingang-staff/"))
		if not _pictures.has(twin) or _pictures.image(twin, _inks()).get_data() != _pictures.image(action.action_id, _inks()).get_data():
			apart.append(action.display_name)
	_check(cloud.size() == 4 and apart.is_empty(), "金刚杖法's moves show 流云杖法's pictures: %s" % [apart])


func _test_specials_are_drawn_or_waiting() -> void:
	var sources: Dictionary[String, Array] = _special_functions()
	# The lists walked below are the game's whole: no skill names a special that is on none.
	var unlisted: Array[String] = []
	for skill_id: StringName in GameContent.catalog().skill_ids():
		var skill: SkillDefinition = GameContent.catalog().skill(skill_id)
		var named: Dictionary[String, Array] = {
			BattlePictures.PERFORM: skill.perform_functions, BattlePictures.EXERT: skill.exert_functions, BattlePictures.CAST: skill.cast_functions,
			BattlePictures.SCRIBE: skill.scribe_functions, BattlePictures.CONJURE: skill.conjure_functions,
		}
		for group: String in named:
			for function_id: StringName in named[group]:
				if function_id not in sources[group]:
					unlisted.append("%s %s:%s" % [skill_id, group, function_id])
	_check(unlisted.is_empty(), "every special a skill names is on the list of its kind: %s" % [unlisted])
	_check(sources.keys() == SPECIALS_WAITING.keys(), "SPECIALS_WAITING has a list for each kind walked here")
	var waits: int = 0
	for group: String in SPECIALS_WAITING:
		waits += SPECIALS_WAITING[group].size()
	_check(waits == 28, "28 specials wait (the number only falls): %d" % waits)
	for group: String in sources:
		var waiting: Array = SPECIALS_WAITING.get(group, [])
		var undrawn: Array[String] = []
		var drawn_but_listed: Array[String] = []
		for function_id: StringName in sources[group]:
			var drawn: bool = _pictures.has(BattlePictures.special_id(group, function_id))
			if not drawn and function_id not in waiting:
				undrawn.append(String(function_id))
			elif drawn and function_id in waiting:
				drawn_but_listed.append(String(function_id))
		_check(undrawn.is_empty(), "every %s has its picture or waits in SPECIALS_WAITING: %s" % [group, undrawn])
		_check(drawn_but_listed.is_empty(), "a %s that is drawn comes off SPECIALS_WAITING: %s" % [group, drawn_but_listed])
		var gone: Array = waiting.filter(func(id: StringName) -> bool: return id not in sources[group])
		_check(gone.is_empty(), "SPECIALS_WAITING names each %s the game has: %s" % [group, gone])
	for function_id: StringName in GameContent.catalog().skill(&"fonxansword").perform_functions:
		_check(_pictures.of_special(BattlePictures.PERFORM, function_id, &"sword") == BattlePictures.special_id(BattlePictures.PERFORM, function_id),
			"封山剑法's 绝招 %s has its own picture" % function_id)


## Until its picture is drawn, a move or a special shows the tile of the basic skill it is
## used with, never the plain one: every skill that has any reaches a tile.
func _test_what_waits_shows_its_basic_skill() -> void:
	var plain: Array[String] = []
	for skill_id: StringName in GameContent.catalog().skill_ids():
		var skill: SkillDefinition = GameContent.catalog().skill(skill_id)
		var has_any: bool = (not _moves_of(skill).is_empty() or not skill.perform_functions.is_empty() or not skill.exert_functions.is_empty()
			or not skill.cast_functions.is_empty() or not skill.scribe_functions.is_empty() or not skill.conjure_functions.is_empty())
		if has_any and _pictures.of_move(&"es2:nothing/such", _pictures.basic_of(skill)) == BattlePictures.PLAIN:
			plain.append("%s %s (%s)" % [skill_id, skill.display_name, _pictures.basic_of(skill)])
	_check(plain.is_empty(), "every skill with moves or specials has the tile of its basic skill: %s" % [plain])
	var catalog: ContentCatalog = GameContent.catalog()
	_check(_pictures.basic_of(catalog.skill(&"fonxansword")) == &"sword", "封山剑法 is used as a sword")
	_check(_pictures.basic_of(catalog.skill(&"liuh-ken")) == &"unarmed", "柳家拳 is used bare-handed")
	_check(_pictures.basic_of(catalog.skill(&"force")) == &"force", "a basic skill is itself")
	_check(_pictures.of_move(&"es2:nothing/such", &"sword") == &"kind:sword", "a move that is not drawn shows its weapon's tile")
	_check(_pictures.of_special(BattlePictures.EXERT, &"nothing_such", _pictures.basic_of(catalog.skill(&"fonxanforce"))) == &"kind:force",
		"a 运功 that is not drawn shows 内功's tile")
	_check(_pictures.of_move(&"es2:daemon/skill/fonxansword/xu-ri-dong-sheng", &"sword") == &"es2:daemon/skill/fonxansword/xu-ri-dong-sheng",
		"a move that is drawn shows its own picture")
	_check(_pictures.of_move(&"es2:nothing/such") == BattlePictures.PLAIN and _pictures.of_move(&"es2:nothing/such", &"hammer") == BattlePictures.PLAIN,
		"with no tile for its basic skill, the plain one")
	for kind: StringName in _pictures.ids():
		if String(kind).begins_with("kind:") and kind != BattlePictures.PLAIN:
			_check(catalog.skill(StringName(String(kind).trim_prefix("kind:"))) != null, "%s is a tile of a skill the game has" % kind)


func _test_signs_cover_the_rules() -> void:
	var missing: Array[String] = []
	var expected: Array[StringName] = [BattlePictures.tag_sign(CombatMoveTags.NONE), BattlePictures.unread_sign()]
	for tag: StringName in CombatMoveTags.ALL:
		expected.append(BattlePictures.tag_sign(tag))
	for stance: int in CombatStance.STORAGE:
		expected.append(BattlePictures.stance_sign(stance as CombatStance.Value))
	for earn: StringName in CombatSchoolSkeleton.EARNS:
		expected.append(BattlePictures.earn_sign(earn))
	for verdict: int in CombatForecast.Verdict.values():
		expected.append(BattlePictures.verdict_sign(verdict as CombatForecast.Verdict))
	for condition: StringName in BattleConditionTags.LABELS:
		if BattleConditionTags.sign_of(condition).is_empty():
			missing.append("no sign named for %s" % condition)
		else:
			expected.append(BattleConditionTags.sign_of(condition))
	_check(BattleConditionTags.sign_of(&"nothing") == &"", "a condition the card does not show has no sign")
	for sign: StringName in expected + FREE_SIGNS:
		if not _pictures.has(sign) or _pictures.side(sign) != 16:
			missing.append(String(sign))
	_check(missing.is_empty(), "every tag, stance, way to win a move, verdict, condition and order has its sign: %s" % [missing])
	_check(expected.size() == 20 + BattleConditionTags.LABELS.size(), "the rules name their signs: %d" % expected.size())
	var strays: Array[String] = []
	for id: StringName in _pictures.ids():
		if String(id).begins_with("sign:") and id not in expected and id not in FREE_SIGNS:
			strays.append(String(id))
	_check(strays.is_empty(), "every sign stands for something: %s" % [strays])


func _test_no_picture_without_its_thing() -> void:
	var known: Dictionary[StringName, bool] = {}
	for action: CombatActionDefinition in _basic_moves() + _beast_moves().values():
		known[action.action_id] = true
	for skill_id: StringName in GameContent.catalog().skill_ids():
		for action: CombatActionDefinition in _moves_of(GameContent.catalog().skill(skill_id)):
			known[action.action_id] = true
	var sources: Dictionary[String, Array] = _special_functions()
	for group: String in sources:
		for function_id: StringName in sources[group]:
			known[BattlePictures.special_id(group, function_id)] = true
	var strays: Array[String] = []
	for id: StringName in _pictures.ids():
		var text := String(id)
		if not text.begins_with("sign:") and not text.begins_with("kind:") and not known.has(id):
			strays.append(text)
	_check(strays.is_empty(), "every picture is of a move or a special the game has: %s" % [strays])
	_check(known.size() > 150, "the game lists its moves and specials: %d" % known.size())


## The sheets the owner judges a batch by (tests/dev/battle_pictures.tscn): every picture is on
## one, under the name the game gives its move or sign.
func _test_the_sample_sheets_show_every_picture(tree: SceneTree) -> void:
	var sheets: Control = (load("res://tests/dev/battle_pictures.tscn") as PackedScene).instantiate()
	tree.root.add_child(sheets)
	var shown: Dictionary[StringName, bool] = {}
	var unnamed: Array[String] = []
	var titles: Array[String] = []
	for page: RefCounted in sheets.get("pages"):
		titles.append(page.get("title"))
		for entry: Dictionary in page.get("entries"):
			shown[entry["id"]] = true
			# a sign nobody named would show the tail of its id
			if String(entry["name"]).is_empty() or String(entry["name"]).contains("."):
				unnamed.append(String(entry["id"]))
	_check(titles == ["基本招式", "柳家拳", "春风快意刀", "封山剑法", "金刚杖法", "流云杖法", "寒雪鞭法", "油流麻香手", "运功", "通用牌", "小图标"], "a sheet for the basic moves, each art that is drawn, the 运功 that are, the stand-in tiles, the signs: %s" % [titles])
	_check(shown.size() == _pictures.ids().size(), "every picture is on a sheet: %d of %d" % [shown.size(), _pictures.ids().size()])
	_check(unnamed.is_empty(), "every picture stands under its name: %s" % [unnamed])
	sheets.call("turn", 1)
	_check(sheets.get("page") == 1, "the sheets turn")
	sheets.free()


## A skill's own moves; none for one that has none (a basic skill, an inner art).
func _moves_of(skill: SkillDefinition) -> Array[CombatActionDefinition]:
	var moves: Array[CombatActionDefinition] = []
	if skill.action_set() != null:
		moves = skill.action_set().actions()
	return moves


## A race's own moves and every verb of weapond.c.
func _basic_moves() -> Array[CombatActionDefinition]:
	var moves: Array[CombatActionDefinition] = []
	var tables: CombatActionTables = GameContent.catalog().combat_actions()
	for race: StringName in tables.race_ids():
		moves.append_array(tables.race_action_set(race).actions())
	moves.append_array(tables.verb_actions())
	return moves


## The beasts' moves by beast.c's verb, and under `default` the blow of a beast that has none.
func _beast_moves() -> Dictionary[StringName, CombatActionDefinition]:
	var moves: Dictionary[StringName, CombatActionDefinition] = {&"default": BeastCombatActionDefinitions.default_action()}
	for verb: StringName in BeastCombatActionDefinitions.VERBS:
		moves[verb] = BeastCombatActionDefinitions.action(verb)
	return moves


## The functions the game has of each kind of special, by BattlePictures' group.
func _special_functions() -> Dictionary[String, Array]:
	return {
		BattlePictures.PERFORM: SpecialFunctions.PERFORMS,
		BattlePictures.EXERT: ExertFunctions.LABELS.keys(),
		BattlePictures.CAST: SpecialFunctions.CASTS,
		BattlePictures.SCRIBE: SpecialFunctions.SCRIBES,
		BattlePictures.CONJURE: SpecialFunctions.CONJURES,
	}


func _inks() -> BattlePictures.Inks:
	return BattlePictures.Inks.new(INK, THIN, LIGHT, ACCENT)


## The sheets as tools/ui/battle_pictures.py wrote them, each read as the file it is, with
## where bake.json says each picture lies.
func _read_the_bake() -> void:
	var bake: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BattlePictures.BAKE))
	for index: int in BattlePictures.INK_LETTERS.size():
		_held[String(bake["inks"][BattlePictures.INK_LETTERS[index]]).hex_to_int()] = index
	for sheet: String in bake["sheets"]:
		var entry: Dictionary = bake["sheets"][sheet]
		var file: Image = Image.load_from_file(ProjectSettings.globalize_path(BattlePictures.DIRECTORY + sheet + ".png"))
		var side: int = int(entry["cell"])
		var columns: int = int(entry["columns"])
		var listed: Array = entry["pictures"]
		for index: int in listed.size():
			@warning_ignore("integer_division")
			_drawn[StringName(listed[index])] = [file, Vector2i(index % columns, index / columns) * side, side]


## Where image(id, inks) is not its picture's dots painted in `colours` (one for each of
## INK_LETTERS); `used` counts the dots of each ink.
func _mispainted(ids: Array[StringName], inks: BattlePictures.Inks, colours: Array[Color], used: Dictionary[int, int] = {}) -> Array[String]:
	var wrong: Array[String] = []
	for id: StringName in ids:
		var image: Image = _pictures.image(id, inks)
		var file: Image = _drawn[id][0]
		var at: Vector2i = _drawn[id][1]
		var side: int = _drawn[id][2]
		if image == null or file == null or image.get_size() != Vector2i(side, side):
			wrong.append("%s (no picture of its size)" % id)
			continue
		for y: int in side:
			for x: int in side:
				var source: Color = file.get_pixel(at.x + x, at.y + y)
				var dot: Color = image.get_pixel(x, y)
				if source.a8 == 0:
					if dot.a8 != 0:
						wrong.append("%s at %d,%d: a dot where none is drawn" % [id, x, y])
					continue
				var ink: int = _held.get((source.r8 << 16) | (source.g8 << 8) | source.b8, -1)
				if ink < 0:
					wrong.append("%s at %d,%d: the sheet holds %s, which is no ink" % [id, x, y, source.to_html()])
					continue
				used[ink] = used.get(ink, 0) + 1
				var want: Color = colours[ink]
				if dot.r8 != want.r8 or dot.g8 != want.g8 or dot.b8 != want.b8 or dot.a8 != roundi(want.a * source.a8):
					wrong.append("%s at %d,%d: %s for ink %s, not %s" % [id, x, y, dot.to_html(), BattlePictures.INK_LETTERS[ink], want.to_html()])
	return wrong


func _dots(image: Image) -> int:
	var count: int = 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			count += 1 if image.get_pixel(x, y).a > 0.0 else 0
	return count


func _has_colour(image: Image, colour: Color) -> bool:
	for y: int in image.get_height():
		for x: int in image.get_width():
			var dot: Color = image.get_pixel(x, y)
			if dot.a > 0.0 and _nearest(dot, [colour]) == 0:
				return true
	return false


## Which of `colours` a dot is (its alpha aside), -1 for none of them.
func _nearest(dot: Color, colours: Array[Color]) -> int:
	for index: int in colours.size():
		var colour: Color = colours[index]
		if absf(dot.r - colour.r) + absf(dot.g - colour.g) + absf(dot.b - colour.b) <= 2.5 / 255.0:
			return index
	return -1


func _check(ok: bool, label: String) -> bool:
	assertions += 1
	if not ok:
		failures.append("battle pictures: " + label)
	return ok
