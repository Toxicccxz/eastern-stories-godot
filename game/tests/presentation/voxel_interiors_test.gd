extends RefCounted

const Mill = preload("res://presentation/voxel/props/voxel_grain_mill.gd")
const Textiles = preload("res://presentation/voxel/props/voxel_textiles.gd")
const PaperWindow = preload("res://presentation/voxel/props/voxel_paper_window.gd")
const Work = preload("res://tests/runtime/snow_work_income_test.gd")
const Still = preload("res://tests/runtime/snow_south_road_test.gd")
const Existing = preload("res://tests/presentation/voxel_gameplay_test.gd")
var assertions: int = 0
var failures: Array[String] = []

func run_all(tree: SceneTree) -> Dictionary:
	var initial_msaa: Viewport.MSAA = tree.root.msaa_3d
	var session: WorldSessionController = Work.create_session(tree)
	session.configure_npc_ambience_random_source(Still.Still.new())
	await _frames(tree,4)
	var hud: SharedGameplayUI = session.shared_ui()
	var button := hud.find_child("ViewSide",true,false) as VoxelViewSideButton
	_check(button!=null and button.is_visible_in_tree(),"the view button is shown in the voxel inn")
	_check(hud.find_child("DayNight",true,false)==null,"the HUD has no day/night button: 昼夜 is a setting (DECISIONS「昼夜」)")
	var inn := session.active_map() as WorldMapController
	var view := inn.get_node("MapView") as WorldVoxelView
	var before: Vector2 = inn.player_body.global_position
	_click(tree,button)
	await tree.create_timer(WorldVoxelView.VIEW_ROTATION_SECONDS+0.05).timeout
	_check(button.left_view and view.left_view and before==inn.player_body.global_position,"HUD click changes side without relocating the player")
	_check(absf(view.camera.basis.z.x+view.camera.basis.z.z)<0.001,"left camera has equal horizontal axes, facing from -45 degrees")
	var waiter: WorldCharacterBody2D = inn.runtime_body_for_spawn_point(&"snow.inn.main_floor.inn.waiter.1")
	_check(inn.place_player(&"snow.inn.main_floor",Vector2(0,-105)),"stand within waiter reach for projection check")
	await _frames(tree,4)
	var at: Vector2 = view.camera.unproject_position(view.actors[waiter.character_id].position+Vector3.UP)
	_check(view.pick_at(at)==waiter.character_id,"left projection still picks the original waiter")
	_check(view.actors[waiter.character_id].find_child("HandTowel",true,false)!=null,"the working hand carries the towel")
	_check(view.geometry.find_children("Tableware","Node3D",true,false).size()==7,"the six meals and the counter follow the seven furnishings")
	var planks := view.geometry.find_children("Planks*","MeshInstance3D",true,false)
	var worn := false
	for patch: MeshInstance3D in planks:
		var box := patch.mesh.get_aabb()
		_check(box.size.x<=8.01 and box.size.z<=8.01,"a board batch stays local to its lights")
		for color: Color in patch.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
			if color.r>0.0:
				worn = true
				break
	_check(worn,"travel through the inn polishes the planks underfoot")
	_check_room_materials(view)
	_check_hall_contact(view)
	var hall := view.geometry.shapes.interior_finish
	var petals := view.geometry.find_child("Windfall",true,false) as MeshInstance3D
	var wind := petals.material_override as ShaderMaterial if petals!=null else null
	_check(wind!=null and Vector2(wind.get_shader_parameter("walker")).is_equal_approx(inn.player_body.global_position/VoxelMapGeometry.UNIT),"petals follow the walker in map space after a camera turn")
	# The inn's life (room_life.json inn_hall): every table has something left on it, its walls
	# something hung on them.
	var tables: Array[Dictionary] = view.geometry.life._tables
	_check(view.geometry.life.rooms.has(&"snow.inn.main_floor") and tables.size()==6 and tables.all(func(t: Dictionary) -> bool: return t.has("set")),"the inn's six tables are each left with a meal, wine or tea")
	_check(view.geometry.mounted_props.size()>6,"the inn's walls have things hung on them: %d" % view.geometry.mounted_props.size())
	var landing := MapPlaces.enter(session,&"snow.inn_2f",&"snow.inn_2f.stairs_arrival")
	await _frames(tree,4)
	var upper := landing.get_node("MapView") as WorldVoxelView
	_check_room_materials(upper)
	var rooms := upper.geometry.shapes.interior_finish
	var upstairs := upper.geometry.finish
	_check(hall != null and rooms != null and upstairs != null and upstairs.style == VoxelMapFinish.STYLES.find("warm")
		and rooms.contact != null and rooms.contact != hall.contact and upstairs.wear > 0.0 and upstairs.wear < view.geometry.finish.wear,
		"the clean guest rooms keep their own contact field and less wear than the busy hall")
	_check(upstairs != null and upstairs.wear < upstairs.local_wear and upstairs.local_wear < view.geometry.finish.wear
		and upstairs.local_style == 0 and upstairs.bounds.size() == 1,
		"only foot traffic changes at the stairs, without a change of style")
	if upstairs != null and not upstairs.bounds.is_empty():
		var rect := landing.physical_zone(&"snow.inn_2f").global_rect()
		var centre := rect.get_center() / VoxelMapGeometry.UNIT
		var half := rect.size * (0.5 / VoxelMapGeometry.UNIT)
		_check(upstairs.bounds[0].is_equal_approx(Vector4(centre.x, centre.y, half.x, half.y)), "wear follows the existing landing")
	_check(upper.geometry.find_children("BedDrapes","MeshInstance3D",true,false).size()==4,"four canopies follow the upstairs beds")
	_check(upper.geometry.ambience.walker_materials.is_empty(),"the corridor has no petals from downstairs")
	var furnishings := Existing.new()
	for zone_id: StringName in [&"snow.bank",&"snow.smithy",&"snow.herbshop",&"snow.postoffice",&"snow.workplace",&"snow.hockshop",&"snow.school2",&"snow.temple",&"snow.school",&"snow.secret_storage"]:
		var def: MapDefinition = GameContent.catalog().map(MapPlaces.map_of(zone_id))
		furnishings._check_furnishings(load(def.scene_path) as PackedScene,String(def.map_id))
		var map := MapPlaces.enter(session,zone_id,def.entry_spawn_id)
		_check(map!=null,"enter "+String(zone_id))
		await _frames(tree,3)
		view = map.get_node("MapView") as WorldVoxelView
		_check(map.projected_view and view.camera.current and view.left_view,"left view preference follows handoff to "+String(zone_id))
		_check(view.geometry.unknown_kinds.is_empty(),"all furnishings render in %s: %s" % [zone_id,view.geometry.unknown_kinds])
		_check(not view.geometry.life.rooms.is_empty(),"%s's rooms are lived in (RoomLife)" % zone_id)
		_check(view.geometry.life.ambience_made.values().any(func(n: int) -> bool: return n > 0),"%s has something moving by its use (室内动静): %s" % [zone_id,view.geometry.life.ambience_made])
		if zone_id in [&"snow.school2",&"snow.herbshop"]:
			_check(view.geometry.occluders.size()>3,"large new furnishings participate in local actor reveal")
		_check(await MapPlaces.drive_to_zone(tree,map,zone_id),"walk from entry to the interior of "+String(zone_id))
		if zone_id==&"snow.bank":
			_check_room_materials(view)
		if zone_id==&"snow.workplace":
			_check_mill(view)
			_check_dust(view, "millstone")
		if zone_id==&"snow.smithy":
			_check_dust(view, "forge")
			var paving := view.geometry.shapes.ground_material as ShaderMaterial
			_check(view.geometry.wet == null and paving != null and paving.shader == VoxelWetGround.GROUND
				and paving.get_shader_parameter("map_style") == VoxelMapFinish.STYLES.find("rough")
				and paving.get_shader_parameter("finish_contact_map") is ImageTexture,
				"the smithy has its own rough, dry stone under the anvil")
			var irons := view.geometry.trade_props.irons
			_check(irons.size()==1,"one heated billet on the anvil")
			var struck := false
			for i: int in 160:
				if not irons.is_empty() and irons[0].is_processing():
					struck = true
					break
				await tree.process_frame
			_check(struck,"the smith at the normal spawn can land a blow on the iron")
		# Leave room to either side of the player's body (the mill stands at the centre).
		var clear: Vector2 = _clear_floor(map,zone_id)
		_check(await MapPlaces.drive(tree,map,clear),"walk to clear floor for both screen-direction checks in "+String(zone_id))
		for left: bool in [false,true]:
			_click(tree,button)
			await tree.create_timer(WorldVoxelView.VIEW_ROTATION_SECONDS+0.05).timeout
			_check(view.left_view==left and view.geometry.side_walls[1].visible==left and view.geometry.side_walls[0].visible!=left,"near wall cutaway swaps with camera in "+String(zone_id))
			var start: Vector2 = map.player_body.global_position
			Input.action_press("move_right")
			await _frames(tree,8)
			MapPlaces.release()
			var moved: Vector2 = map.view_ground.basis_xform(map.player_body.global_position-start)
			_check(moved.x>4 and absf(moved.y)<2,"D walks screen-right from either side in "+String(zone_id))
			_check(map.place_player(zone_id,start),"return to clear floor in "+String(zone_id))
			await _frames(tree,2)
		if zone_id==&"snow.school2":
			await _check_hidden_floor(tree,session,map,view)
	# 室内生活气息 B + C: 绮云镇, 水烟阁, 老松寨's hall, the 土地庙 and 青石村's 石室. Every room
	# with a life is worn where feet go and has something hung on its walls; every furnishing
	# the painter placed stands on its blocked box; no prop kind is unknown.
	# TEST-ONLY: the bandits of 老松寨's hall and the 土地庙 would notice the room and start a fight
	# that holds the world; out of the way (oldpine_keep_caves_test and goathill_test meet them).
	for other: WorldMapController in session.world_maps():
		if other.map_id() in [&"oldpine.keep_hall",&"goathill.temple_house"]:
			for npc: NpcRuntimeState in other.npc_runtimes():
				other.npcs.vanish(npc)
	for zone_id: StringName in [&"cloud.biaoju",&"cloud.bookstore",&"cloud.butchery",&"cloud.drugstore",&"cloud.duchang",&"cloud.duchang2",
			&"cloud.woodboxy",&"cloud.jiyuan",&"cloud.jiyuan2",&"cloud.rich",&"cloud.marry_room",&"cloud.monky",&"cloud.tailory",&"cloud.tearoom",
			&"cloud.tearoom2",&"cloud.weapony",&"cloud.zaihuoy",&"waterfog.entrance",&"waterfog.west_2f",&"oldpine.outdoor.keep_hall",
			&"goathill.temple1",&"green.stoneroom",&"green.house0",&"snow.smithy",&"snow.school"]:
		var def: MapDefinition = GameContent.catalog().map(MapPlaces.map_of(zone_id))
		furnishings._check_furnishings(load(def.scene_path) as PackedScene,String(def.map_id))
		var map := MapPlaces.enter(session,zone_id,def.entry_spawn_id)
		if map == null:
			# A map entered in another of its rooms (the coffin shop behind the yard).
			for other: ZoneDefinition in GameContent.catalog().zones_for_map(def.map_id):
				map = MapPlaces.enter(session,other.zone_id,def.entry_spawn_id)
				if map != null:
					break
		_check(map!=null,"enter "+String(zone_id))
		if map == null:
			continue
		await _frames(tree,3)
		view = map.get_node("MapView") as WorldVoxelView
		_check(view.geometry.unknown_kinds.is_empty(),"all furnishings render in %s: %s" % [zone_id,view.geometry.unknown_kinds])
		var specs: Dictionary = map.get_node("RoomLife").get_meta("rooms")
		for room: String in specs:
			var id := StringName(room)
			_check(view.geometry.life.rooms.has(id),"%s is lived in (RoomLife)" % room)
			_check(view.geometry.life.worn_cells.get(id,0)>0,"%s's floor is worn where people walk: %d cells" % [room,view.geometry.life.worn_cells.get(id,0)])
			_check(view.geometry.life.hung.get(id,0)>0,"%s has things hung on its walls: %d" % [room,view.geometry.life.hung.get(id,0)])
			# 美术优化 F: every room with a life has something moving by its use.
			_check(view.geometry.life.ambience_made.get(id,0)>0,"%s has something moving by its use: %d" % [room,view.geometry.life.ambience_made.get(id,0)])
		if zone_id==&"cloud.tearoom":
			_check(view.geometry.ambience._falling.size()>=8 and view.geometry.ambience._motes.size()>=4,"香茗坊: steam off the tea stove, moths round a lamp")
		if zone_id==&"green.stoneroom":
			_check(view.geometry.life.rooms.size()==1,"石室: only the room its text describes has a life (大厅 and 外室 keep theirs: 一尘不染, nothing else)")
		if zone_id==&"green.house0":
			_check(view.geometry.life.ambience_made.get(&"green.house0",0)==2 and view.geometry.ambience._motes.size()>=6,"house0.c: the hearth's own smoke counts, moths loose in the middle of a room with no lamp")
		if zone_id==&"snow.smithy":
			_check(view.geometry.ambience._falling.size()>=10 and (view.geometry.ambience._falling[0] as Dictionary)["up"],"铁铺: sparks rise from the forge")
		if zone_id==&"snow.school":
			_check(view.geometry.ambience._sunbeams.size()>=1 and view.geometry.ambience._motes.any(func(m: Dictionary) -> bool: return m["day"]),"书院: sunbeams of dust from its windows by day")
	# Every preset's pieces and hangings are kinds some props file draws (a misspelt kind would
	# otherwise leave a silent gap in every room of that use). Drawn under the last view, out of
	# sight, and freed with it: a piece's smoke or flame is the view's ambience's until then.
	var presets: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(VoxelLife.PRESETS))
	var holder := Node3D.new()
	holder.visible = false
	view.add_child(holder)
	for use: String in presets["uses"]:
		var spec: Dictionary = presets["uses"][use]
		_check(not (spec.get("ambience",[]) as Array).is_empty(),"%s has an ambience" % use)
		for entry: Dictionary in spec.get("ambience",[]):
			_check(String(entry.get("kind","")) in VoxelLife.AMBIENCE_KINDS,"%s's ambience kind %s is known" % [use,entry.get("kind","")])
		for piece: Dictionary in spec.get("pieces",[]):
			var node := Node3D.new()
			holder.add_child(node)
			_check(view.geometry.draw_look(view.geometry.shapes,node,piece.duplicate(true)),"%s's %s is a known piece" % [use,piece["kind"]])
		for name: String in spec.get("hangings",[]):
			var prop: Dictionary = {"kind":name.get_slice(":",0),"size":[48,16],"wall_mounted":true,"seed":1}
			if VoxelLife.HANGING_KINDS.has(prop["kind"]):
				prop.merge(VoxelLife.HANGING_KINDS[prop["kind"]],true)
			var node := Node3D.new()
			holder.add_child(node)
			_check(view.geometry.draw_look(view.geometry.shapes,node,prop),"%s's %s is a known hanging" % [use,name])
	# The new kinds draw (漏窗 patterns, 封条, 书摊, a tethered horse, a door ajar).
	for look: Dictionary in [{"kind":"seal_strip","size":[48,16],"wall_mounted":true},{"kind":"book_stall","size":[80,24]},{"kind":"tethered_horse","size":[32,48],"saddle":true},{"kind":"closed_door","size":[48,16],"ajar":true}]:
		var node := Node3D.new()
		holder.add_child(node)
		_check(view.geometry.draw_look(view.geometry.shapes,node,look),"%s is a known kind" % look["kind"])
	for pattern: String in ["rails","grid","bars","ice","fret","wan","diamond","coin"]:
		var node := Node3D.new()
		holder.add_child(node)
		var pieces: int = _pieces(view.geometry.shapes)
		VoxelArchitecture.lattice(view.geometry.shapes,node,Vector3.ZERO,Vector2(0.5,0.7),Vector3(0,0,1),pattern,"8a8a80")
		_check(_pieces(view.geometry.shapes)>pieces+2,"漏窗 pattern %s draws" % pattern)
	# A room's movements are planned the same every build, hung on what the room has.
	var anchors: Array[Dictionary] = [{"kind":"hanging_lantern","at":Vector2(100,100),"into":Vector2.ZERO,"elevation":0.0},{"kind":"forge","at":Vector2(200,150),"into":Vector2.ZERO,"elevation":0.0}]
	var spec: Array = [{"kind":"moths"},{"kind":"sparks"},{"kind":"incense"}]
	var plan: Dictionary = VoxelLife.plan_ambience(spec,Rect2(0,0,320,256),anchors,7)
	_check(plan==VoxelLife.plan_ambience(spec,Rect2(0,0,320,256),anchors,7),"the same room plans the same movements every build")
	_check(plan["dust"].size()==2 and plan["fall"].size()==1 and plan["smoke"].is_empty() and plan["made"]==3,"moths at the lamp, sparks up from the forge, incense haze loose in the middle (no censer): %s" % [plan])
	_check(float(plan["dust"][0].get("flit",0.0))>0.0 and absf(float(plan["dust"][0]["rect"][0])-74.0)<0.01 and plan["fall"][0]["up"],"the moths flit round the lamp's spot, the sparks rise")
	_check(VoxelLife.plan_ambience([],Rect2(0,0,320,256),anchors,7)["made"]==0,"an empty ambience (a room's override) stills the room")
	assertions += furnishings.assertions
	failures.append_array(furnishings.failures)
	# Both the saved state and gameplay RNG are unchanged by a camera or light toggle.
	session.set_process(false)
	var saved: String = GameSaveJsonCodec.encode(Work.capture(session)).text
	_click(tree,button)
	view.set_night(true,true)
	view._follow(0)
	view._update_occlusion()
	_check(GameSaveJsonCodec.encode(Work.capture(session)).text==saved,"view and night toggles change no saved values or RNG")
	session.set_process(true)
	# Every map has its voxel view now: leaving the world (back to the menu) gives the viewport back
	# as it was, its camera and MSAA.
	session.free()
	await _frames(tree,2)
	_check(tree.root.get_camera_3d()==null and tree.root.msaa_3d==initial_msaa,"leaving the world restores the viewport's camera and MSAA")
	return {"assertions":assertions,"failures":failures}

