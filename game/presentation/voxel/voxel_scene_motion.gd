class_name VoxelSceneMotion
extends Node3D

## Joint poses for the actions that need both hands to meet at a particular place.
## The map supplies the cast and the clock. Offsets here belong to the picture only.
const Person = preload("res://presentation/voxel/actors/voxel_person.gd")
const Pose = preload("res://presentation/voxel/actors/voxel_fight_pose.gd")
const UP := Vector3.UP

var focus := Vector3.INF
var size: float = 0.0
var impact: float = 0.0
var _view: WorldVoxelView
var _right: Vector3
var _front: Vector3
var _posed: Dictionary[StringName, Person] = {}
var _seen: Dictionary[StringName, bool] = {}
var _aside: Dictionary[StringName, Vector3] = {}
var _prop: Node3D
var _strip: Node3D
var _dust: Dictionary[WorldMapStaging.Run, bool] = {}


func sync(view: WorldVoxelView, stage: WorldMapStaging, delta: float) -> void:
	_view = view
	_right = view.camera.basis.x.normalized()
	_front = _right.cross(UP)
	focus = Vector3.INF
	size = 0.0
	impact = 0.0
	_seen.clear()
	var live: bool = stage.scene_live() and not view.staged and not view.placing()
	var held: WorldMapStaging.Run = stage.carried if live else null
	if live:
		var escape: WorldMapStaging.Run
		for run: WorldMapStaging.Run in stage.takes():
			if run.act == &"vault":
				escape = run
		_clear_way(held, stage, 0.0 if stage.paused() else delta)
		if held != null:
			_carry(held, escape, stage)
		for run: WorldMapStaging.Run in stage.takes():
			if run.elapsed < 0.0:
				continue
			match run.act:
				&"embrace":
					_embrace(run)
				&"warn":
					_warn(run)
				&"chase":
					_chase(run)
				&"slash", &"thrust":
					_strike(run)
		if escape != null:
			_fall(escape, stage)
		elif is_instance_valid(_strip):
			_strip.queue_free()
			_strip = null
	else:
		_aside.clear()
		_dust.clear()
		if is_instance_valid(_strip):
			_strip.queue_free()
			_strip = null
	if held == null and is_instance_valid(_prop):
		_prop.queue_free()
		_prop = null
	for id: StringName in _posed.keys():
		if _seen.has(id):
			continue
		var person: Person = _posed[id]
		if is_instance_valid(person) and not fighting(view, id):
			person.leave_pose(0.0)
			person.aim_share = 0.0
			if stage.pose(id) == WorldMapStaging.POSE_GUARD:
				person.take_guard(stage.weapon_of(id))
			else:
				person.stand_down()
		_posed.erase(id)


## A battle takes only its participants. Other witnesses must still release their poses.
static func fighting(view: WorldVoxelView, id: StringName) -> bool:
	if view.placed_at(id) != null:
		return true
	var map: WorldMapController = view.map
	if map.player_body != null and id == map.player_body.character_id:
		return map.session != null and map.session.combat_encounter_coordinator().has_active_encounter()
	var npc := map.find_resident_npc(id)
	return npc != null and npc.relationship.is_fighting()


func _pose(id: StringName, at: Vector3, face: Vector3, pose: Pose, weapon: String = "", aim: Vector3 = Vector3.INF, share: float = 1.0, hand: StringName = &"both") -> void:
	var actor: Node3D = _view.actors.get(id)
	if not is_instance_valid(actor) or actor.get_child_count() == 0:
		return
	var person := actor.get_child(0) as Person
	if person == null or not person.stone.is_empty() or person.limp > 0.0:
		return
	if _posed.get(id) != person or not person.fighting:
		person.take_guard(weapon)
		_posed[id] = person
	_seen[id] = true
	actor.position = at
	person.walking = false
	if not face.is_zero_approx():
		person.rotation.y = atan2(face.x, face.z)
	person.seize_pose(pose)
	person.aim = to_global(aim) if aim.is_finite() else Vector3.INF
	person.aim_share = share if aim.is_finite() else 0.0
	person.aim_with = hand
	person.show_pose()


