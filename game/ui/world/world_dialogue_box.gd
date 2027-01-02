class_name WorldDialogueBox
extends Control

## The dialogue box at the foot of the screen (DECISIONS「对话框」): what the player reads
## goes here, line by line, the speaker's name above it; what only sets the mood stays in
## the bubbles over people's heads. A scene's lines and a told story come as pages (say()),
## each waiting for 继续; 打听 hosts its topics under the text (host()). While it shows, the
## world holds still and the player does not walk: reading takes nobody's time.
## 一笔 (DECISIONS「一笔」): the box is a mounted scroll unrolled from its middle (ScrollSheet), the
## words in ink; the speaker's name is written on a stroke over its top edge, and once a line is
## typed out a drop of ink falls beside 下一句.
## 人物立绘 (DECISIONS「人物外观」): the speaking NPC's bust stands behind the box's right end,
## the player's behind its left (PersonPortraits), the one who speaks now lit, the other dimmed;
## the name plate goes beside the speaker's. Someone without a picture shows none.
## 过场演出 A (DECISIONS「过场读法」「关键信息高亮」): a page (what is told: a scene, a story) goes on
## by itself once typed out and read (FeelDefinition.dialogue_read_seconds(), the setting
## 对白自动继续), and one press of E / A / a click takes it on at once, typed out or not. What the
## box hosts (打听's answers, a question's answers) never goes on by itself. The words the player
## acts on after are lit (DialogueText, KeySpans).
## While the bars frame a scene the same pages stand on the lower bar as subtitles. A question
## still opens the scroll, as does a conversation outside a scene.
## DECISIONS「长话进对话框」: a line longer than PAGE_ROWS is several pages (TextPages).

## The box closed: what `teller` was telling goes on (the HUD hurries its next line).
signal read_out(teller: StringName)
## The box was shut before it was read out (a fight, a fall, 走开): no read_out follows.
signal closed_unread

const HOLD: StringName = &"dialogue"
## An act that has already settled but still has pages to read (DECISIONS「六场夜话」).
const PAGED_ACT: StringName = &"paged_act"
const WIDTH_SHARE: float = 0.62
const MIN_WIDTH: float = 560.0
const MAX_WIDTH: float = 900.0
const BOTTOM_MARGIN: float = 18.0
const NAME_SIZE: int = 30
const TEXT_SIZE: int = 18
## The rows of text a page has at most.
const PAGE_ROWS: int = 4
## How far the text stands in from the box's ends.
const TEXT_SIDE: float = 40.0
const TEXT_COLOR: Color = UiPalette.INK
## What the speaker does rather than says.
const DEED_COLOR: Color = UiPalette.INK_SOFT
## A lit word on the paper, and what its light turns it to (DialogueText).
const KEY_COLOR: Color = UiPalette.LACQUER
const KEY_FLARE := Color("f0682c")
const KEY_HALO := Color("ffb86a")
## The name's stroke: how far in from the box's end, how far it comes down over the box's top.
const PLATE_INSET: float = 44.0
const PLATE_OVERLAP: float = 21.0
## The scroll unrolls and rolls up in these; what is on it comes once this much is open.
const UNROLL_SECONDS: float = 0.26
const ROLL_SECONDS: float = 0.14
const SHOWS_FROM: float = 0.55
## The brocade along the scroll's edges.
const TRIM: float = 10.0
## How far a bust stands in from the box's end, and how far its foot goes behind the box.
const BUST_INSET: float = 26.0
const BUST_SINK: float = 10.0
## The bust of whoever is not speaking now.
const BUST_DIM := Color(0.58, 0.56, 0.6)

var _ui: SharedGameplayUI
var _panel: PanelContainer
## The scroll behind it, and how far it is open (0 … 1).
var _sheet: Control
var _unrolled: float = 0.0
var _rolling: Tween
## When the box was last shut (ticks): opened again at once, the scroll stays open.
var _shut_at: int = -1000
## The stroke the speaker's name is written on, over the box's top edge (shown while a name is).
var _plate: PanelContainer
var _name: Label
var _paper: DialogueText
var _caption: ColorRect
var _subtitle: DialogueText
var _caption_hint: Button
var _text: DialogueText:
	get:
		return _subtitle if subtitled() else _paper
