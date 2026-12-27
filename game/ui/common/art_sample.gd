class_name ArtSample
extends BoxContainer

## An art a master would teach (拜师's question; DECISIONS「跟师父学」): its name, the word of its school's
## way (候隙, 抢压), and its moves as a row of small tiles, dark unless the art is theirs already. Folds the row under the
## name where the paper is narrow. Shows what the content says; nothing of it is pressed.

## The most a tile's picture takes; the dark over those not theirs is BattleMoveRow's.
const TILE: float = 27.0

var row: BattleMoveRow
var title: Label
var way: Label
var _words := HBoxContainer.new()


func _init(skill: SkillDefinition, state: CharacterState) -> void:
	name = "Art_%s" % skill.skill_id
	_words.add_theme_constant_override("separation", 8)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_words)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	title = _word(TranslationServer.translate(skill.display_name), UiPalette.INK)
	if skill.skeleton != null and not skill.skeleton.style_word.is_empty():
		way = _word(TranslationServer.translate(skill.skeleton.style_word), UiPalette.LACQUER)
	row = BattleMoveRow.new()
	row.inert = true
	row.small = true
	row.most = TILE
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.show_pieces(TrainingMoves.offered(skill, state, GameContent.catalog()))
	add_child(row)


func _word(text: String, colour: Color) -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = ShownText.of(text)
	label.add_theme_color_override("font_color", colour)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_child(label)
	return label


## Fold below the name without turning the last page's width into this one's
## minimum. A wide 请教 chart can leave a much narrower 拜师 question behind.
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and row != null and size.x > 0.0:
		# Wrapping labels have a minimum width of one pixel. Share the available
		# width in proportion to their unwrapped text, without imposing a minimum.
		var words: float = 0.0
		for word: Label in _words.get_children():
			var px: int = word.get_theme_font_size("font_size")
			var span: float = ceilf(word.get_theme_font("font").get_string_size(word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + 2.0
			word.size_flags_stretch_ratio = span
			words += span
		if way != null:
			words += _words.get_theme_constant("separation")
		_words.size_flags_stretch_ratio = words
		row.size_flags_stretch_ratio = maxf(1.0, row.wide())
		var fold: bool = words + 8.0 + row.wide() > size.x
		if vertical != fold or not has_theme_constant_override("separation"):
			vertical = fold
			add_theme_constant_override("separation", 2 if fold else 8)
