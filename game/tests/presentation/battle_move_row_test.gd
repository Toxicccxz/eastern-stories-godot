extends RefCounted

## 招式排 (战斗界面重做 包 5, DECISIONS「别的界面用同一套画」): a school's moves laid as the fight
## lays them — its order, its key numbers, what is not read after them under one 「？」 in the
## school's own order; a run of one tag kept whole where the row folds; an arrow only where one
## run beats the next on the same line; the tile pointed at says its name at once and its slip
## after a moment, under it where there is no room above. And what stands beside it in the pack:
## the 见识录's tiles, what ails one in small pictures, the 绝招 leaves' own pictures.
var _count: int = 0
var _failures: Array[String] = []
var _catalog: ContentCatalog


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_catalog = GameContent.catalog()
	_test_order()
	_test_unread()
	# run_suite starts at 64×64: the row's places below need a 1280×720 window.
	var window: Vector2i = tree.root.size
	tree.root.size = Vector2i(1280, 720)
	await _test_layout(tree)
	await _test_pointing(tree)
	tree.root.size = window
	_test_codex()
	_test_signs()
	_test_leaves()
	return {"assertions": _count, "failures": _failures}


func _moves(skill_id: StringName, state: CharacterState, owned: bool) -> Array[BattleMoveRow.Piece]:
	return BattleMoveRow.moves_of(_catalog.skill(skill_id).action_set().actions(), state, _catalog, &"sword", owned)


func _swordsman() -> CharacterState:
	var state := CharacterState.new()
	state.skills.set_raw_level(&"fonxansword", 8)
	return state


## The order and the numbers a fight gives the same moves (BattleHudDeck: by tag, as keys 1 to 8).
func _test_order() -> void:
	var pieces: Array[BattleMoveRow.Piece] = _moves(&"fonxansword", _swordsman(), true)
	var tags: Array = pieces.map(func(piece: BattleMoveRow.Piece) -> StringName: return piece.tag)
	var sorted: Array = tags.duplicate()
	sorted.sort_custom(func(a: StringName, b: StringName) -> bool: return BattleHudPaint.TAGS.find(a) < BattleHudPaint.TAGS.find(b))
	_check(pieces.size() == 8 and tags == sorted and tags[0] == CombatMoveTags.QUICK and tags[-1] == CombatMoveTags.FEINT, "quick, heavy, guard, feint: %s" % [tags])
	_check(pieces.map(func(piece: BattleMoveRow.Piece) -> String: return piece.number) == ["1", "2", "3", "4", "5", "6", "7", "8"], "the keys of the fight")
	_check(pieces.all(func(piece: BattleMoveRow.Piece) -> bool: return piece.read and BattlePictures.shared().has(piece.picture) and piece.picture == piece.id and not piece.text.is_empty()), "each with its own picture and words")
	var costs: Array = pieces.map(func(piece: BattleMoveRow.Piece) -> int: return piece.cost)
	_check(costs == tags.map(func(tag: StringName) -> int: return _catalog.pacing().beat_rules().cost_of_tag(tag)), "their price in beats: %s" % [costs])


## One who has not learned the school: every picture, no tag, no price, no key.
func _test_unread() -> void:
	var state := CharacterState.new()
	var actions: Array[CombatActionDefinition] = _catalog.skill(&"fonxansword").action_set().actions()
	var pieces: Array[BattleMoveRow.Piece] = _moves(&"fonxansword", state, false)
	_check(pieces.map(func(piece: BattleMoveRow.Piece) -> StringName: return piece.id) == actions.map(func(move: CombatActionDefinition) -> StringName: return move.action_id), "in the school's own order, which tells no tag")
	_check(pieces.all(func(piece: BattleMoveRow.Piece) -> bool: return not piece.read and not piece.owned and piece.tag.is_empty() and piece.cost == 0 and piece.number.is_empty() and BattlePictures.shared().has(piece.picture)), "a picture and nothing told")
	var told: String = pieces[0].sub + pieces[0].text
	_check(not told.contains("拍") and not ["快：", "重：", "守：", "虚："].any(func(word: String) -> bool: return told.contains(word)), "its slip does not tell either: " + told)
	# One watched till it is read stands first; the others keep their order after it.
	for i: int in _catalog.pacing().decision_rules().recognise_after:
		MoveRecognition.note(state, actions[3].action_id)
	pieces = _moves(&"fonxansword", state, false)
	_check(pieces[0].id == actions[3].action_id and pieces[0].read and pieces[0].number.is_empty() and pieces[1].id == actions[0].action_id and pieces.size() == actions.size(), "read: first, with its tag, no key of theirs")


