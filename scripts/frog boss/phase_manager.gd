class_name PhaseManager
extends Node

@export var phase2Threshold: float = 0.66
@export var phase3Threshold: float = 0.33

var boss: FrogBoss

# Called when the node enters the scene tree for the first time.
func _ready():
	boss = get_parent()

func _on_health_changed(current: int, maxHealth: int) -> void:
	var pct: float = float(current) / float(maxHealth) if maxHealth > 0 else 0
	
	if pct <= phase3Threshold and boss.currentPhase < 3:
		boss.enter_phase(3)
	elif pct <= phase2Threshold and boss.currentPhase < 2:
		boss.enter_phase(2)