## Both floors and the bank share shaders. Each room keeps its own palette and
## uses its own finish, including the original materials when none is specified.
func _check_room_materials(view: WorldVoxelView) -> void:
	var config: Dictionary = view.layout.get("finish", {})
	var enabled := not config.is_empty()
	var finish := view.geometry.shapes.interior_finish
	var place := String(view.map.map_id())
	_check((finish != null) == enabled, "%s: the layout selects the finish" % place)
	var materials: Dictionary[Shader, ShaderMaterial] = {}
	var dyes: Array[Color] = []
	for mesh: MeshInstance3D in view.geometry.find_children("*", "MeshInstance3D", true, false):
		var mat := mesh.material_override as ShaderMaterial
		if mat != null and mat.shader in [VoxelGround.PLANKS, Textiles.WOVEN, PaperWindow.PAPER]:
			materials[mat.shader] = mat
			if mat.shader == Textiles.WOVEN:
				dyes.append(mat.get_shader_parameter("wool"))
	_check(materials.size() == 3, "%s: the original boards, woven cloth and paper windows" % place)
	if materials.size() != 3 or (finish != null) != enabled:
		return
	var floor_kind := "floor_shop" if view.geometry.terrain_cells.values().has("floor_shop") else "floor_wood"
	var wood: Array = view.layout["ground"][floor_kind]["colors"]
	var boards: ShaderMaterial = materials[VoxelGround.PLANKS]
	_check(boards.get_shader_parameter("dark_wood") == Color(String(wood[0]))
		and boards.get_shader_parameter("worn_wood") == Color(String(wood[-1])), "%s: the room's own plank colours" % place)
	for prop: Dictionary in view.layout["props"]:
		if prop.has("weave"):
			_check(Color(String(prop["cloth"])) in dyes, "%s: the %s weave retains its dye" % [place, prop["weave"]])
	_check((materials[PaperWindow.PAPER].get_shader_parameter("soft_light") == true) == enabled,
		"%s: soft window light follows this room's finish" % place)
	for shader: Shader in [VoxelGround.PLANKS, Textiles.WOVEN]:
		var mat: ShaderMaterial = materials[shader]
		var mask: Variant = mat.get_shader_parameter("finish_contact_map")
		var wear: Variant = mat.get_shader_parameter("surface_wear")
		if enabled:
			var local: Dictionary = config.get("local", {})
			var expected := Vector2(config["wear"], local.get("wear", config["wear"]))
			_check(mask == finish.contact and mat.get_shader_parameter("finish_contact_rect") == finish.bounds
				and wear is Vector2 and wear.is_equal_approx(expected),
				"%s: boards and rugs share the room's contact and wear" % place)
			if not local.is_empty():
				var boxes: PackedVector4Array = mat.get_shader_parameter("district_boxes")
				_check(mat.get_shader_parameter("district_count") == local["zones"].size()
					and boxes.slice(0, local["zones"].size()) == view.geometry.finish.bounds,
					"%s: boards and rugs use the same district as the paving" % place)
		else:
			_check(mask == null and wear == null, "%s: no inherited contact or wear" % place)


