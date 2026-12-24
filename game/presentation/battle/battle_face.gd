class_name BattleFace
extends RefCounted

## 战斗界面重做 (build/plans, 计划九): while the picture interface (BattleHud) is being built it
## stands beside the old panel, and this says which of the two a fight is shown in. The old one
## unless a development run asks for the other: the project setting below, the battle lab's own
## switch, or F9 during a fight. An exported game never reads the setting and never takes the
## key, so it shows the old panel whatever its files say. Once single fights and crowds are both
## in (包 4) the picture interface becomes the only one and this class goes with the old panel.

const SETTING: String = "eastern_stories/battle/picture_interface"
const KEY: Key = KEY_F9

static var _picture: bool = false
static var _read: bool = false


## Whether fights are shown in the picture interface now.
static func picture() -> bool:
	if not _read:
		_read = true
		_picture = development() and bool(ProjectSettings.get_setting(SETTING, false))
	return _picture


## The battle lab's switch, a suite's, the key's.
static func turn(on: bool) -> void:
	_read = true
	_picture = on


## Not an exported game: the setting and the key count.
static func development() -> bool:
	return not OS.has_feature("template")


## Whether `event` is the development key that changes the interface (never in an exported game).
static func switches(event: InputEvent) -> bool:
	var key := event as InputEventKey
	return key != null and development() and key.pressed and not key.echo and key.keycode == KEY and not key.is_command_or_control_pressed() and not key.alt_pressed
