class_name FeelDefinition
extends RefCounted

## How the world feels to move through (现代化修正 III B「手感」, DECISIONS「手感」): the
## `feel` record inside game/data/common/pacing.json. Each knob changes only how a thing
## shows, never what happens; left out, each is 0, which is how the game looked before:
## - map_fade_out_ms / map_fade_in_ms: the screen goes dark before a walked passage
##   changes the map, and comes back after any map change.
## - map_banner_ms: how long the region and place name shows on arriving on another map.
## - door_fade_out_ms / door_fade_in_ms: the same, shorter, for a door: a walked passage
##   into or out of a building's own map (MapDefinition.interior), which shows no banner.
## - camera_follow_speed: Camera2D position smoothing (0: the camera sticks to the player).
## - move_accel_ms / move_stop_ms: the player's walk reaches full speed / stops in this long.
## - speech_bubble_ms / speech_bubble_char_ms: how long a line an NPC says stays over its
##   head, and how much longer for each character past BUBBLE_SHORT_CHARACTERS (0: none,
##   and what NPCs say shows in the bottom left's toasts as before).
## - dialogue_char_ms: a line in the dialogue box types out this fast (0: no box, and what
##   is told goes to the bubbles and the shared frame as before; DECISIONS「对话框」).
## - glance_lines / glance_chars (DECISIONS「长话进对话框」): the most lines and the most characters
##   (as wide as a 汉字) an act says in the bubbles and the toasts; one that says more is read in
##   the dialogue box, page by page (glance_lines 0: length alone sends nothing there; what is
##   marked `paged` or would be gone before it is read still goes).
## - 过场演出 A (DECISIONS「过场读法」): a line that is told (a scene's, a told story's; never 打听's
##   answers or a question) goes on by itself once it has typed out and been up its reading time:
##   dialogue_auto_ms + dialogue_auto_char_ms for each character (dialogue_auto_char_ms_en / _ko /
##   _ja / _es / _pt / _ru where that language is shown: a letter, a syllable and a kana are read
##   at other speeds than a 汉字), never under dialogue_auto_min_ms nor over dialogue_auto_max_ms.
##   dialogue_auto_ms 0: no line goes on by itself (E / A / a click takes each on, as before).
##   dialogue_press_guard_ms: a press this soon after a line came by itself is not taken (it was
##   meant for the line that just went; 0: every press is).
##   dialogue_question_guard_ms (DECISIONS「问话先不认键」): a question's answers take no key this
##   long after they come up in the box, however the line before went — the press that turned the
##   last line, or the one that began the talk, picks no answer (a click or a tap does at once; 0:
##   only the line that went by itself guards, as before).
## - scene_bars_ms (DECISIONS「过场黑边」): a scene's two black bars slide in and out in this long,
##   the status card, the toasts, the quest marker and the exit arrows away meanwhile (0: no bars,
##   the HUD stays); scene_bars_percent: each bar's height in percent of the screen's.
## - scene_action_ms (过场演出 B; DECISIONS「过场动作」): the unit a scene's actions are timed in
##   (scene_stage.json gives each word its share: a bow, a kneel, a thing tossed; a walk goes at
##   its own speed): with 0 a scene shows no action and no shot — nobody walks in or out, the
##   camera only follows whoever speaks, as before.
## - speech_reach_px: how near (and on the screen) the player must be for an NPC's
##   greeting and chat (DECISIONS「说话和交互」); 0: anywhere in its room, as ES2.
## - room_text_ms / room_text_char_ms: a room's title and description show at the top this
##   long on coming into it, and this much longer for each character past
##   ROOM_TEXT_SHORT_CHARACTERS (0: in the bottom left's toasts, as before).
## - menu_fade_ms: the menu window (and the battle panel) fades in (0: at once).
## - battle_slow_percent / battle_fast_percent: the real time a round takes at the
##   战斗速度 慢 / 快, in percent of the round (BattlePace; 0: as 标准).
## - battle_line_ms: a round's lines come this far apart (sooner when they would not
##   be told before the next round); 0: all at once.
## - bar_tween_ms: a card's 气 bar moves to its new value in this long.
## - hit_flash_ms: a card flashes red this long when its fighter loses 气 (the setting
##   受击闪红 turns it off).
## - battle_end_hold_ms: the battle panel stays this long on a fight's last lines, the
##   world held, before the result and the world come back.
## - training_step_ms: a continuous 请教 / 练习 / 打坐 takes its steps this far apart, the
##   progress shown between them (0: all at once; DECISIONS「连续修炼」).
## - training_stage_ms: 练功演出 (DECISIONS「练功演出」): a continuous run's window steps aside
##   over this long and the player's figure is seen at it on the map (0: the window stays and
##   nothing is shown). growth_moment_ms: how long a small 成长时刻 (a skill's level) stays on
##   the screen; the greater ones a multiple of it (growth.json; 0: none shown).
## - world_fx_ms: 世界演出 (DECISIONS「世界演出」): the time a door takes to swing, a thing picked
##   up to fly to the hand, one startled to start (world_fx.json gives each its share); with 0
##   none of them is shown, nor the rain, nor the splash of one wading.
## - training_auto_step_ms: the same for a run that rests by itself (pacing training_auto_rest;
##   成长曲线 B): such a run goes on to a level, so its steps come closer (0: all at once).
## - training_settled_ms, training_settled_short_ms: how long a run settled at once (pacing
##   training_settle; DECISIONS「快结算」) is shown on the map, its count and the sky going from its
##   beginning to its end; the short one for a run of a few steps (0: the result at once).
## - corner_slide_px: the player's walk keeps its speed along a wall it runs into, and run
##   nearly head-on into an edge it looks this far to either side for an opening and slips
##   round it (0: move_and_slide alone; DECISIONS「手感」).
## - 战斗决策层 3 (DECISIONS「战斗演出」), each 0 = that piece of the show is not shown:
##   move_title_ms the move's name slammed onto the attacker's card; special_title_ms the
##   same, gold and larger, for a perform / spell / exert; damage_float_ms the −N (or 闪 / 挡)
##   floating off the one hit's bar; hit_shake_ms the card's sideways shake (with the flash,
##   under the setting 受击闪红); crack_flash_ms a new wound's stretch of the bar flaring
##   before it settles into the crack; mend_ms the gold line over a healed stretch fading;
##   fall_ms the card sinking and the 倒 / 亡 stamp when its fighter falls; end_stamp_ms the
##   胜 / 败 stamp over the cards during the end hold; turn_cue_ms the chosen move's bounce
##   when the fight comes back to waiting for the player; intent_pulse_ms the 起手 / 要出
##   line's gold flash when it changes.
## - tip_ms: 新手提示 (DECISIONS「新手提示」): a tip stays up this long unless done sooner (0: no
##   tips at all; suites run without them, tips_test turns them on). guide_skip_ms: a 引导步 is
##   skipped by holding the skip this long (owner 2026-12-03: 长按跳过, one step at a time).
## - phone_view_percent: on a phone or tablet the voxel view's camera rests this near, in percent
##   of a map's own framing (75: the people and the map drawn 4/3 as large; owner, 2026-11-21:
##   人物很小 on a phone's screen); a fight's camera still frames from the map's own size, and
##   comes back to this (0: as on a desktop).
## - voxel_worlds_kept: how many of the maps the player walked through keep their built
##   voxel world (the most recent, the player's included); an older map's is freed and
##   built again on coming back (0: every map keeps its world; DECISIONS「固定俯视体素地图」).
## - DECISIONS「加载画面」: map_loading_slice_ms how long a voxel world's build works per frame,
##   the frames between drawing the loading screen (0: no loading screen, the build takes one
##   long frame); map_loading_delay_ms the screen stays dark this long and shows only if the
##   build takes longer; map_loading_min_ms once shown it stays at least this long;
##   map_loading_fade_ms it fades in and out in this long. session_start_slice_ms how long a
##   journey's start (New Game, Continue, Load, the recovery) builds the world per frame while
##   the title or the busy note plays on (0: in one long frame, as the suites start it).
## - DECISIONS「车马行」: coach_ride_ms the cart rolls along the lit road on the 沙盘 this long
##   before the ride's map change (0: no picture, the ride goes at once).
## - 战斗拍数 C (DECISIONS「战斗拍数 C」), the fight in the scene (BattleSceneShow), each 0 =
##   that piece is not shown: scene_step_ms the attacker's lunge toward the target (快 shorter,
##   重 longer); scene_windup_ms the crouch before a 重 and a special (the half beat before
##   it; the strip waits this long too); hit_stop_ms the freeze on a 重 that lands, a special's
##   blow and a felling blow; scene_flash_ms the one hit's white (克 gold, 被克 dim) flash;
##   scene_dust_ms the puff of dust at the feet; afterimage_ms the ghost a 快 leaves behind
##   (a 虚 leaves it where it started); scene_return_ms the figures easing back to where they
##   stand; beat_pause_ms the pause between one beat's lines and the next's; battle_zoom_ms the
##   camera pushing in a little as the fight begins and on its last blow, and back after.
##   All scale with the 战斗速度 (BattlePace) and the 自动 pace, as the lines do.
## - beat_fill_ms (DECISIONS「战斗观感 C」; 「节拍填格」 before it): a move pressed sends its
##   plaque from its button into the strip and stamps it onto its slot in this long (0: no
##   effect; the slot fills when the round's record shows it, as before).
## - knockout_choice_guard_ms (DECISIONS「了结 / 放过」): when one who fell waits on 了结 / 放过 and
##   nobody is left to strike, neither button takes the confirm key (pad A, Enter, Space) until
##   the question has been told in the strip and this long has passed — a key pressed to order
##   moves must not choose for the player (0: from the moment the question is told). A mouse
##   click is never held back.

