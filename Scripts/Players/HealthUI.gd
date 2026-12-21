extends Control

## Keep the health display tied to its hunter regardless of scene order.
@export var playerIndex := 0
## Lay the hearts out from right to left (for the HUD on the right side of the screen).
@export var mirrored : bool = false
@onready var leftHeart = $HalfHeartLeft
@onready var rightHeart = $HalfHeartRight

@onready var leftHeartPlayer2 = $HalfHeartLeftPlayer2
@onready var rightHeartPlayer2 = $HalfHeartRightPlayer2

var _player: Player
var hearts

var hp = 6

const IDLE = "idle"
const TAKEDAMAGE = "takeDamage"
const HEAL = "heal"

## Horizontal distance between two hearts of the same half: heart width (16) plus a 3px gap.
const HEART_SPACING := 16 + 3

func _ready() -> void:
	for hunter: Player in get_tree().get_nodes_in_group("Players"):
		if hunter.playerIndex == playerIndex:
			_player = hunter
			break

	_player.damaged.connect(playerTookDamage)
	_player.healed.connect(playerHealed)
	hp = _player.hp

	hearts = []

	# hearts are made of alternating left and right halves; mirrored HUDs grow to the left
	var direction := -1 if mirrored else 1
	var halves : Array = [rightHeart, leftHeart] if mirrored else [leftHeart, rightHeart]
	var halfCounts := [0, 0]
	for i in range(_player.maxHp):
		var half := i % 2
		var newHeart : AnimatedSprite2D = halves[half].duplicate()
		newHeart.position.x += halfCounts[half] * HEART_SPACING * direction
		hearts.append(newHeart)
		add_child(newHeart)
		newHeart.visible = true
		halfCounts[half] += 1

func playerTookDamage(dmgValue: int) -> void:
	for i in range(dmgValue):
		if hp == 0: return
		hp = clamp(hp - 1, 0, _player.maxHp)
		hearts[hp].play(TAKEDAMAGE)

func playerHealed(healValue: int) -> void:
	for i in range(healValue):
		if hp == _player.maxHp: return
		hearts[hp].play(HEAL)
		hp += 1
