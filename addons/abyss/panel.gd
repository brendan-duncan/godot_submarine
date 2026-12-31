extends Control

const WHITE := Color("e4fbff")
const DIM := Color("83afbf")
const LINE := Color("285466")
const TEAL := Color("43fbd2")
const GOLD := Color("ffc45e")
var sim
var index: int
var font := ThemeDB.fallback_font

func label(x: float, y: float, value: String, size: int, c := WHITE) -> void:
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func _draw() -> void:
	draw_rect(Rect2(0,0,704,300),Color("03171e"))
	draw_rect(Rect2(0,0,704,40),Color("0d303a"))
	draw_rect(Rect2(0,0,7,40),TEAL)
	var pos: Vector3 = sim.sub.position
	var depth := maxf(0.,-pos.y)
	var hd: float = sim.heading
	var speed: float = sim.speed
	match index:
		0:
			label(22,29,"01   /   DIVE",24,TEAL)
			label(468,29,"FLOODS   ON" if sim.lamps else "FLOODS   OFF",22,GOLD)
			label(25,82,"DEPTH   /   M",23,DIM)
			label(335,82,"ALTITUDE   /   M",23,DIM)
			label(20,160,"%05.1f"%depth,76)
			label(330,160,"%05.1f"%sim.clearance,76,GOLD if sim.clearance<3.2 else WHITE)
			for i in 36:
				var h := 24 if i%5==0 else 13
				draw_rect(Rect2(26+i*18,208-h,9,h),TEAL if i*0.1<absf(sim.vertical) else LINE)
			label(23,250,"VERTICAL    %+.1f M/S"%sim.vertical,24)
		1:
			label(22,29,"N E R E I D     /     0 4",23,TEAL)
			var status: String = "SURFACE" if depth<0.15 else "SUBMERGED"
			if sim.limited!="": status = sim.limited
			label(476,29,status,23,GOLD)
			for i in range(-6,7):
				var mark := floori(hd/5)*5 + i*5
				var x := 352+(mark-hd)*10
				if x<10 or x>694: continue
				draw_line(Vector2(x,55),Vector2(x,82 if mark%10==0 else 67),DIM,3)
				if mark%10==0: label(x-18,106,"%03d"%posmod(mark,360),20,DIM)
			draw_polygon(PackedVector2Array([Vector2(337,44),Vector2(367,44),Vector2(352,66)]),PackedColorArray([GOLD]))
			label(24,183,"%03d°"%(roundi(hd)%360),73)
			label(344,183,"%04.1f"%absf(speed*1.94384),73)
			label(521,181,"KT",32,TEAL)
			label(24,229,"HEADING",22,DIM)
			label(347,229,"ASTERN" if speed<0 else "AHEAD",22,DIM)
		2:
			label(22,29,"03   /   SURVEY",23,TEAL)
			label(432,29,"MOLOKINI   •   HI",22,DIM)
			var c := Vector2(111,150)
			for r in [37,82]: draw_arc(c,r,0,TAU,64,LINE,3,true)
			draw_line(c+Vector2(0,-88),c+Vector2(0,88),LINE,2)
			draw_line(c+Vector2(-88,0),c+Vector2(88,0),LINE,2)
			draw_circle(c,6,TEAL)
			if sim.active==sim.targets.size():
				label(238,110,"SURVEY LOGGED",36,TEAL)
				label(238,172,"Free exploration",29)
			else:
				var delta: Vector3 = sim.targets[sim.active]-pos
				var bearing := fposmod(rad_to_deg(atan2(delta.x,-delta.z)),360.)
				var dir := Vector2.UP.rotated(deg_to_rad(bearing-hd))
				draw_line(c,c+dir*71,GOLD,4,true)
				draw_circle(c+dir*71,9,GOLD)
				label(237,86,"STATION  %02d  /  %02d"%[sim.active+1,sim.targets.size()],26,DIM)
				label(234,147,"%03d°    %d M"%[roundi(bearing)%360,roundi(delta.length())],50)
				var instruction := "DEPTH   %.1f M"%-sim.targets[sim.active].y
				if delta.length() < sim.SCAN_RADIUS: instruction = "BRAKE  /  SPACE" if sim.progress==0 else "READING   %02d%%"%roundi(sim.progress*100)
				label(239,198,instruction,27,TEAL)
				draw_rect(Rect2(239,215,413*sim.progress,6),TEAL)
