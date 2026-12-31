shader_type spatial;
render_mode cull_disabled, unshaded, depth_prepass_alpha;
varying float pulse;
void vertex(){
	pulse = sin(TIME*2.6+MODEL_MATRIX[3].x-VERTEX.y*4.);
	VERTEX.xz *= 0.97+0.13*pulse;
	VERTEX.y *= 1.-pulse*0.12;
	VERTEX.xz += max(0.,-VERTEX.y)*vec2(sin(TIME*1.6+VERTEX.y*7.)*0.105+0.16,0.067*pulse);
}
void fragment(){
	float ribs = pow(abs(cos(UV.x*31.41593)),16.);
	float rim = pow(1.-abs(dot(VIEW,NORMAL)),2.);
	float glow = 0.19+ribs*0.26 + 0.37*rim + 0.27*smoothstep(0.85,1.,UV.y);
	ALBEDO = mix(vec3(0.32,0.43,0.98),vec3(0.63,1.62,1.7),glow);
	ALPHA = COLOR.r<0.5 ? 0.45*(1.-UV.y) : glow;
}
