extends RefCounted

## 角色页 (角色页重做, DECISIONS「角色页」): the scroll down the left with the seal of what one is on
## its paper and a small seal for each thing seen through; four wells of one size at its right,
## their headings on one line, the road under them; a number as a pair; a bar's three readings;
## the star's rays from what one is born with; the road showing what its width holds and
## counting the rest; the page whole on the owner's screen, stacked on a narrow one. TEST-ONLY
## fixtures, marked where used.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")

## The page's size in the menu on a 2560×1440 screen (1280×720 logical) and on a narrow one.
const OWNER_PAGE := Vector2(1164, 544)
const NARROW_PAGE := Vector2(836, 544)

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_pair_cell()
	_test_bar()
	_test_seal()
	await _test_road(tree)
	var session: WorldSessionController = Work.create_session(tree)
	await tree.process_frame
	await _test_layout(tree, session)
	_test_page(session)
	_test_changes(session)
	session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


func _test_pair_cell() -> void:
	var cell := PairCell.new("Pair")
	cell.show_pair("定力", "30", "line")
	_check(cell.text == "定力 30" and cell.pair_name == "定力" and cell.pair_value == "30" and cell.tooltip_text == "line", "a pair keeps its whole line as its text: " + cell.text)
	cell.show_line("可用潜能 450 / 450", "line", "（已满，先去请教或自学）")
	_check(cell.pair_name == "可用潜能" and cell.pair_value == "450 / 450" and cell.text == "可用潜能 450 / 450（已满，先去请教或自学）", "a whole line parts where its number starts; what comes after is said, not drawn: %s | %s" % [cell.pair_name, cell.pair_value])
	cell.show_line("没有数字", "")
	_check(cell.pair_name == "没有数字" and cell.pair_value.is_empty(), "no number: the line is the name")
	_check(cell.focus_mode == Control.FOCUS_ALL and cell.get_theme_color(&"font_color").a == 0.0, "the keys stop on it; the label's own words are not drawn")
	cell.free()


func _test_bar() -> void:
	var bar := VitalBar.new("Bar", Color.RED)
	bar.show_track(72, 112, 160)
	_check(is_equal_approx(bar.shares().x, 0.45) and is_equal_approx(bar.shares().y, 0.7), "what one has and what rest brings back: %s" % bar.shares())
	bar.show_track(0, 0, 0)
	_check(bar.shares() == Vector2(0.0, 1.0), "no maximum yet (内力 0 / 0): an empty groove, nothing held down by a wound: %s" % bar.shares())
	bar.show_track(5, 0, 0)
	_check(bar.shares() == Vector2(0.0, 1.0), "no maximum: nothing over the bar's length")
	bar.show_track(30, 100, 100)
	_check(is_equal_approx(bar.shares().y, 1.0), "no wound: the whole bar is one's to fill")
	bar.free()
	# The fight's stroke in the fight's colours (DECISIONS「别的界面用同一套画」).
	var sheet := CharacterSheet.new()
	for key: String in ["essence", "vitality", "spirit", "force"]:
		_check(sheet.resource_bars[StringName(key)].colour == BattleHudPaint.bar_colour(key), "%s in the colour it has in a fight" % key)
	sheet.free()


func _test_seal() -> void:
	var seal := RankSeal.new()
	seal.show_rank("【 平  民 】", "")
	_check(seal.written == "【 平  民 】", "the page's text keeps rankd.c's word")
	_check(not seal.word.contains("【") and not seal.word.contains("】") and seal.word.strip_edges() == seal.word, "the seal's word has no brackets: " + seal.word)
	if GameTheme.brush_hand:
		_check(seal.word == "平民" and seal.stacked(), "two characters stand one over the other")
	var large: Vector2 = seal.get_minimum_size()
	seal.side = CharacterSheet.SEAL_SIDE_SMALL
	_check(seal.get_minimum_size().x < large.x or not seal.stacked(), "a smaller square on a small scroll")
	# A longer word stays narrow, so it stands beside the figure's feet: a word written in squares
	# down a tall plate, a word in letters on its side up one.
	seal.side = RankSeal.SIDE
	seal.show_rank("【 武林盟主 】", "")
	_check(seal.word == "武林盟主" and not seal.stacked() and not seal.turned(), "four characters: neither a square nor on its side")
	var tall: Vector2 = seal.get_minimum_size()
	_check(tall.y > tall.x * 2.0 and tall.x <= large.x, "down a tall plate, no wider than the square: %s" % tall)
	seal.show_rank("[ Commoner ]", "")
	_check(seal.word == "Commoner" and seal.turned() and not seal.stacked(), "letters lie on their side: " + seal.word)
	var spine: Vector2 = seal.get_minimum_size()
	_check(spine.y > spine.x and spine.x <= large.x, "up a tall plate, no wider than the square: %s" % spine)
	seal.show_rank("[ Sword Saint ]", "")
	_check(seal.word == "Sword Saint", "a word in letters keeps its spaces: " + seal.word)
	seal.free()


