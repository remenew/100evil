class_name EnemyDisplay
extends Control

## Enemy Display - Shows enemy information and intent

@export var enemy: Enemy

var health_bar: ProgressBar
var health_label: Label
var name_label: Label
var shield_label: Label
var status_display: StatusDisplay

func _ready():
	setup_ui()

func setup_ui():
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	size = Vector2(180, 160)
	
	var panel = Panel.new()
	panel.name = "Background"
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	
	# Name
	name_label = Label.new()
	name_label.name = "NameLabel"
	name_label.position = Vector2(10, 10)
	name_label.size = Vector2(160, 25)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 16)
	add_child(name_label)
	
	# Health bar
	health_bar = ProgressBar.new()
	health_bar.name = "HealthBar"
	health_bar.position = Vector2(10, 40)
	health_bar.size = Vector2(160, 20)
	health_bar.max_value = 100
	health_bar.value = 100
	add_child(health_bar)
	
	# Health text
	health_label = Label.new()
	health_label.name = "HealthLabel"
	health_label.position = Vector2(10, 62)
	health_label.size = Vector2(160, 20)
	health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(health_label)
	
	# Shield label
	shield_label = Label.new()
	shield_label.name = "ShieldLabel"
	shield_label.position = Vector2(10, 85)
	shield_label.size = Vector2(160, 20)
	shield_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shield_label.add_theme_color_override("font_color", Color(0.3, 0.6, 1.0))
	add_child(shield_label)
	
	# Status display
	status_display = StatusDisplay.new()
	status_display.name = "StatusDisplay"
	status_display.position = Vector2(10, 110)
	status_display.size = Vector2(160, 40)
	add_child(status_display)

func setup(p_enemy: Enemy) -> void:
	set_enemy(p_enemy)

func set_enemy(new_enemy: Enemy):
	if enemy:
		enemy.health_changed.disconnect(_on_health_changed)
		enemy.shield_changed.disconnect(_on_shield_changed)
		enemy.died.disconnect(_on_died)
	
	enemy = new_enemy
	
	if enemy:
		enemy.health_changed.connect(_on_health_changed)
		enemy.shield_changed.connect(_on_shield_changed)
		enemy.died.connect(_on_died)
		status_display.bind_to_entity(enemy)
	
	update_display()

func update_display():
	if not enemy:
		visible = false
		return
	
	visible = true
	visible = enemy.is_alive
	
	name_label.text = enemy.entity_name
	health_bar.max_value = enemy.max_health
	health_bar.value = enemy.current_health
	health_label.text = str(enemy.current_health) + "/" + str(enemy.max_health)
	_update_shield_display()

func _update_shield_display():
	if enemy and enemy.get_shield() > 0:
		shield_label.text = "护盾: %d" % enemy.get_shield()
	else:
		shield_label.text = ""

func _on_health_changed(current: int, maximum: int):
	health_bar.max_value = maximum
	health_bar.value = current
	health_label.text = str(current) + "/" + str(maximum)

func _on_shield_changed(_amount: int):
	_update_shield_display()

func _on_died():
	visible = false
