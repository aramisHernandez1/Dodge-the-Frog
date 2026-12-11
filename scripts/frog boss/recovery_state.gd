extends State

@export var recoveryDuration: float = 0.5

var timer: float = 0.0

func enter() -> void:
	timer = recoveryDuration
	boss.animatedSprite.play("recover")
	sfx(&"RecoverSound") #Cant find a sound effect but if can this will be used

func update(delta: float) -> void:
	timer -= delta
	if timer <= 0.0:
		transitioned.emit("idleState")
