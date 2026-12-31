shader_type spatial;
render_mode unshaded, fog_disabled;
varying float distance_km;

void vertex() {
	float distance_m = length(VERTEX.xz - CAMERA_POSITION_WORLD.xz);
	distance_km = distance_m * 0.001;
	// Approximate curvature drop relative to the pilot's local sea-level plane.
	VERTEX.y -= distance_m * distance_m / 12742000.0;
}
void fragment() {
	// Give the skyline its own haze so local sea spray doesn't hide Maui.
	if (CAMERA_POSITION_WORLD.y < -0.25) { discard; }
	float haze = 1.0 - exp(-distance_km * 0.060);
	vec3 horizon = mix(vec3(0.09,0.17,0.26),vec3(0.38,0.48,0.62),smoothstep(8.,52.,distance_km));
	ALBEDO = mix(min(COLOR.rgb, vec3(0.32)) * 0.62, horizon, haze);
}
