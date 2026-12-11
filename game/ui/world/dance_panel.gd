class_name DancePanel
extends PanelContainer

## A dance floor's panel (DanceDefinition): one button per dance the player knows here,
## then 随意起舞. DanceService gives it the dances and acts on the one chosen (`step`
## null: the player's own). On the interaction popup's paper (DECISIONS「交互窗口」) they are
## a ledger's lines.
signal step_chosen(step: DanceDefinition.Step)

var steps: VBoxContainer
var _hosted: bool = false


func _init() -> void:
	name = "Panel"
	var rows := VBoxContainer.new()
	rows.name = "Rows"
	rows.add_theme_constant_override("separation", 10)
	add_child(rows)
	var heading := Label.new()
	heading.name = "Heading"
	heading.text = "你想跳哪一曲？"
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(heading)
	steps = VBoxContainer.new()
	steps.name = "Steps"
	rows.add_child(steps)


func hosted_in_popup(hosted: bool) -> void:
	_hosted = hosted
	add_theme_stylebox_override("panel", StyleBoxEmpty.new()) if hosted else remove_theme_stylebox_override("panel")
	(get_node("Rows/Heading") as Label).theme_type_variation = &"MutedLabel" if hosted else &""
	steps.add_theme_constant_override("separation", 0 if hosted else 4)
	for child: Node in steps.get_children():
		(child as LedgerRow).ledger = hosted


func focus_default() -> void:
	for child: Node in steps.get_children():
		if not child.is_queued_for_deletion():
			FocusNav.give(child as Control)
			return


## The buttons: each known dance, then the player's own.
func show_steps(known: Array[DanceDefinition.Step]) -> void:
	for child: Node in steps.get_children():
		steps.remove_child(child)
		child.queue_free()
	for step: DanceDefinition.Step in known:
		# TRANSLATORS: a dance the player may dance on the floor ({name}: 西出阳关).
		steps.add_child(_button(tr("跳「{name}」").format({"name": tr(step.name)}), step))
	steps.add_child(_button(tr("随意起舞"), null))


func _button(text: String, step: DanceDefinition.Step) -> Button:
	var button := LedgerRow.new()
	button.name = "Step"
	button.text = text
	button.title = text
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.plain_height = 44.0
	button.custom_minimum_size = Vector2(0, 44)
	button.ledger = _hosted
	button.pressed.connect(func() -> void: step_chosen.emit(step))
	return button
