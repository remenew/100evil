extends Node

## Card Database - Manages all card data definitions
## Autoload singleton - access via CardDatabase (autoload)

static var instance: CardDatabase = null
var _card_data: Dictionary = {}
var _is_loaded: bool = false

signal database_loaded


func _init():
	if instance == null:
		instance = self
		_load_card_data()
		_is_loaded = true


func is_loaded() -> bool:
	return _is_loaded


func _notification(what: int):
	if what == NOTIFICATION_PREDELETE:
		if instance == self:
			instance = null


func _load_card_data():
	_card_data.clear()
	
	# ========== MVP 20 Cards ==========
	
	# ========== 中医卡牌 (14张) ==========
	
	# --- 针灸 (4张) - Metal element ---
	_add_card(_create_damage_card(
		"acu_metal_1", "针灸·合谷穴", "面口合谷收",
		2, Element.Type.METAL, CardData.Rarity.BASIC,
		8, CardEffect.TargetType.ENEMY
	))
	
	_add_card(_create_damage_card(
		"acu_metal_2", "针灸·足三里", "肚腹三里留",
		2, Element.Type.METAL, CardData.Rarity.COMMON,
		10, CardEffect.TargetType.ENEMY
	))
	
	_add_card(_create_damage_card(
		"acu_metal_3", "针灸·委中穴", "腰背委中求",
		3, Element.Type.METAL, CardData.Rarity.UNCOMMON,
		15, CardEffect.TargetType.ENEMY
	))
	
	_add_card(_create_damage_card(
		"acu_metal_4", "针灸·列缺穴", "头项寻列缺",
		1, Element.Type.METAL, CardData.Rarity.COMMON,
		6, CardEffect.TargetType.ENEMY
	))
	
	# --- 汤药 (4张) - Water element ---
	_add_card(_create_damage_card(
		"med_water_1", "汤药·麻黄汤", "麻黄汤中用桂枝",
		2, Element.Type.WATER, CardData.Rarity.BASIC,
		6, CardEffect.TargetType.ENEMY
	))
	
	_add_card(_create_damage_card(
		"med_water_2", "汤药·桂枝汤", "桂枝芍药姜枣草",
		2, Element.Type.WATER, CardData.Rarity.COMMON,
		8, CardEffect.TargetType.ENEMY
	))
	
	_add_card(_create_heal_card(
		"med_water_3", "汤药·四逆汤", "回阳救逆",
		2, Element.Type.WATER, CardData.Rarity.UNCOMMON,
		12, CardEffect.TargetType.SELF
	))
	
	_add_card(_create_draw_card(
		"med_water_4", "汤药·桂枝加葛根汤", "解肌舒筋",
		1, Element.Type.WATER, CardData.Rarity.RARE,
		2
	))
	
	# --- 推拿 (3张) - Earth/Fire element ---
	_add_card(_create_shield_card(
		"massage_earth_1", "推拿·开天门", "疏风解表",
		1, Element.Type.EARTH, CardData.Rarity.BASIC,
		8
	))
	
	_add_card(_create_shield_card(
		"massage_earth_2", "推拿·捏脊", "调和阴阳",
		2, Element.Type.EARTH, CardData.Rarity.COMMON,
		12
	))
	
	_add_card(_create_heal_card(
		"massage_fire_1", "推拿·运八卦", "顺气化痰",
		2, Element.Type.FIRE, CardData.Rarity.UNCOMMON,
		10, CardEffect.TargetType.SELF
	))
	
	# --- 拔罐/刮痧 (3张) - Fire element ---
	_add_card(_create_damage_card(
		"fire_fire_1", "拔罐·走罐", "活血化瘀",
		2, Element.Type.FIRE, CardData.Rarity.BASIC,
		10, CardEffect.TargetType.ENEMY
	))
	
	_add_card(_create_damage_card(
		"fire_fire_2", "刮痧·背部", "疏通经络",
		3, Element.Type.FIRE, CardData.Rarity.COMMON,
		16, CardEffect.TargetType.ENEMY
	))
	
	_add_card(_create_shield_card(
		"fire_fire_3", "艾灸·关元", "温阳固脱",
		1, Element.Type.FIRE, CardData.Rarity.UNCOMMON,
		6
	))
	
	# --- 养生 (2张) - Wood element ---
	# 八段锦改为治疗卡，不再抽牌
	_add_card(_create_heal_card(
		"herb_wood_1", "养生·八段锦", "调理脾胃，恢复气血",
		1, Element.Type.WOOD, CardData.Rarity.COMMON,
		8  # 治疗8点生命
	))
	
	_add_card(_create_shield_card(
		"herb_wood_2", "养生·五禽戏", "导引吐纳",
		2, Element.Type.WOOD, CardData.Rarity.UNCOMMON,
		10
	))
	
	# ========== 巫术卡牌 (6张) ==========
	
	# --- 符咒 (3张) ---
	_add_card(_create_damage_card(
		"talisman_metal_1", "符咒·定身符", "符到病除",
		2, Element.Type.METAL, CardData.Rarity.UNCOMMON,
		5, CardEffect.TargetType.ENEMY
	))
	
	_add_card(_create_damage_card(
		"talisman_water_1", "符咒·镇煞符", "驱邪避凶",
		2, Element.Type.WATER, CardData.Rarity.RARE,
		12, CardEffect.TargetType.ENEMY
	))
	
	_add_card(_create_shield_card(
		"talisman_earth_1", "符咒·护体符", "金刚护体",
		2, Element.Type.EARTH, CardData.Rarity.UNCOMMON,
		15
	))
	
	# --- 祝由 (3张) ---
	_add_card(_create_damage_card(
		"zhuyou_fire_1", "祝由·血祭", "以血为引",
		0, Element.Type.FIRE, CardData.Rarity.RARE,
		20, CardEffect.TargetType.ENEMY
	))
	
	_add_card(_create_damage_card(
		"zhuyou_fire_2", "祝由·火符", "烈焰焚身",
		2, Element.Type.FIRE, CardData.Rarity.UNCOMMON,
		14, CardEffect.TargetType.ENEMY
	))
	
	_add_card(_create_draw_card(
		"zhuyou_wood_1", "祝由·通灵", "沟通阴阳",
		2, Element.Type.WOOD, CardData.Rarity.RARE,
		3
	))
	
	# --- 新增巫术抽牌卡 ---
	_add_card(_create_draw_card(
		"zhuyou_water_2", "叫魂", "召回游魂",
		1, Element.Type.WATER, CardData.Rarity.UNCOMMON,
		2  # 抽2张并打出
	))
	
	_add_card(_create_draw_card(
		"zhuyou_metal_2", "请神", "祭祀请神",
		2, Element.Type.METAL, CardData.Rarity.RARE,
		3  # 抽3张并打出
	))
	
	database_loaded.emit()
	print("CardDatabase: Loaded %d cards" % _card_data.size())