## The road shows as many of the newest marks as its width holds and counts the rest.
func _test_road(tree: SceneTree) -> void:
	var lines: Array[Dictionary] = []
	for index: int in 8:
		lines.append({"kind": "chain" if index % 2 == 0 else "region", "text": "第 %d 件事" % index})
	var unlaid := DeedTrail.new()
	unlaid.show_deeds(lines, 8)
	_check(unlaid.shown == 8 and unlaid.lines().size() == 8, "not laid out: every mark")
	unlaid.free()
	var trail := DeedTrail.new()
	tree.root.add_child(trail)
	trail.show_deeds(lines, 20)
	trail.size = Vector2(1600, DeedTrail.HEIGHT)
	await tree.process_frame
	_check(trail.shown == 8 and trail.more.visible and trail.more.text == "……还有 12 项", "room for all eight; the twelve before them counted: %d %s" % [trail.shown, trail.more.text])
	_check(trail.lines()[0] == "第 0 件事" and trail.lines()[-1] == "第 7 件事", "oldest first")
	trail.size = Vector2(520, DeedTrail.HEIGHT)
	await tree.process_frame
	_check(trail.shown >= 1 and trail.shown < 8 and trail.more.text == "……还有 %d 项" % (20 - trail.shown), "a narrow road shows fewer and counts the rest: %d %s" % [trail.shown, trail.more.text])
	_check(trail.lines().size() == trail.shown and trail.lines()[-1] == "第 7 件事", "the newest stay")
	_check(not trail.cells[0].visible and trail.cells[7].visible, "a mark off the road has no cell to stop on")
	for index: int in range(8 - trail.shown, 8):
		_check(trail.mark_at(index).x > 0.0 and trail.mark_at(index).x < trail.size.x, "mark %d stands on the road" % index)
	_check(_apart(trail), "no line of words over another")
	# Long words (another language's): each row still keeps its lines apart and on the road.
	var long: Array[Dictionary] = []
	for index: int in 8:
		long.append({"kind": "chain", "text": "Saw the matter of the eighth bell through, part %d" % index})
	trail.show_deeds(long, 8)
	trail.size = Vector2(880, DeedTrail.HEIGHT)
	await tree.process_frame
	_check(trail.shown >= 2 and _apart(trail), "long words: still apart, still on the road (%d shown): %s" % [trail.shown, trail.cells.map(func(cell: StatCell) -> Rect2: return Rect2(cell.position, cell.size))])
	# Fewer marks with their whole lines, not more of them cut short (DECISIONS「小屏各页」).
	_check(trail.shown < 8, "long words: the road shows fewer marks (%d)" % trail.shown)
	for index: int in range(8 - trail.shown, 8):
		_check(StatCell.text_width(trail.cells[index]) + 6.0 <= trail.cells[index].size.x + 0.5, "long words: mark %d's line stands whole (%d in %d)" % [index, int(StatCell.text_width(trail.cells[index])), int(trail.cells[index].size.x)])
	# The oldest of those shown has the longest words: it goes, the others keep theirs whole.
	var mixed: Array[Dictionary] = []
	for index: int in 4:
		mixed.append({"kind": "quest", "text": "Saw the long matter of the eighth bell through to its very end" if index == 1 else "Done %d" % index})
	trail.show_deeds(mixed, 4)
	trail.size = Vector2(560, DeedTrail.HEIGHT)
	await tree.process_frame
	_check(trail.shown == 2 and trail.lines()[0] == "Done 2", "one long line among short ones: the road starts after it (%d shown: %s)" % [trail.shown, trail.lines()])
	# One long line in a row of four short ones keeps its width (it was cut to a quarter of the
	# row: 「了结「雪亭镇的头几天」」 at 1920×1080).
	var row_of_four: Array[Dictionary] = []
	for text: String in ["办成「番坊」", "内力练到 10", "内力练到 25", "内力练到 50", "了结「雪亭镇的头几天」", "了结「树上的刀痕」", "了结「军营」"]:
		row_of_four.append({"kind": "quest", "text": text})
	trail.show_deeds(row_of_four, 32)
	trail.size = Vector2(880, DeedTrail.HEIGHT)
	await tree.process_frame
	_check(trail.shown == 7 and _apart(trail), "a long line among short ones: all seven on the road, apart (%d)" % trail.shown)
	for index: int in range(7 - trail.shown, 7):
		_check(StatCell.text_width(trail.cells[index]) + 6.0 <= trail.cells[index].size.x + 0.5, "a long line among short ones: mark %d's line stands whole (%d in %d)" % [index, int(StatCell.text_width(trail.cells[index])), int(trail.cells[index].size.x)])
	trail.show_deeds([] as Array[Dictionary], 0)
	_check(trail.shown == 0 and not trail.more.visible and trail.lines().is_empty(), "nothing yet: a bare road")
	trail.queue_free()
	await tree.process_frame


