extends Node3D

signal switch_level
var is_arcade := false
var hall
var tiles := {}
var hero: Node3D
var cam := Camera3D.new()
const CAMERA_OFFSET := Vector3(3.6, 11.6, 10.0)
var camera_anchor := Vector3.ZERO
var camera_lead := Vector3.ZERO
var hud
var gate
var chest
const ORC_SWING_TIME := 1.14
var enemies := []
var drops := []
var hearts := 5
var coins := 0
var drinks := 0
var unlocked := false
var spear := false
var key := false
var opened := false
var elapsed := 0.0
var immunity := 0.0
var attack_time := 0.0
var duration := 0.0
var combo := 0
var grace := 0.0
var queued := false
var struck := []
var notice := ""
var timeout := 0.0
var mode := "start"
var stick := Vector2.ZERO
const JUMP_DURATION := 0.72
var air_time := 0.0
var jump_attack := false
var impact_time := 0.0
var sword_cut
var attack_pose
var trail
var blade
var shaft

func model(id, pos, factor=1.0, parent=self):
	var pack="characters/" if id in ["character-female-b","weapon-sword","weapon-spear"] else "dungeon/"
	var n = load("res://assets/"+pack+id+".glb").instantiate()
	parent.add_child(n)
	n.position = pos
	n.scale = Vector3.ONE * factor
	return n

func room(x1,x2,z1,z2):
	for x in range(x1,x2+1):
		for z in range(z1,z2+1):
			tiles[Vector3i(x,0,z)] = true

var hit_material := StandardMaterial3D.new()

func update_resolution():
	# Render at native resolution. Extra edge sampling benefits smaller displays.
	var viewport := get_viewport()
	viewport.scaling_3d_scale = 1.0
	var pixels := viewport.get_texture().get_size()
	viewport.msaa_3d = Viewport.MSAA_4X if pixels.x * pixels.y <= 1100000 else Viewport.MSAA_DISABLED

func batch_tiles(groups: Dictionary, id: String, p: Vector3i, height := 1.0):
	# Room-sized batches keep distant geometry eligible for frustum culling.
	var group := Vector2i(floori((p.z+5)/10.0), int(p.x>4))
	if not groups.has(id): groups[id]={}
	if not groups[id].has(group): groups[id][group]=[]
	groups[id][group].append(Transform3D(Basis.from_scale(Vector3(1,height,1)),Vector3(p)))

func draw_tiles(groups: Dictionary):
	for id in groups:
		var source = load("res://assets/dungeon/"+id+".glb").instantiate()
		var mesh_node: MeshInstance3D = source.get_child(0)
		for transforms in groups[id].values():
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = mesh_node.mesh
			batch.instance_count = transforms.size()
			for i in transforms.size():
				batch.set_instance_transform(i, transforms[i] * mesh_node.transform)
			var instance := MultiMeshInstance3D.new()
			instance.multimesh = batch
			if id != "wall":
				instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(instance)
		source.free()

func _ready():
	hit_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	get_viewport().size_changed.connect(update_resolution)
	update_resolution()
	if is_arcade:
		hall=preload("res://arcade.gd").new()
		add_child(hall)
		hall.build()
		hero=actor("character-female-b",Vector3(0,0,2.4))
		hero.rotation.y=PI
	else:
		build_dungeon()
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-55,-35,0)
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=22.0
	sun.light_energy=0.54
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d4d8ff")
	env.ambient_light_energy=0.32
	if is_arcade:
		sun.light_energy=0.28
		env.ambient_light_color=Color("dfd6ff")
		env.ambient_light_energy=0.40
	cam.environment=env
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	cam.fov=39.0 if is_arcade else 36.0
	cam.far=32.0
	camera_anchor=hero.position
	cam.position=camera_anchor+CAMERA_OFFSET
	cam.look_at(camera_anchor)
	hud=preload("res://hud.gd").new()
	add_child(hud)
	hud.setup(self)
	if not is_arcade and DisplayServer.get_name() != "headless":
		warm_combat_effects()

