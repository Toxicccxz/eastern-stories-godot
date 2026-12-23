extends SceneTree

## TEST-ONLY, started by close_window_test as a game of its own: a write under way that never comes
## back, and the game ended over it (ApplicationExitCapability.end_now()). Just before, it says so in
## the file its command line names.


func _init() -> void:
	WorkerThreadPool.add_task(func() -> void:
		while true:
			OS.delay_msec(20), false, "a write that never comes back")
	var said: FileAccess = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	said.store_string("ending")
	said.close()
	ApplicationExitCapability.new().end_now(self)