## Whether the road's shown lines of words stand clear of each other and inside the road.
func _apart(trail: DeedTrail) -> bool:
	var shown: Array[Rect2] = []
	for cell: StatCell in trail.cells:
		if not cell.visible:
			continue
		var rect := Rect2(cell.position, cell.size)
		if rect.position.x < -0.5 or rect.end.x > trail.size.x + 0.5:
			return false
		for other: Rect2 in shown:
			if rect.intersects(other):
				return false
		shown.append(rect)
	return true


func _test_layout(tree: SceneTree, session: WorldSessionController) -> void:
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var sheet := CharacterSheet.new()
	tree.root.add_child(sheet)
	sheet.refresh(player, session)
	sheet.size = OWNER_PAGE
	await tree.process_frame
	await tree.process_frame
	var body := sheet.find_child("Body", true, false) as PanelContainer
	var progress := sheet.find_child("Progress", true, false) as PanelContainer
	var nature := sheet.find_child("Nature", true, false) as PanelContainer
	var gear := sheet.find_child("Gear", true, false) as PanelContainer
	var deeds := sheet.find_child("Milestones", true, false) as PanelContainer
	_check(sheet.get_minimum_size().y <= OWNER_PAGE.y, "a 2560×1440 screen holds the whole page: %s" % sheet.get_minimum_size())
	_check(is_equal_approx(body.position.y, progress.position.y) and is_equal_approx(nature.position.y, gear.position.y) and nature.position.y > body.position.y, "two rows of two wells")
	_check(is_equal_approx(body.size.y, progress.size.y) and is_equal_approx(nature.size.y, gear.size.y) and absf(body.size.x - progress.size.x) <= 1.0 and absf(body.size.y - nature.size.y) <= 1.0, "the four wells are one size: %s %s %s %s" % [body.size, progress.size, nature.size, gear.size])
	var headings: Array[float] = []
	for well: PanelContainer in [body, progress, nature, gear]:
		var heading := well.find_child("Heading", true, false) as Label
		headings.append(heading.global_position.y - well.global_position.y)
		_check(heading.theme_type_variation == &"HeadingLabel" and well.theme_type_variation == &"WellPanel", "%s: a recess under its heading" % well.name)
	_check(headings.all(func(y: float) -> bool: return is_equal_approx(y, headings[0])), "every heading on its well's first line: %s" % [headings])
	_check(is_equal_approx(deeds.position.x, body.position.x) and is_equal_approx(deeds.position.x + deeds.size.x, gear.position.x + gear.size.x) and deeds.position.y > nature.position.y, "the road under the wells, as wide as both")
	_check(is_zero_approx(sheet.portrait.position.x) and sheet.portrait.position.x + sheet.portrait.size.x < body.position.x and is_equal_approx(sheet.portrait.position.y + sheet.portrait.size.y, sheet.size.y), "the scroll down the whole left")
	var paper: Rect2 = sheet.portrait.paper()
	paper.position += sheet.portrait.position
	_check(paper.grow(1.0).encloses(Rect2(sheet.seal.position, sheet.seal.size)) and sheet.seal.position.x < paper.get_center().x and sheet.seal.position.y > paper.get_center().y, "the seal on the paper's lower left: %s in %s" % [Rect2(sheet.seal.position, sheet.seal.size), paper])
	_check(is_equal_approx(sheet.seal.side, CharacterSheet.SEAL_SIDE), "at its full size on this scroll")
	# What ails one stands at the foot of 精气神, not in the name band: the band stays one line of
	# who one is over one of gender and age, so the picture keeps its height.
	_check(body.is_ancestor_of(sheet.condition) and sheet.condition.global_position.y > sheet.resource_bars[&"spirit"].global_position.y, "what ails one at the foot of 精气神")
	_check(sheet.about.autowrap_mode == TextServer.AUTOWRAP_OFF and sheet.about.get_parent() == sheet.identity.get_parent().get_parent(), "gender and age on their own line under the name")
	_check(sheet.portrait.position.y <= sheet.identity.get_parent().get_parent().size.y + CharacterSheet.GAP + 1.0, "the scroll starts right under the name band")
	TestFeel.use()
	for id: StringName in GiftStar.ORDER:
		var cell := sheet.star.cells[id] as PairCell
		_check(cell.size.x + 0.5 >= StatCell.text_width(cell), "%s: its name and number whole" % id)
		ActionFeedback.within(cell, 1, cell.gap)
		var mark := ActionFeedback.of(cell)
		_check(mark != null and cell.gap().size.x >= mark._width, "%s: room to show +1 on a full page (%s)" % [id, cell.gap()])
	TestFeel.restore()
	# The name: its size is the page's to set (the menu's layout takes a size override it did not
	# see at first off again); a long one is written smaller, the title under it; one no size
	# holds is cut short and whole in its hint.
	var plate := sheet.identity.get_parent().get_parent() as Control
	var largest: int = CharacterSheet.NAME_PIXEL_SIZES[0]
	_check(sheet.identity.get_theme_font(&"font") == GameTheme.pixel_font(), "the name is set in the pixel face even when headings use a brush")
	_check(sheet.identity.get_theme_font_size(&"font_size") == largest and not sheet._who.vertical, "a short name at its largest, the title beside it")
	_check(not sheet.identity.text.is_empty() and sheet.identity.size.x + 0.5 >= StatCell.text_width(sheet.identity) and sheet.rank.position.x >= sheet.identity.size.x, "the name whole, the title after it: %s wide for %s" % [sheet.identity.size.x, StatCell.text_width(sheet.identity)])
	sheet.identity.remove_theme_font_size_override(&"font_size")
	sheet.queue_sort()
	await tree.process_frame
	await tree.process_frame
	_check(sheet.identity.get_theme_font_size(&"font_size") == largest, "taken off: put back where the page is laid out")
	var short: String = sheet.identity.text
	sheet.identity.text = "慕容复姓的长名字" # TEST-ONLY: eight characters.
	sheet.queue_sort()
	await tree.process_frame
	await tree.process_frame
	_check(sheet.identity.get_theme_font_size(&"font_size") < largest and sheet.identity.size.x <= plate.size.x + 0.5 and not sheet.identity.clip_text, "a long name: smaller, whole, inside the band: %d px, %s of %s" % [sheet.identity.get_theme_font_size(&"font_size"), sheet.identity.size.x, plate.size.x])
	_check(sheet._who.vertical and sheet.rank.position.y >= sheet.identity.position.y + sheet.identity.size.y - 0.5, "its title under it")
	_check(plate.get_rect().end.x < body.position.x and is_equal_approx(sheet.portrait.position.y, plate.size.y + CharacterSheet.NAME_INSET.y * 2), "the name sits within the jade plate above the scroll")
	sheet.identity.text = "Bartholomew Featherstonehaugh III of Snow Pavilion" # TEST-ONLY: longer than a name may be.
	sheet.queue_sort()
	await tree.process_frame
	await tree.process_frame
	_check(sheet.identity.clip_text and sheet.identity.tooltip_text == sheet.identity.text and sheet.identity.size.x <= plate.size.x + 0.5, "no size holds it: cut short in the band, whole in its hint")
	sheet.identity.text = short
	sheet.queue_sort()
	await tree.process_frame
	await tree.process_frame
	_check(sheet.identity.get_theme_font_size(&"font_size") == largest and not sheet._who.vertical and not sheet.identity.clip_text, "the short name again as it was")
	# The suites run with the menu's fade off: the page is there at once.
	_check(is_equal_approx(sheet.portrait.unrolled, 1.0) and is_equal_approx(sheet.seal.struck, 1.0) and is_equal_approx(sheet.star.grown, 1.0) and is_equal_approx(sheet.trail.struck, 1.0), "no fade: nothing waits to come in")
	_check(is_equal_approx(body.modulate.a, 1.0) and is_equal_approx(deeds.modulate.a, 1.0), "the wells are there")
	sheet.size = NARROW_PAGE
	await tree.process_frame
	await tree.process_frame
	_check(sheet.get_minimum_size().y > NARROW_PAGE.y, "a narrow page scrolls")
	_check(body.position.x > sheet.portrait.position.x + sheet.portrait.size.x - 1.0 and progress.position.y > body.position.y and is_equal_approx(progress.position.x, body.position.x), "narrow: 精气神 over 修为 beside the scroll")
	_check(is_zero_approx(nature.position.x) and is_equal_approx(nature.position.y, gear.position.y) and nature.position.y > progress.position.y, "then 天赋 beside 装备")
	_check(is_zero_approx(deeds.position.x) and is_equal_approx(deeds.size.x, NARROW_PAGE.x) and deeds.position.y > nature.position.y, "then the road across")
	_check(sheet.seal.side < CharacterSheet.SEAL_SIDE, "a smaller seal on the smaller scroll")
	var legend: StatCell = sheet.cells[&"tracks"]
	var original: String = legend.text
	legend.text = "Current measure / Effective measure after wounds / Maximum measure"
	# The menu reapplies its policy for single-line labels on every open.
	var layout := ResponsivePanelLayout.new()
	layout.content = sheet
	layout.restyle_dynamic_content()
	await tree.process_frame
	await tree.process_frame
	_check(legend.get_line_count() > 1 and legend.get_visible_line_count() == legend.get_line_count(), "a translated legend wraps in full above the bars")
	_check(legend.get_global_rect().end.y <= sheet.cells[&"essence"].global_position.y, "the first bar follows the whole legend")
	_check(body.get_rect().end.x <= NARROW_PAGE.x and sheet.resource_values[&"essence"].get_global_rect().end.x <= body.get_global_rect().end.x, "a long legend leaves the numbers inside the page")
	legend.text = original
	sheet.size = OWNER_PAGE
	await tree.process_frame
	await tree.process_frame
	_check(legend.get_line_count() == 1 and sheet.get_minimum_size().y <= OWNER_PAGE.y, "the short legend returns to one line on the wider page")
	# TEST-ONLY: the Russian title and bonus in a 358 px column beside the scroll.
	sheet.theme = GameTheme.shared()
	sheet.size = Vector2(980, OWNER_PAGE.y)
	(progress.get_node("Rows/Head/Heading") as Label).text = "Мастерство"
	sheet.catch_up.visible = true
	sheet.catch_up.show_stat("Помощь отстающим +24%", "")
	layout.restyle_dynamic_content()
	layout.free()
	await tree.process_frame
	await tree.process_frame
	_check(sheet.catch_up.get_line_count() > 1 and sheet.catch_up.get_line_count() == sheet.catch_up.get_visible_line_count(), "the Russian catch-up bonus wraps in full at 980 px")
	_check(progress.get_rect().end.x <= 980 and sheet.catch_up.get_global_rect().end.y <= sheet.cells[&"combat_experience"].global_position.y, "the wrapped bonus keeps the column on the page and above combat experience")
	sheet.queue_free()
	await tree.process_frame


