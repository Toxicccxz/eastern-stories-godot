shader_type canvas_item;
render_mode unshaded;
uniform sampler2D page : hint_screen_texture, filter_linear, repeat_disable;
#include "ink_wash.gdshaderinc"
