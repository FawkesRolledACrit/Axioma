extends Node

class_name Statistics

var strength: int
var dexterity: int
var constitution: int
var intelligence: int
var wisdom: int
var charisma: int

func _init(strength: int, dexterity: int, constitution: int, intelligence: int, wisdom: int, charisma: int):
	self.strength = strength
	self.dexterity = dexterity
	self.constitution = constitution
	self.intelligence = intelligence
	self.wisdom = wisdom
	self.charisma = charisma

static func new_empty() -> Statistics:
	return Statistics.new(10, 10, 10, 10, 10, 10)

static func roll_standard(rng: RandomNumberGenerator) -> Statistics:
	return Statistics.new(
		roll_stat(rng),
		roll_stat(rng),
		roll_stat(rng),
		roll_stat(rng),
		roll_stat(rng),
		roll_stat(rng)
	)

static func roll_stat(rng: RandomNumberGenerator) -> int:
	var rolls = []
	for i in range(4):
		rolls.append(rng.randi_range(1, 6))
	rolls.sort()
	rolls.pop()  # Drop lowest
	var sum = 0
	for r in rolls:
		sum += r
	return sum

static func modifier(value: int) -> int:
	return (value - 10) / 2

func strength_mod() -> int:
	return modifier(strength)

func dexterity_mod() -> int:
	return modifier(dexterity)

func constitution_mod() -> int:
	return modifier(constitution)

func intelligence_mod() -> int:
	return modifier(intelligence)

func wisdom_mod() -> int:
	return modifier(wisdom)

func charisma_mod() -> int:
	return modifier(charisma)

func get_stat(stat: int) -> int:
	match stat:
		0: return strength
		1: return dexterity
		2: return constitution
		3: return intelligence
		4: return wisdom
		5: return charisma
		_: return 10

func get_modifier(stat: int) -> int:
	return modifier(get_stat(stat))

func set_stat(stat: int, value: int):
	match stat:
		0: strength = value
		1: dexterity = value
		2: constitution = value
		3: intelligence = value
		4: wisdom = value
		5: charisma = value

func total_points() -> int:
	return strength + dexterity + constitution + intelligence + wisdom + charisma

enum Stat {
	STRENGTH = 0,
	DEXTERITY = 1,
	CONSTITUTION = 2,
	INTELLIGENCE = 3,
	WISDOM = 4,
	CHARISMA = 5
}

static func stat_abbreviation(stat: int) -> String:
	match stat:
		0: return "STR"
		1: return "DEX"
		2: return "CON"
		3: return "INT"
		4: return "WIS"
		5: return "CHA"
		_: return "???"
