class_name AudioBuses
extends RefCounted

## 声音底座 (DECISIONS「声音底座」): the game's sound buses under Master. 音乐 is the Music bus
## (MusicDirector's tracks; a low pass on it muffles the music indoors), 音效 the Effects bus
## (the fight's sounds, the moments', footsteps), 环境 the Ambience bus (AmbienceDirector's beds:
## wind, birds, voices, rain; DECISIONS「环境声」). AmbienceMuffled sends to Ambience through a
## low pass: the outside heard from a room. Made here, at the first settings apply, rather than in a
## bus layout file: one place names them, and a test can count on them.

const MASTER: StringName = &"Master"
const MUSIC: StringName = &"Music"
const EFFECTS: StringName = &"Effects"
const AMBIENCE: StringName = &"Ambience"
## The outside heard through walls: a low pass, then the Ambience bus.
const AMBIENCE_MUFFLED: StringName = &"AmbienceMuffled"
const AMBIENCE_MUFFLED_HZ: float = 900.0
## The Music bus's first effect: open (MUSIC_OPEN_HZ) unless MusicDirector muffles it.
const MUSIC_LOW_PASS: int = 0
const MUSIC_OPEN_HZ: float = 20500.0


## Makes the Music, Effects and Ambience buses (each sending to Master) and AmbienceMuffled
## (sending to Ambience), if they are not there.
static func ensure() -> void:
	for bus_name: StringName in [MUSIC, EFFECTS, AMBIENCE, AMBIENCE_MUFFLED]:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		var index: int = AudioServer.bus_count
		AudioServer.add_bus(index)
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, AMBIENCE if bus_name == AMBIENCE_MUFFLED else MASTER)
		if bus_name == MUSIC:
			var low_pass := AudioEffectLowPassFilter.new()
			low_pass.cutoff_hz = MUSIC_OPEN_HZ
			AudioServer.add_bus_effect(index, low_pass, MUSIC_LOW_PASS)
		elif bus_name == AMBIENCE_MUFFLED:
			var muffle := AudioEffectLowPassFilter.new()
			muffle.cutoff_hz = AMBIENCE_MUFFLED_HZ
			AudioServer.add_bus_effect(index, muffle, 0)


## `bus` at `percent` of full (0: muted).
static func set_share(bus_name: StringName, percent: int) -> void:
	var bus: int = AudioServer.get_bus_index(bus_name)
	if bus < 0:
		return
	var share: float = clampf(float(percent) / 100.0, 0.0, 1.0)
	AudioServer.set_bus_mute(bus, share <= 0.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(share, 0.001)))


## The Music bus's low pass, or null.
static func music_low_pass() -> AudioEffectLowPassFilter:
	var bus: int = AudioServer.get_bus_index(MUSIC)
	if bus < 0 or AudioServer.get_bus_effect_count(bus) <= MUSIC_LOW_PASS:
		return null
	return AudioServer.get_bus_effect(bus, MUSIC_LOW_PASS) as AudioEffectLowPassFilter
