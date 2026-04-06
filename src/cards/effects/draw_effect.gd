class_name DrawEffect
extends CardEffect

## Draw Effect - Draw cards from deck

func _init(p_count: int = 1):
	super._init(EffectType.DRAW, TargetType.SELF, p_count)

func execute(context: BattleContext) -> bool:
	print("DrawEffect: execute called, value=%d" % value)
	
	if not context.deck_manager:
		print("DrawEffect: No deck manager!")
		return false
	
	var count = final_value if combo_applied else value
	print("DrawEffect: Drawing %d cards" % count)
	
	# Draw cards
	var drawn_cards = context.deck_manager.draw_cards(count)
	print("DrawEffect: Drew %d cards" % drawn_cards.size())
	
	# Auto-play drawn cards (without consuming Qi)
	for card in drawn_cards:
		if card and card.data:
			print("DrawEffect: Auto-playing drawn card: %s (no Qi cost)" % card.get_name())
			_execute_card_effects(card, context)
	
	return true

## Execute card effects without consuming Qi
func _execute_card_effects(card: CardInstance, context: BattleContext) -> void:
	if not card or not card.data:
		return
	
	# Execute all effects on the card
	for effect in card.data.effects:
		if effect.effect_type == EffectType.DRAW:
			# Skip nested draw effects to avoid infinite recursion
			continue
		
		# Clone effect and execute
		var cloned_effect = effect.clone()
		cloned_effect.execute(context)

func get_description() -> String:
	var desc = "抽 %d 张牌并直接打出" % (final_value if combo_applied else value)
	
	if combo_applied and final_value != value:
		desc += " [连携: %d]" % final_value
	
	return desc

func clone() -> CardEffect:
	var cloned = DrawEffect.new(value)
	cloned.final_value = final_value
	cloned.combo_applied = combo_applied
	return cloned