func build_dungeon():
	sword_cut=preload("res://sword_swing.gd").new()
	attack_pose=preload("res://attack_pose.gd").new()
	var groups := {}
	room(-4,4,-3,3)
	room(5,8,-1,1)
	room(-1,1,-6,-4)
	room(-4,4,-13,-7)
	room(-1,1,-16,-14)
	room(-4,4,-23,-17)
	var walls = {}
	for p in tiles:
		batch_tiles(groups,"floor-detail" if abs(p.x*7+p.z*11)%13==1 else "floor",p)
		for x in range(-1,2):
			for z in range(-1,2):
				var at = p+Vector3i(x,0,z)
				if not tiles.has(at): walls[at]=true
	for p in walls:
		batch_tiles(groups,"wall",p,0.38 if tiles.has(p+Vector3i.FORWARD) else 1.45)
		if tiles.has(p+Vector3i.BACK) and abs(p.x)==3:
			model("banner",Vector3(p)+Vector3.UP*0.32).rotation.y=PI
	draw_tiles(groups)
	for z in [0,-10,-20]:
		for side in [-1,1]:
			model("column",Vector3(side*4,0,z-3),1.45)
			model("barrel",Vector3(side*4,0,z+2),1.4)
			model("pot",Vector3(side*3.35,0,z+2.25),1.2)
			var lamp = OmniLight3D.new()
			add_child(lamp)
			lamp.position=Vector3(side*3,1.4,z-2)
			lamp.light_color=Color("ffad54")
			lamp.omni_range=4
			lamp.light_energy=1.3
	gate=model("gate",Vector3(5,0,0),3.7)
	gate.rotation.y=PI/2
	model("stairs",Vector3(7.7,0,0),2).rotation.y=PI/2
	chest=model("chest",Vector3(2,0,-12),2)
	for p in [Vector3(2,0,0),Vector3(3,0,0),Vector3(0,0,-3),Vector3(0,0,-5),Vector3(0,0,-14),Vector3(0,0,-16),Vector3(-3,0,-21)]:
		drop("coin",p)
	drop("potion",Vector3(-3,0,-11))
	drop("key",Vector3(0,0,-22))
	hero=actor("character-female-b",Vector3(0,0,1))
	hero.rotation.y=PI
	blade=weapon(hero,"weapon-sword")
	sword_cut.setup(hero)
	shaft=weapon(hero,"weapon-spear")
	shaft.visible=false
	attack_pose.resting_spear=shaft
	shaft.get_parent().get_parent().add_child(attack_pose)
	trail=sector(hero,1.5,55,Color(1,0.86,0.37,0.5))
	for p in [Vector3(0,0,-9),Vector3(-1,0,-19),Vector3(1,0,-21)]:
		var n=actor("character-orc",p)
		var pose=preload("res://attack_pose.gd").new()
		pose.weapon=weapon(n,"weapon-sword")
		pose.weapon.get_parent().get_parent().add_child(pose)
		var cut=preload("res://sword_swing.gd").new()
		cut.setup(n,true)
		enemies.append({body=n,hp=4,elapsed=0.0,cool=0.0,flash=0.0,pose=pose,cut=cut,
			hit=false,zone=sector(n,1.55,55,Color(1,0.08,0.03,0.65))})

