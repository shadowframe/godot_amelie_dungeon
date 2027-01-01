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
var show_fps := false
var fps_label := Label.new()
var fps_timer := Timer.new()

func setup(g):
	game=g
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	config.load("user://settings.cfg")
	touch=config.get_value("input","touch",DisplayServer.is_touchscreen_available())
	show_fps=config.get_value("display","fps",false)
	fps_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	fps_label.size=Vector2(124,48)
	fps_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	fps_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	fps_label.add_theme_font_size_override("font_size",23)
	fps_label.add_theme_color_override("font_color",MINT)
	var bg=StyleBoxFlat.new()
	bg.bg_color=INK
	bg.set_corner_radius_all(12)
	fps_label.add_theme_stylebox_override("normal",bg)
	add_child(fps_label)
	resized.connect(position_fps)
	position_fps()
	add_child(fps_timer)
	fps_timer.timeout.connect(update_fps)
	menu("start")

func position_fps():
	fps_label.position=Vector2(edge(),102)

func update_fps():
	fps_label.text="%d FPS" % roundi(Engine.get_frames_per_second())

func menu(id):
	if game.is_arcade and id=="bag": id="pause"
	if game.is_arcade:
		for player in game.hall.find_children("*","AnimationPlayer",true,false):
			player.active=id==""
	game.mode=id
	fps_label.visible=show_fps and id==""
	if fps_label.visible:
		update_fps()
		fps_timer.start(1.0)
	else:
		fps_timer.stop()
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
		"bag": return ["Weiter","Waffe wechseln","Heiltrank trinken","Hauptmenü","Spielhalle"]
	return ["Dungeon" if game.mode=="start" else "Weiter","Touch-Steuerung    "+("AN" if touch else "AUS"),"FPS-Anzeige    "+("AN" if show_fps else "AUS"),"Steuerung" if game.mode=="start" or game.is_arcade else "Inventar","Dungeon" if game.is_arcade else "Spielhalle"]

const STICK_TRAVEL = 65.0

func edge() -> float:
	# Leave room for the display cutout on wide phones in either orientation.
	return clampf(24.0 + (size.x - 960.0) * 0.26, 24.0, 98.0)

func item(i):
	if game.mode=="bag":
		if i>0:
			return Rect2(size/2+Vector2(-304 if i%2 else 6,54 if i<=2 else 128),Vector2(298,66))
		return Rect2(size/2+Vector2(-216,-20 if i==0 else 128),Vector2(432,66))
	if game.mode in ["start","pause"]:
		if i in [0,4]:
			return Rect2(size/2+Vector2(-279 if i==0 else 6,-94),Vector2(273,66))
		return Rect2(size/2+Vector2(-216,-94+i*74),Vector2(432,66))
	return Rect2(size/2+Vector2(-216,-20+i*74),Vector2(432,66))

func top_button():
	return Rect2(size.x-edge()-176,16,176,78)

func controls():
	var base = size - Vector2(edge()+101,133)
	if game.is_arcade: return {"hit":base,"jump":base+Vector2(-150,-65)}
	return {"hit":base,"heal":base+Vector2(-163,30),"swap":base+Vector2(24,-164),"jump":base+Vector2(-128,-124)}

func radius(id):
	return 88 if id=="hit" else 61

