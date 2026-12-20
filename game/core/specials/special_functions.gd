class_name SpecialFunctions
extends RefCounted

## The perform and spell files the game has, by name. A martial skill's
## perform_action_file() and a spells skill's cast_spell_file() reach those
## skills.json lists under `perform` and `cast`; exert files are ExertFunctions.
const PERFORMS: Array[StringName] = [&"counterattack", &"swordjab", &"fakefault", &"powerfocus", &"rainpress", &"nightrain", &"hasten", &"longpavilion", &"backstroke", &"hiddenstroke", &"lonelylamp", &"untie", &"moor", &"spread", &"wait_tide", &"wait_moon", &"furl", &"rest_cloud", &"linger_cloud", &"gather_snow", &"draw_silk", &"retract"]
const CASTS: Array[StringName] = [&"drainerbolt", &"feeblebolt", &"netherbolt", &"invocation", &"dun", &"saveme", &"afterimage", &"animate", &"astral_vision"]
## The 符 a spells skill's scribe_spell_file() reaches (scribe.c): HauntScribe.
const SCRIBES: Array[StringName] = [&"haunt"]
## The 神通 a magic skill's conjure_magic_file() reaches (conjure.c), in doc/skill/essencemagic's
## order: the three in daemon/class/bonze/essencemagic/ and the native 寂识.
const CONJURES: Array[StringName] = [&"heart_sense", &"drift_sense", &"void_sense", &"silent_sense"]

static var _performs: Dictionary[StringName, PerformFunction] = {}
static var _casts: Dictionary[StringName, CastFunction] = {}
static var _conjures: Dictionary[StringName, ConjureFunction] = {}


static func perform(function_id: StringName) -> PerformFunction:
	if _performs.is_empty():
		for function: PerformFunction in [CounterattackPerform.new(), SwordjabPerform.new(), FakefaultPerform.new(), PowerfocusPerform.new(), RainpressPerform.new(), NightrainPerform.new(), HastenPerform.new(), LongpavilionPerform.new(), BackstrokePerform.new(), HiddenstrokePerform.new(), LonelylampPerform.new(), UntiePerform.new(), MoorPerform.new(), SpreadPerform.new(), WaitTidePerform.new(), WaitMoonPerform.new(), FurlPerform.new(), RestCloudPerform.new(), LingerCloudPerform.new(), GatherSnowPerform.new(), DrawSilkPerform.new(), RetractPerform.new()]:
			_performs[function.id] = function
	return _performs.get(function_id)


## The perform file whose timed apply `effect_id` is (its remove_effect()), or null.
static func ending(effect_id: StringName) -> PerformFunction:
	if effect_id.is_empty():
		return null
	for function_id: StringName in PERFORMS:
		var function: PerformFunction = perform(function_id)
		if function != null and function.effect_id == effect_id:
			return function
	return null


## The spell file whose timed apply `effect_id` is (its remove_effect()), or null.
static func cast_ending(effect_id: StringName) -> CastFunction:
	if effect_id.is_empty():
		return null
	for function_id: StringName in CASTS:
		var function: CastFunction = cast(function_id)
		if function != null and function.effect_id == effect_id:
			return function
	return null


static func cast(function_id: StringName) -> CastFunction:
	if _casts.is_empty():
		var drainer := BoltSpell.new(&"drainerbolt", BoltSpell.Track.GIN)
		drainer.label = "紫光"
		drainer.sen_cost = 20
		drainer.flash = "$N口中喃喃地念著咒文，左手一挥，手中聚起一团紫光射向$n！"
		drainer.flash_color = ColoredLine.HIM
		drainer.hit = "结果「嗤」地一声，紫光从$p身上透体而过，拖出一条长长的七彩光气，光气绕了回转过来又从$N顶门注入$P的体内！"
		drainer.miss = "结果「嗤」地一声，紫光从$p身上透体而过，无声无息地钻入地下！"
		var feeble := BoltSpell.new(&"feeblebolt", BoltSpell.Track.SEN)
		feeble.label = "白光"
		feeble.sen_cost = 10
		feeble.flash = "$N口中喃喃地念著咒文，左手一挥，手中聚起一团白光射向$n！"
		feeble.flash_color = ColoredLine.HIW
		feeble.hit = "结果「嗤」地一声，白光从$p身上透体而过，拖出一条长长的黑气直射到两三丈外的地下！"
		feeble.miss = "结果「嗤」地一声，白光从$p身上透体而过，无声无息地钻入地下！"
		var nether := BoltSpell.new(&"netherbolt", BoltSpell.Track.KEE)
		nether.label = "青光"
		nether.sen_cost = 10
		nether.mana_divisor = 10
		nether.fail_line = "你失败了！"
		nether.flash = "$N口中喃喃地念著咒文，左手一挥，手中聚起一团青光射向$n！"
		nether.flash_color = ColoredLine.HIC
		nether.hit = "结果「嗤」地一声，青光从$p身上透体而过，拖出一条长长的血箭直射到两三丈外的地下！"
		nether.miss = "结果「嗤」地一声，青光从$p身上透体而过，无声无息地钻入地下！"
		for spell: CastFunction in [drainer, feeble, nether, InvocationSpell.new(), DunSpell.new(), SavemeSpell.new(), AfterimageSpell.new(), AnimateSpell.new(), AstralVisionSpell.new()]:
			_casts[spell.id] = spell
	return _casts.get(function_id)


static func conjure(function_id: StringName) -> ConjureFunction:
	if _conjures.is_empty():
		for function: ConjureFunction in [HeartSenseConjure.new(), DriftSenseConjure.new(), VoidSenseConjure.new(), SilentSenseConjure.new()]:
			_conjures[function.id] = function
	return _conjures.get(function_id)
