class_name CounterattackPerform
extends PerformFunction

## daemon/class/swordsman/fonxansword/counterattack.c, 封山剑法's 「封」字诀: against
## an enemy that is not busy, the performer is busy 1; when random(its combat_exp)
## beats half the target's, the target is busy query_skill("fonxansword") / 20 + 2
## (start_busy() with no interrupt: no blow breaks it).
const OWN_BUSY: int = 1
const LEAST_BUSY: int = 2


func _init() -> void:
	id = &"counterattack"
	label = "「封」字诀"
	own_busy = OWN_BUSY


func perform(context: SpecialContext) -> bool:
	var target: SpecialSide = context.target_or_offensive()
	if target == null or not context.me.is_fighting(target.character_id):
		return context.refuse("牵制攻击只能对战斗中的对手使用。")
	if target.busy.is_busy():
		return context.refuse("$n目前正自顾不暇，放胆攻击吧！", target.character_id)
	context.me.busy.start_busy(OWN_BUSY)
	@warning_ignore("integer_division")
	if context.random.call(context.me.state.progression.combat_experience) > target.state.progression.combat_experience / 2:
		@warning_ignore("integer_division")
		context.restrain(target, context.me.query_skill(&"fonxansword") / 20 + LEAST_BUSY)
		context.say("$N使出封山剑法「封」字诀，连递数个虚招企图扰乱$n的攻势，结果$p被$P攻了个措手不及！", target.character_id, ColoredLine.CYN)
	else:
		context.say("$N使出封山剑法「封」字诀，连递数个虚招企图扰乱$n的攻势，可是$p看破了$P的企图，并没有上当。", target.character_id, ColoredLine.CYN)
	return true


func hint(_catalog: ContentCatalog) -> String:
	# TRANSLATORS: hover of 使出「封」字诀: {beats} the fewest moves (拍) the opponent loses; 封山剑法 is the art it belongs to. The odds are the player's 实战经验 against half the opponent's.
	return TranslationServer.translate("连递虚招封住对方：封住了，对方至少 {beats} 拍出不了手，封山剑法越高封得越久；被看破就白费。你的实战经验和对方相当，约一半能成；不到对方一半，必被看破。").format({"beats": LEAST_BUSY})