func _item(id: StringName) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	var model := Node3D.new()
	node.add_child(model)
	if VoxelItemLook.build(model, VoxelItemLook.look(id)):
		model.position = -VoxelItemLook.bounds(model).get_center()
	return node


## Those immediately in front of a hand-off yield the picture. Look from either side.
func _clear_way(held: WorldMapStaging.Run, stage: WorldMapStaging, delta: float) -> void:
	if held != null and held.act == &"carry" and _view.actors.has(held.id):
		var centre: Vector3 = _view.actors[held.id].position
		for id: StringName in _view.actors:
			if id == held.id or id == _view.map.player_body.character_id:
				continue
			var offset: Vector3 = _view.actors[id].position - centre
			var x: float = offset.dot(_right)
			var z: float = offset.dot(_front)
			if z > 1.0 and z < 2.9 and absf(x) < 0.8:
				_aside[id] = _right * (1.46 - x) + _front * 0.22
			elif z > 0.0 and z < 1.0 and x < -0.7 and x > -2.5:
				_aside[id] = -_right * 1.05 - _front * 1.08
	var pursuing: bool = stage.takes().any(func(run: WorldMapStaging.Run) -> bool: return run.act in [&"chase", &"vault"])
	for id: StringName in _aside.keys():
		if not _view.actors.has(id):
			_aside.erase(id)
			continue
		if held == null and not pursuing:
			_aside[id] = _aside[id].move_toward(Vector3.ZERO, 3.0 * delta)
			if _aside[id].is_zero_approx():
				_aside.erase(id)
				continue
		_view.actors[id].position += _aside[id]
		if _view.actors[id].get_child_count() > 0:
			var person := _view.actors[id].get_child(0) as Person
			if person != null and (held != null or pursuing):
				person.walking = false
		if held != null:
			var centre_id: StringName = held.other_id if held.act == &"snatch" else held.id
			if _view.actors.has(centre_id):
				var at: Vector3 = _view.actors[id].position
				_pose(id, at, _view.actors[centre_id].position - at, Pose.named(&"rest"))


## Let the two silhouettes meet in profile. The lower figure leans in a beat later.
## Ease both back to their own feet before either starts their next walk.
func _embrace(run: WorldMapStaging.Run) -> void:
	if not _view.actors.has(run.id) or not _view.actors.has(run.other_id) or run.id == run.other_id:
		return
	var a: Vector3 = _view.actors[run.id].position
	var b: Vector3 = _view.actors[run.other_id].position
	var t: float = run.progress()
	var settle: float = smoothstep(0.01, 0.18, t) - smoothstep(0.84, 1.0, t)
	var close: float = smoothstep(0.13, 0.25, t) - smoothstep(0.76, 0.92, t)
	var answer: float = smoothstep(0.20, 0.37, t) - smoothstep(0.80, 0.96, t)
	var tremble: float = sin(t * 43.0) * close * (1.0 - smoothstep(0.34, 0.76, t))
	var across: Vector3 = _right if (b - a).dot(_right) >= 0.0 else -_right
	var centre: Vector3 = a.lerp(b, 0.62)
	var reach: Vector3 = across * (0.47 - 0.16 * close)
	var near: Vector3 = a.lerp(centre - reach, settle)
	var far: Vector3 = b.lerp(centre + reach + _front * 0.19, settle)
	var face: Vector3 = (b - a).normalized().lerp(across, settle)
	var hug: Pose = Pose.named(&"rest").copy()
	hug.hip.y = -0.29 * settle
	hug.lean = 0.14 * settle + 0.04 * close + 0.014 * tremble
	hug.head.x = 0.24 * settle
	hug.foot_lead.z = 0.19 * settle
	hug.foot_off.z = -0.30 * settle
	hug.heel_off = 1.05 * settle
	hug.lead = hug.lead.lerp(Vector3(-0.24 + 0.38 * close, -0.17, 0.92), settle)
	hug.off = hug.off.lerp(Vector3(0.24 - 0.38 * close, -0.38, 0.85), settle)
	hug.lead_elbow = Vector3(-1, -0.25, 0)
	hug.off_elbow = Vector3(1, -0.25, 0)
	var lean: Pose = Pose.named(&"rest").copy()
	lean.lean = 0.16 * answer + 0.02 * tremble
	lean.head.x = 0.08 * close
	lean.lead = lean.lead.lerp(Vector3(-0.26, -0.15, 0.94), answer)
	lean.off = lean.off.lerp(Vector3(0.26, -0.15, 0.94), answer)
	_pose(run.id, near, face, hug)
	_pose(run.other_id, far, -face, lean)
	focus = near.lerp(far, 0.5) + UP * 0.72
	size = 5.2 - 1.25 * smoothstep(0.0, 0.50, t) + 1.25 * smoothstep(0.79, 1.0, t)


