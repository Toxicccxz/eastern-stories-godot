class_name SceneStage
extends RefCounted

## 过场动作 (过场演出 B; DECISIONS「过场动作」): scene_stage.json — how long each of a scene's
## actions (SceneCue.WORDS) takes, how fast a staged walk goes, how a shot frames. Read once; the
## map's staging times the actions by it and the view frames and draws by it.

const DATA_PATH: String = "res://data/common/scene_stage.json"
const STORY_FX_PATH: String = "res://data/common/story_fx.json"

static var _data: Dictionary = {}
static var _fx: Array[String] = []


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		_data = parsed if parsed is Dictionary else {}
	return _data


## One of the file's records ("flight", "shots", "emerge", "dissolve").
static func part(key: String) -> Dictionary:
	var value: Variant = data().get(key, {})
	return value if value is Dictionary else {}


## Whether a scene's actions are shown at all (the feel's scene_action_ms).
static func on() -> bool:
	return GameContent.catalog().pacing().feel.scene_action_seconds() > 0.0


## Seconds the action `word` takes now (its share of the feel's scene_action_ms); 0: not shown.
static func seconds(word: StringName) -> float:
	return GameContent.catalog().pacing().feel.scene_action_seconds() * float(part("seconds").get(String(word), 1.0))


## Pixels a second a staged walk goes.
static func walk_speed() -> float:
	return maxf(1.0, float(data().get("walk_speed", 100.0)))


static func step_back_px() -> float:
	return float(data().get("step_back_px", 30.0))


## The map direction that runs across the screen (unit): one turned along it is seen from the side.
static func profile() -> Vector2:
	var raw: Variant = data().get("profile", [1, -1])
	var across: Vector2 = Vector2(float(raw[0]), float(raw[1])) if raw is Array and (raw as Array).size() == 2 else Vector2(1, -1)
	return across.normalized() if across != Vector2.ZERO else Vector2(1, -1).normalized()


## Pixels a stumble lurches (half a step).
static func stumble_px() -> float:
	return float(part("stumble").get("px", 16.0))


## A stumble's times, in shares of the whole (0..1), in order: when it begins, when its feet go,
## when they have come to where it ends, when it starts to straighten.
static func stumble_times() -> Array[float]:
	var record: Dictionary = part("stumble")
	var begins: float = clampf(float(record.get("lag", 0.3)), 0.0, 0.9)
	var goes: float = clampf(begins + float(record.get("teeter", 0.0)), begins, 0.95)
	var there: float = clampf(goes + float(record.get("step", 0.3)), goes + 0.01, 0.98)
	var back: float = clampf(float(record.get("back", 0.72)), there, 0.99)
	return [begins, goes, there, back]


## Little hops on a stumble's way.
static func stumble_hops() -> int:
	return maxi(0, int(part("stumble").get("hops", 0)))


## How `word` (emerge, dissolve) is shown `as` a look: the word's record, with its `looks` entry
## `look` laid over it (&"": the plain one; an unknown one too).
static func look_of(word: String, look: StringName = &"") -> Dictionary:
	var plain: Dictionary = part(word)
	var looks: Variant = plain.get("looks", {})
	if look.is_empty() or not looks is Dictionary or not (looks as Dictionary).get(String(look)) is Dictionary:
		return plain
	var merged: Dictionary = plain.duplicate()
	merged.merge((looks as Dictionary)[String(look)], true)
	return merged


## The looks `word` may be shown `as`.
static func looks_of(word: String) -> Array[String]:
	var names: Array[String] = []
	var looks: Variant = part(word).get("looks", {})
	if looks is Dictionary:
		for name: Variant in looks:
			if not String(name).begins_with("_"):
				names.append(String(name))
	return names


## The scenes of story_fx.json by name (a step's `fx` is one of them).
static func fx_names() -> Array[String]:
	if _fx.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORY_FX_PATH))
		var scenes: Variant = parsed.get("scenes", {}) if parsed is Dictionary else {}
		if scenes is Dictionary:
			for name: Variant in scenes:
				_fx.append(String(name))
	return _fx