func warm_combat_effects():
	# Submit combat materials behind the floor during the title screen.
	sword_cut.begin(1)
	sword_cut.ribbon.position.y=-2.0
	sword_cut.draw_ribbon(0.20)
	RenderingServer.frame_post_draw.connect(func():
		sword_cut.mesh.clear_surfaces()
		sword_cut.ribbon.position.y=0.0
	, CONNECT_ONE_SHOT)
	var sample := MeshInstance3D.new()
	sample.mesh = trail.mesh
	sample.material_override = trail.material_override
	# The skinned overlay needs a different shader variant from the ground arc.
	var skin = model("character-female-b", Vector3.DOWN * 0.5, 0.2)
	for m in skin.find_children("*","MeshInstance3D",true,false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_overlay = hit_material
	RenderingServer.frame_post_draw.connect(skin.queue_free, CONNECT_ONE_SHOT)
	sample.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sample.position = Vector3.DOWN * 0.3
	add_child(sample)
	RenderingServer.frame_post_draw.connect(sample.queue_free, CONNECT_ONE_SHOT)

func actor(id,pos):
	var n=Node3D.new()
	add_child(n)
	n.position=pos
	var skin=model(id,Vector3.ZERO,2.25,n)
	var player=skin.get_node("AnimationPlayer")
	n.set_meta("anim",player)
	n.set_meta("surfaces",skin.find_children("*","MeshInstance3D",true,false))
	for clip in ["idle","walk","sprint"]:
		player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	player.play("idle")
	return n

func weapon(n,id):
	var bone=BoneAttachment3D.new()
	n.find_children("*","Skeleton3D",true,false)[0].add_child(bone)
	bone.bone_name="arm-right"
	var w=model(id,Vector3(-0.2,0,0),1.45,bone)
	w.rotation.x=1.1
	return w

func sector(parent,r,a,color):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-a,a,5):
		st.add_vertex(Vector3.ZERO)
		for j in [i,i+5]:
			st.add_vertex(Vector3.BACK.rotated(Vector3.UP,deg_to_rad(j))*r)
	var m=MeshInstance3D.new()
	m.mesh=st.commit()
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=color
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override=mat
	parent.add_child(m)
	m.position.y=0.07
	m.hide()
	return m

func drop(id,pos):
	drops.append(model(id,pos,1.35 if id=="key" else 0.85))
	drops.back().set_meta("item",id)

func tell(msg):
	if notice!=msg or timeout<=0: hud.queue_redraw()
	notice=msg
	timeout=2.2

func free_at(p):
	if is_arcade: return hall.walkable(p)
	return tiles.has(Vector3i(p.round())) and (opened or p.x<4.8 or absf(p.z)>1.5)

func move(n,v):
	for step in [v*Vector3.RIGHT,v*Vector3.BACK]:
		var p=n.position+step
		var ok=true
		for x in [-0.27,0.27]:
			for z in [-0.27,0.27]:
				if not free_at(p+Vector3(x,0,z)): ok=false
		if n==hero:
			for e in enemies:
				var pos: Vector3=e.body.position
				if p.distance_to(pos)<0.80 and p.distance_to(pos)<n.position.distance_to(pos):
					ok=false
		if ok: n.position=p

func clear_path(a,b):
	for i in range(1,9):
		if not free_at(a.lerp(b,i/9.0)): return false
	return true

func face(n,v):
	n.rotation.y=atan2(v.x,v.z)

func action(id):
	if mode!="": return
	if is_arcade and id!="jump":
		if id=="hit" and air_time<=0: hall.play_station(self)
		return
	match id:
		"jump":
			if air_time>0 or attack_time>0: return
			air_time=JUMP_DURATION
			hero.get_meta("anim").play("jump",0.06)
		"swap":
			if not unlocked: tell("Finde die Truhe in der Waffenkammer")
			elif attack_time<=0:
				spear=not spear
				hud.queue_redraw()
				shaft.visible=spear
				blade.visible=not spear
				combo=0
		"heal":
			if drinks>0 and hearts<5:
				hearts=mini(5,hearts+2)
				drinks-=1
				hud.queue_redraw()
			else: tell("Keine Tränke" if drinks==0 else "Herzen voll")
		"hit":
			if attack_time>0:
				if jump_attack: return
				if attack_time<=0.15: queued=true
				return
			jump_attack=air_time>0
			combo=1 if jump_attack or spear or grace<=0 else combo%3+1
			duration=0.5 if spear else (0.55 if combo==3 else 0.36)
			impact_time=0.22 if spear else 0.12
			if jump_attack:
				impact_time=maxf(0.12,air_time-0.04)
				duration=impact_time+0.24
			attack_time=duration
			struck.clear()
			var nearest=2.41 if spear else 1.51
			var aim=hero.basis.z
			for e in enemies:
				var v=e.body.position-hero.position
				if v.length()<nearest and hero.basis.z.dot(v.normalized())>=0.707 and clear_path(hero.position,e.body.position):
					nearest=v.length()
					aim=v
			face(hero,aim)
			if not jump_attack:
				if spear: hero.get_meta("anim").play("holding-right",0.08)
				else:
					sword_cut.begin(combo)
					attack_pose.weapon=blade
					attack_pose.swing=sword_cut
					hero.get_meta("anim").play("holding-right",0.07)

