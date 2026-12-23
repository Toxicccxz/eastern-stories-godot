extends RefCounted

## 战斗拍数 D (DECISIONS「战斗拍数 D」): the data of the guides and the town's hearsay — each
## guide an NPC that speaks and has the school, its master one who takes apprentices, its
## lines and verdicts there; each line of hearsay hung first on a speaking NPC's topic, the
## master's conditions filled in; the two schools' style_line; the 见识录's keys (hearsay heard,
## a guide's teaching, the lesson's verdict, the beat habits read of an NPC, the wound's
## school); a family record refused without its lesson's parts.

var _assertions: int = 0
var _failures: Array[String] = []


func run_all() -> Dictionary[String, Variant]:
	_test_data()
	_test_zhenyuan()
	_test_huazi()
	_test_shield_guild()
	_test_ghost_hat()
	_test_hearsay_on_talk()
	_test_insights()
	_test_records()
	return {"assertions": _assertions, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var family: FamilyDefinition = catalog.family(&"family.fonxan")
	_check(family != null and family.guides.size() == 2 and family.hearsay.size() == 14 and family.origin.begins_with("native"), "封山剑派: two guides, fourteen lines of hearsay (three of them 师娘彩蛋 C's), their origin named")
	var fists: FamilyDefinition.SchoolGuide = catalog.guide_for(&"liuh-ken")
	var sword: FamilyDefinition.SchoolGuide = catalog.guide_for(&"fonxansword")
	_check(fists != null and fists.npc_id == &"snow.npc.fist_trainer" and fists.master_id == &"common.npc.swordsman.master" and fists.teach.size() == 4 and fists.rounds.size() == 3 and fists.teach_topic == "打法", "柳家拳's guide is 李火狮, four lines, three rounds, the topic 打法")
	_check(sword != null and sword.npc_id == &"snow.npc.girl" and sword.rounds.size() == 3 and not sword.earned.is_empty() and not sword.not_earned.is_empty() and not sword.player_earned.is_empty(), "封山剑法's guide is 柳绘心, with her three verdicts")
	_check(catalog.guide_of_npc(&"snow.npc.girl") == sword and catalog.guide_of_npc(&"snow.npc.waiter") == null and catalog.guide_for(&"dodge") == null, "the guide by its NPC; nobody else guides")
	for skill_id: StringName in [&"liuh-ken", &"fonxansword"]:
		var lines: Array[FamilyDefinition.Hearsay] = catalog.hearsay_for(skill_id)
		# 师娘彩蛋 C (DECISIONS「师娘彩蛋 C」): 封山剑法's three after the doctor's, the earlier keys kept.
		_check(lines.size() == (8 if skill_id == &"fonxansword" else 5) and lines[4].npc_id == &"snow.npc.herbalist" and lines[4].asker_marks == ["wounded_by/" + String(skill_id)] and lines[4].key == "hearsay/%s/5" % skill_id, "%s: the doctor's fifth, asking for the wound's mark: %s" % [skill_id, lines.map(func(line: FamilyDefinition.Hearsay) -> String: return String(line.npc_id))])
		var skill: SkillDefinition = catalog.skill(skill_id)
		_check(skill.skeleton != null and not skill.skeleton.style_line.is_empty() and not skill.skeleton.style_line.contains("一手"), "%s has its way in one plain sentence, no system word: %s" % [skill_id, skill.skeleton.style_line])
	for line: FamilyDefinition.Hearsay in family.hearsay:
		_check(not line.say.contains("一手") and not line.say.contains("两手") and not line.say.contains("骨架"), "no system word in the hearsay: " + line.say)
	for guide: FamilyDefinition.SchoolGuide in family.guides:
		for said: String in guide.teach + guide.rounds + [guide.earned, guide.not_earned, guide.player_earned]:
			_check(not said.contains("骨架") and not said.contains("标签"), "no system word in the guide's lines: " + said)
	var master: NpcDefinition = catalog.npc(&"common.npc.swordsman.master")
	_check(CombatInsights.requires_text(master) == "胆识 20、定力 20" and CombatInsights.fill("他只看{requires}。", master) == "他只看胆识 20、定力 20。", "the master's conditions in a line of talk: " + CombatInsights.requires_text(master))


## 师娘彩蛋第二批 Z1 (DECISIONS「春风快意刀 · 连」): 振远's guide is 绮云 分局's 趟子手 (two
## beats, so his 连 can show), his master 陈剑秋 (胆识 25); four lines of hearsay in 绮云镇 on
## 春风快意刀, none in system words, then Z3's three (DECISIONS「温家坟与孤灯照人眠」) told only
## after the 温 grave; the groups the 春风快意刀 moves fall in.
func _test_zhenyuan() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var family: FamilyDefinition = catalog.family(&"family.zhenyuan")
	var guide: FamilyDefinition.SchoolGuide = catalog.guide_for(&"spring-blade")
	_check(family != null and family.guides.size() == 2 and family.guides[0] == guide and family.guides[1].when != null and family.hearsay.size() == 7 and family.origin.begins_with("native"), "振远镖局: the 趟子手 the town points to, 温芦雪 behind a condition (Z2), four lines of hearsay and Z3's three, the origin named")
	_check(guide != null and guide.npc_id == &"cloud.npc.bfighter" and guide.master_id == &"cloud.npc.b_header" and guide.teach.size() == 4 and guide.rounds.size() == 3 and not guide.player_earned.is_empty() and catalog.guide_of_npc(&"cloud.npc.bfighter") == guide, "春风快意刀's guide is the 趟子手, 陈剑秋 his master, four lines, three rounds")
	_check(catalog.npc(&"cloud.npc.bfighter").beats == 2, "the 趟子手 fights with two beats, so his 连 can show in the lesson")
	var master: NpcDefinition = catalog.npc(&"cloud.npc.b_header")
	_check(CombatInsights.requires_text(master) == "胆识 25", "陈剑秋's condition in a line of talk: " + CombatInsights.requires_text(master))
	var teach: Array[NpcInquiryRule] = catalog.npc(&"cloud.npc.bfighter").talk().inquiry_rules("打法")
	_check(teach.size() == 1 and teach[0].hearsay == "taught/spring-blade" and teach[0].lines[3].text.contains("胆识 25"), "the 趟子手 answers 打法, the condition filled in")
	var npcs: Array[StringName] = []
	for line: FamilyDefinition.Hearsay in family.hearsay.slice(0, 4):
		npcs.append(line.npc_id)
		_check(line.skill_id == &"spring-blade" and line.topic == "春风快意刀" and line.asker_marks.is_empty() and not line.say.contains("一手") and not line.say.contains("两手") and not line.say.contains("骨架"), "a line on 春风快意刀, to anyone, no system word: " + line.say)
		_check(NpcInquiry.topics(catalog.npc(line.npc_id)).has("春风快意刀"), "%s can be asked 春风快意刀" % line.npc_id)
	_check(npcs == ([&"cloud.npc.tea_waiter", &"cloud.npc.room_gua", &"cloud.npc.weaponor", &"cloud.npc.butcher"] as Array[StringName]), "绮云镇's 茶博士, 保镖, 兵器贩子, 郑屠夫: %s" % [npcs])
	var after: Array = family.hearsay.slice(4).map(func(line: FamilyDefinition.Hearsay) -> Array: return [line.npc_id, line.topic, line.asker_marks])
	_check(after == [[&"cloud.npc.tea_waiter", "温芦雪", ["温家坟去过了"]], [&"cloud.npc.bfighter", "师娘", ["温家坟去过了", "客栈告辞了"]], [&"cloud.npc.bfighter", "师娘", ["温家坟去过了", "客栈留下了"]]], "Z3: the 茶博士 on 温芦雪, the 趟子手 on 师娘 (each night), only after the grave: %s" % [after])
	for said: String in guide.teach + guide.rounds + [guide.earned, guide.not_earned, guide.player_earned]:
		_check(not said.contains("骨架") and not said.contains("标签") and not said.contains("一手") and not said.contains("两手"), "no system word in the guide's lines: " + said)
	var skill: SkillDefinition = catalog.skill(&"spring-blade")
	_check(skill.groups == (["护", "撩", "劈"] as Array[String]), "春风快意刀's groups: 护 / 撩 / 劈: %s" % [skill.groups])
	for move: CombatActionDefinition in skill.action_set().actions():
		_check(skill.groups.has(move.group), "%s falls in a group: %s" % [move.action_id, move.group])


## 师娘彩蛋 花紫会 H1 (DECISIONS「花紫会的打法：讨」): 花紫会's guide is 瓢儿张 by the well on
## 南门广场 (two beats, so his 讨 can show), his master 陆得财, whose only condition (poor) has
## no number to quote; three lines of hearsay in 乔阴 on 油流麻香手, none in system words, none
## naming 七娘 (her line is H2's, after one is grown); the groups the moves fall in. H2 (DECISIONS
## 「七娘与解缆」) adds 七娘's 讨三拍 as the second guide, gated by her own mark (qiniang_test).
func _test_huazi() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var family: FamilyDefinition = catalog.family(&"family.huazi")
	var guide: FamilyDefinition.SchoolGuide = catalog.guide_for(&"spicyclaw")
	_check(family != null and family.guides.size() == 2 and family.guides[0] == guide and family.guides[1].npc_id == &"native.npc.qiniang" and family.guides[1].when != null and family.guides[1].has_goal() and family.hearsay.size() == 3 and family.origin.begins_with("native"), "花紫会: 瓢儿张 the town points to, 七娘's 讨三拍 behind her mark, three lines of hearsay, the origin named")
	_check(guide != null and guide.npc_id == &"native.npc.piao_zhang" and guide.master_id == &"common.npc.beggar.master" and guide.teach.size() == 4 and guide.rounds.size() == 3 and not guide.player_earned.is_empty() and guide.when == null and catalog.guide_of_npc(&"native.npc.piao_zhang") == guide, "油流麻香手's guide is 瓢儿张, 陆得财 his master, four lines, three rounds")
	_check(guide.takes_blows and not catalog.guide_for(&"liuh-ken").takes_blows and not catalog.guide_for(&"spring-blade").takes_blows, "瓢儿张 takes the blows in his lesson (讨 needs the player's blow to land); the other guides keep their guard")
	var piao: NpcDefinition = catalog.npc(&"native.npc.piao_zhang")
	_check(piao != null and piao.beats == 2 and piao.can_speak(), "瓢儿张 speaks and fights with two beats, so his 讨 can show in the lesson")
	var teach: Array[NpcInquiryRule] = piao.talk().inquiry_rules("打法")
	_check(teach.size() == 1 and teach[0].hearsay == "taught/spicyclaw" and teach[0].lines.size() == 4 and teach[0].lines[3].text.contains("一百文"), "瓢儿张 answers 打法; 陆得财's condition said in words (it has no number)")
	var npcs: Array[StringName] = []
	for line: FamilyDefinition.Hearsay in family.hearsay:
		npcs.append(line.npc_id)
		_check(line.skill_id == &"spicyclaw" and line.topic == "油流麻香手" and line.asker_marks.is_empty() and not line.say.contains("一手") and not line.say.contains("两手") and not line.say.contains("骨架") and not line.say.contains("七娘"), "a line on 油流麻香手, to anyone, no system word, no 七娘: " + line.say)
		_check(NpcInquiry.topics(catalog.npc(line.npc_id)).has("油流麻香手"), "%s can be asked 油流麻香手" % line.npc_id)
	_check(npcs == ([&"choyin.npc.dumpling_seller", &"choyin.npc.cake_vendor", &"choyin.npc.cityguard"] as Array[StringName]), "乔阴's 卖包子的, 卖饼大叔, 守城官兵: %s" % [npcs])
	for said: String in guide.teach + guide.rounds + [guide.accept, guide.earned, guide.not_earned, guide.player_earned, guide.refuse_hurt, guide.refuse_family]:
		_check(not said.contains("骨架") and not said.contains("标签") and not said.contains("一手") and not said.contains("两手") and not said.contains("七娘"), "no system word, no 七娘 in the guide's lines: " + said)
	var skill: SkillDefinition = catalog.skill(&"spicyclaw")
	_check(skill.groups == (["黏", "晃", "掼"] as Array[String]), "油流麻香手's groups: 黏 / 晃 / 掼: %s" % [skill.groups])
	var grouped: Dictionary[String, Array] = {}
	for move: CombatActionDefinition in skill.action_set().actions():
		_check(skill.groups.has(move.group), "%s falls in a group: %s" % [move.action_id, move.group])
		grouped.get_or_add(move.group, []).append(move.tag)
	_check(grouped.get("黏", []) == [CombatMoveTags.QUICK, CombatMoveTags.GUARD, CombatMoveTags.QUICK] and grouped.get("晃", []) == [CombatMoveTags.FEINT, CombatMoveTags.FEINT] and grouped.get("掼", []) == [CombatMoveTags.HEAVY, CombatMoveTags.HEAVY], "黏: 毒龙扑舟 / 青蛇十段锦 / 随棍上身; 晃 the two feints; 掼 the two heavies: %s" % [grouped])
	_check(skill.skeleton != null and skill.skeleton.style_word == "讨打" and skill.skeleton.style_line.begins_with("先挨一下") and not skill.skeleton.style_line.contains("一手"), "麻香手's way in one plain sentence: " + skill.skeleton.style_line)


## 师娘彩蛋 番坊 T1 (DECISIONS「铁盾会的打法：挡」): 铁盾会's guide is 老塞维 in the yard (two
## beats, so his 挡 can show; not 安敦, the master, nor 卢卡, chapter 8's companion), there only
## while 铁盾会 stands (until 「大秦人被清走」, as 安敦); 安敦's condition said in words, no
## chapter-7 mark read or written by him; two lines of hearsay in 番坊 on 铁盾剑法, none in
## system words, none naming 盾娘 (her line is T2's, after one is grown); the 大秦剑手 fight
## with the school.
func _test_shield_guild() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var family: FamilyDefinition = catalog.family(&"family.shield_guild")
	var guide: FamilyDefinition.SchoolGuide = catalog.guide_for(&"shield-sword")
	_check(family != null and family.guides.size() == 2 and family.guides[0] == guide and family.guides[1].npc_id == &"native.npc.livia" and family.guides[1].when != null and family.guides[1].has_goal() and family.hearsay.size() == 2 and family.origin.begins_with("native"), "铁盾会: 老塞维 the guide, 莉维娅's 喂招 behind her mark (T2), two lines of hearsay, the origin named")
	_check(guide != null and guide.npc_id == &"native.npc.old_sevi" and guide.master_id == &"native.npc.andun" and guide.teach.size() == 4 and guide.rounds.size() == 3 and not guide.player_earned.is_empty() and guide.when == null and not guide.takes_blows and not guide.has_goal() and catalog.guide_of_npc(&"native.npc.old_sevi") == guide, "铁盾剑法's guide is 老塞维, 安敦 his master, four lines, three rounds, keeping his guard (挡 counts a miss too)")
	var sevi: NpcDefinition = catalog.npc(&"native.npc.old_sevi")
	_check(sevi != null and sevi.beats == 2 and sevi.can_speak() and sevi.skill_map().get(&"sword", &"") == &"shield-sword", "老塞维 speaks, fights with two beats and 铁盾剑法")
	var teach: Array[NpcInquiryRule] = sevi.talk().inquiry_rules("打法")
	_check(teach.size() == 1 and teach[0].hearsay == "taught/shield-sword" and teach[0].lines.size() == 4 and teach[0].lines[3].text.contains("站过门口"), "老塞维 answers 打法; 安敦's condition (the 冯禄 affair) said in words")
	var life: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/native/npc_life.json"))
	var until: Dictionary[StringName, String] = {}
	for spawn: NpcSpawnDefinition in catalog.spawns():
		if spawn.npc_definition_id in [&"native.npc.old_sevi", &"native.npc.andun"] and spawn.map_id == &"fanfang.shield_hall":
			until[spawn.npc_definition_id] = "" if spawn.until == null else spawn.until.key
	_check(until.size() == 2 and until[&"native.npc.old_sevi"] == until[&"native.npc.andun"] and until[&"native.npc.old_sevi"] == "大秦人被清走", "老塞维 is in the yard as long as 安敦 is in his hall (until 大秦人被清走): %s" % [until])
	var npcs: Array[StringName] = []
	for line: FamilyDefinition.Hearsay in family.hearsay:
		npcs.append(line.npc_id)
		_check(line.skill_id == &"shield-sword" and line.topic == "铁盾剑法" and line.asker_marks.is_empty() and not line.say.contains("一手") and not line.say.contains("两手") and not line.say.contains("骨架") and not line.say.contains("盾娘"), "a line on 铁盾剑法, to anyone, no system word, no 盾娘: " + line.say)
		var mode: Variant = life["people"].get(String(line.npc_id), "")
		_check(not (mode is Dictionary and (mode as Dictionary).get("night", "") == "home"), "%s stays out at night for 铁盾剑法" % line.npc_id)
		_check(NpcInquiry.topics(catalog.npc(line.npc_id)).has("铁盾剑法"), "%s can be asked 铁盾剑法" % line.npc_id)
	_check(npcs == ([&"native.npc.storyteller", &"native.npc.fanfang_innkeeper"] as Array[StringName]), "番坊's 说书的老胡人 and 胡商客栈掌柜 stay out at night: %s" % [npcs])
	_check(family.hearsay[1].also_from == &"native.npc.copper_merchant", "the original 铜器商 still tells the second line")
	for said: String in guide.teach + guide.rounds + [guide.accept, guide.earned, guide.not_earned, guide.player_earned, guide.refuse_hurt, guide.refuse_family]:
		_check(not said.contains("骨架") and not said.contains("标签") and not said.contains("一手") and not said.contains("两手") and not said.contains("盾娘"), "no system word, no 盾娘 in the guide's lines: " + said)
	var swordsman: NpcDefinition = catalog.npc(&"native.npc.shield_swordsman")
	_check(swordsman.skill_map().get(&"sword", &"") == &"shield-sword" and swordsman.skill_map().get(&"parry", &"") == &"shield-sword", "the 大秦剑手 fight with 铁盾剑法 (its 挡 shows in their fights)")


## 师娘彩蛋 番坊 G1 (DECISIONS「鬼笠馆的打法：蓄」): 鬼笠馆's guide is 老岛 on the 板地 (two
## beats, so his hold and 一刀 can show; not 早川, the master); 早川's condition said in words,
## no chapter-7 mark read or written by him; two lines of hearsay in 番坊 on 鬼笠刀法 on people
## out at night, none in system words, none naming 早川's wife (hers is G2's, after one is
## grown); the 浪人 fight with the school; 早川 as he was. 静's 喂招 (G2) is the school's second
## guide, behind her mark (shizu_test).
func _test_ghost_hat() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var family: FamilyDefinition = catalog.family(&"family.ghost_hat_ronin")
	var guide: FamilyDefinition.SchoolGuide = catalog.guide_for(&"ghost-hat-sword")
	_check(family != null and family.guides.size() == 2 and family.guides[0] == guide and family.guides[1].npc_id == &"native.npc.shizu" and family.guides[1].when != null and family.hearsay.size() == 2 and family.origin.begins_with("native"), "鬼笠馆: 老岛 the guide (静's 喂招 the second, behind her mark), two lines of hearsay, the origin named")
	_check(guide != null and guide.npc_id == &"native.npc.old_ronin" and guide.master_id == &"fanfang.npc.ronin_master" and guide.teach.size() == 4 and guide.rounds.size() == 3 and not guide.player_earned.is_empty() and guide.when == null and not guide.takes_blows and not guide.has_goal() and catalog.guide_of_npc(&"native.npc.old_ronin") == guide, "鬼笠刀法's guide is 老岛, 早川 his master, four lines, three rounds")
	var old: NpcDefinition = catalog.npc(&"native.npc.old_ronin")
	_check(old != null and old.display_name == "老岛" and old.beats == 2 and old.can_speak() and old.skill_map().get(&"sword", &"") == &"ghost-hat-sword", "老岛 speaks, fights with two beats and 鬼笠刀法")
	var teach: Array[NpcInquiryRule] = old.talk().inquiry_rules("打法")
	_check(teach.size() == 1 and teach[0].hearsay == "taught/ghost-hat-sword" and teach[0].lines.size() == 4 and teach[0].lines[3].text.contains("一刀"), "老岛 answers 打法; 早川's condition (his 一刀) said in words")
	var where: Array[StringName] = []
	for spawn: NpcSpawnDefinition in catalog.spawns():
		if spawn.npc_definition_id == &"native.npc.old_ronin":
			where.append(spawn.map_id)
			_check(spawn.until == null and spawn.present == null, "老岛 is on the 板地 on both sides of the chapter-7 choice (鬼笠馆 stays either way)")
	_check(where == ([&"fanfang.ronin_hall"] as Array[StringName]), "one 老岛, in 鬼笠馆: %s" % [where])
	var life: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/native/npc_life.json"))
	var npcs: Array[StringName] = []
	for line: FamilyDefinition.Hearsay in family.hearsay:
		npcs.append(line.npc_id)
		_check(line.skill_id == &"ghost-hat-sword" and line.topic == "鬼笠刀法" and line.asker_marks.is_empty() and not line.say.contains("一手") and not line.say.contains("两手") and not line.say.contains("骨架") and not line.say.contains("静") and not line.say.contains("奥方"), "a line on 鬼笠刀法, to anyone, no system word, no 静: " + line.say)
		_check(NpcInquiry.topics(catalog.npc(line.npc_id)).has("鬼笠刀法"), "%s can be asked 鬼笠刀法" % line.npc_id)
		var mode: Variant = life["people"].get(String(line.npc_id), "")
		_check(not (mode is Dictionary and (mode as Dictionary).get("night", "") == "home"), "%s stays out at night (no hearsay on one who goes home)" % line.npc_id)
	_check(npcs == ([&"native.npc.storyteller", &"native.npc.fanfang_innkeeper"] as Array[StringName]), "番坊's 说书的老胡人 and 胡商客栈掌柜 stay out at night: %s" % [npcs])
	_check(family.hearsay[1].also_from == &"native.npc.spice_merchant", "the original 香料商 still tells the second line")
	for said: String in guide.teach + guide.rounds + [guide.accept, guide.earned, guide.not_earned, guide.player_earned, guide.refuse_hurt, guide.refuse_family]:
		_check(not said.contains("骨架") and not said.contains("标签") and not said.contains("一手") and not said.contains("两手") and not said.contains("静") and not said.contains("师娘"), "no system word, no 静 in the guide's lines: " + said)
	var ronin: NpcDefinition = catalog.npc(&"native.npc.ronin")
	_check(ronin.skill_map().get(&"sword", &"") == &"ghost-hat-sword" and ronin.skill_map().get(&"parry", &"") == &"ghost-hat-sword" and ronin.beats == 1, "the 板地's 浪人 fight with 鬼笠刀法, one hand (it stands a round, then 一刀)")
	# 冯禄's four at the 争地 (第七章) as they were: mapped, they won the must-win fight.
	_check(catalog.npc(&"native.npc.ronin_fighting").skill_map().is_empty(), "冯禄's four at the 争地 as they were: no school mapped")
	var master: NpcDefinition = catalog.npc(&"fanfang.npc.ronin_master")
	_check(master.skill_map().is_empty(), "早川 as he was: no school mapped (his 一刀 is a trial, not a fight)")


## Each line of hearsay is a rule put first on the NPC's topic, with its key; the guide's
## teaching its own topic; the doctor's three lines of 伤口 pick by the wound's mark.
func _test_hearsay_on_talk() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var waiter: NpcDefinition = catalog.npc(&"snow.npc.waiter")
	_check(NpcInquiry.topics(waiter).has("封山剑法") and waiter.talk().inquiry_rules("封山剑法").size() == 1 and waiter.talk().inquiry_rules("封山剑法")[0].hearsay == "hearsay/fonxansword/1", "the waiter can be asked 封山剑法, one rule with its key: %s" % [NpcInquiry.topics(waiter)])
	var trainer: NpcDefinition = catalog.npc(&"snow.npc.fist_trainer")
	var teach: Array[NpcInquiryRule] = trainer.talk().inquiry_rules("打法")
	_check(teach.size() == 1 and teach[0].hearsay == "taught/liuh-ken" and teach[0].lines.size() == 4 and teach[0].lines[3].text.contains("胆识 20、定力 20"), "李火狮 answers 打法 with his four lines, the master's conditions filled in: %s" % (teach[0].lines[3].text if not teach.is_empty() else "-"))
	_check(NpcInquiry.topics(trainer).has("柳家拳法") and NpcInquiry.topics(trainer).has("打法"), "his own ES2 topic stays beside it: %s" % [NpcInquiry.topics(trainer)])
	var doctor: NpcDefinition = catalog.npc(&"snow.npc.herbalist")
	var wound: Array[NpcInquiryRule] = doctor.talk().inquiry_rules("伤口")
	_check(wound.size() == 3 and wound[0].hearsay == "hearsay/fonxansword/5" and wound[1].hearsay == "hearsay/liuh-ken/5" and wound[2].hearsay.is_empty() and wound[2].asker_marks.is_empty(), "the doctor's 伤口: the sword's wound, the fist's, then no wound (no school): %s" % [wound.map(func(rule: NpcInquiryRule) -> String: return rule.hearsay)])
	var random := WorldInteractionRandomSource.new()
	var asker := NpcInquiry.Asker.new(CharacterState.GENDER_MALE, 20, &"", 100, {"wounded_by/liuh-ken": 1})
	var answer: NpcInquiry.Answer = NpcInquiry.answer(doctor, CharacterState.GENDER_MALE, 54, true, asker, "伤口", "桑邻药铺", random)
	_check(answer.answered and answer.hearsay == "hearsay/liuh-ken/5" and answer.texts().size() == 2 and answer.texts()[1].contains("拳伤") and not answer.texts()[1].contains("$RESPECT"), "wounded by 柳家拳: the fist's line, $RESPECT filled: %s" % [answer.texts()])
	var whole: NpcInquiry.Answer = NpcInquiry.answer(doctor, CharacterState.GENDER_MALE, 54, true, NpcInquiry.Asker.new(CharacterState.GENDER_MALE, 20, &"", 100, {}), "伤口", "桑邻药铺", random)
	_check(whole.answered and whole.hearsay.is_empty() and whole.texts()[1].contains("没什么新伤"), "unhurt: no wound to read, no key: %s" % [whole.texts()])
	var sword_answer: NpcInquiry.Answer = NpcInquiry.answer(doctor, CharacterState.GENDER_MALE, 54, true, NpcInquiry.Asker.new(CharacterState.GENDER_FEMALE, 20, &"", 100, {"wounded_by/fonxansword": 1}), "伤口", "桑邻药铺", random)
	_check(sword_answer.hearsay == "hearsay/fonxansword/5" and sword_answer.texts()[1].contains("剑伤"), "wounded by 封山剑法: the sword's line")
	var guard: NpcDefinition = catalog.npc(&"snow.npc.guard")
	var told: NpcInquiry.Answer = NpcInquiry.answer(guard, CharacterState.GENDER_MALE, 40, true, asker, "封山剑法", "淳风武馆大门", random)
	_check(told.hearsay == "hearsay/fonxansword/2" and told.texts()[1].contains("胆识 20、定力 20"), "刘安禄's line names the master's conditions: %s" % [told.texts()])


func _test_insights() -> void:
	var state := CharacterState.new()
	_check(not CombatInsights.has_heard(state, "hearsay/liuh-ken/1") and not CombatInsights.taught(state, &"liuh-ken") and not CombatInsights.took_lesson(state, &"liuh-ken") and CombatInsights.wounded_by(state).is_empty(), "nothing yet")
	CombatInsights.heard(state, "hearsay/liuh-ken/3")
	CombatInsights.heard(state, "hearsay/liuh-ken/1")
	CombatInsights.heard(state, "")
	CombatInsights.heard(state, "taught/liuh-ken")
	_check(CombatInsights.hearsay_keys_heard(state, &"liuh-ken") == ["hearsay/liuh-ken/1", "hearsay/liuh-ken/3"] and CombatInsights.hearsay_keys_heard(state, &"fonxansword").is_empty() and CombatInsights.taught(state, &"liuh-ken") and state.insights.size() == 3, "heard in the data's order, the empty key ignored: %s" % [state.insights])
	CombatInsights.lesson_taken(state, &"liuh-ken", CombatInsights.VERDICT_GUIDE_EARNED)
	_check(CombatInsights.took_lesson(state, &"liuh-ken") and CombatInsights.lesson_verdict(state, &"liuh-ken") == CombatInsights.VERDICT_GUIDE_EARNED and not CombatInsights.took_lesson(state, &"fonxansword"), "the lesson taken with its verdict")
	var guide: FamilyDefinition.SchoolGuide = GameContent.catalog().guide_for(&"liuh-ken")
	_check(CombatInsights.verdict_line(guide, CombatInsights.VERDICT_GUIDE_EARNED) == guide.earned and CombatInsights.verdict_line(guide, CombatInsights.VERDICT_NOTHING_EARNED) == guide.not_earned and CombatInsights.verdict_line(guide, CombatInsights.VERDICT_PLAYER_EARNED) == guide.player_earned and CombatInsights.verdict_line(null, 1).is_empty(), "the verdict's line")
	# Beat habits: told once three beats of that number were watched and one tag took two thirds.
	for _n: int in 2:
		CombatInsights.note_habit(state, &"snow.npc.fist_trainer", &"liuh-ken", 2, CombatMoveTags.HEAVY)
	_check(CombatInsights.habits_of_school(state, &"liuh-ken").is_empty(), "two beats watched: nothing told yet")
	CombatInsights.note_habit(state, &"snow.npc.fist_trainer", &"liuh-ken", 2, CombatMoveTags.QUICK)
	_check(CombatInsights.habits_of_school(state, &"liuh-ken").size() == 1 and CombatInsights.habits_of_school(state, &"liuh-ken")[0].tag == CombatMoveTags.HEAVY and CombatInsights.habits_of_school(state, &"liuh-ken")[0].beat == 2 and not CombatInsights.habits_of_school(state, &"liuh-ken")[0].always(), "three watched, two 重: his second beat is mostly 重")
	CombatInsights.note_habit(state, &"snow.npc.fist_trainer", &"liuh-ken", 2, CombatMoveTags.QUICK)
	_check(CombatInsights.habits_of_school(state, &"liuh-ken").is_empty(), "two of four: no habit")
	for _n: int in 3:
		CombatInsights.note_habit(state, &"snow.npc.girl", &"fonxansword", 1, &"perform")
	var hers: Array[CombatInsights.Habit] = CombatInsights.habits_of_school(state, &"fonxansword")
	_check(hers.size() == 1 and hers[0].npc_id == &"snow.npc.girl" and hers[0].tag == &"perform" and hers[0].always() and hers[0].total == 3, "柳绘心's first beat always a special; kept under her school")
	CombatInsights.note_habit(state, &"", &"x", 1, &"quick")
	CombatInsights.note_habit(state, &"a", &"x", 0, &"quick")
	_check(state.insights.keys().filter(func(key: String) -> bool: return key.begins_with("habit/")).size() == 3, "no NPC or no beat number: nothing noted: %s" % [state.insights.keys()])
	CombatInsights.set_wounded_by(state, &"fonxansword")
	CombatInsights.set_wounded_by(state, &"liuh-ken")
	_check(CombatInsights.wounded_by(state) == &"liuh-ken" and state.marks == {"wounded_by/liuh-ken": 1}, "the wound carries the last school only: %s" % [state.marks])
	CombatInsights.set_wounded_by(state, &"")
	_check(CombatInsights.wounded_by(state) == &"liuh-ken", "no school: the mark stays")
	# The 见识录 entry of 柳家拳 grows from what was heard and shown, no moves watched needed.
	var catalog: ContentCatalog = GameContent.catalog()
	var entry: CodexContent.Entry = null
	for candidate: CodexContent.Entry in CodexContent.entries(CodexContent.Section.ARTS, state, catalog):
		if candidate.key == "moves/liuh-ken":
			entry = candidate
	_check(entry != null and entry.text().contains("樵夫说过：") and entry.text().contains("农夫说过：") and not entry.text().contains("王铁匠") and entry.text().contains("李火狮讲过：") and entry.text().contains("李火狮拆过招，说：") and not entry.text().contains("打法 ·") and not entry.text().contains("古松挂月"), "柳家拳's entry: two lines heard, the guide's teaching and verdict, no way yet, no move: %s" % ("-" if entry == null else entry.text()))
	var hers_entry: CodexContent.Entry = null
	for candidate: CodexContent.Entry in CodexContent.entries(CodexContent.Section.ARTS, state, catalog):
		if candidate.key == "moves/fonxansword":
			hers_entry = candidate
	_check(hers_entry != null and hers_entry.text().contains("柳绘心的第 1 拍总是绝招招") == false and hers_entry.text().contains("柳绘心的第 1 拍总是绝招"), "封山剑法's entry from her habit alone: %s" % ("-" if hers_entry == null else hers_entry.text()))


func _test_records() -> void:
	var errors: Array[String] = []
	var record: Dictionary = {"id": "family.t", "name": "试派", "guides": [{"skill": "liuh-ken", "npc": "snow.npc.fist_trainer", "master": "common.npc.swordsman.master", "teach": ["一"], "lesson": {"rounds": ["a"], "earned": "b"}}]}
	FamilyDefinition.from_record(ContentRecordReader.new(record, "t", errors))
	_check(errors.size() == 1 and errors[0].contains("not_earned"), "a lesson without its verdicts is refused: %s" % [errors])
	errors.clear()
	var twice: Dictionary = {"id": "family.t", "name": "试派", "guides": [{"skill": "liuh-ken", "npc": "a", "master": "m", "teach": ["一"]}, {"skill": "liuh-ken", "npc": "b", "master": "m", "teach": ["二"]}]}
	FamilyDefinition.from_record(ContentRecordReader.new(twice, "t", errors))
	_check(errors.size() == 1 and errors[0].contains("already has a guide"), "one guide per school: %s" % [errors])
	errors.clear()
	var plain: FamilyDefinition = FamilyDefinition.from_record(ContentRecordReader.new({"id": "family.t", "name": "试派", "hearsay": [{"npc": "a", "topic": "x", "say": "y"}, {"skill": "s", "npc": "a", "topic": "x", "say": "z"}]}, "t", errors))
	_check(errors.is_empty() and plain.hearsay.size() == 2 and plain.hearsay[0].key.is_empty() and plain.hearsay[1].key == "hearsay/s/1", "a line of no school has no key; the others count per school: %s" % [errors])


func _check(ok: bool, label: String) -> void:
	_assertions += 1
	if not ok:
		_failures.append("family guides: " + label)
