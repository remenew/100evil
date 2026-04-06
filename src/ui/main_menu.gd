class_name MainMenu
extends Control

## Main Menu - Game entry point with navigation options

signal start_game_pressed
signal deck_builder_pressed
signal settings_pressed
signal quit_pressed

# UI Elements
var title_label: Label
var start_button: Button
var deck_button: Button
var settings_button: Button
var quit_button: Button

# Styling
var button_size := Vector2(200, 50)
var button_spacing := 20
var title_font_size := 64
var button_font_size := 24

func _ready():
	setup_ui()
	apply_theme()
	_display_stats()

func _display_stats():
	# Get save manager from main
	var main = get_node_or_null("/root/Main")
	if main and main.save_manager:
		var stats = main.save_manager.get_stats()
		
		var stats_label = Label.new()
		stats_label.name = "StatsLabel"
		stats_label.text = "胜率: %d%%  胜利: %d  失败: %d" % [int(stats.win_rate * 100), stats.victories, stats.defeats]
		stats_label.position = Vector2(440, 550)
		stats_label.size = Vector2(400, 30)
		stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stats_label.add_theme_font_size_override("font_size", 16)
		stats_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		add_child(stats_label)

func setup_ui():
	set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Create background color
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.1, 0.12, 0.15)
	add_child(bg)
	
	# Create title
	title_label = Label.new()
	title_label.name = "TitleLabel"
	title_label.text = "百邪录"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.position = Vector2(540, 120)
	title_label.size = Vector2(200, 80)
	add_child(title_label)
	
	# Create subtitle
	var subtitle := Label.new()
	subtitle.name = "SubtitleLabel"
	subtitle.text = "Bai Xie Lu - Hundred Evils Chronicle"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.position = Vector2(440, 200)
	subtitle.size = Vector2(400, 30)
	subtitle.add_theme_font_size_override("font_size", 18)
	add_child(subtitle)
	
	# Create button container
	var container := VBoxContainer.new()
	container.name = "ButtonContainer"
	container.position = Vector2(540, 300)
	container.size = Vector2(200, 300)
	container.alignment = BoxContainer.ALIGNMENT_CENTER
	container.add_theme_constant_override("separation", button_spacing)
	add_child(container)
	
	# Start Game button
	start_button = Button.new()
	start_button.name = "StartButton"
	start_button.text = "开始游戏"
	start_button.custom_minimum_size = button_size
	start_button.pressed.connect(_on_start_pressed)
	container.add_child(start_button)
	
	# Deck Builder button
	deck_button = Button.new()
	deck_button.name = "DeckButton"
	deck_button.text = "卡组构建"
	deck_button.custom_minimum_size = button_size
	deck_button.pressed.connect(_on_deck_pressed)
	container.add_child(deck_button)
	
	# Settings button
	settings_button = Button.new()
	settings_button.name = "SettingsButton"
	settings_button.text = "设置"
	settings_button.custom_minimum_size = button_size
	settings_button.pressed.connect(_on_settings_pressed)
	container.add_child(settings_button)
	
	# Quit button
	quit_button = Button.new()
	quit_button.name = "QuitButton"
	quit_button.text = "退出游戏"
	quit_button.custom_minimum_size = button_size
	quit_button.pressed.connect(_on_quit_pressed)
	container.add_child(quit_button)

func apply_theme():
	# Title styling
	title_label.add_theme_font_size_override("font_size", title_font_size)
	title_label.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	
	# Button styling
	var button_style := StyleBoxFlat.new()
	button_style.bg_color = Color(0.2, 0.25, 0.3)
	button_style.border_width_bottom = 4
	button_style.border_color = Color(0.1, 0.15, 0.2)
	button_style.corner_radius_top_left = 8
	button_style.corner_radius_top_right = 8
	button_style.corner_radius_bottom_left = 8
	button_style.corner_radius_bottom_right = 8
	
	var button_hover := StyleBoxFlat.new()
	button_hover.bg_color = Color(0.3, 0.35, 0.4)
	button_hover.border_width_bottom = 4
	button_hover.border_color = Color(0.1, 0.15, 0.2)
	button_hover.corner_radius_top_left = 8
	button_hover.corner_radius_top_right = 8
	button_hover.corner_radius_bottom_left = 8
	button_hover.corner_radius_bottom_right = 8
	
	var button_pressed := StyleBoxFlat.new()
	button_pressed.bg_color = Color(0.15, 0.2, 0.25)
	button_pressed.border_width_bottom = 2
	button_pressed.border_color = Color(0.1, 0.15, 0.2)
	button_pressed.corner_radius_top_left = 8
	button_pressed.corner_radius_top_right = 8
	button_pressed.corner_radius_bottom_left = 8
	button_pressed.corner_radius_bottom_right = 8
	
	for button in [start_button, deck_button, settings_button, quit_button]:
		button.add_theme_font_size_override("font_size", button_font_size)
		button.add_theme_stylebox_override("normal", button_style.duplicate())
		button.add_theme_stylebox_override("hover", button_hover.duplicate())
		button.add_theme_stylebox_override("pressed", button_pressed.duplicate())
		button.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))

func _on_start_pressed():
	start_game_pressed.emit()

func _on_deck_pressed():
	deck_builder_pressed.emit()

func _on_settings_pressed():
	settings_pressed.emit()

func _on_quit_pressed():
	quit_pressed.emit()