func _test_layout(tree: SceneTree) -> void:
	var row := BattleMoveRow.new()
	tree.root.add_child(row)
	row.size = Vector2(700, 100)
	row.show_pieces(_moves(&"fonxansword", _swordsman(), true))
	await tree.process_frame
	_check(row._runs.size() == 4 and row._runs.all(func(run: BattleMoveRow.Run) -> bool: return run.top == 0.0), "four runs on one line")
	_check(row._runs.map(func(run: BattleMoveRow.Run) -> bool: return run.beats_next) == [CombatMoveTags.beats(&"quick", &"heavy"), CombatMoveTags.beats(&"heavy", &"guard"), CombatMoveTags.beats(&"guard", &"feint"), false], "an arrow where one beats the next")
	var one: float = row.custom_minimum_size.y
	row.size.x = row.wide() - 10.0
	await tree.process_frame
	_check(row._runs.size() == 4 and row._runs[2].top == 0.0 and row._runs[3].top > 0.0 and not row._runs[2].beats_next, "narrower: the last run goes down whole, no arrow onto another line")
	_check(row.custom_minimum_size.y > one * 1.8 and row.hits.all(func(hit: Button) -> bool: return hit.get_rect().end.x <= row.size.x + 0.5), "and the row asks for both lines")
	row.size.x = row.tile_size().x + 4.0
	await tree.process_frame
	_check(row._runs.size() == 8 and row.hits.all(func(hit: Button) -> bool: return hit.position.x >= 0.0 and hit.get_rect().end.x <= row.size.x + 0.5), "one tile wide: a run parts under its own seal")
	row.show_pieces([])
	_check(row.hits.is_empty() and row.custom_minimum_size.y == 0.0 and row.entry() == null, "nothing to show: no room taken")
	row.empty = "没有招式"
	_check(row.custom_minimum_size.y == row.line_height() + 2.0, "with a word for it: a line's room kept")
	row.empty = ""
	row.free()


func _test_pointing(tree: SceneTree) -> void:
	var row := BattleMoveRow.new()
	tree.root.add_child(row)
	row.position = Vector2(20, 400)
	row.size = Vector2(700, 100)
	row.show_pieces(_moves(&"fonxansword", _swordsman(), true))
	await tree.process_frame
	row.hits[2].grab_focus()
	_check(row.pointed_piece() == row.pieces[2] and not row.slip.shown(), "focus points at it; its slip waits")
	row._process(BattleHudPaint.seconds("slip_ms", 500.0) + 0.05)
	_check(row.slip.shown() and row.slip.title() == row.pieces[2].name, "then its slip: " + row.slip.title())
	await _settle(tree, row.slip)
	_check(row.slip.get_global_rect().end.y <= row.hits[2].global_position.y, "over the tile")
	row.hits[3].grab_focus()
	_check(row.pointed_piece() == row.pieces[3] and not row.slip.shown(), "the next one: the slip starts again")
	row.show_pieces(_moves(&"fonxansword", _swordsman(), true))
	_check(row.hits[3].has_focus(), "the same moves again: nothing is built anew")
	# The same moves told otherwise: the tile under the hand stays, its slip opens with the new words.
	var same: Button = row.hits[3]
	row._process(1.0)
	var otherwise: Array[BattleMoveRow.Piece] = _moves(&"fonxansword", _swordsman(), true)
	otherwise[3].text = "换了一句"
	row.show_pieces(otherwise)
	row._process(0.01)
	_check(is_same(row.hits[3], same) and same.has_focus() and row.slip.shown() and row.slip._text.text == "换了一句", "other words for the same moves: the slip says them (%s)" % row.slip._text.text)
	# The page scrolled: the slip does not stay behind.
	row.position.y -= 40.0
	row._process(0.01)
	_check(not row.slip.shown(), "the row moved: its slip closes")
	row._process(1.0)
	await _settle(tree, row.slip)
	_check(row.slip.shown() and absf(row.slip.get_global_rect().end.y - row.hits[3].global_position.y) < 60.0, "and opens again where the row stands")
	row.position.y += 40.0
	# A page's other controls may hold the focus as the row changes.
	var field := LineEdit.new()
	tree.root.add_child(field)
	field.grab_focus()
	row.show_pieces(_moves(&"liuh-ken", _swordsman(), true))
	_check(field.has_focus(), "a field holding the focus keeps it")
	row.show_pieces(_moves(&"fonxansword", _swordsman(), true))
	field.free()
	row.hits[3].grab_focus()
	row.show_pieces(_moves(&"liuh-ken", _swordsman(), true))
	_check(tree.root.gui_get_focus_owner() == row.hits[3], "other moves: the focus stays on its place")
	# At the top of the screen the slip goes under the row.
	row.position.y = 0.0
	row._point(0)
	row._process(1.0)
	await _settle(tree, row.slip)
	_check(row.slip.shown() and row.slip.global_position.y >= row.hits[0].get_global_rect().end.y, "no room above: under it (%s, %s)" % [row.slip.get_global_rect(), row.hits[0].get_global_rect()])
	row.hide()
	_check(row.pointed_piece() == null and not row.slip.shown(), "the row hidden: the slip goes too")
	row.free()


