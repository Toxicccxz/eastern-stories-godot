class_name WorldOutlook
extends RefCounted

## The view from an existing point on the physical map. No teleport or new location.
var point: StringName
var title: String
var line: String
var zoom: float
static var _spots: Dictionary[StringName, WorldOutlook] = {}


static func at_zone(zone: StringName) -> WorldOutlook:
	if _spots.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/common/outlooks.json"))
		for key: String in data.spots:
			var row: Dictionary = data.spots[key]
			var spot := WorldOutlook.new()
			spot.point = StringName(row.point)
			spot.title = row.name
			spot.line = row.line
			spot.zoom = float(row.zoom)
			_spots[StringName(key)] = spot
	return _spots.get(zone)