# ========== Card Factory Methods ==========

func _create_damage_card(
	card_id: String,
	card_name: String,
	desc: String,
	cost: int,
	elem: Element.Type,
	rarity: CardData.Rarity,
	damage: int,
	target: CardEffect.TargetType = CardEffect.TargetType.ENEMY
) -> CardData:
	var data = CardData.new()
	data.card_id = card_id
	data.card_name = card_name
	data.description = desc
	data.qi_cost = cost
	data.element = elem
	data.category = CardData.Category.TRADITIONAL
	data.card_type = CardData.Type.ATTACK
	data.base_value = damage
	data.rarity = rarity
	data.is_exhaustible = false
	data.is_unlocked = true
	data.targets_enemy = true
	data.requires_target = true
	
	# Add damage effect
	var effect = DamageEffect.new(target, damage)
	data.add_effect(effect)
	
	return data


func _create_heal_card(
	card_id: String,
	card_name: String,
	desc: String,
	cost: int,
	elem: Element.Type,
	rarity: CardData.Rarity,
	heal: int,
	target: CardEffect.TargetType = CardEffect.TargetType.SELF
) -> CardData:
	var data = CardData.new()
	data.card_id = card_id
	data.card_name = card_name
	data.description = desc
	data.qi_cost = cost
	data.element = elem
	data.category = CardData.Category.TRADITIONAL
	data.card_type = CardData.Type.UTILITY
	data.base_value = heal
	data.rarity = rarity
	data.is_exhaustible = false
	data.is_unlocked = true
	data.targets_enemy = false
	data.requires_target = false
	
	# Add heal effect
	var effect = HealEffect.new(target, heal)
	data.add_effect(effect)
	
	return data


