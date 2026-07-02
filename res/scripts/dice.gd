extends Node

# Dice rolling system

class Dice:
	var sides: int

	func _init(sides: int):
		self.sides = sides

	func roll(rng: RandomNumberGenerator) -> int:
		return rng.randi_range(1, sides)

	func roll_advantage(rng: RandomNumberGenerator) -> int:
		var r1 = roll(rng)
		var r2 = roll(rng)
		return max(r1, r2)

	func roll_disadvantage(rng: RandomNumberGenerator) -> int:
		var r1 = roll(rng)
		var r2 = roll(rng)
		return min(r1, r2)

class DiceRoll:
	var count: int
	var sides: int
	var modifier: int

	func _init(count: int, sides: int, modifier: int = 0):
		self.count = count
		self.sides = sides
		self.modifier = modifier

	static func parse(notation: String) -> DiceRoll:
		var notation_lower = notation.to_lower()
		
		# Handle "dN" shorthand for "1dN"
		if notation_lower.begins_with("d"):
			notation_lower = "1" + notation_lower
		
		var parts = notation_lower.split("d")
		if parts.size() != 2:
			push_error("Invalid dice notation: " + notation)
			return DiceRoll.new(1, 6, 0)
		
		var count = parts[0].to_int()
		
		# Split dice part from modifier
		var dice_parts = parts[1].split("+")
		if parts[1].find("-") > 0:
			dice_parts = parts[1].split("-")
		
		var sides = dice_parts[0].to_int()
		
		# Parse modifier
		var modifier = 0
		if notation_lower.find("+") > 0:
			var mod_str = notation_lower.split("+")[1]
			modifier = mod_str.to_int()
		elif notation_lower.find("-") > 0 and parts[1].find("-") > 0:
			var mod_str = notation_lower.split("-")[1]
			modifier = -mod_str.to_int()
		
		return DiceRoll.new(count, sides, modifier)

	func roll(rng: RandomNumberGenerator) -> Dictionary:
		var rolls = []
		for i in range(count):
			rolls.append(rng.randi_range(1, sides))
		
		var sum = 0
		for r in rolls:
			sum += r
		
		var total = sum + modifier
		var is_critical = check_critical(rolls)
		
		return {
			"rolls": rolls,
			"modifier": modifier,
			"total": total,
			"is_critical": is_critical
		}

	func roll_with_mode(rng: RandomNumberGenerator, mode: int) -> Dictionary:
		if mode == 0:  # Normal
			return roll(rng)
		elif mode == 1:  # Advantage
			var result1 = roll(rng)
			var result2 = roll(rng)
			if result1.total >= result2.total:
				return result1
			else:
				return result2
		elif mode == 2:  # Disadvantage
			var result1 = roll(rng)
			var result2 = roll(rng)
			if result1.total <= result2.total:
				return result1
			else:
				return result2
		return roll(rng)

	func check_critical(rolls: Array) -> bool:
		for r in rolls:
			if r != sides:
				return false
		return true

	func check_fumble(rolls: Array) -> bool:
		for r in rolls:
			if r != 1:
				return false
		return true

	func format_string() -> String:
		if modifier >= 0:
			return str(count) + "d" + str(sides) + "+" + str(modifier)
		else:
			return str(count) + "d" + str(sides) + str(modifier)

enum RollMode {
	NORMAL = 0,
	ADVANTAGE = 1,
	DISADVANTAGE = 2
}
