extends RefCounted

## 声望页「旗阵」(DECISIONS「声望页」): each house's crest, cloth and face in the data; the beam of
## banners for the houses that have something to say, in their layers; the chosen one's paper
## (name, layer, place, sentences, a face once its person was met under any of their
## definitions); what the page reads out; where keys land; the page whole on the owner's screen,
## in a 1280×720 window and on a narrow one; and what moves when the feel is on.

## The page's size in the menu on a 2560×1440 screen (1280×720 logical), in a 1280×720 window
## (960×540 logical) and on a narrow one.
const OWNER_PAGE := Vector2(1164, 544)
const WINDOW_PAGE := Vector2(836, 364)
const NARROW_PAGE := Vector2(520, 544)

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_data()
	var host := Control.new()
	host.theme = GameTheme.shared()
	host.size = OWNER_PAGE
	tree.root.add_child(host)
	var page := StandingPage.new()
	host.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await tree.process_frame
	await _test_nothing(tree, page)
	var state: CharacterState = _known()
	await _test_beam(tree, page, state)
	await _test_layout(tree, page, state)
	await _test_choosing(tree, page, state)
	await _test_faces(tree, page, state)
	await _test_kept(tree, page, state)
	await _test_small(tree, host, page, state)
	await _test_every_house(tree, host, page)
	await _test_names(tree, host)
	await _test_long_names(tree, host)
	await _test_moving(tree, page, state)
	page.hide()
	await _test_dealings(tree, host)
	host.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


func _check(ok: bool, message: String) -> void:
	_count += 1
	if not ok:
		_failures.append(message)


func _test_of(state: CharacterState) -> Callable:
	var temps: Dictionary[String, int] = {}
	var held: Dictionary[StringName, bool] = {}
	return func(condition: JournalEntryDefinition) -> bool: return JournalLog.holds(condition, state, temps, held)


## TEST-ONLY: a player of 封山剑派 whom 振远, the 官府 and 逆灵宫 have something to say about (the
## marks their own lines ask, as the game writes them).
func _known() -> CharacterState:
	var state := CharacterState.new()
	state.family.family_id = &"family.fonxan"
	for mark: String in ["看过镖单", "程不平写了信", "陈显祖作了证", "进了逆灵宫"]:
		state.marks[mark] = 1
	return state


func _settle(tree: SceneTree, frames: int = 3) -> void:
	for i: int in frames:
		await tree.process_frame


func _inside(outer: Rect2, inner: Rect2) -> bool:
	return outer.grow(0.5).encloses(inner)


func _test_data() -> void:
	var marks: Dictionary[String, bool] = {}
	var cloths: Dictionary[String, bool] = {}
	var factions: Array[FactionDefinition] = GameContent.catalog().factions()
	_check(factions.size() == 12, "twelve houses (%d)" % factions.size())
	for faction: FactionDefinition in factions:
		_check(faction.crest.length() == 1 and not marks.has(faction.crest), "%s: a crest of one character, its own (%s)" % [faction.faction_id, faction.crest])
		marks[faction.crest] = true
		_check(faction.banner.length() == 6 and faction.banner.is_valid_html_color() and not cloths.has(faction.banner), "%s: a cloth colour of its own (%s)" % [faction.faction_id, faction.banner])
		cloths[faction.banner] = true
		_check(not faction.face.is_empty() and PersonPortraits.bust(faction.face) != null, "%s: someone speaks for it, and they have a picture (%s)" % [faction.faction_id, faction.face])
		_check(PersonLooks.shown_id(faction.face) == faction.face, "%s: the face is the id the pictures go by, not a second definition of the person" % faction.faction_id)