func combat(dt):
	var t=duration-attack_time
	var cutting=not jump_attack and not spear
	var live=t>=impact_time and t<=impact_time+0.09
	if cutting:
		live=t>=sword_cut.start and t-dt<=sword_cut.finish
	var height: float=hero.get_child(0).position.y
	trail.visible=live and not cutting
	trail.position.y=0.45+height
	trail.scale.x=0.09 if spear else 1.0
	trail.scale.z=1.6 if spear else 1.0
	var w=shaft if spear else blade
	if spear or jump_attack:
		attack_pose.pose(w,spear,jump_attack,t,impact_time,duration,height)
	else:
		sword_cut.update(t,duration)
	if live:
		if combo==3:
			var step = minf(t,sword_cut.finish)-maxf(t-dt,sword_cut.start)
			move(hero,hero.basis.z*step*0.27/(sword_cut.finish-sword_cut.start))
		for e in enemies.duplicate():
			var v=e.body.position-hero.position
			var local=hero.basis.inverse()*v
			var hit: bool
			if cutting:
				hit=sword_cut.connects(local,t,dt)
			elif spear:
				hit=local.z>=0 and local.z<=2.4 and absf(local.x)<0.31
			else:
				hit=v.length()<=1.5 and local.z>=v.length()*cos(deg_to_rad(55))
			if hit and not struck.has(e.body) and clear_path(hero.position,e.body.position):
				struck.append(e.body)
				e.hp-=2 if jump_attack or spear or combo==3 else 1
				move(e.body,v.normalized()*0.10)
				flash(e.body,true)
				e.flash=0.12
				if e.hp<=0:
					enemies.erase(e)
					e.body.queue_free()
	attack_time-=dt
	if attack_time<=0:
		attack_pose.weight=0.0
		attack_pose.swing=null
		sword_cut.mesh.clear_surfaces()
		w.transform=Transform3D(Basis(Vector3.RIGHT,1.1).scaled(Vector3.ONE*1.45),Vector3(-0.2,0,0))
		trail.hide()
		grace=0.0 if jump_attack else 0.6
		jump_attack=false
		if queued:
			queued=false
			action("hit")

func flash(n,on):
	for m in n.get_meta("surfaces"):
		m.material_overlay=hit_material if on else null

func enemy_tick(e,dt):
	var n=e.body
	var v=hero.position-n.position
	var dist=v.length()
	var anim=n.get_meta("anim")
	e.cool-=dt
	if e.flash>0:
		e.flash-=dt
		if e.flash<=0: flash(n,false)
	if e.pose.swing != null:
		e.elapsed+=dt
		e.cut.update(e.elapsed,ORC_SWING_TIME)
		e.zone.visible=e.elapsed<e.cut.start
		if not e.hit and immunity<=0 and hero.get_child(0).position.y<0.45:
			var local=n.basis.inverse()*v
			if dist<=1.55 and local.z>=dist*cos(deg_to_rad(55)) and e.cut.connects(local,e.elapsed,dt) and clear_path(n.position,hero.position):
				e.hit=true
				hearts-=1
				hud.queue_redraw()
				immunity=0.8
				flash(hero,true)
				if hearts==0:
					hero.get_meta("anim").play("die")
					hud.menu("lost")
		if e.elapsed>=ORC_SWING_TIME:
			e.pose.swing=null
			e.pose.weapon.rotation=Vector3(1.1,0,0)
			e.cool=0.66
		return
	if dist<5.4 and clear_path(n.position,hero.position):
		face(n,v)
		if dist>1.02:
			move(n,v.normalized()*dt*1.38)
			if anim.current_animation!="walk": anim.play("walk",0.1)
			return
		elif e.cool<=0:
			e.zone.show()
			e.elapsed=0.0
			e.hit=false
			e.cut.begin(1)
			e.pose.swing=e.cut
			anim.play("holding-right",0.08)
			return
	if anim.current_animation!="idle": anim.play("idle",0.1)

