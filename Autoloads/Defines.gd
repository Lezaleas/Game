extends Node
## All the constants of the game: every number, list or path that decides how it plays goes here
## instead of inside the scripts that use it. How it looks, moves and sounds has its own module,
## Defines.Visuals
const Visuals = preload("res://Autoloads/Defines/Visuals.gd")

# ----------------------------
# Constants
# ----------------------------
# battle
const NUMBER_OF_TEAMS = 2 # blue and red
const TEAM_SIZE = 4 # how many fighters do we expect per team
const TURN_DURATION = 0.2 # seconds of battle time that a turn lasts
const LEFT_BOUNDARY = 0 #
const RIGHT_BOUNDARY = 1920
const WIN_TRESHOLD_BLUE = 1440 # percentage of the map to control to win
const WIN_TRESHOLD_RED = 480
const TEAM_START = [480, 1440] # where the first fighter of each team starts the battle
const FIGHTER_START_GAP = 50 # distance from each fighter to the next one when the battle starts
const MOVE_SPEED = 3 # multiplier for movespeed when the turn starts
const CLASH_ENGAGE_RANGE = 100 # if whithin this distance, fighters engage in a clash
const CLASH_CRIT_MULT = 2.0 # damage multiplier of the links after a critical clash
const ATTACK_MULT = 100 # multiplier for all attacks
const MIN_PUSH = 10.0 # no attack pushes less than this, or a clash where nobody can push the other would never end
const ATTACK_CRIT_MULT = 2.0 # damage multiplier of a critical attack
# a battle on screen that lasts this many seconds is stopped, and the player loses it. It's only there so a
# battle that never ends doesn't freeze the game
const BATTLE_SAFETY_LIMIT = 600.0
# how many battles are fought at the same time when there are a lot of them. More than two are slower, because Godot
# makes the threads wait for each other
const BATTLE_THREADS = 2
# the advantage of a team is how much harder than an identical team it seems to push. It comes from how long it
# takes to win: see AdvantageTable. After changing these, run Tools/AdvantageRun.tscn to measure them again
# the ones that are measured, where 0.1 is 10%. Smaller ones take too many battles to tell them from a tie, and with
# bigger ones the battle doesn't get any shorter
const ADVANTAGE_STEPS = [0.1, 0.2, 0.4, 0.8, 1.6, 3.2]
# each attack pushes up to 50% more or less. With little luck all the battles go almost the same way, and a skill that
# was unlucky in that one seems bad. Make the AdvantageTable again after changing it
const ADVANTAGE_LUCK = 0.5
const ADVANTAGE_TIME_LIMIT = 120.0 # seconds of battle time. Longer battles are ties
# each battle is fought again many times without each skill, to see how much each one is worth. The player sees the
# values after each round. More battles are more exact, but the player waits longer
const REMATCH_ROUND_BATTLES = 10 # for each skill
# a skill gets battles until its value is good enough. Most of them only need a few
const REMATCH_BATTLES = {least = 30, most = 300}
const REMATCH_VALUE_ERROR = 0.05 # a good enough value has a standard error under this
# and it's this many standard errors away from being worth nothing. Few skills do harm, so when one seems to, it's
# probably bad luck and it has to be surer
const REMATCH_MARGIN = {good = 1.5, bad = 3.0}
const REMATCH_SURENESS = 2.0 # how many standard errors a value can be off by. With 2, it's right about 95% of the time
# and with stronger or weaker enemies, to see how close it was
const REMATCH_MAX_STRENGTH = 4.0 # times stronger or weaker that we try
const REMATCH_PRECISION = 0.02 # stop looking when we know the strength this well
# to know it better, some more battles around the strength we found: how many, and how many times stronger and
# weaker they go
const REMATCH_STRENGTH_ROW = {battles = 31, width = 1.3}
const REMATCH_STRENGTH_ERROR = 0.05 # the strength can be off by around this much
const MAX_STAMINA = 100 # fighters start the battle with this much
const STAMINA_LOSS_VICTORY = 25 # stamina to lose after winning a clash
const STAMINA_GAIN_TURN = 2 # how much stamina to regen each turn
# attributes
const ATTRIBUTE_STARTING = 10 # base attribute level
const MAIN_ATTRIBUTES = [ATTRIBUTE.Pwr, ATTRIBUTE.Spi, ATTRIBUTE.Wis, ATTRIBUTE.Agi]
const NUMBER_OF_ELEMENTS = 4 # red, blue, yellow, green
# buffs. Each one can change these two in its own data
const BUFF_TRIGGER = 100.0 # how much of a buff a fighter has to receive for it to take effect
const BUFF_DURATION = 3 # turns
const FREEZE_SLOW = 2 # frozen fighters walk this many times slower
# mana relay
const MANA_ULTIMATE_COST = 100.0 # mana needed to cast an ultimate
const MANA_DECAY = [5.0, 10.0, 15.0, 20.0] # mana the active fighter loses per second, by level stage
const MANA_GIVEN_TO_ENEMY = 30.0 # undecayable mana the enemy gets on each ultimate
const MANA_TIME_LIMIT = 30.0 # seconds a fighter has to cast before losing the turn
const ULTIMATE_BASELINE = 3.8 # each ultimate should help as much as an attack to every enemy this strong. See BaselineUltimate
const MANA_CLEAN_PAIR_CHANCE = 5.0 # percent chance of a generator and ultimate that use the same attribute
const VANGUARD_JUMP = 10.0 # how far ahead of the team's front fighter Vanguard lands
const VANGUARD_MAX_REDUCTION = 0.8 # Vanguard can't reduce damage by more than this
# skills. The rest of their numbers are in the data of each skill
const SKILL_SLOTS = 4 # skills a creature can have, one per row of the grid
const SKILL_POOL_WEIGHT = 1.0 # how likely each skill is to be drawn for an item, compared to the others
const SKILL_BASELINE = 0.25 # each skill should help as much as attacks that push this much more. See BaselineSkill
const SNIPER_DISTANCE = RIGHT_BOUNDARY # distance to the target that gives Sniper its whole bonus
# creatures
const CRITTER_ATTRIBUTES = [0,0,0,0, 1,1,1,1,1,1,1] # a creature before it gets the main ones from an enemy
const CRITTER_WEAKENING = 2 # the main attributes of an enemy are divided by this when it's caught
# rounds of a run. How hard each one is, and how many there are, is in the Rounds registry
const LEVELS_PER_ROUND = 3 # the player has to beat one of them to go on
# enemies
const NUMBER_OF_STAGES = 4
const TEAM_ATTEMPTS = 100 # random enemy teams to try, to keep the best one
const NEEDED_ROLES = [ # a random enemy team needs at least one from each list
	[ENEMY_ROLES.F, ENEMY_ROLES.FM, ENEMY_ROLES.FT, ENEMY_ROLES.FR],
	[ENEMY_ROLES.M, ENEMY_ROLES.FM, ENEMY_ROLES.MT, ENEMY_ROLES.MR],
	[ENEMY_ROLES.T, ENEMY_ROLES.R, ENEMY_ROLES.FT, ENEMY_ROLES.FR, ENEMY_ROLES.MT, ENEMY_ROLES.MR]]