## A bubble of this many characters or fewer shows for speech_bubble_ms alone.
const BUBBLE_SHORT_CHARACTERS: int = 24
## 汉字, かな and 한글 (and their punctuation) come from here on; the letters of the others before.
const FIRST_WIDE: int = 0x2E80
## A room text of this many characters or fewer shows for room_text_ms alone.
const ROOM_TEXT_SHORT_CHARACTERS: int = 40

var _map_fade_out_ms: int = 0
var _map_fade_in_ms: int = 0
var _map_banner_ms: int = 0
var _door_fade_out_ms: int = 0
var _door_fade_in_ms: int = 0
var _camera_follow_speed: int = 0
var _move_accel_ms: int = 0
var _move_stop_ms: int = 0
var _speech_bubble_ms: int = 0
var _speech_bubble_char_ms: int = 0
var _speech_reach_px: int = 0
var _dialogue_char_ms: int = 0
var _glance_lines: int = 0
var _glance_chars: int = 0
var _dialogue_auto_ms: int = 0
var _dialogue_auto_char_ms: int = 0
var _dialogue_auto_char_ms_en: int = 0
var _dialogue_auto_char_ms_ko: int = 0
var _dialogue_auto_char_ms_ja: int = 0
var _dialogue_auto_char_ms_es: int = 0
var _dialogue_auto_char_ms_pt: int = 0
var _dialogue_auto_char_ms_ru: int = 0
var _dialogue_auto_min_ms: int = 0
var _dialogue_auto_max_ms: int = 0
var _dialogue_press_guard_ms: int = 0
var _dialogue_question_guard_ms: int = 0
var _scene_bars_ms: int = 0
var _scene_bars_percent: int = 0
var _scene_action_ms: int = 0
var _room_text_ms: int = 0
var _room_text_char_ms: int = 0
var _menu_fade_ms: int = 0
var _battle_slow_percent: int = 0
var _battle_fast_percent: int = 0
var _battle_line_ms: int = 0
var _bar_tween_ms: int = 0
var _hit_flash_ms: int = 0
var _battle_end_hold_ms: int = 0
var _training_step_ms: int = 0
var _training_stage_ms: int = 0
var _growth_moment_ms: int = 0
var _world_fx_ms: int = 0
var _training_auto_step_ms: int = 0
var _training_settled_ms: int = 0
var _training_settled_short_ms: int = 0
var _corner_slide_px: int = 0
var _phone_view_percent: int = 0
var _voxel_worlds_kept: int = 0
var _map_loading_slice_ms: int = 0
var _map_loading_delay_ms: int = 0
var _map_loading_min_ms: int = 0
var _map_loading_fade_ms: int = 0
var _session_start_slice_ms: int = 0
var _coach_ride_ms: int = 0
var _move_title_ms: int = 0
var _special_title_ms: int = 0
var _damage_float_ms: int = 0
var _hit_shake_ms: int = 0
var _crack_flash_ms: int = 0
var _mend_ms: int = 0
var _fall_ms: int = 0
var _end_stamp_ms: int = 0
var _turn_cue_ms: int = 0
var _intent_pulse_ms: int = 0
## 战斗拍数 B: a beat won slides into the panel's chip groove in this long (0: at once).
var _beat_chip_ms: int = 0
## 节拍填格 (the header above).
var _beat_fill_ms: int = 0
## 了结 / 放过 (the header above).
var _knockout_choice_guard_ms: int = 0
## 战斗拍数 C: the fight in the scene (the header above).
var _scene_step_ms: int = 0
var _scene_windup_ms: int = 0
var _hit_stop_ms: int = 0
var _scene_flash_ms: int = 0
var _scene_dust_ms: int = 0
var _afterimage_ms: int = 0
var _scene_return_ms: int = 0
var _beat_pause_ms: int = 0
var _battle_zoom_ms: int = 0
## 战斗观感 A (DECISIONS「战斗观感 A」): the opening — the ring's stroke drawn on the ground, the
## ring fading at the end, a 切磋 turning 死斗 (the ring restained), the camera's move, the panel
## sliding in; opening_full_fights: the fights each run of the game opens in full before the
## short one (a count, not ms).
var _arena_draw_ms: int = 0
## 战斗观感 B (DECISIONS「战斗观感 B」): how long the burst of a blow that lands with weight shows (0: none).
var _impact_burst_ms: int = 0
var _arena_take_down_ms: int = 0
var _arena_restyle_ms: int = 0
var _opening_camera_ms: int = 0
var _opening_slide_ms: int = 0
## The fighters stepping to their places round the fight's middle (and the map dimming round them).
var _opening_step_ms: int = 0
var _opening_full_fights: int = 0
var _tip_ms: int = 0
var _guide_skip_ms: int = 800

