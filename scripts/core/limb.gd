class_name Limb
extends RefCounted
## Karakterin dört uzvu. Sayısal değerler sözleşmenin parçasıdır, değiştirmeyin.
## Ayrıntı: TEAM.md > Teknik sözleşme.

enum Id { LEFT_LEG = 0, RIGHT_LEG = 1, LEFT_ARM = 2, RIGHT_ARM = 3 }

const ALL: Array[Id] = [Id.LEFT_LEG, Id.RIGHT_LEG, Id.LEFT_ARM, Id.RIGHT_ARM]

const _NAMES := {
	Id.LEFT_LEG: "Sol bacak",
	Id.RIGHT_LEG: "Sağ bacak",
	Id.LEFT_ARM: "Sol kol",
	Id.RIGHT_ARM: "Sağ kol",
}


## Uzvun ekranda gösterilecek Türkçe adı.
static func display_name(limb: Id) -> String:
	return _NAMES.get(limb, "?")


static func is_arm(limb: Id) -> bool:
	return limb == Id.LEFT_ARM or limb == Id.RIGHT_ARM