const ENEMY_ATTRIBUTES = [10,10,10,10, 0,0,0,0,0,0,0] # a new enemy before it gets its own
const ENEMY_STAGE_POWER = [10, 20, 40, 80] # main attributes of a medium enemy, by stage
const ENEMY_ATTRIBUTE_MULT = [0.5, 0.7, 1, 1.4, 2.0] # multiplies the power of the stage, by ENEMY_ATTRIBUTE
# equipment
const MAX_WEIGHT = 100
const ITEM_WEIGHT = 10 # items that don't set one
const INVENTORY_SLOTS = 16 # how many items the equipment screen shows
const ITEM_WEIGHT_CHANCES = {10: 25, 20: 25, 30: 25, 40: 25} # chance of each weight
const ITEM_NORMAL_WEIGHT = 25 # the attribute of an item with this weight is equal to its quality
# arena
const ARENA_OFFSET = 3
const ARENA_WAVES_PER_STAGE = 5
const ARENA_REWARDS = [6,7.5,9,10.5,12,15,18,21,24,30,36,42,48,60,72,84,96] # quality of the drops, by wave
const ARENA_DROPS = 4
const ARENA_SKILL_ODDS = 4 # one in this many drops has a skill
const ARENA_TIME_LIMIT = 120.0 # seconds the player has to win a wave before losing it
# buildings
const BUILDING_QUALITY = 10.0
const BUILDING_QUALITY_UP = 1.0 # quality gained with each upgrade
const TAG_PRESSURE_MULT = 100
const PRECISE_SMITHING_PRESSURE = 10.0 # smithing pressure that Precise Smithing needs to work
const PRECISE_SMITHING_BONUS = 15.0
const HEAVYWEIGHT_BONUS = 100
# perks
const TIERS_PER_PERK_TREE = 4
const PERK_COST = 1
const PERK_UNLOCKED_TIER = 3
# what a new run starts with, by the names in the registries
const STARTING_CRITTERS = ["Agumon", "Gazimon", "Elecmon", "Tentomon"] # creature of each fighter when a run starts
const STARTING_COLLECTION = ["Agumon_Stage0", "Gazimon_Stage0", "Elecmon_Stage0", "Tentomon_Stage0"] # creatures the player has
const STARTING_EQUIPMENT = [
	"Sword_1", "Sword_2", "Sword_3", "Sword_4",
	"Staff_1", "Staff_2", "Staff_3", "Staff_4",
	"Armor_1", "Armor_2", "Armor_3", "Armor_4",
	"Boots_1", "Boots_2", "Boots_3", "Boots_4"]
const STARTING_SKILL_POOLS = {
	PROG_TAG.Smithing: ["FrostShield"],
	PROG_TAG.Warfare: ["Berserk", "Anger"],
	PROG_TAG.Arcane: ["Focus", "ShadowCast"],
	PROG_TAG.Learning: ["Monk"],
	PROG_TAG.Crafting: ["Block"],
	PROG_TAG.Stewardry: ["Sergeant"],
	PROG_TAG.Charisma: ["Charm"],
	PROG_TAG.Wildcraft: ["Ranger", "Rogue"]}