func _test_nothing(tree: SceneTree, page: StandingPage) -> void:
	page.fill(_test_of(CharacterState.new()))
	await _settle(tree)
	_check(page.shown_text() == StandingPage.NOTHING_YET, "nobody remembers a new player: %s" % page.shown_text())
	var nothing := page.get_node("Nothing") as Label
	_check(page.banners.is_empty() and not page.verdict.visible and nothing.visible, "an empty beam, no paper, the one sentence")
	_check(_inside(Rect2(Vector2.ZERO, page.size), nothing.get_rect()) and nothing.position.y >= StandingPage.BEAM_TOP + StandingPage.BEAM_HIGH, "the sentence stands on the page, under the beam (%s)" % nothing.get_rect())
	_check(page.focus_target() == null and page.chosen() == &"", "nothing to choose")
	page.fill(Callable())
	_check(page.shown_text() == StandingPage.NOTHING_YET, "no test: nothing either")


func _test_beam(tree: SceneTree, page: StandingPage, state: CharacterState) -> void:
	page.fill(_test_of(state), state)
	await _settle(tree)
	_check(page.house_ids() == [&"fonxan", &"zhenyuan", &"court", &"niling"], "the houses with something to say, in the catalogue's order: %s" % [page.house_ids()])
	_check(page.banners.size() == 4 and page.chosen() == &"fonxan" and page.verdict.visible and not (page.get_node("Nothing") as Label).visible, "a banner each, the first chosen, the paper up")
	var lines: PackedStringArray = page.shown_text().split("\n")
	_check(lines[0] == "封山剑派 · 门派 · 雪亭镇" and lines[1] == "· 你是封山剑派的弟子，师父是柳淳风。", "read out as before: a house's line, then its sentences (%s / %s)" % [lines[0], lines[1]])
	_check(lines.has("官府 · 交情 · 乔阴 · 天驼关 · 京师") and lines.has("· 乔阴知县程不平替你写过一封信。") and lines.has("逆灵宫 · 秘密 · 野羊山北麓") and lines.has("· 你进过那座黑砖道观。"), "every house is read out, chosen or not")
	_check(lines.size() == 4 + 1 + 1 + 2 + 1, "and nothing else (%d lines)" % lines.size())
	var own: StandingBanner = page.banner(&"fonxan")
	_check(own.member and own.lit and own.crest() == "封" and own.tooltip_text == "封山剑派 · 门派 · 雪亭镇", "the player's own house: the tassel, lit, its crest, its hint")
	_check(not page.banner(&"zhenyuan").member and not page.banner(&"zhenyuan").lit and page.banner(&"niling").crest() == "灵", "the others: no tassel, not lit, their own crests")
	_check(page.banner(&"maoshan") == null and not page.shows_face(&"maoshan"), "a house with nothing to say hangs no banner")
	# The cloth's end says the layer.
	var sect: PackedVector2Array = own.outline(200.0)
	var tie: PackedVector2Array = page.banner(&"court").outline(200.0)
	var secret: PackedVector2Array = page.banner(&"niling").outline(200.0)
	_check(sect.size() == 5 and sect[3].y < sect[2].y, "a 门派's cloth ends in a swallowtail")
	_check(tie.size() == 4 and is_equal_approx(tie[2].y, tie[3].y), "交情's cloth ends straight (a fringe under it)")
	_check(secret.size() == 5 and secret[3].y > secret[2].y, "a 秘密's cloth ends in a point")
	# The paper.
	var paper: StandingVerdict = page.verdict
	_check(paper.title.text == "封山剑派" and paper.place.text == "雪亭镇" and paper.sentences() == ["你是封山剑派的弟子，师父是柳淳风。"], "the paper: the chosen house's name, place and sentences (%s)" % [paper.sentences()])
	_check(not paper.face.visible and not page.shows_face(&"fonxan"), "nobody met: the crest stands where the face would")


