// Gwiazdki i szyldy zawsze zwrócone do kamery, rysowane na wierzchu
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/planet.gdshaderinc"

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(bend_point(MODEL_MATRIX[3].xyz), 1.0));
}

void fragment() {
	// UV.x = 1 dla ciemnej obwódki
	ALBEDO = mix(pow(COLOR.rgb, vec3(2.2)), vec3(0.015), UV.x);
	ALPHA = 1.0;
}
