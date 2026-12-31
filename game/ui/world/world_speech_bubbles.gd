class_name WorldSpeechBubbles
extends Control

## What NPCs say, over their heads (DECISIONS「手感」,「说话和交互」): a chat line, a
## greeting, a shout, a stage of a story, for the feel's speech_bubble_ms (longer for a long
## line); what they only do (打了个哈欠) in a quieter grey bubble. 消息 keeps every line; the
## bottom left's toasts do not show them.
## DECISIONS「长话进对话框」: what the same NPC says next waits until the line before has been read. What
## is only overheard (chat) makes way for anything they say to the player, and is not said over it; a
## 喝令 waits for nothing. While a panel, the menu or a card lies over the map no time passes for any;
## a fight clears them all. A bubble always stands whole on the screen, and clear of the HUD's own words
## (SharedGameplayUI.word_rects()) and of the bubbles before it: over the speaker, else under or beside them.

const MAX_WIDTH: float = 220.0
## A line of more characters than this (as wide as a 汉字) stands this wide, not a tall column.
const LONG_CHARACTERS: int = 40
const LONG_WIDTH: float = 340.0
## The most characters of one say() in one bubble; what is over comes after it.
const TOGETHER_CHARACTERS: int = 60
## Lines waiting behind a bubble: past these the newest is only in 消息.
const MAX_WAITING: int = 4
## Reading a bubble: this long, and this much more for each character.
const READ_SECONDS: float = 0.6
const READ_PER_CHARACTER: float = 0.1
## The bubble's bottom edge above the body's middle (over its name).
const LIFT: float = 54.0
## Under them, its top edge below the body's middle.
const DROP: float = 26.0
## Its edge at most this far from the speaker's middle: beside them, or moved along to be clear.
const BESIDE: float = 24.0
const EDGE: float = 4.0
## 界面重做 3: said lines on paper (GameTheme's PaperPanel), a 喝令 in lacquer red on it, what
## the NPC only does on a dark plate in a quieter colour.
const TEXT_COLOR: Color = UiPalette.INK
const ALERT_TEXT_COLOR: Color = UiPalette.LACQUER
## What the NPC does rather than says.
const EMOTE_TEXT_COLOR: Color = UiPalette.MUTED
const TEXT_SIZE: int = 18
## A said line opens with who says it and how ("强盗喝道：", "店小二说道："): the bubble is over
## their head already, so it starts after that colon when it comes this soon and follows 道.
# TRANSLATORS: how a said line hands over to what is said (店小二说道：客官里边请。); a bubble shows only what follows it, when it comes within the first ten characters. What the player says beside somebody (你问：「师叔，今夜练什么？」) is worded without it ("…?" you ask.), or it would show as that person's words.
const SPEECH_MARK: String = "道："
const SPEECH_MARK_REACH: int = 10
## In a language that spaces its words the speaker is counted in words (Трактирный слуга говорит: «).
const SPEECH_MARK_WORDS: int = 6
## When what comes before the mark names the speaker, it may be this long (how they say it, first).
const SPEECH_MARK_NAMED: int = 72
## How the game itself writes a line someone says (NpcLine, the answers, a master's words…): who
## says it and what. A line known to be said by `speaker` is found by the shown language's own
## wording of these (Waiter says, "…" — 점소이가 말한다. “…” — 店小二说道：…), whatever word that
## language uses; SPEECH_MARK is left for the lines written whole (屠夫边剔骨头边嘟囔着：…).
const SAID_TEMPLATES: Array[String] = ["{npc}说道：{line}", "{npc}在你的耳边悄声说道：{line}"]
## Stands in for what is said while a template's opening is put in its finished form.
const _SAID_HERE: String = "\u0001"
## The signs a language puts round what is said: what closes each.
const _CLOSING: Dictionary[String, String] = {"“": "”", "\"": "\"", "「": "」", "『": "』", "«": "»"}  # NO_TRANSLATE: quote marks
## What may still follow a closed quote at a said line's end, and what a sentence ends with.
const _TAIL: String = " .,!?;:…。，！？；：、)）】』」”\"»\n"  # NO_TRANSLATE: punctuation
const _SENTENCE_ENDS: String = ".!?…。！？"  # NO_TRANSLATE: punctuation
## A quote sign that is its own closing (") opens after one of these, or right after another that opened.
const _BEFORE_QUOTE: String = " \n(¿¡"  # NO_TRANSLATE: punctuation

## Where a bubble stands by its speaker, the first that is clear.
enum Spot { NONE, OVER, UNDER, RIGHT, LEFT }

