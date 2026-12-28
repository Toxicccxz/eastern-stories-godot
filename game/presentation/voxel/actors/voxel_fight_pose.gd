class_name VoxelFightPose
extends RefCounted

## 打斗动作 (DECISIONS「打斗动作」): one moment of a fighter's whole body, said by where its hands, its
## feet and its blade are rather than by the turn of each limb (VoxelPerson.show_pose() bends the
## elbows and the knees to reach them). The poses are data/common/fight_poses.json's, by name. In the
## figure's own space: +z the way it faces, its right hand (the leading one) at -x; a figure that
## leads with its left mirrors it. Presentation only.

## The hands, from their shoulders, in arm's lengths (1: the arm straight).
var lead := Vector3(0, -1, 0)
var off := Vector3(0, -1, 0)
## Which way each elbow points.
var lead_elbow := Vector3(-0.5, -0.5, -0.7)
var off_elbow := Vector3(0.5, -0.5, -0.7)
## The blade: +z along it, from the hand.
var blade := Quaternion.IDENTITY
## Off-hand choreography: wind (-1) to strike (+1), and how firmly it blocks.
var support := Vector2.ZERO
## The body over the hips: forward, turned (toward its left positive), to the side.
var lean: float = 0.0
var turn: float = 0.0
var side: float = 0.0
## The hips off their place at rest (y below 0: sunk).
var hip := Vector3.ZERO
## The feet on the ground (the leading hand's side, the other), and how far each heel is up (radians).
var foot_lead := Vector3(-0.17, 0, 0)
var foot_off := Vector3(0.17, 0, 0)
var heel_lead: float = 0.0
var heel_off: float = 0.0
## The head: how surely it keeps facing the other over a turned body (0..1), and its own nod (down) and
## turn (radians).
var look: float = 1.0
var head := Vector2.ZERO
## The other hand on the shaft of what the leading one holds (0 not .. 1), `pin_at` along it from there.
var pin: float = 0.0
var pin_at: float = 0.0
## A whip's lash: where its end is (the figure's space, units; the ground at 0), and which way it bends
## before that end.
var lash := Vector3(-0.3, 0.05, 0.75)
var lash_bow := Vector3(0, 0.1, -0.3)

const FIELDS: Array[StringName] = [&"lead", &"off", &"lead_elbow", &"off_elbow", &"blade", &"support", &"lean", &"turn", &"side", &"hip", &"foot_lead", &"foot_off", &"heel_lead", &"heel_off", &"look", &"head", &"pin", &"pin_at", &"lash", &"lash_bow"]
const DATA_PATH: String = "res://data/common/fight_poses.json"
static var _data: Dictionary = {}
static var _arms: Dictionary[String, Dictionary] = {}
static var _named: Dictionary[StringName, VoxelFightPose] = {}


## fight_poses.json, read once.
static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		_data = parsed if parsed is Dictionary else {}
	return _data


## A block of fight_poses.json (`arms`, `cuts`, `parries`, `tempo`, `acts`, `lies`).
static func block(key: String) -> Dictionary:
	var own: Variant = data().get(key, {})
	return own if own is Dictionary else {}


## How one fights with `kind` (VoxelPerson.fights_with()); one that fights `as` another has that one's, and its own
## over it.
static func arms(kind: String) -> Dictionary:
	if not _arms.has(kind):
		var own: Variant = block("arms").get(kind)
		var all: Dictionary = own if own is Dictionary else {}
		if all.has("as"):
			all = all.merged(arms(String(all["as"])))
		_arms[kind] = all
	return _arms[kind]


## The moments of what one does alone (`acts`): each [share of its time, the pose, how it comes there], or
## [share] alone: held until then. [] when there is no such act.
static func act(name: String) -> Array:
	var own: Variant = block("acts").get(name, [])
	return own if own is Array else []


## The pose called `name` (shared: mix() it, never write to it).
static func named(name: StringName) -> VoxelFightPose:
	if not _named.has(name):
		var poses: Dictionary = data().get("poses", {})
		_named[name] = _read(poses.get(String(name), poses.get("guard", {})))
	return _named[name]


static func _read(entry: Dictionary) -> VoxelFightPose:
	var pose := VoxelFightPose.new()
	pose.lead = _place(entry, "lead", pose.lead)
	pose.off = _place(entry, "off", pose.off)
	pose.lead_elbow = _place(entry, "lead_elbow", pose.lead_elbow)
	pose.off_elbow = _place(entry, "off_elbow", pose.off_elbow)
	pose.blade = along(_place(entry, "blade", Vector3(0, 0, 1)), _place(entry, "roll", Vector3(1, 0, 0)))
	var body: Array = entry.get("body", [0.0, 0.0, 0.0])
	pose.lean = body[0]
	pose.turn = body[1]
	pose.side = body[2]
	pose.hip = _place(entry, "hip", Vector3.ZERO)
	pose.foot_lead = _place(entry, "foot_lead", pose.foot_lead)
	pose.foot_off = _place(entry, "foot_off", pose.foot_off)
	var heels: Array = entry.get("heels", [0.0, 0.0])
	pose.heel_lead = heels[0]
	pose.heel_off = heels[1]
	pose.look = entry.get("look", 1.0)
	var nod: Array = entry.get("head", [0.0, 0.0])
	pose.head = Vector2(nod[0], nod[1])
	pose.pin = 1.0 if entry.has("both") else 0.0
	pose.pin_at = entry.get("both", 0.0)
	pose.lash = _place(entry, "lash", pose.lash)
	pose.lash_bow = _place(entry, "lash_bow", pose.lash_bow)
	return pose