func collect(dt):
	var p=hero.position
	for i in range(drops.size()-1,-1,-1):
		var n=drops[i]
		if absf(n.position.z-p.z)>14: continue
		n.rotation.y+=dt*2.1
		n.position.y=0.18+0.07*sin(elapsed*3+n.position.z)
		if p.distance_to(n.position)>0.88: continue
		match n.get_meta("item"):
			"coin": coins+=1
			"potion":
				if drinks>=3: continue
				drinks+=1
			"key":
				key=true
				tell("Schlüssel gefunden · Zurück zum Tor!")
		drops.remove_at(i)
		hud.queue_redraw()
		n.queue_free()
	if not unlocked and p.distance_to(chest.position)<1.17:
		unlocked=true
		drinks=mini(3,drinks+1)
		chest.get_node("AnimationPlayer").play("open")
		tell("Speer und Heiltrank gefunden!")
	if not opened and p.distance_to(gate.position)<1.65:
		if key:
			key=false
			opened=true
			gate.get_node("AnimationPlayer").play("open")
			tell("Tor geöffnet!")
		else: tell("Finde den goldenen Schlüssel")
	if opened and p.x>6.85: hud.menu("won")

func _physics_process(dt):
	if mode!="": return
	elapsed+=dt
	if timeout>0:
		timeout-=dt
		if timeout<=0: hud.queue_redraw()
	grace-=dt
	if immunity>0:
		immunity-=dt
		if immunity<0.66 and immunity+dt>=0.66: flash(hero,false)
	var input=stick
	var running=Input.is_key_pressed(KEY_SHIFT) or (hud.finger!=-1 and stick.length()>0.95)
	if air_time>0:
		air_time=maxf(0.0,air_time-dt)
		var phase=1.0-air_time/JUMP_DURATION
		# Keep the collision footprint and camera grounded throughout the jump.
		hero.get_child(0).position.y=4.0*phase*(1.0-phase)
		if phase>=0.5 and hero.get_meta("anim").current_animation=="jump":
			hero.get_meta("anim").play("fall",0.08)
	for pad in Input.get_connected_joypads():
		running=running or Input.is_joy_button_pressed(pad,JOY_BUTTON_A)
		var axis=Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y))
		if axis.length()>0.2: input+=axis.normalized()*(axis.length()-0.2)/0.8
		input+=Vector2(int(Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_RIGHT))-int(Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_LEFT)),int(Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_DOWN))-int(Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_UP)))
	input+=Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	var v=screen_movement(input)
	var previous_position=hero.position
	move(hero,v*dt*(1.55 if attack_time>0 and air_time<=0 else (5.7 if running else 3.8)))
	if attack_time>0: combat(dt)
	else:
		if v.length()>0.01: face(hero,v)
		var clip=("sprint" if running else "walk") if v.length()>0.01 else "idle"
		var anim=hero.get_meta("anim")
		if air_time<=0 and anim.current_animation!=clip: anim.play(clip,0.1)
	for e in enemies: enemy_tick(e,dt)
	if is_arcade: hall.tick(self,dt)
	elif mode=="": collect(dt)
	follow_camera(dt, (hero.position-previous_position)/dt)

func follow_camera(dt: float, velocity: Vector3):
	# Follow actual displacement so walls and changes of facing do not pull the view.
	var target_lead := velocity.limit_length(3.8) * 0.39
	var response := 3.2 if target_lead.is_zero_approx() else 4.8
	camera_lead = camera_lead.lerp(target_lead, 1.0-exp(-response*dt))
	camera_anchor = camera_anchor.lerp(hero.position, 1.0-exp(-10.0*dt))
	cam.position = camera_anchor + camera_lead + CAMERA_OFFSET
	if is_arcade:
		cam.position.x=CAMERA_OFFSET.x+clampf(cam.position.x-CAMERA_OFFSET.x,-5.7,5.7)
		cam.position.z=CAMERA_OFFSET.z+clampf(cam.position.z-CAMERA_OFFSET.z,-4.2,3.8)

func screen_movement(input: Vector2) -> Vector3:
	# Undo perspective foreshortening at the camera target, preserving stick strength.
	var right := cam.global_basis.x
	var down := right.cross(Vector3.UP)
	var direction := right * input.x + down * (input.y / cam.global_basis.z.y)
	return direction.normalized() * minf(input.length(), 1.0)
