extends Control

## Dev only: the battle's pictures (BattlePictures), a sheet at a time, with the game's own
## names: the basic moves, each art with its 绝招, the 运功, the spells, the beasts, the tiles of
## the basic skills, the signs. To judge a drawing, and to print the sample sheets the
## owner looks at before a batch goes into the game (战斗界面重做 第五节). Open
## battle_pictures.tscn in the editor and press F6; ← → turn the sheets. Run with
## `-- --shots <folder>` it writes every sheet there as a PNG and quits. tests/ never reaches
## a release.
##
## Each picture is shown big, on its tile, small as another page would show it, and small and
## dimmed as when it cannot be chosen. The tile and the colours are the draft's, enough to judge a
## picture by; the interface's own come with 包 2 and take their place here.

const PERFORM: StringName = &"perform"
const EXERT: StringName = &"exert"
const BRIGHT: Dictionary[StringName, Color] = {
	CombatMoveTags.QUICK: Color("e9bf3f"), CombatMoveTags.HEAVY: Color("df4a30"), CombatMoveTags.GUARD: Color("5f9bd8"),
	CombatMoveTags.FEINT: Color("b57cc9"), CombatMoveTags.NONE: Color("8a7f72"), PERFORM: Color("f0c860"), EXERT: Color("8fb35c"),
}
const DEEP: Dictionary[StringName, Color] = {
	CombatMoveTags.QUICK: Color("3a2f0f"), CombatMoveTags.HEAVY: Color("3d1410"), CombatMoveTags.GUARD: Color("14273a"),
	CombatMoveTags.FEINT: Color("2c1a36"), CombatMoveTags.NONE: Color("26211d"), PERFORM: Color("3a2a10"), EXERT: Color("1f2a14"),
}
const VERDICT_COLOURS: Dictionary[int, Color] = {
	CombatForecast.Verdict.SURE_WIN: Color("8fc46a"), CombatForecast.Verdict.FAVOURED: Color("8fc46a"), CombatForecast.Verdict.EVEN: Color("e9bf3f"),
	CombatForecast.Verdict.UNFAVOURED: Color("df4a30"), CombatForecast.Verdict.SURE_LOSS: Color("df4a30"),
}
const INK := Color("2b190f")
const THIN := Color("8c6a4c")
const LIGHT := Color("fff6de")
const PAPER := Color("efe2c2")
const PAPER_EDGE := Color("b99f73")
const BLACK := Color("0d0a0a")
const GOLD := Color("d9a441")
const GOLD_PALE := Color("f6dc8f")
const GROUND := Color("1a1410")
## The orders of the battle's own controls and 克 / 怕 / 平, which no table in the rules names.
const SIGN_WORDS: Dictionary[String, String] = {
	"rel.beats": "克", "rel.loses": "怕", "rel.even": "平",
	"order.exert": "运功", "order.cast": "施法", "order.pass": "收势", "order.hold": "按刀", "order.charge": "蓄势",
	"order.cancel": "取消", "order.enforce": "加力", "order.auto": "全自动", "order.speed": "速度", "order.lock": "锁定",
	"order.choose": "连战选招", "order.flee": "逃跑", "order.surrender": "投降", "order.finish": "了结", "order.spare": "放过",
	"order.log": "战斗记录", "order.more": "更多", "order.names": "看字", "order.attack": "攻击",
	"reason.alarm": "停手 · 险", "reason.chance": "停手 · 机会",
	"state.down": "倒地", "state.dead": "阵亡",
}
## A move's entry: the picture four times its size, its tile beside it.
const BIG: int = 4
const MOVE_COLUMNS: int = 6
const MOVE_CELL := Vector2(204, 178)
const SIGN_COLUMNS: int = 10
const SIGN_CELL := Vector2(124, 112)
const TOP: float = 78.0
const LEFT: float = 32.0


class Page:
	extends RefCounted
	var title: String
	var note: String
	var signs: bool = false
	## {id, name, word, tag, cost, colour?}
	var entries: Array[Dictionary] = []


