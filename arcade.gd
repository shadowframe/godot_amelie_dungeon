extends Node3D

const PINK = Color("ff569e")
const BLUE = Color("51eaff")
const GOLD = Color("ffcf55")
const INK = Color("211938")
var obstacles: Array[Rect2] = []
var stations := []
var kids := []
var active := -1
var tickets := 0
var timing := false
var clock := 0.0
var materials := {}
var pads := []
var pinball: MeshInstance3D

func prop(id, x, z, scale_factor=2.5, yaw=0.0, pack="arcade"):
	var n=load("res://assets/"+pack+"/"+id+".glb").instantiate()
	add_child(n)
	n.position=Vector3(x,0,z)
	n.rotation.y=yaw
	n.scale=Vector3.ONE*scale_factor
	return n

func trim(point: Vector3, dimensions: Vector3, color: Color):
	if not materials.has(color):
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=color
		materials[color]=mat
	var m=MeshInstance3D.new()
	var box=BoxMesh.new()
	box.size=dimensions
	m.mesh=box
	m.position=point
	m.material_override=materials[color]
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func signboard(text, x, y, z, color, width):
	trim(Vector3(x,y,z),Vector3(width,0.78,0.12),INK)
	for side in [-1,1]:
		trim(Vector3(x,y+side*0.36,z+0.07),Vector3(width,0.036,0.025),color)
	var label=Label3D.new()
	label.text=text
	label.font_size=90
	label.pixel_size=0.006
	label.outline_size=0
	label.modulate=color
	label.position=Vector3(x,y,z+0.08)
	add_child(label)

func block(x,z,w,d):
	obstacles.append(Rect2(x-w/2,z-d/2,w,d))

func light(x,z,color):
	var lamp=OmniLight3D.new()
	lamp.light_color=color
	lamp.light_energy=1.7
	lamp.omni_range=4.2
	lamp.position=Vector3(x,1.8,z)
	add_child(lamp)

func machine(id,x,z,w,d,title="",yaw=0.0,factor=2.5):
	var n=prop(id,x,z,factor,yaw)
	block(x,z,w,d)
	if id=="prize-wheel":
		# The supplied track expects this parent name.
		n.get_node("prize").name="prize-wheel"
	if id=="arcade-machine":
		var screen=MeshInstance3D.new()
		screen.mesh=QuadMesh.new()
		screen.mesh.size=Vector2(0.296,0.185)
		var crt=ShaderMaterial.new()
		crt.shader=preload("res://cabinet.gdshader")
		crt.set_shader_parameter("offset",x+5)
		crt.set_shader_parameter("accent",BLUE if x>0 else GOLD)
		screen.material_override=crt
		screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(screen)
		screen.position=Vector3(0,0.421,0.094)
		screen.rotation.x=-0.322
	var anim=n.get_node_or_null("AnimationPlayer")
	if anim and anim.has_animation("animation"):
		anim.get_animation("animation").loop_mode=Animation.LOOP_LINEAR
		anim.play("animation")
	if title!="":
		var front=Vector3(x,0,z)+n.basis.z.normalized()*(maxf(w,d)*0.5+0.48)
		var marker=trim(front+Vector3.UP*0.022,Vector3(0.52,0.025,0.12),GOLD)
		marker.rotation.y=yaw
		stations.append({pos=front,title=title,marker=marker,won=false,node=n})
	return n

func child(id,x,z,pack,yaw):
	var kid=prop(id,x,z,1.78,yaw,pack)
	block(x,z,0.54,0.52)
	var player=kid.get_node("AnimationPlayer")
	player.play("holding-both")
	kids.append({node=kid,player=player,wait=0.3+kids.size()*0.6,count=0})

