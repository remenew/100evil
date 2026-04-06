class_name StatusPanel
extends Control

## Status Panel - Shows player status (health, Qi, buffs/debuffs)

var player: Player = null

var health_bar: ProgressBar
var health_label: Label
var qi_bar: ProgressBar
var qi_label: Label
var shield_label: Label
var status_display: StatusDisplay

func _ready():
	setup_ui()

func setup_ui():
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(20, 20)
	size = Vector2(300, 180)
	
	var panel = Panel.new()
	panel.name = "Background"
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	
	# Player name
	var name_label = Label.new()
	name_label.name = "NameLabel"
	name_label.text = "医者"
	name_label.position = Vector2(10, 10)
	name_label.add_theme_font_size_override("font_size", 20)
	add_child(name_label)
	
	# Health section
	var health_title = Label.new()
	health_title.name = "HealthTitle"
	health_title.text = "生命"
	health_title.position = Vector2(10, 45)
	add_child(health_title)
	
	health_bar = ProgressBar.new()
	health_bar.name = "HealthBar"
	health_bar.position = Vector2(80, 45)
	health_bar.size = Vector2(200, 20)
	health_bar.max_value = 50
	health_bar.value = 50
	add_child(health_bar)
	
	health_label = Label.new()
	health_label.name = "HealthLabel"
	health_label.text = "50/50"
	health_label.position = Vector2(80, 67)
	health_label.size = Vector2(200, 20)
	health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(health_label)
	
	# Shield display
	shield_label = Label.new()
	shield_label.name = "ShieldLabel"
	shield_label.text = ""
	shield_label.position = Vector2(80, 82)
	shield_label.size = Vector2(200, 20)
	shield_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shield_label.add_theme_color_override("font_color", Color(0.3, 0.6, 1.0))
	add_child(shield_label)
	
	# Qi section
	var qi_title = Label.new()
	qi_title.name = "QiTitle"
	qi_title.text = "气血"
	qi_title.position = Vector2(10, 105)
	add_child(qi_title)
	
	qi_bar = ProgressBar.new()
	qi_bar.name = "QiBar"
	qi_bar.position = Vector2(80, 105)
	qi_bar.size = Vector2(200, 20)
	qi_bar.max_value = 3
	qi_bar.value = 3
	qi_bar.modulate = Color(0.9, 0.6, 0.2)  # Orange for Qi
	add_child(qi_bar)
	
	qi_label = Label.new()
	qi_label.name = "QiLabel"
	qi_label.text = "3/3"
	qi_label.position = Vector2(80, 127)
	qi_label.size = Vector2(200, 20)
	qi_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(qi_label)
	
	# Status effects display
	status_display = StatusDisplay.new()
	status_display.name = "StatusDisplay"
	status_display.position = Vector2(10, 150)
	status_display.size = Vector2(280, 40)
	add_child(status_display)

func set_player(new_player: Player):
	if player:
		player.health_changed.disconnect(_on_health_changed)
		if player.has_signal("qi_changed"):
			player.qi_changed.disconnect(_on_qi_changed)
		player.shield_changed.disconnect(_on_shield_changed)
		player.status_effect_applied.disconnect(_on_status_changed)
		player.status_effect_removed.disconnect(_on_status_changed)
	
	player = new_player
	
	if player:
		player.health_changed.connect(_on_health_changed)
		if player.has_signal("qi_changed"):
			player.qi_changed.connect(_on_qi_changed)
		player.shield_changed.connect(_on_shield_changed)
		player.status_effect_applied.connect(_on_status_changed)
		player.status_effect_removed.connect(_on_status_changed)
		status_display.bind_to_entity(player)
	
	update_display()

func update_display():
	if not player:
		visible = false
		return
	
	visible = true
	
	# Update health
	health_bar.max_value = player.max_health
	health_bar.value = player.current_health
	health_label.text = str(player.current_health) + "/" + str(player.max_health)
	
	# Update Qi
	if player.has_method("get_max_qi") and player.has_method("get_current_qi"):
		qi_bar.max_value = player.get_max_qi()
		qi_bar.value = player.get_current_qi()
		qi_label.text = str(player.get_current_qi()) + "/" + str(player.get_max_qi())
	else:
		# Direct access to variables
		qi_bar.max_value = player.max_qi
		qi_bar.value = player.current_qi
		qi_label.text = str(player.current_qi) + "/" + str(player.max_qi)
	
	# Update shield
	_update_shield_display()
	
	# Status display is updated automatically via signals

func _update_shield_display():
	if player and player.get_shield() > 0:
		shield_label.text = "护盾: %d" % player.get_shield()
	else:
		shield_label.text = ""

func _on_health_changed(current: int, maximum: int):
	health_bar.max_value = maximum
	health_bar.value = current
	health_label.text = str(current) + "/" + str(maximum)

func _on_qi_changed(current: int, maximum: int):
	qi_bar.max_value = maximum
	qi_bar.value = current
	qi_label.text = str(current) + "/" + str(maximum)

func _on_shield_changed(amount: int):
	_update_shield_display()

func _on_status_changed(effect: String, duration: int = 0):
	# Status display updates automatically via its own signals
	pass
