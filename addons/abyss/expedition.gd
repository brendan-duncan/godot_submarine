extends Node3D

const Bed = preload("seabed.gd")
const Sea = preload("ocean.gd")
const Cabin = preload("cabin.gd")
const Reef = preload("reef.gd")
const Islands = preload("islands.gd")

const SCAN_RADIUS := 8.0
const SCAN_SECONDS := 2.5
const MIN_ALTITUDE := 2.25

var terrain_data: Resource
var land_color: Resource
var skyline_data: Resource
var start: Vector3
var heading: float
var stations: Array[Vector2]
var bed := Bed.new()
var sea := Sea.new()
var sub := Node3D.new()
var cabin := Cabin.new()
var camera := Camera3D.new()
var reef := Reef.new()
var scatter := ShaderMaterial.new()
var env := Environment.new()
var sun := DirectionalLight3D.new()
var speed := 0.0
var vertical := 0.0
var turn := 0.0
var clearance := 0.0
var wet := 0.0
var aim := Vector2.ZERO
var lamps := true
var active := 0
var progress := 0.0
var targets: Array[Vector3]
var origin_heading: float
var limited := ""
var hint := 12.0
var help := false
var overlay := CanvasLayer.new()
var help_text := Label.new()
var surfaced := true
var wake := AudioStreamPlayer.new()

func _ready() -> void:
	name = "Expedition"
	sub.name = "Submarine"
	bed.name = "Seabed"
	sea.name = "Ocean"
	cabin.name = "Cabin"
	camera.name = "Pilot"
	reef.name = "Reef"
	origin_heading = heading
	_setup_world()
	add_child(bed)
	bed.build(terrain_data, land_color)
	if skyline_data:
		var islands := Islands.new()
		islands.name = "Islands"
		add_child(islands)
		islands.build(skyline_data)
	add_child(sea)
	add_child(sub)
	_setup_camera()
	sub.add_child(cabin)
	cabin.build(self)
	_setup_survey()
	_reset()
	_setup_hints()
	_engine_audio()

func _setup_camera() -> void:
	sub.add_child(camera)
	camera.near = 0.035
	camera.far = 60000
	camera.fov = 66
	camera.current = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2,2)
	var beam := MeshInstance3D.new()
	beam.mesh = quad
	beam.extra_cull_margin = 100.
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scatter.shader = preload("shaders/scatter.gdshader")
	var pattern := NoiseTexture2D.new()
	pattern.noise = FastNoiseLite.new()
	pattern.noise.frequency = 0.022
	pattern.seamless = true
	scatter.set_shader_parameter("pattern",pattern)
	scatter.render_priority = 8
	beam.material_override = scatter
	camera.add_child(beam)

func _setup_survey() -> void:
	for p in stations:
		targets.append(Vector3(p.x,bed.elevation(p.x,p.y)+2.8,p.y))
	add_child(reef)
	reef.build(bed,targets,start)

func _setup_world() -> void:
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := PanoramaSkyMaterial.new()
	sky.panorama = Sea.SKY
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.91
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.ssao_enabled = true
	env.ssao_radius = 0.65
	env.ssao_intensity = 3.1
	env.glow_enabled = true
	env.glow_intensity = 0.19
	env.glow_bloom = 0.025
	add_child(sun)
	sun.look_at(Vector3(0.437,-0.819,-0.372))
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 115
	sun.shadow_blur = 1.8

func _reset() -> void:
	heading = origin_heading
	sub.position = start
	speed = 0
	surfaced = true
	turn = 0
	vertical = 0
	aim = Vector2.ZERO
	progress = 0
	active = 0
	hint = 12

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_L: lamps = not lamps
			KEY_R: _reset()
			KEY_H,KEY_F1: help = not help
			KEY_ESCAPE:
				if help: help = false
				else: get_tree().quit()
			KEY_F11:
				var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
			KEY_M: wake.stream_paused = not wake.stream_paused
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if e.pressed else Input.MOUSE_MODE_VISIBLE
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		aim = (aim - e.relative*0.0026).clamp(Vector2(-0.57,-0.48),Vector2(0.57,0.57))

func _axis(positive: Key, negative: Key) -> float:
	return float(Input.is_physical_key_pressed(positive))-float(Input.is_physical_key_pressed(negative))

func _physics_process(dt: float) -> void:
	if help: return
	var drive := _axis(KEY_W,KEY_S)
	var lift := _axis(KEY_E,KEY_Q)
	var rudder := _axis(KEY_D,KEY_A)
	if Input.is_physical_key_pressed(KEY_SPACE):
		drive = 0
		lift = 0
		rudder = 0
		speed = move_toward(speed,0,dt*6)
		vertical = move_toward(vertical,0,dt*6)
	pilot(dt,drive,rudder,lift)

func pilot(dt: float, drive: float, rudder: float, lift: float) -> void:
	_update_motors(dt, drive, rudder, lift)
	heading = fposmod(heading + turn * dt, 360.0)
	var yaw := deg_to_rad(heading)
	var forward := Vector3(sin(yaw),0,-cos(yaw))
	var velocity := forward * speed + Vector3.UP * vertical
	var next_position := sub.position + velocity * dt
	if lift < 0:
		surfaced = false
	sub.position = _limit_position(next_position, dt)
	clearance = sub.position.y - bed.elevation(sub.position.x, sub.position.z)
	_tilt(yaw)
	_scan(dt)