var pages: Array[Page] = []
var page: int = 0
var _pictures: BattlePictures
var _font: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pictures = BattlePictures.shared()
	_font = GameTheme.pixel_font()
	_build_pages()
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var at: int = arguments.find("--shots")
	if at >= 0 and at + 1 < arguments.size():
		_shoot.call_deferred(arguments[at + 1])


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.keycode in [KEY_RIGHT, KEY_DOWN, KEY_PAGEDOWN, KEY_SPACE]:
		turn(1)
	elif key.keycode in [KEY_LEFT, KEY_UP, KEY_PAGEUP]:
		turn(-1)


func turn(by: int) -> void:
	page = posmod(page + by, pages.size())
	queue_redraw()


func _shoot(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	for index: int in pages.size():
		page = index
		queue_redraw()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var path: String = folder.path_join("%02d_%s.png" % [index + 1, pages[index].title])
		get_viewport().get_texture().get_image().save_png(path)
		print("battle pictures: ", path)
	get_tree().quit()


func _build_pages() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var rules: CombatBeatRules = catalog.pacing().beat_rules()
	var basic := Page.new()
	basic.title = "基本招式"
	basic.note = "拳脚五式，兵器十二式：没学功夫的人、拿什么兵器都用得上的招。"
	var tables: CombatActionTables = catalog.combat_actions()
	for race: StringName in tables.race_ids():
		for action: CombatActionDefinition in tables.race_action_set(race).actions():
			basic.entries.append(_move_entry(action, rules))
	for action: CombatActionDefinition in tables.verb_actions():
		basic.entries.append(_move_entry(action, rules))
	pages.append(basic)
	for skill_id: StringName in catalog.skill_ids():
		var skill: SkillDefinition = catalog.skill(skill_id)
		var art := Page.new()
		art.title = skill.display_name
		if skill.action_set() != null:
			for action: CombatActionDefinition in skill.action_set().actions():
				if _pictures.has(action.action_id):
					art.entries.append(_move_entry(action, rules))
		for function_id: StringName in skill.perform_functions:
			var id: StringName = BattlePictures.special_id(BattlePictures.PERFORM, function_id)
			if _pictures.has(id):
				art.entries.append({
					"id": id, "name": SpecialFunctions.perform(function_id).label, "word": "绝招", "tag": PERFORM,
					"cost": rules.cost_of_action(CombatBeatRules.perform_key(function_id)),
				})
		if not art.entries.is_empty():
			art.note = "一门功夫一路意象。金牌是绝招。"
			pages.append(art)
	# 运功: several inner arts share one function, so each is shown once, on a sheet of its own
	var exerts := Page.new()
	exerts.title = "运功"
	exerts.note = "画的是它补什么、做什么。补气、神、精的三样，颜色跟着规矩走：气红、神蓝、精金。"
	for function_id: StringName in ExertFunctions.ORDER:
		var id: StringName = BattlePictures.special_id(BattlePictures.EXERT, function_id)
		if _pictures.has(id):
			exerts.entries.append({"id": id, "name": ExertFunctions.LABELS[function_id], "word": "运功", "tag": EXERT, "cost": rules.cost_of_action(&"exert")})
	if not exerts.entries.is_empty():
		pages.append(exerts)
	# 法术, 符 and 神通: on the gold tile the battle gives them, as a 绝招's
	var magic := Page.new()
	magic.title = "法术和神通"
	magic.note = "茅山和绝尘的法术、一张符、山烟寺的神通。战斗里和绝招一样是金牌。"
	for function_id: StringName in SpecialFunctions.CASTS:
		var spell: CastFunction = SpecialFunctions.cast(function_id)
		var named: Array[String] = [spell.label, spell.self_label, spell.world_label]
		magic.entries.append(_magic_entry(BattlePictures.CAST, function_id, named.filter(func(label: String) -> bool: return not label.is_empty())[0], "法术"))
	for function_id: StringName in SpecialFunctions.SCRIBES:
		magic.entries.append(_magic_entry(BattlePictures.SCRIBE, function_id, "僵尸追魂符", "符"))
	for function_id: StringName in SpecialFunctions.CONJURES:
		magic.entries.append(_magic_entry(BattlePictures.CONJURE, function_id, SpecialFunctions.conjure(function_id).label, "神通"))
	pages.append(magic)
	var beasts := Page.new()
	beasts.title = "野兽"
	beasts.note = "野兽的四招；没有招名的那些，出手时用最后一张。"
	for verb: StringName in BeastCombatActionDefinitions.VERBS:
		beasts.entries.append(_move_entry(BeastCombatActionDefinitions.action(verb), rules))
	var plain: Dictionary = _move_entry(BeastCombatActionDefinitions.default_action(), rules)
	plain["name"] = "（没有招名）"
	beasts.entries.append(plain)
	pages.append(beasts)
	var kinds := Page.new()
	kinds.title = "通用牌"
	kinds.note = "一门基本功一张。招和绝招都有自己的画；万一哪个没有，用它所属那门基本功的牌顶着。"
	for id: StringName in _pictures.ids():
		if String(id).begins_with("kind:"):
			var basic_skill: SkillDefinition = catalog.skill(StringName(String(id).trim_prefix("kind:")))
			kinds.entries.append({"id": id, "name": basic_skill.display_name if basic_skill != null else "别的", "word": "", "tag": CombatMoveTags.NONE, "cost": 0})
	pages.append(kinds)
	var signs := Page.new()
	signs.title = "小图标"
	signs.note = "类别、克怕平、姿态、命令、状态、得拍的来历、预判。圆章上是金的，纸上是墨的。"
	signs.signs = true
	var words: Dictionary[StringName, Dictionary] = _sign_words()
	for id: StringName in _pictures.ids():
		if String(id).begins_with("sign:"):
			var entry: Dictionary = {"id": id, "name": String(id).trim_prefix("sign:"), "word": "", "tag": CombatMoveTags.NONE, "cost": 0}
			entry.merge(words.get(id, {}), true)
			signs.entries.append(entry)
	pages.append(signs)


## A 法术, a 符 or a 神通: on the gold tile, with no price (it is the art's, not the spell's).
func _magic_entry(group: String, function_id: StringName, label: String, word: String) -> Dictionary:
	return {"id": BattlePictures.special_id(group, function_id), "name": label, "word": word, "tag": PERFORM, "cost": 0}


func _move_entry(action: CombatActionDefinition, rules: CombatBeatRules) -> Dictionary:
	return {"id": action.action_id, "name": action.display_name, "word": CombatMoveTags.label(action.tag), "tag": action.tag, "cost": rules.cost_of_tag(action.tag)}


## Each sign's word, from the tables that own it, and the colour it would be shown in.
func _sign_words() -> Dictionary[StringName, Dictionary]:
	var words: Dictionary[StringName, Dictionary] = {}
	for key: String in SIGN_WORDS:
		words[StringName("sign:" + key)] = {"name": SIGN_WORDS[key]}
	for tag: StringName in CombatMoveTags.LABELS:
		words[BattlePictures.tag_sign(tag)] = {"name": CombatMoveTags.label(tag), "seal": BRIGHT[tag]}
	words[BattlePictures.unread_sign()] = {"name": "读不出", "seal": BRIGHT[CombatMoveTags.NONE]}
	for stance: int in CombatStance.STORAGE:
		words[BattlePictures.stance_sign(stance as CombatStance.Value)] = {"name": CombatStance.label(stance)}
	for earn: StringName in CombatSchoolSkeleton.EARNS:
		words[BattlePictures.earn_sign(earn)] = {"name": CombatSchoolSkeleton.EARN_LABELS[earn]}
	for verdict: int in CombatForecast.Verdict.values():
		words[BattlePictures.verdict_sign(verdict as CombatForecast.Verdict)] = {"name": CombatForecast.VERDICT_WORDS[verdict], "colour": VERDICT_COLOURS[verdict]}
	for condition: StringName in BattleConditionTags.LABELS:
		words[BattleConditionTags.sign_of(condition)] = {"name": BattleConditionTags.LABELS[condition], "own": true}
	return words


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), GROUND)
	if pages.is_empty():
		return
	var shown: Page = pages[page]
	_text(Vector2(LEFT, 30), shown.title, 28, GOLD_PALE)
	_text(Vector2(LEFT, 58), shown.note, 14, Color(PAPER, 0.7))
	_text(Vector2(size.x - LEFT - 200, 30), "%d / %d   ← →" % [page + 1, pages.size()], 14, Color(PAPER, 0.5), HORIZONTAL_ALIGNMENT_RIGHT, 200.0)
	var columns: int = SIGN_COLUMNS if shown.signs else MOVE_COLUMNS
	var cell: Vector2 = SIGN_CELL if shown.signs else MOVE_CELL
	for index: int in shown.entries.size():
		@warning_ignore("integer_division")
		var at := Vector2(LEFT + (index % columns) * cell.x, TOP + (index / columns) * cell.y)
		if shown.signs:
			_draw_sign(at, shown.entries[index])
		else:
			_draw_move(at, shown.entries[index])