func _check_dust(view: WorldVoxelView, source: String) -> void:
	var field := view.geometry.shapes.interior_finish
	var material := view.geometry.shapes.ground_material as ShaderMaterial
	var tint: Color = material.get_shader_parameter("settled_dust")
	_check(tint.a > 0.0 and (tint.r > 0.7 if source == "millstone" else tint.r < 0.3),
		"pale chaff at the mill and charcoal at the forge")
	var image := field.contact.get_image()
	var area := field.bounds
	var covered := false
	var clear := false
	for piece: Node2D in view.map.get_node("Furnishings").get_children():
		if not piece.has_meta("footprint"):
			continue
		var uv := (piece.global_position / VoxelMapGeometry.UNIT - Vector2(area.x, area.y)) * Vector2(area.z, area.w)
		var sample := image.get_pixelv(Vector2i(uv * Vector2(image.get_size())))
		var look: Dictionary = piece.get_meta("look", {})
		if look.get("kind", "") == source:
			covered = sample.b > 0.9 and sample.r > 0.9
		elif sample.r > 0.9 and is_zero_approx(sample.b):
			clear = true
	_check(covered and clear, "%s: local residue does not follow every piece of furniture" % source)


func _check_hall_contact(view: WorldVoxelView) -> void:
	var finish := view.geometry.shapes.interior_finish
	_check(finish != null and view.geometry.finish.style == VoxelMapFinish.STYLES.find("warm") and finish.contact != null, "the inn's warm finish has a contact field")
	if finish == null or finish.contact == null:
		return
	var image := finish.contact.get_image()
	var area := finish.bounds
	var sample := func(at: Vector2) -> Color:
		var uv := (at / VoxelMapGeometry.UNIT - Vector2(area.x, area.y)) * Vector2(area.z, area.w)
		return image.get_pixelv(Vector2i(uv * Vector2(image.get_size())))
	var aisle: Color = sample.call(view.map.player_body.global_position)
	_check(is_zero_approx(aisle.r) and is_zero_approx(aisle.g), "no contact in the open aisle beside the waiter")
	for table: Dictionary in view.geometry.life._tables:
		var under: Color = sample.call(Vector2(table["at"][0], table["at"][1]))
		_check(under.r > 0.9, "the table at %s shelters the floor" % str(table["at"]))
	var cells := view.geometry.terrain_cells
	var wall := false
	for cell: Vector2i in cells:
		if cells[cell] in VoxelMapGeometry.WALLS:
			var edge: Color = sample.call(Vector2(cell))
			wall = edge.g > 0.9
			break
	_check(wall, "the wall channel follows the inn's actual wall cells")