var map_fade_out_seconds: float:
	get:
		return float(_map_fade_out_ms) / 1000.0
var map_fade_in_seconds: float:
	get:
		return float(_map_fade_in_ms) / 1000.0
var map_banner_seconds: float:
	get:
		return float(_map_banner_ms) / 1000.0
var door_fade_out_seconds: float:
	get:
		return float(_door_fade_out_ms) / 1000.0
var door_fade_in_seconds: float:
	get:
		return float(_door_fade_in_ms) / 1000.0
var camera_follow_speed: float:
	get:
		return float(_camera_follow_speed)
var move_accel_seconds: float:
	get:
		return float(_move_accel_ms) / 1000.0
var move_stop_seconds: float:
	get:
		return float(_move_stop_ms) / 1000.0
var corner_slide_px: float:
	get:
		return float(_corner_slide_px)
var phone_view_percent: int:
	get:
		return _phone_view_percent
var speech_reach: float:
	get:
		return float(_speech_reach_px)
var menu_fade_seconds: float:
	get:
		return float(_menu_fade_ms) / 1000.0
var battle_slow_percent: int:
	get:
		return _battle_slow_percent
var battle_fast_percent: int:
	get:
		return _battle_fast_percent
var battle_line_seconds: float:
	get:
		return float(_battle_line_ms) / 1000.0
