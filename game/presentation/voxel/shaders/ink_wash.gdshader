shader_type canvas_item;
render_mode unshaded;
uniform sampler2D page : hint_screen_texture, filter_linear_mipmap, repeat_disable;
#define WASH_DETAIL
#include "ink_wash.gdshaderinc"