func _update_motors(dt: float, drive: float, rudder: float, lift: float) -> void:
	var max_speed := 6.0 if drive > 0 else 3.0
	var acceleration := 1.8 if drive != 0 else 1.05
	var lift_rate := 2.6 if lift != 0 else 3.9
	speed = move_toward(speed, drive * max_speed, dt * acceleration)
	turn = move_toward(turn, rudder * 29.0, dt * 56.0)
	vertical = move_toward(vertical, lift * 2.6, dt * lift_rate)

func _limit_position(p: Vector3, dt: float) -> Vector3:
	var bound := Bed.HALF-Vector2.ONE*40
	limited = ""
	if abs(p.x)>bound.x or abs(p.z)>bound.y:
		limited = "CHART EDGE"
		p.x = sub.position.x
		p.z = sub.position.z
		speed = 0.
	var floor_y := bed.elevation(p.x,p.z)
	for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		floor_y = maxf(floor_y,bed.elevation(p.x+dir.x*1.8,p.z+dir.y*1.8))
	if floor_y > -2.4 or floor_y + MIN_ALTITUDE > sub.position.y + dt*3.4:
		p.x = sub.position.x
		p.z = sub.position.z
		speed = 0.
		floor_y = bed.elevation(p.x,p.z)
		limited = "WALL"
	if p.y < floor_y + MIN_ALTITUDE:
		p.y = floor_y + MIN_ALTITUDE
		vertical = maxf(vertical,0.)
		limited = "ALT HOLD"
	var top := 1.1 + sea.level(p)
	if p.y > top and vertical>=0: surfaced = true
	if surfaced or p.y > top:
		p.y = top
		vertical = minf(vertical,0.)
	return p

func _tilt(yaw: float) -> void:
	var motion := smoothstep(-1.2,1.1,sub.position.y)
	sub.rotation = Vector3(vertical*0.056 + motion*0.018*sin(sea.clock*1.95),-yaw,
		-turn*0.0016 + motion*0.024*cos(sea.clock*1.72))

func _scan(dt: float) -> void:
	if active >= targets.size():
		return
	var distance := sub.position.distance_to(targets[active])
	var slow := absf(speed) < 1.5 and absf(vertical) < 1.0
	if distance >= SCAN_RADIUS or not slow:
		progress = 0.0
		return
	progress += dt / SCAN_SECONDS
	if progress >= 1.0:
		active += 1
		progress = 0.0

func _process(dt: float) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		aim = aim.lerp(Vector2.ZERO,1.-exp(-dt*6))
	camera.rotation = Vector3(aim.y,aim.x,0)
	var p := sub.position
	wet = 1.-smoothstep(-0.36,0.28,p.y-sea.level(p))
	sea.advance(dt,p,wet)
	_light_water(p.y)
	reef.advance(dt,p,sea,active)
	cabin.refresh(dt,lamps)
	_update_hints(dt)
	wake.pitch_scale = 0.82+absf(speed)*0.063+absf(vertical)*0.062
	wake.volume_db = -23+absf(speed)*0.86

func _light_water(height: float) -> void:
	var daylight := exp(minf(0,height)*0.042)
	scatter.set_shader_parameter("strength",wet*0.7)
	scatter.set_shader_parameter("flood",1.0 if lamps else 0.0)
	env.fog_density = lerpf(0.00065,0.072,wet)
	env.fog_sky_affect = wet
	env.fog_light_color = Color("b2d3f3").lerp(Color("054e75"),wet)
	env.fog_light_energy = lerpf(1.,0.06+daylight*0.83,wet)
	env.ambient_light_color = Color("cde0f0").lerp(Color("85bbd3"),wet)
	env.ambient_light_energy = lerpf(0.66,0.06+0.66*daylight,wet)
	sun.light_color = Color("fff2d5").lerp(Color("a7efff"),wet)
	sun.light_energy = lerpf(2.25,2.1*daylight,wet)

func _update_hints(dt: float) -> void:
	hint -= dt
	help_text.visible = help or hint>0
	help_text.text = "W S   Drive     /     A D   Steer     /     Q   Dive     /     E   Rise     /     H   Guide"
	if help:
		help_text.text = "N E R E I D    /    MOLOKINI  •  FIELD GUIDE\n\nSurvey three instruments in sequence. Follow the bearing on the right display.\nHold within 8 m at low speed for 2.5 seconds to log a reading.\n\nW / S     Forward / reverse          A / D     Turn left / right\nQ / E     Dive / rise                         Space     Brake and hover\nHold right mouse     Look around          L     Floodlights\nR     Restart survey          M     Sound          F11     Fullscreen\n\nH     Resume                     Esc     Close guide or exit\n\nNOAA  /  Mapzen  /  USGS  •  Contains modified Copernicus Sentinel data 2024"

func _setup_hints() -> void:
	add_child(overlay)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	center.position.y = 86
	center.add_child(help_text)
	help_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_text.add_theme_font_size_override("font_size",18)
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color(0.009,0.026,0.042,0.91)
	backing.set_corner_radius_all(6)
	backing.content_margin_left = 24
	backing.content_margin_right = 24
	backing.content_margin_top = 10
	backing.content_margin_bottom = 10
	help_text.add_theme_stylebox_override("normal",backing)

func _engine_audio() -> void:
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 22050
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = stream.mix_rate*3
	var bytes := PackedByteArray()
	bytes.resize(stream.loop_end*2)
	var noise := 0.
	for i in stream.loop_end:
		var t := TAU*i/stream.mix_rate
		noise = lerpf(noise,randf_range(-1,1),0.055)
		var hum := sin(t*52+0.26*sin(t*4))+0.26*sin(t*104)+0.1*sin(t*209)
		bytes.encode_s16(2*i,int(8500*hum+15500*noise))
	stream.data = bytes
	wake.stream = stream
	wake.volume_db = -23
	add_child(wake)
	wake.play()