var bar_tween_seconds: float:
	get:
		return float(_bar_tween_ms) / 1000.0
var hit_flash_seconds: float:
	get:
		return float(_hit_flash_ms) / 1000.0
var battle_end_hold_seconds: float:
	get:
		return float(_battle_end_hold_ms) / 1000.0
var training_step_seconds: float:
	get:
		return float(_training_step_ms) / 1000.0
var training_stage_seconds: float:
	get:
		return float(_training_stage_ms) / 1000.0
var growth_moment_seconds: float:
	get:
		return float(_growth_moment_ms) / 1000.0
var world_fx_seconds: float:
	get:
		return float(_world_fx_ms) / 1000.0
var training_auto_step_seconds: float:
	get:
		return float(_training_auto_step_ms) / 1000.0
var training_settled_seconds: float:
	get:
		return float(_training_settled_ms) / 1000.0
var training_settled_short_seconds: float:
	get:
		return float(_training_settled_short_ms) / 1000.0
var voxel_worlds_kept: int:
	get:
		return _voxel_worlds_kept
var coach_ride_seconds: float:
	get:
		return float(_coach_ride_ms) / 1000.0
var map_loading_slice_seconds: float:
	get:
		return float(_map_loading_slice_ms) / 1000.0
var map_loading_delay_seconds: float:
	get:
		return float(_map_loading_delay_ms) / 1000.0
var map_loading_min_seconds: float:
	get:
		return float(_map_loading_min_ms) / 1000.0
var map_loading_fade_seconds: float:
	get:
		return float(_map_loading_fade_ms) / 1000.0
var session_start_slice_seconds: float:
	get:
		return float(_session_start_slice_ms) / 1000.0
var move_title_seconds: float:
	get:
		return float(_move_title_ms) / 1000.0
var special_title_seconds: float:
	get:
		return float(_special_title_ms) / 1000.0
var damage_float_seconds: float:
	get:
		return float(_damage_float_ms) / 1000.0
var hit_shake_seconds: float:
	get:
		return float(_hit_shake_ms) / 1000.0
var crack_flash_seconds: float:
	get:
		return float(_crack_flash_ms) / 1000.0
var mend_seconds: float:
	get:
		return float(_mend_ms) / 1000.0
var fall_seconds: float:
	get:
		return float(_fall_ms) / 1000.0
var end_stamp_seconds: float:
	get:
		return float(_end_stamp_ms) / 1000.0
