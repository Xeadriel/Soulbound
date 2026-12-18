extends VBoxContainer

var _cards: Array[VBoxContainer] = []
var _friends: Array[Dictionary] = []

func _ready() -> void:
	for i in 2:
		var card := VBoxContainer.new()
		card.custom_minimum_size.x = 195
		$Seats.add_child(card)
		_cards.append(card)
		var title := Label.new()
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(title)
		for j in 3:
			var button := Button.new()
			button.text = ["Melee Twin","Mage Twin","Ready"][j]
			button.pressed.connect(_choose.bind(i,j))
			card.add_child(button)
	$Choices.visible = NetworkSession.isHost()
	$Choices/New.pressed.connect(_pickSlot.bind(""))
	var panel = load("res://Scenes/UserInterface/Menu/SaveSlots.tscn").instantiate()
	$Slots.add_child(panel)
	panel.selected.connect(_pickSlot)
	$Choices/Load.pressed.connect(func():
		panel.openForLobby(NetworkSession.isHost())
		$Slots.popup_centered())
	$Access.toggled.connect(NetworkSession.setAccess)
	$Leave.pressed.connect(NetworkSession.leave)
	$Invite.pressed.connect(NetworkSession.provider.openInviteOverlay)
	$Friends.item_selected.connect(_invite)
	if not NetworkSession.local:
		_friends = NetworkSession.provider.friends()
		$Friends.add_item("Invite a friend")
		for row in _friends:
			$Friends.add_item(row.name)
	$Leave.grab_focus()

func _invite(index: int) -> void:
	if index > 0:
		NetworkSession.provider.invitePlayer(_friends[index-1].id)
		$Friends.select(0)

func _choose(index: int, choice: int) -> void:
	var state := NetworkSession.lobby
	var user := state.members[index]
	if not user or (not NetworkSession.local and user != NetworkSession.selfId()):
		return
	var body := {"seat":user,"revision":state.revision}
	if choice == 2:
		body.ready = not state.confirmed.get(user,false)
	else:
		body.twin = choice
	NetworkSession.submit(&"choice",body)

func _process(_delta: float) -> void:
	if is_queued_for_deletion() or $Slots.visible or NetworkSession.lobby.members.size() != 2:
		return
	for i in 2:
		var seat := NetworkSession.lobby.members[i]
		if not seat or (not NetworkSession.local and seat != NetworkSession.selfId()):
			continue
		var input := PlayerInputProfile.forPlayer(i if NetworkSession.local else 0)
		if InputBuffer.consumePress(input.left):
			_choose(i,0)
		elif InputBuffer.consumePress(input.right):
			_choose(i,1)
		elif InputBuffer.consumePress(input.interact):
			_choose(i,2)

func render(state: LobbyState) -> void:
	$Access.visible = not NetworkSession.local and NetworkSession.isHost()
	$Access.set_pressed_no_signal(state.allowFriends)
	$Invite.visible = not NetworkSession.local and not state.members[1]
	$Friends.visible = $Invite.visible and not _friends.is_empty()
	for i in 2:
		var user := state.members[i]
		var card := _cards[i]
		var mine := NetworkSession.local or user == NetworkSession.selfId()
		var title := "Player %d" % (i+1) if NetworkSession.local else ("You" if mine else "Waiting for partner")
		for row in _friends:
			if row.id == user:
				title = row.name
		card.get_child(0).text = title
		for j in 2:
			var button := card.get_child(j+1) as Button
			button.disabled = not mine or not state.owners[j].is_empty()
			button.text = ("✓ " if user and state.owners[j] == user else "") + ["Melee Twin","Mage Twin"][j]
		card.get_child(3).disabled = not mine or "" in state.owners
		card.get_child(3).text = "Ready ✓" if state.confirmed.get(user,false) else "Ready"

func _pickSlot(id: String) -> void:
	if not NetworkSession.isHost():
		return
	if id and WorldStart.loadSlot(id) != OK:
		$Title.text = "This save could not be loaded."
		return
	if not id:
		WorldStart.pending.clear()
	if NetworkSession.lobby.selectSave(NetworkSession.selfId(),id):
		NetworkSession._sync()
	$Title.text = WorldStart.pending.get("label","New Game")
	$Slots.hide()
