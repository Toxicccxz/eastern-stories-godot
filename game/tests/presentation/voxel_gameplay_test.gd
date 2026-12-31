extends RefCounted

const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const Still := preload("res://tests/runtime/snow_south_road_test.gd")
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
var assertions: int = 0
var failures: Array[String] = []

func run_all(tree: SceneTree) -> Dictionary:
	for scene: String in ["snow_inn","snow_inn_upstairs","snow_outdoor"]:
		_check_furnishings(load("res://scenes/world/snow/%s.tscn" % scene) as PackedScene,scene)
	var session: WorldSessionController = Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree,4)
	var inn := session.active_map() as WorldMapController
	var view := inn.get_node("MapView") as WorldVoxelView
	_check(inn.map_id()==&"snow.inn" and inn.projected_view and view.camera.current,"New Game uses the live inn's 3D presentation")
	var basis: Basis = view.camera.basis
	var state: WorldPlayerRuntimeState = session.player_runtime()
	var inventory: InventoryState = session.inventory_state()
	var waiter: WorldCharacterBody2D = inn.runtime_body_for_spawn_point(&"snow.inn.main_floor.inn.waiter.1")
	_check(waiter != null and view.actors.has(waiter.character_id),"authored waiter has a 3D body")
	_check(inn.place_player(&"snow.inn.main_floor",Vector2(0,-105)),"place within waiter reach")
	await _frames(tree,20)
	var point: Vector2 = view.camera.unproject_position(view.actors[waiter.character_id].position+Vector3.UP)
	_check(view.pick_at(point)==waiter.character_id,"click projection identifies the actual waiter")
	await _check_words(tree,view,waiter.character_id)
	_check_exploration_zoom(view, waiter.character_id)
	var click := InputEventMouseButton.new()
	click.position = point
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	tree.root.push_input(click,true)
	click.pressed = false
	tree.root.push_input(click,true)
	var hud: SharedGameplayUI = session.shared_ui()
	_check(hud.interaction_open() and inn.selected_character_id()==waiter.character_id,"3D click opens original NPC interaction")
	_check(hud.interaction_panel.press("购买"),"original vendor action still opens")
	_check(hud._presentation_layout.page()!=null,"vendor goods are shown in the original panel")
	hud.dismiss_current_panel()
	hud.dismiss_current_panel()
	await _frames(tree,3)
	# 昼夜 (DECISIONS「昼夜」): the setting's 一直夜晚 holds the night frame at once, on every map.
	_check(hud.find_child("DayNight",true,false)==null,"the HUD has no day/night button")
	# 6:00: the last of the dawn frame giving way to day (half and half at the boundary).
	_check(view.held_frame.is_empty() and view.lighting.amount<0.3 and view.lighting.weights["night"]<0.01 and view.lighting.weights["day"]>0.4,"a new game's morning lights the inn by the dawn turning to day: %s" % [view.lighting.weights])
	DayNightPreference.mode = DayNightPreference.Value.NIGHT
	await _frames(tree,65)
	_check(is_equal_approx(view.lighting.amount,1.0) and is_equal_approx(view.lighting.weights["night"],1.0),"一直夜晚 completes the night lighting transition")
	_check(view.camera.basis.is_equal_approx(basis),"talking never rotates the view")
	_check(await MapPlaces.take_passage(tree,inn,&"snow.inn.up"),"the furnished inn still has a walkable route to its original stairs")
	await _frames(tree,4)
	var upstairs := session.active_map() as WorldMapController
	var up_view := upstairs.get_node("MapView") as WorldVoxelView
	_check(upstairs.map_id()==&"snow.inn_upstairs" and upstairs.projected_view and up_view.camera.current,"upstairs uses its own 3D presentation")
	_check(up_view.camera.basis.is_equal_approx(basis) and is_equal_approx(up_view.lighting.amount,1.0),"upstairs keeps the fixed angle and the chosen lighting")
	var rats: int = 0
	var quiet_names: int = 0
	var rat_id: StringName = &""
	for npc: NpcRuntimeState in upstairs.npc_runtimes():
		var actor: Node3D = up_view.actors.get(npc.character_id)
		if npc.definition().definition_id==&"snow.npc.rat" and actor!=null and not (actor.get_child(0) is Person) and (actor.get_child(0) as Node3D).scale.x<1.0:
			rats += 1
			# The southern-most rat: the corridor north of it is open floor to stand on.
			var body: WorldCharacterBody2D = upstairs.runtime_body_for_character(npc.character_id)
			if rat_id.is_empty() or body.global_position.y>upstairs.runtime_body_for_character(rat_id).global_position.y:
				rat_id = npc.character_id
			if not up_view.labels[rat_id].visible:
				quiet_names += 1
	_check(rats==6,"the six corridor rats have small animal bodies: %d" % rats)
	_check(quiet_names==6,"distant rats do not fill the arrival view with names")
	var rat_actor: Node3D = up_view.actors[rat_id]
	_check(up_view.pick_at(up_view.camera.unproject_position(rat_actor.position+Vector3.UP*0.30))==rat_id,"a rat with a hidden name is still pickable")
	var arrival: Vector2 = upstairs.player_body.global_position
	var rat_body: WorldCharacterBody2D = upstairs.runtime_body_for_character(rat_id)
	# Original interactions need 96px reach; the name's proximity reveal is only 60px.
	_check(upstairs.place_player(&"snow.inn_2f",rat_body.global_position+Vector2(0,-80)),"approach within interaction reach but outside name proximity")
	await _frames(tree,8)
	_check(rat_body.global_position.distance_to(upstairs.player_body.global_position)<96.0,"the player stands within the rat's reach: %s" % [rat_body.global_position-upstairs.player_body.global_position])
	click.position = up_view.camera.unproject_position(rat_actor.position+Vector3.UP*0.30)
	click.pressed = true
	tree.root.push_input(click,true)
	click.pressed = false
	tree.root.push_input(click,true)
	_check(hud.interaction_open() and upstairs.selected_character_id()==rat_id,"clicking a rat still opens its original interaction")
	await _frames(tree,2)
	_check(up_view.labels[rat_id].visible,"selecting a rat reveals its name outside the proximity range")
	hud.dismiss_current_panel()
	upstairs.selection.selected_target = null
	_check(upstairs.place_player(&"snow.inn_2f",rat_body.global_position+Vector2(0,-48)),"approach a rat without touching its collision")
	await _frames(tree,2)
	_check(up_view.labels[rat_id].visible,"a nearby rat's name is readable without selection")
	_check(upstairs.place_player(&"snow.inn_2f",arrival),"return to the upstairs arrival")
	await _frames(tree,2)
	_check(not up_view.labels[rat_id].visible,"leaving the rat restores the quiet label state")
	_check(view.geometry.unknown_kinds.is_empty() and up_view.geometry.unknown_kinds.is_empty(),"every inn prop kind is drawn: %s" % [view.geometry.unknown_kinds+up_view.geometry.unknown_kinds])
	_check(up_view.geometry.low_wall(Vector2(0,240)) and not up_view.geometry.low_wall(Vector2(0,-464)),"near walls are cut away, the far north wall stands")
	var cut_occludes: bool = false
	for entry: Dictionary in up_view.geometry.occluders:
		cut_occludes = cut_occludes or entry["node"]==up_view.geometry._low_walls
	_check(not cut_occludes,"knee-high cut walls never fade around a nearby actor")
	var north: StringName = &"snow.inn_2f.north_door"
	_check(await MapPlaces.drive(tree,upstairs,MapPlaces.door_spot(upstairs,north,&"snow.inn_2f")),"walk the corridor to the north 房门")
	_check(up_view.shutters[north].visible,"the shut 房门 shows its leaf")
	_check(upstairs.open_door(north),"open the north 房门 within reach")
	await _frames(tree,2)
	_check(not up_view.shutters[north].visible,"an open 房门 leaves only its frame")
	_check(upstairs.close_door(north),"shut it again")
	_check(await MapPlaces.take_passage(tree,upstairs,&"snow.inn_2f.down"),"stairs return to the same furnished inn")
	await _frames(tree,4)
	_check(inn.projected_view and is_equal_approx(view.lighting.amount,1.0),"returning downstairs keeps the chosen lighting and original view")
	_check(await MapPlaces.drive(tree,inn,Vector2(310,0)),"walk original collision path to east exit")
	_check(await MapPlaces.take_passage(tree,inn,&"snow.inn.east"),"walking out uses the original portal")
	await _frames(tree,4)
	var outdoor := session.active_map() as WorldMapController
	_check(outdoor.map_id()==&"snow.outdoor" and outdoor.projected_view,"street activates its 3D view")
	_check(session.player_runtime()==state and session.inventory_state()==inventory,"crossing keeps exact player and inventory identities")
	var street_view := outdoor.get_node("MapView") as WorldVoxelView
	_check(street_view.geometry.unknown_kinds.is_empty(),"every street prop kind is drawn: %s" % [street_view.geometry.unknown_kinds])
	# A thing dropped in the street lies as its 背包 picture shows it (VoxelItemLook.lay()): a
	# 长剑 flat on the stones at the floor item's place, gone when the item is gone.
	var sword: StringName = outdoor.give_new_item_to_player(&"es2:obj/longsword")
	var dropped: ItemHandlingResult = outdoor.drop_item(sword)
	_check(dropped != null and dropped.done(),"drop a 长剑 in the street")
	await _frames(tree,2)
	var lying: Node3D = street_view.objects.get(sword)
	var sword_look: Node3D = null if lying == null else lying.get_node_or_null("Look") as Node3D
	var laid: AABB = AABB() if sword_look == null else sword_look.transform*VoxelItemLook.bounds(sword_look)
	# The blade is drawn standing (tip up); laid down, that length runs along the ground.
	var blade: Vector3 = Vector3.ZERO if sword_look == null else sword_look.basis*Vector3(0,VoxelItemLook.bounds(sword_look).size.y,0)
	_check(sword_look != null and laid.size.y<0.15 and is_zero_approx(laid.position.y) and is_zero_approx(blade.y) and blade.length()>1.0,"the dropped 长剑 lies flat on the stones as its 背包 picture: %s, blade %s" % [laid,blade])
	_check(lying != null and lying.position.is_equal_approx(VoxelMapGeometry.point(outdoor.floor_items.floor_item_view(sword).global_position)),"where the floor item lies on the 2D map")
	var title := lying.get_node("Title") as Label3D
	_check(title.modulate == UiPalette.LANTERN and title.get_meta(&"backing") == VoxelLabels.Backing.INK, "a floor item is named in gold on ink")
	hud.refresh_exploration()
	_check(hud.nearby.choose(sword), "target the dropped sword")
	hud.focus_marker._process(0.2)
	_check(hud.focus_marker._marked_at.distance_to(street_view.camera.unproject_position(lying.position)) < 0.01, "the pickup prompt uses the sword drawn on the ground")
	_check(outdoor.floor_items.destroy_floor_item(sword),"take the 长剑 away")
	await _frames(tree,2)
	_check(not street_view.objects.has(sword),"its look goes with it")
	# 雪亭镇's fronts (三镇立面分化): every shop on the streets is known by its board or pennant,
	# the 当铺 by the one word on its door and no board (mstreet3.c, 雪亭镇立面细化), and the old
	# 牌坊 stands worn at the north end (mstreet1.c: 年代久远, 上面的字迹早已看不出是什么字).
	var fronts: Array[String] = []
	for building: Dictionary in street_view.layout.get("buildings",[]):
		if not building.get("portals",[]).is_empty() and (building.has("signboard") or building.has("hanging_flag")):
			fronts.append(String(building.get("signboard",{}).get("text",building.get("hanging_flag",{}).get("text",""))))
	for door: Dictionary in street_view.layout.get("door_looks",{}).values():
		if door.has("text"):
			fronts.append(String(door["text"]))
	_check(fronts.size()==10 and "当" in fronts and "饮风客栈" in fronts and "雪亭驿" in fronts,"every shop on the streets has its name over the door: %s" % [fronts])
	var arch: bool = false
	for prop: Dictionary in street_view.layout.get("props",[]):
		arch = arch or String(prop["kind"])=="gateway" and prop.get("worn",false) and not prop.has("text")
	_check(arch,"the 牌坊 at the north end stands worn, its words gone")
	_check(street_view.geometry._ground_style(Vector2(0,0),"town_ground").get("style","")=="slabs" and street_view.geometry._ground_style(Vector2(0,-1000),"street").get("style","")=="slabs",
		"the square and the streets are laid in big slabs (square.c: 整齐地铺著大石板)")
	# The 青石官道 is its own map since 路甲 (voxel_waterfog_test reads its maples): the town keeps its west mouth.
	_check(street_view.geometry._ground_style(Vector2(-1000,800),"street").get("style","")=="slabs","the town's west mouth is laid in the 官道's worn flags (sroad3.c: 青石板)")
	var highway: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/snow/voxel/highway.json"))
	_check(highway.get("ground",{}).get("street",{}).get("style","")=="slabs","the 青石官道's own map is laid in them too")
	var land: VoxelLandmass = street_view.geometry.landmass
	var supported: bool = land!=null
	for node: Node in outdoor.find_children("*","Area2D",true,false):
		if node is WorldPhysicalZoneArea2D:
			var rect: Rect2 = (node as WorldPhysicalZoneArea2D).global_rect()
			for y: int in range(floori(rect.position.y),ceili(rect.end.y),16):
				for x: int in range(floori(rect.position.x),ceili(rect.end.x),16):
					supported = supported and land.contains(Vector2(x,y))
	for rect: Rect2 in street_view.geometry.footprints:
		for y: int in range(floori(rect.position.y),ceili(rect.end.y),16):
			for x: int in range(floori(rect.position.x),ceili(rect.end.x),16):
				supported = supported and land.contains(Vector2(x,y))
	_check(supported,"every live walkable zone and building remains on the finite landmass")
	_check(not land.contains(outdoor.drawn_rect().end+Vector2(300,300)),"the map no longer fills the 640 pixel perimeter with scenery")
	_check(is_equal_approx(street_view.lighting.amount,1.0),"the 一直夜晚 setting follows the player from inn to street")
	var before: Vector2 = outdoor.player_body.global_position
	Input.action_press("move_right")
	await _frames(tree,12)
	MapPlaces.release()
	var moved: Vector2 = outdoor.player_body.global_position-before
	var screen_move: Vector2 = outdoor.view_ground.basis_xform(moved)
	_check(screen_move.x>10 and absf(screen_move.y)<2,"D moves right on the screen with fixed angled camera")
	# The mill faces away from the camera. Only local fragments around the player/door
	# fade; every roof and wall remains present and the original portal still works.
	var mill := MapPlaces.passage(outdoor,&"snow.mstreet2.east")
	_check(outdoor.place_player(&"snow.mstreet2",Vector2(32,-1040)),"stand at rear-facing mill approach")
	await _frames(tree,5)
	_check((street_view.entrances[mill.portal_id]["node"] as Node3D).visible,"rear-facing entrance marker is visible near its door")
	var intact: bool = true
	for entry: Dictionary in street_view.geometry.occluders:
		intact = intact and (entry["node"] as Node3D).visible
	_check(intact,"local reveal never hides an entire building or crown")
	_check(not street_view.occlusion.materials.is_empty(),"actual occluders use the fragment reveal material")
	_check(street_view.occlusion.materials.size()<=16,"the street's plain colours share one reveal material: %d" % street_view.occlusion.materials.size())
	var player_point: Vector3 = VoxelMapGeometry.point(outdoor.player_body.global_position,1.0)
	var player_revealed: bool = false
	for subject: Vector4 in street_view.occlusion.subjects:
		player_revealed = player_revealed or Vector3(subject.x,subject.y,subject.z).distance_to(player_point)<0.1
	_check(street_view.occlusion.subjects[0].w>1.6,"the map still sets the reach of the local opening")
	_check(player_revealed,"the player has a compact world-space reveal centre")
	_check(street_view.occlusion.subjects.size()>1,"nearby visible NPCs have their own local reveals")
	var people_only: bool = true
	for subject: Vector4 in street_view.occlusion.subjects:
		var actual_person: bool = false
		for actor: Node3D in street_view.actors.values():
			var model := actor.get_child(0) as Node3D
			var centre := model.to_global(Vector3.UP * 0.5)
			if model is Person:
				var human := model as Person
				centre = human.frame.to_global(Vector3.UP * 0.22).lerp(human.torso.to_global(human.head_point(Vector3.UP * 1.78)), 0.5)
			actual_person = actual_person or (actor.visible and centre.distance_to(Vector3(subject.x,subject.y,subject.z))<0.03)
		people_only = people_only and actual_person
	_check(people_only,"local transparency follows only the player and visible actors on screen, never an empty doorway")
	_check_poses(street_view, outdoor.player_body.character_id)
	var foliage: VoxelFoliage = street_view.geometry.foliage
	_check(foliage.roots.size()>100 and foliage.flowers.size()>50,"real outdoor grass and flower clusters are instanced")
	# Crossing foliage leaves a short contact trace, then it recovers without a save/state edit.
	var touches := PackedVector3Array([Vector3(0,0,0)])
	foliage.advance(0.01,touches)
	touches[0] = Vector3(0.4,0,0)
	foliage.advance(0.01,touches)
	_check(not foliage.trails.is_empty(),"moving contact leaves a grass recovery trail")
	foliage.advance(1.0,PackedVector3Array())
	_check(foliage.trails.is_empty() and foliage.contacts.is_empty(),"vacated grass recovers after contact fades")
	# A phone's thinner meadow (DECISIONS「手机画质」): a share of the tufts, spread evenly; a lone
	# tuft in its patch stays; the planted roots and flowers (contacts, butterflies) keep them all.
	var thin := VoxelFoliage.new()
	thin.density = 0.5
	thin.butterfly_count = 0
	for i: int in 10:
		thin.plant(Vector3(i*0.5,0,0),0,1.0,0.0)
	thin.plant(Vector3(40,0,40),2,1.0,0.0)
	thin.finish()
	var counts: Array[int] = []
	for child: Node in thin.get_children():
		if child is MultiMeshInstance3D:
			counts.append((child as MultiMeshInstance3D).multimesh.instance_count)
	counts.sort()
	_check(counts == [1,5] and thin.roots.size() == 11 and thin.flowers.size() == 1,"half the meadow drawn, a lone flower kept, every root still planted: %s" % [counts])
	thin.free()
	_check(street_view.camera.basis.is_equal_approx(basis),"same fixed camera angle in the street")
	_check(await MapPlaces.take_passage(tree,outdoor,mill.portal_id),"the revealed mill entrance is physically usable")
	await _frames(tree,4)
	var mill_map := session.active_map() as WorldMapController
	_check(mill_map.map_id()==&"snow.workplace_house" and mill_map.projected_view,"the original mill entrance now activates its voxel interior")
	var mill_view := mill_map.get_node("MapView") as WorldVoxelView
	_check(mill_view.camera.current and is_equal_approx(mill_view.lighting.amount,1.0),"the mill takes over the 3D camera in the chosen lighting")
	_check(await MapPlaces.take_passage(tree,mill_map,&"snow.workplace.west"),"walk back to the street")
	await _frames(tree,4)
	_check(outdoor.projected_view and street_view.camera.current,"resident 3D street reactivates on return")
	_check(is_equal_approx(street_view.lighting.amount,1.0),"returning from the mill restores the night view")
	# View state cannot alter saves or consume gameplay RNG. Freeze the world for the comparison.
	session.set_process(false)
	var saved: String = GameSaveJsonCodec.encode(Work.capture(session)).text
	DayNightPreference.mode = DayNightPreference.Value.DAY
	street_view._sync_light()
	street_view.lighting.advance(1.0,VoxelMapGeometry.point(outdoor.player_body.global_position))
	_check(is_zero_approx(street_view.lighting.amount),"一直白天 switches back to daylight at once")
	# DECISIONS「一直白天只改画面」: the light held, the card says the hour that goes on.
	session.shared_ui().card.refresh_hour()
	var hour: Label = session.shared_ui().player_time
	_check(hour.visible and hour.text == "时辰：%s" % session.day_clock().phase().name,"画面一直白天: the card says the real hour: %s" % hour.text)
	DayNightPreference.mode = DayNightPreference.Value.FOLLOW
	session.shared_ui().card.refresh_hour()
	_check(not hour.visible,"跟随游戏时间: no hour row, the light tells it")
	street_view._sync_light()
	street_view.lighting.advance(1.0,VoxelMapGeometry.point(outdoor.player_body.global_position))
	_check(street_view.lighting.amount<0.3 and street_view.lighting.weights["night"]<0.01 and street_view.lighting.weights["day"]>0.4,"跟随游戏时间 in a new game's morning: the dawn turning to day, no night: %s" % [street_view.lighting.weights])
	street_view.camera.size += 2.0
	street_view._follow(0.0)
	street_view._update_occlusion()
	_check(GameSaveJsonCodec.encode(Work.capture(session)).text==saved,"day/night, zoom and cutaway change no saved game state")
	var check_restore := Work.new()
	await check_restore.round_trip(tree,session,Work.capture(session),"voxel street")
	assertions += check_restore._count
	failures.append_array(check_restore._failures)
	session.free()
	await _frames(tree,2)
	return {"assertions":assertions,"failures":failures}

