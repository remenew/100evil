class_name MapNode
extends RefCounted

## Map Node - Represents a single node on the map

enum NodeType {
	START,      # 起点
	COMBAT,     # 普通战斗
	ELITE,      # 精英战斗
	BOSS,       # Boss战斗
	SHOP,       # 商店
	REST,       # 休息点
	EVENT,      # 随机事件
	TREASURE    # 宝箱
}

# Node properties
var node_id: String = ""
var node_type: NodeType = NodeType.COMBAT
var position: Vector2 = Vector2.ZERO
var connections = []  # Connected nodes (forward)
var prerequisites = []  # Required to unlock

# State
var is_unlocked: bool = false
var is_completed: bool = false
var is_current: bool = false

# Data for specific node types
var enemy_data: Dictionary = {}
var event_data: Dictionary = {}
var shop_data: Dictionary = {}

signal node_unlocked
signal node_completed
signal node_entered

func _init(p_id: String, p_type: NodeType, p_pos: Vector2 = Vector2.ZERO):
	node_id = p_id
	node_type = p_type
	position = p_pos

## Connect to another node (forward direction)
func connect_to(node: MapNode) -> void:
	if not connections.has(node):
		connections.append(node)
	if not node.prerequisites.has(self):
		node.prerequisites.append(self)

## Check if this node can be accessed
func can_access() -> bool:
	if is_unlocked:
		return true
	
	# Check if all prerequisites are completed
	for prereq in prerequisites:
		if not prereq.is_completed:
			return false
	
	return true

## Unlock this node
func unlock() -> void:
	if not is_unlocked and can_access():
		is_unlocked = true
		node_unlocked.emit()

## Complete this node
func complete() -> void:
	if not is_completed:
		is_completed = true
		
		# Unlock connected nodes
		for node in connections:
			node.unlock()
		
		node_completed.emit()

## Enter this node
func enter() -> void:
	is_current = true
	node_entered.emit()

## Leave this node
func leave() -> void:
	is_current = false

## Get display name for this node type
func get_type_name() -> String:
	match node_type:
		NodeType.START: return "起点"
		NodeType.COMBAT: return "战斗"
		NodeType.ELITE: return "精英"
		NodeType.BOSS: return "Boss"
		NodeType.SHOP: return "商店"
		NodeType.REST: return "休息"
		NodeType.EVENT: return "事件"
		NodeType.TREASURE: return "宝箱"
		_: return "未知"

## Get color for this node type
func get_type_color() -> Color:
	match node_type:
		NodeType.START: return Color(0.3, 0.7, 0.3)
		NodeType.COMBAT: return Color(0.8, 0.3, 0.3)
		NodeType.ELITE: return Color(0.9, 0.2, 0.5)
		NodeType.BOSS: return Color(0.9, 0.1, 0.1)
		NodeType.SHOP: return Color(0.3, 0.6, 0.9)
		NodeType.REST: return Color(0.3, 0.8, 0.3)
		NodeType.EVENT: return Color(0.8, 0.6, 0.2)
		NodeType.TREASURE: return Color(0.9, 0.8, 0.2)
		_: return Color.GRAY

## Get icon character for this node type
func get_type_icon() -> String:
	match node_type:
		NodeType.START: return "◎"
		NodeType.COMBAT: return "⚔"
		NodeType.ELITE: return "⚔+"
		NodeType.BOSS: return "☠"
		NodeType.SHOP: return "$"
		NodeType.REST: return "♨"
		NodeType.EVENT: return "?"
		NodeType.TREASURE: return "♦"
		_: return "○"

## Create enemy data for combat nodes
func generate_enemy_data() -> void:
	match node_type:
		NodeType.COMBAT:
			enemy_data = {
				"type": "normal",
				"count": 1 + randi() % 2
			}
		NodeType.ELITE:
			enemy_data = {
				"type": "elite",
				"count": 1
			}
		NodeType.BOSS:
			enemy_data = {
				"type": "boss",
				"count": 1
			}

## Serialization
func to_dict() -> Dictionary:
	return {
		"node_id": node_id,
		"node_type": node_type,
		"position": [position.x, position.y],
		"is_unlocked": is_unlocked,
		"is_completed": is_completed,
		"enemy_data": enemy_data,
		"event_data": event_data
	}

func from_dict(data: Dictionary) -> void:
	node_id = data.get("node_id", "")
	node_type = data.get("node_type", NodeType.COMBAT)
	var pos_array = data.get("position", [0, 0])
	position = Vector2(pos_array[0], pos_array[1])
	is_unlocked = data.get("is_unlocked", false)
	is_completed = data.get("is_completed", false)
	enemy_data = data.get("enemy_data", {})
	event_data = data.get("event_data", {})
