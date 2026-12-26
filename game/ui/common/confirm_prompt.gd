class_name ConfirmPrompt
extends VBoxContainer

## The one way the game asks before an important or deadly choice (owner,
## 2026-10-06): the question, then the choice and 取消. 取消 takes the focus, so a
## stray Enter or tap does not make the choice. A host shows it inside its own panel
## or opens it in the shared frame; hiding it while it asks answers 取消, so closing
## the panel (关闭, Back) never makes the choice. tell() shows a notice with one
## button instead (the menu's results).
signal confirmed
signal cancelled
## ask_choices(): the answer picked, by its index.
signal chosen(index: int)
## A question or a notice was put on it (its buttons are set in the same frame).
signal worded

## The question's least height and centring (the menu's dialog: 76, centred).
@export var message_min_height: float = 0.0:
	set(value):
		message_min_height = value
		message.custom_minimum_size.y = value
@export var centered: bool = false:
	set(value):
		centered = value
		message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if value else HORIZONTAL_ALIGNMENT_LEFT
		message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if value else VERTICAL_ALIGNMENT_TOP
		_actions.alignment = FlowContainer.ALIGNMENT_CENTER if value else FlowContainer.ALIGNMENT_BEGIN

## The key or pad button that answers 取消 where the prompt is shown (its glyph shows on
## 取消): Esc/B in the shared frame and the shell, the battle's own back button in a fight.
var cancel_action: StringName = &"ui_cancel":
	set(value):
		cancel_action = value
		InputGlyphs.decorate(cancel_button, value)

## What the choice is about, above the question (the interaction popup's confirm pages:
## who the master is, what the spell does); hidden when empty.
var detail: Label
## Shown between them (show_exhibit(): the arts a master teaches, on his 拜师 page); empty as a rule.
var exhibit: VBoxContainer
var message: Label
var confirm_button: Button
var cancel_button: Button
## ask_choices()' answers, in order (hidden by ask() and tell()).
var choice_buttons: Array[Button] = []
var _asking: bool = false
## The buttons' row: under the question from its left edge (a page), or centred with it.
var _actions: HFlowContainer


func _init() -> void:
	name = "ConfirmPrompt"
	add_theme_constant_override("separation", 12)
	detail = Label.new()
	detail.name = "Detail"
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	detail.add_theme_color_override("font_color", DETAIL_COLOR)
	detail.hide()
	add_child(detail)
	exhibit = VBoxContainer.new()
	exhibit.name = "Exhibit"
	exhibit.add_theme_constant_override("separation", 6)
	exhibit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	exhibit.hide()
	add_child(exhibit)
	message = Label.new()
	message.name = "Message"
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(message)
	var actions := HFlowContainer.new()
	actions.name = "Actions"
	actions.alignment = FlowContainer.ALIGNMENT_BEGIN
	_actions = actions
	actions.add_theme_constant_override("h_separation", 12)
	actions.add_theme_constant_override("v_separation", 12)
	add_child(actions)
	confirm_button = _button(actions, "Confirm")
	cancel_button = _button(actions, "Cancel")
	cancel_button.theme_type_variation = &"QuietButton"
	confirm_button.pressed.connect(_answer.bind(true))
	cancel_button.pressed.connect(_answer.bind(false))
	InputGlyphs.decorate(cancel_button, cancel_action)
	# Room for the focused button's outline: a scrolling host clips at its content's edge.
	var room := Control.new()
	room.name = "OutlineRoom"
	room.custom_minimum_size.y = 4
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(room)
	visibility_changed.connect(_on_visibility_changed)


func _button(parent: Node, node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = Vector2(120, 44)
	parent.add_child(button)
	return button


const DETAIL_COLOR: Color = UiPalette.MUTED


## Asks. `text` is the question (a source text, or one already put together in the
## shown language); `choice` and `cancel` are source texts the buttons translate;
## `about` (in the shown language) goes above the question. A `danger` choice (one that
## loses something) is a stroke of dark red, any other of vermilion (BrushLook).
func ask(text: String, choice: String, cancel: String = "取消", about: String = "", danger: bool = false) -> void:
	confirm_button.theme_type_variation = &"DangerButton" if danger else &"PrimaryButton"
	detail.text = ShownText.of(about)
	detail.visible = not about.is_empty()
	_show(text)
	confirm_button.text = choice
	cancel_button.text = cancel
	cancel_button.show()
	_asking = true


## A notice with one button, which answers `confirmed`.
func tell(text: String, acknowledge: String = "确定") -> void:
	confirm_button.theme_type_variation = &"PrimaryButton"
	detail.hide()
	_show(text)
	confirm_button.text = acknowledge
	cancel_button.hide()
	_asking = true


## A question with several answers (an act's `questions`, 番坊 B: the 拜火祠's 火前问话): one
## button an answer (`chosen` with its index), then `cancel` (取消 / 走开, which answers
## `cancelled` as ever). The answers are plain strokes: none is the safe or the dear one.
## `greyed`: the indices shown greyed, not to be picked (an option not open yet, saying why).
func ask_choices(text: String, choices: Array[String], cancel: String = "取消", about: String = "", greyed: Array[int] = []) -> void:
	detail.text = ShownText.of(about)
	detail.visible = not about.is_empty()
	_show(text)
	confirm_button.hide()
	while choice_buttons.size() < choices.size():
		var button: Button = _button(_actions, "Choice%d" % choice_buttons.size())
		button.pressed.connect(_choose.bind(choice_buttons.size()))
		choice_buttons.append(button)
	for index: int in choice_buttons.size():
		var button: Button = choice_buttons[index]
		button.visible = index < choices.size()
		button.disabled = greyed.has(index)
		if index < choices.size():
			button.text = tr(choices[index])
	_actions.move_child(cancel_button, -1)
	cancel_button.text = cancel
	cancel_button.show()
	_asking = true


## `rows` shown over the question asked last (the next question clears them).
func show_exhibit(rows: Array[Control]) -> void:
	for row: Control in rows:
		exhibit.add_child(row)
	exhibit.visible = not rows.is_empty()


func _show(text: String) -> void:
	exhibit.hide()
	for row: Node in exhibit.get_children():
		exhibit.remove_child(row)
		row.queue_free()
	message.text = ShownText.of(text)
	message.visible = not text.is_empty()
	confirm_button.show()
	for button: Button in choice_buttons:
		button.hide()
	show()
	worded.emit()


func is_asking() -> bool:
	return _asking


## The safe answer has the focus: 取消, or the notice's only button.
func focus_default() -> void:
	(cancel_button if cancel_button.visible else confirm_button).grab_focus()


## Answers 取消 when it is asking (a host's Back).
func cancel() -> void:
	_answer(false)


## Hides without an answer: the host has settled the question itself.
func dismiss() -> void:
	_asking = false
	hide()


func _answer(choice: bool) -> void:
	if not _asking:
		return
	_asking = false
	if choice:
		confirmed.emit()
	else:
		cancelled.emit()


func _choose(index: int) -> void:
	if not _asking:
		return
	_asking = false
	chosen.emit(index)


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		cancel()
