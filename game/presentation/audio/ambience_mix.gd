class_name AmbienceMix
extends RefCounted

## 环境声 (DECISIONS「环境声」): what AmbienceRules wants heard — the loops (each a sound at a
## loudness, through the walls or not) and the now-and-then sounds that may drop in.

## Loop key (sound id, "~" after it when heard through the walls) → loudness in dB.
var layers: Dictionary[StringName, float] = {}
## Each {"sound": StringName, "every": Vector2 (seconds, min–max), "db": float}.
var sprinkles: Array[Dictionary] = []
var fade_seconds: float = 2.0


const MUFFLED_MARK: String = "~"


## The loop key for `sound`, through the walls or not.
static func key(sound: StringName, muffled: bool) -> StringName:
	return StringName(String(sound) + MUFFLED_MARK) if muffled else sound


static func is_muffled(layer_key: StringName) -> bool:
	return String(layer_key).ends_with(MUFFLED_MARK)


static func sound_of(layer_key: StringName) -> StringName:
	return StringName(String(layer_key).trim_suffix(MUFFLED_MARK))


## Adds `sound` at `db`; heard twice, the louder wins.
func add(sound: StringName, db: float, muffled: bool = false) -> void:
	var layer_key: StringName = key(sound, muffled)
	layers[layer_key] = maxf(db, layers.get(layer_key, -INF))


## Every loop `db` louder (negative: quieter).
func shift(db: float) -> void:
	for layer_key: StringName in layers.keys():
		layers[layer_key] += db
	for sprinkle: Dictionary in sprinkles:
		sprinkle["db"] = float(sprinkle["db"]) + db
