shader_type spatial;
render_mode cull_disabled;
#include "caustics.gdshaderinc"
varying vec3 world;
varying vec3 pigment;
void vertex(){
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	pigment = COLOR.rgb;
}
void fragment(){
	float polyps = sin(world.x*385.)*cos(world.y*373.)*sin(world.z*427.);
	vec3 tip = mix(pigment,vec3(0.99,0.82,0.56),0.78*UV.y);
	ALBEDO = tip*(0.78+0.26*polyps)*(1.+caustics(world,TIME));
	ROUGHNESS = 0.85;
}
