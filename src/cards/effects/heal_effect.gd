class_name HealEffect
extends CardEffect

## Heal Effect - Restores health to target(s)

var overheal_to_shield: bool = false  # Convert excess healing to shield

func _init(p_target_type: TargetType = TargetType.SELF, p_heal: int = 0):
	super._init(EffectType.HEAL, p_target_type, p_heal)

func execute(context: BattleContext) -> bool:
	var heal = final_value if combo_applied else value
	
	match target_type:
		TargetType.SELF:
			if context.player:
				_apply_heal(context.player, heal)
				return true
			
		TargetType.ENEMY:
			if context.target_enemy and context.target_enemy.is_alive:
				_apply_heal(context.target_enemy, heal)
				return true
		
		TargetType.ALL_ENEMIES:
			var healed_any = false
			for enemy in context.enemies:
				if enemy.is_alive:
					_apply_heal(enemy, heal)
					healed_any = true
			return healed_any
			
		TargetType.RANDOM_ENEMY:
			var enemy = context.get_random_enemy()
			if enemy:
				_apply_heal(enemy, heal)
				return true
			
		TargetType.SELF_AND_ENEMY:
			var success = false
			if context.player:
				_apply_heal(context.player, heal)
				success = true
			if context.target_enemy and context.target_enemy.is_alive:
				_apply_heal(context.target_enemy, heal)
				success = true
			return success
	
	return false

func _apply_heal(target: CombatEntity, amount: int) -> void:
	if not target.has_method("heal"):
		return
	
	var actual_heal = target.heal(amount)
	
	# Convert overheal to shield if enabled
	if overheal_to_shield and target.has_method("add_shield"):
		var max_hp = target.get_max_health() if target.has_method("get_max_health") else 999
		var current_hp = target.get_health() if target.has_method("get_health") else 0
		var excess = amount - actual_heal
		if excess > 0:
			target.add_shield(excess)

func get_description() -> String:
	var desc = "恢复 %d 点生命" % (final_value if combo_applied else value)
	
	if overheal_to_shield:
		desc += " (溢出转为护盾)"
	
	match target_type:
		TargetType.ENEMY:
			desc = "使敌人" + desc
		TargetType.ALL_ENEMIES:
			desc = "使所有敌人" + desc
		TargetType.SELF_AND_ENEMY:
			desc = "使双方各" + desc
	
	if combo_applied and final_value != value:
		desc += " [连携: %d]" % final_value
	
	return desc

func clone() -> CardEffect:
	var cloned = HealEffect.new(target_type, value)
	cloned.overheal_to_shield = overheal_to_shield
	cloned.final_value = final_value
	cloned.combo_applied = combo_applied
	return cloned
