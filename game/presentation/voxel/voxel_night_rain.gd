class_name VoxelNightRain
extends RefCounted

## 夜色与雨后 (试样, owner 2026-12-04「游戏整体美术需要优化」; nothing here is decided): a dev
## switch between today's night and three trial looks, for the owner to pick from. Off ("")
## in the game: only a kit or the F6 preview sets it, before a map's voxel world is built.
## Presentation only, like everything it switches.
##
## - "palette": the region's trial light (data/common/night_trial.json) — a smoky purple-blue night,
##   the windows and lamps warmer against it.
## - "wet": the palette, and paved ground wet while it rains (VoxelWetGround): darker, glossy.
## - "streaks": the wet ground, and on it pools and the warm streaks lamps and lit windows leave.
const VARIANTS: Array[String] = ["", "palette", "wet", "streaks"]

static var variant: String = ""
const LIGHT_PATH: String = "res://data/common/night_trial.json"
static var _lights: Dictionary = {}


## The trial light of `region` (its "indoor" or "outdoor" part), laid over the region's own;
## empty for a region the data does not name.
static func light(region: StringName, indoor: bool) -> Dictionary:
	if _lights.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIGHT_PATH))
		_lights = parsed if parsed is Dictionary else {}
	var part: Variant = _lights.get(String(region),{})
	var section: Variant = (part as Dictionary).get("indoor" if indoor else "outdoor",{}) if part is Dictionary else {}
	return section if section is Dictionary else {}


static func palette() -> bool:
	return variant != ""


static func wet() -> bool:
	return variant == "wet" or variant == "streaks"


static func streaks() -> bool:
	return variant == "streaks"
