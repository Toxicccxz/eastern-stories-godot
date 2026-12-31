class_name ScenicSpot
extends RefCounted

## A place to sit within an existing zone. Reuse an outlook's anchor and caption
## where there is one. A bank can sit a little way back from a waterside landmark.
var zone_id: StringName
var point: StringName
var offset := Vector2.ZERO
var reach: int = 92
var drift: String
var night_drift: String
var id: StringName:
	get: return StringName("scenic." + String(zone_id))
var title: String:
	get:
		var outlook := WorldOutlook.at_zone(zone_id)
		return outlook.title if outlook != null else GameContent.catalog().zone(zone_id).display_name

static var _spots: Dictionary[StringName, ScenicSpot] = {}


static func at_zone(zone: StringName) -> ScenicSpot:
	if _spots.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/common/scenic_spots.json"))
		for key: String in data.spots:
			var row: Dictionary = data.spots[key]
			var spot := ScenicSpot.new()
			spot.zone_id = StringName(key)
			spot.point = StringName(row.point) if row.has("point") else WorldOutlook.at_zone(spot.zone_id).point
			if row.has("offset"):
				spot.offset = Vector2(row.offset[0], row.offset[1])
			spot.reach = int(row.get("reach", spot.reach))
			spot.drift = row.drift
			spot.night_drift = row.night_drift
			_spots[spot.zone_id] = spot
	return _spots.get(zone)