## Every furnishing the 3D view draws stands on its own blocked box: one footprint for the
## model and the collision (tools/maps/layouts, painted into the scene's Furnishings).
## The walking body's foot stays in place through both poses. Look at the
## actual values sent to the shader, including the one shared by tall grass.
func _check_poses(view: WorldVoxelView, id: StringName) -> void:
	var figure := (view.actors[id] as Node3D).get_child(0) as Person
	var standing := view.occlusion.subjects[0]
	figure.sitting = true
	figure._process(1.0)
	view._update_occlusion()
	_check(view.occlusion.subjects[0].y < standing.y - 0.15, "the opening sinks with a seated player")
	figure.sitting = false
	figure._process(1.0)
	figure.limp = 1.0
	figure._process(0.1)
	view._update_occlusion()
	var fallen := view.occlusion.subjects[0]
	var mat := view.occlusion.materials.values()[0] as ShaderMaterial
	var axes: PackedVector4Array = mat.get_shader_parameter("spines")
	var axis := Vector3(axes[0].x, axes[0].y, axes[0].z)
	var head := Vector3(fallen.x, fallen.y, fallen.z) + axis
	_check(fallen.y < standing.y - 0.5 and absf(axis.y) < 0.1 and axis.length() > 0.6, "the opening lies down with the person")
	_check(head.distance_to(figure.torso.to_global(figure.head_point(Vector3.UP * 1.65))) < 0.25, "the fallen head stays inside the opening")
	_check(view.geometry.foliage.material.get_shader_parameter("spines") == axes, "tall grass makes way for the same pose")
	figure.limp = 0.0
	figure._process(0.1)
	view._update_occlusion()


