extends SceneTree

func _initialize():
	call_deferred("run")

func fail(message):
	printerr(message)
	quit(1)

func run():
	var levels=load("res://main.tscn").instantiate()
	root.add_child(levels)
	var dungeon=levels.current
	dungeon.coins=4
	dungeon.hud.selected=4
	dungeon.hud.choose()
	await process_frame
	var game=levels.current
	if not game.is_arcade or game.hall.kids.size()!=2:
		return fail("Level switch failed")
	game.set_physics_process(false)
	var hall=game.hall
	# Flood-fill using the same clearance as Amélie, from her spawn point.
	var todo=[Vector2i(0,12)]
	var seen={}
	var accessible={}
	while todo.size():
		var cell=todo.pop_back()
		if seen.has(cell): continue
		seen[cell]=true
		var p=Vector3(cell.x*0.2,0,cell.y*0.2)
		var ok=true
		for x in [-0.27,0.27]:
			for z in [-0.27,0.27]:
				if not hall.walkable(p+Vector3(x,0,z)): ok=false
		if not ok: continue
		game.hero.position=p
		hall.tick(game,0)
		if hall.active>=0: accessible[hall.active]=p
		for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			todo.append(cell+dir)
	for i in hall.stations.size():
		if not accessible.has(i): return fail("Blocked station "+hall.stations[i].title+str(i))
		game.hero.position=accessible[i]
		hall.tick(game,0)
		game.action("hit")
		hall.tick(game,0.45)
		game.action("hit")
		game.action("hit")
		if hall.tickets!=i+1: return fail("Ticket count incorrect")
	game.hud.menu("pause")
	game.hud.selected=4
	game.hud.choose()
	await process_frame
	if levels.current!=dungeon or dungeon.coins!=4: return fail("Dungeon progress lost")
	print("OK arcade, NPCs, ",hall.tickets," reachable stations and return")
	quit()
