// PROTOTYPE - NOT FOR PRODUCTION
// Question: Does Qi Resource + Element Combo create strategic depth and satisfaction?
// Date: 2025-04-04

extends Node2D

# Core Systems (Hardcoded for prototype)
var current_qi: int = 3
var max_qi: int = 3
var player_health: int = 50
var enemy_health: int = 30
var turn_count: int = 0

# Combo System
enum Element { METAL, WOOD, WATER, FIRE, EARTH, NONE }
var combo_chain: Array[Element] = []
var combo_bonus: float = 1.0

# Generating Cycle: Metal->Water->Wood->Fire->Earth->Metal
const GENERATING = {
	Element.METAL: Element.WATER,
	Element.WATER: Element.WOOD,
	Element.WOOD: Element.FIRE,
	Element.FIRE: Element.EARTH,
	Element.EARTH: Element.METAL
}

# UI References (set in _ready)
var qi_label: Label
var health_label: Label
var enemy_health_label: Label
var combo_label: Label
var turn_label: Label
var message_label: Label
var card_buttons: Array[Button] = []
var end_turn_button: Button

# Cards Data (Hardcoded)
var cards = [
	{"name": "金针", "element": Element.METAL, "cost": 1, "damage": 8, "color": Color.SILVER},
	{"name": "汤药", "element": Element.WATER, "cost": 1, "damage": 6, "color": Color.BLUE},
	{"name": "草药", "element": Element.WOOD, "cost": 2, "damage": 12, "color": Color.GREEN},
	{"name": "火罐", "element": Element.FIRE, "cost": 2, "damage": 10, "color": Color.RED},
	{"name": "土灸", "element": Element.EARTH, "cost": 1, "damage": 7, "color": Color.ORANGE}
]

func _ready():
	setup_ui()
	update_ui()
	show_message("战斗开始！打出卡牌触发连携！")

func setup_ui():
	# Background
	var bg = ColorRect.new()
	bg.color = Color(0.1, 0.1, 0.15)
	bg.size = Vector2(1280, 720)
	add_child(bg)
	
	# Title
	var title = Label.new()
	title.text = "五行连携战斗原型"
	title.position = Vector2(540, 20)
	title.add_theme_font_size_override("font_size", 24)
	add_child(title)
	
	# Stats Panel
	var stats_panel = Panel.new()
	stats_panel.position = Vector2(20, 60)
	stats_panel.size = Vector2(300, 150)
	add_child(stats_panel)
	
	qi_label = Label.new()
	qi_label.position = Vector2(30, 70)
	qi_label.add_theme_font_size_override("font_size", 20)
	add_child(qi_label)
	
	health_label = Label.new()
	health_label.position = Vector2(30, 100)
	health_label.add_theme_font_size_override("font_size", 20)
	add_child(health_label)
	
	enemy_health_label = Label.new()
	enemy_health_label.position = Vector2(30, 130)
	enemy_health_label.add_theme_font_size_override("font_size", 20)
	add_child(enemy_health_label)
	
	turn_label = Label.new()
	turn_label.position = Vector2(30, 160)
	turn_label.add_theme_font_size_override("font_size", 16)
	add_child(turn_label)
	
	# Combo Display
	var combo_panel = Panel.new()
	combo_panel.position = Vector2(400, 60)
	combo_panel.size = Vector2(480, 80)
	add_child(combo_panel)
	
	var combo_title = Label.new()
	combo_title.text = "连携链"
	combo_title.position = Vector2(410, 70)
	combo_title.add_theme_font_size_override("font_size", 16)
	add_child(combo_title)
	
	combo_label = Label.new()
	combo_label.position = Vector2(410, 95)
	combo_label.add_theme_font_size_override("font_size", 18)
	add_child(combo_label)
	
	# Cards Panel
	var cards_title = Label.new()
	cards_title.text = "手牌 (点击打出)"
	cards_title.position = Vector2(540, 200)
	cards_title.add_theme_font_size_override("font_size", 18)
	add_child(cards_title)
	
	# Create Card Buttons
	for i in range(cards.size()):
		var card = cards[i]
		var btn = Button.new()
		btn.text = "%s\n%s 消耗:%d 伤害:%d" % [card.name, get_element_name(card.element), card.cost, card.damage]
		btn.position = Vector2(200 + i * 180, 250)
		btn.size = Vector2(160, 100)
		btn.modulate = card.color
		btn.add_theme_font_size_override("font_size", 14)
		btn.pressed.connect(_on_card_pressed.bind(i))
		add_child(btn)
		card_buttons.append(btn)
	
	# End Turn Button
	end_turn_button = Button.new()
	end_turn_button.text = "结束回合"
	end_turn_button.position = Vector2(580, 400)
	end_turn_button.size = Vector2(120, 50)
	end_turn_button.add_theme_font_size_override("font_size", 18)
	end_turn_button.pressed.connect(_on_end_turn_pressed)
	add_child(end_turn_button)
	
	# Message Label
	message_label = Label.new()
	message_label.position = Vector2(400, 500)
	message_label.size = Vector2(480, 100)
	message_label.add_theme_font_size_override("font_size", 16)
	add_child(message_label)
	
	# Instructions
	var instructions = Label.new()
	instructions.text = "规则: 金→水→木→火→土 相生连携 +50%伤害\n相同五行或跳过连携会重置连携链"
	instructions.position = Vector2(400, 600)
	instructions.add_theme_font_size_override("font_size", 14)
	add_child(instructions)

