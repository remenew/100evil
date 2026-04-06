class_name CardEffect
extends RefCounted

## Card Effect Base Class
## All card effects inherit from this class

enum EffectType {
	DAMAGE,
	HEAL,
	SHIELD,
	DRAW,
	APPLY_STATUS,
	REMOVE_STATUS,
	MODIFY_NEXT,
	SPECIAL
}

enum TargetType {
	SELF,           # Player
	ENEMY,          # Selected enemy
	ALL_ENEMIES,    # All enemies
	RANDOM_ENEMY,   # Random enemy
	SELF_AND_ENEMY  # Both player and enemy
}

# Effect properties
var effect_type: EffectType
var target_type: TargetType
var value: int = 0              # Base value (damage amount, heal amount, etc.)
var duration: int = 0           # For status effects (0 = instant)
var status_type: String = ""    # For status effects
var modifier: float = 1.0       # For percentage modifiers

# Combo modifications
var combo_applied: bool = false
var final_value: int = 0        # Value after combo bonuses

func _init(p_effect_type: EffectType, p_target_type: TargetType, p_value: int = 0):
	effect_type = p_effect_type
	target_type = p_target_type
	value = p_value
	final_value = p_value

## Apply combo multiplier to this effect
func apply_combo(multiplier: float) -> void:
	if effect_type in [EffectType.DAMAGE, EffectType.HEAL, EffectType.SHIELD]:
		final_value = int(value * multiplier)
	combo_applied = true

## Reset combo modifications
func reset_combo() -> void:
	final_value = value
	combo_applied = false

## Execute this effect in the given context
## Returns true if execution was successful
func execute(context: BattleContext) -> bool:
	push_error("CardEffect.execute() must be overridden by subclass")
	return false

## Get the target entity based on target_type
func get_target(context: BattleContext) -> CombatEntity:
	match target_type:
		TargetType.SELF:
			return context.player
		TargetType.ENEMY:
			return context.target_enemy
		TargetType.ALL_ENEMIES:
			return context.target_enemy  # Handled specially in subclasses
		TargetType.RANDOM_ENEMY:
			if context.enemies.size() > 0:
				return context.enemies[randi() % context.enemies.size()]
			return null
		TargetType.SELF_AND_ENEMY:
			return context.target_enemy  # Handled specially
		_:
			return null

## Get description of this effect for UI
func get_description() -> String:
	return "Base effect"

## Clone this effect
func clone() -> CardEffect:
	var cloned = CardEffect.new(effect_type, target_type, value)
	cloned.duration = duration
	cloned.status_type = status_type
	cloned.modifier = modifier
	return cloned
