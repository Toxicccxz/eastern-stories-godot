class_name AmbienceContext
extends MusicContext

## 环境声 (DECISIONS「环境声」): what AmbienceRules mixes the world's sounds from — the music's
## context (page, map, indoors, hour, fight) and what only the ambience listens to: the ground
## under the player, the room's use, rain, water nearby. Read by AmbienceDirector, or set by a test.

## The landscape under the title menu, empty once the journey starts.
var title_scene: StringName = &""
var zone_id: StringName = &""
## The TerrainGround kind under the player (street, grass, cave_floor...), "" off the ground.
var ground: String = ""
## The room's use (RoomLife: inn_hall, smithy, kitchen...), "" outside or unset.
var room_use: String = ""
## Rain falls where the player stands (VoxelWeather: outdoors, the map takes rain, the sky full).
var raining: bool = false
## The sky's rain falls on this map at all (heard on the roof indoors).
var rain_here: bool = false
## Water within reach: 1 beside it, 0 at the reach or beyond.
var water_near: float = 0.0