var turn_cue_seconds: float:
	get:
		return float(_turn_cue_ms) / 1000.0
var intent_pulse_seconds: float:
	get:
		return float(_intent_pulse_ms) / 1000.0
var beat_chip_seconds: float:
	get:
		return float(_beat_chip_ms) / 1000.0
var beat_fill_seconds: float:
	get:
		return float(_beat_fill_ms) / 1000.0
var knockout_choice_guard_seconds: float:
	get:
		return float(_knockout_choice_guard_ms) / 1000.0
var scene_step_seconds: float:
	get:
		return float(_scene_step_ms) / 1000.0
var scene_windup_seconds: float:
	get:
		return float(_scene_windup_ms) / 1000.0
var hit_stop_seconds: float:
	get:
		return float(_hit_stop_ms) / 1000.0
var scene_flash_seconds: float:
	get:
		return float(_scene_flash_ms) / 1000.0
var scene_dust_seconds: float:
	get:
		return float(_scene_dust_ms) / 1000.0
var afterimage_seconds: float:
	get:
		return float(_afterimage_ms) / 1000.0
var scene_return_seconds: float:
	get:
		return float(_scene_return_ms) / 1000.0
var beat_pause_seconds: float:
	get:
		return float(_beat_pause_ms) / 1000.0
var battle_zoom_seconds: float:
	get:
		return float(_battle_zoom_ms) / 1000.0
var impact_burst_seconds: float:
	get:
		return float(_impact_burst_ms) / 1000.0
var arena_draw_seconds: float:
	get:
		return float(_arena_draw_ms) / 1000.0
var arena_take_down_seconds: float:
	get:
		return float(_arena_take_down_ms) / 1000.0
var arena_restyle_seconds: float:
	get:
		return float(_arena_restyle_ms) / 1000.0
var opening_camera_seconds: float:
	get:
		return float(_opening_camera_ms) / 1000.0
var opening_slide_seconds: float:
	get:
		return float(_opening_slide_ms) / 1000.0
var opening_step_seconds: float:
	get:
		return float(_opening_step_ms) / 1000.0
var opening_full_fights: int:
	get:
		return _opening_full_fights
## 新手提示: how long a tip stays up (0: none show).
var tip_seconds: float:
	get:
		return float(_tip_ms) / 1000.0
## 引导步: the skip is held this long.
var guide_skip_seconds: float:
	get:
		return float(_guide_skip_ms) / 1000.0


## Seconds a bubble saying `line` stays up (0: no bubbles).
func bubble_seconds(line: String) -> float:
	if _speech_bubble_ms <= 0:
		return 0.0
	var extra: int = maxi(0, wide_characters(line) - BUBBLE_SHORT_CHARACTERS)
	return float(_speech_bubble_ms + extra * _speech_bubble_char_ms) / 1000.0


## NPCs' lines show over their heads (not as toasts).
func shows_bubbles() -> bool:
	return _speech_bubble_ms > 0


func shows_dialogue_box() -> bool:
	return _dialogue_char_ms > 0


## Whether `lines` (in the shown language), told together, are more than a glance takes in: they
## are read in the dialogue box, not in a bubble or the toasts (DECISIONS「长话进对话框」).
func reads_in_box(lines: Array[String]) -> bool:
	if not shows_dialogue_box() or _glance_lines <= 0:
		return false
	var characters: int = 0
	for line: String in lines:
		characters += wide_characters(line)
	return lines.size() > _glance_lines or characters > _glance_chars


## How many characters as wide as a 汉字 `text` takes: a letter, a digit or a space is half of one.
static func wide_characters(text: String) -> int:
	var halves: int = 0
	for index: int in text.length():
		halves += 2 if text.unicode_at(index) >= FIRST_WIDE else 1
	return (halves + 1) / 2


## Seconds a character of the dialogue box takes to type out.
func dialogue_char_seconds() -> float:
	return float(_dialogue_char_ms) / 1000.0


## Whether a told line goes on by itself (DECISIONS「过场读法」).
func dialogue_auto() -> bool:
	return _dialogue_auto_ms > 0


## Seconds a told line of `characters` characters stays up once typed out, read in `language`
## (a locale's language: "en", "ko", "ja"; any other reads at the 汉字 speed). 0: it waits.
func dialogue_read_seconds(characters: int, language: String = "") -> float:
	if _dialogue_auto_ms <= 0:
		return 0.0
	var each: int = _dialogue_auto_char_ms
	if language in AUTO_LANGUAGES and int(get("_dialogue_auto_char_ms_" + language)) > 0:
		each = int(get("_dialogue_auto_char_ms_" + language))
	var whole: int = _dialogue_auto_ms + maxi(characters, 0) * each
	if _dialogue_auto_max_ms > 0:
		whole = mini(whole, _dialogue_auto_max_ms)
	return float(maxi(whole, _dialogue_auto_min_ms)) / 1000.0


