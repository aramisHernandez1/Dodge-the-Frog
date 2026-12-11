class_name State
extends Node

signal transitioned(state_name: String)

@export var hoverScale: float = 1 # 0 is for the boss to stay still

var boss: FrogBoss

func enter() -> void:
	pass

func exit() -> void:
	pass

func update(delta) -> void:
	pass

func physics_update(delta):
	pass


func sfx(soundName: StringName) -> void:
	var s := get_node_or_null(String(soundName))
	if s == null:
		push_warning("%s: no sound node named '%s' (must be a direct child of this state)" % [name, soundName])
		return
	if s.stream == null:
		push_warning("%s/%s: node exists but has no Stream assigned" % [name, soundName])
		return
	s.play()

func stop_sfx(soundName: StringName) -> void:
	var s := get_node_or_null(String(soundName))
	if s and s.has_method("stop"):
		s.stop()
