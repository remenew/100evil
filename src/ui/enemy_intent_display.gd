class_name EnemyIntentDisplay
extends Control

## Enemy Intent Display - Shows what an enemy will do next turn

var enemy: Enemy = null

var intent_icon: TextureRect
var intent_label: Label
var damage_label: Label
var background: Panel

enum IntentType {
	ATTACK,      # 攻击
	DEFEND,      # 防御
	BUFF,        # 增益
	DEBUFF,      # 减益
	SPECIAL      # 特殊
}

const ICON_SIZE := Vector2(40, 40)

func _ready():
	setup_ui()

func setup_ui():
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = Vector2(120, 60)
	
	# Background
	background = Panel.new()
	background.name = "Background"
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	
	# Intent icon (colored square for now)
	intent_icon = TextureRect.new()
	intent_icon.name = "IntentIcon"
	intent_icon.position = Vector2(5, 10)
	intent_icon.size = ICON_SIZE
	add_child(intent_icon)
	
	# Intent label
	intent_label = Label.new()
	intent_label.name = "IntentLabel"
	intent_label.position = Vector2(50, 5)
	intent_label.size = Vector2(65, 25)
	intent_label.add_theme_font_size_override("font_size", 14)
	add_child(intent_label)
	
	# Damage/Value label
	damage_label = Label.new()
	damage_label.name = "DamageLabel"
	damage_label.position = Vector2(50, 32)
	damage_label.size = Vector2(65, 20)
	damage_label.add_theme_font_size_override("font_size", 12)
	add_child(damage_label)

## Bind to an enemy
func bind_to_enemy(p_enemy: Enemy) -> void:
	if enemy:
		enemy.move_selected.disconnect(_on_move_selected)
		enemy.intent_shown.disconnect(_on_intent_shown)
	
	enemy = p_enemy
	
	if enemy:
		enemy.move_selected.connect(_on_move_selected)
		enemy.intent_shown.connect(_on_intent_shown)
		update_intent(enemy.get_next_move_preview())

## Update the intent display
func update_intent(intent: Dictionary) -> void:
	if intent.is_empty():
		hide()
		return
	
	show()
	
	var move_type = intent.get("type", "unknown")
	var description = intent.get("description", "Unknown")
	var damage = intent.get("damage", 0)
	var block = intent.get("block", 0)
	
	# Update icon color based on intent type
	_update_icon_color(move_type)
	
	# Update label
	match move_type:
		"attack":
			intent_label.text = "攻击"
			damage_label.text = "%d 伤害" % damage
			damage_label.add_theme_color_override("font_color", Color(0.9, 0.3, 0.3))
		
		"defend":
			intent_label.text = "防御"
			damage_label.text = "%d 护盾" % block
			damage_label.add_theme_color_override("font_color", Color(0.3, 0.6, 0.9))
		
		"buff":
			intent_label.text = "增益"
			damage_label.text = "强化"
			damage_label.add_theme_color_override("font_color", Color(0.3, 0.9, 0.3))
		
		"debuff":
			intent_label.text = "减益"
			damage_label.text = "削弱"
			damage_label.add_theme_color_override("font_color", Color(0.9, 0.3, 0.9))
		
		_:
			intent_label.text = "???"
			damage_label.text = ""
			damage_label.add_theme_color_override("font_color", Color.WHITE)

func _update_icon_color(move_type: String) -> void:
	var color: Color
	match move_type:
		"attack": color = Color(0.9, 0.2, 0.2, 0.8)
		"defend": color = Color(0.2, 0.5, 0.9, 0.8)
		"buff": color = Color(0.2, 0.8, 0.2, 0.8)
		"debuff": color = Color(0.8, 0.2, 0.8, 0.8)
		_: color = Color(0.5, 0.5, 0.5, 0.8)
	
	# Create a simple colored texture
	var image = Image.create(40, 40, false, Image.FORMAT_RGBA8)
	image.fill(color)
	var texture = ImageTexture.create_from_image(image)
	intent_icon.texture = texture

## Event handlers
func _on_move_selected(move: Dictionary) -> void:
	update_intent(move)

func _on_intent_shown(intent_desc: String) -> void:
	# Intent description updated
	pass
