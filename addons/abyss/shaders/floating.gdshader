shader_type spatial;
#include "res://addons/tessarakkt.oceanfft/shaders/OceanCommon.gdshaderinc"
uniform sampler2D paint : source_color, hint_default_white, filter_linear_mipmap;
uniform sampler2D relief : hint_normal,filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.);
void vertex(){
	// The CPU has already positioned the origin on the long swells.
	// Translate the entire mesh with the same FFT sample as the local water.
	vec3 shift = get_displacement(MODEL_MATRIX[3].xz)*0.78;
	VERTEX += inverse(mat3(MODEL_MATRIX))*shift;
}
void fragment(){
	ALBEDO = texture(paint,UV).rgb*tint;
	NORMAL_MAP = texture(relief,UV).xyz;
	ROUGHNESS = 0.61;
}