func _test_layout(tree: SceneTree, page: StandingPage, state: CharacterState) -> void:
	page.fill(_test_of(state), state)
	await _settle(tree)
	var whole := Rect2(Vector2.ZERO, page.size)
	var last_end: float = -1.0
	var layers_apart: bool = true
	for index: int in page.banners.size():
		var item: StandingBanner = page.banners[index]
		_check(_inside(whole, item.get_rect()) and is_equal_approx(item.position.y, StandingPage.BEAM_TOP + StandingPage.BEAM_HIGH), "%s hangs from the beam, on the page (%s)" % [item.name, item.get_rect()])
		_check(item.position.x >= last_end + StandingPage.BANNER_GAP - 0.5, "%s clear of the one before" % item.name)
		if index > 0 and page.banners[index - 1].house.layer != item.house.layer and item.position.x < last_end + StandingPage.LAYER_GAP:
			layers_apart = false
		last_end = item.get_rect().end.x
		_check(item.name_fits(), "%s: the whole name stands on the cloth on the owner's screen" % item.name)
	_check(layers_apart, "a wider gap where the layer changes")
	var paper: StandingVerdict = page.verdict
	var lowest: float = page.banners[0].position.y + StandingBanner.ROD + page.banners[0].high + StandingBanner.LIT_DROP
	_check(_inside(whole, paper.get_rect()) and paper.position.y >= lowest, "the paper under the chosen banner's drop, on the page (%s, cloth to %s)" % [paper.get_rect(), lowest])
	var lit: StandingBanner = page.banner(page.chosen())
	_check(is_equal_approx(paper.point_at + paper.position.x, lit.position.x + lit.size.x * 0.5), "the notch under the chosen banner")
	var sheet := Rect2(Vector2.ZERO, paper.size)
	for part: Control in [paper.face, paper.title, paper.place, paper.scroll]:
		_check(_inside(sheet, part.get_rect()), "%s on the paper (%s in %s)" % [part.name, part.get_rect(), paper.size])
	_check(paper.across() and paper.title.get_rect().end.x <= paper.scroll.position.x and paper.face.get_rect().end.x <= paper.title.position.x, "face, name, sentences from the left on a wide paper")
	_check(paper.title.get_rect().end.y <= paper.place.position.y + 30.0 and paper.place.get_rect().end.y <= paper.size.y, "the place under the name")
	_check(paper.face.size.x == paper.face.size.y and paper.face.size.x >= StandingVerdict.FACE_LEAST, "the face's box is square (%s)" % paper.face.size)
	_check(paper.title.get_line_count() == 1, "a four-character name on one line")


func _test_choosing(tree: SceneTree, page: StandingPage, state: CharacterState) -> void:
	page.fill(_test_of(state), state)
	await _settle(tree)
	page.banner(&"court").grab_focus()
	await _settle(tree)
	_check(page.chosen() == &"court" and page.banner(&"court").lit and not page.banner(&"fonxan").lit, "coming onto a banner chooses its house")
	var paper: StandingVerdict = page.verdict
	_check(paper.title.text == "官府" and paper.place.text == "乔阴 · 天驼关 · 京师" and paper.sentences() == ["乔阴知县程不平替你写过一封信。", "陈显祖是你护送进县衙作的证。"], "the paper is the 官府's now: %s" % [paper.sentences()])
	var lit: StandingBanner = page.banner(&"court")
	_check(is_equal_approx(paper.point_at + paper.position.x, lit.position.x + lit.size.x * 0.5), "the notch moved under it")
	_check(page.focus_target() == lit, "keys and pad start on the chosen banner")
	# The beam is walked left and right; down stays (the paper has no stop).
	var first: StandingBanner = page.banners[0]
	var last: StandingBanner = page.banners[page.banners.size() - 1]
	_check(first.get_node(first.focus_neighbor_left) == first and first.get_node(first.focus_neighbor_right) == page.banners[1], "the first banner: left stays, right goes on")
	_check(last.get_node(last.focus_neighbor_right) == last and last.get_node(last.focus_neighbor_left) == page.banners[page.banners.size() - 2], "the last: right stays, left goes back")
	_check(lit.get_node(lit.focus_neighbor_bottom) == lit, "down stays on the banner")
	# A click does what the keys do.
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	page.banner(&"niling")._gui_input(click)
	await _settle(tree)
	_check(page.chosen() == &"niling" and page.banner(&"niling").has_focus() and page.verdict.title.text == "逆灵宫", "a click chooses too")
	page.choose(&"maoshan")
	_check(page.chosen() == &"niling", "a house not on the beam cannot be chosen")
	page.banner(&"niling").release_focus()