func _check_furnishings(packed: PackedScene, scene: String) -> void:
	var map: Node2D = packed.instantiate()
	var structures := map.find_child("TerrainStructures",true,false) as TileMapLayer
	# Outside the tree: the layer's place within the map, through its parents.
	var into_layer := Transform2D.IDENTITY
	var parent: Node = structures
	while parent != map:
		into_layer = (parent as Node2D).transform*into_layer
		parent = parent.get_parent()
	into_layer = into_layer.affine_inverse()
	var furnishings: Node = map.get_node_or_null("Furnishings")
	var count: int = 0
	var blocked: bool = true
	for node: Node in ([] if furnishings == null else furnishings.get_children()):
		var spot := node as Node2D
		var box: Vector2 = spot.get_meta("footprint")
		count += 1
		blocked = blocked and box.x>0 and box.y>0
		var corner := Vector2i(spot.position-box/2)
		for y: int in range(corner.y+8,corner.y+int(box.y),16):
			for x: int in range(corner.x+8,corner.x+int(box.x),16):
				var tile: TileData = structures.get_cell_tile_data(structures.local_to_map(into_layer*Vector2(x,y)))
				blocked = blocked and tile != null and String(tile.get_custom_data("terrain"))=="blocked"
	_check(count>0 and blocked,"%s: each of its %d furnishings stands on its blocked layout box" % [scene,count])
	map.free()

