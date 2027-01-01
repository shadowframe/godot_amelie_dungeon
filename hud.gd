extends Control

const GOLD=Color("ffcd74")
const INK=Color("171628f6")
const WHITE=Color("fff3db")
const MINT=Color("93e1cc")
const ICONS=[preload("res://assets/weapon-sword.png"),preload("res://assets/weapon-spear.png")]
var game
var touch=false
var finger=-1
var origin=Vector2.ZERO
var selected=0
var config=ConfigFile.new()

func setup(g):
	game=g
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	config.load("user://settings.cfg")
	touch=config.get_value("input","touch",DisplayServer.is_touchscreen_available())
	menu("start")

func menu(id):
	game.mode=id
	selected=0
	finger=-1
	game.stick=Vector2.ZERO
	for n in game.enemies: n.body.get_meta("anim").active=id==""
	game.hero.get_meta("anim").active=id in ["","lost","start"]
	queue_redraw()

func panel(rect,color=INK,r=12):
	var box=StyleBoxFlat.new()
	box.bg_color=color
	box.set_corner_radius_all(r)
	draw_style_box(box,rect)

func label(s,p,sz=18,c=WHITE):
	var f=ThemeDB.fallback_font
	var w=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	draw_string(f,p+Vector2(-w/2,sz*0.35),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func entries():
	match game.mode:
		"won","lost": return ["Noch einmal"]
		"bag": return ["Weiter","Waffe wechseln","Heiltrank trinken"]
	return ["Spielen" if game.mode=="start" else "Weiter","Touch-Steuerung    "+("AN" if touch else "AUS"),"Steuerung" if game.mode=="start" else "Inventar"]

func item(i):
	return Rect2(size/2+Vector2(-157,4+i*49),Vector2(314,42))

func controls():
	return {"hit":size-Vector2(100,96),"heal":size-Vector2(208,68),"swap":size-Vector2(68,204)}

func _draw():
	if not game: return
	var c=size/2
	if game.mode!="":
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.03,0.02,0.09,0.44))
		panel(Rect2(c-Vector2(262,201),Vector2(524,402)))
		var title={"start":"Amélie","pause":"Pause","bag":"Inventar","won":"Tor durchschritten!","lost":"Gefallen","help":"Steuerung"}[game.mode]
		label(title,c-Vector2(0,149),40,GOLD)
		if game.mode=="bag":
			for i in 2:
				var p=c+Vector2((i*2-1)*121,-77)
				draw_texture_rect(ICONS[i],Rect2(p-Vector2(111,30),Vector2(57,57)),false)
				label(["Schwert","Speer" if game.unlocked else "Gesperrt"][i],p+Vector2(21,-12),18,GOLD if i==int(game.spear) else WHITE)
				label(["1,5 m  ·  1/1/2 LP","2,4 m  ·  2 LP"][i],p+Vector2(21,13),15)
			label(stats()+(" · Schlüssel" if game.key else ""),c-Vector2(0,24),16,MINT)
		elif game.mode=="help":
			var lines=["Laufen     WASD / Pfeile / linker Stick / D-Pad","Angriff     Klick / Leertaste / A","Waffe     Q / X      •      Trank     E / Y","Inventar     I / B      •      Pause     Esc / Start","Touch     Links ziehen, rechts tippen","Dreimal tippen für die Schwertkombo","Enter / A zum Schließen"]
			for i in lines.size(): label(lines[i],c+Vector2(0,-89+37*i),17,MINT if i==6 else WHITE)
			return
		elif game.mode in ["won","lost"]:
			label("%d Münzen   ·   %d:%02d" % [game.coins,int(game.elapsed/60),int(game.elapsed)%60],c-Vector2(0,55),23)
		else:
			label("D A S   V E R S I E G E L T E   T O R",c-Vector2(0,102),16,MINT)
			label("Finde den Schlüssel und erreiche die Treppe.",c-Vector2(0,46),18)
		var options=entries()
		for i in options.size():
			panel(item(i),GOLD if selected==i else Color("34324c"))
			label(options[i],item(i).get_center(),18,INK if selected==i else WHITE)
		label("W / S   Auswahl     ·     Enter / A   bestätigen",c+Vector2(0,174),14,MINT)
		return
	panel(Rect2(18,16,352,56))
	for i in 5:
		var h=Vector2(41+i*25,43)
		var color=Color("ff706e") if i<game.hearts else Color("595570")
		draw_circle(h+Vector2(-4,-3),6,color)
		draw_circle(h+Vector2(4,-3),6,color)
		draw_colored_polygon(PackedVector2Array([h+Vector2(-10,-2),h+Vector2(10,-2),h+Vector2(0,10)]),color)
	label(stats(),Vector2(261,43),14)
	for i in 2:
		var r=Rect2(size.x-198+i*93,16,86,52)
		panel(r)
		label(["Inventar","Menü"][i],r.get_center(),16)
	var msg=game.notice if game.timeout>0 else ("Treppe rechts" if game.opened else ("Zum Tor nach Süden" if game.key else "Schlüssel im Norden"))
	panel(Rect2(c.x-173,size.y-52,346,36))
	label(msg,Vector2(c.x,size.y-34),16,GOLD)
	if touch:
		var p=origin if finger>=0 else Vector2(108,size.y-108)
		draw_circle(p,68,Color("16142b99"))
		draw_circle(p+game.stick*49,28,Color("ffe7b9cc"))
		for id in controls():
			var q=controls()[id]
			draw_circle(q,61 if id=="hit" else 40,Color("241d33db"))
			draw_arc(q,60 if id=="hit" else 39,0,TAU,48,GOLD,2,true)
			if id=="hit": draw_texture_rect(ICONS[int(game.spear)],Rect2(q-Vector2.ONE*48,Vector2.ONE*96),false)
			else: label("Waffe" if id=="swap" else "Trank",q,16)