func _draw_move(at: Vector2, entry: Dictionary) -> void:
	var tag: StringName = entry["tag"]
	var gold: bool = tag == PERFORM
	var side: float = 28.0 * BIG
	# big: on paper, or on the dark for a 绝招
	var window := Rect2(at, Vector2(side, side))
	draw_rect(window.grow(2.0), BLACK)
	draw_rect(window, DEEP[tag].lerp(BLACK, 0.45) if gold else PAPER)
	draw_texture_rect(_pictures.texture(entry["id"], _inks_of(entry)), window, false)
	# its tile; under it the small one of another page, plain and dimmed
	_draw_tile(at + Vector2(side + 10.0, 0.0), entry)
	var small := Rect2(at + Vector2(side + 10.0, 112.0), Vector2(32, 32))
	draw_rect(small, BRIGHT[tag])
	draw_rect(small.grow(-2.0), DEEP[tag].lerp(BLACK, 0.45) if gold else PAPER)
	draw_texture_rect(_pictures.texture(entry["id"], _inks_of(entry)), small.grow(-2.0), false)
	var dimmed := Rect2(small.position + Vector2(40, 0), small.size)
	draw_rect(dimmed, BRIGHT[tag].darkened(0.5))
	draw_rect(dimmed.grow(-2.0), (DEEP[tag].lerp(BLACK, 0.45) if gold else PAPER).darkened(0.55))
	draw_texture_rect(_pictures.texture(entry["id"], _inks_of(entry, 0.5)), dimmed.grow(-2.0), false)
	_text(at + Vector2(0, side + 16.0), entry["name"], 16, LIGHT)
	if not String(entry["word"]).is_empty():
		_text(at + Vector2(0, side + 36.0), "%s · %d 拍" % [entry["word"], entry["cost"]] if int(entry["cost"]) > 0 else String(entry["word"]), 13, BRIGHT[tag])


