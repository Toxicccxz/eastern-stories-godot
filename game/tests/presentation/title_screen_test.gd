extends RefCounted

## The title (DECISIONS「标题画面」): title_screen.json in the catalog, the ink lettering from
## its baked masks (one language at a time), the title shown while no journey runs and only then,
## the menu's own buttons switching landscapes without interrupting the walk, and a start going ahead at once while the ink lifts off over it.
const ShellTests = preload("res://tests/application/application_shell_test.gd")
const Terrace := preload("res://presentation/title/breeze/terrace.gd")
const Egret := preload("res://presentation/voxel/props/voxel_egret.gd")
const Cookfire := preload("res://presentation/voxel/props/voxel_cookfire.gd")
const Trail := preload("res://presentation/title/breeze/trail.gd")
const Traveler := preload("res://presentation/title/breeze/traveler.gd")
const SHELL_SCENE: PackedScene = preload("res://scenes/application/application_shell.tscn")

var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	_test_data()
	_test_road()
	_test_crest()
	_test_logo_blocks()
	await _test_wide_screens(tree)
	await _test_shell(tree)
	return {"assertions": assertions, "failures": failures}


func _check(condition: bool, message: String) -> bool:
	assertions += 1
	if not condition:
		failures.append(message)
	return condition


func _test_road() -> void:
	var trail := Trail.new()
	var laps := 0
	var smooth := true
	var turned_left := false
	var turned_right := false
	# Cover more than three complete bends at the menu's walking pace.
	for i: int in ceili(4.0 * Trail.LENGTH * 30.0 / Trail.SPEED):
		var at := trail.progress
		var centre := trail.section(0.0).x
		var angle := trail.heading(0.0)
		var verge := trail.section(5.0)
		var distance := trail.distance
		trail.advance(1.0 / 30.0, 0.0)
		turned_left = turned_left or trail.heading(0.0) > 0.12
		turned_right = turned_right or trail.heading(0.0) < -0.12
		if trail.progress < at:
			laps += 1
			smooth = smooth and absf(centre - trail.section(0.0).x) < 0.02
			smooth = smooth and absf(angle - trail.heading(0.0)) < 0.02
			smooth = smooth and verge.distance_to(trail.section(5.0)) < 0.1
			smooth = smooth and is_equal_approx(trail.distance - distance, Trail.SPEED / 30.0)
			smooth = smooth and trail.offset(0.0) < 0.0 and trail.offset(0.0) > -0.06
	_check(laps >= 3 and smooth, "the feet and visible road keep moving through three seams")
	_check(turned_left and turned_right, "the traveler follows the bends in both directions")


func _test_crest() -> void:
	var trail := Trail.new()
	var summit := Trail.ground(Trail.CENTRE.x, Trail.SUMMIT)
	var foot := Trail.ground(Trail.CENTRE.x, 0.0)
	var verge := Trail.ground(Trail.CENTRE.x + 4.0, Trail.SUMMIT)
	_check(summit.y > foot.y and summit.y > verge.y and is_zero_approx(foot.y), "the road rises gently in front and falls away at the sides")
	var far := Trail.START + Trail.LENGTH
	var edge := trail.section(far)
	var post := Trail.ground(edge.x - edge.y - 0.66, far)
	var top := post + Trail.tangent(post).y * 1.8
	# The crown must cut the sight line to the lantern before it wraps.
	var eye := Terrace.EYE + Vector3(0.32, 0.055, -0.17)
	var ray := eye.lerp(top, (Trail.FOOT_Z - 11.0 - eye.z) / (top.z - eye.z))
	_check(Trail.ground(ray.x, 11.0).y > ray.y, "the far bank hides the tallest sign at the seam")
	var crest := trail.section(12.0)
	var on_axis := is_equal_approx(crest.x / (12.0 - Trail.FOOT_Z), Terrace.Valley.road(36.0) / 36.0)
	_check(on_axis and is_equal_approx(Terrace.Valley.road(-Trail.GATE.z), Trail.GATE.x), "the near road aims at the far climb and it ends under the arch")