func dialogue_press_guard_seconds() -> float:
	return float(_dialogue_press_guard_ms) / 1000.0


func dialogue_question_guard_seconds() -> float:
	return float(_dialogue_question_guard_ms) / 1000.0


func scene_bars_seconds() -> float:
	return float(_scene_bars_ms) / 1000.0


## Seconds of one unit of a scene's action (SceneStage gives each word its share; 0: none shown).
func scene_action_seconds() -> float:
	return float(_scene_action_ms) / 1000.0


## Each bar's share of the screen's height (0: none).
func scene_bars_share() -> float:
	return float(_scene_bars_percent) / 100.0 if _scene_bars_ms > 0 else 0.0


## Seconds a room's `text` stays at the top (0: rooms are told in the toasts).
func room_text_seconds(text: String) -> float:
	if _room_text_ms <= 0:
		return 0.0
	var extra: int = maxi(0, text.length() - ROOM_TEXT_SHORT_CHARACTERS)
	return float(_room_text_ms + extra * _room_text_char_ms) / 1000.0


## This record with every knob set (milliseconds; tests, and from_record()).
func with_values(values: Dictionary) -> FeelDefinition:
	_map_fade_out_ms = int(values.get("map_fade_out_ms", _map_fade_out_ms))
	_map_fade_in_ms = int(values.get("map_fade_in_ms", _map_fade_in_ms))
	_map_banner_ms = int(values.get("map_banner_ms", _map_banner_ms))
	_door_fade_out_ms = int(values.get("door_fade_out_ms", _door_fade_out_ms))
	_door_fade_in_ms = int(values.get("door_fade_in_ms", _door_fade_in_ms))
	_camera_follow_speed = int(values.get("camera_follow_speed", _camera_follow_speed))
	_move_accel_ms = int(values.get("move_accel_ms", _move_accel_ms))
	_move_stop_ms = int(values.get("move_stop_ms", _move_stop_ms))
	_speech_bubble_ms = int(values.get("speech_bubble_ms", _speech_bubble_ms))
	_speech_bubble_char_ms = int(values.get("speech_bubble_char_ms", _speech_bubble_char_ms))
	_speech_reach_px = int(values.get("speech_reach_px", _speech_reach_px))
	_dialogue_char_ms = int(values.get("dialogue_char_ms", _dialogue_char_ms))
	_glance_lines = int(values.get("glance_lines", _glance_lines))
	_glance_chars = int(values.get("glance_chars", _glance_chars))
	_dialogue_auto_ms = int(values.get("dialogue_auto_ms", _dialogue_auto_ms))
	_dialogue_auto_char_ms = int(values.get("dialogue_auto_char_ms", _dialogue_auto_char_ms))
	_dialogue_auto_char_ms_en = int(values.get("dialogue_auto_char_ms_en", _dialogue_auto_char_ms_en))
	_dialogue_auto_char_ms_ko = int(values.get("dialogue_auto_char_ms_ko", _dialogue_auto_char_ms_ko))
	_dialogue_auto_char_ms_ja = int(values.get("dialogue_auto_char_ms_ja", _dialogue_auto_char_ms_ja))
	_dialogue_auto_char_ms_es = int(values.get("dialogue_auto_char_ms_es", _dialogue_auto_char_ms_es))
	_dialogue_auto_char_ms_pt = int(values.get("dialogue_auto_char_ms_pt", _dialogue_auto_char_ms_pt))
	_dialogue_auto_char_ms_ru = int(values.get("dialogue_auto_char_ms_ru", _dialogue_auto_char_ms_ru))
	_dialogue_auto_min_ms = int(values.get("dialogue_auto_min_ms", _dialogue_auto_min_ms))
	_dialogue_auto_max_ms = int(values.get("dialogue_auto_max_ms", _dialogue_auto_max_ms))
	_dialogue_press_guard_ms = int(values.get("dialogue_press_guard_ms", _dialogue_press_guard_ms))
	_dialogue_question_guard_ms = int(values.get("dialogue_question_guard_ms", _dialogue_question_guard_ms))
	_scene_bars_ms = int(values.get("scene_bars_ms", _scene_bars_ms))
	_scene_bars_percent = int(values.get("scene_bars_percent", _scene_bars_percent))
	_scene_action_ms = int(values.get("scene_action_ms", _scene_action_ms))
	_room_text_ms = int(values.get("room_text_ms", _room_text_ms))
	_room_text_char_ms = int(values.get("room_text_char_ms", _room_text_char_ms))
	_menu_fade_ms = int(values.get("menu_fade_ms", _menu_fade_ms))
	_battle_slow_percent = int(values.get("battle_slow_percent", _battle_slow_percent))
	_battle_fast_percent = int(values.get("battle_fast_percent", _battle_fast_percent))
	_battle_line_ms = int(values.get("battle_line_ms", _battle_line_ms))
	_bar_tween_ms = int(values.get("bar_tween_ms", _bar_tween_ms))
	_hit_flash_ms = int(values.get("hit_flash_ms", _hit_flash_ms))
	_battle_end_hold_ms = int(values.get("battle_end_hold_ms", _battle_end_hold_ms))
	_training_step_ms = int(values.get("training_step_ms", _training_step_ms))
	_training_stage_ms = int(values.get("training_stage_ms", _training_stage_ms))
	_growth_moment_ms = int(values.get("growth_moment_ms", _growth_moment_ms))
	_world_fx_ms = int(values.get("world_fx_ms", _world_fx_ms))
	_training_auto_step_ms = int(values.get("training_auto_step_ms", _training_auto_step_ms))
	_training_settled_ms = int(values.get("training_settled_ms", _training_settled_ms))
	_training_settled_short_ms = int(values.get("training_settled_short_ms", _training_settled_short_ms))
	_corner_slide_px = int(values.get("corner_slide_px", _corner_slide_px))
	_phone_view_percent = int(values.get("phone_view_percent", _phone_view_percent))
	_voxel_worlds_kept = int(values.get("voxel_worlds_kept", _voxel_worlds_kept))
	_map_loading_slice_ms = int(values.get("map_loading_slice_ms", _map_loading_slice_ms))
	_map_loading_delay_ms = int(values.get("map_loading_delay_ms", _map_loading_delay_ms))
	_map_loading_min_ms = int(values.get("map_loading_min_ms", _map_loading_min_ms))
	_map_loading_fade_ms = int(values.get("map_loading_fade_ms", _map_loading_fade_ms))
	_session_start_slice_ms = int(values.get("session_start_slice_ms", _session_start_slice_ms))
	_coach_ride_ms = int(values.get("coach_ride_ms", _coach_ride_ms))
	_move_title_ms = int(values.get("move_title_ms", _move_title_ms))
	_special_title_ms = int(values.get("special_title_ms", _special_title_ms))
	_damage_float_ms = int(values.get("damage_float_ms", _damage_float_ms))
	_hit_shake_ms = int(values.get("hit_shake_ms", _hit_shake_ms))
	_crack_flash_ms = int(values.get("crack_flash_ms", _crack_flash_ms))
	_mend_ms = int(values.get("mend_ms", _mend_ms))
	_fall_ms = int(values.get("fall_ms", _fall_ms))
	_end_stamp_ms = int(values.get("end_stamp_ms", _end_stamp_ms))
	_turn_cue_ms = int(values.get("turn_cue_ms", _turn_cue_ms))
	_intent_pulse_ms = int(values.get("intent_pulse_ms", _intent_pulse_ms))
	_beat_chip_ms = int(values.get("beat_chip_ms", _beat_chip_ms))
	_beat_fill_ms = int(values.get("beat_fill_ms", _beat_fill_ms))
	_knockout_choice_guard_ms = int(values.get("knockout_choice_guard_ms", _knockout_choice_guard_ms))
	_scene_step_ms = int(values.get("scene_step_ms", _scene_step_ms))
	_scene_windup_ms = int(values.get("scene_windup_ms", _scene_windup_ms))
	_hit_stop_ms = int(values.get("hit_stop_ms", _hit_stop_ms))
	_scene_flash_ms = int(values.get("scene_flash_ms", _scene_flash_ms))
	_scene_dust_ms = int(values.get("scene_dust_ms", _scene_dust_ms))
	_afterimage_ms = int(values.get("afterimage_ms", _afterimage_ms))
	_scene_return_ms = int(values.get("scene_return_ms", _scene_return_ms))
	_beat_pause_ms = int(values.get("beat_pause_ms", _beat_pause_ms))
	_battle_zoom_ms = int(values.get("battle_zoom_ms", _battle_zoom_ms))
	_arena_draw_ms = int(values.get("arena_draw_ms", _arena_draw_ms))
	_impact_burst_ms = int(values.get("impact_burst_ms", _impact_burst_ms))
	_arena_take_down_ms = int(values.get("arena_take_down_ms", _arena_take_down_ms))
	_arena_restyle_ms = int(values.get("arena_restyle_ms", _arena_restyle_ms))
	_opening_camera_ms = int(values.get("opening_camera_ms", _opening_camera_ms))
	_opening_slide_ms = int(values.get("opening_slide_ms", _opening_slide_ms))
	_opening_step_ms = int(values.get("opening_step_ms", _opening_step_ms))
	_opening_full_fights = int(values.get("opening_full_fights", _opening_full_fights))
	_tip_ms = int(values.get("tip_ms", _tip_ms))
	_guide_skip_ms = int(values.get("guide_skip_ms", _guide_skip_ms))
	return self


