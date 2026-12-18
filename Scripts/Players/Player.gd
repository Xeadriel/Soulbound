class_name Player extends Character

## 0 for the first player, 1 for the second. Used everywhere the players need to be told apart.
@export var playerIndex : int = 0
@export var inputProfile : PlayerInputProfile

@onready var attackPivotPoint : Node2D = $AttackPivotPoint

@export var whipAttackSpawner : PackedScene = null
@onready var spawnLocationWhipAttack : Node2D = $AttackPivotPoint/WhipAttack/Start
@onready var goalWhipAttackGoal : Node2D = $AttackPivotPoint/WhipAttack/Goal

# this is set by an object when getting close enough to it's interact range
# null means there is none right now
# the state machine checks this when the interact button is pressed
var interactableObject : WorldObject = null
var _chaliceTargets: Array[PropertyChaliceTarget] = []
var isBlocking : bool = false
## True while the partner's block protects this player (in the partner's facing direction).
var isShielded : bool = false
## The other player.
var partner : Player = null
## Playtest arenas can prevent death while preserving damage reactions.
var canDie: bool = true
## Conversation states hold both hunters and suppress actions polled outside the state machine.
var isConversing := false

## Signals attached enemies to release before an encounter is frozen or removed.
signal grabsReleased

const MAX_GRABS := 3
const GRAB_SPEEDS := [1.0, 0.7, 0.4, 0.0]
var _grabbers: Array[Node2D] = [null, null, null]
var _grabDamageTime := 0.0

## Movement is scaled once, after the active state has supplied its intended velocity.
var grabMovementMultiplier: float:
	get:
		return GRAB_SPEEDS[getGrabCount()]

@onready var blockMarkerPivot : Node2D = $BlockMarkerPivot
@onready var shieldMarkerPivot : Node2D = $ShieldMarkerPivot

## Only the owner runs the input-driven state machine.
func bindControls() -> void:
	inputProfile = GameSessionController.getLocalInputProfile(playerIndex)
	stateMachine.startOnReady = inputProfile != null

func _ready() -> void:
	# State physics must supply this tick's velocity before the body moves.
	$StateMachine.process_physics_priority = process_physics_priority - 1
	bindControls()
	set_collision_layer_value(PhysicsLayers.PLAYER_PRESENCE, true)
	assert(whipAttackSpawner != null, "WhipAttackSpawner should not be null" )
	hp = maxHp
	died.connect(_onDied)
	# both players are in the same scene, so both are in the group by now
	for other : Player in get_tree().get_nodes_in_group("Players"):
		if other.playerIndex != playerIndex:
			partner = other

func _physics_process(delta: float) -> void:
	if inputProfile != null:
		_moveLocal(delta)
	_updateMarkers()

func _moveLocal(delta: float) -> void:
	_updateGrabDamage(delta)
	var multiplier := grabMovementMultiplier
	if multiplier == 1.0:
		super._physics_process(delta)
	else:
		var intendedVelocity := velocity
		velocity *= multiplier
		super._physics_process(delta)
		# Preserve collision sliding without feeding reduced speed back into dash/idle.
		velocity = velocity / multiplier if multiplier > 0.0 else intendedVelocity
	if not isConversing:
		tryUseChalice()

func _updateMarkers() -> void:
	# markers follow facing, not the attack pivot, which keeps turning while blocking
	blockMarkerPivot.visible = isBlocking
	blockMarkerPivot.rotation = Facing.toAngle(facing)
	shieldMarkerPivot.visible = isShielded and is_instance_valid(partner)
	if shieldMarkerPivot.visible:
		shieldMarkerPivot.rotation = Facing.toAngle(partner.facing)

func _onDied() -> void:
	releaseGrabs()
	EventBus.playerDied.emit(playerIndex)

## Reserves a visible attachment slot; -1 means full, dead or currently dashing.
func registerGrab(grabber: Node2D) -> int:
	if hp <= 0 or not get_collision_layer_value(PhysicsLayers.PLAYER):
		return -1
	for i in MAX_GRABS:
		if _grabbers[i] == grabber:
			return i
	for i in MAX_GRABS:
		if not is_instance_valid(_grabbers[i]):
			_grabbers[i] = grabber
			return i
	return -1

## Releases only this source, preserving the other shadows' attachment slots.
func unregisterGrab(grabber: Node2D) -> void:
	for i in MAX_GRABS:
		if _grabbers[i] == grabber:
			_grabbers[i] = null
	if getGrabCount() < MAX_GRABS:
		_grabDamageTime = 0.0

## Ignore enemies queued for removal so their slow ends in the same frame as death.
func getGrabCount() -> int:
	var count := 0
	for grabber in _grabbers:
		if is_instance_valid(grabber) and not grabber.is_queued_for_deletion():
			count += 1
	return count

