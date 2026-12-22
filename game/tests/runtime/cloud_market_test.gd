extends "res://tests/runtime/city_doors_test.gd"

## The market follows the player's walk from the gate. Only the two keepers
## already modelled behind their counters appear, and neither is a second shop.
const STALLS: Dictionary[StringName, String] = {
	&"cloud.nwroad1.meat": "郑屠夫",
	&"cloud.nwroad1.tea": "入口微涩",
	&"cloud.nwroad2.cakes": "回甘",
	&"cloud.nwroad3.greens": "青蛙",
	&"cloud.nwroad3.pottery": "裂纹",
	&"cloud.nroad1.straw": "湿石头",
	&"cloud.nroad2.fruit": "橘油",
	&"cloud.nroad2.toys": "倒转",
}


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	TestDay.use()
	var session: WorldSessionController = await _session(tree, 19)
	session.wait_until_phase([&"sunrise"])
	var map: WorldMapController = await _enter(tree, session, &"cloud.entrance", &"cloud.entrance.coach_arrival")
	_check(map != null and map.service(&"cloud.entrance.coach") != null, "arrive by coach")
	if map != null:
		await _market(tree, session, map)
	session.free()
	await tree.process_frame
	TestDay.restore()
	return {"assertions": _count, "failures": _failures.duplicate()}


func _market(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	var ui: SharedGameplayUI = session.shared_ui()
	var state: CharacterState = session.player_runtime().state
	var view := map.get_node("MapView") as WorldVoxelView
	_check(_said(_recent(ui), "头锅新茶"), "the opening cry reaches the gate")
	session.wait_until_phase([&"morning"])
	await _settle(tree)
	_check(_said(_recent(ui), "先尝后买"), "the daytime call")
	var lines: int = ui.log_lines().size()
	map.traffic.advance(3.0)
	_check(ui.log_lines().size() == lines, "no repeated hawking at the gate")
	_check(_count_in(session, &"cloud.nwroad3", &"common.npc.garrison") == 2, "both guards at the middle market")
	_stock(view, true)
	state.recovery.water = 0
	for id: StringName in STALLS:
		var act := map.service(id) as ActService
		_check(act != null and act.offers_player(), "open " + id)
		if act == null:
			continue
		_check(await MapPlaces.drive(tree, map, act.anchor()), "walk to %s at %s from %s" % [id, act.anchor(), map.player_body.global_position])
		await _settle(tree)
		_check(not act.context_title().is_empty(), "action at " + id)
		act.interact()
		_check(_said(_recent(ui), STALLS[id]), "tried " + id)
		if id == &"cloud.nwroad1.tea":
			_check(state.recovery.water == 5, "a small tasting cup")
			act.interact()
			_check(state.recovery.water == 5 and _said(_recent(ui), "碧海银针"), "one sample, then directions")
	await _round_trip(tree, session, "the market after sampling the tea")
	for phase: StringName in [&"evening", &"night", &"midnight", &"dawn"]:
		session.wait_until_phase([phase])
		await _settle(tree)
		var open: bool = phase in [&"evening", &"dawn"]
		_stock(view, open)
		for id: StringName in STALLS:
			_check((map.service(id) as ActService).offers_player() == open, "%s at %s" % [id, phase])


func _stock(view: WorldVoxelView, open: bool) -> void:
	var stocked: int = 0
	var packed: int = 0
	for entry: Dictionary in view.geometry.staged_props:
		if entry.look.kind == "stall" and entry.node.visible:
			if entry.look.get("packed", false):
				packed += 1
			else:
				stocked += 1
	_check(stocked + packed == 8 and (stocked if open else packed) == 8, "all eight counters change together (%d open, %d packed)" % [stocked, packed])
	var keepers: Array[Node] = view.geometry.find_children("StallKeeper", "Node3D", true, false)
	_check(keepers.size() == 2, "just the tea and cake sellers")
	for seller: Node3D in keepers:
		_check(seller.is_visible_in_tree() == open, "the keeper leaves with the goods")