func _test_page(session: WorldSessionController) -> void:
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var state: CharacterState = player.state
	var sheet := CharacterSheet.new()
	sheet.refresh(player, session)
	var text: String = sheet.text()
	_check(text.contains("%s %d / %d / %d" % [StatCell.stat_name(&"vitality"), state.vitality.current, state.vitality.effective, state.vitality.maximum]), "a bar's name with its three numbers on one line: " + text)
	_check(text.contains(sheet.seal.written + player.shown_title()) and text.contains(player.facts.display_name), "who one is: the name, rankd.c's word before the title")
	_check(sheet.about.text == "%s · %d岁" % [state.gender, player.facts.age] and sheet.condition.text == "无恙", "gender and age; nothing ails one: %s | %s" % [sheet.about.text, sheet.condition.text])
	_check(sheet.cells[&"combat_experience"] is PairCell and sheet.cells[&"burden"] is PairCell and sheet.potential_cap.pair_name == "可用潜能", "修为 and 负重 are pairs")
	_check(sheet.burden_bar.maximum == player.maximum_encumbrance and sheet.cells[&"burden"].text.ends_with("/ %d" % player.maximum_encumbrance), "what one carries against what one can: " + sheet.cells[&"burden"].text)
	var worn: int = 0
	for weapon: EquippedWeaponRef in [state.equipment.primary_weapon(), state.equipment.secondary_weapon()]:
		worn += 1 if weapon != null else 0
	worn += player.armor.occupied_slots().size()
	_check(sheet.gear_names.size() == worn, "everything worn has its line: %d of %d" % [sheet.gear_names.size(), worn])
	# The star: what one is born with is the bare seal, a ray for what has grown past it.
	var star: GiftStar = sheet.star
	_check(star.base == NewPlayerInitializationPolicy.BIRTH_GIFT and is_zero_approx(star.ray_length(star.base)), "born with: no ray")
	_check(star.ray_length(star.base + 10) > 0.0 and star.ray_length(star.base + 500) <= GiftStar.LONGEST * star.grow() and star.ray_length(star.base - 500) < 0.0, "grown: a ray, no longer than the longest; under it: a notch")
	star.size = Vector2(404, 160)
	_check(is_equal_approx(star.cell_rect(0).position.x, star.cell_rect(3).position.x) and star.cell_rect(3).position.y > star.cell_rect(0).position.y and star.cell_rect(4).position.x > star.cell_rect(0).end.x and is_equal_approx(star.cell_rect(4).position.y, star.cell_rect(0).position.y), "two columns of four, row beside row")
	_check(GiftStar.ORDER == ([&"strength", &"courage", &"intelligence", &"spirituality", &"composure", &"personality", &"constitution", &"karma"] as Array[StringName]), "score.c's order")
	star._light(&"composure")
	_check((star.cells[&"composure"] as PairCell).lit and not (star.cells[&"karma"] as PairCell).lit, "the one being read lights with its ray")
	# TEST-ONLY: things seen through and not, in the order they came.
	var kept: Dictionary = state.milestones.duplicate()
	state.milestones.clear()
	for key: String in ["region/snow", "chain/a", "force/10", "quest/b", "book/c", "defeat/d", "spar/e", "place/f"]:
		state.milestones[key] = state.milestones.size() + 1
	_check(sheet._seen_through(state) == PackedStringArray(["chain", "quest", "book", "defeat"]), "what one has seen through, oldest first: %s" % [sheet._seen_through(state)])
	for index: int in 12:
		state.milestones["quest/more%d" % index] = state.milestones.size() + 1
	state.milestones["book/last"] = state.milestones.size() + 1
	sheet.refresh(player, session)
	_check(sheet.portrait.seals.size() == PortraitScroll.SEALS_MOST and sheet.portrait.seals[-1] == "book", "the scroll keeps the newest seals: %s" % [sheet.portrait.seals])
	_check(sheet.trail.total == state.milestones.size() and sheet.trail.deeds.size() == CharacterSheet.MILESTONES_SHOWN, "the road is given the newest eight and how many there are")
	state.milestones.clear()
	state.milestones.merge(kept)
	# Never in the tree: freed here, or its controls and fonts leak at exit.
	sheet.free()