const STARTING_BUILDINGS = { # with their rooms
	"Forge": ["AnvilArea", "SmeltingFurnace"],
	"Atelier": ["RitualAltar", "EnchantingCircle"],
	"Armoury": ["AssemblyBench", "PlatingStation"],
	"Outfitter": ["LeatherTannery", "SewingLoom"]}
const STARTING_VILLAGERS = ["Blacksmith", "Soldier", "Mage", "Scholar", "Artisan", "Steward", "Innkeeper", "Ranger"]
# files
const RUN_SCENE = "res://Systems/Run/Logic/RunScene.tscn"
const BATTLE_SCENE = "res://Systems/Battle/UI/BattleInstance.tscn"
const LAST_BATTLE_SCENE = "res://Systems/Battle/UI/LastBattleScreen.tscn"
const CRITTERS_FOLDER = "res://Systems/Run/Data/Critters/"
const ENEMIES_FOLDER = "res://Systems/Enemies/EnemyData/"
const LEVELS_FOLDER = "res://Systems/Enemies/LevelData/"
const BATTLE_TEXT_FILE = "user://last_battle.txt" # what happened in the last battle on screen, in words
const SAVE_PATH = "user://run.tres"
const SAVE_VERSION = 2 # raise it when a change makes older saves unusable

# ----------------------------
# Enums
# ----------------------------
enum ATTRIBUTE {Pwr, Spi, Wis, Agi, Crit, Cdmg, Cdef, Acc, Eva, Datk, Ddef}
enum PERKATT {Pwr, Spi, Wis, Agi}
enum ELEMENT {Red, Blue, Yellow, Green}
enum BUFF {Burn, Freeze, Shock, Poison, Shield, Mark, Mirror}
enum EQUIP_TYPE {Sword, Staff, Armor, Boots}
enum EQUIP_QUALITY {Common, Rare, Epic, Legendary}
enum INVESTMENT {None, Minor, Major, Master, Grandmaster}
enum ENEMY_ATTRIBUTE {Weak, Low, Medium, High, Strong}
enum ENEMY_ROLES {F,M,T,R,FM,FT,FR,MT,MR,SP}

enum PROG_TAG {Smithing,Warfare,Arcane,Learning,Crafting,Stewardry,Charisma,Wildcraft}
enum PROG_METHOD {Experimental, Ritualistic, Reckless, Precise, Obsessive}
enum PROG_PERSONALITY {Stubborn, Ambitious, Fragile, Fanatical}
enum PROG_ELEMENT {Fire, Water, Wind, Earth}
enum ModifierHook {CALCULATE_TAG_PRESSURE,BEFORE_PERK_ROLL,AFTER_PERK_ROLL,AFTER_ITEM_GENERATION}


enum CMD_EVENT_TYPE {Walk, Attack, DealDmg, ReceiveDmg, TurnStart, ClashStart, ClashLink,
					  StatsCalc, ApplyBuff, ClashEvasion, ClashCrit, AttackEvasion, AttackCrit, Cast, Aim, Overtake}
enum TARGETING_TYPE {Choose, Leader, Enemies, Self, NextAlly, Allies, Everyone, EveryoneButMe}
# ----------------------------
# Registries
# ----------------------------
# A registry lists all the data of one kind, and the editor shows it as a table to edit the numbers
var skills: Registry = preload("res://Data/Registries/Skills.tres")
var generators: Registry = preload("res://Data/Registries/Generators.tres")
var ultimates: Registry = preload("res://Data/Registries/Ultimates.tres")
var buffs: Registry = preload("res://Data/Registries/Buffs.tres")
var perktrees: Registry = preload("res://Data/Registries/PerkTrees.tres")
var enemies: Registry = preload("res://Data/Registries/Enemies.tres")
var enemies_by_level: Array[Registry] = [
	preload("res://Data/Registries/Enemies0.tres"),
	preload("res://Data/Registries/Enemies1.tres"),
	preload("res://Data/Registries/Enemies2.tres"),
	preload("res://Data/Registries/Enemies3.tres")]
var advantage_table: AdvantageTable = preload("res://Data/AdvantageTable.tres")
var levels: Registry = preload("res://Data/Registries/Levels.tres") # made by hand, for the tests and the balance runs
var rounds: Registry = preload("res://Data/Registries/Rounds.tres")
var critters: Registry = preload("res://Data/Registries/Critters.tres")
var equipment: Registry = preload("res://Data/Registries/Equipment.tres")
var buildings: Registry = preload("res://Data/Registries/Buildings.tres")
var rooms: Registry = preload("res://Data/Registries/Rooms.tres")
var villagers: Registry = preload("res://Data/Registries/Villagers.tres")

## converts seconds of battle time to turns, rounding up
func seconds_to_turns(seconds: float) -> int:
	return ceili(seconds / TURN_DURATION)
