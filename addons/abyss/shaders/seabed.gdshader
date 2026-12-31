shader_type spatial;
#include "caustics.gdshaderinc"
uniform sampler2D sand : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D reef : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D reef_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D satellite : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 extent;
uniform bool use_satellite = false;
varying vec3 world;
varying vec3 slope;

void vertex(){
	world = VERTEX;
	slope = NORMAL;
	TANGENT = normalize(cross(NORMAL, vec3(0.,0.,1.)));
	BINORMAL = cross(TANGENT,NORMAL);
}
void fragment(){
	vec2 uv = world.xz*0.44;
	vec2 s = uv + 0.07*sin(uv.yx*1.6);
	float ripple = sin(s.x*36. + 1.5*sin(s.y*4.) + 0.6*cos(s.y*8.));
	float patches = texture(reef,uv*0.083).g + texture(sand,uv*0.19).g*0.5;
	float blend = smoothstep(0.22,0.42, patches + 3.*(1.-slope.y));
	vec3 grain = texture(sand,s).rgb*(1.0+0.14*ripple);
	vec3 rubble = texture(reef,uv*1.4).rgb;
	vec3 land = texture(reef,world.xy*0.11+world.zz*0.054).rgb;
	vec3 normal = mix(texture(sand_n,s).xyz,texture(reef_n,uv*1.4).xyz,blend);
	normal.x += 0.06*ripple*(1.-blend);
	NORMAL_MAP = normal;
	NORMAL_MAP_DEPTH = 1.25;
	float shore = smoothstep(-1.,1.,world.y);
	vec3 rock = (0.18*rubble+land)*vec3(0.32,0.20,0.145)*(0.53+0.47*smoothstep(0.3,2.6,world.y));
	if (use_satellite && world.y > 0.) {
		vec2 grid = world.xz / (2.0*extent) + 0.5;
		vec2 pixel = (grid * 512.0 + 0.5) / 513.0;
		vec3 pigment = texture(satellite,pixel).rgb;
		rock = mix(rock, pigment*(0.49+land.g), 0.78*smoothstep(0.,6.,world.y));
	}
	vec3 bottom = mix(grain,rubble*vec3(0.83,0.85,0.65),blend);
	bottom *= (0.7 + patches) * (1.+caustics(world,TIME));
	ALBEDO = mix(bottom,rock,shore);
	ROUGHNESS = 0.87;
}