func _test_faces(tree: SceneTree, page: StandingPage, state: CharacterState) -> void:
	# 柳淳风 met at the 大会 (another definition of him, wearing his card): his house shows his face.
	state.seen_npcs["native.npc.assembly_liu_chunfeng"] = 1
	page.fill(_test_of(state), state)
	await _settle(tree)
	_check(page.shows_face(&"fonxan") and not page.shows_face(&"court") and not page.shows_face(&"niling"), "the face of whoever speaks for a house, once met under any of their definitions; nobody else's")
	page.choose(&"fonxan")
	await _settle(tree)
	_check(page.verdict.face.visible and page.verdict.face.texture == PersonPortraits.bust("common.npc.swordsman.master"), "his picture on the paper")
	page.choose(&"court")
	await _settle(tree)
	_check(not page.verdict.face.visible, "the 官府's man not met: its crest")
	# A drawn name's suffix does not hide who it is.
	state.seen_npcs[String(NpcDefinition.named_id(&"choyin.npc.judgeman", 2))] = 2
	page.fill(_test_of(state), state)
	await _settle(tree)
	_check(page.shows_face(&"court") and page.verdict.face.visible, "met since: the page shows him the next time it is filled")
	page.fill(_test_of(state))
	await _settle(tree)
	_check(not page.shows_face(&"fonxan") and not page.shows_face(&"court"), "no state: crests alone")
	page.fill(_test_of(state), state)
	await _settle(tree)


func _test_kept(tree: SceneTree, page: StandingPage, state: CharacterState) -> void:
	page.choose(&"court")
	await _settle(tree)
	var before: StandingBanner = page.banner(&"court")
	page.fill(_test_of(state), state)
	_check(page.banner(&"court") == before, "filled again with nothing new: the beam is left as it hangs")
	before.grab_focus()
	state.marks["安妮儿说了等"] = 1
	page.fill(_test_of(state), state)
	await _settle(tree)
	_check(page.house_ids() == [&"fonxan", &"zhenyuan", &"court", &"dongfang", &"niling"] and page.chosen() == &"court", "a new house joins the beam; the choice stays (%s)" % [page.house_ids()])
	_check(page.banner(&"court").has_focus() and page.banner(&"court").lit, "and the keys stay on it")
	state.marks.erase("程不平写了信")
	state.marks.erase("陈显祖作了证")
	page.fill(_test_of(state), state)
	await _settle(tree)
	_check(page.chosen() == &"fonxan" and page.verdict.title.text == "封山剑派" and page.banner(&"court") == null, "the chosen house gone from the beam: the first is chosen")
	state.marks["程不平写了信"] = 1
	state.marks["陈显祖作了证"] = 1
	state.marks.erase("安妮儿说了等")
	page.fill(_test_of(state), state)
	page.banner(&"fonxan").release_focus()
	await _settle(tree)


