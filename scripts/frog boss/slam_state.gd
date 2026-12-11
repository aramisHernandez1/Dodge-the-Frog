extends State

@export var slamEffectScene: PackedScene  # drag slam_effect.tscn here in the Inspector
@export var effectAnimation: StringName = &"slam"
@export var slamActiveTime: float = 1.2   # how long the ground stays dangerous
@export var slamDamage: int = 2
@export var tickInterval: float = 0.4     # damage tick rate while the player stands in it
@export var telegraphTime: float = 0.6    # length of the windup animation
@export var groundOffset: Vector2 = Vector2(0, 40) # where it lands, relative to the frog

var tickTimer: float = 0.0
var activeTimer: float = 0.0
var isActive: bool = false
var effect: Area2D


func enter() -> void:
	isActive = false
	var slamPos: Vector2 = boss.global_position + groundOffset # locked so it doesn't follow the frog

	boss.animatedSprite.play("slam_windup")
	sfx(&"WindupSound")
	await boss.get_tree().create_timer(telegraphTime).timeout
	if boss.stateMachine.current_state != self:
		return # state was exited during the wait

	boss.animatedSprite.play("slam_active")
	sfx(&"ImpactSound")  
	_spawn_effect(slamPos)
	tickTimer = 0.0
	activeTimer = slamActiveTime
	isActive = true


func exit() -> void:
	isActive = false
	_clear_effect()


func physics_update(delta: float) -> void:
	if not isActive or not is_instance_valid(effect):
		return

	activeTimer -= delta
	tickTimer -= delta
	if tickTimer <= 0.0:
		tickTimer = tickInterval
		boss.damage_targets_in(effect, slamDamage)

	if activeTimer <= 0.0:
		isActive = false
		boss.animatedSprite.play("slam_recover")
		transitioned.emit("recoveryState")

func _exit_tree() -> void:
	_clear_effect()

func _spawn_effect(pos: Vector2) -> void:
	if not slamEffectScene:
		push_warning("slam_state: no slamEffectScene assigned")
		return

	effect = slamEffectScene.instantiate()
	effect.collision_layer = 0
	effect.collision_mask = boss.slamHitbox.collision_mask # detect the same things the old hitbox did
	boss.get_tree().current_scene.add_child(effect)
	effect.global_position = pos

	var sprite := effect.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite:
		sprite.play(effectAnimation)
		sprite.animation_finished.connect(sprite.hide)


func _clear_effect() -> void:
	if is_instance_valid(effect):
		effect.queue_free()
	effect = null
