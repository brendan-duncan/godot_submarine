shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
instance uniform float species = 0.;
void vertex(){
	local = VERTEX;
	float beat = TIME*10.+MODEL_MATRIX[3].x;
	VERTEX.z += pow(max(0.,0.29-VERTEX.x),2.)*sin(beat+VERTEX.x*4.)*0.26;
}
void fragment(){
	vec2 p = local.xy;
	float bars = smoothstep(0.43,0.65,cos((p.x+0.21*p.y*p.y)*37.0));
	vec3 side = mix(vec3(0.79,0.91,0.94),vec3(0.024,0.17,0.27),smoothstep(-0.07,0.24,p.y));
	if(species>0.33) side = mix(vec3(1.,0.7,0.028),vec3(1.,0.29,0.008),smoothstep(-0.1,0.15,p.y));
	if(species>0.66) side = mix(vec3(0.035,0.22,0.57),vec3(0.008,0.027,0.082),smoothstep(0.,0.16,p.y));
	if(species<0.66) side *= 1.-0.89*bars*smoothstep(-0.19,0.07,p.y);
	float scales = sin(p.x*255.)*sin(p.y*207.+1.27*sin(p.x*127.));
	side *= 1.+0.093*scales;
	if(COLOR.r<0.5) side = mix(side,vec3(1.,0.59,0.018),0.65);
	float eye = length(p-vec2(0.304,0.043));
	if(eye<0.036) side = vec3(0.88,0.75,0.26);
	if(eye<0.026) side = vec3(0.002,0.009,0.016);
	if(length(p-vec2(0.31,0.053))<0.008) side=vec3(1.);
	ALBEDO = side*0.56;
	ROUGHNESS = 0.31;
	RIM = 0.14;
}
