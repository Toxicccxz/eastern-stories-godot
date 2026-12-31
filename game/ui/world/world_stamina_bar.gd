class_name WorldStaminaBar
extends BattleHudPaint

## 脚力 is separate from 精气神. A slim stroke follows the feet through either camera angle,
## stays while breath returns and fades once full. The map owns the actual stride and cost.
const FADE_SECONDS := 0.35
const DROP := 14.0
const WIDTH := 100.0
const RESERVE_SECONDS := 1.5
var _fraction: float = 1.0
var _reserve: float = 0.0
var _announce: float = 0.0


func _init() -> void:
	super()
	name = "StaminaBar"
	size = Vector2(WIDTH, 10)
	modulate.a = 0.0
	hide()


func follow(ui: SharedGameplayUI, map: WorldMapController, delta: float) -> void:
	if not ui.visible or map == null or ui.menu.is_presented() or ui.panel_open() or ui.dialogue_box.is_open() or ui.scene_covered() or ui.card_over():
		hide()
		modulate.a = 0.0
		return
	var body: WorldCharacterBody2D = map.runtime_player_body()
	if body == null:
		hide()
		return
	var left := body.stamina_fraction()
	var extra := body.stamina_reserve()
	# Show the golden extension on receiving it and while travelling, not forever.
	if extra > _reserve:
		_announce = RESERVE_SECONDS
	else:
		_announce = maxf(0.0, _announce - delta)
	if left < 1.0 or body.gliding or _announce > 0.0:
		modulate.a = 1.0
	elif modulate.a > 0.0:
		modulate.a = maxf(0.0, modulate.a - delta / FADE_SECONDS)
	else:
		hide()
		return
	if left != _fraction or extra != _reserve:
		_fraction = left
		_reserve = extra
		size.x = WIDTH + ceilf(_reserve * WIDTH)
		queue_redraw()
	var feet := map.screen_position(body.global_position)
	var at := feet + Vector2(-WIDTH * 0.5, DROP)
	var room := get_viewport().get_visible_rect().grow(-4.0)
	position = at.clamp(room.position, room.end - size).round()
	show()


func _draw() -> void:
	ci = get_canvas_item()
	var ink := stroke_of("Ground", WIDTH, size.y, 5.0)
	var jade := stroke_of("Breath", WIDTH - 6.0, size.y - 4.0, 3.0)
	var filled := jade.w * _fraction
	lay(ink, Vector2.ZERO, 0.0, ink.w, Color("102627ed"))
	lay(jade, Vector2(3, 2), 0.0, filled, Color("48b7a7"))
	lay(jade, Vector2(3, 2), maxf(0.0, filled - 4.0), filled, Color("ceffdf"))
	if _reserve > 0.0:
		var bonus := _reserve * WIDTH
		lay(ink, Vector2(WIDTH - 3.0, 0), 0.0, bonus + 3.0, Color("312719ed"))
		lay(jade, Vector2(WIDTH - 2.0, 2), 0.0, bonus, GOLD_PALE)