func _warn(run: WorldMapStaging.Run) -> void:
	if not _view.actors.has(run.id) or not run.spot.is_finite():
		return
	var at: Vector3 = _view.actors[run.id].position
	var t: float = run.progress()
	var stop: float = smoothstep(0.04, 0.15, t) - smoothstep(0.61, 0.89, t)
	var body: Pose = Pose.named(&"rest").copy()
	body.head.x += 0.17 * stop
	body.turn -= 0.31 * stop
	body.lean += 0.105 * stop
	body.lead = body.lead.lerp(Vector3(-0.12, 0.12 + 0.11 * sin(t * 16.0), 0.90), stop)
	body.lead_elbow = Vector3(-0.23, -0.69, 0.0)
	_pose(run.id, at, VoxelMapGeometry.point(run.spot) - at, body)
	if focus.is_finite():
		focus = focus.lerp(at + UP * 0.92, 0.32)
		size = 5.5 - 0.65 * smoothstep(0.4, 1.0, t)


## Both wrists reach one moving point. The owner of the prop changes only visually.
func _carry(held: WorldMapStaging.Run, escape: WorldMapStaging.Run, stage: WorldMapStaging) -> void:
	var taking: bool = held.act == &"snatch"
	var giver: StringName = held.other_id if taking else held.id
	if not _view.actors.has(giver):
		return
	if not is_instance_valid(_prop):
		_prop = _item(held.action.item)
		_prop.scale = Vector3.ONE * 0.98
	var anchor: Vector3 = _view.actors[giver].position
	var r: Vector3 = _right
	var f: Vector3 = _front
	var bow: float = 0.0 if taking else 1.0 - smoothstep(0.0, 0.56, held.progress())
	var mark: Vector3 = anchor - r * 0.46 + f * 0.17 + UP * (0.86 - bow * 0.56)
	var white: Pose = Pose.named(&"rest").copy()
	white.lean = 0.08 + bow * 0.48
	white.hip.y = -0.03 - bow * 0.22
	white.foot_lead.z = 0.2
	white.head.x = 0.13 + 0.22 * bow
	focus = anchor + UP * 0.84 + r * 0.18 + f * 0.28
	size = 5.08
	if not taking:
		_prop.position = mark
		_prop.rotation = Vector3(0.08, 0.28, 0.0)
		_pose(giver, anchor, -r + f * 0.36, white, "", mark - UP * 0.08)
		if stage.shot_frame() == &"near":
			focus = focus.lerp(VoxelMapGeometry.point(_view.map.view_anchor(), 0.92), 0.68)
			size = 4.65
		return
	# Drop in, brace, hold the contact for three frames, pull away.
	var t: float = held.progress() * 1.86
	var land := anchor - r * 1.35 + f * 0.09
	var still := anchor - r * 2.09 + f * 0.39
	var face := r * 0.87 + f * 0.48
	var flight: float = clampf((t - 0.03) / 0.55, 0.0, 1.0)
	var close: float = smoothstep(0.50, 0.63, t)
	var away: float = smoothstep(0.71, 1.04, t)
	var take: float = smoothstep(0.72, 0.93, t)
	var pos := land - r * (1.0 - flight) * 3.62 - f * (1.0 - flight) * 0.69 + UP * (1.0 - flight * flight) * 2.88
	pos += (still - land) * away + UP * 0.22 * sin(PI * away)
	face = r.lerp(face, smoothstep(0.98, 1.74, t))
	var carry: Pose = Pose.named(&"rest").copy()
	carry.hip.y = -0.055
	carry.foot_lead.z = 0.18
	carry.foot_off.z = -0.17
	carry.lean = 0.04
	carry.turn = -0.28
	carry.head = Vector2(-0.04, -0.05)
	var black: Pose = Pose.mix(Pose.named(&"kick_wind"), Pose.named(&"palm"), close).copy()
	black.lean = 0.59 - 0.28 * close
	black.head.x = -0.18
	black.lead = Vector3(-0.16, -0.44, 0.89)
	black.foot_lead = Vector3(-0.21, 0.27 * (1.0 - close), 0.24)
	black.hip.y = -0.13 * close
	black.off = Vector3(0.5, 0.04, -0.86)
	black.foot_off = Vector3(0.18, 0.32 * (1.0 - close), -0.32)
	black = Pose.mix(black, carry, smoothstep(0.72, 1.19, t))
	var pull: float = smoothstep(0.70, 0.91, t)
	var recover: float = smoothstep(1.26, 1.8, t)
	white = Pose.mix(white, Pose.named(&"hauled"), pull)
	white = Pose.mix(white, Pose.named(&"stagger"), smoothstep(1.0, 1.36, t))
	white = Pose.mix(white, Pose.named(&"guard"), recover * 0.75).copy()
	white.lean += 0.075 * (pull - recover)
	var dist := -r * (0.33 * pull - 0.19 * recover)
	impact = smoothstep(0.48, 0.63, t) - smoothstep(0.74, 1.32, t)
	focus = anchor - r * (0.57 + 0.53 * smoothstep(0.73, 1.28, t)) + UP * 0.99
	focus += r * 0.062 * impact * sin((t - 0.58) * 64.0)
	size = 4.78 - impact - 0.49 * smoothstep(0.87, 1.86, t)
	_kick_up(held, land, 0.31)
	if escape != null and escape.spot.is_finite():
		var s: float = escape.progress() * 2.36
		var step: float = clampf((s - 0.14) / 0.45, 0.0, 1.0)
		var leap: float = clampf((s - 0.64) / 0.53, 0.0, 1.0)
		var edge := VoxelMapGeometry.point(escape.spot, 0.02)
		face = face.rotated(UP, -2.94 * smoothstep(0.0, 0.28, s))
		pos = still.lerp(edge, step) + UP * 4.0 * step * (1.0 - step)
		pos += (-r * 3.1 - f * 1.3) * leap + UP * (6.2 * leap - 2.3 * leap * leap)
		black = Pose.mix(carry, Pose.named(&"kick_wind"), 0.88 * maxf(sin(PI * step), sin(leap * 2.1))).copy()
		black.hip.y -= 0.18 * (1.0 - smoothstep(0.0, 0.28, s))
		black.lean += 0.25
		white.head.x = -0.3 * smoothstep(0.23, 0.88, s)
		_kick_up(escape, edge, 0.25)
		if s >= 1.12 and _view.actors.has(held.id):
			_view.actors[held.id].hide()
			_prop.hide()
	elif not stage.takes().has(held):
		focus = still + UP * 1.01 + r * 0.3
		size = 3.84
	var hands: Vector3 = pos + face.normalized() * 0.445 + UP * (0.91 + black.hip.y)
	var chest: Vector3 = mark.lerp(hands, take) + UP * 0.14 * sin(PI * take)
	_prop.position = chest
	_prop.rotation = Vector3(0.08, lerp_angle(0.28, atan2(face.x, face.z) - 0.53, take), -0.18 * sin(take * PI))
	_pose(giver, anchor + dist, -r + f * 0.36, white, "", chest - UP * 0.08, 1.0 - smoothstep(0.02, 0.54, take))
	_pose(held.id, pos, face, black, "", chest - UP * 0.08, maxf(close, take), &"hand" if take < 0.64 else &"both")


