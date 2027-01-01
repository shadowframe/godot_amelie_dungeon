extends SceneTree

var game
func _initialize():
	call_deferred("run")

func travel(direction,frames):
	game.stick=direction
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
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var button=InputEventJoypadButton.new()
	button.button_index=JOY_BUTTON_A
	button.pressed=true
	game.hud._input(button)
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
