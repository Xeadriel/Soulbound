class_name CombatEvents extends RefCounted

var _contacts := [{},{}]

func beginSwing(twin: int) -> void:
	_contacts[twin].clear()

func recordContact(twin: int, targetId: int) -> bool:
	if _contacts[twin].has(targetId):
		return false
	_contacts[twin][targetId] = true
	return true

func reportHit(twin: int, targetId: int, attack: StringName) -> void:
	if not GameSessionController.isWorldAuthority():
		ReplicationManager.publish(&"hit",twin+1,{"target":targetId,"attack":attack})
		return
	var target := ReplicationManager.registry.resolve(targetId) as Enemy
	var player := ReplicationManager.registry.resolve(twin+1) as Player
	if not target or target.is_queued_for_deletion() or not player:
		return
	match attack:
		&"light",&"heavy":
			if player is Player1:
				target.takeDamage(player.LIGHT_DAMAGE if attack == &"light" else player.HEAVY_DAMAGE,player)
		&"magic":
			if player is Player2:
				target.takeDamage(1,player)
		&"whip":
			target.onItemHit(GlobalConstants.ItemIndices.WHIP,twin)