func _test_data() -> void:
	var definition: TitleScreenDefinition = GameContent.catalog().title_screen()
	if not _check(definition != null, "title_screen.json is in the catalog"):
		return
	_check(definition.rotation == [&"maples", &"pavilion", &"inn", &"market", &"skiff", &"egret", &"harbor", &"camp", &"hearth"], "the nine close-ups in order, apart from New Game")
	_check(definition.trail_weather in TitleScreenDefinition.WEATHERS, "a known weather for the trail")
	for place: StringName in definition.rotation:
		_check(definition.close_ups[place].weather in TitleScreenDefinition.WEATHERS, "%s drifts a known weather" % place)
	for language: String in ["zh_CN", "zh_Hant", "en", "ko", "ja", "ru", "pt_BR", "es", "fr"]:
		_check(ResourceLoader.exists(definition.logo_for(language)), "a logo mask for %s" % language)
	_check(definition.logo_for("ko") != definition.logo_for("en") and definition.logo_for("ja") != definition.logo_for("en") and definition.logo_for("ru") != definition.logo_for("en") and definition.logo_for("pt_BR") != definition.logo_for("en") and definition.logo_for("es") != definition.logo_for("en") and definition.own_title("ko") and definition.own_title("ja") and definition.own_title("ru") and definition.own_title("pt_BR") and definition.own_title("es") and definition.own_title("zh_CN") and definition.own_title("zh_Hant") and not definition.own_title("en") and not definition.own_title("fr"), "Chinese, Korean, Japanese, Russian, Portuguese and Spanish lead with titles of their own; English and the rest with the English one")
	for language: String in ["zh_CN", "zh_Hant", "ko", "ja", "ru", "pt_BR", "es"]:
		_check(definition.line_for(language) == "EASTERN STORIES", "%s leads with its own title, English under it (owner 2026-11-22)" % language)
	for language: String in ["en", "fr"]:
		_check(definition.line_for(language) == "东方故事", "%s leads with the English title, the Chinese under it" % language)
	_check(ResourceLoader.exists(definition.seal_for("zh_CN")) and definition.seal_for("en") == "", "侠 on the Chinese seal; no Chinese on another language's")
	var errors: Array[String] = []
	var shot := {"map": "waterfog.mountain", "frame": "dusk", "focus": [8, 8], "height": 20, "span": 150, "yaw": 0, "pitch": 15}
	var record := {"close_ups": {"pavilion": shot}, "rotation": ["pavilion"]}
	for order: Array in [[], ["pavilion", "pavilion"], ["pavilion", "atlas"], ["trail"]]:
		record["rotation"] = order
		TitleScreenDefinition.from_record(ContentRecordReader.new(record, "test", errors))
		_check(not errors.is_empty() and "rotation" in errors[0], "invalid scenery order rejected: %s" % [order])
		errors.clear()
	record["rotation"] = ["pavilion"]
	record["logo_width_px"] = 10
	record["trail_weather"] = "rain"
	shot["weather"] = "storm"
	shot["crop"] = [0, 32, 64, 16]
	TitleScreenDefinition.from_record(ContentRecordReader.new(record, "test", errors))
	_check(errors.size() == 4, "unknown weather on either view, inverted bounds and a tiny logo are refused: %s" % [errors])


func _test_gait(walker: Traveler) -> void:
	# Measure the mesh pivots in the traveler's frame, not the pose inputs.
	# The sole rolls from heel to toe, with both feet down at the exchange.
	var planted := true
	var both_down := false
	var lifted: Array[bool] = [false, false]
	var heel_start := Vector3.ZERO
	for frame: int in 100:
		var distance := frame * (2.0 * Traveler.STEP / 100.0)
		walker.pose(distance / Trail.SPEED, 0.5, distance)
		var contacts := 0
		for i: int in 2:
			var boot := walker.global_transform.affine_inverse() * walker._boots[i].global_transform
			var heel := boot * Vector3(0, -Traveler.SOLE, Traveler.HEEL)
			var toe := boot * Vector3(0, -Traveler.SOLE, Traveler.TOE)
			var bottom := minf(heel.y, toe.y)
			planted = planted and bottom >= -0.001
			if bottom < 0.001:
				contacts += 1
			elif bottom > 0.025:
				lifted[i] = true
			if i == 0 and frame == 0:
				heel_start = heel
			if i == 0 and frame == 15:
				_check(heel.distance_to(heel_start + Vector3.BACK * distance) < 0.001, "the planted heel travels with the paving despite the weight shift")
		planted = planted and contacts > 0
		both_down = both_down or contacts == 2
	_check(planted and both_down and lifted[0] and lifted[1], "both feet take a turn, share the load and clear the ground without sinking")
	var time := 11.5 if walker._heroine else 5.0
	var touch := Vector3.ZERO
	var last := Vector3.ZERO
	var smooth := true
	for i: int in 21:
		var at := time + i / 60.0
		walker.pose(at, 0.76, at * Trail.SPEED, -0.17)
		var hand := walker._wrists[0].global_transform * Vector3(0, -0.05, 0)
		var local := walker._head.to_local(hand)
		if i == 0:
			touch = local
		else:
			smooth = smooth and local.distance_to(last) < 0.01
		last = local
	if walker._heroine:
		_check(smooth and last.x < -0.15 and last.z > touch.z + 0.045, "the hand brushes back beside the ear")
	else:
		_check(smooth and last.distance_to(Vector3(-0.377, 0.24, -0.055)) < 0.035 and last.distance_to(touch) < 0.025, "the hand follows the brim through a step")