var _hint: Button
## The drop of ink beside it.
var _drop: InkDrop
var _mount: VBoxContainer
## The busts behind the box's ends (人物立绘).
var _npc_bust: TextureRect
var _npc_sides: Texture2D
var _player_bust: TextureRect
## The NPC the box speaks with now (its bust), null for none.
var _who: NpcRuntimeState
## Pages still to read, the one shown first.
var _pages: Array[Page] = []
var _hosted: Control
var _hosted_parent: Node
## Whose told sequence the pages are ("" none).
var _teller: StringName = &""
## Characters shown so far of the page.
var _typed: float = 0.0
## Seconds the page still stays up once typed out, before it goes on by itself (auto_left()).
var _read_left: float = 0.0
## Seconds a press is still not taken: the line came by itself a moment ago, and the press was
## meant for the one that went (FeelDefinition.dialogue_press_guard_seconds()).
var _guard: float = 0.0
## What takes the focus once the guard is over (a question hosted the moment a line went by
## itself: its first answer is not under the key until then).
var _focus_later: Control


## One page: `text` under `speaker_name`, said (or done, by nobody) by `who`.
class Page:
	extends RefCounted
	var speaker_name: String = ""
	var text: String = ""
	var said: bool = false
	## Share of this page's reading time. Zero for an action played without words.
	var reading: float = 1.0
	var who: NpcRuntimeState
	## Its marked words (ColoredLine.keys).
	var keys: Array[String] = []
	## What a staged scene (ColoredLine.beat) shows as it opens, and what is over once it is read:
	## the same for a line on one page, the first and the last page's of a longer one.
	var begins: Variant = null
	var ends: Variant = null
	## The portrait captured for a paged line (null: the usual face in the current clothes).
	var portrait: Texture2D


func configure(ui: SharedGameplayUI) -> void:
	_ui = ui