func build():
	# A checkerboard hall with a central aisle and a low cutaway entrance.
	for x in range(-4,4):
		for z in range(-3,3):
			prop("floor",2*x+1,2*z+1,2.0).position.y=-0.06
		prop("wall-window" if x in [-3,2] else "wall",2*x+1,-6.6,2.0).scale.y=3.25
		if x not in [-1,0]:
			prop("wall",2*x+1,6.48,2.0,PI).scale.y=0.48
	for side in [-1,1]:
		for z in range(-3,3):
			var wall=prop("wall-window" if z in [-2,1] else "wall",side*8.6,2*z+1,2.0,-side*PI/2)
			wall.scale.y=2.5 if side<0 else 0.72
		for z in [-5.65,0,5.65]:
			prop("column",side*7.75,z,1.42).scale.y=2.75
			block(side*7.75,z,0.72,0.72)
		var color=PINK if side<0 else BLUE
		trim(Vector3(side*4,2.99,-5.95),Vector3(7.98,0.08,0.06),color)
		trim(Vector3(side*7.93,0.56,0),Vector3(0.06,0.07,12),color)
		trim(Vector3(side*1.52,0.009,2.15),Vector3(0.055,0.015,7.65),color)
		trim(Vector3(side*4.68,0.01,-1.67),Vector3(6.38,0.015,0.055),color)
		light(side*4,-3.6,color)
		light(side*4,3.8,BLUE if side<0 else PINK)
	for i in 3:
		for side in [-1,1]:
			trim(Vector3(side*0.18,0.013,4.0+i*0.42),Vector3(0.45,0.02,0.09),GOLD).rotation.y=-side*0.55
	signboard("P L A Y",0,2.53,-5.86,GOLD,4.0)
	signboard("BEAT",-5,2.63,-5.86,PINK,3.0)
	signboard("BONUS",5,2.58,-5.86,BLUE,3.2)
	# Rhythm and high score wall. The two occupied devices stay reserved.
	machine("dance-machine",-5.7,-4.58,1.85,2.5,"Tanzduell")
	machine("pinball",-3.63,-4.73,1.2,1.86,"Flipper")
	for x in [-1.65,-0.36,0.93]:
		machine("arcade-machine",x,-5.16,1.05,1.2,"" if x==-0.36 else "Highscore")
	child("character-gamer",-0.36,-4.29,"arcade",PI)
	machine("claw-machine",3.1,-4.94,1.64,1.66,"Greifautomat")
	machine("prizes",5.86,-5.4,2.06,0.95)
	machine("prize-wheel",6.64,-3.9,0.86,0.8,"Glücksrad")
	machine("cash-register",4.92,-3.7,2.15,1.12)
	# Sports corner and two islands leave a loop around the central carpet.
	for z in [-0.06,1.94]:
		machine("basketball-game",-6.54,z,2.46,1.62,"Basketball",PI/2)
	machine("air-hockey",-3.42,0.48,2.35,1.65,"Airhockey",0.0,2.3)
	machine("pinball",3.02,0.12,1.2,1.8)
	child("character-female-d",3.02,1.36,"characters",PI)
	pinball=MeshInstance3D.new()
	pinball.mesh=SphereMesh.new()
	pinball.scale=Vector3.ONE*0.115
	pinball.material_override=materials[GOLD]
	add_child(pinball)
	machine("pinball",4.43,0.12,1.2,1.8,"Flipper")
	machine("ticket-machine",7.13,-1.38,1.0,1.0,"Tickets",-PI/2)
	machine("vending-machine",7.17,1.56,1.22,1.28,"",-PI/2)
	for side in [-1,1]:
		machine("claw-machine",side*5.7,4.6,1.6,1.6,"Greifautomat",-side*PI/2)
		machine("arcade-machine",side*2.88,4.75,1.25,1.03,"Highscore",-side*PI/2)
	for i in 4:
		pads.append(trim(Vector3(-6.34+i*0.43,0.16,-3.7),Vector3(0.27,0.02,0.24),PINK))

func walkable(p: Vector3) -> bool:
	if absf(p.x)>7.92 or absf(p.z)>5.92: return false
	for rect in obstacles:
		if rect.has_point(Vector2(p.x,p.z)): return false
	return true

func cursor() -> float:
	return pingpong(clock*1.12,1.0)

func hint():
	if timing: return "Im grünen Feld drücken!"
	if active<0: return "Gehe zu einer goldenen Markierung"
	return stations[active].title+"  ·  "+("Gespielt" if stations[active].won else "Spielen")

func play_station(game):
	if active<0:
		game.tell("Gehe näher an ein Gerät")
		return
	var s=stations[active]
	if s.won:
		game.tell("Ticket schon gewonnen")
		return
	game.face(game.hero,s.node.position-game.hero.position)
	if not timing:
		clock=0.0
		timing=true
		game.timeout=0
	else:
		timing=false
		if absf(cursor()-0.5)<=0.15:
			s.won=true
			s.marker.material_override=materials[BLUE]
			tickets+=1
			game.tell("Alle Tickets gesammelt!" if tickets==stations.size() else "Treffer!  +1 Ticket")
		else: game.tell("Knapp daneben! Nochmal?")
	game.hud.queue_redraw()

func tick(game,dt):
	var bounce=pingpong(game.elapsed*1.55,1.0)
	pinball.position=Vector3(3.02+0.29*sin(game.elapsed*8),1.04-0.12*bounce,-0.23+1.12*bounce)
	for kid in kids:
		kid.wait-=dt
		if kid.wait<=0:
			kid.count+=1
			var clip=["holding-both","interact-left","holding-both","interact-right","holding-both","emote-yes"][kid.count%6]
			kid.player.play(clip,0.13)
			kid.wait=0.56+0.12*(kid.count%3)
	for i in pads.size():
		pads[i].material_override=materials[BLUE if int(game.elapsed*3)%4==i else PINK]
	var nearest=-1
	var distance=1.07
	for i in stations.size():
		var d=game.hero.position.distance_to(stations[i].pos)
		if d<distance:
			distance=d
			nearest=i
	if nearest!=active:
		if active>=0: stations[active].marker.scale=Vector3.ONE
		active=nearest
		if active>=0: stations[active].marker.scale=Vector3(1.6,1,1.7)
		timing=false
		game.hud.queue_redraw()
	if timing:
		clock+=dt
		game.hud.queue_redraw()
