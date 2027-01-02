class_name PersonPortraits
extends RefCounted

## The people's 立绘 (DECISIONS「人物外观」): flat-colour pixel pictures without outlines, one set
## per person by NPC definition id (the player's `player.male` / `player.female`), under
## res://assets/portraits/: `<id>_full.png` (128×256, the 查看 popup) and `<id>_bust.png`
## (128×128, the dialogue box; an NPC's turned to the left, the player's to the right), some with
## `<id>_bust_smile.png` and `<id>_bust_angry.png`. Someone without one shows none.

const DIR: String = "res://assets/portraits/"
const FULL: String = "full"
const BUST: String = "bust"
## The pictures' own sizes: shown at whole multiples only, so every pixel stays square.
const FULL_SIZE := Vector2i(128, 256)
const BUST_SIZE := Vector2i(128, 128)

static var _cache: Dictionary = {}


## `<id>_<kind>`'s picture, or null.
static func texture(id: String, kind: String) -> Texture2D:
	return _texture_at("%s%s_%s.png" % [DIR, id, kind])


## An optional image of the hair or hand beyond the bust's edges. The matching
## 128×128 area at the top centre is transparent, leaving the face untouched.
static func bust_sides(picture: Texture2D) -> Texture2D:
	if picture == null or not picture.resource_path.begins_with(DIR):
		return null
	return _texture_at(DIR + "sides/" + picture.resource_path.get_file())


static func _texture_at(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var found: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_cache[path] = found
	return found


static func full(id: String) -> Texture2D:
	return texture(id, FULL)


## The bust with `expression` ("smile", "angry"), else the plain one.
static func bust(id: String, expression: String = "") -> Texture2D:
	if not expression.is_empty() and expression != "plain":
		var face: Texture2D = texture(id, "%s_%s" % [BUST, expression])
		if face != null:
			return face
	return texture(id, BUST)


## The player's pictures' id by their gender (CharacterState's).
static func player_id(gender: String) -> String:
	return "player.female" if gender == CharacterState.GENDER_FEMALE else "player.male"


## The id an NPC's pictures go by: its definition's, without a spawn's number; for a role whose
## gender is drawn (旅客, traveller.c) `<id>.male` / `<id>.female` when those pictures exist.
## In a `session`, the pictures of the card the person is wearing now (PersonLooks.dressed_in()).
## A paged line may name an outfit of its own, such as "night" inside a room in a story.
static func npc_id(npc: NpcRuntimeState, session: WorldSessionController = null, outfit: String = "") -> String:
	if npc == null:
		return ""
	var gender: StringName = npc.character_state.gender if npc.character_state != null else &""
	return for_definition(npc.definition(), session, gender, outfit)


## The same appearance key supplies the portrait and the description alongside it.
static func for_definition(definition: NpcDefinition, session: WorldSessionController, gender: StringName, outfit: String = "") -> String:
	var shown: String = PersonLooks.shown_id(String(NpcDefinition.unnamed_id(definition.definition_id)))
	var id: String = PersonLooks.dressed_in(session, shown) if outfit.is_empty() else shown + "." + outfit
	var sexed: String = PersonLooks.with_sex(id, String(gender))
	return sexed if sexed != id and full(sexed) != null else id


## The face an NPC talks with: smiling when friendly (ES2 attitude "friendly"), angry when it
## attacks on sight ("aggressive", "killer"), else its plain one.
static func expression(npc: NpcRuntimeState) -> String:
	if npc == null:
		return ""
	match npc.definition().attitude:
		NpcDefinition.Attitude.FRIENDLY:
			return "smile"
		NpcDefinition.Attitude.AGGRESSIVE, NpcDefinition.Attitude.KILLER:
			return "angry"
	return ""


## The largest whole multiple of `native` (picture pixels) that fits `room` (screen pixels) at
## the canvas's `scale` (screen pixels per canvas unit), at least 1; returned in canvas units.
static func fitted(native: Vector2i, room: Vector2, scale: float) -> Vector2:
	var times: int = maxi(1, floori(minf(room.x / native.x, room.y / native.y) + 0.001))
	return Vector2(native) * times / maxf(scale, 0.001)
