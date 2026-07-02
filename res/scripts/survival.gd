extends Node

# Survival mechanics system

class Hunger:
	var current: int
	var max: int

	func _init():
		current = 0
		max = 100

	func process_turn() -> int:
		current = min(current + 1, max)
		
		if current >= max:
			return 3  # Starving
		elif current >= max * 3 / 4:
			return 2  # Famished
		elif current >= max / 2:
			return 1  # Hungry
		else:
			return 0  # Satiated

	func consume(nutrition: int):
		current = max(current - nutrition, 0)

	func percentage() -> float:
		return float(current) / float(max)

	func get_level_name(level: int) -> String:
		match level:
			0: return "Satiated"
			1: return "Hungry"
			2: return "Famished"
			3: return "Starving"
			_: return "Unknown"

	func get_modifier(level: int) -> int:
		match level:
			0: return 0
			1: return -1
			2: return -2
			3: return -4
			_: return 0

enum HungerLevel {
	SATIATED = 0,
	HUNGRY = 1,
	FAMISHED = 2,
	STARVING = 3
}

class Thirst:
	var current: int
	var max: int

	func _init():
		current = 0
		max = 100

	func process_turn() -> int:
		current = min(current + 2, max)  # Thirst increases faster
		
		if current >= max:
			return 3  # Dehydrated
		elif current >= max * 3 / 4:
			return 2  # Parched
		elif current >= max / 2:
			return 1  # Thirsty
		else:
			return 0  # Hydrated

	func consume(hydration: int):
		current = max(current - hydration, 0)

	func percentage() -> float:
		return float(current) / float(max)

	func get_level_name(level: int) -> String:
		match level:
			0: return "Hydrated"
			1: return "Thirsty"
			2: return "Parched"
			3: return "Dehydrated"
			_: return "Unknown"

	func get_modifier(level: int) -> int:
		match level:
			0: return 0
			1: return -1
			2: return -2
			3: return -4
			_: return 0

enum ThirstLevel {
	HYDRATED = 0,
	THIRSTY = 1,
	PARCHED = 2,
	DEHYDRATED = 3
}

class Fatigue:
	var current: int
	var max: int

	func _init():
		current = 0
		max = 100

	func process_turn() -> int:
		current = min(current + 1, max)
		
		if current >= max:
			return 3  # Exhausted
		elif current >= max * 3 / 4:
			return 2  # Weary
		elif current >= max / 2:
			return 1  # Tired
		else:
			return 0  # Rested

	func rest(hours: int):
		var recovery = hours * 10
		current = max(current - recovery, 0)

	func percentage() -> float:
		return float(current) / float(max)

	func get_level_name(level: int) -> String:
		match level:
			0: return "Rested"
			1: return "Tired"
			2: return "Weary"
			3: return "Exhausted"
			_: return "Unknown"

	func get_modifier(level: int) -> int:
		match level:
			0: return 0
			1: return -1
			2: return -2
			3: return -4
			_: return 0

enum FatigueLevel {
	RESTED = 0,
	TIRED = 1,
	WEARY = 2,
	EXHAUSTED = 3
}

class Survival:
	var hunger: Hunger
	var thirst: Thirst
	var fatigue: Fatigue

	func _init():
		hunger = Hunger.new()
		thirst = Thirst.new()
		fatigue = Fatigue.new()

	func process_turn() -> Dictionary:
		var hunger_level = hunger.process_turn()
		var thirst_level = thirst.process_turn()
		var fatigue_level = fatigue.process_turn()
		
		return {
			"hunger_penalty": hunger_level,
			"thirst_penalty": thirst_level,
			"fatigue_penalty": fatigue_level
		}

	func eat(nutrition: int):
		hunger.consume(nutrition)

	func drink(hydration: int):
		thirst.consume(hydration)

	func rest(hours: int):
		fatigue.rest(hours)

	func total_modifier() -> int:
		return hunger.get_modifier(hunger.process_turn()) + \
		       thirst.get_modifier(thirst.process_turn()) + \
		       fatigue.get_modifier(fatigue.process_turn())

	func is_critical() -> bool:
		var effects = process_turn()
		return effects.hunger_penalty == HungerLevel.STARVING or \
		       effects.thirst_penalty == ThirstLevel.DEHYDRATED or \
		       effects.fatigue_penalty == FatigueLevel.EXHAUSTED
