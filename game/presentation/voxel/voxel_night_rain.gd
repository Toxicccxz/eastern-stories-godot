class_name VoxelNightRain
extends RefCounted

## 夜色与雨后 (试样, owner 2026-12-04「游戏整体美术需要优化」; nothing here is decided): a dev
## switch between today's night and three trial looks, for the owner to pick from. Off ("")
## in the game: only a kit or the F6 preview sets it, before a map's voxel world is built.
## Presentation only, like everything it switches.
##
## - "palette": the region's `night_trial` light (light.json) — a smoky purple-blue night,
##   the windows and lamps warmer against it.
## - "wet": the palette, and paved ground wet while it rains (VoxelWetGround): darker, glossy.
## - "streaks": the wet ground, and on it pools and the warm streaks lamps and lit windows leave.
const VARIANTS: Array[String] = ["", "palette", "wet", "streaks"]
const NAMES: Dictionary[String, String] = {"": "现在的样子", "palette": "甲 只调夜色", "wet": "乙 夜色 + 湿地面", "streaks": "丙 夜色 + 湿地面 + 灯影倒映"}

static var variant: String = ""


static func palette() -> bool:
	return variant != ""


static func wet() -> bool:
	return variant == "wet" or variant == "streaks"


static func streaks() -> bool:
	return variant == "streaks"