func _create_shield_card(
	card_id: String,
	card_name: String,
	desc: String,
	cost: int,
	elem: Element.Type,
	rarity: CardData.Rarity,
	shield: int
) -> CardData:
	var data = CardData.new()
	data.card_id = card_id
	data.card_name = card_name
	data.description = desc
	data.qi_cost = cost
	data.element = elem
	data.category = CardData.Category.TRADITIONAL
	data.card_type = CardData.Type.DEFENSE
	data.base_value = shield
	data.rarity = rarity
	data.is_exhaustible = false
	data.is_unlocked = true
	data.targets_enemy = false
	data.requires_target = false
	
	# Add shield effect
	var effect = ShieldEffect.new(CardEffect.TargetType.SELF, shield)
	data.add_effect(effect)
	
	return data


func _create_draw_card(
	card_id: String,
	card_name: String,
	desc: String,
	cost: int,
	elem: Element.Type,
	rarity: CardData.Rarity,
	draw_count: int
) -> CardData:
	var data = CardData.new()
	data.card_id = card_id
	data.card_name = card_name
	data.description = desc
	data.qi_cost = cost
	data.element = elem
	data.category = CardData.Category.TRADITIONAL
	data.card_type = CardData.Type.UTILITY
	data.base_value = draw_count
	data.rarity = rarity
	data.is_exhaustible = false
	data.is_unlocked = true
	data.targets_enemy = false
	data.requires_target = false
	
	# Add draw effect
	var effect = DrawEffect.new(draw_count)
	data.add_effect(effect)
	
	return data


func _add_card(data: CardData):
	if data.validate():
		_card_data[data.card_id] = data
		if data.card_id == "zhuyou_water_2" or data.card_id == "zhuyou_metal_2":
			print("CardDatabase: Added draw card: %s (total: %d)" % [data.card_name, _card_data.size()])
	else:
		push_error("CardDatabase: Failed to validate card: %s" % data.card_id)


func get_card(card_id: String) -> CardData:
	return _card_data.get(card_id, null)


func has_card(card_id: String) -> bool:
	return _card_data.has(card_id)


func get_all_card_ids() -> Array:
	var ids = []
	for key in _card_data.keys():
		ids.append(key)
	return ids


func get_all_cards() -> Array:
	var cards = []
	for card in _card_data.values():
		cards.append(card)
	return cards


func get_cards_by_element(elem: Element.Type) -> Array:
	var result = []
	for card in _card_data.values():
		if card.element == elem:
			result.append(card)
	return result


func get_cards_by_category(category: CardData.Category) -> Array:
	var result = []
	for card in _card_data.values():
		if card.category == category:
			result.append(card)
	return result


func get_cards_by_type(card_type: CardData.Type) -> Array:
	var result = []
	for card in _card_data.values():
		if card.card_type == card_type:
			result.append(card)
	return result


func get_cards_by_rarity(rarity: CardData.Rarity) -> Array:
	var result = []
	for card in _card_data.values():
		if card.rarity == rarity:
			result.append(card)
	return result


func get_starting_deck() -> Array:
	var deck = []
	var basic_ids = [
		"acu_metal_1",  # 针灸
		"med_water_1",  # 汤药
		"fire_fire_1",  # 拔罐
		"massage_earth_1",  # 推拿
		"herb_wood_1"   # 养生
	]
	
	for id in basic_ids:
		var card = get_card(id)
		if card:
			deck.append(card)
		else:
			push_warning("CardDatabase: Starting deck card not found: %s" % id)
	
	return deck


func get_card_count() -> int:
	return _card_data.size()
