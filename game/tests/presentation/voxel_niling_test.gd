extends RefCounted

## In the black crown, the whole road stays accessible. A change of story
## can put out a fire without adding or moving a single blocked furnishing.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Still := preload("res://tests/runtime/snow_south_road_test.gd")
const Imperial := preload("res://tests/presentation/voxel_imperial_test.gd")
const Brocade := preload("res://presentation/voxel/props/voxel_brocade.gd")
const SETTLED := "余孽有了去处"
const SEIZED := "余孽交了官府"
const HIRED := "招安了余孽"
var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	var session := Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	var state: CharacterState = session.player_runtime().state
	var checks := Imperial.new()
	for entry: Array in [[&"niling.winch",&"niling.winch.rope_arrival"],[&"niling.gatehouse",&"niling.gatehouse.path_entry"],[&"niling.front",&"niling.front.yard_entry"]]:
		var zone: StringName = entry[0]
		var map := MapPlaces.enter(session,zone,entry[1]) # TEST-ONLY
		if map == null:
			_check(false, "cannot enter %s" % zone)
			continue
		for i: int in 4:
			await tree.physics_frame
			await tree.process_frame
		if map.map_id() == &"niling.slope":
			var crown := map.give_new_item_to_player(&"native:niling/black_crown")
			_check(session.wear_player_item(crown).succeeded, "wear the black crown")
		else:
			# The north exits are behind closed doors. Approach and open them before
			# asking the shared walkability check to find a path through the portal.
			var yard := map.map_id() == &"niling.gate"
			var door := &"niling.front.door" if yard else &"niling.altar.door"
			var side := &"niling.yard" if yard else &"niling.front"
			_check(await MapPlaces.drive(tree,map,MapPlaces.door_spot(map,door,side)) and map.open_door(door),"walk to and open %s" % door)
		var view := map.get_node("MapView") as WorldVoxelView
		_check(view.camera.current and view.geometry.unknown_kinds.is_empty(), "all looks drawn in %s" % zone)
		await checks._check_access_and_saves(tree,session,map,view)
		for outcome: String in ["", SETTLED, SEIZED, HIRED]:
			if not outcome.is_empty():
				state.marks[SETTLED] = 1 # TEST-ONLY
				state.marks[outcome] = 1
				view.restage()
			_check_stage(view, outcome)
			if outcome == HIRED and map.map_id() == &"niling.hall":
				# Returning after eviction must restore the closed book and both cold
				# burners even if no mark changes while the map is on screen.
				view.release_world()
				for i: int in 4:
					await tree.physics_frame
					await tree.process_frame
				_check_stage(view, outcome)
			state.marks.erase(outcome)
			state.marks.erase(SETTLED)
		view.restage()
	await _inner_rooms(tree, session, checks)
	# Outside the master's back door there is no second route around the cliff.
	var ledge := MapPlaces.enter(session,&"niling.cliff_path",&"niling.cliff_path.door_arrival") # TEST-ONLY
	_check(ledge != null, "enter the back path")
	if ledge != null:
		await MapPlaces.until_built(tree, session)
		var view := ledge.get_node("MapView") as WorldVoxelView
		await checks._check_access_and_saves(tree, session, ledge, view)
		await _check_ledge(tree, ledge, view)
	session.free()
	await tree.process_frame
	failures.append_array(checks.failures)
	return {"assertions":assertions+checks.assertions,"failures":failures}


func _inner_rooms(tree: SceneTree, session: WorldSessionController, checks: Imperial) -> void:
	var state := session.player_runtime().state
	state.marks["见过唤首"] = 1 # TEST-ONLY: the scene has played and the back door is known
	state.marks["祭坛的鬼卒倒了"] = 1 # TEST-ONLY: past the fight at the altar
	for point: String in ["niling.corridor.stairs_arrival", "niling.altar.front_entry", "niling.master.altar_entry"]:
		var map := MapPlaces.enter(session, StringName(point.get_basename()), StringName(point)) # TEST-ONLY
		_check(map != null, "enter %s" % point)
		if map == null:
			continue
		for frame: int in 4:
			await tree.physics_frame
			await tree.process_frame
		await MapPlaces.until_built(tree, session)
		var view := map.get_node("MapView") as WorldVoxelView
		_check(view.geometry.unknown_kinds.is_empty() and view.layout.get("detailed_people",false), "all looks drawn in %s" % point)
		for id: StringName in map.doors_by_id:
			map.set_door_open(id, true) # TEST-ONLY: also check the space behind the doors
		await checks._check_access_and_saves(tree, session, map, view)
		if map.map_id() == &"niling.master_house":
			var empty := false
			for item: Node in map.get_node("Furnishings").get_children():
				if item.get_meta("look").has("dust_marks"):
					empty = true
			_check(empty, "the empty bookcase retains its dust marks")
			continue
		var cells := map.map_id() == &"niling.dungeon"
		for spent: bool in [false, true, false]:
			if spent:
				state.marks[SETTLED] = 1 # TEST-ONLY
			else:
				state.marks.erase(SETTLED)
			view.restage()
			var count := 0
			for row: Dictionary in view.geometry.staged_props:
				var prop := row["node"] as Node3D
				if not prop.visible or row["look"]["kind"] != ("torch" if cells else "dark_altar"):
					continue
				count += 1
				var lit := not prop.find_children("*", "OmniLight3D", true, false).is_empty()
				_check(lit != spent, "only the active stage lights %s" % point)
				if not cells:
					_check((prop.find_child("ColdFlame",true,false) != null) != spent, "the cold altar retains no fire")
			_check(count == 1, "one fixture remains after each change of stage at %s" % point)
	state.marks.erase("见过唤首")
	state.marks.erase("祭坛的鬼卒倒了")


