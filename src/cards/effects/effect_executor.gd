class_name EffectExecutor
extends RefCounted

## Effect Executor - Executes card effects in battle context

## Execute a single effect
static func execute_effect(effect: CardEffect, context: BattleContext) -> bool:
	if effect == null or context == null:
		return false
	
	return effect.execute(context)


## Execute multiple effects in sequence
static func execute_effects(effects: Array, context: BattleContext) -> Dictionary:
	var results = {
		"success_count": 0,
		"fail_count": 0,
		"executed": []
	}
	
	for effect in effects:
		if execute_effect(effect, context):
			results.success_count += 1
			results.executed.append(effect)
		else:
			results.fail_count += 1
	
	return results


## Execute card effects with combo bonus
static func execute_card(card: CardData, context: BattleContext, combo_multiplier: float = 1.0) -> Dictionary:
	if card == null or context == null:
		return {"success": false, "error": "Invalid card or context"}
	
	# Get effects (cloned so we can modify them safely)
	var effects = card.get_effects()
	
	# Apply combo multiplier to effects
	if combo_multiplier > 1.0:
		for effect in effects:
			effect.apply_combo(combo_multiplier)
	
	# Execute effects
	var results = execute_effects(effects, context)
	
	return {
		"success": results.success_count > 0,
		"success_count": results.success_count,
		"fail_count": results.fail_count,
		"combo_multiplier": combo_multiplier
	}


## Preview what effects a card would have (without executing)
static func preview_card_effects(card: CardData, combo_multiplier: float = 1.0) -> Array:
	if card == null:
		return []
	
	var previews = []
	var effects = card.get_effects()
	
	for effect in effects:
		if combo_multiplier > 1.0:
			effect.apply_combo(combo_multiplier)
		previews.append(effect.get_description())
		effect.reset_combo()
	
	return previews


## Check if a card can be played in current context
static func can_play_card(card: CardData, context: BattleContext, current_qi: int) -> Dictionary:
	if card == null:
		return {"can_play": false, "reason": "Invalid card"}
	
	if context == null:
		return {"can_play": false, "reason": "Invalid context"}
	
	# Check Qi cost
	if current_qi < card.qi_cost:
		return {"can_play": false, "reason": "气血不足 (需要%d, 当前%d)" % [card.qi_cost, current_qi]}
	
	# Check if target required and available
	if card.requires_target:
		if card.targets_enemy and (context.target_enemy == null or not context.target_enemy.is_alive):
			# Try to find another target
			var alive_enemies = context.get_alive_enemies()
			if alive_enemies.size() == 0:
				return {"can_play": false, "reason": "没有可攻击的目标"}
	
	return {"can_play": true, "reason": ""}