## The draft's tile, its top left at `at`: a plate in the tag's colour, the picture's window,
## the diamonds of what it costs.
func _draw_tile(at: Vector2, entry: Dictionary) -> void:
	var tag: StringName = entry["tag"]
	var gold: bool = tag == PERFORM
	var w: float = 72.0
	var h: float = 104.0
	var cut: float = 9.0
	var body := PackedVector2Array([
		at + Vector2(cut, 0), at + Vector2(w - cut, 0), at + Vector2(w, cut), at + Vector2(w, h), at + Vector2(0, h), at + Vector2(0, cut),
	])
	draw_colored_polygon(body, BRIGHT[tag])
	draw_colored_polygon(_inset(body, 3.0), DEEP[tag])
	draw_colored_polygon(_inset(body, 4.0), DEEP[tag].lerp(BRIGHT[tag], 0.16))
	var window := Rect2(at + Vector2(8, 22), Vector2(56, 56))
	if gold:
		draw_rect(window, DEEP[tag].lerp(BLACK, 0.45))
		draw_rect(window, Color(BRIGHT[tag], 0.55), false, 1.0)
	else:
		draw_rect(window, PAPER)
		draw_rect(Rect2(window.position, Vector2(window.size.x, 3.0)), Color(PAPER_EDGE, 0.55))
		draw_rect(window, PAPER_EDGE, false, 1.0)
	draw_texture_rect(_pictures.texture(entry["id"], _inks_of(entry)), window, false)
	var cost: int = entry["cost"]
	for index: int in cost:
		var centre: Vector2 = at + Vector2(w * 0.5 - 7.0 * (cost - 1) + 14.0 * index, h - 11.0)
		_diamond(centre, 6.5, BLACK)
		_diamond(centre, 5.0, GOLD_PALE)


