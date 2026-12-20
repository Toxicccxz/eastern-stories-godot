extends RefCounted

## The journal gives directions before the invitation. It grants no quest
## mark. Ending lines use what actually happened, even after changing schools.
var _count: int = 0
var _failures: Array[String] = []
var _chains: Array[JournalChainDefinition] = []


func run_all() -> Dictionary[String, Variant]:
	for chain: JournalChainDefinition in GameContent.catalog().journal_chains():
		if chain.chain_id == &"school.word":
			_chains.append(chain)
	var protector := CharacterState.new()
	protector.marks = {"成年了": 1, "接下了瑷伦三鞭": 1, "宝衣一章": 1, "瑷伦守到决战": 1, "晚月庄护法": 1}
	protector.skills.set_raw_level(&"snowwhip", 20)
	_check(JournalLog.record_entries(protector, {}, {}, _chains).size() == 1 and protector.journal.has("school.word/whip"), "the Protector also gets directions")
	_check(_chains.size() == 1 and _chains[0].entries.size() == 12, "one lead per lesson")
	_lead(&"family.fonxan", &"fonxansword", 40, "rain", "小院开了门")
	_lead(&"family.zhenyuan", &"spring-blade", 40, "spring", "见过温芦雪")
	_lead(&"family.buxuan", &"mysterrier", 40, "ink", "找到草堂")
	_lead(&"family.huazi", &"spicyclaw", 40, "knot", "七娘看过你")
	_lead(&"family.shield_guild", &"shield-sword", 40, "shield", "莉维娅看过你")
	_lead(&"family.ghost_hat_ronin", &"ghost-hat-sword", 40, "stone", "静看过你")
	_lead(&"family.sanyen", &"cloudstaff", 40, "incense", "玄照让你问守灯")
	_lead(&"family.maoshan", &"necromancy", 30, "bell", "林忌指点收眼")
	_lead(&"family.latemoon", &"snowwhip", 40, "whip", "瑷伦约了第四鞭", ["接下了瑷伦三鞭", "宝衣一章", "瑷伦守到决战"])
	_lead(&"family.celestial", &"celestial", 40, "echo", "裴令仪约了听风", ["值守回了话"])
	_lead(&"family.juechen", &"magic-array", 45, "image", "谢照微约了试阵", ["走出了八卦阵"])
	_lead(&"family.ritola_temple", &"essencemagic", 45, "name", "龙若提了寂莲")
	_endings()
	return {"assertions": _count, "failures": _failures}


func _lead(family: StringName, skill: StringName, level: int, key: String, started: String, marks: Array[String] = []) -> void:
	var state := CharacterState.new()
	state.family = FamilyState.new(family, 1)
	for mark: String in marks:
		state.marks[mark] = 1
	state.skills.set_raw_level(&"buddhism", 60)
	state.skills.set_raw_level(skill, level)
	_check(JournalLog.record_entries(state, {}, {}, _chains).is_empty(), key + ": too young")
	state.marks["成年了"] = 1
	state.skills.set_raw_level(skill, level - 1)
	_check(JournalLog.record_entries(state, {}, {}, _chains).is_empty(), key + ": a level short")
	state.skills.set_raw_level(skill, level)
	var before: Dictionary = state.marks.duplicate()
	var fresh: Array[JournalLog.Fresh] = JournalLog.record_entries(state, {}, {}, _chains)
	_check(fresh.size() == 1 and state.journal.has("school.word/" + key) and state.marks == before, key + ": directions, no commitment")
	_check(JournalLog.record_entries(state, {}, {}, _chains).is_empty(), key + ": only once")
	state.journal.clear()
	state.marks[started] = 1
	_check(JournalLog.record_entries(state, {}, {}, _chains).is_empty(), key + ": no late lead")


func _endings() -> void:
	_pair(&"choyin", "湖心留下了", "湖心告辞了", "一截系船", "打得歪歪扭扭")
	_pair(&"fanfang", "崖上留下了", "崖上告辞了", "等风停", "生过火的石头")
	_pair(&"fanfang", "船屋留下了", "船屋告辞了", "她等月亮", "矮凳")
	_pair(&"temple", "在井边回了头", "在井边叫了师叔", "第三夜的铃", "理好衣领", ["林忌问过几夜"])
	_pair(&"latemoon", "学了牵丝", "学了收雪", "蓝绢绕到左边", "旧茶渍")
	_pair(&"seal", "学了牵丝", "学了收雪", "结在左边", "接过第四鞭的手", ["瑷伦留在了冰里"])
	_pair(&"waterfog", "与裴令仪有约", "", "那页倒印", "已有验功的人", ["学了束啸"])
	_pair(&"green", "与谢照微约了独坐", "", "一枚阵钱", "一同出了石室", ["学了留形"])
	_pair(&"fanfang", "唤过阿梨", "寂莲听见无言", "买下了一篮", "没催", ["学了寂识止念"])
	_check(_card(&"fanfang", ["学了寂识止念"]).contains("最后一声散尽"), "third answer at the bell")
	_check(not _card(&"latemoon", ["学了牵丝", "瑷伦留在了冰里"]).contains("蓝绢绕到左边"), "no mirror in the east room when she is in the ice")
	_check(not _card(&"temple", ["学了收眼诀"]).contains("第三夜的铃"), "learned the art but never turned back")


func _pair(card: StringName, a: String, b: String, left: String, right: String, common: Array[String] = []) -> void:
	var plain: String = _card(card, [])
	var first: String = _card(card, common + [a])
	var second: String = _card(card, common if b.is_empty() else common + [b])
	_check(not plain.contains(left) and not plain.contains(right), "no lesson: " + left)
	_check(first.contains(left) and not first.contains(right), "only " + left)
	_check(second.contains(right) and not second.contains(left), "only " + right)


func _card(card: StringName, marks: Array) -> String:
	var state := CharacterState.new()
	for mark: String in marks:
		state.marks[mark] = 1
	var test: Callable = func(entry: JournalEntryDefinition) -> bool: return JournalLog.holds(entry, state, {}, {})
	for shown: Array in GameContent.catalog().epilogue(&"ending").shown(test):
		if shown[0].card_id == card:
			return "\n".join(shown[1])
	return ""


func _check(ok: bool, message: String) -> void:
	_count += 1
	if not ok:
		_failures.append(message)