var _ui: SharedGameplayUI
## Over whom (character id) -> their bubble.
var _bubbles: Dictionary[StringName, Bubble] = {}


## What goes into a bubble.
class Said:
	extends RefCounted
	var text: String = ""
	## What they do, not say.
	var emote: bool = false
	var alert: bool = false
	## Overheard, not said to the player.
	var chat: bool = false


class Bubble:
	extends RefCounted
	var panel: PanelContainer
	var said: Said
	## Seconds it still stays, and until it has been read (the next line may come then).
	var left: float = 0.0
	var unread: float = 0.0
	var waiting: Array[Said] = []
	## Kept while it is clear: it does not jump about as the toasts come and go.
	var spot: Spot = Spot.NONE


func configure(ui: SharedGameplayUI) -> void:
	_ui = ui


func _ready() -> void:
	name = "WorldSpeechBubbles"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = GameTheme.shared()


## `speaker` (an NPC on the active map) says `lines` (as the log shows them); `alert`: in
## the alert red (a 喝令); `chat`: overheard, not said to the player.
func say(speaker: NpcRuntimeState, lines: Array[String], alert: bool = false, chat: bool = false) -> void:
	if speaker == null or lines.is_empty():
		return
	var said: Said = null
	var name: String = TranslationServer.translate(speaker.definition().display_name)
	for line: String in lines:
		var text: String = bubble_text(line, name)
		if text.is_empty():
			continue
		if said != null and FeelDefinition.wide_characters(said.text + text) > TOGETHER_CHARACTERS:
			_put(speaker.character_id, said)
			said = null
		if said == null:
			said = Said.new()
			said.emote = true
			said.alert = alert
			said.chat = chat
		said.text += text if said.text.is_empty() else "\n" + text
		said.emote = said.emote and not is_speech(line, name)
	if said != null:
		_put(speaker.character_id, said)


## A cry in the street, over whoever `id` is (chat).
func show_over(id: StringName, text: String, emote: bool = false, alert: bool = false) -> void:
	var said := Said.new()
	said.text = text
	said.emote = emote
	said.alert = alert
	said.chat = true
	_put(id, said)


## `said` over `id`: at once with nothing there, over chat, or as a 喝令; else after what is there.
func _put(id: StringName, said: Said) -> void:
	if said.text.is_empty() or not GameContent.catalog().pacing().feel.shows_bubbles():
		return
	var bubble: Bubble = _bubbles.get(id)
	if bubble == null or bubble.said.chat or (said.alert and not said.chat):
		_show(id, said, [])
	elif not said.chat and bubble.waiting.size() < MAX_WAITING:
		var before: Said = bubble.said if bubble.waiting.is_empty() else bubble.waiting.back()
		# Said again (the player asks once more): it stays, it does not come twice.
		if before.text == said.text:
			if bubble.waiting.is_empty():
				bubble.left = GameContent.catalog().pacing().feel.bubble_seconds(said.text)
			return
		bubble.waiting.append(said)