func _draw():
	if not game: return
	var c=size/2
	if game.mode!="":
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.03,0.02,0.09,0.44))
		panel(Rect2(c-Vector2(337,247),Vector2(674,494)),INK,24)
		var title={"start":"Amélie","pause":"Hauptmenü","bag":"Inventar","won":"Tor durchschritten!","lost":"Gefallen","help":"Steuerung"}[game.mode]
		label(title,c-Vector2(0,198),46,GOLD)
		if game.mode=="bag":
			for i in 2:
				var p=c+Vector2((i*2-1)*155,-114)
				panel(Rect2(p-Vector2(147,43),Vector2(294,86)),Color("34324c"))
				draw_texture_rect(ICONS[i],Rect2(p-Vector2(141,40),Vector2(80,80)),false)
				label(["Schwert","Speer" if game.unlocked else "Gesperrt"][i],p+Vector2(35,-16),24,GOLD if i==int(game.spear) else WHITE)
				label(["1,5 m  ·  1/1/2 LP","2,4 m  ·  2 LP"][i],p+Vector2(35,16),20)
			label(stats()+(" · Schlüssel" if game.key else ""),c-Vector2(0,46),21,MINT)
		elif game.mode=="help":
			var lines=["Bewegen     WASD / Pfeile / linker Stick / D-Pad","Rennen     Shift / A halten / Touch-Stick ganz ziehen","Angriff     Klick / Leertaste / X     •     Sprung     J / B","Waffe     Q / RB      •      Trank     E / Y","Inventar     I / Esc / Start     •     dort zum Hauptmenü","Schwertkombo   3× X     •     Sprungangriff   B, dann X","Zum Schließen tippen oder Enter / A drücken"]
			if game.is_arcade:
				lines=["Gehe zu einer goldenen Markierung.","Drücke X, Leertaste oder Spielen.","Stoppe den Zeiger im grünen Feld.","Jedes freie Gerät bringt ein Ticket.","Bewegen mit Stick, WASD oder Touch","Start / Esc öffnet die Levelwahl.","Zum Schließen tippen oder Enter / A drücken"]
			for i in lines.size(): label(lines[i],c+Vector2(0,-129+53*i),22,MINT if i==6 else WHITE)
			return
		elif game.mode in ["won","lost"]:
			label("%d Münzen   ·   %d:%02d" % [game.coins,int(game.elapsed/60),int(game.elapsed)%60],c-Vector2(0,90),28)
		else:
			label("LEVEL WÄHLEN" if game.mode=="start" else ("SPIELHALLE" if game.is_arcade else "DUNGEON"),c-Vector2(0,138),21,MINT)
		var options=entries()
		for i in options.size():
			panel(item(i),GOLD if selected==i else Color("34324c"))
			label(options[i],item(i).get_center(),25,INK if selected==i else WHITE)
		if not DisplayServer.is_touchscreen_available():
			label("W / S   Auswahl     ·     Enter / A   bestätigen",c+Vector2(0,220),17,MINT)
		return
	if game.is_arcade:
		panel(Rect2(edge(),16,358,78))
		label("Spielhalle    ·    %d / %d Tickets" % [game.hall.tickets,game.hall.stations.size()],Vector2(edge()+179,55),22,MINT)
		if game.hall.timing:
			var bar=Vector2(c.x,size.y-131)
			panel(Rect2(bar-Vector2(155,20),Vector2(310,40)))
			panel(Rect2(bar-Vector2(45,13),Vector2(90,26)),Color("32ae88"),6)
			panel(Rect2(bar+Vector2(game.hall.cursor()*300-155,-17),Vector2(10,34)),WHITE,4)
	else:
		panel(Rect2(edge(),16,403,78))
		for i in 5:
			var h=Vector2(edge()+25+i*29,55)
			var color=Color("ff706e") if i<game.hearts else Color("595570")
			draw_circle(h+Vector2(-5,-4),7,color)
			draw_circle(h+Vector2(5,-4),7,color)
			draw_colored_polygon(PackedVector2Array([h+Vector2(-12,-3),h+Vector2(12,-3),h+Vector2(0,12)]),color)
		label(stats(),Vector2(edge()+277,55),18)
	panel(top_button())
	label("Menü" if game.is_arcade else "Inventar",top_button().get_center(),23)
	var msg=game.notice if game.timeout>0 else ("Treppe rechts" if game.opened else ("Zum Tor nach Süden" if game.key else "Schlüssel im Norden"))
	if game.is_arcade and game.timeout<=0: msg=game.hall.hint()
	var center=Vector2(c.x-(54 if touch else 0),size.y-65)
	var width=minf(480,size.x-2*edge()-580) if touch else 480.0
	var font_size=clampi(int((width-20)*20/ThemeDB.fallback_font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x),14,20)
	panel(Rect2(center-Vector2(width/2,24),Vector2(width,48)))
	label(msg,center,font_size,GOLD)
	if touch:
		var p=origin if finger>=0 else Vector2(edge()+115,size.y-143)
		draw_circle(p,100,Color("16142b99"))
		draw_arc(p,99,0,TAU,64,Color("ffedc888"),3,true)
		draw_circle(p+game.stick*STICK_TRAVEL,41,Color("ffe7b9dd"))
		var buttons=controls()
		for id in buttons:
			var q=buttons[id]
			var r=radius(id)
			draw_circle(q,r,Color("241d33db"))
			draw_arc(q,r-1,0,TAU,64,GOLD,3,true)
			if id=="hit" and game.is_arcade: label("Stopp" if game.hall.timing else "Spielen",q,26,GOLD if game.hall.active>=0 else WHITE)
			elif id=="hit": draw_texture_rect(ICONS[int(game.spear)],Rect2(q-Vector2.ONE*70,Vector2.ONE*140),false)
			else: label({"swap":"Waffe","heal":"Trank","jump":"Sprung"}[id],q,23)

