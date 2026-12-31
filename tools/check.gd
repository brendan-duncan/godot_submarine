extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.work"))
	call_deferred("run")

func capture(title: String) -> void:
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.save_png("res://.work/"+title+".png")
	print(title," ",Engine.get_frames_per_second()," fps")

func run() -> void:
	var game := preload("res://game/dive.tscn").instantiate()
	root.add_child(game)
	var sim = game.get_child(0)
	sim.hint = 10.
	sim.set_physics_process(false)
	sim.pilot(0.,0.,0.,0.)
	await capture("surface")
	sim.hint = 0.
	await capture("horizon")
	sim.sub.position = Vector3(0,1.1,-340)
	sim.heading = 60.
	sim.pilot(0.,0.,0.,0.)
	await capture("maui")
	sim._reset()
	sim.pilot(0.,0.,0.,0.)
	sim.help = true
	await capture("help")
	sim.help = false
	sim.hint = 0.
	sim.sub.position.y = 0.04
	await capture("cross")
	sim.sub.position.y = -1.45
	await capture("waterline")
	sim.sub.position.y = 1.1
	for i in 310: sim.pilot(1./60.,0.,0.,-1.)
	await capture("deep")
	sim.aim = Vector2(0,0.44)
	sim.camera.rotation.x = 0.44
	sim.set_process(false)
	await capture("up")
	sim.set_process(true)
	sim.aim = Vector2.ZERO
	for i in 3:
		var dest: Vector3 = sim.targets[i]
		var offset: Vector3 = dest-sim.sub.position
		sim.heading = fposmod(rad_to_deg(atan2(offset.x,-offset.z)),360.)
		for j in 4000:
			offset = dest-sim.sub.position
			var range_m := Vector2(offset.x,offset.z).length()
			var drive := clampf((range_m-1.)/12.,0.,1.)
			var lift := clampf((offset.y-sim.vertical*0.4)*0.8,-1.,1.)
			sim.pilot(1./60.,drive,0.,lift)
			if sim.active>i: break
		print("Station ",i+1," distance ",sim.sub.position.distance_to(dest)," scans ",sim.active)
		if sim.active<=i: quit(1); return
		if i==0: await capture("reef")
	for i in 1100: sim.pilot(1./60.,0.,0.,1.)
	print("Resurfaced ",sim.sub.position.y)
	if sim.sub.position.y<0.7: quit(1); return
	await capture("return")
	quit()