func _test_small(tree: SceneTree, host: Control, page: StandingPage, state: CharacterState) -> void:
	host.size = WINDOW_PAGE
	await _settle(tree)
	page.choose(&"court")
	await _settle(tree)
	var whole := Rect2(Vector2.ZERO, page.size)
	var paper: StandingVerdict = page.verdict
	for item: StandingBanner in page.banners:
		_check(_inside(whole, item.get_rect()), "a 1280×720 window: %s on the page" % item.name)
	_check(not page.banners[0].name_fits() and page.banners[0].high <= WINDOW_PAGE.y * 0.31, "short banners there, the name left to the paper (%s)" % page.banners[0].high)
	for item: StandingBanner in page.banners:
		_check(item.crest_shown(), "a 1280×720 window: %s carries its crest, wide and short as it hangs (%s × %s)" % [item.name, item.size.x, item.high])
	_check(_inside(whole, paper.get_rect()) and paper.size.y >= 150.0, "the paper has the height the banners left (%s)" % paper.get_rect())
	var sheet := Rect2(Vector2.ZERO, paper.size)
	for part: Control in [paper.face, paper.title, paper.place, paper.scroll]:
		_check(_inside(sheet, part.get_rect()), "window: %s on the paper (%s in %s)" % [part.name, part.get_rect(), paper.size])
	_check(paper.across() and paper.title.get_rect().end.x <= paper.scroll.position.x, "still side by side at this width")
	_check(paper.scroll.size.y >= 100.0 and paper.lines.size.x <= paper.scroll.size.x + 0.5, "the sentences have room and wrap inside it (%s)" % paper.scroll.size)
	# A narrow page: the sentences go under the name.
	host.size = NARROW_PAGE
	await _settle(tree)
	whole = Rect2(Vector2.ZERO, page.size)
	sheet = Rect2(Vector2.ZERO, paper.size)
	_check(not paper.across() and paper.scroll.position.y >= paper.title.get_rect().end.y and paper.scroll.position.x >= paper.face.get_rect().end.x, "narrow: the sentences under the name, beside the face")
	for part: Control in [paper.face, paper.title, paper.place, paper.scroll]:
		_check(_inside(sheet, part.get_rect()), "narrow: %s on the paper (%s in %s)" % [part.name, part.get_rect(), paper.size])
	for item: StandingBanner in page.banners:
		_check(_inside(whole, item.get_rect()), "narrow: %s on the page" % item.name)
	host.size = OWNER_PAGE
	await _settle(tree)


## A banner's name. Square characters stand one under the other; a name in letters runs down
## the cloth on its side, in as few lines as carry it whole; a name that cannot stand whole is
## left to the paper. A control's Korean comes with word joiners in it: the cloth takes them out.
func _test_names(tree: SceneTree, host: Control) -> void:
	var font: Font = host.get_theme_default_font()
	var px: int = GameTheme.text_size(20)
	var made: Array[StandingBanner] = []
	for name: String in ["Officialdom", "Empty Mountain School", "Escuela de la Montaña Vacía", "Охранная контора Чжэньюань", KoreanText.keep_words("봉산검파"), "封山剑派"]:
		var house := FactionDefinition.new()
		house.faction_id = StringName("t%d" % made.size())
		house.name = name
		house.layer = FactionDefinition.LAYER_SECT
		house.crest = "t"
		house.banner = "3f6f8f"
		var item := StandingBanner.new(house)
		host.add_child(item)
		item.size = Vector2(100.0, 250.0 + StandingBanner.FOOT)
		item.high = 250.0
		made.append(item)
	await _settle(tree)
	_check(made[0].name_lines() == PackedStringArray(["Officialdom"]) and made[0].name_fits(), "a short name in letters: one line down the cloth (%s)" % [made[0].name_lines()])
	for item: StandingBanner in made.slice(1, 4):
		var lines: PackedStringArray = item.name_lines()
		_check(lines.size() >= 2 and lines.size() <= StandingBanner.NAME_LINES and " ".join(lines) == item.house.name and item.name_fits(), "%s: the whole name in two or three lines (%s)" % [item.house.name, lines])
		for line: String in lines:
			_check(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= item.high - item.size.x * 0.86, "%s: 「%s」 no longer than the cloth under the crest" % [item.house.name, line])
	_check(made[4].house.name.contains(KoreanText.WORD_JOINER) and made[4].shown_name() == "봉산검파" and StandingBanner.squares(made[4].shown_name()) and made[4].name_fits(), "Korean: the joiners come out, the name stands character under character (%s)" % made[4].shown_name())
	_check(StandingBanner.squares(made[5].shown_name()) and made[5].name_lines().size() == 1 and made[5].name_fits(), "Han: character under character")
	_check(not StandingBanner.squares("Empty Mountain School") and not StandingBanner.squares(""), "letters are not square characters")
	# A cloth too short, or too narrow for more than a line: the name is left to the paper.
	made[1].high = 110.0
	_check(made[1].name_lines().is_empty() and not made[1].name_fits(), "a short cloth carries no part of a name (%s)" % [made[1].name_lines()])
	made[2].size.x = 40.0
	_check(made[2].name_lines().size() <= 1 and not made[2].name_fits(), "a narrow cloth has one line's room: the long name does not go on it (%s)" % [made[2].name_lines()])
	for item: StandingBanner in made:
		item.free()


