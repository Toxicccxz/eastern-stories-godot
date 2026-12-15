class_name MusicCue
extends RefCounted

## 声音底座 (DECISIONS「声音底座」): what MusicRules says should be heard now.

## A track id of music.json, or empty for none.
var track_id: StringName = &""
## The track's loudness against its file, in dB (its own db, a fight's duck, indoors, a page).
var db: float = 0.0
## The Music bus's low pass: AudioBuses.MUSIC_OPEN_HZ when nothing muffles it.
var low_pass_hz: float = AudioBuses.MUSIC_OPEN_HZ
## How long the change to this cue takes, in seconds.
var fade_seconds: float = 0.0


func same_as(other: MusicCue) -> bool:
	return other != null and other.track_id == track_id and is_equal_approx(other.db, db) and is_equal_approx(other.low_pass_hz, low_pass_hz)
