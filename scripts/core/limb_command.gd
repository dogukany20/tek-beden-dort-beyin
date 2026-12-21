class_name LimbCommand
extends RefCounted
## Bir uzva bir fizik adımında giden komut. InputRouter üretir,
## karakterin set_limb_command(cmd) fonksiyonu alır.
## Ayrıntı: TEAM.md > Teknik sözleşme.

## Hangi uzuv.
var limb: Limb.Id = Limb.Id.LEFT_LEG

## Yön, her eksen -1..1, uzunluğu en fazla 1. Kameraya göre.
## Godot'nun Input.get_vector kuralı: sağ +x, yukarı -y.
var aim: Vector2 = Vector2.ZERO

## İşlev tuşu basılı mı. Kollarda: tut. Bacaklarda: bırakınca it.
var action: bool = false


func _init(p_limb: Limb.Id = Limb.Id.LEFT_LEG, p_aim: Vector2 = Vector2.ZERO, p_action: bool = false) -> void:
	limb = p_limb
	aim = p_aim.limit_length(1.0)
	action = p_action


## Uzvu kimse yönetmiyorsa gönderilen boş komut.
static func idle(p_limb: Limb.Id) -> LimbCommand:
	return LimbCommand.new(p_limb)


func _to_string() -> String:
	return "LimbCommand(%s, aim=%s, action=%s)" % [Limb.display_name(limb), aim, action]