func _test_changes(session: WorldSessionController) -> void:
	var ui := session.shared_ui()
	var sheet := ui.character_sheet
	var state := session.player_runtime().state
	var xp := sheet.cells[&"combat_experience"]
	TestFeel.use()
	sheet.remember(session.player_runtime(), session)
	ui.menu.open(GameMenu.Tab.CHARACTER)
	sheet._process(1.0)
	_check(ActionFeedback.of(xp) == null and ActionFeedback.of(sheet.potential_cap) == null, "no old rewards on entry")
	ui.menu.show_tab(GameMenu.Tab.MARTIAL_ARTS)
	state.progression.combat_experience += 18
	state.progression.potential_spent += 6
	state.attributes.strength += 1
	ui.panels.refresh_character()
	_check(ActionFeedback.of(xp) == null, "a hidden refresh consumes nothing")
	ui.menu.show_tab(GameMenu.Tab.CHARACTER)
	sheet._process(PadSupport.REPEAT_SECONDS)
	_check(ActionFeedback.of(xp) == null, "no flash in passing")
	ui.menu.show_tab(GameMenu.Tab.INVENTORY)
	ui.menu.show_tab(GameMenu.Tab.CHARACTER)
	sheet._process(MenuMotion.SETTLE_SECONDS + 0.01)
	var gain := ActionFeedback.of(xp)
	var spent := ActionFeedback.of(sheet.potential_cap)
	var gift := ActionFeedback.of(sheet.cells[&"strength"])
	_check(gain != null and gain.amount == 18 and gift != null and gift.amount == 1, "only the changed experience and gift light up")
	_check(spent != null and spent.amount == -6 and ActionFeedback.of(sheet.cells[&"potential"]) == null, "spent potential belongs to the available line")
	if gain != null:
		gain._process(0.12)
		ui.panels.refresh_character()
		_check(gain._age == 0.12 and gain.amount == 18, "refresh does not restart the stroke")
		state.progression.combat_experience += 7
		ui.panels.refresh_character()
		_check(ActionFeedback.of(xp) == gain and gain.amount == 25, "quick gains share one number")
		state.progression.combat_experience -= 2
		ui.panels.refresh_character()
		_check(gain.amount == -2, "a reversal replaces the previous gain")
		gain._process(ActionFeedback.LIFE)
		_check(ActionFeedback.of(xp) == null, "settled marks stop processing")
	ui.menu.close()
	_check(ActionFeedback.of(sheet.potential_cap) == null, "closing clears the tags")
	ui.menu.open(GameMenu.Tab.CHARACTER)
	sheet._process(1.0)
	_check(ActionFeedback.of(sheet.potential_cap) == null, "reopening never reports the same cost")
	ui.menu.close()
	var bar := ui.player_vitality.get_node("Stroke") as VitalBar
	bar.show_track(90, 100, 100)
	bar.show_track(60, 100, 100, true)
	_check(is_equal_approx(bar._from, 0.9) and bar.current == 60 and bar.is_processing(), "the HUD leaves ink where the loss was, with the new value already in place")
	bar._process(0.10)
	bar.show_track(70, 100, 100, true)
	_check(is_equal_approx(bar._from, 0.6), "recovery starts at the actual value, not the old damage")
	bar.show_track(70, 120, 120, true)
	_check(not bar.is_processing(), "a scale change does not look like damage")
	TestFeel.restore()
	state.progression.potential_spent += 1
	ui.menu.open(GameMenu.Tab.CHARACTER)
	bar.show_track(80, 120, 120, true)
	_check(not bar.is_processing() and ActionFeedback.of(sheet.potential_cap) == null, "still menus show the right values without marks")
	ui.menu.close()


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
