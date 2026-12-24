extends RefCounted

## DECISIONS「被放过的打手退场」, the half of it for those the story stands on a map to be beaten (owner
## 2026-12-24「也退场」): the nine fights of the story's own staging, each one spared and gone with the
## fight; the 柴税's two, whose card says they stay; the 卜风签, which falls once whatever becomes of the one
## who keeps it; the cards and the loader's rule. The walks and their helpers are
## spared_fighters_leave_test's (`run_staged`): a suite of its own, so the two halves run side by side.

const Spared := preload("res://tests/runtime/spared_fighters_leave_test.gd")


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	return await Spared.new().run_staged(tree)
