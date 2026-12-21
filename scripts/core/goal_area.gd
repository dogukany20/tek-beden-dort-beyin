class_name GoalArea
extends Area3D
## Hazır bitiş alanı: karakterin herhangi bir parçası içine girince bölüm biter.
## Kullanım: bölüme bir Area3D ekle, bu betiği ver, CollisionShape3D ekle.
## Kapı gibi başka bir koşulla bitecek bölümler bunu kullanmak zorunda değil;
## doğrudan LevelFlow.complete() çağırmak yeterli.

## Karakter parçaları fizik katmanı 2'de (TEAM.md > Karakter notları).
const CHARACTER_LAYER_MASK := 1 << 1


func _init() -> void:
	collision_mask = CHARACTER_LAYER_MASK
	monitorable = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _belongs_to_character(body):
		LevelFlow.complete()


func _belongs_to_character(node: Node) -> bool:
	while node != null:
		if node.is_in_group(InputRouter.CHARACTER_GROUP):
			return true
		node = node.get_parent()
	return false