func _check_mill(view: WorldVoxelView) -> void:
	var mill := view.geometry.find_child("RunningMill",true,false) as Mill
	_check(mill!=null,"the workplace has one hand mill")
	if mill==null:
		return
	var air := view.geometry.ambience
	var night := air.night
	air.night = 0.0
	mill._miller._process(0.0)
	mill._elapsed = 0.0 # Sample a feed stroke, not a pause between bursts.
	var before := mill._runner.rotation.y
	mill._process(0.25)
	_check(mill._miller.visible and before!=mill._runner.rotation.y,"the miller drives the upper stone by day")
	_check(mill._rice.any(func(grain: Node3D) -> bool: return grain.visible),"grain falls into the measure")
	air.night = 1.0
	mill._miller._process(0.0)
	before = mill._runner.rotation.y
	mill._process(0.25)
	_check(not mill._miller.visible and before==mill._runner.rotation.y,"the mill stops when the miller goes home")
	_check(not mill._rice.any(func(grain: Node3D) -> bool: return grain.visible),"no grain falls from the idle mill")
	air.night = night
	mill._miller._process(0.0)


func _check_hidden_floor(tree: SceneTree, session: WorldSessionController, map: WorldMapController, view: WorldVoxelView) -> void:
	var entry: Dictionary = view.geometry.passage_props[0]
	_check(not (entry["node"] as Node3D).visible and (entry["cover"] as Node3D).visible,"closed hidden passage shows floor, not stairs")
	_check(await MapPlaces.drive_to_zone(tree,map,&"snow.weapon_storage"),"weapon room remains reachable")
	var shelf: StringName = &"snow.weapon_storage.landmark.shelf"
	_check(map.select_landmark(shelf),"the empty shelf remains selectable")
	for i: int in 3:
		map.traverse_selected_portal()
	await _frames(tree,2)
	_check(map.is_portal_open(&"snow.weapon_storage.down") and (entry["node"] as Node3D).visible and not (entry["cover"] as Node3D).visible,"original three pushes reveal the recessed stairs")
	session.hidden_passages().advance(11.0)
	await _frames(tree,2)
	_check(not (entry["node"] as Node3D).visible and (entry["cover"] as Node3D).visible,"expiry restores floor cover")
	session.shared_ui().dismiss_current_panel()