func _draw_sign(at: Vector2, entry: Dictionary) -> void:
	var id: StringName = entry["id"]
	var accent: Color = entry.get("colour", Color(0, 0, 0, 0))
	if accent.a <= 0.0 and not entry.get("own", false):
		accent = GOLD
	var ground := Color("2a1d17")
	var on_dark := BattlePictures.Inks.new(GOLD_PALE, Color("7a5a2a"), LIGHT, accent)
	var on_paper := BattlePictures.Inks.new(INK, THIN, LIGHT, accent.darkened(0.12) if accent.a > 0.0 else accent)
	if entry.has("seal"):
		# a tag's sign stands on a seal of the tag's colour, and in that colour on paper
		var seal: Color = entry["seal"]
		ground = seal.darkened(0.12)
		on_dark = BattlePictures.Inks.new(LIGHT, seal.darkened(0.5), LIGHT, LIGHT)
		on_paper = BattlePictures.Inks.new(seal.darkened(0.35), seal.darkened(0.1), LIGHT, seal.darkened(0.35))
	# big, then on a round seal as the battle shows an order, then small on paper
	var big := Rect2(at, Vector2(64, 64))
	draw_rect(big.grow(2.0), BLACK)
	draw_rect(big, ground)
	draw_texture_rect(_pictures.texture(id, on_dark), big, false)
	var centre: Vector2 = at + Vector2(64 + 8 + 22, 22)
	draw_circle(centre, 22.0, BLACK)
	draw_circle(centre, 19.0, GOLD)
	draw_circle(centre, 16.0, ground)
	draw_texture_rect(_pictures.texture(id, on_dark), Rect2(centre - Vector2(12, 12), Vector2(24, 24)), false)
	var paper := Rect2(at + Vector2(64 + 8 + 2, 46), Vector2(20, 20))
	draw_rect(paper, PAPER)
	draw_texture_rect(_pictures.texture(id, on_paper), paper.grow(-2.0), false)
	_text(at + Vector2(0, 80), entry["name"], 14, LIGHT)


## The colours a picture takes on its tile: ink on paper with the tag's colour, a touch darker
## than on the plate; pale gold on the dark for a 绝招. `dim`: how far towards the dark.
## The colours an entry's picture is shown in: a 运功's keeps the colour of what it restores.
func _inks_of(entry: Dictionary, dim: float = 0.0) -> BattlePictures.Inks:
	var tag: StringName = entry["tag"]
	if tag == EXERT:
		return BattlePictures.Inks.new(INK, THIN.darkened(dim), LIGHT.darkened(dim), _pictures.own_accent(entry["id"]).darkened(dim))
	return _inks(tag, tag == PERFORM, dim)


func _inks(tag: StringName, gold: bool, dim: float = 0.0) -> BattlePictures.Inks:
	if gold:
		return BattlePictures.Inks.new(GOLD_PALE.darkened(dim), Color(GOLD, 0.75).darkened(dim), LIGHT.darkened(dim), BRIGHT[tag].darkened(dim))
	return BattlePictures.Inks.new(INK, THIN.darkened(dim), LIGHT.darkened(dim), BRIGHT[tag].darkened(0.12).darkened(dim))


func _inset(points: PackedVector2Array, by: float) -> PackedVector2Array:
	var got: Array[PackedVector2Array] = Geometry2D.offset_polygon(points, -by, Geometry2D.JOIN_MITER)
	return got[0] if got.size() > 0 else points


func _diamond(centre: Vector2, radius: float, colour: Color) -> void:
	draw_colored_polygon(PackedVector2Array([centre + Vector2(0, -radius), centre + Vector2(radius, 0), centre + Vector2(0, radius), centre + Vector2(-radius, 0)]), colour)


func _text(at: Vector2, words: String, text_size: int, colour: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, wide: float = -1.0) -> void:
	draw_string(_font, Vector2(roundf(at.x), roundf(at.y + text_size * 0.36)), words, align, wide, text_size, colour)
