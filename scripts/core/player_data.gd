class_name PlayerData
extends RefCounted
## Oyuna katılmış bir oyuncu: hangi cihazla oynuyor ve hangi uzuvları yönetiyor.

enum DeviceKind { KEYBOARD_LEFT, KEYBOARD_RIGHT, JOYPAD }

const COLORS: Array[Color] = [
	Color("e8554e"), # kırmızı
	Color("3d8bfd"), # mavi
	Color("f2c14e"), # sarı
	Color("4cc38a"), # yeşil
]

## 0..3, katılma sırasına göre.
var index: int = 0
var device_kind: DeviceKind = DeviceKind.KEYBOARD_LEFT
## Sadece JOYPAD için: Godot'nun kol numarası.
var joy_id: int = -1
## Bu oyuncunun yönettiği uzuvlar. 4 kişide tek uzuv, daha az kişide birden fazla.
var limbs: Array[Limb.Id] = []
## Klavyede birden fazla uzuv varsa şu an hangisi kontrol ediliyor (limbs içindeki sıra).
var active_limb_slot: int = 0
## Kolun bağlantısı bölüm ortasında koptuysa false. Bu sırada uzuvları boşta kalır.
var connected: bool = true


func display_name() -> String:
	return "Oyuncu %d" % (index + 1)


func color() -> Color:
	return COLORS[index % COLORS.size()]


func device_name() -> String:
	match device_kind:
		DeviceKind.KEYBOARD_LEFT:
			return "Klavye (sol)"
		DeviceKind.KEYBOARD_RIGHT:
			return "Klavye (sağ)"
		_:
			return "Kol %d" % (joy_id + 1)


func is_joypad() -> bool:
	return device_kind == DeviceKind.JOYPAD


func same_device(kind: DeviceKind, p_joy_id: int) -> bool:
	if kind != device_kind:
		return false
	return kind != DeviceKind.JOYPAD or joy_id == p_joy_id
