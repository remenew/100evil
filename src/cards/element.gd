class_name Element
extends RefCounted

## Element Enum and Utilities for Five Elements System

enum Type {
	NONE = -1,
	METAL = 0,
	WOOD = 1,
	WATER = 2,
	FIRE = 3,
	EARTH = 4
}

## Generating Cycle: Metal->Water->Wood->Fire->Earth->Metal
const GENERATING_CYCLE: Dictionary = {
	Type.METAL: Type.WATER,
	Type.WATER: Type.WOOD,
	Type.WOOD: Type.FIRE,
	Type.FIRE: Type.EARTH,
	Type.EARTH: Type.METAL
}

## Overcoming Cycle: Metal->Wood->Earth->Water->Fire->Metal
const OVERCOMING_CYCLE: Dictionary = {
	Type.METAL: Type.WOOD,
	Type.WOOD: Type.EARTH,
	Type.EARTH: Type.WATER,
	Type.WATER: Type.FIRE,
	Type.FIRE: Type.METAL
}

## Element Names
const NAMES: Dictionary = {
	Type.METAL: "Metal",
	Type.WOOD: "Wood",
	Type.WATER: "Water",
	Type.FIRE: "Fire",
	Type.EARTH: "Earth",
	Type.NONE: "None"
}

## Element Colors for UI
const COLORS: Dictionary = {
	Type.METAL: Color(0.85, 0.85, 0.9),
	Type.WOOD: Color(0.2, 0.7, 0.3),
	Type.WATER: Color(0.2, 0.5, 0.9),
	Type.FIRE: Color(0.9, 0.3, 0.2),
	Type.EARTH: Color(0.8, 0.6, 0.3),
	Type.NONE: Color(0.5, 0.5, 0.5)
}

## Element relationship types
enum Relationship {
	NONE,
	GENERATING,
	GENERATED_BY,
	OVERCOMING,
	OVERCOME_BY
}


static func get_generating(element: Type) -> Type:
	return GENERATING_CYCLE.get(element, Type.NONE)


static func get_overcoming(element: Type) -> Type:
	return OVERCOMING_CYCLE.get(element, Type.NONE)


static func get_relationship(from: Type, to: Type) -> Relationship:
	if from == Type.NONE or to == Type.NONE or from == to:
		return Relationship.NONE
	
	if get_generating(from) == to:
		return Relationship.GENERATING
	elif get_generating(to) == from:
		return Relationship.GENERATED_BY
	elif get_overcoming(from) == to:
		return Relationship.OVERCOMING
	elif get_overcoming(to) == from:
		return Relationship.OVERCOME_BY
	
	return Relationship.NONE


static func is_generating(from: Type, to: Type) -> bool:
	return get_relationship(from, to) == Relationship.GENERATING


static func is_overcoming(from: Type, to: Type) -> bool:
	return get_relationship(from, to) == Relationship.OVERCOMING


static func get_element_name(element: Type) -> String:
	return NAMES.get(element, "Unknown")


static func get_color(element: Type) -> Color:
	return COLORS.get(element, Color.GRAY)


static func get_all_elements() -> Array:
	return [Type.METAL, Type.WOOD, Type.WATER, Type.FIRE, Type.EARTH]