func _fall(run: WorldMapStaging.Run, stage: WorldMapStaging) -> void:
	if not run.spot.is_finite():
		return
	var edge := VoxelMapGeometry.point(run.spot, 0.02)
	var t: float = run.progress() * 2.36
	var follow: float = smoothstep(0.1, 0.93, t)
	focus = edge + UP * (1.17 + 0.78 * sin(follow * PI) - 0.85 * smoothstep(1.20, 2.18, t))
	focus += _right * (1.6 * (1.0 - follow) + 0.76 * smoothstep(1.58, 2.36, t))
	size = 4.0 + 1.03 * sin(follow * PI) + 0.68 * smoothstep(0.52, 0.92, t)
	var placed: Node3D = _view.objects.get(stage.suspended_item)
	if t < 0.48 or not is_instance_valid(placed):
		if is_instance_valid(_strip):
			_strip.hide()
		return
	if not is_instance_valid(_strip):
		_strip = _item(run.action.item)
	var ease: float = clampf((t - 0.48) / 1.48, 0.0, 1.0)
	var beat := ease * PI
	_strip.position = (edge + UP * 0.65 + _right * 0.11).lerp(placed.position + UP * 0.04, ease)
	_strip.position += (UP * 0.78 + _right * 0.35 * sin(3.0 * beat) + _front * 0.34) * sin(beat)
	_strip.rotation = Vector3(-1.57 + 0.78 * sin(4.0 * beat + 0.48) * (1.0 - smoothstep(0.83, 1.0, ease)), 0.6 + beat * 2.0, 0.42 * sin(beat * 3.0))
	_strip.scale = Vector3.ONE * lerpf(1.17, 1.01, ease * ease)