func _pieces(shapes) -> int:
	var count: int = 0
	for entry: Dictionary in shapes.batches.values():
		count += (entry["transforms"] as Array).size()
	return count

func _click(tree: SceneTree, button: Button) -> void:
	var click := InputEventMouseButton.new()
	click.position = button.get_global_rect().get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	tree.root.push_input(click,true)
	click.pressed = false
	tree.root.push_input(click,true)

func _clear_floor(map: WorldMapController, zone: StringName) -> Vector2:
	var area: Rect2 = MapPlaces.zone_rect(map,zone).grow(-80)
	var grid: WorldNpcWalker.Grid = MapRoute.grid(map,MapPlaces.npc_bodies(map))
	var candidates: Array[Vector2] = []
	for y: int in range(int(area.position.y),int(area.end.y),32):
		for x: int in range(int(area.position.x),int(area.end.x),32):
			var at := Vector2(x,y)
			var clear: bool = true
			for dy: int in [-40,0,40]:
				for dx: int in [-40,0,40]:
					var cell: Vector2i = grid.cell_of(at+Vector2(dx,dy))
					clear = clear and grid._astar.is_in_boundsv(cell) and not grid._astar.is_point_solid(cell)
			if clear:
				candidates.append(at)
	candidates.sort_custom(func(a: Vector2,b: Vector2) -> bool: return a.distance_squared_to(area.get_center())<b.distance_squared_to(area.get_center()))
	return candidates[0] if not candidates.is_empty() else Vector2.INF

func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.physics_frame
		await tree.process_frame

func _check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures.append(label)
