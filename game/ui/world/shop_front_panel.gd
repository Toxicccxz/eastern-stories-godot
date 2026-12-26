class_name ShopFrontPanel
extends PanelContainer

## A keeper's own list and buy (NpcShopFront, shen.c) as the player reads them:
## what list writes, a 购买 button, and the keeper's answer. ShopFrontService gives it
## the lines. On the interaction popup's paper (DECISIONS「交互窗口」) what list writes is one
## paragraph the paper wraps (the MUD's own line breaks gone), 你看到: a small heading over it,
## 购买 at the right under it.
signal buy_requested

var listing: Label
var answer: Label
var buy_button: Button
var _heading: InteractionPanel.Caption
var _lines: Array[String] = []
var _hosted: bool = false


func _init() -> void:
	name = "Panel"
	var rows: VBoxContainer = VBoxContainer.new()
	rows.name = "Rows"
	rows.add_theme_constant_override("separation", 10)
	add_child(rows)
	_heading = InteractionPanel.Caption.new()
	_heading.name = "Heading"
	_heading.hide()
	rows.add_child(_heading)
	listing = Label.new()
	listing.name = "Listing"
	listing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(listing)
	buy_button = Button.new()
	buy_button.name = "Buy"
	buy_button.text = "购买"
	buy_button.theme_type_variation = &"PrimaryButton"
	buy_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	buy_button.custom_minimum_size = Vector2(120, 44)
	buy_button.pressed.connect(func() -> void: buy_requested.emit())
	rows.add_child(buy_button)
	answer = Label.new()
	answer.name = "Answer"
	answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(answer)


## list's lines; the last answer is cleared.
func show_listing(lines: Array[String]) -> void:
	_lines = lines.duplicate()
	ActionFeedback.clear_for(answer)
	answer.text = ""
	_write()


## buy's lines.
func show_answer(lines: Array[String]) -> void:
	answer.text = "\n".join(lines)
	# This keeper's buy_item() gives a refusal, never a payment or an item.
	if not lines.is_empty():
		ActionFeedback.pulse(answer, false)


func hosted_in_popup(hosted: bool) -> void:
	_hosted = hosted
	add_theme_stylebox_override("panel", StyleBoxEmpty.new()) if hosted else remove_theme_stylebox_override("panel")
	buy_button.size_flags_horizontal = Control.SIZE_SHRINK_END if hosted else Control.SIZE_SHRINK_BEGIN
	_write()


## What list wrote: as written in the frame alone; on paper its first line (你看到:) the
## heading, the rest one paragraph.
func _write() -> void:
	var paper: bool = _hosted and _lines.size() > 1
	_heading.visible = paper
	if paper:
		_heading.text = _lines[0].trim_suffix(":").trim_suffix("：") # NO_TRANSLATE
		var rest: PackedStringArray = []
		for line: String in _lines.slice(1):
			rest.append(LedgerRow.paragraph(line))
		listing.text = "\n".join(rest)
	else:
		listing.text = "\n".join(_lines)
