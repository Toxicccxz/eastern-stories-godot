class_name VoxelBeastPose
extends RefCounted

## 打斗动作 (DECISIONS「打斗动作」): one moment of a beast in a fight, whatever its shape (VoxelBeast): each
## shape shows of it what it has. The poses are data/common/fight_poses.json's `beasts`, by name. Presentation
## only.

## The head: thrown out before it (1) or drawn back (below 0), and nodding (radians, down); the mouth open (0..1).
var head: float = 0.0
var nod: float = 0.0
var gape: float = 0.0
## The forelegs reaching out before it (1) or gathered (below 0); the hind legs thrown out behind (1) or
## gathered; one forepaw raised before it (radians).
var fore: float = 0.0
var hind: float = 0.0
var paw: float = 0.0
## The whole of it: the nose down (radians; below 0 up), sunk toward the ground (a share of its height),
## turned about (radians); how far it leaves off swaying as it does by itself (0..1).
var pitch: float = 0.0
var sunk: float = 0.0
var turn: float = 0.0
var still: float = 0.0

const FIELDS: Array[StringName] = [&"head", &"nod", &"gape", &"fore", &"hind", &"paw", &"pitch", &"sunk", &"turn", &"still"]
static var _named: Dictionary[StringName, VoxelBeastPose] = {}


## The pose called `name` (shared: mix() it, never write to it).
static func named(name: StringName) -> VoxelBeastPose:
	if not _named.has(name):
		var beasts: Dictionary = VoxelFightPose.data().get("beasts", {})
		var entry: Dictionary = (beasts.get("poses", {}).get(String(name), {}) as Dictionary).merged({"still": 0.0 if name == &"rest" else 1.0})
		var pose := VoxelBeastPose.new()
		for field: StringName in FIELDS:
			pose.set(field, float(entry.get(String(field), 0.0)))
		_named[name] = pose
	return _named[name]


## `share` of the way from `a` to `b`.
static func mix(a: VoxelBeastPose, b: VoxelBeastPose, share: float) -> VoxelBeastPose:
	if share <= 0.0:
		return a
	if share >= 1.0:
		return b
	var pose := VoxelBeastPose.new()
	for field: StringName in FIELDS:
		pose.set(field, lerpf(a.get(field), b.get(field), share))
	return pose