## Encounter controllers call this before stopping processing, so no status survives.
func releaseGrabs() -> void:
	grabsReleased.emit()
	_grabbers.assign([null, null, null])
	_grabDamageTime = 0.0

func _updateGrabDamage(delta: float) -> void:
	if getGrabCount() < MAX_GRABS or hp <= 0:
		_grabDamageTime = 0.0
		return
	_grabDamageTime += delta
	while _grabDamageTime >= 2.0 and hp > 0 and getGrabCount() == MAX_GRABS:
		_grabDamageTime -= 2.0
		# No directional source: surrounding shadows cannot be blocked.
		takeDamage(1)

func registerChaliceTarget(target: PropertyChaliceTarget) -> void:
	if not _chaliceTargets.has(target):
		_chaliceTargets.append(target)

func unregisterChaliceTarget(target: PropertyChaliceTarget) -> void:
	_chaliceTargets.erase(target)

## Read the buffered action only when a nearby target can accept it, including mid-drag.
func tryUseChalice() -> void:
	var nearest: PropertyChaliceTarget
	var closestDistance := INF
	for i in range(_chaliceTargets.size() - 1, -1, -1):
		var target := _chaliceTargets[i]
		if not is_instance_valid(target):
			_chaliceTargets.remove_at(i)
			continue
		if target.canUse(self):
			var distance := global_position.distance_squared_to(target.global_position)
			if distance < closestDistance:
				closestDistance = distance
				nearest = target
	if nearest != null and InputBuffer.consumePress(inputProfile.chalice):
		if GameSessionController.isWorldAuthority():
			nearest.chaliceUsed.emit(self)
		else:
			ReplicationManager.transactions.request(playerIndex,ReplicationManager.registry.idFor(nearest),&"chalice",{})

func getQuickSlotItemID(index : GlobalConstants.QuickSlotIndices) -> GlobalConstants.ItemIndices:
	return GlobalStates.session.getQuickSlotItem(playerIndex, index)

# there could be other conditions here later if needed
func canQuickSlotItemBeUsed(index : GlobalConstants.QuickSlotIndices) -> bool:
	return GlobalStates.session.getItemCount(getQuickSlotItemID(index)) >= 1

func takeDamage(amount: int, source: Node2D = null) -> void:
	if not GameSessionController.isLocallyControlled(playerIndex):
		return
	if hp <= 0:
		return
	if source != null and _blocksHitFrom(source):
		return
	hp = clamp(hp - amount, 0 if canDie else 1, maxHp)
	if hp <= 0:
		died.emit()
	damaged.emit(amount)

## Restores up to [param amount] hp, never past maxHp.
func heal(amount: int) -> void:
	var gained := mini(amount, maxHp - hp)
	if gained <= 0:
		return
	hp += gained
	healed.emit(gained)

# own block uses own facing, a block from the partner uses the partner's facing
func _blocksHitFrom(source: Node2D) -> bool:
	var hitFrom := Facing.fromDominantAxis(source.global_position - global_position)
	if isBlocking and facing == hitFrom:
		return true
	return isShielded and is_instance_valid(partner) and partner.facing == hitFrom

# --- facing ---

func setPlayerDirection(dir : Vector2) -> void:
	facing = Facing.fromInput(dir, facing)

func setAttackRotationFromDirection(dir: Vector2) -> void:
	assert(not dir == Vector2.ZERO, "Move direction should never be (0,0)")
	attackPivotPoint.rotation = dir.angle()

# --- animations ---

func idleAnimation() -> void:
	playDirectional("idle")

func runAnimation() -> void:
	playDirectional("run")

# blocks in facing direction
func blockIdleAnimation() -> void:
	playDirectional("block")

func blockRunAnimation() -> void:
	blockIdleAnimation()

# --- actions ---

# attacks in facing direction
# takes integer combo as parameter to specify which
# animation in a potential attack combo to play
func attack(combo : int) -> void:
	playDirectional("attack", "" if combo == 0 else str(combo))

# while dashing, enemies, attacks and the other player pass through the player
func dash() -> void:
	set_collision_layer_value(PhysicsLayers.PLAYER, false)
	if animatedSprite.sprite_frames.has_animation("dash" + Facing.ANIM_SUFFIX[facing]):
		playDirectional("dash")
	else:
		runAnimation()

func stopDash() -> void:
	set_collision_layer_value(PhysicsLayers.PLAYER, true)
	idleAnimation()

func whipAttack(attackDelay):
	var whip = whipAttackSpawner.instantiate()
	whip.global_position = spawnLocationWhipAttack.global_position
	whip.rotation = attackPivotPoint.rotation
	whip.goal = goalWhipAttackGoal.global_position
	whip.attackDelay = attackDelay
	whip.playerIndex = playerIndex

	get_parent().add_child(whip)

func stopWhipAttack():
	idleAnimation()

func setInteractable(object : WorldObject) -> void:
	interactableObject = object