func _show(id: StringName, said: Said, waiting: Array[Said]) -> void:
	forget(id)
	var bubble := Bubble.new()
	bubble.said = said
	bubble.waiting = waiting
	bubble.left = GameContent.catalog().pacing().feel.bubble_seconds(said.text)
	var characters: int = FeelDefinition.wide_characters(said.text)
	bubble.unread = READ_SECONDS + characters * READ_PER_CHARACTER
	var panel := PanelContainer.new()
	panel.name = "Bubble"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.theme_type_variation = &"ToastPanel" if said.emote and not said.alert else &"PaperPanel"
	var label: Label = Label.new()
	label.text = said.text
	# Word-smart: a line never starts with its closing 。 alone.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", TEXT_SIZE)
	label.add_theme_color_override("font_color", ALERT_TEXT_COLOR if said.alert else EMOTE_TEXT_COLOR if said.emote else TEXT_COLOR)
	var font: Font = GameTheme.shared().default_font if GameTheme.shared().default_font != null else ThemeDB.get_project_theme().default_font
	var wide: float = 0.0 if font == null else font.get_multiline_string_size(said.text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x
	label.custom_minimum_size.x = minf(LONG_WIDTH if characters > LONG_CHARACTERS else MAX_WIDTH, wide + 2.0)
	panel.add_child(label)
	panel.visible = false
	add_child(panel)
	bubble.panel = panel
	_bubbles[id] = bubble


## The bubble over `character_id` now ("" when none).
func text_of(character_id: StringName) -> String:
	return "" if not _bubbles.has(character_id) else _bubbles[character_id].said.text


## Its panel (null when none).
func panel_of(character_id: StringName) -> PanelContainer:
	return null if not _bubbles.has(character_id) else _bubbles[character_id].panel


## Everything over `character_id` goes, what was still waiting with it.
func forget(character_id: StringName) -> void:
	if _bubbles.has(character_id):
		_bubbles[character_id].panel.queue_free()
		_bubbles.erase(character_id)


## `line` is said (it hands over to what is said early on: 店小二说道：…), not only done: by
## `speaker` (its shown name; "" not known) in the game's own wording of a said line, else by the
## language's speech mark. (A Korean line's word joiners are not counted: KoreanText.)
static func is_speech(line: String, speaker: String = "") -> bool:
	var text: String = KoreanText.without_joiners(line).strip_edges()
	var opening: Array[String] = _opening(text, speaker)
	if not opening.is_empty():
		return _to_the_end(text, opening[0].length())
	var mark: int = text.find(_said())
	return _within_reach(text, mark, speaker) and _to_the_end(text, mark + _said().length())


## Whether what is handed over at `from` in `text` is all the rest of it. A quote closed before the end is
## someone's words in the middle of what happens (你朗声道：「山门无事。」她蘸了印泥…): no said line. Where the mark
## itself has no quote (道：), a quote right after it may be only a word of what is said (「红烧肉」三十文一盘): it is
## such words when it ends as a sentence does.
static func _to_the_end(text: String, from: int) -> bool:
	var at: int = from - 1
	var marked: bool = at >= 0 and _CLOSING.has(text[at])
	if not marked:
		at = from
	if at >= text.length() or not _CLOSING.has(text[at]):
		return true
	var open: String = text[at]
	var close: String = _CLOSING[open]
	var deep: int = 1
	var opened: int = at
	for index: int in range(at + 1, text.length()):
		if text[index] != open and text[index] != close:
			continue
		# A quote within the quote (Let's call it "Night Rain.").
		if text[index] == open and (open != close or opened == index - 1 or _BEFORE_QUOTE.contains(text[index - 1])):
			deep += 1
			opened = index
			continue
		deep -= 1
		if deep > 0:
			continue
		for after: int in range(index + 1, text.length()):
			if not _TAIL.contains(text[after]):
				return not marked and not _SENTENCE_ENDS.contains(text[index - 1])
		return true
	return true


## Whether the mark at `mark` comes early enough in `text` to hand over to what is said, after the words that
## say who does (a quote alone, 「存じています」, says nothing of it: it may be the player's): within
## SPEECH_MARK_REACH characters or SPEECH_MARK_WORDS words; or, when what comes before it names
## `speaker` (its shown name), within SPEECH_MARK_NAMED characters (店小二がにこにこと言った。「…,
## El mozo de la posada dice con una sonrisa de oreja a oreja: "…).
static func _within_reach(text: String, mark: int, speaker: String = "") -> bool:
	if mark < 1:
		return false
	var before: String = text.left(mark)
	if not speaker.is_empty() and mark <= SPEECH_MARK_NAMED and before.to_lower().contains(KoreanText.without_joiners(speaker).to_lower()):
		return true
	if before.contains(" "):
		return before.split(" ", false).size() <= SPEECH_MARK_WORDS
	return mark <= SPEECH_MARK_REACH


## What a bubble says for `line`: what is said, without who says it (`speaker`: its shown name,
## "" not known). A language whose wording opens a quote (Waiter says, ", 말한다. “, 「, «) loses
## the closing one too.
static func bubble_text(line: String, speaker: String = "") -> String:
	var text: String = KoreanText.without_joiners(line).strip_edges()
	if not is_speech(line, speaker):
		return ShownText.of(text)
	var opening: Array[String] = _opening(text, speaker)
	if not opening.is_empty():
		text = text.substr(opening[0].length()).strip_edges()
		if not opening[1].is_empty() and text.ends_with(opening[1]):
			text = text.left(-opening[1].length()).strip_edges()
		return ShownText.of(text)
	var said: String = _said()
	text = text.substr(text.find(said) + said.length()).strip_edges()
	var closing: String = _CLOSING.get(said.right(1), "")
	if not closing.is_empty() and text.ends_with(closing):
		text = text.left(-1).strip_edges()
	return ShownText.of(text)


## `line` as it stands, who says it and all.
static func whole(line: String) -> String:
	return ShownText.of(KoreanText.without_joiners(line).strip_edges())


static func _said() -> String:
	return KoreanText.without_joiners(TranslationServer.translate(SPEECH_MARK))


## How `text` opens when `speaker` says it in the shown language's wording of a said line
## (SAID_TEMPLATES), as [that opening, the closing after what is said]; [] when it does not. The
## opening is tried as filled and as finished (a Korean particle picked, a Spanish article put
## before the name: a line may come either way).
static func _opening(text: String, speaker: String) -> Array[String]:
	if speaker.is_empty() or text.is_empty():
		return []
	var name: String = KoreanText.without_joiners(speaker)
	for template: String in SAID_TEMPLATES:
		var shown: String = KoreanText.without_joiners(TranslationServer.translate(template))
		if not shown.contains("{line}"):
			continue
		var filled: String = shown.format({"npc": name, "line": _SAID_HERE})
		var opening: String = filled.get_slice(_SAID_HERE, 0)
		var closing: String = filled.get_slice(_SAID_HERE, 1).strip_edges()
		# An opening that does not name the speaker (a language putting what is said first) tells nothing.
		if not opening.contains(name):
			continue
		var finished: String = KoreanText.without_joiners(ShownText.of(filled)).get_slice(_SAID_HERE, 0)
		for each: String in [opening, finished]:
			if not each.strip_edges().is_empty() and (text.begins_with(each) or text.to_lower().begins_with(each.to_lower())):
				return [each, closing]
	return []


func _process(delta: float) -> void:
	if _bubbles.is_empty():
		return
	var session: WorldSessionController = null if _ui == null else _ui.session()
	if session != null and session.is_initialized() and session.combat_encounter_coordinator().has_active_encounter():
		for character_id: StringName in _bubbles.keys():
			forget(character_id)
		return
	var map: WorldMapController = _shown_map()
	if map == null:
		# Nothing is read under what lies over the map: no time passes.
		for bubble: Bubble in _bubbles.values():
			bubble.panel.visible = false
		return
	var voxel := map.get_node_or_null("MapView") as WorldVoxelView
	var act: Rect2 = voxel.performance_rect() if voxel != null else Rect2()
	var occupied: Array[Rect2] = []
	if act.has_area():
		occupied.append(act)
		occupied.append(_ui.focus_marker.prompt_rect())
	var view: Rect2 = get_viewport().get_visible_rect().grow(-EDGE)
	var words: Array[Rect2] = _ui.word_rects()
	for character_id: StringName in _bubbles.keys():
		var entry: Bubble = _bubbles[character_id]
		var body: Node2D = map.npcs.runtime_body_for_character(character_id)
		if body == null:
			body = map.traffic.body_for(character_id)
		if body == null:
			forget(character_id)
			continue
		entry.left -= delta
		entry.unread -= delta
		if entry.left <= 0.0 or (entry.unread <= 0.0 and not entry.waiting.is_empty()):
			if entry.waiting.is_empty():
				forget(character_id)
				continue
			var rest: Array[Said] = entry.waiting
			_show(character_id, rest.pop_front(), rest)
			entry = _bubbles[character_id]
		var bubble: PanelContainer = entry.panel
		bubble.visible = body.is_visible_in_tree()
		if bubble.visible:
			bubble.reset_size()
			# Over the prompt when the speaker is what A goes to.
			var lift: float = maxf(LIFT, _ui.focus_marker.lift_over(body) + 4.0)
			var head: Vector2 = map.screen_position(body.global_position, lift)
			if map.projected_view:
				head = map.screen_position(body.global_position, 90.0) + Vector2.UP * maxf(0.0, lift-LIFT)
			# Under the prompt when that shows below the speaker too (screen units).
			var drop: float = maxf(DROP * map.screen_scale().y, _ui.focus_marker.drop_under(body) + 4.0)
			var at: Vector2 = _stand(entry, head, map.screen_position(body.global_position).y + drop, bubble.size, view, words)
			if entry.spot == Spot.NONE:
				at = _at_an_edge(at, head, bubble.size, view, words + ([_ui.focus_marker.player_rect(map)] as Array[Rect2]))
			if act.has_area():
				at = _clear_show(Rect2(at, bubble.size), view, _ui.card_rect(), _ui.focus_marker.player_rect(map), occupied)
				occupied.append(Rect2(at, bubble.size))
			at.y = clampf(at.y, view.position.y, maxf(view.position.y, view.end.y - bubble.size.y))
			bubble.position = at.round()
			words.append(Rect2(bubble.position, bubble.size))


## Where a bubble `extent` large stands for a speaker whose head is at `head` (`under`: how high its top is
## under them), inside `view`: the first Spot with none of `words` over it, moved along by as little as clears
## it; none being clear (Spot.NONE), where the least of it is covered.
static func _stand(bubble: Bubble, head: Vector2, under: float, extent: Vector2, view: Rect2, words: Array[Rect2]) -> Vector2:
	# One off the screen speaks from its edge.
	var middle: float = clampf(head.x, view.position.x, view.end.x)
	var over: float = minf(head.y, view.end.y) - extent.y
	var centred: float = clampf(middle - extent.x / 2.0, view.position.x, maxf(view.position.x, view.end.x - extent.x))
	var inside: Rect2 = view.grow(0.5)
	var best := Vector2(centred, over)
	var least: float = INF
	for spot: Spot in [bubble.spot, Spot.OVER, Spot.UNDER, Spot.RIGHT, Spot.LEFT]:
		var y: float = over
		var along: Array[float] = []
		match spot:
			Spot.NONE:
				continue
			Spot.RIGHT, Spot.LEFT:
				y = (head.y + under - extent.y) / 2.0
				along.append(middle + BESIDE if spot == Spot.RIGHT else middle - BESIDE - extent.x)
			_:
				if spot == Spot.UNDER:
					y = maxf(under, view.position.y)
				along.append(centred)
				for other: Rect2 in words:
					along.append(other.end.x + EDGE)
					along.append(other.position.x - EDGE - extent.x)
				along.sort_custom(func(a: float, b: float) -> bool: return absf(a + extent.x / 2.0 - middle) < absf(b + extent.x / 2.0 - middle))
		for x: float in along:
			var tried := Rect2(Vector2(x, y), extent)
			if not inside.encloses(tried) or middle < x - BESIDE or middle > x + extent.x + BESIDE:
				continue
			var covered: float = 0.0
			for other: Rect2 in words:
				covered += tried.intersection(other).get_area()
			if covered < least:
				best = tried.position
				least = covered
			if covered == 0.0:
				bubble.spot = spot
				return best
	bubble.spot = Spot.NONE
	return best


## What one says who stands under the words themselves (behind the status card): it comes out from their edge, at
## the clear place nearest to `head`; `fallback` when the screen has none.
static func _at_an_edge(fallback: Vector2, head: Vector2, extent: Vector2, view: Rect2, words: Array[Rect2]) -> Vector2:
	var across: Array[float] = [clampf(head.x - extent.x / 2.0, view.position.x, maxf(view.position.x, view.end.x - extent.x))]
	var down: Array[float] = [clampf(head.y - extent.y, view.position.y, maxf(view.position.y, view.end.y - extent.y))]
	for other: Rect2 in words:
		across.append_array([other.end.x + EDGE, other.position.x - EDGE - extent.x])
		down.append_array([other.end.y + EDGE, other.position.y - EDGE - extent.y])
	var inside: Rect2 = view.grow(0.5)
	var best: Vector2 = fallback
	var least: float = INF
	for x: float in across:
		for y: float in down:
			var tried := Rect2(Vector2(x, y), extent)
			var far: float = head.distance_squared_to(head.clamp(tried.position, tried.end))
			if far < least and inside.encloses(tried) and not words.any(func(other: Rect2) -> bool: return other.intersects(tried)):
				best = tried.position
				least = far
	return best


## Stay over the speaker. Clear the player first, then the act and earlier lines
## when there is still room below the top of the screen and the status card.
static func _clear_show(bubble: Rect2, view: Rect2, card: Rect2, player: Rect2, occupied: Array[Rect2]) -> Vector2:
	var fallback: Vector2 = bubble.position
	if bubble.intersects(player):
		bubble.position.y = player.position.y - bubble.size.y - EDGE
		if not view.encloses(bubble) or card.intersects(bubble):
			return fallback
		fallback = bubble.position
	# Each move puts at least one more obstacle entirely below the line.
	for i: int in occupied.size() + 1:
		var top: float = bubble.end.y
		for other: Rect2 in occupied:
			if other.has_area() and bubble.intersects(other):
				top = minf(top, other.position.y - EDGE)
		if top == bubble.end.y:
			break
		bubble.position.y = top - bubble.size.y
		if bubble.intersects(player):
			bubble.position.y = player.position.y - bubble.size.y - EDGE
		if not view.encloses(bubble) or card.intersects(bubble):
			return fallback
	return bubble.position


## The map the player sees now, null while something lies over it.
func _shown_map() -> WorldMapController:
	if _ui == null or not _ui.visible or _ui.menu.is_presented() or _ui.panel_open() or _ui.scene_covered():
		return null
	var session: WorldSessionController = _ui.session()
	if session == null or not session.is_initialized() or session.presentation_held(WorldSessionController.WORLD_BUILD_HOLD) or _ui.card_over():
		return null
	return session.active_map() as WorldMapController
