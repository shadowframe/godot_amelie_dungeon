extends Node

var current
var rooms := {}

func _ready():
	enter(false)

func enter(arcade: bool):
	var first := rooms.is_empty()
	if current:
		current.process_mode = Node.PROCESS_MODE_DISABLED
		current.hide()
		current.hud.hide()
	if not rooms.has(arcade):
		var level = preload("res://level.tscn").instantiate()
		level.is_arcade = arcade
		level.name = "Spielhalle" if arcade else "Dungeon"
		level.switch_level.connect(enter.bind(not arcade), CONNECT_DEFERRED)
		rooms[arcade] = level
		add_child(level)
	current = rooms[arcade]
	current.process_mode = Node.PROCESS_MODE_INHERIT
	current.show()
	current.hud.show()
	current.cam.make_current()
	current.hud.config.load("user://settings.cfg")
	current.hud.touch = current.hud.config.get_value("input","touch",current.hud.touch)
	current.hud.show_fps = current.hud.config.get_value("display","fps",current.hud.show_fps)
	if not first: current.hud.menu("")
