class_name Projectile
extends Area2D

signal parried(by: Node)

@export var speed: float = 200
@export var damage: int = 1
@export var lifetime: float = 5

@export_group("Parry")
@export var isParryable: bool = false
@export var parryColor: Color = Color(1, 0.2, 0.2) #red tint for parryable attacks
@export var parriedDamageMultiplier: float = 1.0
@export var parriedSpeedMultiplier: float = 1.5

var direction: Vector2 = Vector2.RIGHT
var isParried: bool = false
var owner_group: String = "enemy"

# Called when the node enters the scene tree for the first time.
func _ready():
	area_entered.connect(_on_target_entered)
	body_entered.connect(_on_target_entered)
	set_parryable(isParryable)
	add_to_group("projectiles")

func set_parryable(value: bool) -> void:
	isParryable = value
	if value:
		modulate = parryColor
		if not is_in_group("parryable_projectile"):
			add_to_group("parryable_projectile")
	else:
		remove_from_group("parryable_projectile")
		modulate = Color.WHITE


func _physics_process(delta) -> void:
	position += direction * speed * delta

func _on_target_entered(target: Node) -> void:
	var target_group: String = "player" if owner_group == "enemy" else "enemy"
	if not target.is_in_group(target_group):
		return
	_on_hit(target)

func _on_hit(target: Node) -> void:
	var landed := false
	if target.has_method("take_hit"):
		landed = target.take_hit(damage)
	elif "health" in target and target.health:
		target.health.take_damage(damage)
		landed = true

	if landed:
		queue_free()

func _on_screen_exited():
	queue_free()

func _on_lifetime_timeout() -> void:
	if is_inside_tree():
		queue_free()
		


func try_parry(parrier: Node, newDirection: Vector2 = Vector2.ZERO) -> bool:
	if not isParryable or isParried:
		return false

	isParried = true
	direction = newDirection.normalized() if newDirection != Vector2.ZERO else -direction
	speed *= parriedSpeedMultiplier

	owner_group = "player"
	damage = int(damage * parriedDamageMultiplier)
	remove_from_group("parryable_projectile")
	add_to_group("parried_projectile")

	modulate = Color(1, 1, 0.4)
	parried.emit(parrier)
	return true