## Its lines wrap over a frame or two; then as it stands once open.
func _settle(tree: SceneTree, slip: BattleMoveCard) -> void:
	for i: int in 4:
		await tree.process_frame
	slip._open = 1.0


## 见识录: only what was met, how often in the corner, what beats it on the slip.
func _test_codex() -> void:
	var state := CharacterState.new()
	var actions: Array[CombatActionDefinition] = _catalog.skill(&"fonxansword").action_set().actions()
	var enough: int = _catalog.pacing().decision_rules().recognise_after
	for i: int in enough + 3:
		MoveRecognition.note(state, actions[0].action_id)
	MoveRecognition.note(state, actions[2].action_id)
	var moves: CodexContent.Paragraph = null
	for entry: CodexContent.Entry in CodexContent.entries(CodexContent.Section.ARTS, state, _catalog):
		if entry.key == "moves/fonxansword":
			for paragraph: CodexContent.Paragraph in entry.paragraphs:
				if paragraph.kind == CodexContent.Paragraph.Kind.MOVES:
					moves = paragraph
	if moves == null or moves.pieces.size() != 2:
		_check(false, "the two moves met, as tiles")
		return
	var read: BattleMoveRow.Piece = moves.pieces[0]
	var unread: BattleMoveRow.Piece = moves.pieces[1]
	_check(read.id == actions[0].action_id and read.read and read.seen == enough + 3 and read.number.is_empty() and read.text.contains(CombatMoveTags.label(MoveRecognition.weakness(read.tag))), "read: its count, no key, what beats it: " + read.text)
	_check(unread.id == actions[2].action_id and not unread.read and unread.seen == 1 and unread.owned and not unread.text.contains("破绽"), "seen once: a grey tile that tells nothing: " + unread.text)


func _test_signs() -> void:
	var state := CharacterState.new()
	var signs := ConditionSigns.new()
	var system := ConditionSystem.new()
	signs.show_conditions(ConditionSigns.of(state))
	_check(not signs.visible and signs.wide() == 0.0, "nothing ails one: nothing shown")
	for id: StringName in [ConditionIds.SNAKE_POISON, ConditionIds.ROSE_POISON, ConditionIds.DRUNK]:
		state.conditions.add_or_replace_duration(id, 5)
	var ids: Array[StringName] = ConditionSigns.of(state)
	signs.show_conditions(ids)
	_check(signs.visible and signs.signs.size() == 2 and signs.custom_minimum_size.x == signs.wide(), "two poisons share one picture, drink its own: %s" % [signs.signs])
	var names: Array[String] = ConditionSigns.names(ids, system)
	_check(names.size() == 3 and names.has("蛇毒") and names.has("火玫瑰毒") and names.has("醉"), "each by its own name, drink by the fight's word: %s" % [names])
	_check(signs.tooltip_text.split("\n").size() == 3, "the hover says what each does")
	signs.free()


## The tree's 绝招 and 运功 leaves take the fight's pictures; a sealed one tells nothing.
func _test_leaves() -> void:
	var state := _swordsman()
	state.skills.set_raw_level(&"sword", 14)
	state.skills.set_raw_level(&"force", 12)
	state.skills.set_raw_level(&"fonxanforce", 10)
	var bad: Array[String] = []
	var kinds: Dictionary[int, bool] = {}
	for entry: MartialChart.Entry in MartialChart.of(state, _catalog)._entries.values():
		var picture: StringName = MartialChartNode._picture_of(entry)
		if not MartialChartNode.GROUPS.has(entry.kind):
			if not picture.is_empty():
				bad.append("%s has %s" % [entry.key, picture])
			continue
		kinds[entry.kind] = true
		if (picture == BattlePictures.unread_sign()) != (entry.status == MartialChart.Status.SEALED) or not BattlePictures.shared().has(picture):
			bad.append("%s: %s" % [entry.key, picture])
	_check(bad.is_empty() and kinds.has(MartialChart.Kind.PERFORM) and kinds.has(MartialChart.Kind.EXERT), "every leaf has its tile: %s %s" % [kinds.keys(), bad])


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("move row: " + label)
