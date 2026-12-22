class_name StatCell
extends Label
## One number on a page (现代基线 C; DECISIONS「数值用到才出现」): the mouse rests on it for its
## line, the keys and the pad stop on it (FocusTip shows the same line).


func _init(node_name: String) -> void:
	name = node_name
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	# Filled in the shown language (tr()).
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func show_stat(text_now: String, hint: String) -> void:
	text = text_now
	tooltip_text = hint
	# The menu's layout wraps a flow's labels at the width their text had: a number that
	# grew since then stays on one line.
	if get_parent() is FlowContainer:
		autowrap_mode = TextServer.AUTOWRAP_OFF


## The number's name and its line from the table, in the shown language.
static func stat_name(stat_id: StringName) -> String:
	var stat: StatDisplayDefinition = GameContent.catalog().stats_display().stat(stat_id)
	return "" if stat == null else TranslationServer.translate(stat.display_name)


static func stat_hint(stat_id: StringName) -> String:
	var stat: StatDisplayDefinition = GameContent.catalog().stats_display().stat(stat_id)
	return "" if stat == null else TranslationServer.translate(stat.hint)


## How wide `label`'s words are on one line.
static func text_width(label: Label) -> float:
	return label.get_theme_font(&"font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size(&"font_size")).x


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
		queue_redraw()


func _draw() -> void:
	frame(self)


## The hand on `item`, a thing on paper: one rim in the lacquer, as PaperTheme's buttons wear.
## Called while `item` draws.
static func frame(item: Control) -> void:
	if item.has_focus():
		item.draw_rect(Rect2(Vector2.ZERO, item.size).grow(1), HudArt.RED, false, 2)