## A long name in letters on the low paper of a 1280×720 window: the name's column (name, stamp,
## place) stays on the paper beside the sentences.
func _test_long_names(tree: SceneTree, host: Control) -> void:
	var paper := StandingVerdict.new()
	host.add_child(paper)
	paper.size = Vector2(752.0, 171.0)
	for row: Array in [["Охранная контора Чжэньюань", "Уезд Цяоинь · застава Тяньто · столица"], ["Escuela de la Montaña Vacía", "Sombra Alta · Paso del Camello · la Capital"], ["Hermandad de los Mendigos", "Sombra Alta"]]:
		var house := FactionDefinition.new()
		house.faction_id = &"long"
		house.name = row[0]
		house.place = row[1]
		house.layer = FactionDefinition.LAYER_TIE
		house.crest = "t"
		house.banner = "3f6f8f"
		var said: Array[String] = ["一句。"]
		paper.show_house(house, said, null, false, false)
		paper.queue_sort()
		await _settle(tree)
		var sheet := Rect2(Vector2.ZERO, paper.size)
		_check(paper.across() and _inside(sheet, paper.title.get_rect()) and _inside(sheet, paper.place.get_rect()), "%s: its name and place on the low paper (%s, %s in %s)" % [row[0], paper.title.get_rect(), paper.place.get_rect(), paper.size])
		_check(paper.title.get_rect().end.y <= paper.place.position.y + 0.5 and paper.title.get_rect().end.x <= paper.scroll.position.x, "%s: the name over the place, clear of the sentences" % row[0])
	paper.free()


## Every house at once (TEST-ONLY: a test under which every sentence holds): twelve banners
## still hang clear of each other on the owner's screen and in a 1280×720 window, and the
## longest verdict scrolls inside its paper.
func _test_every_house(tree: SceneTree, host: Control, page: StandingPage) -> void:
	var all: Callable = func(_condition: JournalEntryDefinition) -> bool: return true
	for room: Vector2 in [OWNER_PAGE, WINDOW_PAGE]:
		host.size = room
		page.fill(all)
		await _settle(tree)
		_check(page.banners.size() == 12, "twelve banners (%d)" % page.banners.size())
		var whole := Rect2(Vector2.ZERO, page.size)
		var last_end: float = -100.0
		var clear: bool = true
		for item: StandingBanner in page.banners:
			if not _inside(whole, item.get_rect()) or item.position.x < last_end + StandingPage.BANNER_GAP - 0.5:
				clear = false
			last_end = item.get_rect().end.x
		_check(clear, "%s: twelve banners on the page, clear of each other (to %s of %s)" % [room, last_end, page.size.x])
		var paper: StandingVerdict = page.verdict
		var crests: bool = true
		for item: StandingBanner in page.banners:
			crests = crests and item.crest_shown()
		_check(crests, "%s: every one of the twelve carries its crest" % room)
		# The banners at the beam's ends hang past the paper's corners: the notch stays on the paper.
		for id: StringName in [page.house_ids()[0], page.house_ids()[11]]:
			page.choose(id)
			await _settle(tree)
			_check(paper.notch_at() >= StandingVerdict.NOTCH and paper.notch_at() <= paper.size.x - StandingVerdict.NOTCH, "%s: %s chosen, the paper's notch on the paper (%s of %s)" % [room, id, paper.notch_at(), paper.size.x])
		page.choose(&"court")
		await _settle(tree)
		_check(paper.sentences().size() == 21 and paper.lines.size.y > paper.scroll.size.y and _inside(Rect2(Vector2.ZERO, paper.size), paper.scroll.get_rect()), "%s: the 官府's twenty-one sentences scroll inside the paper" % room)
		page.choose(&"fonxan")
	host.size = OWNER_PAGE
	await _settle(tree)