## The lettering: a large antialiased mask (ink in red, the ink blurred wide in green) inked by
## its shader, the other language spaced out under it, the seal stamped only after the writing,
## black ink until the light has passed, all gone once it has lifted off.
func _test_logo_blocks() -> void:
	var definition: TitleScreenDefinition = GameContent.catalog().title_screen()
	var mask: Texture2D = load(definition.logo_for("zh_CN")) as Texture2D
	var image: Image = mask.get_image()
	var greys: Dictionary = {}
	var blurred: bool = false
	for x: int in range(0, image.get_width(), 3):
		var pixel: Color = image.get_pixel(x, image.get_height() / 2)
		greys[roundi(pixel.r * 255.0)] = true
		blurred = blurred or (pixel.g > 0.05 and pixel.r < 0.01)
	_check(image.get_width() >= 800 and greys.size() > 8, "a large mask that keeps its antialiased edge: %d wide, %d greys" % [image.get_width(), greys.size()])
	_check(blurred, "with the ink blurred wide beside it, past the ink's own edge")
	_check(definition.line_for("zh_CN") == "EASTERN STORIES" and definition.line_for("en") == "东方故事", "the other language spaced out under the title")
	_check(definition.line_for("ja") == "EASTERN STORIES" and ResourceLoader.exists(definition.seal_for("ja")), "日本語 leads with its own 東方物語 (故事 is an anecdote there), English under it, the 侠 seal")
	_check(definition.line_for("ru") == "EASTERN STORIES" and ResourceLoader.exists(definition.seal_for("ru")), "Русский leads with its own Восточные истории, English under it, the 侠 seal (owner 2026-11-27)")
	_check(definition.line_for("pt_BR") == "EASTERN STORIES" and ResourceLoader.exists(definition.seal_for("pt_BR")), "Português leads with its own Histórias do Oriente, English under it, the 侠 seal (owner 2026-11-28)")
	_check(definition.line_for("es") == "EASTERN STORIES" and ResourceLoader.exists(definition.seal_for("es")), "Español leads with its own Historias de Oriente, English under it, the 侠 seal (owner 2026-11-28)")
	# The title asks the TranslationServer, which calls Español (Latinoamérica) es.
	var shown: String = TranslationServer.get_locale()
	TranslationServer.set_locale("es_419")
	_check(definition.logo_for(TranslationServer.get_locale()) == definition.logo_for("es"), "es_419 finds the Spanish title under es")
	TranslationServer.set_locale("es_ES")
	_check(definition.logo_for(TranslationServer.get_locale()) == definition.logo_for("es") and definition.seal_for(TranslationServer.get_locale()) == definition.seal_for("es") and definition.line_for(TranslationServer.get_locale()) == "EASTERN STORIES", "Español (España) shows the same Historias de Oriente, seal and English line (%s)" % TranslationServer.get_locale())
	TranslationServer.set_locale(shown)
	var logo := TitleLogo.new()
	logo.build(definition.logo_for("zh_CN"), definition.seal_for("zh_CN"), definition.line_for("zh_CN"), true)
	var letters: TextureRect = logo.get_node("LogoView/Letters") as TextureRect
	var seal: TextureRect = logo.get_node("LogoView/Seal") as TextureRect
	var line: Label = logo.get_node("LogoView/Line") as Label
	if _check(letters != null and seal != null and line != null, "the lettering, its seal and the line under it"):
		var ink: ShaderMaterial = letters.material as ShaderMaterial
		_check(ink != null and ink.shader == TitleLogo.INK and ink.get_shader_parameter("mask") == letters.texture, "inked by its shader from the mask")
		_check(is_equal_approx(float(ink.get_shader_parameter("dry")), TitleLogo.DRY), "brush lettering shows its dry streaks")
		_check(seal.visible and line.text == "EASTERN STORIES", "侠 on the Chinese title, EASTERN STORIES under it")
		logo.write = 0.5
		logo._process(0.0)
		var seal_mat: ShaderMaterial = seal.material as ShaderMaterial
		_check(float(seal_mat.get_shader_parameter("fade")) < 0.01 and line.modulate.a < 0.01, "half written: neither the line nor the seal yet")
		logo.write = 1.0
		logo._process(0.0)
		_check(float(seal_mat.get_shader_parameter("fade")) > 0.99 and line.modulate.a > 0.99 and seal.scale.is_equal_approx(Vector2.ONE), "written: the line up and the seal stamped")
		var dim: ShaderMaterial = (logo.get_node("Dim") as ColorRect).material as ShaderMaterial
		_check(line.modulate.r < 0.2 and float(dim.get_shader_parameter("strength")) < 0.01, "black ink on the clouds, no dusk yet")
		logo.lit = 1.0
		logo._process(0.0)
		_check(line.modulate.r > 0.9 and float(dim.get_shader_parameter("strength")) > 0.99, "the light has passed: white, on the dusk")
		logo.burn = 1.15
		logo._process(0.0)
		_check(float(seal_mat.get_shader_parameter("fade")) < 0.01 and line.modulate.a < 0.01 and float(dim.get_shader_parameter("strength")) < 0.01, "lifted off: nothing left")
	var english := TitleLogo.new()
	english.build(definition.logo_for("en"), definition.seal_for("en"), definition.line_for("en"), true)
	var plain: ShaderMaterial = (english.get_node("LogoView/Letters") as TextureRect).material as ShaderMaterial
	_check(not (english.get_node("LogoView/Seal") as TextureRect).visible and (english.get_node("LogoView/Letters") as TextureRect).texture != letters.texture and is_equal_approx(float(plain.get_shader_parameter("dry")), TitleLogo.DRY), "English is its own lettering, brushed like the others (owner 2026-11-22), with no Chinese seal")
	var english_mask: Texture2D = load(definition.logo_for("en")) as Texture2D
	english.place_for(Vector2(1920, 1080))
	var english_letters: TextureRect = english.get_node("LogoView/Letters") as TextureRect
	_check(english_mask.get_height() > english_mask.get_width() * TitleLogo.TALL_MOST and english_letters.size.y <= english.width_px * 1.5 * TitleLogo.TALL_MOST + 0.5 and is_equal_approx(english_letters.position.x, english.at.x * 1920.0 - english.width_px * 1.5 / 2.0), "the two-line English title drawn no taller than 东方故事, its left edge where 东方故事's is")
	var korean := TitleLogo.new()
	korean.build(definition.logo_for("ko"), definition.seal_for("ko"), definition.line_for("ko"), true)
	logo.place_for(Vector2(1280, 720))
	korean.place_for(Vector2(1280, 720))
	var sizes: Array[int] = []
	for node: TitleLogo in [logo, korean]:
		sizes.append((node.get_node("LogoView/Line") as Label).get_theme_font_size("font_size"))
	_check(absi(sizes[0] - sizes[1]) <= 2, "EASTERN STORIES as big under the long, low 동방이야기 as under 东方故事: %s" % [sizes])
	for node: TitleLogo in [logo, english, korean]:
		node.free()


