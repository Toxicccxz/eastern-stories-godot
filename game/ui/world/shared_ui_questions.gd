class_name SharedUiQuestions
extends RefCounted
## The shared frame's question before an important or deadly choice (owner, 2026-10-06):
## ConfirmPrompt's 确定 runs the choice, 取消 goes back where it came from. Code moved
## from SharedGameplayUI as it was; the HUD is `_ui`.
##
## Seam for gamepad input (not built yet): this is the HUD's only modal question; A/B map
## to its confirm/cancel, and it already gives 取消 the focus.


var _ui: SharedGameplayUI
var _confirmed_action: Callable = Callable()
var _cancelled_action: Callable = Callable()
## ask_choices(): called with the index picked.
var _chosen_action: Callable = Callable()
## ask_choices() waiting for the dialogue box to be read out: its call on read_out, dropped
## if the box is shut unread (a fight, a fall), so an old question never comes up after a
## later dialogue (审查修补 M).
var _waiting: Callable = Callable()

# The HUD's authorities, read as SharedGameplayUI reads them.
var _presentation_layout: SharedGameplayLayout:
	get: return _ui._presentation_layout


func _init(ui: SharedGameplayUI) -> void:
	_ui = ui


## Asks in the shared frame before an important or deadly choice (owner,
## 2026-10-06): `action` runs on the choice; 取消, 关闭 or Back drop it, and 取消 then
## runs `on_cancel` (back where the question came from). While `still_valid` returns
## false the question closes, as any panel does. `about` (in the shown language) says above
## the question what the choice is about, `exhibit` shows it (ConfirmPrompt.show_exhibit()).
func ask_first(text: String, choice: String, action: Callable, still_valid: Callable = Callable(), on_cancel: Callable = Callable(), about: String = "", danger: bool = false, exhibit: Array[Control] = []) -> void:
	_confirmed_action = action
	_cancelled_action = on_cancel
	_ui.confirm_prompt.ask(text, choice, "取消", about, danger)
	_ui.confirm_prompt.show_exhibit(exhibit)
	_presentation_layout.open_panel(tr("请确认"), _ui.confirm_prompt, still_valid)
	if _presentation_layout._content == _ui.confirm_prompt:
		# A question that wraps is taller than the frame's first layout.
		_presentation_layout.refresh_rows()
		_ui.confirm_prompt.focus_default()
	else:
		_ui.confirm_prompt.cancel()


## ask_first() for a choice that can cost the player their life, their senses or what they
## own (攻击, a risky 切磋, 偷窃, 上吊, a spell that knocks them out): its button is dark
## lacquer, not vermilion (界面重做 3; DECISIONS「界面样式」).
func ask_danger(text: String, choice: String, action: Callable, still_valid: Callable = Callable(), on_cancel: Callable = Callable(), about: String = "") -> void:
	ask_first(text, choice, action, still_valid, on_cancel, about, true)


## A question with several answers from `speaker` (an act's `questions`, 番坊 B: the 拜火祠's
## 火前问话): `on_chosen` is called with the index picked; 取消 (走开) runs `on_cancel`. With the
## dialogue box on (DECISIONS「对话框」) the answers show in the box under the question, as 打听's
## topics do, once the lines before it are read out; otherwise the prompt opens in the shared frame.
## Asked by nobody (`speaker` null, a room's own act) it shows in the box only after pages there, or
## where it was there before (`in_box`: asked again after 取消).
## `greyed`: the answers shown but not to be picked (大会 B's 我也算一个 while short of five).
func ask_choices(speaker: NpcRuntimeState, text: String, choices: Array[String], on_chosen: Callable, on_cancel: Callable = Callable(), greyed: Array[int] = [], in_box: bool = false) -> void:
	_chosen_action = on_chosen
	_cancelled_action = on_cancel
	var after_pages: bool = _ui.dialogue_box.is_open() and not _ui.dialogue_box.hosting()
	var boxed: bool = GameContent.catalog().pacing().feel.shows_dialogue_box() and (speaker != null or after_pages or in_box)
	_stop_waiting() # An older question still waiting gives way to this one.
	if boxed and after_pages:
		_waiting = func(_teller: StringName) -> void:
			_stop_waiting()
			_host_choices(speaker, text, choices, boxed, greyed)
		_ui.dialogue_box.read_out.connect(_waiting)
		_ui.dialogue_box.closed_unread.connect(_drop_waiting)
		return
	_host_choices(speaker, text, choices, boxed, greyed)


## The box was shut unread: the question waiting for it goes with it.
func _drop_waiting() -> void:
	if _waiting.is_valid():
		_chosen_action = Callable()
		_cancelled_action = Callable()
	_stop_waiting()


