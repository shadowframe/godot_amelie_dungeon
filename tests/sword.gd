extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var game=load("res://level.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.hud.menu("")
	var cut=game.sword_cut
	var blade=game.blade
	for step in range(1,4):
		game.action("hit")
		var frames=0
		while game.attack_time>0:
			game._physics_process(1.0/60)
			await process_frame
			if not blade.position.is_equal_approx(Vector3(-0.2,0,0)):
				printerr("Sword left the grip on strike ",step)
				quit(1)
				return
			if cut.weight<0.99999 or game.attack_time<=0: continue
			frames+=1
			var tip=game.hero.to_local(blade.to_global(Vector3.UP*0.35))
			var grip=game.hero.to_local(blade.global_position)
			if tip.distance_to(cut.tip)>0.005 or grip.distance_to(cut.grip)>0.005:
				printerr("Sword pose diverged on strike ",step)
				quit(1)
				return
		var front=Vector3.BACK*1.1
		if game.combo!=step or frames<6 or cut.connects(front,cut.start,0.016) or not cut.connects(front,(cut.start+cut.finish)/2+0.016,0.016):
			printerr("Unexpected contact timing on strike ",step)
			quit(1)
			return
		print("OK sword strike ",step," / ",frames," contact frames")
	# Stand in front of one orc, then step behind it during the next windup.
	var orc=game.enemies[0]
	var sword=orc.pose.weapon
	orc.body.position=game.hero.position+Vector3.FORWARD
	for dodge in [false,true]:
		game.immunity=0.0
		orc.cool=0.0
		game.enemy_tick(orc,1.0/60)
		var hp=game.hearts
		var samples=0
		for i in 70:
			if dodge and i==25:
				game.hero.position=orc.body.position+Vector3.FORWARD
			game._physics_process(1.0/60)
			await process_frame
			if not sword.position.is_equal_approx(Vector3(-0.2,0,0)):
				printerr("Orc grip moved")
				quit(1)
				return
			if orc.cut.weight>0.99999:
				samples+=1
				var tip=orc.body.to_local(sword.to_global(Vector3.UP*0.35))
				var grip=orc.body.to_local(sword.global_position)
				if tip.distance_to(orc.cut.tip)>0.005 or grip.distance_to(orc.cut.grip)>0.005:
					printerr("Orc sword pose mismatch ",tip," vs ",orc.cut.tip)
					quit(1)
					return
			if orc.elapsed<0.76 and game.hearts!=hp:
				printerr("Damage before orc blade reached player")
				quit(1)
				return
		if samples<10 or game.hearts!=hp-int(not dodge) or orc.zone.visible:
			printerr("Unexpected orc hit or recovery ",samples," ",game.hearts)
			quit(1)
			return
		print("OK orc dodge=",dodge," / ",samples," contact frames")
	quit()