## A copy of this record with `values` over it (tests).
func but(values: Dictionary) -> FeelDefinition:
	var copy := FeelDefinition.new()
	for key: String in KEYS:
		copy.set("_" + key, get("_" + key))
	return copy.with_values(values)


## The languages with a reading speed of their own (dialogue_auto_char_ms_<language>).
const AUTO_LANGUAGES: Array[String] = ["en", "ko", "ja", "es", "pt", "ru"]

const KEYS: Array[String] = [
	"dialogue_auto_ms", "dialogue_auto_char_ms", "dialogue_auto_char_ms_en", "dialogue_auto_char_ms_ko", "dialogue_auto_char_ms_ja",
	"dialogue_auto_char_ms_es", "dialogue_auto_char_ms_pt", "dialogue_auto_char_ms_ru",
	"dialogue_auto_min_ms", "dialogue_auto_max_ms", "dialogue_press_guard_ms", "dialogue_question_guard_ms", "scene_bars_ms", "scene_bars_percent", "scene_action_ms",
	"map_fade_out_ms", "map_fade_in_ms", "map_banner_ms", "door_fade_out_ms", "door_fade_in_ms", "camera_follow_speed", "move_accel_ms",
	"move_stop_ms", "speech_bubble_ms", "speech_bubble_char_ms", "speech_reach_px", "dialogue_char_ms", "glance_lines", "glance_chars", "room_text_ms", "room_text_char_ms", "menu_fade_ms", "battle_slow_percent",
	"battle_fast_percent", "battle_line_ms", "bar_tween_ms", "hit_flash_ms", "battle_end_hold_ms",
	"training_step_ms", "training_auto_step_ms", "training_settled_ms", "training_settled_short_ms", "training_stage_ms", "growth_moment_ms", "world_fx_ms", "corner_slide_px", "phone_view_percent", "voxel_worlds_kept",
	"map_loading_slice_ms", "map_loading_delay_ms", "map_loading_min_ms", "map_loading_fade_ms", "session_start_slice_ms", "coach_ride_ms",
	"move_title_ms", "special_title_ms", "damage_float_ms", "hit_shake_ms", "crack_flash_ms", "mend_ms", "fall_ms", "end_stamp_ms",
	"turn_cue_ms", "intent_pulse_ms", "beat_chip_ms", "beat_fill_ms", "knockout_choice_guard_ms",
	"scene_step_ms", "scene_windup_ms", "hit_stop_ms", "scene_flash_ms", "scene_dust_ms", "afterimage_ms", "scene_return_ms", "beat_pause_ms", "battle_zoom_ms",
	"impact_burst_ms", "arena_draw_ms", "arena_take_down_ms", "arena_restyle_ms", "opening_camera_ms", "opening_slide_ms", "opening_step_ms", "opening_full_fights",
	"tip_ms", "guide_skip_ms",
]


static func from_record(reader: ContentRecordReader) -> FeelDefinition:
	var values: Dictionary = {}
	for key: String in KEYS:
		values[key] = reader.integer(key, 0)
	reader.finish()
	for key: String in KEYS:
		if int(values[key]) < 0:
			reader.fail(key, "must not be negative")
	if int(values["scene_bars_percent"]) > 25:
		reader.fail("scene_bars_percent", "at most 25 (the two bars leave half the screen)")
	if int(values["dialogue_auto_max_ms"]) > 0 and int(values["dialogue_auto_max_ms"]) < int(values["dialogue_auto_min_ms"]):
		reader.fail("dialogue_auto_max_ms", "not under dialogue_auto_min_ms")
	if (int(values["glance_lines"]) > 0) != (int(values["glance_chars"]) > 0):
		reader.fail("glance_chars", "glance_lines and glance_chars come together")
	if int(values["phone_view_percent"]) > 100:
		reader.fail("phone_view_percent", "at most 100 (a phone's camera rests no farther out than the map's own framing)")
	return FeelDefinition.new().with_values(values)
