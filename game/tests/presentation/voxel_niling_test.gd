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
	session.free()
	await tree.process_frame
	failures.append_array(checks.failures)
	return {"assertions":assertions+checks.assertions,"failures":failures}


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