func _chase(run: WorldMapStaging.Run) -> void:
	if not run.spot.is_finite() or not run.from.is_finite():
		return
	var t: float = run.progress() * 2.7
	var next: bool = run.index > 0
	var start: Vector3 = VoxelMapGeometry.point(run.from, 0.02) + _aside.get(run.id, Vector3.ZERO)
	var edge: Vector3 = VoxelMapGeometry.point(run.spot, 0.02)
	var way: Vector3 = (edge - start).normalized()
	if way.is_zero_approx():
		way = -_right
	var x: float = clampf((t - (0.79 if next else 0.49)) / (1.78 if next else 1.46), 0.0, 1.0)
	var d := x * (0.78 + 0.22 * x)
	# All run along the same way out. A follower joins the lead's track before
	# the bend instead of continuing its own diagonal through the far wall.
	var out := way
	if next:
		for lead: WorldMapStaging.Run in _view.map.staging.takes():
			if lead.act == &"chase" and lead.index == 0 and lead.spot == run.spot:
				out = (edge - VoxelMapGeometry.point(lead.from, 0.02)).normalized()
				break
	var pos := start.lerp(edge + out * 5.55 + _front * 0.33, d)
	if next:
		pos -= _front * sin(PI * d) * 1.22
		way = way.lerp(out, smoothstep(0.0, 0.5, d))
	var step := x * (4.75 if next else 4.0) * TAU
	var swing := sin(step)
	pos += UP * 0.096 * absf(swing)
	var sprint: float = smoothstep(0.0, 0.18, x)
	var body: Pose = Pose.mix(Pose.named(&"rest"), Pose.named(&"guard"), smoothstep(0.0, 0.25, t)).copy()
	body.lean = 0.035 + 0.27 * sprint
	body.hip.y = -0.058 - 0.05 * sprint
	body.foot_lead = Vector3(-0.14, sprint * maxf(0.0, cos(step)) * 0.22, 0.29 * sprint * swing)
	body.foot_off = Vector3(0.14, sprint * maxf(0.0, -cos(step)) * 0.22, -0.29 * sprint * swing)
	body.heel_lead = sprint * (0.28 - 0.24 * swing)
	body.heel_off = sprint * (0.28 + 0.24 * swing)
	body.off = Vector3(0.3, -0.58, 0.57 * sprint * swing)
	body.blade = Pose.along(Vector3(-0.29, 0.29 + sin(t * 13.0) * 0.07 + 0.39 * (1.0 - sprint), 0.86), Vector3.RIGHT)
	body.lead = Vector3(-0.11, -0.56, 0.68)
	_pose(run.id, pos, way, body, _view.map.staging.weapon_of(run.id))
	_kick_up(run, start, 0.22 if not next else 0.33)
	if not next:
		var chase: float = smoothstep(0.64, 2.22, t)
		focus = start.lerp(edge, 0.22 + 0.4 * chase) + UP * 0.84 + _front * 0.48
		size = 5.12 + chase * 0.33


