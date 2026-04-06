class_name CardData
extends Resource

## Card Data Definition - Static properties of a card

@export var card_id: String = ""
@export var card_name: String = ""
@export var description: String = ""

@export var qi_cost: int = 1:
	set(value):
		qi_cost = clamp(value, 0, 4)

@export var element: Element.Type = Element.Type.NONE

enum Category {
	TRADITIONAL,
	SHAMANIC
}
@export var category: Category = Category.TRADITIONAL

enum Type {
	ATTACK,
	DEFENSE,
	UTILITY,
	SPECIAL
}
@export var card_type: Type = Type.ATTACK

@export var base_value: int = 0
@export var is_exhaustible: bool = false
@export var targets_enemy: bool = true
@export var requires_target: bool = true
@export var special_effects: Array = []

# Card effects (new effect system)
var effects = []
var combo_effects = []

enum Rarity {
	BASIC,
	COMMON,
	UNCOMMON,
	RARE,
	LEGENDARY
}
@export var rarity: Rarity = Rarity.COMMON
@export var is_unlocked: bool = true
@export var unlock_requirement: String = ""


func get_element_color() -> Color:
	return Element.get_color(element)


func get_element_name() -> String:
	return Element.get_element_name(element)


func get_category_name() -> String:
	match category:
		Category.TRADITIONAL: return "Traditional"
		Category.SHAMANIC: return "Shamanic"
		_: return "Unknown"


func get_type_name() -> String:
	match card_type:
		Type.ATTACK: return "Attack"
		Type.DEFENSE: return "Defense"
		Type.UTILITY: return "Utility"
		Type.SPECIAL: return "Special"
		_: return "Unknown"


func get_rarity_name() -> String:
	match rarity:
		Rarity.BASIC: return "Basic"
		Rarity.COMMON: return "Common"
		Rarity.UNCOMMON: return "Uncommon"
		Rarity.RARE: return "Rare"
		Rarity.LEGENDARY: return "Legendary"
		_: return "Unknown"


func validate() -> bool:
	if card_id.is_empty():
		push_error("CardData: card_id is empty")
		return false
	
	if card_name.is_empty():
		push_error("CardData: card_name is empty for card_id: %s" % card_id)
		return false
	
	if qi_cost < 0 or qi_cost > 4:
		push_error("CardData: invalid qi_cost %d for card_id: %s" % [qi_cost, card_id])
		return false
	
	return true


func _to_string() -> String:
	return "CardData[%s: %s (%s) cost:%d value:%d]" % [
		card_id,
		card_name,
		get_element_name(),
		qi_cost,
		base_value
	]


# Effect System Methods

## Add an effect to this card
func add_effect(effect: CardEffect) -> void:
	effects.append(effect)


## Add a combo effect to this card
func add_combo_effect(effect: CardEffect) -> void:
	combo_effects.append(effect)


## Get all base effects (clones for safe modification)
func get_effects() -> Array:
	var cloned = []
	for effect in effects:
		cloned.append(effect.clone())
	return cloned


## Get all combo effects
func get_combo_effects() -> Array:
	var cloned = []
	for effect in combo_effects:
		cloned.append(effect.clone())
	return cloned


## Clear all effects
func clear_effects() -> void:
	effects.clear()
	combo_effects.clear()


## Generate description from effects
func generate_description() -> String:
	if description.is_empty():
		var desc_parts = []
		for effect in effects:
			desc_parts.append(effect.get_description())
		return "；".join(desc_parts)
	return description