func update_ui():
	qi_label.text = "气血: %d/%d" % [current_qi, max_qi]
	health_label.text = "生命值: %d" % player_health
	enemy_health_label.text = "敌人生命: %d" % enemy_health
	turn_label.text = "回合: %d" % turn_count
	
	# Update combo display
	if combo_chain.size() == 0:
		combo_label.text = "无连携"
	else:
		var chain_text = ""
		for elem in combo_chain:
			chain_text += get_element_name(elem) + " → "
		chain_text = chain_text.left(chain_text.length() - 4)  # Remove last arrow
		combo_label.text = "%s (加成: %.0f%%)" % [chain_text, (combo_bonus - 1.0) * 100]
	
	# Update card buttons
	for i in range(card_buttons.size()):
		var card = cards[i]
		var btn = card_buttons[i]
		if current_qi < card.cost:
			btn.modulate = card.color.darkened(0.5)
			btn.disabled = true
		else:
			btn.modulate = card.color
			btn.disabled = false

func _on_card_pressed(card_index: int):
	var card = cards[card_index]
	if current_qi < card.cost:
		show_message("气血不足！")
		return
	
	# Spend Qi
	current_qi -= card.cost
	
	# Calculate combo
	calculate_combo(card.element)
	
	# Calculate damage
	var damage = int(card.damage * combo_bonus)
	enemy_health -= damage
	
	# Add to combo chain
	combo_chain.append(card.element)
	
	# Show feedback
	var combo_msg = ""
	if combo_bonus > 1.0:
		combo_msg = " (连携+%.0f%%!)" % ((combo_bonus - 1.0) * 100)
	show_message("使用 %s，造成 %d 点伤害%s" % [card.name, damage, combo_msg])
	
	# Check win
	if enemy_health <= 0:
		show_message("战斗胜利！用时%d回合" % turn_count)
		enemy_health = 0
		end_turn_button.text = "重新开始"
		end_turn_button.pressed.disconnect(_on_end_turn_pressed)
		end_turn_button.pressed.connect(restart)
		_disable_all_cards()
		return
	
	update_ui()

func calculate_combo(new_element: Element):
	if combo_chain.size() == 0:
		combo_bonus = 1.0
		return
	
	var last_element = combo_chain[combo_chain.size() - 1]
	
	# Check generating relationship
	if GENERATING.has(last_element) and GENERATING[last_element] == new_element:
		# Generating combo!
		combo_bonus += 0.5
		show_message("相生连携！伤害+%.0f%%" % ((combo_bonus - 1.0) * 100))
	elif last_element == new_element:
		# Same element - reset combo
		combo_bonus = 1.0
		combo_chain.clear()
		show_message("相同五行，连携重置")
	else:
		# Different but not generating - keep chain but no bonus
		pass

func _on_end_turn_pressed():
	enemy_turn()

func enemy_turn():
	show_message("敌人回合...")
	await get_tree().create_timer(1.0).timeout
	
	# Simple enemy AI: always attack for 5 damage
	var damage = 5
	player_health -= damage
	show_message("敌人攻击，造成 %d 点伤害！" % damage)
	
	await get_tree().create_timer(0.5).timeout
	
	if player_health <= 0:
		player_health = 0
		show_message("战斗失败！")
		end_turn_button.text = "重新开始"
		end_turn_button.pressed.disconnect(_on_end_turn_pressed)
		end_turn_button.pressed.connect(restart)
		_disable_all_cards()
	else:
		# Start new player turn
		start_player_turn()

func start_player_turn():
	turn_count += 1
	current_qi = max_qi
	combo_chain.clear()
	combo_bonus = 1.0
	show_message("第 %d 回合开始！恢复 %d 点气血" % [turn_count, max_qi])
	update_ui()

func show_message(text: String):
	message_label.text = text
	print(text)  # Also print to console

func get_element_name(element: Element) -> String:
	match element:
		Element.METAL: return "金"
		Element.WOOD: return "木"
		Element.WATER: return "水"
		Element.FIRE: return "火"
		Element.EARTH: return "土"
		_: return "无"

func _disable_all_cards():
	for btn in card_buttons:
		btn.disabled = true

func restart():
	# Reset all values
	current_qi = 3
	max_qi = 3
	player_health = 50
	enemy_health = 30
	turn_count = 0
	combo_chain.clear()
	combo_bonus = 1.0
	
	# Reconnect button
	end_turn_button.text = "结束回合"
	end_turn_button.pressed.disconnect(restart)
	end_turn_button.pressed.connect(_on_end_turn_pressed)
	
	# Enable cards
	for btn in card_buttons:
		btn.disabled = false
	
	show_message("战斗重新开始！")
	update_ui()