func _strike(run: WorldMapStaging.Run) -> void:
	if not _view.actors.has(run.id) or run.progress() >= 1.0:
		return
	var t: float = run.progress()
	var at: Vector3 = _view.actors[run.id].position
	var way := Vector3.ZERO
	if run.spot.is_finite():
		way = (VoxelMapGeometry.point(run.spot, at.y) - at).normalized()
	var stroke: String = "chop" if run.act == &"slash" else "plunge"
	var guard: Pose = Pose.named(&"guard")
	var body: Pose = Pose.mix(guard, Pose.named(stroke + "_wind"), smoothstep(0.0, 0.33, t))
	body = Pose.mix(body, Pose.named(stroke), smoothstep(0.36, 0.52, t))
	body = Pose.mix(body, Pose.named(stroke + "_through"), smoothstep(0.57, 0.72, t))
	body = Pose.mix(body, guard, smoothstep(0.73, 1.0, t))
	var aim := Vector3.INF
	var contact: float = smoothstep(0.39, 0.50, t) - smoothstep(0.56, 0.70, t)
	if run.spot.is_finite() and _view.map.landmark_areas.has(run.action.place):
		# Spring off the floor and fall back to the very same footprint. A raised
		# target is out of reach of a cut made with both feet on the ground.
		var look: Dictionary = SceneStage.part("strike")
		aim = VoxelMapGeometry.point(run.spot, float(look["height"]))
		var land := aim - way * float(look["gap"])
		land.y = at.y
		var lunge: float = smoothstep(0.10, 0.49, t) - smoothstep(0.58, 0.96, t)
		var flight: float = clampf((t - 0.1) / 0.86, 0.0, 1.0)
		at = at.lerp(land, lunge) + UP * (aim.y - 0.85) * 4.0 * flight * (1.0 - flight)
		focus = at.lerp(aim, 0.52) + UP * 0.46
		size = 5.45 - 1.1 * contact
	_pose(run.id, at, way, body, "sword", aim, contact, &"blade")
	impact = smoothstep(0.44, 0.52, t) - smoothstep(0.57, 0.79, t)


## Grit jumps at the footfall. Never start a burst when a line is skipped.
func _kick_up(run: WorldMapStaging.Run, at: Vector3, when: float) -> void:
	if _dust.has(run) or run.progress() < when or run.progress() >= 1.0:
		return
	_dust[run] = true
	if not GraphicsQuality.stage_lights():
		return
	var dust := CPUParticles3D.new()
	dust.amount = 14
	dust.lifetime = 0.48
	dust.explosiveness = 1.0
	dust.one_shot = true
	dust.direction = UP
	dust.spread = 68.0
	dust.initial_velocity_min = 1.3
	dust.initial_velocity_max = 3.8
	dust.gravity = -UP * 12.0
	dust.scale_amount_min = 0.36
	dust.scale_amount_max = 1.0
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.073
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("d39763")
	mesh.material = mat
	dust.mesh = mesh
	dust.position = at
	dust.finished.connect(dust.queue_free)
	add_child(dust)
	dust.emitting = true
