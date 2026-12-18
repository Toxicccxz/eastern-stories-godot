extends RefCounted

## 战斗观感 C (DECISIONS「战斗观感 C」): the fight's opening card. No one to face or no time =
## nothing shown; its phases (the bands shoot in, the names are written, the bands strike, hold,
## draw back; the seal struck in from large, flying to the title at the end); `struck`, `parting`
## and `finished` once each, in that order; clear() stops it without a word; battle_stage.json's
## `versus`. The opening's hold: the panel does not slide in until it is let go. Presentation
## only.

var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_data()
	_phases()
	await _card(tree)
	_hold(tree)
	return {"assertions": assertions, "failures": failures}


func _data() -> void:
	var versus: Dictionary = BattleArena.data().get("versus", {})
	check(float(versus.get("seconds", 0.0)) > 0.0 and float(versus.get("seconds", 0.0)) <= 2.5, "battle_stage.json: the card is up a short while: %s" % versus.get("seconds"))
	check(float(versus.get("short", 1.0)) < 1.0, "shorter in a short opening")
	check(float(versus.get("middle", 0.0)) + float(versus.get("height", 0.0)) * 0.5 < 0.5, "the bands stand in the upper half, over the fighters")


func _phases() -> void:
	check(BattleVersusCard.slide(0.0) == 0.0 and is_equal_approx(BattleVersusCard.slide(BattleVersusCard.IN), 1.0) and is_equal_approx(BattleVersusCard.slide(BattleVersusCard.OUT), 1.0) and is_equal_approx(BattleVersusCard.slide(1.0), 0.0), "the bands: out, in by IN, still in at OUT, out again at the end")
	check(BattleVersusCard.written(BattleVersusCard.IN) == 0.0 and BattleVersusCard.written(BattleVersusCard.WRITE) == 1.0, "the names are written once the bands are in, whole before the strike")
	check(BattleVersusCard.apart(0.2) == 1.0 and is_equal_approx(BattleVersusCard.apart(BattleVersusCard.STRIKE), 0.0) and BattleVersusCard.apart(BattleVersusCard.SETTLE) > 0.0 and BattleVersusCard.apart(BattleVersusCard.SETTLE) < 0.2, "the ends wait apart, meet at the strike, settle a little back")
	check(BattleVersusCard.strike(0.2) == 0.0 and BattleVersusCard.strike(BattleVersusCard.STRIKE) == 1.0 and BattleVersusCard.strike(BattleVersusCard.SETTLE) == 0.0, "the strike: from the meeting to the settling")
	check(BattleVersusCard.seal_scale(BattleVersusCard.STRIKE) == BattleVersusCard.SEAL_FROM and BattleVersusCard.seal_scale(BattleVersusCard.SETTLE) == 1.0, "the seal struck in from large")
	check(BattleVersusCard.seal_flight(BattleVersusCard.OUT) == 0.0 and BattleVersusCard.seal_flight(1.0) == 1.0 and BattleVersusCard.seal_flight(0.5) == 0.0, "the seal flies to the title only as the bands draw back")
	var font: Font = GameTheme.pixel_font()
	check(BattleVersusCard._name_size(font, "封螺", 84) == 36 and BattleVersusCard._name_size(font, "封螺 ×3", 84) == 18, "the opening uses the smaller pixel size to keep a longer caption whole")
	var long: String = "稳赢：他远不是你的对手。你有兵刃在手，他赤手空拳。"
	var first: float = font.get_string_size("稳赢：他远不是你的对手。", HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	check(BattleVersusCard.whole_sentences(font, long, 18, 4000.0) == long and BattleVersusCard.whole_sentences(font, long, 18, first + 30.0) == "稳赢：他远不是你的对手。", "a forecast too long for the band is cut at a sentence's end, never in the middle")
	check(BattleVersusCard.STRIKE < BattleVersusCard.SETTLE and BattleVersusCard.SETTLE < BattleVersusCard.OUT and BattleVersusCard.WRITE <= BattleVersusCard.STRIKE, "in order")


func _card(tree: SceneTree) -> void:
	var card := BattleVersusCard.new()
	tree.root.add_child(card)
	var said: Array[String] = []
	card.struck.connect(func() -> void: said.append("struck"))
	card.parting.connect(func() -> void: said.append("parting"))
	card.finished.connect(func() -> void: said.append("finished"))
	var mine: Dictionary = {"name": "你", "colour": Color.GREEN}
	var foe: Dictionary = {"name": "野狗", "line": "占优：你比它强一些。", "colour": Color.RED}
	var none: Array[Dictionary] = []
	var one: Array[Dictionary] = [foe]
	check(not card.present(mine, none, "死斗", Color.RED, 2.0, Vector2(100, 20)) and not card.showing(), "no one to face: no card")
	check(not card.present(mine, one, "死斗", Color.RED, 0.0, Vector2(100, 20)) and not card.showing(), "no time: no card")
	check(card.present(mine, one, "死斗", Color.RED, 2.0, Vector2(100, 20)) and card.showing() and card.is_processing(), "a card is up")
	card.advance(0.5)
	check(said.is_empty() and card.showing(), "the bands are in, the names written: nothing said yet")
	card.advance(0.2)
	check(said == (["struck"] as Array[String]), "the bands strike: %s" % [said])
	card.advance(0.8)
	check(said == (["struck"] as Array[String]), "they hold")
	card.advance(0.2)
	check(said == (["struck", "parting"] as Array[String]) and card.showing(), "they draw back: %s" % [said])
	card.advance(0.5)
	check(said == (["struck", "parting", "finished"] as Array[String]) and not card.showing() and not card.is_processing(), "done: each word once, nothing ticking: %s" % [said])
	said.clear()
	card.present(mine, one, "切磋", Color.GREEN, 2.0, Vector2(100, 20))
	card.clear()
	card.advance(1.0)
	check(not card.showing() and said.is_empty(), "cleared: gone, no word")
	card.queue_free()
	await tree.process_frame


## The opening waits for the card: held, the panel does not slide in though the ring is drawn
## and the fighters stand; let go, it does; a skip lets it go too.
func _hold(tree: SceneTree) -> void:
	var opening := BattleStageOpening.new()
	tree.root.add_child(opening)
	var slid: Array[float] = []
	opening.sliding.connect(func(seconds: float) -> void: slid.append(seconds))
	opening.hold()
	check(not opening.held(), "nothing running: nothing to hold")
	opening._running = true
	opening.hold()
	opening._on_laid()
	opening._on_stepped()
	check(opening.held() and slid.is_empty() and opening.running(), "held: the ring drawn, the fighters in place, the panel still waits")
	opening.release()
	check(not opening.held() and slid.size() == 1, "let go: the panel slides in")
	opening._running = true
	opening._slid = false
	opening.hold()
	opening.skip()
	check(not opening.held() and not opening.running(), "a skip lets it go and ends the opening")
	opening.queue_free()


func check(condition: bool, label: String) -> void:
	assertions += 1
	if not condition:
		failures.append(label)