func _test_moving(tree: SceneTree, page: StandingPage, state: CharacterState) -> void:
	page.fill(_test_of(state), state)
	page.choose(&"fonxan")
	await _settle(tree)
	_check(not page.is_processing() and page.banners[0].unrolled == 1.0 and page.banners[0].swing == 0.0, "the feel off: the banners hang still, whole (%s %s %s)" % [page.is_processing(), page.banners[0].unrolled, page.banners[0].swing])
	TestFeel.use()
	page.hide()
	page.show()
	_check(page.is_processing() and page.banners[0].unrolled == 0.0 and page.banners[3].unrolled == 0.0, "the feel on, the page shown: the banners start rolled up")
	await _settle(tree, 20)
	_check(page.banners[0].unrolled > 0.0 and page.banners[0].unrolled > page.banners[3].unrolled, "they come down one after the other (%s, %s)" % [page.banners[0].unrolled, page.banners[3].unrolled])
	await _settle(tree, 60)
	var down: bool = true
	for item: StandingBanner in page.banners:
		if item.unrolled < 1.0:
			down = false
	_check(down, "all down inside a second and a half")
	_check(absf(page.banners[0].swing) < 0.02, "at rest they only sway a little (%s)" % page.banners[0].swing)
	page.choose(&"court")
	var rows: Array[Node] = page.verdict.lines.get_children()
	_check(rows.size() == 2 and (rows[0] as Control).modulate.a == 0.0 and page.verdict.position.y > page._paper_top, "a new choice: the paper comes up from below, its sentences not yet written")
	await _settle(tree, 4)
	_check(page.verdict.position.y > page._paper_top + 1.0 and page.verdict.position.y < page._paper_top + StandingPage.RISE, "a few frames on it is still on its way up (%s over %s)" % [page.verdict.position.y, page._paper_top])
	_check(absf(page.banner(&"court").swing) > 0.02, "the chosen banner swings (%s)" % page.banner(&"court").swing)
	await _settle(tree, 50)
	_check((rows[0] as Control).modulate.a == 1.0 and (rows[1] as Control).modulate.a == 1.0 and page.verdict.title.modulate.a == 1.0, "written in inside a second")
	_check(is_equal_approx(page.verdict.position.y, page._paper_top), "and the paper is back where it lies")
	page.choose(&"fonxan")
	page.choose(&"court")
	_check(page.verdict.title.modulate.a == 1.0 and (page.verdict.lines.get_child(1) as Control).modulate.a == 1.0 and is_equal_approx(page.verdict.position.y, page._paper_top), "fast steps: the last house is readable at once, the paper at rest")
	await _settle(tree, 50)
	_check(page.verdict.sentences().size() == 2 and (page.verdict.lines.get_child(1) as Control).modulate.a == 1.0, "a choice changed twice in a frame still ends written")
	page.hide()
	_check(not page.is_processing(), "hidden: nothing runs")
	TestFeel.restore()
	page.show()
	await _settle(tree)
	_check(not page.is_processing() and page.banners[0].unrolled == 1.0 and page.banners[0].swing == 0.0, "the feel off again: still")


