extends StateEnemy
## Contact is dangerous until the shed head finishes rolling; then its damage timer starts.

@onready var head := owner as TotemHead
var start: Vector2
var goal: Vector2
var elapsed := 0.0
var victims: Array[Player] = []
const DURATION := 0.65

func enter(_previous: String, data := {}) -> void:
	start = head.global_position
	goal = head.fight.limitPoint(start + data.direction * data.distance)
	elapsed = 0
	# Rolling is a separate hit from the stack impact, once per hunter per roll.
	victims.clear()
	head.set_deferred("collision_layer", PhysicsLayers.bit(PhysicsLayers.ENEMY))
	head.animatedSprite.show()
	head.animatedSprite.position = Vector2.ZERO
	head.animatedSprite.play("stunned")
	head.veil.show()

func physicsProcess(delta: float) -> void:
	elapsed += delta
	var t := minf(elapsed / DURATION, 1.0)
	head.global_position = start.lerp(goal, 1.0 - (1.0 - t) * (1.0 - t))
	head.animatedSprite.rotation = TAU * t
	for player: Player in head.players:
		if not victims.has(player) and head.fight.contactHit(player, head.global_position, 38.0):
			victims.append(player)
	if t >= 1:
		head.animatedSprite.rotation = 0
		head.fight.headLanded(head)
		transition("Downed" if head.hp == 0 else "Fallen")
