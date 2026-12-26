class_name ConditionSigns
extends BattleHudPaint
## What ails the player as the fight's own small pictures (中毒, 醉酒, 蒙汗药, 寒毒, 包扎:
## BattleConditionTags; DECISIONS「别的界面用同一套画」), one round sign each, in a row; the hover
## says what each does. The status card and the 角色 page set it before the conditions' names. It
## takes the width of what it shows, nothing when there is nothing to show.

## The side of one sign's round, between two of them, and the picture inside at the most.
const ROUND: float = 27.0
const GAP: float = 4.0
const WIDEST: float = 24.0
const DOTS: int = 16

var signs: Array[StringName] = []


func _init() -> void:
	super()
	name = "ConditionSigns"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
	hide()


## What of `state`'s conditions has a picture, in update order.
static func of(state: CharacterState) -> Array[StringName]:
	return state.conditions.sorted_condition_ids().filter(func(id: StringName) -> bool: return not BattleConditionTags.sign_of(id).is_empty())


## Their names, each once: the condition's own (蛇毒), else the fight's tag (醉).
static func names(ids: Array[StringName], system: ConditionSystem) -> Array[String]:
	var out: Array[String] = []
	for id: StringName in ids:
		var said: String = system.shown_name(id)
		if said.is_empty():
			said = BattleConditionTags.label(id)
		if not out.has(said):
			out.append(said)
	return out


func show_conditions(ids: Array[StringName]) -> void:
	var now: Array[StringName] = BattleConditionTags.signs(ids)
	tooltip_text = "\n".join(BattleConditionTags.descriptions(ids))
	if now == signs:
		return
	signs = now
	visible = not signs.is_empty()
	custom_minimum_size = Vector2(wide(), ROUND)
	queue_redraw()


func wide() -> float:
	return maxf(0.0, signs.size() * (ROUND + GAP) - GAP)


func _draw() -> void:
	ci = get_canvas_item()
	var per: float = get_viewport().get_final_transform().x.length()
	for index: int in signs.size():
		var c := Vector2(ROUND * 0.5 + index * (ROUND + GAP), size.y * 0.5)
		draw_circle(c, ROUND * 0.5, BLACK, true, -1.0, true)
		draw_circle(c, ROUND * 0.5 - 1.5, Color("2a1d17"), true, -1.0, true)
		sign_at(c, signs[index], BattlePictures.crisp(DOTS, WIDEST, per), Color.WHITE)