func _check_ledge(tree: SceneTree, map: WorldMapController, view: WorldVoxelView) -> void:
	var geo := view.geometry
	_check(geo.unknown_kinds.is_empty(), "backhill: all fittings drawn")
	var has_line := false
	var parapets := 0
	for node: Node in map.get_node("Furnishings").get_children():
		var look: Dictionary = node.get_meta("look")
		has_line = has_line or (look["kind"] == "post" and look.has("cut_rope"))
		if look["kind"] == "tiled_parapet":
			parapets += 1
	_check(has_line and parapets > 1, "the rope belongs to the stake and tiles to the black wall")
	var crows := geo.ambience.crows
	_check(crows.size() >= 2, "crows above the path and out by the fall")
	for bird: VoxelAmbience.Crow in crows:
		var perch := (bird.bird.get_parent() as Node3D).global_position
		bird.advance(15.0, Vector3.INF)
		bird.advance(1.0, perch)
		_check(bird.flying and bird.bird.position.y > 0, "approaching the perch flushes the crow")
		bird.advance(14.0, perch)
		_check(bird.flying, "the crow stays out while its perch is occupied")
		bird.advance(14.0, Vector3.INF)
		_check(not bird.flying and bird.bird.position.is_zero_approx(), "the crow finds its perch again")
	var id := &"niling.cliff.landmark.rope"
	var line: Array = geo.shrine_props.pick_lines.get(id, [])
	_check(line.size() == 4, "the rope follows the iron stake, knot, bend and swinging end")
	for joint: Node3D in line:
		_check(view.pick_at(view.camera.unproject_position(joint.global_position)) != id, "a distant rope cannot be inspected")
	var anchor := map.landmark_areas[id].global_position
	var to := MapPlaces.spot(map,&"niling.cliff",anchor + Vector2(52,32))
	_check(await MapPlaces.drive(tree,map,to), "walk from the back door to the rope")
	for left: bool in [false,true]:
		view.set_view_side(left,true)
		view._process(0.1)
		_check(view.pick_at(map.screen_position(anchor)) == id, "the cut rope can be picked from either side")
		for joint: Node3D in line:
			_check(view.pick_at(view.camera.unproject_position(joint.global_position)) == id, "click the visible rope itself")
	_check(map.select_landmark(id) and map.inspect_selected(), "inspect the cut rope within reach")


func _check_stage(view: WorldVoxelView, outcome: String) -> void:
	var active := outcome.is_empty()
	var counts: Dictionary[String,int] = {}
	for row: Dictionary in view.geometry.staged_props:
		var prop: Node3D = row["node"]
		if not prop.visible:
			continue
		var look: Dictionary = row["look"]
		var kind: String = look["kind"]
		counts[kind] = counts.get(kind,0)+1
		var lit := not prop.find_children("*","OmniLight3D",true,false).is_empty()
		if kind in ["incense_burner","pill_furnace","lantern_post","hanging_lantern"]:
			_check(lit == active,"%s follows the stage %s" % [kind,outcome])
		if kind == "scripture_table":
			var book: String = {SETTLED:"bare",SEIZED:"overturned",HIRED:"closed"}.get(outcome,"open")
			_check(look["volume"] == book, "scripture %s on %s" % [book,outcome])
		if kind == "table":
			_check(look.get("fallen",false) == (outcome==SEIZED),"the watchman's desk is overturned only after seizure")
		if kind == "incense_burner" and view.map.map_id() == &"niling.gate":
			_check(look.get("fallen",false) == (outcome==SEIZED),"ash and fallen iron only after seizure")
	var id := view.map.map_id()
	if id == &"niling.slope":
		_check(counts.get("lantern_post")==2,"one light fixture on each gatepost")
	elif id == &"niling.gate":
		var waving := 0
		for node: Node in view.geometry.find_children("*","MultiMeshInstance3D",true,false):
			if node is Brocade.Weave and node.is_visible_in_tree():
				waving += 1
		_check(counts.get("banner")==4 and waving==(0 if outcome==SEIZED else 4),"the four standards fly or lie at their posts")
		_check(counts.get("incense_burner")==1,"one iron censer")
		_check(counts.get("table")==1 and counts.get("candlestick",0)==int(outcome!=SEIZED),"no candle suspended over the overturned desk")
	else:
		_check(counts.get("prayer_cushion")==5 and counts.get("scripture_table")==1,"one table, five cushions")
		_check(counts.get("incense_burner")==1 and counts.get("pill_furnace")==1,"a single burner in each room")


func _check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures.append(label)
