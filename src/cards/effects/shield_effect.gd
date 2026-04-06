class_name ShieldEffect
extends CardEffect

## Shield Effect - Grants shield to target(s)
## Shield absorbs damage before health

func _init(p_target_type: TargetType = TargetType.SELF, p_shield: int = 0):
	super._init(EffectType.SHIELD, p_target_type, p_shield)

func execute(context: BattleContext) -> bool:
	var shield = final_value if combo_applied else value
	
	match target_type:
		TargetType.SELF:
			if context.player:
				context.player.add_shield(shield)
				return true
			
		TargetType.ENEMY:
			if context.target_enemy and context.target_enemy.is_alive:
				context.target_enemy.add_shield(shield)
				return true
		
		TargetType.ALL_ENEMIES:
			var shielded_any = false
			for enemy in context.enemies:
				if enemy.is_alive:
					enemy.add_shield(shield)
					shielded_any = true
			return shielded_any
			
		TargetType.RANDOM_ENEMY:
			var enemy = context.get_random_enemy()
			if enemy:
				enemy.add_shield(shield)
				return true
			
		TargetType.SELF_AND_ENEMY:
			var success = false
			if context.player:
				context.player.add_shield(shield)
				success = true
			if context.target_enemy and context.target_enemy.is_alive:
				context.target_enemy.add_shield(shield)
				success = true
			return success
	
	return false

func get_description() -> String:
	var desc = "获得 %d 点护盾" % (final_value if combo_applied else value)
	
	match target_type:
		TargetType.ENEMY:
			desc = "使敌人" + desc
		TargetType.ALL_ENEMIES:
			desc = "使所有敌人" + desc
		TargetType.RANDOM_ENEMY:
			desc = "使随机敌人" + desc
		TargetType.SELF_AND_ENEMY:
			desc = "使双方各" + desc
	
	if combo_applied and final_value != value:
		desc += " [连携: %d]" % final_value
	
	return desc

func clone() -> CardEffect:
	var cloned = ShieldEffect.new(target_type, value)
	cloned.final_value = final_value
	cloned.combo_applied = combo_applied
	return cloned
