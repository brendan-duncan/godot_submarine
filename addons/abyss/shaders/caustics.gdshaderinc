// Refracted sunlight projected along the direction of the surface light.
float caustics(vec3 pos, float time) {
	vec2 p = (pos.xz + pos.y * vec2(0.35,0.22))*1.9;
	p += 0.32*sin(p.yx*1.3+time*0.83) + 0.17*cos(p*2.4-time*1.1);
	vec2 a = floor(p);
	vec2 b = fract(p);
	vec2 nearest = vec2(9.);
	for(int j=-1;j<=1;j++) {
		for(int i=-1;i<=1;i++) {
			vec2 k = vec2(float(i), float(j));
			vec2 h = fract(sin(vec2(dot(k+a,vec2(127.1,311.7)),dot(k+a,vec2(269.5,183.3))))*4375.51);
			vec2 offset = k + 0.5 + 0.43*sin(6.283*h+time*0.77) - b;
			float d = dot(offset,offset);
			nearest = vec2(min(nearest.x,d), min(nearest.y,max(nearest.x,d)));
		}
	}
	float line = nearest.y-nearest.x;
	return (0.37*exp(-line*5.) + 1.25*exp(-line*24.))*smoothstep(-32.,-2.,pos.y);
}
