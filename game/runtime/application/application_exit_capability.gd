class_name ApplicationExitCapability
extends RefCounted


func request_quit(tree: SceneTree) -> void:
	tree.quit()


## The game is over here and now. request_quit() waits, as the game comes down, for what is still being
## written; a write that never ends would hold the window for good.
func end_now(tree: SceneTree) -> void:
	if OS.kill(OS.get_process_id()) != OK:
		tree.quit()
