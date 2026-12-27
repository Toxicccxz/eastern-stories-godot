class_name PlayerPortrait
extends TextureRect
## The same full-length 立绘 on the scroll and in 在身. Keep just the current outfit's
## poses. Reading another row, switching language or refreshing stats never repaints it.

const Outfit := preload("res://ui/world/portrait_outfit.gd")
const PRIMARY: StringName = &"#primary"
const SECONDARY: StringName = &"#secondary"
const CYCLE: float = 3.8
const RISE: float = 0.42

var _wearer: String
var _items: Dictionary[StringName, StringName] = {}
var _poses: Array[Texture2D] = []
var _seconds: float = 0.0


func _init() -> void:
	name = "PlayerPortrait"
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(_update_motion)


func _ready() -> void:
	_update_motion()


func dress(wearer: String, items: Dictionary[StringName, StringName]) -> void:
	if wearer == _wearer and items == _items:
		return
	_wearer = wearer
	_items = items.duplicate()
	_poses.clear()
	texture = null
	var source: Texture2D = null if wearer.is_empty() else PersonPortraits.full(wearer)
	if source != null:
		var outfit := Outfit.new()
		outfit.paint(source.get_image(), wearer == PersonPortraits.player_id(CharacterState.GENDER_FEMALE), items)
		for step: int in 5:
			_poses.append(ImageTexture.create_from_image(outfit.pose(step)))
		_process(0.0)
	_update_motion()


func _update_motion() -> void:
	set_process(is_visible_in_tree() and not _poses.is_empty() and GameContent.catalog().pacing().feel.menu_fade_seconds > 0.0)


## A shorter intake, then a slower exhale. Each pose stays on the original pixel grid.
func _process(delta: float) -> void:
	_seconds = fposmod(_seconds + delta, CYCLE)
	var phase: float = _seconds / CYCLE
	var breath: float = phase / RISE if phase < RISE else (1.0 - phase) / (1.0 - RISE)
	var frame: int = roundi((1.0 - cos(PI * breath)) * 2.0)
	if texture != _poses[frame]:
		texture = _poses[frame]