## Wider than 16:9 the title keeps its 16:9 size and place for the screen's height, and the menu's
## column stays under its line, on a phone too (owner, 2026-11-20: on a 20:9 phone the menu sat in
## the middle of the screen, over the lettering, which had also grown with the width).
func _test_wide_screens(tree: SceneTree) -> void:
	var definition: TitleScreenDefinition = GameContent.catalog().title_screen()
	var logo := TitleLogo.new()
	logo.at = Vector2(definition.logo_percent[0], definition.logo_percent[1]) / 100.0
	logo.width_px = definition.logo_width_px
	logo.build(definition.logo_for("zh_CN"), definition.seal_for("zh_CN"), definition.line_for("zh_CN"), true)
	var letters: TextureRect = logo.get_node("LogoView/Letters") as TextureRect
	var line: Label = logo.get_node("LogoView/Line") as Label
	logo.place_for(Vector2(1280, 720))
	var line_bottoms: Dictionary[Vector2, float] = {Vector2(1280, 720): _letters_bottom(line)}
	logo.place_for(Vector2(1280, 800))
	_check(is_equal_approx(letters.size.x, logo.width_px), "the Steam Deck's 16:10 keeps its title: %.1f wide" % letters.size.x)
	logo.place_for(Vector2(1920, 1080))
	_check(is_equal_approx(letters.size.x, logo.width_px * 1.5), "so does 16:9: %.1f wide" % letters.size.x)
	var sixteen_nine: Array[Rect2] = [letters.get_rect(), line.get_rect()]
	# The line's letters end a font's height under its top (its box is taller).
	line_bottoms[Vector2(1920, 1080)] = _letters_bottom(line)
	for screen: Vector2 in [Vector2(2400, 1080), Vector2(2560, 1080), Vector2(3840, 1080)]:
		logo.place_for(screen)
		_check(letters.get_rect().is_equal_approx(sixteen_nine[0]) and line.get_rect().is_equal_approx(sixteen_nine[1]), "%s keeps the 16:9 title at the left, the rest for the landscape: %s" % [screen, letters.get_rect()])
		line_bottoms[screen] = _letters_bottom(line)
	logo.free()
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	shell.configure_before_start(GameSaveStorageProfile.isolated_test("title-wide"), ShellTests.MemoryFiles.new(), null, ShellTests.MemoryFiles.new())
	tree.root.add_child(shell)
	for i: int in 6:
		await tree.process_frame
	var presenter: SafeAreaPresenter = shell.get_node("SafeAreaPresentation") as SafeAreaPresenter
	var panel: Control = shell.get_node("ShellCanvas/MainMenuPanel/Center/Panel") as Control
	var scroll: ScrollContainer = panel.get_node("ResponsiveScroll") as ScrollContainer
	# Screens 1080 pixels high draw 720 UI pixels: 1.5 to one. The phone (20:9) is touch-sized. A
	# 1280×720 window snaps its interface to 4/3 (540 UI rows): the menu's rows close up to stay
	# under the line there (owner, 2026-11-22: it sat over 新游戏).
	for screen_case: Array in [[Vector2(1920, 1080), false, "16:9", 1.5], [Vector2(2560, 1080), false, "a 21:9 monitor", 1.5], [Vector2(2400, 1080), true, "a 20:9 phone", 1.5], [Vector2(1280, 720), false, "a 1280×720 window", 4.0 / 3.0]]:
		var screen: Vector2 = screen_case[0]
		var ui: float = screen_case[3]
		var view := Rect2(Vector2.ZERO, (screen / ui).floor())
		presenter.set_capability(FixedSafeArea.new(SafeAreaMetrics.new(view, view, false, screen_case[1])))
		for i: int in 4:
			await tree.process_frame
		var first: Rect2 = shell.new_game_button.get_global_rect()
		var menu: Rect2 = panel.get_global_rect()
		_check(first.position.y * ui >= line_bottoms[screen], "%s: the menu starts under the title's line (%.0f ≥ %.0f px)" % [screen_case[2], first.position.y * ui, line_bottoms[screen]])
		_check(menu.position.x < view.size.x * 0.15 and menu.end.y <= view.end.y, "%s: a column at the lower left: %s" % [screen_case[2], menu])
		_check(menu.end.y < shell.status_label.get_global_rect().position.y, "%s: save note clears the menu" % screen_case[2])
		_check(scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "%s: all of it shows, without scrolling" % screen_case[2])
	# A long label must neither leave its button nor keep the next language's stroke long.
	var face := shell.new_game_button.get_node("Letters") as Label
	var original: float = face.size.x
	var language: String = shell.localization().active_code()
	var title := shell.get_node("TitleScreen") as TitleScreen
	for locale: String in ["ru", "es_ES", language]:
		shell.localization().apply(locale)
		for i: int in 6:
			await tree.process_frame
		_check(shell.localization().active_code() == locale, "title language changed to %s" % locale)
		for button: Button in title.menu_fx.buttons():
			var ink := button.get_node("Letters") as Label
			_check(button.get_global_rect().grow(0.5).encloses(ink.get_global_rect()), "%s: %s fits the target" % [locale, button.name])
	_check(is_equal_approx(original, face.size.x), "switching back restores the original ink width")
	# At the same instant, the top and bottom of each vista should be
	# identical on 16:9 and 32:9 after the viewport crop.
	var road := title.terrace
	for place: StringName in title.definition.rotation:
		road.size = Vector2(1280, 720)
		road.cut_to(place, false)
		var half_height := road._camera.size * 0.5
		road.size = Vector2(960, 720)
		road.cut_to(place, false)
		var narrow: Vector2 = road._passage.get_shader_parameter("crop")
		_check(narrow.x == 0.75 and road._camera.size * 0.5 * narrow.x > half_height, "%s leaves room for the edges of the shot on 4:3" % place)
		road.size = Vector2(2560, 720)
		road.cut_to(place, false)
		var crop: Vector2 = road._passage.get_shader_parameter("crop")
		var anchor: Vector2 = road._passage.get_shader_parameter("anchor")
		var wide_height := road._camera.size * 0.5 * crop.y
		_check(crop.y == 0.5 and anchor.y == 0.5 and is_equal_approx(half_height, wide_height), "%s keeps its vertical composition on an ultrawide screen" % place)
	presenter.set_capability(GodotSafeAreaCapability.new())
	shell.queue_free()
	await tree.process_frame


