extends "res://tests/runtime/training_settle_test.gd"

## 请教一页 二 (DECISIONS「请教一页」「只学整级」「请教的价钱是准的」): the number on a plate of the 请教
## page is the potential its press spends, and the level it names the level reached. Beside 柳淳风
## a table of students — a basic skill at levels 0 to 59, 悟性 10 and 40, 实战经验 0 to 100000, a
## lesson's gain their own or shared among more skills than their 灵性 (improve_skill()) — each
## read off the tile pointed at: a point short, the plate is dark and says by how much; with
## exactly its price in hand 「学一级」 is pressed, then 「学到 N 级」 with a purse that ends on the
## way (a level of more than PRESS_MOST lessons is read and not pressed: the long runs are
## lessons_as_told_test's and training_plan_test's). A level begun before costs what is left of
## it. Where 实战经验 does not let the level be taught there is no plate and the tile says so.
## TEST-ONLY fixtures, marked where used: levels, learning progress, 悟性, 灵性, 实战经验 and
## potential set directly; the family's question (入门的一问) marked as asked.

const SKILL: StringName = &"sword"
## Other skills a student has begun: more than their 灵性, so each lesson's gain is shared.
const CROWD: int = 12
## The purse 「学到 N 级」 is pressed with: it ends on the way up. And the most lessons a level
## may take to be pressed here.
const PURSE: int = 90
const PRESS_MOST: int = 60

var _page: TeacherPanel
var _pressed: int = 0
var _read_only: int = 0
var _refused: int = 0
var _shared: int = 0
var _far: int = 0
## Of those, the runs that stopped at the skill's bound (the others: the purse paid no level more).
var _bound: int = 0


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	TestSettle.use()
	await _enter_school(tree)
	# TEST-ONLY: the family's question is taken as asked (入门的一问 has its own suite).
	_state.marks[GameContent.catalog().family(&"family.fonxan").question.asked_mark] = 1
	_school.interact()
	await tree.process_frame
	_page = _school.ui
	if _check(_page != null and _page.panel.visible, "柳淳风's 请教 page is up"):
		await _test_table(tree)
		await _test_begun_before(tree)
	await _leave(tree)
	TestSettle.restore()
	TestDay.restore()
	return {"assertions": _count, "failures": _failures}


## Every student of the table: what the tile says is what the presses come to.
func _test_table(tree: SceneTree) -> void:
	for level: int in [0, 1, 2, 6, 15, 30, 45, 59]:
		for wits: int in [10, 40]:
			for experience: int in [0, 250, 4000, 30000, 100000]:
				for crowded: bool in [false, true]:
					await _test_student(tree, level, wits, experience, crowded)
	# The table met every kind of student it is there for.
	_check(_pressed >= 60 and _shared >= 12 and _far >= 40 and _read_only >= 20 and _refused >= 40,
		"the table: %d students pressed 「学一级」 (%d of them sharing a lesson's gain), %d of them 「学到 N 级」 too; %d read only, %d had no lesson to take" % [_pressed, _shared, _far, _read_only, _refused])
	_check(_bound >= 5 and _far - _bound >= 5, "「学到 N 级」 stopped both ways: %d at the skill's bound, %d where the purse paid no level more" % [_bound, _far - _bound])


