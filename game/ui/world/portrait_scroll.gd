class_name PortraitScroll
extends Control
## The 角色 page's 画轴 look (角色页重做): the player's 立绘 on a hanging scroll — a rod, old paper
## between two bands of silk, a roller at its foot — let down as the page opens. The picture is
## shown at a whole multiple of its own pixels, so every pixel stays square.

const ROD: float = 10.0
const SILK: float = 16.0

var picture: Texture2D
## How far the scroll has been let down as the page opens (0 rolled up .. 1 hanging).
var unrolled: float = 1.0:
	set(value):
		if not is_equal_approx(unrolled, value):
			unrolled = value
			queue_redraw()
var _stains: PackedVector3Array = []


func _init() -> void:
	name = "PortraitScroll"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 220
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in 22:
		_stains.append(Vector3(rng.randf(), rng.randf(), rng.randf()))


func show_portrait(texture: Texture2D) -> void:
	if texture != picture:
		picture = texture
		queue_redraw()


func _draw() -> void:
	if size.x < 40.0 or size.y < 60.0:
		return
	var wide: float = minf(size.x - 12.0, size.y * 0.62)
	var left: float = (size.x - wide) * 0.5
	var foot: float = lerpf(ROD + 14.0, size.y - ROD, clampf(unrolled, 0.0, 1.0))
	# The cord and the nail it hangs by.
	draw_polyline(PackedVector2Array([Vector2(left + wide * 0.2, ROD * 0.5 + 4.0), Vector2(size.x * 0.5, 0.0), Vector2(left + wide * 0.8, ROD * 0.5 + 4.0)]), Color(UiPalette.PAPER_SIDE, 0.8), 1.5)
	# Silk, then the paper inside it.
	var silk := Rect2(left, ROD, wide, foot - ROD)
	draw_rect(silk.grow(2.0), Color(0, 0, 0, 0.45))
	draw_rect(silk, Color("5b6b62"))
	draw_rect(Rect2(silk.position, Vector2(silk.size.x, 6.0)), Color("46544c"))
	var paper := Rect2(left + SILK, ROD + SILK * 1.6, wide - SILK * 2.0, maxf(0.0, foot - ROD - SILK * 2.6))
	if paper.size.y > 0.0:
		draw_rect(paper, UiPalette.PAPER.darkened(0.08))
		draw_rect(paper, UiPalette.PAPER_SIDE, false, 1.0)
		for stain: Vector3 in _stains:
			var at := Vector2(paper.position.x + stain.x * paper.size.x, paper.position.y + stain.y * (size.y - ROD * 2.0 - SILK * 2.6))
			if at.y < paper.end.y - 4.0:
				var wide_stain: float = 2.0 + stain.z * 10.0
				draw_rect(Rect2(at, Vector2(wide_stain, 2.0 + stain.z * 3.0)).intersection(paper), Color(UiPalette.PAPER_SIDE, 0.16 + stain.z * 0.14))
		if picture != null:
			var whole := Vector2(paper.size.x - 8.0, size.y - ROD * 2.0 - SILK * 2.6 - 6.0)
			var scale_now: float = maxf(1.0, get_viewport().get_stretch_transform().get_scale().x) if is_inside_tree() else 1.0
			var shown: Vector2 = PersonPortraits.fitted(Vector2i(picture.get_size()), whole * scale_now, scale_now)
			var at := Vector2(roundf(paper.position.x + (paper.size.x - shown.x) * 0.5), size.y - ROD - SILK - 3.0 - shown.y)
			var seen: float = clampf(paper.end.y - at.y, 0.0, shown.y)
			if seen > 0.0:
				var share: float = seen / shown.y
				draw_texture_rect_region(picture, Rect2(at, Vector2(shown.x, seen)), Rect2(Vector2.ZERO, Vector2(picture.get_size().x, picture.get_size().y * share)))
	# The rod it hangs from and the roller at its foot.
	_rod(Rect2(left - 8.0, 0.0, wide + 16.0, ROD))
	_rod(Rect2(left - 12.0, foot - 2.0, wide + 24.0, ROD + 2.0))


func _rod(rod: Rect2) -> void:
	draw_rect(rod.grow(1.0), Color(0, 0, 0, 0.5))
	draw_rect(rod, UiPalette.WOOD)
	draw_rect(Rect2(rod.position, Vector2(rod.size.x, 3.0)), UiPalette.PLANK)
	draw_rect(Rect2(rod.position.x, rod.end.y - 3.0, rod.size.x, 3.0), UiPalette.WOOD_SIDE)
	for end: float in [rod.position.x, rod.end.x - 6.0]:
		draw_rect(Rect2(end, rod.position.y - 1.0, 6.0, rod.size.y + 2.0), UiPalette.BRONZE)
