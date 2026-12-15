class_name WorldServiceKinds
extends RefCounted

## ServiceDefinition.kind → the runtime rules for that kind.
const SCRIPTS: Dictionary[StringName, Script] = {
	&"bank": preload("res://runtime/world/services/bank_service.gd"),
	&"work": preload("res://runtime/world/services/work_service.gd"),
	&"hockshop": preload("res://runtime/world/services/hockshop_service.gd"),
	&"water": preload("res://runtime/world/services/water_service.gd"),
	&"dance": preload("res://runtime/world/services/dance_service.gd"),
	&"act": preload("res://runtime/world/services/act_service.gd"),
	&"bounty": preload("res://runtime/world/services/bounty_service.gd"),
	&"coach": preload("res://runtime/world/services/coach_service.gd"),
	&"knock": preload("res://runtime/world/services/knock_service.gd"),
}


static func create(kind: StringName) -> WorldService:
	var script: Script = SCRIPTS.get(kind)
	return null if script == null else script.new() as WorldService
