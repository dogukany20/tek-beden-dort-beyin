extends Node
## Oyuncuların katılması, ayrılması ve uzuvların oyunculara dağıtılması.
## Autoload adı: PlayerManager.

signal players_changed
## Yalnızca bölüm oyuncuyu farklı bir uzva veya uzuv çiftine geçirdiğinde yayınlanır.
signal automatic_limb_changed(player: PlayerData)
## Bölüm sırasında bir oyuncunun kolu koptu (hold_disconnected açıkken).
signal device_lost(player: PlayerData)
## Kopan kol geri bağlandı ya da başka bir cihaz o oyuncunun yerini aldı.
signal device_restored(player: PlayerData)

const MAX_PLAYERS := 4

## Kaç kişi varsa uzuvlar böyle paylaşılır. Her satır bir oyuncunun uzuvları.
## 2 kişide çapraz dağılım (plan önerisi): biri sağ bacak + sol kol, diğeri sol bacak + sağ kol.
## Satırda bacak önce: klavyede ilk aktif uzuv bacak olsun, oyun yürüyerek başlar.
## Satırların uzunluğu farklıysa (3 kişi) fazla uzuvlu satır önce kol kullanan oyuncuya verilir,
## çünkü kolda iki çubuk var ve iki uzvu aynı anda yönetebilir.
const LIMB_LAYOUTS := {
	1: [[Limb.Id.LEFT_LEG, Limb.Id.RIGHT_LEG, Limb.Id.LEFT_ARM, Limb.Id.RIGHT_ARM]],
	2: [[Limb.Id.RIGHT_LEG, Limb.Id.LEFT_ARM], [Limb.Id.LEFT_LEG, Limb.Id.RIGHT_ARM]],
	3: [[Limb.Id.LEFT_LEG], [Limb.Id.RIGHT_LEG], [Limb.Id.LEFT_ARM, Limb.Id.RIGHT_ARM]],
	4: [[Limb.Id.LEFT_LEG], [Limb.Id.RIGHT_LEG], [Limb.Id.LEFT_ARM], [Limb.Id.RIGHT_ARM]],
}

var players: Array[PlayerData] = []

## true iken (bölüm oynanırken) kolu kopan oyuncu çıkarılmaz, yeri tutulur ve
## device_lost yayınlanır. false iken (lobide) oyuncu oyundan çıkar.
var hold_disconnected := false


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


## Bölümler çağırır: her oyuncu, verilen uzuvlardan elindeki ilkine geçer.
## Ör. yataktan kalkarken focus_limbs([Limb.Id.LEFT_LEG, Limb.Id.RIGHT_LEG]),
## kapıda focus_limbs([Limb.Id.LEFT_ARM, Limb.Id.RIGHT_ARM]). Bu uzuvlardan hiçbiri
## olmayan oyuncu olduğu gibi kalır. Oyuncu sonra değiştir tuşuyla yine geçebilir.
func focus_limbs(wanted: Array) -> void:
	var changed: Array[PlayerData] = []
	for p in players:
		for i in p.limbs.size():
			if not wanted.has(p.limbs[i]):
				continue
			# Kolda uzuvlar ikişer ikişer yönetilir (0-1, 2-3).
			var slot := i - i % 2 if p.device_kind == PlayerData.DeviceKind.JOYPAD else i
			if p.active_limb_slot != slot:
				p.active_limb_slot = slot
				changed.append(p)
			break
	if not changed.is_empty():
		players_changed.emit()
		for player in changed:
			automatic_limb_changed.emit(player)


## Kolu kopmuş oyuncular.
func lost_players() -> Array[PlayerData]:
	var result: Array[PlayerData] = []
	for p in players:
		if not p.connected:
			result.append(p)
	return result


## Kolu kopmuş oyuncunun yerini başka bir cihaz alır (uzuvları aynı kalır).
## Cihaz zaten oyundaysa false döner.
func take_over(player: PlayerData, kind: PlayerData.DeviceKind, joy_id: int = -1) -> bool:
	if player.connected or find_player(kind, joy_id) != null:
		return false
	player.device_kind = kind
	player.joy_id = joy_id if kind == PlayerData.DeviceKind.JOYPAD else -1
	player.connected = true
	player.active_limb_slot = 0
	device_restored.emit(player)
	players_changed.emit()
	return true


## Lobiye dönerken kolu hâlâ kopuk olanları oyundan çıkarır.
func drop_lost_players() -> void:
	var before := players.size()
	players = players.filter(func(p: PlayerData): return p.connected)
	if players.size() != before:
		_reassign()


func _reassign() -> void:
	var count := players.size()
	for i in count:
		players[i].index = i
		players[i].limbs.clear()
		players[i].active_limb_slot = 0
	if count > 0:
		var rows: Array = LIMB_LAYOUTS[count]
		var row_order := range(count)
		var player_order := range(count)
		var sizes_differ := rows.any(func(r: Array): return r.size() != rows[0].size())
		if sizes_differ:
			# Uzun satır önce; eşitlikte tablo sırası. Oyuncularda kol kullananlar önce; eşitlikte katılma sırası.
			row_order.sort_custom(func(a: int, b: int) -> bool:
				if rows[a].size() != rows[b].size():
					return rows[a].size() > rows[b].size()
				return a < b)
			player_order.sort_custom(func(a: int, b: int) -> bool:
				if players[a].is_joypad() != players[b].is_joypad():
					return players[a].is_joypad()
				return a < b)
		for k in count:
			var p := players[player_order[k]]
			for limb in rows[row_order[k]]:
				p.limbs.append(limb)
	players_changed.emit()


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	var p := find_player(PlayerData.DeviceKind.JOYPAD, device)
	if p == null:
		return
	if connected:
		if not p.connected:
			p.connected = true
			device_restored.emit(p)
			players_changed.emit()
		return
	if hold_disconnected:
		p.connected = false
		device_lost.emit(p)
		players_changed.emit()
	else:
		leave(p)
