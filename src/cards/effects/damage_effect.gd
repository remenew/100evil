class_name DamageEffect
extends CardEffect

## Damage Effect - Deals damage to target(s)

var defense_penetration: float = 0.0  # Percentage of defense to ignore (0.0-1.0)

func _init(p_target_type: TargetType = TargetType.ENEMY, p_damage: int = 0):
	super._init(EffectType.DAMAGE, p_target_type, p_damage)

func execute(context: BattleContext) -> bool:
	var damage = final_value if combo_applied else value
	
	match target_type:
		TargetType.SELF:
			if context.player:
				context.player.take_damage(damage)
				return true
			
		TargetType.ENEMY:
			if context.target_enemy and context.target_enemy.is_alive:
				_apply_damage(context.target_enemy, damage)
				return true
		
		TargetType.ALL_ENEMIES:
			var hit_any = false
			for enemy in context.enemies:
				if enemy.is_alive:
					_apply_damage(enemy, damage)
					hit_any = true
			return hit_any
			
		TargetType.RANDOM_ENEMY:
			var enemy = context.get_random_enemy()
			if enemy:
				_apply_damage(enemy, damage)
				return true
			
		TargetType.SELF_AND_ENEMY:
			var success = false
			if context.player:
				context.player.take_damage(damage)
				success = true
			if context.target_enemy and context.target_enemy.is_alive:
				_apply_damage(context.target_enemy, damage)
				success = true
			return success
	
	return false

func _apply_damage(target: CombatEntity, damage: int) -> void:
	var final_damage = damage
	
	# Apply defense penetration if any
	if defense_penetration > 0.0 and target.has_method("get_defense"):
		var defense = target.get_defense()
		var ignored_defense = int(defense * defense_penetration)
		final_damage = max(damage - (defense - ignored_defense), 1)  # Minimum 1 damage
	
	target.take_damage(final_damage, null)

func get_description() -> String:
	var desc = "造成 %d 点伤害" % (final_value if combo_applied else value)
	
	if defense_penetration > 0.0:
		desc += " (无视 %d%% 防御)" % int(defense_penetration * 100)
	
	match target_type:
		TargetType.SELF:
			desc = "对自己" + desc
		TargetType.ALL_ENEMIES:
			desc = "对所有敌人" + desc
		TargetType.RANDOM_ENEMY:
			desc = "对随机敌人" + desc
		TargetType.SELF_AND_ENEMY:
			desc = "对敌人和自己各" + desc
	
	if combo_applied and final_value != value:
		desc += " [连携: %d]" % final_value
	
	return desc

func clone() -> CardEffect:
	var cloned = DamageEffect.new(target_type, value)
	cloned.defense_penetration = defense_penetration
	cloned.final_value = final_value
	cloned.combo_applied = combo_applied
	return cloned
