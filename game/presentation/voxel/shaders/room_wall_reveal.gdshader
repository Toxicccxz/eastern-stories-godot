shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;

#define ROOM_REVEAL
#include "occlusion_mask.gdshaderinc"
#include "room_walls.gdshaderinc"
