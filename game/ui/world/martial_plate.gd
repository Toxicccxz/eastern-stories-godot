class_name MartialPlate
extends VBoxContainer

## Native (请教一页 三; DECISIONS「一行一块牌」): one line of the 武学 page's card that trains. Its
## plate does the whole of what it says in one press (练到 14 级, 打坐到 70), about how long that
## takes stands beside it, and under it what bounds it — or, the plate dark, why nothing comes of
## it now.

const Scroll := preload("res://ui/world/martial_scroll.gd")

var plate := Button.new()
var time := Label.new()
var note := Label.new()
## It can be pressed (a run under way darkens it all the same: hold()).
var acts: bool = false
var _row := HFlowContainer.new()


func _init(node_name: String, role: BrushLook.Role = BrushLook.Role.MAIN) -> void:
	name = node_name
	add_theme_constant_override("separation", 4)
	_row.name = "Row"
	_row.add_theme_constant_override("h_separation", 10)
	_row.add_theme_constant_override("v_separation", 4)
	add_child(_row)
	plate.name = "Plate"
	plate.custom_minimum_size = Vector2(80, 40)
	Scroll.button(plate, role)
	_row.add_child(plate)
	time.name = "Time"
	time.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	time.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	Scroll.lettering(time)
	_row.add_child(time)
	note.name = "Note"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(note)
	# (Every word on it is filled in, in the shown language.)
	for written: Control in [plate, time, note]:
		written.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


## What a press does (`word`), how long that takes (`about`), what bounds it (`under`), and its
## hover (`hint`: what each step of it asks).
func offer(word: String, about: String, under: String, hint: String = "") -> void:
	_show(true, word, about, under, hint)


## Nothing comes of it now: the plain verb on a dark plate and, under it, why. `word` "": there is
## no plate at all (a skill that is never practised), the line alone.
func refuse(word: String, why: String) -> void:
	_show(false, word, "", why, "")


func _show(on: bool, word: String, about: String, under: String, hint: String) -> void:
	acts = on
	_row.visible = not word.is_empty()
	plate.text = word
	plate.disabled = not on
	plate.tooltip_text = hint
	time.text = about
	time.visible = not about.is_empty()
	note.text = under
	note.visible = not under.is_empty()
	Scroll.lettering(note, UiPalette.INK_SOFT if on else Scroll.PEN)


## The card has a plate for it at all, lit or dark (whether or not the card shows now).
func has_plate() -> bool:
	return visible and _row.visible


## A run under way (`on`): only its 停止 can be pressed.
func hold(on: bool) -> void:
	plate.disabled = on or not acts
