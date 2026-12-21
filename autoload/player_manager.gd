extends Node
## Oyuncuların katılması, ayrılması ve uzuvların oyunculara dağıtılması.
## Autoload adı: PlayerManager.

signal players_changed

const MAX_PLAYERS := 4

## Kaç kişi varsa uzuvlar böyle paylaşılır. Her satır bir oyuncunun uzuvları.
## 2 kişide çapraz dağılım (plan önerisi): biri sol kol + sağ bacak, diğeri sağ kol + sol bacak.
const LIMB_LAYOUTS := {
	1: [[Limb.Id.LEFT_LEG, Limb.Id.RIGHT_LEG, Limb.Id.LEFT_ARM, Limb.Id.RIGHT_ARM]],
	2: [[Limb.Id.LEFT_ARM, Limb.Id.RIGHT_LEG], [Limb.Id.RIGHT_ARM, Limb.Id.LEFT_LEG]],
	3: [[Limb.Id.LEFT_LEG], [Limb.Id.RIGHT_LEG], [Limb.Id.LEFT_ARM, Limb.Id.RIGHT_ARM]],
	4: [[Limb.Id.LEFT_LEG], [Limb.Id.RIGHT_LEG], [Limb.Id.LEFT_ARM], [Limb.Id.RIGHT_ARM]],
}

var players: Array[PlayerData] = []


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func player_count() -> int:
	return players.size()


func is_full() -> bool:
	return players.size() >= MAX_PLAYERS


func find_player(kind: PlayerData.DeviceKind, joy_id: int = -1) -> PlayerData:
	for p in players:
		if p.same_device(kind, joy_id):
			return p
	return null


## Bu cihazla bir oyuncu ekler. Cihaz zaten oyundaysa ya da yer yoksa null döner.
func join(kind: PlayerData.DeviceKind, joy_id: int = -1) -> PlayerData:
	if is_full() or find_player(kind, joy_id) != null:
		return null
	var p := PlayerData.new()
	p.device_kind = kind
	p.joy_id = joy_id if kind == PlayerData.DeviceKind.JOYPAD else -1
	players.append(p)
	_reassign()
	return p


func leave(player: PlayerData) -> void:
	if players.has(player):
		players.erase(player)
		_reassign()


func clear() -> void:
	players.clear()
	_reassign()


## Bu uzvu yöneten oyuncu, yoksa null.
func owner_of(limb: Limb.Id) -> PlayerData:
	for p in players:
		if p.limbs.has(limb):
			return p
	return null


## Birden fazla uzvu olan oyuncunun sıradaki uzva (kolda sıradaki uzuv çiftine) geçmesi.
func cycle_active_limb(player: PlayerData, step: int = 1) -> void:
	if player.limbs.size() > step:
		player.active_limb_slot = (player.active_limb_slot + step) % player.limbs.size()
		players_changed.emit()


func _reassign() -> void:
	for i in players.size():
		var p := players[i]
		p.index = i
		p.limbs.clear()
		p.active_limb_slot = 0
		if players.size() > 0:
			for limb in LIMB_LAYOUTS[players.size()][i]:
				p.limbs.append(limb)
	players_changed.emit()


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		return
	var p := find_player(PlayerData.DeviceKind.JOYPAD, device)
	if p != null:
		leave(p)