func _ready() -> void:
	name = "WorldDialogueBox"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = GameTheme.shared()
	# Before the box: their feet go behind it.
	_player_bust = _bust("PlayerBust")
	_npc_bust = _bust("NpcBust")
	_npc_bust.draw.connect(_draw_bust_sides)
	_sheet = Control.new()
	_sheet.name = "Scroll"
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.draw.connect(_draw_sheet)
	_sheet.hide()
	add_child(_sheet)
	_panel = PanelContainer.new()
	_panel.name = "Box"
	_panel.theme = PaperTheme.shared()
	var room := StyleBoxEmpty.new()
	room.content_margin_left = TEXT_SIDE
	room.content_margin_right = TEXT_SIDE
	room.content_margin_top = TRIM + 8
	room.content_margin_bottom = TRIM + 7
	_panel.add_theme_stylebox_override("panel", room)
	_panel.gui_input.connect(_on_panel_input)
	add_child(_panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	_panel.add_child(rows)
	# Room under the name, which comes down over the box's top edge.
	var under_plate := Control.new()
	under_plate.name = "UnderPlate"
	under_plate.custom_minimum_size.y = 6
	under_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(under_plate)
	_plate = PanelContainer.new()
	_plate.name = "NamePlate"
	_plate.add_theme_stylebox_override("panel", BrushLook.worn(BrushLook.Role.TAB, true, true, Vector4(26, 3, 34, 4)))
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	_name = Label.new()
	_name.name = "Speaker"
	_name.add_theme_color_override("font_color", UiPalette.LIGHT_TEXT)
	# A name from the content, shown as given (the speaker's tr() was made).
	_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_plate.add_child(_name)
	# Laid out whole: the box keeps its size and no word jumps as the line types out.
	_paper = DialogueText.new()
	_paper.name = "Line"
	_paper.font_size = TEXT_SIZE
	_paper.key_color = KEY_COLOR
	_paper.flare = KEY_FLARE
	_paper.halo = KEY_HALO
	rows.add_child(_paper)
	_mount = VBoxContainer.new()
	_mount.name = "Choices"
	rows.add_child(_mount)
	_hint = _continue_button(false)
	rows.add_child(_hint)
	_drop = InkDrop.new()
	_hint.add_child(_drop)
	_panel.hide()
	_plate.hide()
	_caption = ColorRect.new()
	_caption.name = "Subtitles"
	_caption.color = Color.BLACK
	_caption.gui_input.connect(_on_panel_input)
	_caption.hide()
	add_child(_caption)
	_subtitle = DialogueText.new()
	_subtitle.name = "Line"
	_subtitle.subtitle = true
	_caption.add_child(_subtitle)
	_caption_hint = _continue_button(true)
	_caption.add_child(_caption_hint)
	_caption_hint.minimum_size_changed.connect(_place)
	_subtitle.minimum_size_changed.connect(_place)
	get_viewport().size_changed.connect(_place)
	_panel.minimum_size_changed.connect(_place)
	_place()


func _continue_button(on_black: bool) -> Button:
	var hint := Button.new()
	hint.name = "Continue"
	# TRANSLATORS: at the foot of the dialogue box, after the key's glyph (E): goes to the next line.
	hint.text = "下一句"
	var by_drop := StyleBoxEmpty.new()
	by_drop.content_margin_right = 0.0 if on_black else InkDrop.ROOM
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		hint.add_theme_stylebox_override(state, by_drop)
	for state: String in ["font_color", "font_pressed_color"]:
		hint.add_theme_color_override(state, UiPalette.MUTED if on_black else UiPalette.INK_SOFT)
	hint.add_theme_color_override("font_hover_color", UiPalette.LANTERN if on_black else UiPalette.LACQUER)
	hint.focus_mode = Control.FOCUS_NONE
	hint.size_flags_horizontal = Control.SIZE_SHRINK_END
	hint.pressed.connect(advance)
	InputGlyphs.decorate(hint, &"interact")
	return hint


func subtitled() -> bool:
	return _caption != null and _caption.visible


func is_open() -> bool:
	return _panel != null and (_panel.visible or subtitled())


## How high the box reaches at the screen's right end (its top, or the speaker's bust and name
## plate standing over it), on the screen; INF while shut. The 新手提示 stand above it (TipCoach).
func right_top() -> float:
	if not is_open():
		return INF
	var top: float = panel().get_global_rect().position.y
	var screen := Rect2(Vector2.ZERO, get_viewport_rect().size)
	for part: Control in [_npc_bust, _plate]:
		# Only what stands on the screen (a bust not yet placed has no place there).
		if part != null and part.visible and screen.encloses(part.get_global_rect()):
			top = minf(top, part.get_global_rect().position.y)
	return top


## The box itself (TipTargets).
func panel() -> Control:
	return _caption if subtitled() else _panel


## 打听 and the like: the box stays until closed, its choices under the text.
func hosting() -> bool:
	return _hosted != null


func hosted() -> Control:
	return _hosted


## The speaker shown now ("" with none).
func speaker() -> String:
	return _name.text if is_open() else ""


## The page shown now, whole, however far it has been typed.
func line() -> String:
	return _text.text if is_open() else ""


## The words lit in the line shown now, in reading order (DECISIONS「关键信息高亮」).
func lit_words() -> Array[String]:
	var words: Array[String] = []
	if is_open():
		for span: Vector2i in _text.spans:
			words.append(KoreanText.without_joiners(_text.text.substr(span.x, span.y - span.x)))
	return words


## Where the first lit word of the line shown now stands on the screen, once the line is typed
## out (TipTargets); an empty rectangle before that, and with none lit.
func lit_rect() -> Rect2:
	if not is_open() or _typing() or _text.spans.is_empty() or not _text.is_visible_in_tree():
		return Rect2()
	return _text.span_rect(0)


## Whether the line shown now is still typing out.
func typing() -> bool:
	return is_open() and _typing()


## The pages after the one shown.
func pages_left() -> int:
	return maxi(_pages.size() - 1, 0)


## Whether a page of `teller`'s story is open now (shown or still to come).
func telling(teller: StringName) -> bool:
	return is_open() and not _pages.is_empty() and _teller == teller


## `speaker_name` (the NPC `who`, whose bust shows; null for none) says `lines` (as the log
## shows them) of `teller`'s story: a page each, after those still unread. `keys`: each line's
## marked words (ColoredLine.keys), line by line; none marked when left out. `beats`: each line's
## page of a staged scene (过场演出 B: ColoredLine.beat), told to the HUD as the page shows and goes.
## With no name on the plate a line keeps who says it (皇帝说道：…).
func say(speaker_name: String, lines: Array[String], teller: StringName = &"", who: NpcRuntimeState = null, keys: Array[Array] = [], beats: Array = [], portrait: Texture2D = null) -> void:
	# Over 打听's topics a page would wait for a 下一句 that is not there.
	if hosting():
		answer(lines)
		for beat: Variant in beats:
			_ui.stage_page_left(beat)
		return
	_teller = teller
	var unread: bool = not _pages.is_empty()
	var scene: bool = subtitled() if unread else _ui.session().scene_held() and GameContent.catalog().pacing().feel.scene_bars_share() > 0.0
	for index: int in lines.size():
		var text: String = lines[index]
		var page: String = _words(text, speaker_name)
		if not page.is_empty():
			var marked: Array[String] = []
			if index < keys.size():
				marked.assign(keys[index])
			var beat: Variant = beats[index] if index < beats.size() else null
			var said: bool = WorldSpeechBubbles.is_speech(text, speaker_name)
			var reading: float = _reading_share(beat) if scene else 1.0
			var parts: Array[String] = [page]
			if scene and reading > 0.0:
				parts = TextPages.split(page, PAGE_ROWS, _subtitle_rows.bind(_prefix(speaker_name if said else "")))
			elif not scene:
				parts = _parts(page)
			for part: int in parts.size():
				var added := Page.new()
				added.speaker_name = speaker_name
				added.text = parts[part]
				added.said = said
				added.reading = reading
				added.who = who
				added.keys = marked
				added.begins = beat if part == 0 else null
				added.ends = beat if part == parts.size() - 1 else null
				added.portrait = portrait
				_pages.append(added)
		elif index < beats.size():
			# A line with nothing to read has no page: what it shows is gone through at once.
			_ui.stage_page_left(beats[index])
	if not _pages.is_empty() and not unread:
		_open(scene)
		_show_page()


## A staged action can help tell its own line (scene_stage.json's reading) or tell the
## whole of it (silent). The original stays in 消息. Page advance always waits for the action.
static func _reading_share(beat: Variant) -> float:
	var share: float = 1.0
	if beat is WorldMapStaging.Beat and SceneStage.on():
		var reading: Dictionary = SceneStage.part("reading")
		for bound: WorldMapStaging.Bound in beat.own:
			if bound.cue.silent:
				return 0.0
			for action: SceneCue.Action in bound.cue.actions:
				var rate: float = float(reading.get(String(action.act), 1.0))
				if rate > 0.0:
					share = minf(share, rate)
	return share


static func _prefix(speaker_name: String) -> String:
	return "" if speaker_name.is_empty() else speaker_name + "  "


static func _words(text: String, speaker_name: String) -> String:
	return WorldSpeechBubbles.whole(text) if speaker_name.is_empty() else WorldSpeechBubbles.bubble_text(text, speaker_name)


## `content` (its buttons) shows under the text until close(), the box speaking with `who`.
func host(speaker_name: String, content: Control, who: NpcRuntimeState = null) -> void:
	_release_hosted()
	_hosted = content
	_hosted_parent = content.get_parent()
	# Content made for the conversation alone has no home yet: the box takes it in and lets it
	# go again on close.
	if _hosted_parent == null:
		_mount.add_child(content)
	else:
		content.reparent(_mount, false)
	content.show()
	PaperTheme.dress(content)
	_write_name(speaker_name)
	_who = who
	_open()
	_hint.hide()
	# The player's turn: they choose what to ask.
	_show_busts(true, false)
	# The busts and the plate's place for this conversation, not the last one.
	_place()


## The NPC the box speaks with now (null for none).
func who() -> NpcRuntimeState:
	return _who if is_open() else null


## Whether the bust behind the box's `left` (the player's) or right end shows a picture.
func bust_shown(left: bool) -> bool:
	var bust: TextureRect = _player_bust if left else _npc_bust
	return bust != null and bust.visible and bust.texture != null


## The picture behind the box's `left` or right end (null for none).
func bust_texture(left: bool) -> Texture2D:
	return (_player_bust if left else _npc_bust).texture if bust_shown(left) else null


## Whether the bust behind the box's `left` or right end is lit (its owner speaks now).
func bust_lit(left: bool) -> bool:
	return bust_shown(left) and (_player_bust if left else _npc_bust).modulate == Color.WHITE


## `lines` show above the hosted choices (the NPC's answer), without who says them; the NPC's
## bust lit.
func answer(lines: Array[String]) -> void:
	var said: Array[String] = []
	for text: String in lines:
		var page: String = _words(text, _name.text)
		if not page.is_empty():
			said.append(page)
	_write_answer(said)
	_show_busts(false, true)


## `lines` above the hosted choices as they stand (你向…打听, 你说道：…, the topics' prompt: the
## player's own words or turn, not the NPC's); the player's bust lit.
func answer_as_written(lines: Array[String]) -> void:
	_write_answer(lines)
	_show_busts(true, false)


func _write_answer(lines: Array[String]) -> void:
	_text.write_answer(lines, _found_terms())
	_text.color = TEXT_COLOR
	_start_typing()
	_text.visible = not lines.is_empty()


## The page still typing shows whole. False when it already did.
func finish_typing() -> bool:
	if not is_open() or not _typing():
		return false
	_finish_typing()
	return true


## A hosted box turns to telling: its choices go, `lines` of `teller`'s read on as pages.
func tell(speaker_name: String, lines: Array[String], teller: StringName = &"") -> void:
	var who: NpcRuntimeState = _who
	_release_hosted()
	_text.text = ""
	for page: Page in _pages:
		_ui.stage_page_left(page.ends)
	_pages.clear()
	say(speaker_name, lines, teller, who)
	if _pages.is_empty():
		close()


## 下一句 (E / A / a click; DECISIONS「过场读法」): the next page at once, typed out or not, else
## the box closes. A press right after a line came by itself is not taken (it was meant for the
## line that went). False when shut, or hosting (its choices take the key).
func advance() -> bool:
	if not is_open() or hosting():
		return false
	if _guard > 0.0:
		return true
	_next_page()
	return true


## A line went by itself a moment ago: the press that comes now was meant for it and takes
## nothing on — not the next line, not a question's answer, not what the place offers (the HUD
## asks before it hands the key to anything).
func guarded() -> bool:
	return _guard > 0.0


## No key is taken for `seconds` from now (a guard already running longer stays): a question came up
## in the box, and the press that comes now was for the line the player just turned or the talk
## they just began (SharedUiQuestions; DECISIONS「问话先不认键」). A click or a tap is taken as ever.
func hold_presses(seconds: float) -> void:
	_guard = maxf(_guard, seconds)


## `control` (a hosted question's first answer) takes the focus: now, or once the guard is over.
func give_focus(control: Control) -> void:
	if guarded():
		_focus_later = control
	else:
		FocusNav.give(control)


## Seconds until the page goes on by itself; -1 when it waits for the player (nothing told, the
## setting off, no reading time in the feel).
func auto_left() -> float:
	if not is_open() or hosting() or _pages.is_empty() or not _auto():
		return -1.0
	return _read_left


func _next_page() -> void:
	# 过场演出 B: what this line's step showed is at its end (nobody stops half-way), and what
	# waited for the line to be read begins.
	_ui.stage_page_left(_pages[0].ends)
	var previous: Page = _pages.pop_front()
	if _pages.is_empty():
		var teller: StringName = _teller
		_shut()
		read_out.emit(teller)
		if teller == PAGED_ACT:
			keep_question_portrait(previous.who, previous.portrait)
	else:
		_show_page()


## Choices following a line, or reopened by cancelling their confirmation, keep the speaker's face.
func keep_question_portrait(speaker: NpcRuntimeState, portrait: Texture2D) -> void:
	if hosting() and _who == speaker and portrait != null:
		_show_busts(true, false, portrait)


## Whether the box hosted something (打听, a question) when it was last closed by close(): no told
## page was cut short by that.
var closed_hosting: bool = false


## Closes it at once: what was unread stays in 消息.
func close() -> void:
	closed_hosting = hosting() and _pages.is_empty()
	_shut()
	closed_unread.emit()


func _shut() -> void:
	_pages.clear()
	_teller = &""
	_who = null
	_release_hosted()
	if _panel != null:
		_caption.hide()
		if _panel.visible:
			_shut_at = Time.get_ticks_msec()
			_roll(0.0, ROLL_SECONDS)
		_panel.hide()
		_place()
	var session: WorldSessionController = null if _ui == null else _ui.session()
	if session != null:
		session.hold_presentation(HOLD, false)


func _open(scene: bool = false) -> void:
	_caption.visible = scene
	if scene:
		# A conversation can turn straight into a scene before the scroll has rolled up.
		if _rolling != null and _rolling.is_valid():
			_rolling.kill()
		_unroll(0.0)
		_caption.modulate.a = _ui.scene_bars.progress
	elif not _panel.visible:
		# Shut and opened again at once (a question after the line that led to it): no second roll.
		var again: bool = Time.get_ticks_msec() - _shut_at < 120
		_roll(1.0, UNROLL_SECONDS, _unrolled if not again else 1.0)
	_panel.visible = not scene
	_hint.visible = not hosting()
	_ui.session().hold_presentation(HOLD, true)
	_place()


func _show_page() -> void:
	var page: Page = _pages[0]
	# What happens is told by nobody (一名武官捧出石匣): no name over it.
	_write_name(page.speaker_name if page.said else "")
	_text.text = page.text
	_text.spans = KeySpans.find(page.text, page.keys, _found_terms())
	if page.who != null:
		_who = page.who
	# What this step shows begins with its page. If the actor is missing the narration must
	# still be read: there is no action to watch in its place.
	_ui.stage_page_shown(page.begins)
	var share: float = page.reading
	if share == 0.0 and _ui.stage_left() <= 0.0:
		share = 1.0
	_text.visible = share > 0.0
	_read_left = share * GameContent.catalog().pacing().feel.dialogue_read_seconds(_read_length(page.text), _read_language(page.text))
	if subtitled():
		_subtitle.prefix = _prefix(_name.text)
		_caption_hint.visible = _subtitle.visible or not _auto()
	else:
		_text.color = TEXT_COLOR if page.said else DEED_COLOR
		_show_busts(false, page.said, page.portrait)
		_start_typing()
	_place()


## `text` as pages of at most PAGE_ROWS rows at the box's width now.
func _parts(text: String) -> Array[String]:
	return TextPages.split(text, PAGE_ROWS, _rows)


## How many rows `text` takes in the box at its width now.
func _rows(text: String) -> int:
	return _paper.rows_of(text, _panel.custom_minimum_size.x - TEXT_SIDE * 2.0)


func _subtitle_rows(text: String, prefix: String) -> int:
	return _subtitle.rows_of(prefix + text, _subtitle_width())


## The busts for the box now: the NPC's (its face by its attitude) and the player's, when the
## box speaks with someone who has a picture (with someone who has none, neither shows: not the
## player alone). Lit: the player's when `player_lit`, the NPC's when `npc_lit`.
func _show_busts(player_lit: bool, npc_lit: bool, portrait: Texture2D = null) -> void:
	var npc_picture: Texture2D = portrait
	var session: WorldSessionController = null if _ui == null else _ui.session()
	if npc_picture == null and _who != null:
		npc_picture = PersonPortraits.bust(PersonPortraits.npc_id(_who, session), PersonPortraits.expression(_who))
	_npc_sides = PersonPortraits.bust_sides(npc_picture)
	# The square already fits. Aspect fitting rounds its width at fractional UI
	# scales and can leave a one-pixel gap where the hair continues.
	_npc_bust.stretch_mode = TextureRect.STRETCH_SCALE if _npc_sides != null else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_npc_bust.texture = npc_picture
	show_player_bust(null if npc_picture == null or _ui == null else _ui.player_bust())
	_npc_bust.modulate = Color.WHITE if npc_lit else BUST_DIM
	_player_bust.modulate = Color.WHITE if player_lit else BUST_DIM


func show_player_bust(picture: Texture2D) -> void:
	if _player_bust.texture != picture:
		_player_bust.texture = picture


func _bust(node_name: String) -> TextureRect:
	var bust := TextureRect.new()
	bust.name = node_name
	bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bust.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bust.hide()
	add_child(bust)
	return bust


func _start_typing() -> void:
	_typed = 0.0
	_text.visible_characters = 0 if GameContent.catalog().pacing().feel.dialogue_char_seconds() > 0.0 else -1


func _typing() -> bool:
	return _text.visible_characters >= 0


func _finish_typing() -> void:
	_text.visible_characters = -1


func _process(delta: float) -> void:
	# The guard runs down whether the box shows or not: the next box takes its first press.
	if _guard > 0.0:
		_guard = maxf(_guard - delta, 0.0)
	# The answer that waited for the guard takes the focus once nothing lies over the box: the
	# menu opened meanwhile keeps its own (an answer focused under it would take Enter unseen),
	# and the answer has it when the menu closes.
	if _guard <= 0.0 and _focus_later != null:
		if not is_instance_valid(_focus_later) or not hosting() or not _hosted.is_ancestor_of(_focus_later):
			_focus_later = null
		elif not _held() and _focus_later.is_visible_in_tree():
			FocusNav.give(_focus_later)
			_focus_later = null
	if not is_open():
		return
	if subtitled():
		_caption.modulate.a = _ui.scene_bars.progress
		_caption_hint.visible = _subtitle.visible or not _auto()
	else:
		_drop.visible = not _typing()
	# A fight, a fall or a death takes the screen: the lines are in 消息.
	var session: WorldSessionController = _ui.session()
	if session == null or session.combat_encounter_coordinator().has_active_encounter() or session.player_runtime().life_status != CharacterRuntimeLifeStatus.Value.ACTIVE:
		close()
		return
	# The loading cover hides the first line after a handoff until the destination is ready.
	if session.presentation_held(WorldSessionController.WORLD_BUILD_HOLD) or _held():
		return
	if _typing():
		_typed += delta / maxf(GameContent.catalog().pacing().feel.dialogue_char_seconds(), 0.001)
		# A Korean line's word joiners take no time (KoreanText).
		var typed: int = KoreanText.index_after(_text.text, int(_typed))
		_text.visible_characters = -1 if typed >= _text.text.length() else typed
	elif not hosting() and not _pages.is_empty() and _auto() and not (is_instance_valid(_ui.tips) and _ui.tips.guiding()):
		# (A 引导步 on this line holds it: the line does not go on under the step.)
		_read_left -= delta
		# 过场演出 B: a line whose step shows something waits for it to be over.
		if _read_left <= 0.0 and _ui.stage_left() <= 0.0:
			_guard = GameContent.catalog().pacing().feel.dialogue_press_guard_seconds()
			_next_page()


## Whether told pages go on by themselves: the feel gives a reading time and the setting is on.
func _auto() -> bool:
	return DialogueAuto.on and GameContent.catalog().pacing().feel.dialogue_auto()


## The box stands as it is: the game is paused (系统, the window left), the menu is open, a
## question lies over it in the shared frame, or a card covers the world and has the key (the
## opening card, 拜师, a death; the rest and the 切磋 summary).
func _held() -> bool:
	if get_tree().paused:
		return true
	if _ui == null:
		return false
	if _ui.menu.is_presented() or _ui.panel_open():
		return true
	if is_instance_valid(_ui.life_overlay) and (_ui.life_overlay.card_shown() or _ui.life_overlay.is_blocking()):
		return true
	return (is_instance_valid(_ui.rest_overlay) and _ui.rest_overlay.shown()) or (is_instance_valid(_ui.spar_summary) and _ui.spar_summary.shown())


## The characters of `text` a reader reads: no spaces, no joiners.
static func _read_length(text: String) -> int:
	var count: int = 0
	for index: int in text.length():
		if not text[index] in [" ", "\n", "\t", "　", KoreanText.WORD_JOINER]:
			count += 1
	return count


## The language `text` is read in: the shown language's, unless the line is still in 汉字 there
## (a line not translated yet reads at the 汉字 speed, not at a letter's).
static func _read_language(text: String) -> String:
	var language: String = TranslationServer.get_locale().get_slice("_", 0)
	if language == "ja" or not language in FeelDefinition.AUTO_LANGUAGES:
		return language
	var han: int = 0
	for index: int in text.length():
		var code: int = text.unicode_at(index)
		if code >= 0x4E00 and code <= 0x9FFF:
			han += 1
	return "" if han * 2 >= _read_length(text) else language


## The names the next quest steps lead to (StoryKeyTerms): lit wherever a line says one.
func _found_terms() -> Array[String]:
	var found: Array[String] = []
	if _ui != null:
		found = _ui.key_terms()
	return found


func _release_hosted() -> void:
	var content: Control = _hosted
	var parent: Node = _hosted_parent
	_hosted = null
	_hosted_parent = null
	if content != null:
		# What held the keys back was the question's (hold_presses(), or the line that went by itself
		# before it): answered or left, by a click within that moment too, the next line takes its
		# first press.
		_guard = 0.0
		_focus_later = null
	if is_instance_valid(content):
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused != null and content.is_ancestor_of(focused):
			focused.release_focus()
		PaperTheme.undress(content)
		content.hide()
		if is_instance_valid(parent):
			content.reparent(parent, false)
		elif content.get_parent() == _mount:
			_mount.remove_child(content)


## `speaker_name` on its stroke, written anew when it is another's; "" for none.
func _write_name(speaker_name: String) -> void:
	var other: bool = _name.text != speaker_name
	_name.visible = not speaker_name.is_empty()
	_name.text = speaker_name
	_name.add_theme_font_override("font", GameTheme.brush_font() if GameTheme.brush_writes(speaker_name) else GameTheme.text_font())
	_name.add_theme_font_size_override("font_size", NAME_SIZE if GameTheme.brush_writes(speaker_name) else GameTheme.BODY_SIZE)
	_plate.set_meta(&"brush_words", speaker_name)
	if other and _name.visible and not subtitled():
		BrushBox.write(_plate)


## The scroll opens (`to` 1) or rolls up (0), from where it stands or `from`.
func _roll(to: float, seconds: float, from: float = -1.0) -> void:
	if _rolling != null and _rolling.is_valid():
		_rolling.kill()
	_unrolled = _unrolled if from < 0.0 else from
	_sheet.show()
	_rolling = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_rolling.tween_method(_unroll, _unrolled, to, seconds * absf(to - _unrolled) + 0.001).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_unroll(_unrolled)


func _unroll(open: float) -> void:
	_unrolled = open
	_sheet.visible = open > 0.0
	_panel.modulate.a = clampf((open - SHOWS_FROM) / (1.0 - SHOWS_FROM), 0.0, 1.0)
	_plate.modulate.a = _panel.modulate.a
	_sheet.queue_redraw()


## Draw beyond the original square at the same pixel scale. The name plate and
## scroll still sit in front, and the speaker's light applies to the whole pose.
func _draw_bust_sides() -> void:
	if _npc_sides == null:
		return
	var extent := _npc_sides.get_size() * _npc_bust.size / Vector2(PersonPortraits.BUST_SIZE)
	var offset := Vector2((_npc_bust.size.x - extent.x) * 0.5, 0.0)
	_npc_bust.draw_texture_rect(_npc_sides, Rect2(offset, extent), false)


func _draw_sheet() -> void:
	var wide: float = _sheet.size.x * _unrolled
	ScrollSheet.draw(_sheet, Rect2((_sheet.size.x - wide) * 0.5, 0, wide, _sheet.size.y), 41, TRIM, 8.0)


func _on_panel_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()


func _place() -> void:
	if _panel == null:
		return
	var view: Rect2 = get_viewport_rect()
	if subtitled():
		_place_subtitle(view.size)
		return
	var width: float = clampf(view.size.x * WIDTH_SHARE, minf(MIN_WIDTH, view.size.x - 16.0), MAX_WIDTH)
	_panel.custom_minimum_size = Vector2(width, 0.0)
	_panel.reset_size()
	_panel.size.x = width
	var height: float = _panel.get_combined_minimum_size().y
	_panel.position = Vector2((view.size.x - width) / 2.0, view.size.y - height - BOTTOM_MARGIN)
	if _panel.visible:
		# The scroll keeps its place while it rolls up after the box.
		var rect := Rect2(_panel.position.round(), Vector2(width, height).round())
		if _sheet.get_rect() != rect:
			_sheet.position = rect.position
			_sheet.size = rect.size
			_sheet.queue_redraw()
	# The busts at whole multiples of their pixels, standing on the box's top edge.
	var scale: float = get_viewport().get_final_transform().get_scale().x if is_inside_tree() else 1.0
	var bust_size: Vector2 = PersonPortraits.fitted(PersonPortraits.BUST_SIZE, Vector2(PersonPortraits.BUST_SIZE) * maxf(1.0, roundf(scale)), scale)
	for bust: TextureRect in [_player_bust, _npc_bust]:
		bust.visible = _panel.visible and bust.texture != null
		bust.size = bust_size
		var left: bool = bust == _player_bust
		var x: float = _panel.position.x + BUST_INSET if left else _panel.position.x + width - BUST_INSET - bust_size.x
		bust.position = Vector2(x, _panel.position.y - bust_size.y + BUST_SINK).round()
	_plate.visible = _panel.visible and _name.visible and not _name.text.is_empty()
	if _plate.visible:
		_plate.reset_size()
		# Beside the speaker's bust, at the box's right end; with none, at its left.
		var inset: float = width - BUST_INSET - bust_size.x - _plate.size.x + 6.0 if _npc_bust.visible else PLATE_INSET
		_plate.position = (_panel.position + Vector2(inset, PLATE_OVERLAP - _plate.size.y)).round()
	if _ui != null:
		# The toasts (bottom left) stand on the box, and on the player's bust when it shows
		# there, so a new message never covers the player's face.
		var standing: float = bust_size.y - BUST_SINK if _player_bust.visible else 0.0
		_ui.toasts_lift(height + BOTTOM_MARGIN + standing if _panel.visible else 0.0)


## Leave the binding and its translated label at the right, the same space at the left.
func _subtitle_width() -> float:
	var width: float = get_viewport_rect().size.x
	var side: float = _caption_hint.get_combined_minimum_size().x + 32.0
	return maxf(1.0, width - 2.0 * side)


## One line fits the lower bar. A wrapped page extends it upward just enough for the words.
func _place_subtitle(view: Vector2) -> void:
	_subtitle.size.x = _subtitle_width()
	_subtitle.size.y = _subtitle.get_combined_minimum_size().y
	_caption_hint.reset_size()
	var words: float = _subtitle.size.y if _subtitle.visible else 0.0
	var height: float = maxf(roundf(view.y * GameContent.catalog().pacing().feel.scene_bars_share()), maxf(words, _caption_hint.size.y) + 16.0)
	_caption.size = Vector2(view.x, height)
	_caption.position = Vector2(0.0, view.y - height)
	_subtitle.position = ((_caption.size - _subtitle.size) * 0.5).round()
	_caption_hint.position = Vector2(view.x - _caption_hint.size.x - 16.0, (height - _caption_hint.size.y) * 0.5).round()
	_ui.toasts_lift(height)


## The drop of ink that falls beside 下一句 once the line is typed out, again and again. It is
## drawn by itself: the scroll and the words are not drawn again for it.
class InkDrop extends Control:
	const ROOM: float = 24.0
	const SECONDS: float = 0.95
	const FALL: float = 12.0

	var _clock: float = 0.0

	func _init() -> void:
		name = "InkDrop"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		offset_left = -ROOM

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_clock += delta
			queue_redraw()

	func _draw() -> void:
		var beat: float = fposmod(_clock / SECONDS, 1.0)
		var at := Vector2(ROOM - 9.0, size.y * 0.5 - 9.0 + beat * beat * FALL)
		var ink := Color(UiPalette.STROKE_INK, 1.0 - clampf((beat - 0.7) / 0.3, 0.0, 1.0))
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5), at + Vector2(3.6, 1), at + Vector2(0, 4), at + Vector2(-3.6, 1)]), ink)
		draw_circle(at + Vector2(0, 1.6), 3.6, ink)
		if beat < 0.35:
			draw_rect(Rect2(at.x - 14.0 * beat, size.y * 0.5 + 8.0, 28.0 * beat, 1), Color(UiPalette.STROKE_INK, 0.5 - beat))
