class_name BountyBoardPanel
extends PanelContainer

## Native (A2 经验节奏): 雪亭驿's bounty board as the player reads it. BountyService gives it
## the postings (WorldBounties.Posting) and acts on what the player asks: 揭榜 (one at a
## time) or 放弃 the one taken.
## On the interaction popup's paper (DECISIONS「交互窗口」) each posting is a ledger's line: the
## outlaw, the silver at the line's end; read, it opens (where it was last seen, 揭榜 or 放弃
## on a plate).
signal take_requested(slot: int)
signal give_up_requested

var rows: VBoxContainer
var feedback: Label
var _hosted: bool = false
var _postings: Array[WorldBounties.Posting] = []
var _empty: String = ""


func _init() -> void:
	name = "Panel"
	var box := VBoxContainer.new()
	box.name = "Box"
	add_child(box)
	var intro := Label.new()
	intro.name = "Intro"
	# TRANSLATORS: native (A2): the 雪亭驿 bounty board's heading.
	intro.text = "官府悬赏：捉拿以下恶人者，赏银由雪亭驿代付。放过的恶人押送官府，一样领赏。"
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(intro)
	rows = VBoxContainer.new()
	rows.name = "Rows"
	box.add_child(rows)
	feedback = Label.new()
	feedback.name = "BoardFeedback"
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(feedback)


## On the popup's paper the postings are a ledger's lines.
func hosted_in_popup(hosted: bool) -> void:
	_hosted = hosted
	add_theme_stylebox_override("panel", StyleBoxEmpty.new()) if hosted else remove_theme_stylebox_override("panel")
	(get_node("Box/Intro") as Label).theme_type_variation = &"MutedLabel" if hosted else &""
	rows.add_theme_constant_override("separation", 0 if hosted else 4)
	show_postings(_postings, _empty)


## Keys and pad start on the first posting that can be pressed.
func focus_default() -> void:
	for button: Node in rows.find_children("*", "Button", true, false):
		if not (button as Button).disabled and not button.is_queued_for_deletion():
			FocusNav.give(button as Control)
			return


## One row per posting, in slot order; a note when there is none for the player.
## `empty`: what the board says when nothing is posted (WorldBounties.empty_line()); the old line when "".
func show_postings(postings: Array[WorldBounties.Posting], empty: String = "") -> void:
	_postings = postings
	_empty = empty
	# The posting whose line held the focus holds it again in the lines made anew.
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var held: int = int(focused.get_meta(&"slot", -1)) if focused != null and rows.is_ancestor_of(focused) else -1
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	if postings.is_empty():
		var none := Label.new()
		none.name = "None"
		# TRANSLATORS: native (A2): the bounty board has nothing for the player now.
		none.text = empty if not empty.is_empty() else tr("榜上暂时没有与阁下相称的悬赏，过些时候再来看看吧。")
		none.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rows.add_child(none)
		return
	var any_taken: bool = postings.any(func(posting: WorldBounties.Posting) -> bool: return posting.taken)
	for posting: WorldBounties.Posting in postings:
		if _hosted:
			var line: LedgerRow = _line(posting, any_taken)
			rows.add_child(line)
			if posting.slot == held and not line.disabled:
				FocusNav.give(line)
			continue
		var row := HBoxContainer.new()
		row.name = "Posting%d" % posting.slot
		var text := Label.new()
		text.name = "Text"
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		# TRANSLATORS: native (A2): one bounty on the board: the outlaw, where it was last seen ({place} in {region}), its silver.
		text.text = ShownText.of(tr("{outlaw} · 出没于{region}{place}一带 · 赏银{silver}两").format({
			"outlaw": tr(_npc_name(posting.tier.npc_id)), "region": tr(_region_name(posting.place.zone_id)),
			"place": tr(_zone_name(posting.place.zone_id)), "silver": ChineseNumber.of(posting.tier.silver),
		}) + (tr("（已揭）") if posting.taken else ""))
		row.add_child(text)
		var button := Button.new()
		button.custom_minimum_size = Vector2(96, 40)
		if posting.taken:
			button.name = "GiveUp"
			button.text = "放弃"
			button.pressed.connect(func() -> void: give_up_requested.emit())
		else:
			button.name = "Take"
			button.text = "揭榜"
			button.theme_type_variation = &"PrimaryButton"
			button.disabled = any_taken
			if any_taken:
				# TRANSLATORS: native (A2): why 揭榜 is greyed: one bounty at a time.
				button.tooltip_text = "一次只能揭一张榜。"
			var slot: int = posting.slot
			button.pressed.connect(func() -> void: take_requested.emit(slot))
		row.add_child(button)
		rows.add_child(row)
	# Why 揭榜 is greyed, written out: a greyed button takes no pad focus and shows no hover
	# on a pad (审查修补 M).
	if any_taken and postings.size() > 1:
		var one := Label.new()
		one.name = "OneAtATime"
		one.theme_type_variation = &"MutedLabel"
		one.text = "一次只能揭一张榜。"
		one.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rows.add_child(one)


## A posting as its line on paper.
func _line(posting: WorldBounties.Posting, any_taken: bool) -> LedgerRow:
	var line := LedgerRow.new()
	line.name = "Posting%d" % posting.slot
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.set_meta(&"slot", posting.slot)
	line.ledger = true
	line.title = tr(_npc_name(posting.tier.npc_id)) + (tr("（已揭）") if posting.taken else "")
	line.text = line.title
	line.figure = tr("%d两银子") % posting.tier.silver
	# TRANSLATORS: native (A2): under an outlaw's name on the bounty board's paper: where it was last seen ({place} in {region}).
	line.note = ShownText.of(tr("出没于{region}{place}一带。").format({
		"region": tr(_region_name(posting.place.zone_id)), "place": tr(_zone_name(posting.place.zone_id)),
	}))
	line.act = tr("放弃") if posting.taken else tr("揭榜")
	if posting.taken:
		line.pressed.connect(func() -> void: give_up_requested.emit())
	else:
		line.disabled = any_taken
		line.focus_mode = Control.FOCUS_NONE if any_taken else Control.FOCUS_ALL
		var slot: int = posting.slot
		line.pressed.connect(func() -> void: take_requested.emit(slot))
	return line


## The line under the postings after 揭榜 or 放弃 (`taken`: which).
func say_done(taken: bool) -> void:
	# TRANSLATORS: native (A2): the bounty board after the player took a bounty, or gave one up.
	feedback.text = tr("你揭下了告示。") if taken else tr("你放弃了这张悬赏。")


func _npc_name(npc_id: StringName) -> String:
	var npc: NpcDefinition = GameContent.catalog().npc(npc_id)
	return "" if npc == null else npc.display_name


func _zone_name(zone_id: StringName) -> String:
	var zone: ZoneDefinition = GameContent.catalog().zone(zone_id)
	return "" if zone == null else zone.display_name


func _region_name(zone_id: StringName) -> String:
	var region: RegionDefinition = WorldProgressionRewards.region_of_zone(zone_id)
	return "" if region == null else region.display_name
