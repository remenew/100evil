class_name ApplyStatusEffect
extends CardEffect

## Apply Status Effect - Applies a status effect to target(s)

var status_string: String = ""

func _init(p_target_type: TargetType = TargetType.ENEMY, p_status_type: String = "", p_duration: int = 1):
	super._init(EffectType.APPLY_STATUS, p_target_type, 0)
	status_string = p_status_type
	duration = p_duration

func execute(context: BattleContext) -> bool:
	if status_string.is_empty():
		return false
	
	var status_type = _string_to_status_type(status_string)
	
	match target_type:
		TargetType.SELF:
			if context.player and context.player.has_method("apply_status"):
				context.player.apply_status(status_type, duration, value)
				return true
			
		TargetType.ENEMY:
			if context.target_enemy and context.target_enemy.is_alive:
				if context.target_enemy.has_method("apply_status"):
					context.target_enemy.apply_status(status_type, duration, value)
					return true
		
		TargetType.ALL_ENEMIES:
			var applied_any = false
			for enemy in context.enemies:
				if enemy.is_alive and enemy.has_method("apply_status"):
					enemy.apply_status(status_type, duration, value)
					applied_any = true
			return applied_any
			
		TargetType.RANDOM_ENEMY:
			var enemy = context.get_random_enemy()
			if enemy and enemy.has_method("apply_status"):
				enemy.apply_status(status_type, duration, value)
				return true
			
		TargetType.SELF_AND_ENEMY:
			var success = false
			if context.player and context.player.has_method("apply_status"):
				context.player.apply_status(status_type, duration, value)
				success = true
			if context.target_enemy and context.target_enemy.is_alive:
				if context.target_enemy.has_method("apply_status"):
					context.target_enemy.apply_status(status_type, duration, value)
					success = true
			return success
	
	return false

func get_description() -> String:
	var status_name = _get_status_name(status_string)
	var desc = "Apply [%s] (%d turns)" % [status_name, duration]
	
	match target_type:
		TargetType.SELF:
			desc = "Self: " + desc
		TargetType.ENEMY:
			desc = "Enemy: " + desc
		TargetType.ALL_ENEMIES:
			desc = "All Enemies: " + desc
		TargetType.RANDOM_ENEMY:
			desc = "Random Enemy: " + desc
		TargetType.SELF_AND_ENEMY:
			desc = "Both: " + desc
	
	return desc

func _string_to_status_type(status: String) -> int:
	match status.to_lower():
		"poison": return 0
		"burn": return 1
		"strength": return 2
		"weak": return 3
		"shield": return 4
		"vulnerable": return 5
		"defense_up": return 6
		"stun": return 7
		"freeze": return 8
		"regeneration": return 9
		"invulnerable": return 10
		"berserk": return 11
		_:
			return 0

func _get_status_name(status: String) -> String:
	match status.to_lower():
		"poison": return "Poison"
		"burn": return "Burn"
		"freeze": return "Freeze"
		"weak": return "Weak"
		"vulnerable": return "Vulnerable"
		"strength": return "Strength"
		"defense_up": return "Defense Up"
		"stun": return "Stun"
		"heal_over_time": return "Regen"
		_:
			return status

func clone() -> CardEffect:
	var cloned = ApplyStatusEffect.new(target_type, status_string, duration)
	cloned.value = value
	return cloned
