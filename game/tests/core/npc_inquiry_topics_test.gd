extends RefCounted

## The 打听 list's judgements on loaded NPCs (DECISIONS「打听话题」): a kee answer is an answer only
## for one hurt as it asks, each kee case its own answer; a topic the NPC deleted is not listed.

var _count: int = 0
var _failures: Array[String] = []


func _check(value: bool, message: String) -> void:
	_count += 1
	if not value:
		_failures.append(message)


func run_all() -> Dictionary[String, Variant]:
	_test_kee_answers()
	_test_forgotten()
	return {"assertions": _count, "failures": _failures.duplicate()}


## herbalist.c heal_me(): 气色很好 at 100, 皮肉小伤 from 95; below that ask.c's own lines.
func _test_kee_answers() -> void:
	var herbalist: NpcDefinition = GameContent.catalog().npc(&"snow.npc.herbalist")
	_check(herbalist != null, "the herbalist")
	if herbalist == null:
		return
	var well := NpcInquiry.Asker.new(CharacterState.GENDER_MALE, 18, &"", 100)
	var scratched := NpcInquiry.Asker.new(CharacterState.GENDER_MALE, 18, &"", 96)
	var hurt := NpcInquiry.Asker.new(CharacterState.GENDER_MALE, 18, &"", 60)
	_check(NpcInquiry.answers_now(herbalist, "治伤", well) and NpcInquiry.answers_now(herbalist, "治伤", scratched), "治伤 answered at 100 and at 96")
	_check(not NpcInquiry.answers_now(herbalist, "治伤", hurt), "not at 60: ask.c's 没听说过 is all there is")
	var at_well: int = NpcInquiry.answer_id_of(herbalist, "治伤", well)
	var at_scratched: int = NpcInquiry.answer_id_of(herbalist, "治伤", scratched)
	_check(at_well != 0 and at_scratched != 0 and at_well != at_scratched, "each case its own answer (%d, %d): heard at 100, 皮肉小伤 is news" % [at_well, at_scratched])
	_check(NpcInquiry.answer_id_of(herbalist, "治伤", hurt) == 0, "none at 60")


## The officer forgets rumors once the chest is back (accept_object()'s forgets): 传闻 is gone.
func _test_forgotten() -> void:
	var officer: NpcDefinition = GameContent.catalog().npc(&"choyin.npc.sergeant")
	_check(officer != null and officer.talk().has_answer("rumors"), "the officer answers rumors")
	if officer == null:
		return
	var asker := NpcInquiry.Asker.new(CharacterState.GENDER_MALE, 18)
	_check(NpcInquiry.answers_now(officer, "传闻", asker) and NpcInquiry.answer_id_of(officer, "传闻", asker) == NpcInquiry.FIXED_ANSWER, "传闻 asks his rumors")
	var forgotten: Array[String] = ["rumors"]
	_check(not NpcInquiry.answers_now(officer, "传闻", asker, {}, forgotten), "forgotten: not listed")
	_check(NpcInquiry.answer_id_of(officer, "传闻", asker, {}, forgotten) == 0, "and no answer of his own to remember")
	_check(not NpcInquiry.moves_on(officer, "传闻", asker, {}, {}, Callable(), forgotten), "nor leads anywhere")
