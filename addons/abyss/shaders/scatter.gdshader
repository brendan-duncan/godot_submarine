shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled;
uniform sampler2D depth : hint_depth_texture,filter_nearest;
uniform sampler2D pattern : repeat_enable, filter_linear_mipmap;
uniform float strength;
uniform float flood;
void vertex(){
	POSITION = vec4(VERTEX.xy,1.,1.);
}
void fragment(){
	vec2 uv = SCREEN_UV;
	vec4 hit = INV_PROJECTION_MATRIX*vec4(uv*2.-1.,texture(depth,uv).r,1.);
	vec3 view = hit.xyz/max(0.000001,hit.w);
	vec3 dir = mat3(INV_VIEW_MATRIX)*normalize(view);
	vec3 eye = CAMERA_POSITION_WORLD;
	if (strength < 0.001) { discard; }
	float dist = min(length(view),48.);
	float falloff = smoothstep(1.18,3.6,dist);
	// Integrate scattered light along the sight line. Two advected fields
	// shape the bands of light cast down from the moving surface.
	vec3 sun = vec3(-0.37,1.,0.18);
	float len = min(dist,max(0.,-eye.y)/max(0.001,dir.y));
	float beams = 0.;
	float jitter = 0.5;
	vec2 drift = vec2(0.007,0.013)*TIME;
	for(int i=0;i<24;i++){
		float t = len*(float(i)+jitter)/24.;
		vec3 p = eye+dir*t;
		vec2 wave = (p.xz-p.y*sun.xz)*vec2(0.026,0.045);
		float v = textureLod(pattern,wave+drift,3.).r;
		float w = textureLod(pattern,wave.yx*0.54-drift,3.).r;
		beams += pow(smoothstep(0.41,0.73,0.6*v+0.4*w),2.) * exp(0.047*p.y-t*0.061);
	}
	float wash = flood*pow(max(dot(normalize(view),normalize(vec3(0.,-0.26,-1.))),0.),19.);
	float up = smoothstep(-0.4,0.8,dir.y);
	vec3 radiance = vec3(0.045,0.29,0.34)*beams*len/210.;
	radiance += vec3(0.027,0.17,0.21)*up*(1.-exp(-0.085*dist))*exp(eye.y*0.045);
	radiance += vec3(0.009,0.022,0.022)*wash;
	ALBEDO = radiance;
	ALPHA = strength*falloff;
}
