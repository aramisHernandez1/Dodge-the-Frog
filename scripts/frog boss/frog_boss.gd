class_name FrogBoss
extends Area2D

signal phaseChanged(newPhase: int)
signal bossDefeated



@export_group("Hover")
@export var hoverSpeed: float = 90.0
@export var hoverAcceleration: float = 3.0   # higher = snappier turning
@export var wobbleStrength: float = 60.0     # sideways sway, px/sec
@export var wobbleFrequency: float = 2.5
@export var bobAmount: float = 6.0           # sprite up/down bob, px
@export var bobFrequency: float = 3.0
@export var reachDistance: float = 24.0      # how close counts as "arrived"
@export var pathJitter: float = 50.0         # randomness added to each waypoint
@export var arenaMargin: float = 60.0
@export var hoverPath: Array[Vector2] = []   # optional, GLOBAL positions. Empty = random points

var hoverScale: float = 1.0
var _velocity: Vector2 = Vector2.ZERO
var _hoverTarget: Vector2 = Vector2.ZERO
var _hasTarget: bool = false
var _pathIndex: int = -1
var _hoverTime: float = randf() * TAU
var _spriteBaseY: float = 0.0

@export var arenaMin: Vector2 = Vector2.ZERO
@export var arenaMax: Vector2

@export var healThreshold: float = 0.5 # heal is offered once HP drops below this, per phase

@onready var health: Health = $health
@onready var stateMachine: StateMachine = $attackStateMachine
@onready var phaseManager: PhaseManager = $phaseManager
@onready var animatedSprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var projectileSpawnPoint: Marker2D = $projectileSpawnPoint
@onready var slamHitbox: Area2D = $slamHitbox
@onready var interruptHurtbox: Area2D = $interruptHurtbox

# Attacks unlocked so far. Phase 2/3 append to this in enter_phase().
var attackPool: Array[String] = ["slowBubbleState", "slamState"]
var lastAttack: String = ""

var currentPhase: int = 1
var hasHealedThisPhase: bool = false

# Heal effect
@onready var healEffect: AnimatedSprite2D = get_node_or_null("HealEffect")
@export var hitFlashTime: float = 0.12

var baseModulate: Color = Color.WHITE  # the sprite's "normal" colour (phase 3 changes it)
var _flashTween: Tween
var _healTween: Tween


func _ready() -> void:
	arenaMax = get_viewport_rect().size
	add_to_group("enemy")
	health.died.connect(_on_died)
	health.damaged.connect(_on_damaged)

	_spriteBaseY = animatedSprite.position.y

func _physics_process(delta: float) -> void:
	_hoverTime += delta
	_update_hover(delta)

func _update_hover(delta: float) -> void:
	# Sprite bob runs regardless so he never looks frozen
	animatedSprite.position.y = _spriteBaseY + sin(_hoverTime * bobFrequency) * bobAmount

	if hoverScale <= 0.0:
		_velocity = Vector2.ZERO
		_hasTarget = false # pick a fresh target when hovering resumes
		return

	if not _hasTarget or global_position.distance_to(_hoverTarget) < reachDistance:
		_pick_hover_target()

	var dir: Vector2 = global_position.direction_to(_hoverTarget)
	var sway: Vector2 = dir.orthogonal() * sin(_hoverTime * wobbleFrequency) * wobbleStrength
	var phaseBoost: float = 1.0 + 0.25 * (currentPhase - 1) # faster each phase
	var desired: Vector2 = (dir * hoverSpeed + sway) * hoverScale * phaseBoost

	_velocity = _velocity.lerp(desired, 1.0 - exp(-hoverAcceleration * delta))
	global_position += _velocity * delta
	clamp_to_arena()