func stats():
	return "%s · %d Gold · %d %s" % ["Speer" if game.spear else "Schwert",game.coins,game.drinks,"Trank" if game.drinks==1 else "Tränke"]

func choose():
	if game.mode in ["won","lost"]:
		get_tree().reload_current_scene()
	elif game.mode=="help": menu("start")
	elif selected==0: menu("")
	elif game.mode=="bag":
		var id="swap" if selected==1 else "heal"
		menu("")
		game.action(id)
	elif selected==1:
		touch=not touch
		config.set_value("input","touch",touch)
		config.save("user://settings.cfg")
		queue_redraw()
	else: menu("help" if game.mode=="start" else "bag")

func pointer(p,id):
	if game.mode!="":
		if game.mode=="help": choose()
		else:
			for i in entries().size():
				if item(i).has_point(p):
					selected=i
					choose()
		return
	if p.y<80 and p.x>size.x-204:
		menu("pause" if p.x>size.x-108 else "bag")
		return
	if touch:
		for key in controls():
			if p.distance_to(controls()[key]) < (65 if key=="hit" else 45):
				game.action(key)
				return
		if p.x<size.x/2 and finger==-1:
			finger=id
			origin=p
			return
	if id==-2: game.action("hit")

func _input(e):
	if e is InputEventMouseButton or e is InputEventScreenTouch:
		if e.device==-1: return
		if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT: return
		var id=e.index if e is InputEventScreenTouch else -2
		if e.pressed: pointer(e.position,id)
		elif finger==id:
			finger=-1
			game.stick=Vector2.ZERO
		return
	if (e is InputEventScreenDrag and e.index==finger) or (e is InputEventMouseMotion and finger==-2):
		game.stick=((e.position-origin)/49).limit_length()
		return
	var k=0
	if e is InputEventKey and e.pressed and not e.echo: k=e.keycode
	elif e is InputEventJoypadButton and e.pressed:
		k={JOY_BUTTON_A:KEY_SPACE,JOY_BUTTON_B:KEY_I,JOY_BUTTON_X:KEY_Q,JOY_BUTTON_Y:KEY_E,JOY_BUTTON_START:KEY_ESCAPE,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN}.get(e.button_index,0)
	if game.mode!="":
		if k in [KEY_ENTER,KEY_SPACE]: choose()
		elif k in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
			selected=posmod(selected+(1 if k in [KEY_DOWN,KEY_S] else -1),entries().size())
			queue_redraw()
		elif k in [KEY_I,KEY_ESCAPE]:
			if game.mode=="help": menu("start")
			elif game.mode in ["bag","pause"]: menu("")
		return
	match k:
		KEY_ESCAPE: menu("pause")
		KEY_I: menu("bag")
		KEY_SPACE: game.action("hit")
		KEY_Q: game.action("swap")
		KEY_E: game.action("heal")
