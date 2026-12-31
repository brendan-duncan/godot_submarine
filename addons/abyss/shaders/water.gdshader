shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_always;
#include "res://addons/tessarakkt.oceanfft/shaders/OceanCommon.gdshaderinc"
uniform sampler2D panorama : filter_linear_mipmap, repeat_enable;
uniform sampler2D scene : hint_screen_texture, filter_linear;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform float clock;
uniform float wet;
varying vec3 world;
varying vec2 coords;
varying float crest;
const vec3 sun = vec3(-0.437,0.819,0.372);

float swell(vec2 p) {
	return 0.18*sin(dot(p,vec2(0.32,0.21))-clock*1.95)+0.085*sin(dot(p,vec2(-0.35,0.72))+clock*2.8);
}
void vertex() {
	coords = VERTEX.xz + MODEL_MATRIX[3].xz;
	vec3 d = get_displacement(coords);
	VERTEX += d * 0.78 * smoothstep(0.85,3.25,length(VERTEX.xz));
	VERTEX.y += swell(coords);
	world = VERTEX + MODEL_MATRIX[3].xyz;
	crest = d.y;
}
vec3 sky(vec3 dir){
	vec2 uv = vec2(atan(dir.x,-dir.z)/TAU+0.5,acos(clamp(dir.y,0.01,1.))/PI);
	return min(textureLod(panorama,uv,1.9).rgb,vec3(3.));
}
float micro(vec2 p) {
	return sin(p.x*23.+p.y*9.+clock*14.+sin(p.y*11.))+
		0.47*sin(p.y*47.+p.x*16.-clock*21.+sin(p.x*22.)) +
		0.36*sin(p.x*71.-p.y*33.+clock*25.);
}
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 ray = normalize(world-eye);
	float dist = distance(world,eye);
	if (dist < 0.88) { discard; }
	vec2 p = coords;
	float h = 0.17;
	vec2 x = vec2(h,0.);
	float sx = get_displacement(p+x).y - get_displacement(p-x).y;
	float sz = get_displacement(p+x.yx).y - get_displacement(p-x.yx).y;
	vec2 slope = vec2(sx,sz)*0.78 + vec2(swell(p+x)-swell(p-x),swell(p+x.yx)-swell(p-x.yx));
	slope += 0.0058*vec2(micro(p),micro(p.yx+3.)) * (1.-smoothstep(3.,32.,dist));
	vec3 n = normalize(vec3(-slope.x,2.*h,-slope.y));
	vec3 reflected = reflect(ray,n);
	float ndv = clamp(dot(-ray,n),0.,1.);
	float fresnel = 0.022+0.93*pow(1.-ndv,5.);
	vec3 light = sky(reflected)*0.71;
	float glint = clamp(dot(reflected,sun),0.,1.);
	light += vec3(1.,0.89,0.66)*(38.*pow(glint,1100.)+1.45*pow(glint,65.));
	vec4 hit = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,texture(depth,SCREEN_UV).r,1.);
	// Keep waves outside the transparent dome and behind its solid rim.
	if (length(hit.xyz)/max(0.000001,hit.w)<1.52) { discard; }
	float thickness = max(0.,(-hit.z/max(hit.w,0.00001))+VERTEX.z);
	vec3 transmission = exp(-vec3(0.39,0.125,0.11)*thickness);
	vec3 deep = vec3(0.002,0.056,0.091)+vec3(0.,0.062,0.057)*smoothstep(-0.2,0.35,crest);
	vec3 refracted = texture(scene,SCREEN_UV+n.xz*0.009*clamp(thickness,0.,1.)).rgb;
	vec3 water = mix(mix(deep,refracted,transmission),light,fresnel);
	float foam = smoothstep(0.22,0.43,crest+0.06*micro(p*0.35))*smoothstep(0.1,0.4,length(n.xz));
	foam += (1.-smoothstep(0.,1.4,thickness))*(0.45+0.2*micro(p*0.22));
	water = mix(water,vec3(0.92,1.,1.04),clamp(foam,0.,1.));
	water = mix(water,vec3(0.46,0.65,0.83),1.-exp(-0.00067*dist));
	// Below the surface, light from above fits through Snell's window.
	vec3 through = refract(ray,-n,1.333);
	vec3 underside = vec3(0.006,0.19,0.245)*(0.94+0.86*reflected.y);
	if(dot(through,through)>0.01) {
		underside = sky(through)*vec3(0.43,0.92,1.06)+vec3(0.035,0.16,0.19);
	}
	
	ALBEDO = mix(water,underside,wet);
}