## The menu shows the page before asking it for the current lines.
func _turn_to(stack: MenuMotion, page: StandingPage, state: CharacterState) -> void:
	stack.begin_turn()
	page.show()
	page.fill(_test_of(state), state)
	stack.finish_turn(MenuMotion.TURN_SECONDS)


func _quiet(page: StandingPage) -> bool:
	return page.banners.all(func(item: StandingBanner) -> bool: return item.stitch == 1.0)


func _test_dealings(tree: SceneTree, host: Control) -> void:
	TestFeel.use()
	var stack := MenuMotion.new()
	stack.size = OWNER_PAGE
	host.add_child(stack)
	var page := StandingPage.new()
	page.hide()
	stack.add_child(page)
	var state: CharacterState = _known()
	state.marks.erase("陈显祖作了证")
	page.remember(_test_of(state), state)
	_check(page.banners.is_empty(), "loading the journey hangs no banners in advance")
	_turn_to(stack, page, state)
	await _settle(tree, 18)
	_check(page.banners.size() == 4 and _quiet(page), "a loaded player's old dealings stay quiet")
	page.hide()
	state.marks["陈显祖作了证"] = 1
	state.marks["安妮儿说了等"] = 1
	_turn_to(stack, page, state)
	await _settle(tree, 3)
	_check(page.banner(&"court").stitch == 0.0, "no flutter during a quick pass over the tab")
	page.hide()
	_check(_quiet(page) and not page.is_processing(), "no embroidery runs out of sight")
	_turn_to(stack, page, state)
	await _settle(tree, 16)
	var changed: StandingBanner = page.banner(&"court")
	var added: StandingBanner = page.banner(&"dongfang")
	_check(changed.stitch > 0.0 and changed.stitch < 1.0 and added.stitch == changed.stitch, "a new sentence and a new tie both stitch once the tab settles")
	_check(page.banner(&"fonxan").stitch == 1.0 and page.banner(&"zhenyuan").stitch == 1.0 and page.banner(&"niling").stitch == 1.0 and page.banner(&"maoshan") == null, "no change to other houses, including an unknown one")
	var before: float = changed.stitch
	var target: Rect2 = changed.get_rect()
	changed.grab_focus()
	_check(page.chosen() == &"court" and page.verdict.sentences().size() == 2 and (page.verdict.lines.get_child(1) as Control).modulate.a == 1.0, "the new sentence can be read immediately")
	added.grab_focus()
	changed.grab_focus()
	page.fill(_test_of(state), state)
	await _settle(tree, 6)
	_check(changed.has_focus() and changed.get_rect() == target and changed.stitch > before, "crossing the beam and refreshing neither move the target nor restart the thread")
	await _settle(tree, 60)
	_check(_quiet(page), "the thread fades")
	page.hide()
	_turn_to(stack, page, state)
	_check(_quiet(page), "no second flutter on return")
	var locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("eo" if locale == "en" else "en")
	state.seen_npcs["native.npc.assembly_liu_chunfeng"] = 1
	page.fill(_test_of(state), state)
	_check(page.shows_face(&"fonxan") and _quiet(page), "a change of language and a new face leave the dealings alone")
	TranslationServer.set_locale(locale)
	page.fill(_test_of(state), state)
	state.family.family_id = &"family.fonxan_north"
	page.fill(_test_of(state), state)
	await _settle(tree, 16)
	_check(page.banner(&"fonxan").stitch > 0.0 and page.banner(&"fonxan").stitch < 1.0, "a different verdict with the same sentence count")
	page.hide()
	_check(_quiet(page), "leaving ends even a running flutter")
	TestFeel.restore()
	state.marks["守馆办完了"] = 1
	_turn_to(stack, page, state)
	_check(_quiet(page) and not page.is_processing() and page.shown_text().contains("是你清的。"), "feel off: new words, flags still")
	stack.free()
