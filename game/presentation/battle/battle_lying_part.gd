class_name BattleLyingPart
extends BattleDuelTake.Part

## 打斗动作 (DECISIONS「打斗动作」): the one who lies there in the exchange that finishes them (BattleDuelTake.FINISH).
## Nothing of it moves: it is only where the blow comes down. Presentation only.


func take_up(p_figure: Node3D, _seconds: float) -> void:
	figure = p_figure
	since = at


func show(_when: float, _meeting: Vector3) -> void:
	pass


func let_go() -> void:
	gone = true


## Where the blow comes down: on its breast, as it lies.
func struck_at(_by: Dictionary) -> Vector3:
	if figure is Person:
		return (figure as Person).breast()
	if figure is VoxelBeast:
		return (figure as VoxelBeast).part_at(&"breast")
	return figure.global_position + Vector3.UP*0.25