## Feed render deltas explicitly so a fast or slow frame cannot skip the reversal.
func _check_exploration_zoom(view: WorldVoxelView, waiter: StringName) -> void:
	var wide: float = view.camera.size
	var basis: Basis = view.camera.basis
	var letters: float = view.labels[waiter].pixel_size
	var half: float = WorldVoxelView.ZOOM_SECONDS * 0.5
	_check(view._focus_layer == null, "the ordinary wide view needs no depth pass")
	view.set_exploration_close(true)
	view._process(half)
	var mid: float = view.camera.size
	var blur: float = view._focus_amount
	_check(mid < wide and mid > wide / 1.6 and blur > 0.0 and blur < 1.0, "both framing and focus ease in")
	var at := Vector2(40, -50)
	_check(view.camera.unproject_position(VoxelMapGeometry.point(at)).distance_to(view.map.view_ground * at) < 0.01, "the ground projection follows this frame's zoom")
	view.set_exploration_close(false)
	_check(is_equal_approx(view.camera.size, mid) and is_equal_approx(view._focus_amount, blur), "reversing starts at the picture on screen")
	view._process(half)
	_check(view.camera.size > mid and view._focus_amount < blur, "reversing widens and clears the view together")
	view.set_exploration_close(true)
	view._process(2.0 * half)
	_check(is_equal_approx(view.camera.size, wide / 1.6) and view.camera.basis.is_equal_approx(basis), "close is 1.6x at the original angle")
	var lens := view._focus_layer.material_override as ShaderMaterial
	var player: Vector3 = VoxelMapGeometry.point(view.map.player_body.global_position, 0.7)
	var depth: float = view.camera.basis.z.dot(view.camera.position - player)
	_check(view._focus_layer.visible and is_equal_approx(lens.get_shader_parameter("focus_depth"), depth) and is_equal_approx(lens.get_shader_parameter("amount"), 1.0), "the close lens focuses on the player")
	_check(lens.render_priority < view.labels[waiter].render_priority and is_equal_approx(view.labels[waiter].pixel_size, letters / 1.6), "labels draw above focus and keep the same screen size")
	var point: Vector2 = view.camera.unproject_position(view.actors[waiter].position + Vector3.UP)
	_check(view.pick_at(point) == waiter, "the same waiter is pickable at the new projection")
	_check(view.pick_at(point + Vector2(24.0, 0.0)) == waiter, "the enlarged figure can be picked across its shoulders")
	view.stage(player, 12.0, 0.4, 0.0)
	view.nudge(0.9)
	_check(not view._focus_layer.visible, "the battle and its impact strokes have their own lens")
	view.unstage(0.0)
	_check(is_equal_approx(view.camera.size, wide / 1.6) and view._focus_layer.visible, "the battle returns the close lens")
	view.set_exploration_close(false, false)
	view._process(0.0)
	_check(is_equal_approx(view.camera.size, wide) and not view._focus_layer.visible, "wide restores the original unblurred picture")