static func _place(entry: Dictionary, key: String, otherwise: Vector3) -> Vector3:
	var at: Array = entry.get(key, [])
	return Vector3(at[0], at[1], at[2]) if at.size() == 3 else otherwise


## A blade pointing along `way`, its flat's side as near `across` as that allows.
static func along(way: Vector3, across: Vector3) -> Quaternion:
	var z: Vector3 = way.normalized()
	var x: Vector3 = across - z * across.dot(z)
	if x.length_squared() < 0.0001:
		x = Vector3.UP.cross(z)
	x = x.normalized()
	return Basis(x, z.cross(x), z).get_rotation_quaternion()


## The same stance with the hands' and the feet's parts changed over: one that leads with the other hand
## stands in it as this one does.
func swapped() -> VoxelFightPose:
	var over := Vector3(-1, 1, 1)
	var pose: VoxelFightPose = copy()
	pose.lead = off*over
	pose.off = lead*over
	pose.lead_elbow = off_elbow*over
	pose.off_elbow = lead_elbow*over
	pose.turn = -turn
	pose.side = -side
	pose.hip = hip*over
	pose.foot_lead = foot_off*over
	pose.foot_off = foot_lead*over
	pose.heel_lead = heel_off
	pose.heel_off = heel_lead
	pose.head = Vector2(head.x, -head.y)
	return pose


## This stance with what the hands do in `other`.
func holding_as(other: VoxelFightPose) -> VoxelFightPose:
	var pose: VoxelFightPose = copy()
	pose.lead = other.lead
	pose.off = other.off
	pose.lead_elbow = other.lead_elbow
	pose.off_elbow = other.off_elbow
	pose.blade = other.blade
	pose.support = other.support
	pose.pin = other.pin
	pose.pin_at = other.pin_at
	return pose


## This stance brought down (`by` 0..1) to strike at something low: the knees bent, the back bowed, the eyes on
## it.
func lowered(by: float) -> VoxelFightPose:
	if by <= 0.0:
		return self
	var pose: VoxelFightPose = copy()
	pose.hip += Vector3(0, -0.24, -0.05)*by
	pose.lean += 0.6*by
	pose.head += Vector2(-0.15*by, 0)
	return pose


## This stance on a horse: the seat in the saddle, the legs down its sides.
func astride() -> VoxelFightPose:
	var pose: VoxelFightPose = copy()
	pose.hip = Vector3.ZERO
	pose.foot_lead = Vector3(-0.4, 0.13, 0.05)
	pose.foot_off = Vector3(0.4, 0.13, 0.05)
	pose.heel_lead = -0.15
	pose.heel_off = -0.15
	return pose


## Named poses are shared, including by enemies using the same move.
func supported(swing: float, block: float = 0.0) -> VoxelFightPose:
	var held := copy()
	held.support = Vector2(swing, block)
	return held


func copy() -> VoxelFightPose:
	var pose := VoxelFightPose.new()
	for property: StringName in FIELDS:
		pose.set(property, get(property))
	return pose


## `share` of the way from `a` to `b`: the hands on an arc about their shoulders.
static func mix(a: VoxelFightPose, b: VoxelFightPose, share: float) -> VoxelFightPose:
	if share <= 0.0:
		return a
	if share >= 1.0:
		return b
	var pose := VoxelFightPose.new()
	pose.lead = _swing(a.lead, b.lead, share)
	pose.off = _swing(a.off, b.off, share)
	pose.lead_elbow = a.lead_elbow.lerp(b.lead_elbow, share)
	pose.off_elbow = a.off_elbow.lerp(b.off_elbow, share)
	pose.blade = a.blade.slerp(b.blade, share)
	pose.support = a.support.lerp(b.support, share)
	pose.lean = lerpf(a.lean, b.lean, share)
	pose.turn = lerpf(a.turn, b.turn, share)
	pose.side = lerpf(a.side, b.side, share)
	pose.hip = a.hip.lerp(b.hip, share)
	pose.foot_lead = a.foot_lead.lerp(b.foot_lead, share)
	pose.foot_off = a.foot_off.lerp(b.foot_off, share)
	pose.heel_lead = lerpf(a.heel_lead, b.heel_lead, share)
	pose.heel_off = lerpf(a.heel_off, b.heel_off, share)
	pose.look = lerpf(a.look, b.look, share)
	pose.head = a.head.lerp(b.head, share)
	pose.pin = lerpf(a.pin, b.pin, share)
	pose.pin_at = b.pin_at if a.pin == 0.0 else a.pin_at if b.pin == 0.0 else lerpf(a.pin_at, b.pin_at, share)
	pose.lash = a.lash.lerp(b.lash, share)
	pose.lash_bow = a.lash_bow.lerp(b.lash_bow, share)
	return pose


static func _swing(a: Vector3, b: Vector3, share: float) -> Vector3:
	if a.length_squared() < 0.0001 or b.length_squared() < 0.0001 or a.normalized().dot(b.normalized()) < -0.98:
		return a.lerp(b, share)
	return a.slerp(b, share)
