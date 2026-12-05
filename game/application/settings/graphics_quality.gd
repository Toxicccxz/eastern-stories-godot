class_name GraphicsQuality
extends RefCounted

## The 画质 setting (DECISIONS「画质」): a setting, not the save, as DayNightPreference is. 高 draws
## the game as it was drawn before the setting; 低 trades the shadows' soft edges and detail, the
## smooth edges and the farther lamps' shadows for the frame (data/common/graphics_quality.json).
## The application settings set it once loaded and on 应用. What the whole renderer holds (the
## shadows' filter, the sun shadow's size) changes here at once; what a map's view holds (its
## MSAA, the sun's splits, how many lamps cast) the view reads from settings() when `revision`
## moves.
enum Value { HIGH, LOW }

const STORAGE: Dictionary[int, String] = {Value.HIGH: "high", Value.LOW: "low"}
const DATA_PATH: String = "res://data/common/graphics_quality.json"
const FILTERS: Dictionary[String, int] = {
	"hard": RenderingServer.SHADOW_QUALITY_HARD,
	"soft_very_low": RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,
	"soft_low": RenderingServer.SHADOW_QUALITY_SOFT_LOW,
	"soft_medium": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM,
	"soft_high": RenderingServer.SHADOW_QUALITY_SOFT_HIGH,
	"soft_ultra": RenderingServer.SHADOW_QUALITY_SOFT_ULTRA,
}
const MSAA: Dictionary[int, Viewport.MSAA] = {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X, 8: Viewport.MSAA_8X}

## On a phone (Android / iOS) each level takes the data's `phone` overrides over the desktop's
## (DECISIONS「手机画质」, owner 2026-11-20: the OnePlus 8T should run smoothly): fewer of the
## 3D picture's pixels, fewer lamps lit out of doors, a lighter sun shadow, a thinner meadow. The
## desktop's levels are untouched. Tests set it.
static var phone: bool = OS.has_feature("android") or OS.has_feature("ios")
static var level: int = Value.HIGH
## Moves each time a level is applied: a view compares it with the one it last applied.
static var revision: int = 0
## The slow-frame hint has been told on 高 (kept with the settings; told once ever).
static var hint_told: bool = false
## The slow-frame hint has been told on 低 in this run (review fix R: there is no third level, the
## hint says the 分辨率 is what is left; not kept with the settings, so once each time the game runs).
static var low_hint_told: bool = false
## Keeps hint_told with the settings (the settings service sets it).
static var keep_hint_told: Callable = Callable()
static var _data: Dictionary = {}


static func is_valid(value: int) -> bool:
	return STORAGE.has(value)


static func storage_value(value: int) -> String:
	return STORAGE.get(value, STORAGE[Value.HIGH])


## -1 for a stored value that is neither.
static func from_storage(text: String) -> int:
	for value: int in STORAGE:
		if STORAGE[value] == text:
			return value
	return -1


## graphics_quality.json, read once.
static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		_data = parsed if parsed is Dictionary else {}
	return _data


## A level's values (the data's `levels` entry): shadow_filter, sun_shadow_size,
## sun_splits, msaa, lamp_shadows; on a phone with its `phone` overrides, which may add
## scale_3d, lamp_lights and grass.
static func settings(value: int = level) -> Dictionary:
	var levels: Dictionary = data().get("levels", {})
	var values: Dictionary = levels.get(storage_value(value), levels.get(STORAGE[Value.HIGH], {}))
	if phone:
		var overrides: Dictionary = data().get("phone", {}).get("levels", {}).get(storage_value(value), {})
		values = values.merged(overrides, true)
	return values


## The 3D picture's share of the screen's pixels at this level (1 but on a phone; the
## desktop's own is the 分辨率 setting's).
static func scale_3d(value: int = level) -> float:
	return clampf(float(settings(value).get("scale_3d", 1.0)), 0.25, 1.0)


## How many lit lamps light at all out of doors, nearest the player first; -1 every one.
static func lamp_lights(value: int = level) -> int:
	return int(settings(value).get("lamp_lights", -1))


## The share of the meadow's tufts a map plants (1 every one).
static func grass(value: int = level) -> float:
	return clampf(float(settings(value).get("grass", 1.0)), 0.0, 1.0)


## How far from the camera the sun's shadow reaches (world units; 80 drew the whole view).
static func sun_shadow_distance(value: int = level) -> float:
	return float(settings(value).get("sun_shadow_distance", 80.0))


## Whether an occluder no one can be behind draws without the see-through (VoxelOcclusion.
## plain_when_clear; the same picture, a cheaper pixel).
static func plain_occluders(value: int = level) -> bool:
	return bool(settings(value).get("plain_occluders", false))


## The frame rate a phone's level holds to (Engine.max_fps; 0 none): 低 a steady 30, which also
## keeps the phone cooler where a light place could run faster (手机稳 30 帧). Only a phone's
## levels name one; the desktop's frame rate is never capped here.
static func max_fps(value: int = level) -> int:
	return maxi(0, int(settings(value).get("max_fps", 0)))


