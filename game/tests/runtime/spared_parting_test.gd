extends RefCounted

## DECISIONS「退场的话」 (owner 2026-12-24「都照推荐」): nobody who leaves when spared goes without a word —
## the cards and the loader's rule; the 尚书府's 信使 and the 地牢's day jailer, who let their own letter and
## key fall as they are spared and go; of two of a kind one finished and one spared; the card of one lying
## there who will go. The walks and their helpers are spared_fighters_leave_test's (`run_parting`): a suite
## of its own, so the three run side by side.

const Spared := preload("res://tests/runtime/spared_fighters_leave_test.gd")


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	return await Spared.new().run_parting(tree)