static func _letters_bottom(line: Label) -> float:
	return line.position.y + line.get_theme_font("font").get_height(line.get_theme_font_size("font_size"))


func _test_shell(tree: SceneTree) -> void:
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	shell.configure_before_start(GameSaveStorageProfile.isolated_test("title-screen"), ShellTests.MemoryFiles.new(), null, ShellTests.MemoryFiles.new())
	tree.root.add_child(shell)
	for i: int in 6:
		await tree.process_frame
	var title: TitleScreen = shell.get_node_or_null("TitleScreen") as TitleScreen
	if not _check(title != null, "the shell has its title"):
		shell.queue_free()
		return
	_check(shell.shell_state().mode() == ApplicationShellState.Mode.MAIN_MENU and title.visible, "the title shows behind the main menu")
	_check(shell.ambience.playing_layers().size() == 2, "wind and birds are in place before the menu can reflow")
	_check(title.layer < shell.shell_canvas.layer, "under the shell's dialogs")
	_check(title.menu_fx.buttons().has(shell.new_game_button) and shell.new_game_button.theme_type_variation == &"TitleMenuItem", "the menu's own buttons, dressed")
	_check(shell.new_game_button.get_node_or_null("Letters") != null and shell.new_game_button.get_node_or_null("Swash") != null, "with pixel letters and a stroke")
	var quit_button: Button = shell.get_node("%QuitButton") as Button
	_check(quit_button != null, "退出游戏 is on the menu")
	# No map or marker behind the scenery, even briefly when the choice changes.
	var signpost := title.terrace._posts[0]
	var first := signpost.position
	var cloud := title.terrace._skyline._banks[0]
	var first_cloud := cloud.position
	var start := title.terrace.trail.distance
	await tree.create_timer(1.6).timeout
	_check(title.menu_fx.menu_alpha < 0.01, "the menu waits while the clouds part")
	await tree.create_timer(TitleScreen.MENU_UP_SECONDS - 1.6 + 0.9).timeout
	_check(title.terrace.visible and not title.has_node("Root/TitleSand"), "the title opens on the path without the atlas")
	_check(title.terrace._hero.visible and not title.terrace._heroine.visible, "New Game follows the traveler in the hat")
	var walked := title.terrace.trail.distance - start
	_check(title.terrace.departure == 0.0 and walked >= (TitleScreen.MENU_UP_SECONDS + 0.85) * Trail.SPEED, "the traveler advances with no menu input")
	_check(not cloud.position.is_equal_approx(first_cloud) and title.terrace._valley.multimesh.instance_count > 0, "clouds cross the voxel relief while the title rests")
	var rooted := true
	for prop: Node3D in title.terrace._posts:
		var normal := (prop.position - Trail.CENTRE).normalized()
		rooted = rooted and is_equal_approx(prop.position.distance_to(Trail.CENTRE), Trail.RADIUS) and normal.dot(prop.basis.y.normalized()) > 0.9999
	_check(rooted, "the signs, fences and flowers share the ground's height and tilt")
	_check(signpost.visible and signpost.position.z > first.z + 0.7 * walked, "the first landmark approaches before any choice")
	_check(shell.ambience.title_scene == &"trail" and title.terrace.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the path has wind and never intercepts menu input")
	_check(title.paper.visible and is_zero_approx(title.logo.lit), "the menu keeps black ink on paper")
	_check(shell.new_game_button.get_node("Seal").modulate.a > 0.9, "the first option is stamped")
	var road := title.terrace
	_test_gait(road._hero)
	_test_gait(road._heroine)
	_check(not road._camera.is_physics_interpolated() and not road._hero.is_physics_interpolated(), "camera and feet stay on the same render frame after world play")
	var children := road._view.get_child_count()
	var focus := tree.root.gui_get_focus_owner()
	var disabled: Array[Button] = [shell.continue_button, shell.load_button, shell.recovery_button]
	for i: int in disabled.size():
		var button := disabled[i]
		button.mouse_entered.emit()
		button.mouse_entered.emit()
		var place := title.definition.rotation[i]
		var detail := road._close_ups[place]
		_check(detail.visible and detail.can_process() and shell.ambience.title_scene == place, "%s can be previewed without a save" % place)
		_check(button.disabled and tree.root.gui_get_focus_owner() == focus and not road._hero.visible and not road._heroine.visible, "%s has no traveler and the command stays disabled" % place)
		if button == shell.load_button:
			var air := detail.geometry.ambience
			_check(place == &"pavilion" and detail.shot.map_id == &"waterfog.mountain" and detail.shot.frame == "dusk", "Load looks out from the mountainside at dusk")
			var roofs := detail.geometry.cutaway_roofs
			_check(roofs.size() == 1 and roofs[0]["node"].is_visible_in_tree(), "the cropped view keeps the pavilion roof")
			if _check(not air._birds.is_empty() and not air._veils.is_empty(), "birds above the cloud sea"):
				var bird: Node3D = air._birds[0]["node"]
				var start_position := bird.position
				var drift := air._travel
				await tree.create_timer(0.25).timeout
				_check(not bird.position.is_equal_approx(start_position) and not air._travel.is_equal_approx(drift), "birds and clouds move while Load is selected")
		button.mouse_exited.emit()
		await tree.create_timer(0.13).timeout
		_check(not detail.can_process() and road._day.visible and shell.ambience.title_scene == &"trail", "%s sleeps once the pointer leaves" % place)
	var distance := road.trail.distance
	# A quick pass over one choice onto the next leaves one stroke (two once stayed out).
	shell.menu_settings_button.grab_focus()
	var market := road._close_ups[&"market"]
	_check(market.visible and not road._day.visible, "the night market appears on focus, with no tween")
	_check(not road._heroine.visible and not road._hero.visible and road.trail.distance == distance, "neither protagonist stands in front of the troupe")
	_check(market.fair.visible and market.fair.act.balls.size() == 3, "the real three-ball act plays on the menu")
	_check(market._spectators.size() == 4, "four anonymous passersby watch the fair")
	for person: Terrace.CloseUp.Person in market._spectators:
		_check(person.get_parent() == market.fair.act and not person.look.is_empty(), "a spectator wears a local passerby's clothes")
	var beat := market.fair.act.beat
	var eye := road._camera.position
	await tree.create_timer(0.4).timeout
	_check(market.visible and market.fair.act.beat > beat and eye.distance_to(road._camera.position) > 0.015, "the juggler and camera keep moving")
	quit_button.grab_focus()
	var lake := road._close_ups[&"skiff"]
	var mist := lake.geometry.ambience
	_check(lake.visible and not road._day.visible and not market.visible and not road._hero.visible and not road._heroine.visible, "only the lake replaces the market")
	_check(lake.shot.map_id == &"village.midlake" and lake.shot.frame == "night" and not mist._veils.is_empty(), "night mist over 玉螺湖")
	_check(lake._reflection != null and lake._reflection.is_visible_in_tree(), "the stern light reaches the lake")
	if _check(mist._floating.size() == 1 and mist._blinks.is_empty(), "a single boat, without the dive flashes"):
		var boat: Node3D = mist._floating[0]["node"]
		var pose := boat.transform
		await tree.create_timer(0.6).timeout
		_check(not boat.transform.is_equal_approx(pose), "the fishing boat rocks with the water")
	_check(road.visible and shell.ambience.title_scene == &"skiff" and road.trail.distance > distance + 0.96 * Trail.SPEED, "a single stride carries across the cuts")
	_check(title.menu_fx.stroke_reveal(shell.menu_settings_button) < 0.01 and title.menu_fx.stroke_reveal(quit_button) > 0.99, "only Quit remains stamped")
	shell.menu_settings_button.grab_focus()
	var marsh := road._close_ups[&"egret"]
	_check(marsh.visible and not lake.can_process() and shell.ambience.title_scene == &"egret", "reversing direction follows the lake with the marsh")
	var wader := marsh.find_child("Egret", true, false) as Egret
	if _check(wader != null and marsh.shot.frame == "dusk", "the wading bird at dusk"):
		var head := wader._head.global_position
		await tree.create_timer(0.5).timeout
		_check(not wader.flying and not head.is_equal_approx(wader._head.global_position), "the bird hunts undisturbed by the camera")
	quit_button.grab_focus()
	var dock := road._close_ups[&"harbor"]
	_check(dock.visible and not marsh.can_process() and shell.ambience.title_scene == &"harbor", "dawn at the harbor follows the marsh")
	var boats := dock.geometry.ambience._floating
	if _check(boats.size() >= 2 and dock.shot.frame == "dawn", "the two moored ships"):
		var first_ship: Node3D = boats[0]["node"]
		var second_ship: Node3D = boats[1]["node"]
		var separation := first_ship.position - second_ship.position
		await tree.create_timer(0.45).timeout
		_check(not separation.is_equal_approx(first_ship.position - second_ship.position), "the two ships ride the swell independently")
	shell.menu_settings_button.grab_focus()
	var camp := road._close_ups[&"camp"]
	_check(camp.visible and not dock.can_process() and shell.ambience.title_scene == &"camp", "the camp follows the harbor")
	_check(camp.shot.map_id == &"guanbei.yurt_camp" and camp.shot.frame == "night" and not road._hero.visible and not road._heroine.visible, "night by the yurts without a traveler")
	var fire := camp.geometry.ambience
	if _check(not fire._flames.is_empty() and not fire._puffs.is_empty(), "the campfire has flame and smoke"):
		var flame := fire._flames[0]
		var height := flame.scale.y
		await tree.create_timer(0.25).timeout
		_check(not is_equal_approx(height, flame.scale.y), "the flame flickers while the menu rests")
	_check(shell.request_settings_from_main_menu() and title.visible, "设置 opens over the title")
	distance = road.trail.distance
	await tree.create_timer(0.4).timeout
	_check(road.trail.distance > distance + 0.38 * Trail.SPEED and camp.visible and not road._heroine.visible, "Settings keeps its moving background")
	shell.cancel_settings()
	await tree.process_frame
	_check(camp.visible, "restoring focus after Settings keeps the same view")
	quit_button.grab_focus()
	var hearth := road._close_ups[&"hearth"]
	_check(hearth.visible and not camp.can_process() and shell.ambience.title_scene == &"hearth", "the inn's hearth follows the camp")
	_check(hearth.shot.map_id == &"guanbei.inn" and hearth.shot.frame == "night" and not road._hero.visible and not road._heroine.visible, "a quiet night at 塞外酒肆 without a traveler")
	var cookfire := hearth.geometry.find_child("Cookfire", true, false) as Cookfire
	if _check(cookfire != null and cookfire.is_visible_in_tree(), "the suspended pot is visible"):
		var fire_frame := cookfire._last
		await tree.create_timer(0.25).timeout
		_check(cookfire._last > fire_frame, "the fire and broth keep moving while the menu rests")
	shell.menu_settings_button.grab_focus()
	_check(road._close_ups[&"maples"].visible and not hearth.can_process(), "the sequence wraps after the hearth")
	shell.new_game_button.grab_focus()
	_check(road._day.visible and shell.ambience.title_scene == &"trail", "New Game always returns to the meadow")
	quit_button.grab_focus()
	_check(road._close_ups[&"pavilion"].visible, "New Game neither advances nor resets the sequence")
	shell.new_game_button.grab_focus()
	await tree.create_timer(0.4).timeout
	_check(road._hero.visible and not road._heroine.visible and road._day.visible and road._view.get_child_count() == children, "returning to New Game restores the hillside without rebuilding")
	_check(shell.request_new_game_from_menu() and title.visible, "新游戏's setup too")
	var setup: NewGameSetup = shell.new_game_setup_panel
	_check(not title.paper.visible and not title.logo.visible, "the title leaves only the landscape behind the moon")
	_check(setup._pair.visible and not setup._male.visible and not setup._female.visible, "two portraits before an explicit choice")
	var field: LineEdit = shell.player_name_edit
	var paper := field.get_theme_stylebox("focus") as StyleBoxFlat
	_check(paper != null and paper.bg_color.get_luminance() > 0.75 and field.get_theme_color("font_color").get_luminance() < 0.25, "the focused name stays dark on light paper")
	_check(field.get_theme_color("caret_color").get_luminance() < 0.35, "the caret stays visible on paper")
	shell.select_new_game_gender(CharacterState.GENDER_MALE)
	shell.select_new_game_gender(CharacterState.GENDER_FEMALE)
	shell.select_new_game_gender(CharacterState.GENDER_MALE)
	shell.fill_random_name()
	await tree.create_timer(0.65).timeout
	_check(setup._male.visible and not setup._female.visible and not setup._pair.visible, "quick changes leave only the last choice")
	_check(setup._signature.text == shell.player_name_edit.text and setup._seal.visible, "the actual roll is signed and sealed")
	shell.player_name_edit.text = "雪".repeat(25)
	_check(not shell.submit_new_game_setup(), "overlong names are rejected, not shortened")
	await tree.process_frame
	_check(setup._note.visible and not setup._stroke.visible and setup._count.text == "25 / 24", "error replaces the flourish and the full count stays")
	_check(setup._note.get_theme_color("font_color") == UiPalette.INK_WORSE and setup._count.get_theme_color("font_color") == UiPalette.INK_WORSE, "both errors use the warning ink for paper")
	shell.player_name_edit.text = "雪".repeat(24)
	await tree.create_timer(0.1).timeout
	_check(setup._signature.text == shell.player_name_edit.text and not setup._note.visible, "all 24 characters fit after correction")
	_check(setup._count.get_theme_color("font_color") != UiPalette.INK_WORSE, "correcting the name clears the count warning")
	_check(shell.cancel_new_game_setup() and title.paper.visible and title.logo.visible, "cancel restores the title")
	await tree.create_timer(0.9).timeout
	_check(title.terrace.visible and shell.ambience.title_scene == &"trail", "the path continues when setup closes")
	_check(title.terrace.trail.distance > distance and title.terrace._posts[0] == signpost, "staying on the same track reuses its landmarks")
	_check(not title.sky.visible and not title.sky.front().visible, "the sky overlay rests once the path is clear")
	_check(shell.request_new_game_from_menu(), "open again while the seal was arriving")
	await tree.create_timer(0.65).timeout
	_check(setup._pair.visible and setup._pair.position == Vector2.ZERO and setup._pair.modulate.a == 1.0 and not setup._stroke.visible and not setup._seal.visible, "reopening restores both faces without the previous name or seal")
	shell.player_name_edit.insert_text_at_caret("沈")
	await tree.process_frame
	shell.player_name_edit.insert_text_at_caret("听雪")
	await tree.create_timer(0.1).timeout
	_check(setup._signature.text == "沈听雪" and setup._count.text == "3 / 24", "typing keeps the signature and count in step")
	_check(setup._signature.get_theme_font("font") == GameTheme.text_font() and setup._heading.get_theme_font("font") == GameTheme.brush_font(), "the typed name stays in the pixel face under the calligraphic page title")
	shell.player_name_edit.text = "凌雪"
	shell.select_new_game_gender(CharacterState.GENDER_FEMALE)
	_check(shell.submit_new_game_setup(), "a journey starts at once")
	await tree.process_frame
	_check(road._heroine.visible and not road._hero.visible, "the departing traveler matches the selected character")
	_check(title.entering() and title.layer > shell.shell_canvas.layer, "the ink lifts off over the busy note")
	var started: bool = false
	for i: int in 2000:
		await tree.process_frame
		if shell.shell_state().mode() == ApplicationShellState.Mode.PLAYING:
			started = true
			break
	_check(started, "the world comes up under the title")
	_check(title.terrace.departure > 0.0 and shell.ambience.title_scene == &"", "the traveler walks as the world opens and the title ambience passes to the world")
	for i: int in 600:
		await tree.process_frame
		if not title.visible:
			break
	_check(not title.visible and not title.entering(), "then the title is gone")
	_check(not title.terrace.visible and not title.sky.visible, "none of the scenic passes remain on screen in play")
	distance = road.trail.distance
	await tree.process_frame
	_check(road.trail.distance == distance, "the title stops moving once hidden")
	shell.queue_free()
	await tree.process_frame


## Measures the screen it is given: one this test cannot open.
class FixedSafeArea extends SafeAreaCapability:
	var _metrics: SafeAreaMetrics

	func _init(metrics: SafeAreaMetrics) -> void:
		_metrics = metrics

	func measure(_viewport: Viewport) -> SafeAreaMetrics:
		return _metrics