func _stop_waiting() -> void:
	if _waiting.is_valid() and _ui.dialogue_box.read_out.is_connected(_waiting):
		_ui.dialogue_box.read_out.disconnect(_waiting)
	if _ui.dialogue_box.closed_unread.is_connected(_drop_waiting):
		_ui.dialogue_box.closed_unread.disconnect(_drop_waiting)
	_waiting = Callable()


func _host_choices(speaker: NpcRuntimeState, text: String, choices: Array[String], boxed: bool, greyed: Array[int] = []) -> void:
	if not _chosen_action.is_valid():
		return
	# TRANSLATORS: the button that leaves a question unanswered (the 拜火祠's 火前问话).
	_ui.confirm_prompt.ask_choices(TranslationServer.translate(text), choices, "走开", "", greyed)
	if boxed:
		_ui.dialogue_box.host("" if speaker == null else tr(speaker.definition().display_name), _ui.confirm_prompt, speaker)
		# Never under the key at once (DECISIONS「问话先不认键」): the press that turned the last line,
		# or the one that began the talk, is often followed by another before the question is read,
		# and the first answer may spend money or give a thing away. So too when the line before it
		# went by itself (DECISIONS「过场读法」: the guard already running stays if it is longer).
		_ui.dialogue_box.hold_presses(GameContent.catalog().pacing().feel.dialogue_question_guard_seconds())
		_ui.dialogue_box.give_focus(FocusNav.first_focusable(_ui.confirm_prompt, true))
		return
	# TRANSLATORS: the shared frame's title over a question with several answers.
	_presentation_layout.open_panel(tr("请回答"), _ui.confirm_prompt, Callable())
	if _presentation_layout._content == _ui.confirm_prompt:
		_presentation_layout.refresh_rows()
		FocusNav.give(FocusNav.first_focusable(_ui.confirm_prompt, true))
	else:
		_ui.confirm_prompt.cancel()


## Whether the shared frame is asking (ask_first()), or the dialogue box holds a question.
func is_asking() -> bool:
	return _ui.confirm_prompt.is_asking() and (_presentation_layout._content == _ui.confirm_prompt or _ui.dialogue_box.hosted() == _ui.confirm_prompt)


func on_prompt_chosen(index: int) -> void:
	var action: Callable = _chosen_action
	_chosen_action = Callable()
	_cancelled_action = Callable()
	var speaker: NpcRuntimeState = null
	var portrait: Texture2D = null
	if _ui.dialogue_box.hosted() == _ui.confirm_prompt:
		speaker = _ui.dialogue_box.who()
		portrait = _ui.dialogue_box.bust_texture(false)
		_ui.dialogue_box.close()
	elif _presentation_layout._content == _ui.confirm_prompt:
		_presentation_layout.close_panel()
	if action.is_valid():
		action.call(index)
	# Only this choice's confirmation needs the face if 取消 returns to the question.
	if portrait != null and _presentation_layout._content == _ui.confirm_prompt and _cancelled_action.is_valid():
		_cancelled_action = _ask_again.bind(_cancelled_action, speaker, portrait)


func _ask_again(back: Callable, speaker: NpcRuntimeState, portrait: Texture2D) -> void:
	if back.is_valid():
		back.call()
		if _ui.dialogue_box.hosted() == _ui.confirm_prompt:
			_ui.dialogue_box.keep_question_portrait(speaker, portrait)


func on_prompt_confirmed() -> void:
	var action: Callable = _confirmed_action
	_confirmed_action = Callable()
	_cancelled_action = Callable()
	# Asked in the interaction popup (its page): a choice that opens nothing more (攻击
	# begun) is done there, and the popup closes as after a row that opens nothing.
	var in_popup: bool = _ui.interaction_open()
	_presentation_layout.close_panel()
	if action.is_valid():
		action.call()
	if in_popup and _ui.interaction_open() and _presentation_layout.page() == null:
		_presentation_layout.close_frame()


func on_prompt_cancelled() -> void:
	var back: Callable = _cancelled_action
	_confirmed_action = Callable()
	_cancelled_action = Callable()
	_chosen_action = Callable()
	# A question hosted in the dialogue box: 走开 closes the box (its content goes home).
	if _ui.dialogue_box.hosted() == _ui.confirm_prompt:
		_ui.dialogue_box.close()
		if back.is_valid():
			back.call()
		return
	# Hidden along with the HUD (a fight starts), _process() closes the frame itself;
	# closing it here would reparent the prompt while its visibility propagates.
	if _presentation_layout._content == _ui.confirm_prompt and _ui.confirm_prompt.is_visible_in_tree():
		_presentation_layout.close_panel()
		if back.is_valid():
			back.call()
