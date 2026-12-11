extends State

@export var healDuration: float = 3.0
@export var healAmountPerTick: int = 5
@export var tickInterval: float = 0.5
@export var hitsToInterrupt: int = 2 # "poise" - takes this many player hits to break
#Note: Will be used in the future when the player can actually attack

var elapsed: float = 0.0
var tickTimer: float = 0.0
var hitsTaken: int = 0
var isInterrupted: bool = false

func enter() -> void:
	elapsed = 0.0
	tickTimer = 0.0
	hitsTaken = 0
	isInterrupted = false

	boss.animatedSprite.play("heal_channel")
	boss.show_heal_effect()                                        
	sfx(&"ChannelSound")                                           

	boss.interruptHurtbox.set_deferred("monitoring", true)
	boss.interruptHurtbox.area_entered.connect(_on_interrupt_hit)  
	boss.interruptHurtbox.body_entered.connect(_on_interrupt_hit)

func exit() -> void:
	stop_sfx(&"ChannelSound")                                      
	if not isInterrupted:
		boss.hide_heal_effect()                                    

	boss.interruptHurtbox.set_deferred("monitoring", false)
	if boss.interruptHurtbox.area_entered.is_connected(_on_interrupt_hit):
		boss.interruptHurtbox.area_entered.disconnect(_on_interrupt_hit)
	if boss.interruptHurtbox.body_entered.is_connected(_on_interrupt_hit):
		boss.interruptHurtbox.body_entered.disconnect(_on_interrupt_hit)

func update(delta: float) -> void:
	if isInterrupted:
		return

	elapsed += delta
	tickTimer -= delta
	if tickTimer <= 0.0:
		tickTimer = tickInterval
		boss.health.heal(healAmountPerTick)
		sfx(&"HealTickSound")                                     

	if elapsed >= healDuration:
		sfx(&"FinishSound")                                       
		transitioned.emit("recoveryState")

func _on_interrupt_hit(other: Node) -> void:
	# Counts player attack hitboxes and parried bubbles as interrupts
	if not (other.is_in_group("player_attack") or other.is_in_group("parried_projectile")):
		return

	hitsTaken += 1
	if hitsTaken >= hitsToInterrupt and not isInterrupted:
		isInterrupted = true
		sfx(&"InterruptSound")                                     
		boss.flash_heal_interrupted()                              
		boss.flash_hit()                                           
		transitioned.emit("staggerState")