## The words over the map (VoxelLabels): the interface's pixel face, and the size they show at kept
## through a push-in (owner, 2026-11-29: a scene's close-up grew the names over the faces).
func _check_words(tree: SceneTree, view: WorldVoxelView, id: StringName) -> void:
	var name: Label3D = view.labels[id]
	_check(name.font == GameTheme.pixel_font() and name.font_size % VoxelLabels.FACE_STEP == 0,"a name over a head is in the interface's pixel face, on its grid: %s at %d" % [name.font, name.font_size])
	await _frames(tree,2)
	var board := name.get_node_or_null(^"Plate") as MeshInstance3D
	_check(board != null and board.visible == not name.text.is_empty() and (board.mesh as QuadMesh).size.x > 0.0,"the name stands on its stroke: %s" % name.text)
	var player := view.labels[view.map.player_body.character_id]
	_check(player.get_meta(&"backing") == VoxelLabels.Backing.SEAL and name.get_meta(&"backing") == VoxelLabels.Backing.INK, "only the player's name carries the vermilion seal")
	var body := view.map.runtime_body_for_character(id)
	body.set_name_alert(true)
	view._sync_actors(0.0)
	_check(name.modulate == WorldCharacterBody2D.ALERT_NAME_COLOR, "a warning still turns the name red")
	body.set_name_alert(false)
	view._sync_actors(0.0)
	_check(name.modulate == UiPalette.LIGHT_TEXT, "the name goes back to paper white")
	var rest: float = name.pixel_size
	view.set_zoom(view.rest_zoom*0.5)
	await _frames(tree,2)
	_check(is_equal_approx(name.pixel_size,rest*0.5),"pushed in to half, the name is drawn at half the world size, the same on screen: %f from %f" % [name.pixel_size,rest])
	view.set_zoom(view.rest_zoom)
	await _frames(tree,2)
	_check(is_equal_approx(name.pixel_size,rest),"back at rest, the name is as it was")
	# With a picture: a font pixel is whole pixels of it, by its height alone (2 on 1440 lines; the
	# alert mark's larger size 3, a small beast's name 1), whatever the push-in.
	var words := VoxelLabels.new()
	var holder := Node3D.new()
	tree.root.add_child(holder)
	var plain := words.make(holder, "店小二", 2.2, VoxelLabels.NAME_SIZE, VoxelLabels.Backing.INK)
	var sign := words.make(holder, "店小二", 2.2)
	var sealed := words.make(holder, "店小二", 2.2, VoxelLabels.NAME_SIZE, VoxelLabels.Backing.SEAL)
	var mark: Label3D = words.make(holder,"!",2.7,60)
	var small: Label3D = words.make(holder,"鼠",1.0,26)
	words.advance(1.0,0.01,1440.0)
	_check(is_equal_approx(plain.pixel_size*3.0,0.02) and is_equal_approx(mark.pixel_size*5.0,0.03) and small.font_size == 24 and is_equal_approx(small.pixel_size*2.0,0.01),"font pixels are whole screen pixels: %f %f %f" % [plain.pixel_size,mark.pixel_size,small.pixel_size])
	words.advance(1.0,0.02,720.0)
	_check(is_equal_approx(plain.pixel_size*3.0,0.02) and is_equal_approx(mark.pixel_size*5.0,0.04) and is_equal_approx(small.pixel_size*2.0,0.02),"a picture half as high: half the pixels, the same share of it (never under one): %f %f %f" % [plain.pixel_size,mark.pixel_size,small.pixel_size])
	words.advance(0.5,0.005,1440.0)
	_check(is_equal_approx(plain.pixel_size*3.0,0.01),"pushed in, the same screen pixels: %f" % plain.pixel_size)
	_check_name_share()
	# The board fits the words shown: a name's text is its source, drawn translated.
	var plate: MeshInstance3D = plain.get_node(^"Plate")
	var sign_size: Vector2 = (sign.get_node(^"Plate").mesh as QuadMesh).size
	var sealed_size: Vector2 = (sealed.get_node(^"Plate").mesh as QuadMesh).size
	_check(sign.get_meta(&"backing") == VoxelLabels.Backing.BOARD and is_equal_approx((plate.mesh as QuadMesh).size.y, sign_size.y) and is_equal_approx(sealed_size.y, sign_size.y), "names with and without the seal keep the height of the old sign")
	var wide: float = (plate.mesh as QuadMesh).size.x
	var service := LocalizationService.new(LanguageCatalog.load_from().with_language(PseudoLocale.language()),"zh_CN")
	service.apply(PseudoLocale.CODE)
	words.advance(0.5,0.005,1440.0)
	var translated: float = (plate.mesh as QuadMesh).size.x
	service.release()
	words.advance(0.5,0.005,1440.0)
	_check(translated > wide and is_equal_approx((plate.mesh as QuadMesh).size.x,wide),"the board widens for the translated name and narrows back: %f %f" % [wide,translated])
	holder.free()
	words.advance(1.0)
	_check(words.count() == 0,"freed labels are let go")

