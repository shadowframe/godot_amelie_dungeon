extends SceneTree

var game
func _initialize():
	call_deferred("run")

func travel(direction,frames):
	# The scripted route uses dungeon axes. Project them into screen inputs.
	var world := Vector3(direction.x, 0, direction.y)
	var view: Vector3 = game.cam.global_basis.inverse() * world
	game.stick=Vector2(view.x, -view.y).normalized()
	for i in frames:
		game._physics_process(1.0/60)
	game.stick=Vector2.ZERO

func check(condition,msg):
	if not condition:
		printerr("FAIL ",msg," ",game.hero.position)
		quit(1)
		return false
	print("OK ",msg)
	return true

func run():
	game=load("res://level.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for axis in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2(1,-1).normalized()]:
		var motion: Vector3 = game.screen_movement(axis * 0.6)
		var view: Vector3 = game.cam.global_basis.inverse() * motion
		var projected := Vector2(view.x,-view.y).normalized()
		if not check(projected.is_equal_approx(axis) and is_equal_approx(motion.length(),0.6),"Screen direction " + str(axis)): return
	var button=InputEventJoypadButton.new()
	button.button_index=JOY_BUTTON_A
	button.pressed=true
	game.hud._input(button)
	button.button_index=JOY_BUTTON_START
	game.hud._input(button)
	if not check(game.mode=="bag","Start opens inventory"): return
	game.hud.selected=3
	button.button_index=JOY_BUTTON_A
	game.hud._input(button)
	if not check(game.mode=="pause","Inventory to main menu"): return
	button.button_index=JOY_BUTTON_B
	game.hud._input(button)
	game.hud._input(button)
	game.hud._input(button)
	travel(Vector2.ZERO,18)
	if not check(game.mode=="" and game.hero.get_child(0).position.y>0.8,"B jumps"): return
	travel(Vector2.ZERO,30)
	if not check(game.hero.get_child(0).position.y==0,"Landing"): return
	# Use the first orc as a stationary target for early and late air attacks.
	var target=game.enemies[0]
	var spawn=target.body.position
	game.unlocked=true
	for delay in [3,42]:
		target.body.position=game.hero.position+game.hero.basis.z*(2.25 if game.spear else 1.1)
		target.cool=4.0
		button.button_index=JOY_BUTTON_B
		game.hud._input(button)
		travel(Vector2.ZERO,delay)
		button.button_index=JOY_BUTTON_X
		game.hud._input(button)
		if not check(game.jump_attack,"Air attack on X"): return
		game.hud._input(button)
		travel(Vector2.ZERO,64)
		if not check(target.hp==2 and game.attack_time<=0 and not game.jump_attack,"Single landing hit"): return
		target.hp=4
		game.action("swap")
	game.unlocked=false
	target.body.position=spawn
	target.cool=0.0
	travel(Vector2.UP,125)
	if not check(game.coins==2,"Gamepad start and corridor"): return
	for i in 3:
		game.hud._input(button)
		travel(Vector2.ZERO,23 if i<2 else 36)
	if not check(game.enemies.size()==2,"Sword combo"): return
	travel(Vector2.UP,76)
	travel(Vector2.RIGHT,31)
	if not check(game.unlocked,"Chest"): return
	game.action("swap")
	if not check(game.spear,"Spear"): return
	travel(Vector2.LEFT,31)
	travel(Vector2.UP,79)
	for i in 5:
		travel(Vector2.UP,1)
		game.action("hit")
		travel(Vector2.ZERO,32)
	if not check(game.enemies.is_empty(),"Spear combat"): return
	travel(Vector2.UP,86)
	if not check(game.key,"Key"): return
	game.hearts=3
	game.action("heal")
	if not check(game.hearts==5,"Potion"): return
	travel(Vector2.DOWN,346)
	travel(Vector2.RIGHT,120)
	if not check(game.mode=="won","Gate and stairs"): return
	quit()