func _pick_hover_target() -> void:
	if hoverPath.size() > 0:
		_pathIndex = (_pathIndex + 1) % hoverPath.size()
		_hoverTarget = hoverPath[_pathIndex] + Vector2(
			randf_range(-pathJitter, pathJitter),
			randf_range(-pathJitter, pathJitter))
	else:
		_hoverTarget = Vector2(
			randf_range(arenaMin.x + arenaMargin, arenaMax.x - arenaMargin),
			randf_range(arenaMin.y + arenaMargin, arenaMax.y - arenaMargin))
	_hasTarget = true
	

func choose_next_attack() -> String:
	if should_heal():
		hasHealedThisPhase = true
		return "healState"

	var choices: Array = attackPool.filter(func(a): return a != lastAttack)
	if choices.is_empty():
		choices = attackPool

	var next: String = choices.pick_random()
	lastAttack = next
	return next


func should_heal() -> bool:
	return health.get_percent() < healThreshold and not hasHealedThisPhase


func face_player() -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player:
		animatedSprite.flip_h = player.global_position.x < global_position.x


func clamp_to_arena() -> void:
	global_position = global_position.clamp(arenaMin, arenaMax)


func enter_phase(phase: int) -> void:
	currentPhase = phase
	hasHealedThisPhase = false
	phaseChanged.emit(phase)
	sfx(&"PhaseChangeSound")

	match phase:
		2:
			if not attackPool.has("dashState"):
				attackPool.append("dashState")
		3:
			if not attackPool.has("fastBubbleState"):
				attackPool.append("fastBubbleState")
			baseModulate = Color(1, 0.6, 0.6) # enraged tint
			animatedSprite.modulate = baseModulate


# Damages the player if they overlap the given area. Returns true if anything was hit.
func damage_targets_in(area: Area2D, amount: int) -> bool:
	var targets: Array = []
	targets.append_array(area.get_overlapping_areas())
	targets.append_array(area.get_overlapping_bodies())

	var didHit := false
	for t in targets:
		if t.is_in_group("player") and t.has_method("take_hit"):
			t.take_hit(amount)
			didHit = true
	return didHit


func _on_damaged(_amount: int) -> void:
	sfx(&"HitSound")
	flash_hit()

func flash_hit() -> void:
	if _flashTween:
		_flashTween.kill()
	animatedSprite.modulate = Color(3, 3, 3, 1)  # over-bright white flash
	_flashTween = create_tween()
	_flashTween.tween_property(animatedSprite, "modulate", baseModulate, hitFlashTime)

func show_heal_effect() -> void:
	if healEffect == null:
		return
	if _healTween:
		_healTween.kill()
	healEffect.modulate = Color.WHITE
	healEffect.show()
	healEffect.play("heal")

func hide_heal_effect() -> void:
	if _healTween:
		_healTween.kill()
	if healEffect:
		healEffect.hide()
		healEffect.stop()

# Rapid white, red flicker then the effect disappears
func flash_heal_interrupted() -> void:
	if healEffect == null:
		return
	if _healTween:
		_healTween.kill()
	_healTween = create_tween()
	for i in 3:
		_healTween.tween_property(healEffect, "modulate", Color(3, 3, 3, 1), 0.05)
		_healTween.tween_property(healEffect, "modulate", Color(1, 0.2, 0.2, 1), 0.05)
	_healTween.tween_callback(hide_heal_effect)

func sfx(soundName: StringName) -> void:
	var s := get_node_or_null(String(soundName))
	if s == null:
		push_warning("FrogBoss: no sound node named '%s' (must be a direct child of FrogBoss)" % soundName)
		return
	if s.stream == null:
		push_warning("FrogBoss/%s: node exists but has no Stream assigned" % soundName)
		return
	s.play()

func _on_died() -> void:
	hoverScale = 0.0
	stateMachine.set_process(false)
	stateMachine.set_physics_process(false)
	animatedSprite.play("death")
	bossDefeated.emit()
	hide_heal_effect()
	sfx(&"DeathSound")
	set_physics_process(false)
	$CollisionShape2D.set_deferred("disabled", true)
	
	
