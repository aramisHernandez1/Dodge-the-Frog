extends Node2D
class_name Health

signal health_changed(current: int, max:int )
signal damaged(amount: int)
signal healed(amount: int)
signal died


@export var maxHealth: int = 3
@export var startFull: bool = true

var currentHealth: int
var isDead: bool = false

# Called when the node enters the scene tree for the first time.
func _ready():
	currentHealth = maxHealth if startFull else 0
	health_changed.emit(currentHealth, maxHealth)

func take_damage(amount: int) -> void:
	if isDead or amount <= 0:
		return 
	
	currentHealth = max(currentHealth - amount, 0)
	damaged.emit(amount)
	health_changed.emit(currentHealth, maxHealth)
	
	if currentHealth <= 0:
		isDead = true
		died.emit()
	

func heal(amount: int):
	if isDead or amount <= 0:
		return
	currentHealth = min(currentHealth + amount, maxHealth)
	healed.emit(amount)
	health_changed.emit(currentHealth, maxHealth)

func set_max_health(newMax: int, healToFull: bool = false):
	maxHealth = newMax
	if healToFull:
		currentHealth = maxHealth
	else: 
		currentHealth = min(currentHealth, maxHealth)
	health_changed.emit(currentHealth, maxHealth)

func is_full() -> bool:
	return currentHealth >= maxHealth
	
func get_percent() -> float:
	return float(currentHealth) / float(maxHealth)

func revive(reviveHealth: int = -1) -> void:
	isDead = false
	currentHealth = reviveHealth if reviveHealth >= 0 else maxHealth
	health_changed.emit(currentHealth, maxHealth)