func _test_student(tree: SceneTree, level: int, wits: int, experience: int, crowded: bool) -> void:
	var who: String = "level %d, 悟性 %d, 实战经验 %d%s" % [level, wits, experience, ", sharing" if crowded else ""]
	# (A level's price is told whatever the purse holds.)
	_dress(level, wits, experience, crowded, 1)
	var tile: TeachBoard.Tile = _read()
	if tile == null or not tile.lesson:
		# 实战经验 does not reach the next level: no plate, and the tile says why.
		_refused += 1
		var silent: bool = tile != null and tile.mark == TeachBoard.Mark.TOP and not _page.tile_plates.visible
		_check(silent and _page.why_text.visible and _page.why_text.text.contains(str(experience)), "%s: no lesson, no plate, and why (%s)" % [who, "" if tile == null else tile.why])
		return
	var price: int = tile.price
	_check(price > 0 and _page.one_plate.visible and _page.one_plate.word == "学到 %d 级" % (level + 1) and _page.one_plate.price == price and _page.one_plate.cost_text == "花 %d 潜能" % price, "%s: next level and total price %d" % [who, price])
	if price > 1:
		# A point short: dark, and by how much.
		_dress(level, wits, experience, crowded, price - 1)
		tile = _read()
		var dark: bool = tile.mark == TeachBoard.Mark.SHORT and not tile.paid and tile.short == 1 and _page.one_plate.visible and _page.one_plate.disabled and _page.one_plate.price == price
		_check(dark and not TestTeachPage.learn_level(_page, SKILL) and _state.progression.potential_spent == 0, "%s: a point short of %d the plate is dark" % [who, price])
		_check(_page.aside_text.visible and _page.aside_text.text == "潜能差 1", "%s: and the page says what is missing (%s)" % [who, _page.aside_text.text])
	if price > PRESS_MOST:
		_read_only += 1
		return
	# Exactly its price in hand: the level, for that price, and nothing left.
	_dress(level, wits, experience, crowded, price)
	tile = _read()
	_check(tile.mark == TeachBoard.Mark.RISES and tile.price == price, "%s: with %d in hand the plate is lit" % [who, price])
	if not _check(TestTeachPage.learn_level(_page, SKILL) and await TestTeachPage.wait(tree, _page), "%s: 「学一级」 pressed" % who):
		return
	_check(_state.progression.potential_spent == price and _state.skills.raw_level(SKILL) == level + 1 and _state.skills.learned_progress(SKILL) == 0,
		"%s: 「学一级 ◇%d」 spent %d and reached %d (progress %d)" % [who, price, _state.progression.potential_spent, _state.skills.raw_level(SKILL), _state.skills.learned_progress(SKILL)])
	# 「学到 N 级」 with a purse that ends on the way: the level it names for the number it shows.
	_dress(level, wits, experience, crowded, PURSE)
	tile = _read()
	var far: LearnEstimate = _page.board.to_top(tile)
	_pressed += 1
	_shared += 1 if crowded else 0
	if not TestTeachPage.shows(_page, _page.top_plate):
		# Nothing past the one level (the purse or the level's bound): the one plate is the page's all.
		_check(far == null or far.level <= level + 1 or tile.top <= level + 1, "%s: no second plate where one level is all (%s to %d, top %d)" % [who, "-" if far == null else str(far.lessons), level if far == null else far.level, tile.top])
		return
	var told: int = _page.top_plate.price
	var named: int = far.level
	var bound: int = tile.top
	_check(_page.top_plate.cost_text == "花 %d 潜能" % told, "%s: the full run's price in potential" % who)
	_check(told == far.lessons and told <= PURSE and named > level + 1 and named <= tile.top and _page.top_plate.word == "学到 %d 级" % named, "%s: 「%s ◇%d」 within the purse and the bound %d" % [who, _page.top_plate.word, told, tile.top])
	if not _check(TestTeachPage.to_top(_page, SKILL) and await TestTeachPage.wait(tree, _page), "%s: 「学到 N 级」 pressed" % who):
		return
	_check(_state.progression.potential_spent == told and _state.skills.raw_level(SKILL) == named and _state.skills.learned_progress(SKILL) == 0,
		"%s: 「学到 %d 级 ◇%d」 spent %d and reached %d (progress %d)" % [who, named, told, _state.progression.potential_spent, _state.skills.raw_level(SKILL), _state.skills.learned_progress(SKILL)])
	# What is left pays no further level, or there is none (the purse as it stands: the rooms'
	# reset may have given a point while the run rested, obj/user.c reset()).
	tile = _read()
	var left: int = _state.progression.potential - _state.progression.potential_spent
	_check(not tile.lesson or tile.paid == (tile.price <= left and left > 0), "%s: of the %d left the next level asks %d: %s" % [who, left, tile.price, TeachBoard.Mark.keys()[tile.mark]])
	# It stopped at the skill's bound, or where the purse it was pressed with pays no level more.
	_check(named == bound or (tile.lesson and tile.price > PURSE - told), "%s: stopped at the bound %d or for the purse (%d left of it, the next level asks %d)" % [who, bound, PURSE - told, tile.price])
	_bound += 1 if named == bound else 0
	_far += 1


## A level begun before: its progress counts, the plate asks only for what is left, and the level
## still comes with nothing over.
func _test_begun_before(tree: SceneTree) -> void:
	for case: Array in [[15, 25, 4000], [30, 10, 30000], [6, 40, 250]]:
		var level: int = case[0]
		_dress(level, case[1], case[2], false, 1)
		var whole: int = _read().price
		@warning_ignore("integer_division")
		var begun: int = (level + 1) * (level + 1) / 2
		_state.skills.set_learned_progress(SKILL, begun) # TEST-ONLY
		_page._dirty = true
		var tile: TeachBoard.Tile = _read()
		var left: int = tile.price
		_check(left > 0 and left < whole, "level %d half begun: the plate asks %d of the %d a whole level costs" % [level, left, whole])
		_state.progression.potential = left # TEST-ONLY
		_page._dirty = true
		tile = _read()
		if _check(tile.mark == TeachBoard.Mark.RISES and TestTeachPage.learn_level(_page, SKILL) and await TestTeachPage.wait(tree, _page), "level %d half begun: pressed with %d in hand" % [level, left]):
			_check(_state.progression.potential_spent == left and _state.skills.raw_level(SKILL) == level + 1, "level %d half begun: %d spent, level %d" % [level, _state.progression.potential_spent, _state.skills.raw_level(SKILL)])


## TEST-ONLY, all of it: the student as the case has them, rested and fed, with `potential` to
## spend and nothing spent.
func _dress(level: int, wits: int, experience: int, crowded: bool, potential: int) -> void:
	_ready_for(SKILL, level, potential)
	_state.attributes.intelligence = wits
	_state.progression.combat_experience = experience
	# Skills begun elsewhere (none of them 柳淳风's): with them the student learns CROWD more than
	# their 灵性, without them fewer.
	var others: int = 0
	for skill_id: StringName in GameContent.catalog().skill_ids():
		if _school.teachable_skills().has(skill_id) or _state.skills.raw_level(skill_id) > 0:
			continue
		if others >= CROWD + _state.attributes.spirituality:
			break
		others += 1
		if crowded:
			_state.skills.set_learned_progress(skill_id, 1)
		else:
			_state.skills.remove_skill(skill_id)
	var learning: int = _state.skills.learning_count()
	_check_once(learning > _state.attributes.spirituality if crowded else learning <= _state.attributes.spirituality, "the fixture: %d skills begun against 灵性 %d (sharing: %s)" % [learning, _state.attributes.spirituality, crowded])
	# The page reads again (it watches the purse, the levels and 实战经验; not 悟性, which nothing
	# changes while it is up).
	_page._dirty = true


## The tile as the page shows it, pointed at.
func _read() -> TeachBoard.Tile:
	_page._dirty = true
	return TestTeachPage.choose(_page, SKILL)
