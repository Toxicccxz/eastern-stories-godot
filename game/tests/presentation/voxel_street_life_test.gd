extends RefCounted

## The crowd is drawn over the real market. It must leave the real people's actions,
## the player's path and the world's random stream alone.
const City = preload("res://tests/runtime/city_doors_test.gd")
const Street = preload("res://presentation/voxel/voxel_street_life.gd")
var assertions: int = 0
var failures: Array[String] = []


func _check(ok: bool, note: String) -> void:
	assertions += 1
	if not ok:
		failures.append(note)


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_check_prompt()
	TestDay.use()
	var city := City.new()
	var session: WorldSessionController = await city._session(tree, 11293)
	session.wait_until_phase([&"noon"])
	var map: WorldMapController = await city._enter(tree, session, &"city.bridge", &"city.bridge.vendor.1")
	var view: WorldVoxelView = map.get_node("MapView")
	var street: Street = view._street_life
	_check(street != null and street.is_visible_in_tree(), "the market opens in the normal map view")
	if street != null:
		_check(street in view.occlusion.roots and street.find_children("*", "CollisionObject2D", true, false).is_empty(), "the player's opening cuts through the crowd, which has no blocking bodies")
		_check(street.act.lamp in view.lighting.lamps and street.act.lamp.is_visible_in_tree(), "the stage light shares the map's lamp budget")
		_check(street.act.sound.bus == AudioBuses.AMBIENCE, "drum respects the ambience volume")
		var player: Vector2 = map.player_body.global_position
		var source: WorldInteractionRandomSource = map.world_interaction_random_source()
		var before: RandomStreamSnapshot = source.capture_random_state()
		_reactions(street, map)
		_late_arrival(street)
		_juggle(street)
		_check(before.state == source.capture_random_state().state and map.player_body.global_position == player, "no gameplay draws or change of position")
		session.wait_until_phase([&"midnight"])
		view._process(0.1)
		_check(not street.visible and not street.act.sound.playing and not street.act.lamp.is_visible_in_tree(), "the fair packs up after the night market")
	session.free()
	await tree.process_frame
	TestDay.restore()
	return {"assertions": assertions, "failures": failures}


func _check_prompt() -> void:
	var spots: Dictionary[WorldFocusMarker.Place, Vector2] = {
		WorldFocusMarker.Place.BELOW: Vector2(80, 80),
		WorldFocusMarker.Place.SIDE: Vector2(128, 48),
		WorldFocusMarker.Place.LEFT: Vector2(16, 48),
	}
	var avoid: Array[Rect2] = [Rect2(78, 72, 50, 45)]
	var extent := Vector2(40, 20)
	var view := Rect2(0, 0, 256, 180)
	var act := Rect2(116, 25, 88, 59)
	_check(WorldFocusMarker._choose_place(spots, extent, view, avoid, act) == WorldFocusMarker.Place.LEFT, "leave both act and player clear")
	_check(WorldFocusMarker._choose_place(spots, extent, view, avoid, view) == WorldFocusMarker.Place.SIDE, "protect the player first in a crowd")
	var line := Rect2(120, 72, 68, 18)
	var moved: Vector2 = WorldSpeechBubbles._clear_show(line, view, Rect2(), avoid[0], [act])
	_check(moved.y >= 0 and moved.y + line.size.y < act.position.y, "a passer's bubble clears the juggler and player together")
	var card := Rect2(0, 0, 190, 22)
	moved = WorldSpeechBubbles._clear_show(line, view, card, avoid[0], [act])
	_check(moved.y > card.end.y and moved.y + line.size.y < avoid[0].position.y, "keep the player's opening when the card leaves no room over the act")
	line.position = Vector2(190, 100)
	_check(WorldSpeechBubbles._clear_show(line, view, card, avoid[0], [act]) == line.position, "a clear line stays over its speaker")


func _reactions(street: Street, map: WorldMapController) -> void:
	var far := PackedVector3Array([street.feeding + Vector3.RIGHT * 12.0])
	var heading: float = street.child.rotation.y
	var clear: bool = true
	var flight_seen: bool = false
	for i: int in 210:
		street.animate(1.0/30, far, 0.2, false)
		var at: Vector3 = street.hawker.position
		clear = clear and map.static_nodes().walkable_tile(Vector2(at.x, at.z)*VoxelMapGeometry.UNIT)
		if street.flight > 0.0:
			flight_seen = true
			if street.flight > 0.8:
				break
	_check(clear and flight_seen, "the hawker walks the clear lane and flushes the pigeons")
	_check(street.birds[0].position.y > 1.0 and absf(angle_difference(heading, street.child.rotation.y)) > 0.5, "birds climb, child turns")
	var visitor := PackedVector3Array([street.feeding])
	for i: int in 160:
		street.animate(1.0/30, visitor, 0.0, false)
	_check(street.birds[0].position.y > 1.0, "no landing on a visitor")
	for i: int in 420:
		street.animate(1.0/30, far, 0.0, false)
		if street.flight < 0.0:
			break
	_check(street.flight < 0.0 and street.birds[0].position.y < 0.2, "the birds settle when the lane is clear")
	street.animate(0.05, visitor, 0.0, false)
	_check(street.flight > 0.0, "a visitor can also flush the birds")


func _late_arrival(street: Street) -> void:
	# Let the birds begin landing without the hawker. Walk under them only when
	# they have committed to the descent, then stay for longer than a full lap.
	street.hawker.position = street.feeding + Vector3.RIGHT * 12.0
	var clear := PackedVector3Array()
	var visitor := PackedVector3Array([street.feeding])
	for i: int in 90:
		street._flock(1.0/30, clear)
	_check(street.flight > 3.0, "already on final approach")
	var airborne: bool = true
	var smooth: bool = true
	for i: int in 200:
		var before: Vector3 = street.birds[0].position
		street._flock(1.0/30, visitor)
		smooth = smooth and before.distance_to(street.birds[0].position) < 0.35
		for bird: Node3D in street.birds:
			airborne = airborne and bird.position.y > 1.0
	_check(airborne and smooth, "a late visitor sends them back into a smooth bank without touching down")
	for i: int in 210:
		street._flock(1.0/30, clear)
		if street.flight < 0.0:
			break
	_check(street.flight < 0.0 and street.birds[0].position.y < 0.2, "safe to land again after the late visitor leaves")


func _juggle(street: Street) -> void:
	var act := street.act
	for i: int in 150:
		act.advance(1.0/30, act.position, true)
	_check(not act.sound.playing and act.rest > 0, "the players yield to the resident's show")
	_check(act.juggler.position.length() > 0.9, "the juggler makes room for someone on the rug")
	var end: Vector3 = act.balls[0].position
	for i: int in 160:
		act.advance(1.0/30, act.position, true)
	_check(end.is_equal_approx(act.balls[0].position), "the balls stay in hand through the show")
	act.advance(0.1, act.position, false)
	_check(act.beat == 0.0 and act.sound.playing, "the opening stroke and the release share a beat")
	act.advance(1.22*act.seconds, act.position + Vector3.RIGHT * 12.0, false)
	_check(not act.sound.playing, "no drum outside earshot")
	_check(act.balls[0].position.y > 2.5, "the first ball rises over the performer's head")
	act.advance(1.30*act.seconds, act.position, false)
	_check(act.balls[0].position.distance_to(act.hands[0].position) < 0.21, "caught in the opposite hand")
	act.advance(0.01, act.position, true)
	_check(not act.sound.playing, "the NPC's opening line silences the drum immediately")
