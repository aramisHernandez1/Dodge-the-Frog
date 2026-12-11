class_name StateMachine
extends Node


@export var initial_state: State

var current_state: State
var states: Dictionary = {}

# Called when the node enters the scene tree for the first time.
func _ready():
	for child in get_children():
		if child is State:
			states[child.name] = child
			child.transitioned.connect(_on_transition)
			child.boss = get_parent() # Note this in the context of the boss being the only user of a FSM
	
	if initial_state:
		var boss = get_parent()
		if not boss.is_node_ready():
			await boss.ready
		current_state = initial_state
		boss.hoverScale = current_state.hoverScale
		current_state.enter()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	if current_state:
		current_state.update(delta)

func _physics_process(delta):
	if current_state:
		current_state.physics_update(delta)

func _on_transition(state_name: String):
	if not states.has(state_name):
		push_warning("No state called " + state_name)
		return
	
	
	var boss = get_parent()
	if not boss.is_node_ready():
		await boss.ready
	current_state.exit()
	current_state = states[state_name]
	boss.hoverScale = current_state.hoverScale
	current_state.enter()