## Whether a fight brings lights of its own (the lamp over its ring, a special's flash:
## OmniLight3D) and the fighters' rim. A phone's 低 goes without (手机稳 30 帧): on the 8T the
## lights cost 4–9 ms a frame through a fight, and the first one a run shows makes every material
## in view build a lit variant of itself on the spot (the 0.8 s stall as a fight opened). True
## but where a phone's level says otherwise.
static func stage_lights(value: int = level) -> bool:
	return bool(settings(value).get("stage_lights", true))


## Whether the lights wear a halo by night (DECISIONS「夜色与雨后」: a region's `bloom`, a pass over
## the whole picture). 低 goes without.
static func night_halo(value: int = level) -> bool:
	return bool(settings(value).get("night_halo", true))


## Whether wet ground shows pools and the streaks lamps and lit windows leave on it
## (VoxelWetGround.mirror). Only a phone's 低 goes without; the wet ground itself stays.
static func wet_reflections(value: int = level) -> bool:
	return bool(settings(value).get("wet_reflections", true))


## What the 3D viewport's MSAA is at this level.
static func msaa(value: int = level) -> Viewport.MSAA:
	return MSAA.get(int(settings(value).get("msaa", 4)), Viewport.MSAA_4X)


static func sun_shadow_mode(value: int = level) -> DirectionalLight3D.ShadowMode:
	match int(settings(value).get("sun_splits", 4)):
		1:
			return DirectionalLight3D.SHADOW_ORTHOGONAL
		2:
			return DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	return DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS


static func lamp_shadows(value: int = level) -> int:
	return int(settings(value).get("lamp_shadows", 8))


## The level a first start (or a settings file from before 画质) takes on this machine: the
## data's default, or its Steam Deck level on a Steam Deck.
static func device_default() -> int:
	if phone:
		var on_phone: int = from_storage(String(data().get("phone", {}).get("default", "")))
		if on_phone >= 0:
			return on_phone
	return default_for(RenderingServer.get_video_adapter_name(), OS.get_environment(String(data().get("steam_deck", {}).get("environment", "SteamDeck"))))


## device_default() for a given video adapter and the Steam Deck's environment variable (Steam
## sets it to "1" there). The system's name plays no part: only a Windows build ships, so a
## Deck runs it through Proton and the game sees "Windows" (DECISIONS「画质」).
static func default_for(adapter: String, deck_variable: String) -> int:
	var fallback: int = from_storage(String(data().get("default", "high")))
	if fallback < 0:
		fallback = Value.HIGH
	var deck: Dictionary = data().get("steam_deck", {})
	if deck.is_empty():
		return fallback
	var on_deck: bool = deck_variable == "1"
	for name: Variant in deck.get("adapters", []):
		if adapter.containsn(String(name)):
			on_deck = true
	var deck_level: int = from_storage(String(deck.get("level", "")))
	return deck_level if on_deck and deck_level >= 0 else fallback


## Sets the level: the whole renderer's part at once, a view's when it sees `revision` move.
static func apply(value: int) -> void:
	if not is_valid(value) or (value == level and revision > 0):
		return
	level = value
	revision += 1
	var values: Dictionary = settings(value)
	var filter: int = FILTERS.get(String(values.get("shadow_filter", "soft_low")), RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	RenderingServer.directional_soft_shadow_filter_set_quality(filter)
	RenderingServer.positional_soft_shadow_filter_set_quality(filter)
	RenderingServer.directional_shadow_atlas_set_size(int(values.get("sun_shadow_size", 4096)), bool(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/16_bits", true)))
	# Only a phone's levels set the 3D picture's scale; on the desktop the 分辨率 setting owns it.
	if values.has("scale_3d"):
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		if tree != null and tree.root != null:
			tree.root.scaling_3d_scale = scale_3d(value)
	# And only a phone's levels hold the frame rate.
	if values.has("max_fps"):
		Engine.max_fps = max_fps(value)


## The slow-frame hint (data `slow_hint`): below_fps, seconds, settle_seconds.
static func slow_hint() -> Dictionary:
	return data().get("slow_hint", {})


## The level whose slow-frame hint is still to be told at the level now chosen, or -1: on 高
## once ever, on 低 once a run (DECISIONS「画质」).
static func slow_hint_due() -> int:
	if level == Value.HIGH:
		return -1 if hint_told else Value.HIGH
	return -1 if low_hint_told else Value.LOW


## The hint of the level now chosen has been told.
static func note_slow_hint_told() -> void:
	if level == Value.HIGH:
		note_hint_told()
	else:
		low_hint_told = true


## The hint has been told: kept so it is never told again.
static func note_hint_told() -> void:
	hint_told = true
	if keep_hint_told.is_valid():
		keep_hint_told.call()
