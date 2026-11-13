class_name TotemHead extends Enemy
## Each head keeps its own damage, recovery window and whip tether while the stack keeps attacking.

var fight: SeveredTotem
## Permanent identity for tint and attack traits; stack position changes with recovery order.
var tier := 0
var puller: Player
var remaining := 0.0
var fractionDamage := 0.0
@onready var veil: Sprite2D = $AnimatedSprite2D/Veil
@onready var tether: Line2D = $Tether
@onready var bar: ProgressBar = $Status
@onready var chaliceTarget: PropertyChaliceTarget = $PropertyChaliceTarget
var phase: StringName:
	get:
		return stateMachine.currentState.name

func _ready() -> void:
	chaliceTarget.chaliceUsed.connect(_onChaliceUsed)
	hp = maxHp
	animatedSprite.modulate = [Color("9fd6b0"), Color("c7d894"), Color("ead198")][tier]
	players = get_tree().get_nodes_in_group(&"Players")
	# A dragged head stops at either hunter or a wall along the tether's path.
	set_collision_mask_value(PhysicsLayers.PLAYER_PRESENCE, true)
	set_collision_mask_value(PhysicsLayers.OBSTACLE, true)

func _physics_process(_delta: float) -> void:
	tether.visible = puller != null
	if puller != null:
		tether.set_point_position(1, to_local(puller.global_position))
	bar.visible = phase in [&"Fallen", &"Downed"]
	if bar.visible:
		bar.value = float(hp) / maxHp if phase == &"Fallen" else remaining / fight.choiceWindow

func _onHpChanged() -> void:
	# A defeated head stays available for the chalice or stake.
	pass

func damageAttached(amount: int) -> void:
	fractionDamage += amount * fight.attachedDamageScale
	var whole := floori(fractionDamage + 0.00001)
	fractionDamage -= whole
	hp = maxi(0, hp - whole)

func takeDamage(amount: int, _source: Node2D = null) -> void:
	if not fight.finished and phase == &"Fallen":
		hp = maxi(0, hp - amount)
		if hp == 0:
			stateMachine.interrupt("Downed")

func onItemHit(item: GlobalConstants.ItemIndices, playerIndex: int) -> void:
	if fight.finished or item != GlobalConstants.ItemIndices.WHIP:
		return
	var hunter := fight.hunter(playerIndex)
	if phase == &"Downed" and puller == null and not fight.isPulling(hunter):
		puller = hunter
		puller.damaged.connect(_dropOnDamage)

func _dropOnDamage(_amount: int) -> void:
	releaseTether()

func _onChaliceUsed(player: Player) -> void:
	fight.useChalice(self, player)

func releaseTether() -> void:
	if puller != null:
		puller.damaged.disconnect(_dropOnDamage)
		puller = null