func stats():
	return "%s · %d Gold · %d %s" % ["Speer" if game.spear else "Schwert",game.coins,game.drinks,"Trank" if game.drinks==1 else "Tränke"]

func choose():
	if game.mode in ["won","lost"]:
		get_tree().reload_current_scene()
	elif game.mode=="help": menu("pause" if game.is_arcade else "start")
	elif selected==4: game.switch_level.emit()
	elif selected==0: menu("")
	elif game.mode=="bag" and selected==3:
		menu("pause")
	elif game.mode=="bag":
		var id="swap" if selected==1 else "heal"
		menu("")
		game.action(id)
	elif selected in [1,2]:
		if selected==1:
			touch=not touch
			config.set_value("input","touch",touch)
		else:
			show_fps=not show_fps
			config.set_value("display","fps",show_fps)
		config.save("user://settings.cfg")
		queue_redraw()
	else: menu("help" if game.mode=="start" or game.is_arcade else "bag")

func pointer(p,id):
	if game.mode!="":
		if game.mode=="help": choose()
		else:
			for i in entries().size():
				if item(i).has_point(p):
					selected=i
					choose()
		return
	if top_button().has_point(p):
		menu("bag")
		return
	if touch:
		for key in controls():
			if p.distance_to(controls()[key]) < radius(key)+5:
				game.action(key)
				return
		if p.x<size.x/2 and finger==-1:
			finger=id
			origin=p
			queue_redraw()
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
			queue_redraw()
		return
	if (e is InputEventScreenDrag and e.index==finger) or (e is InputEventMouseMotion and finger==-2):
		game.stick=((e.position-origin)/STICK_TRAVEL).limit_length()
		queue_redraw()
		return
	var k=0
	if e is InputEventKey and e.pressed and not e.echo: k=e.keycode
	elif e is InputEventJoypadButton and e.pressed:
		if game.mode=="":
			k={JOY_BUTTON_B:KEY_J, JOY_BUTTON_X:KEY_SPACE, JOY_BUTTON_RIGHT_SHOULDER:KEY_Q,
				JOY_BUTTON_Y:KEY_E, JOY_BUTTON_START:KEY_ESCAPE}.get(e.button_index,0)
		else:
			k={JOY_BUTTON_A:KEY_ENTER, JOY_BUTTON_B:KEY_ESCAPE, JOY_BUTTON_START:KEY_ESCAPE,
				JOY_BUTTON_DPAD_UP:KEY_UP, JOY_BUTTON_DPAD_DOWN:KEY_DOWN,
				JOY_BUTTON_DPAD_LEFT:KEY_LEFT, JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT}.get(e.button_index,0)
	if game.mode!="":
		if k in [KEY_ENTER,KEY_SPACE]: choose()
		elif game.mode in ["start","pause"] and k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
			selected=4 if k in [KEY_RIGHT,KEY_D] else 0
			queue_redraw()
		elif game.mode=="bag" and k in [KEY_LEFT,KEY_RIGHT]:
			selected=(3 if selected>=3 else 1)+(1 if k==KEY_RIGHT else 0)
			queue_redraw()
		elif k in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
			selected=posmod(selected+(1 if k in [KEY_DOWN,KEY_S] else -1),entries().size())
			queue_redraw()
		elif k in [KEY_I,KEY_ESCAPE]:
			if game.mode=="help": menu("pause" if game.is_arcade else "start")
			elif game.mode=="pause": menu("" if game.is_arcade else "bag")
			elif game.mode=="bag": menu("")
		return
	match k:
		KEY_ESCAPE,KEY_I: menu("bag")
		KEY_J: game.action("jump")
		KEY_SPACE: game.action("hit")
		KEY_Q: game.action("swap")
		KEY_E: game.action("heal")