## A name keeps one small share of the picture in a window and covering the screen (owner,
## 2026-12-05: a 1280×720 window drew the names twice as large against the people as full screen
## did). By the picture's lines alone: the windows the game opens, the 分辨率 choices, a Steam
## Deck, and a maximised window beside its monitor's full screen.
func _check_name_share() -> void:
	var pixels: Dictionary[int, int] = {720: 1, 800: 1, 900: 1, 1080: 1, 1200: 1, 1440: 2, 1600: 2, 2160: 3}
	var told: Array[String] = []
	var kept: bool = true
	for lines: int in pixels:
		var drawn: int = VoxelLabels.name_pixels(float(lines))
		# The letters (12 of the face's pixels) against the picture's height.
		var share: float = 12.0*float(drawn)/float(lines)
		told.append("%d: %d (%.2f%%)" % [lines, drawn, share*100.0])
		kept = kept and drawn == pixels[lines] and share >= 0.0099 and share <= 1.0/57.0
	_check(kept,"a name's letters are one small share of the picture, 1%% to 1.75%% of its height, at every size: %s" % ", ".join(told))
	# A maximised window is its monitor's full screen less a title bar and a task bar: the same pixels.
	var beside: bool = true
	for pair: Vector2i in [Vector2i(1009, 1080), Vector2i(1377, 1440), Vector2i(2081, 2160)]:
		beside = beside and VoxelLabels.name_pixels(float(pair.x)) == VoxelLabels.name_pixels(float(pair.y))
	_check(beside,"a maximised window and full screen on one monitor draw the names alike")
	_check(VoxelLabels.face_pixels(720.0,36) == 1 and VoxelLabels.face_pixels(720.0,60) == 2 and VoxelLabels.face_pixels(720.0,24) == 1 and VoxelLabels.face_pixels(2160.0,60) == 5 and VoxelLabels.face_pixels(2160.0,24) == 2,"the alert mark is larger than a name and a small beast's name no larger, in whole pixels")

func _frames(tree: SceneTree, count: int) -> void:
	for frame: int in count:
		await tree.physics_frame
		await tree.process_frame

func _check(value: bool, message: String) -> void:
	assertions += 1
	if not value:
		failures.append(message)
