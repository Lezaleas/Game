extends Node

# ----------------------------
# Constants
# ----------------------------
const TEAM_SIZE = 4 # how many fighters do we expect per team
const MOVE_SPEED = 3 # multiplier for movespeed when the turn starts
const ATTACK_MULT = 100 # multiplier for all attacks
const CLASH_ENGAGE_RANGE = 100 # if whithin this distance, fighters engage in a clash
const LEFT_BOUNDARY = 0 #
const WIN_TRESHOLD_BLUE = 1440 # percentage of the map to control to win
const RIGHT_BOUNDARY = 1920
const WIN_TRESHOLD_RED = 480
const NUMBER_OF_ELEMENTS = 4 # red, blue, yellow, green
const STAMINA_LOSS_VICTORY = 25 # stamina to lose after winning a clash
const STAMINA_GAIN_TURN = 2 # how much stamina to regen each turn
const TIERS_PER_PERK_TREE = 4
const ATTRIBUTE_STARTING = 10 # base attribute level
const MAX_WEIGHT = 100
const ARENA_OFFSET = 3
const ARENA_DROPS = 8
const ARENA_TIME_LIMIT = 120.0 # seconds the player has to win a wave before losing it
const ARENA_TEAM_ATTEMPTS = 100 # random enemy teams to try before accepting one with missing roles
const TURN_DURATION = 0.2 # seconds of battle time that a turn lasts
# skill grid
const SKILL_SLOTS = 4 # skills a creature can have, one per row of the grid
const STARTING_CRITTERS = ["Agumon", "Gazimon", "Elecmon", "Tentomon"] # creature of each fighter when a run starts
# mana relay
const MANA_ULTIMATE_COST = 100.0 # mana needed to cast an ultimate
const MANA_DECAY = [5.0, 10.0, 15.0, 20.0] # mana the active fighter loses per second, by level stage
const MANA_GIVEN_TO_ENEMY = 30.0 # undecayable mana the enemy gets on each ultimate
const MANA_TIME_LIMIT = 30.0 # seconds a fighter has to cast before losing the turn
const MANA_CLEAN_PAIR_CHANCE = 5.0 # percent chance of a generator and ultimate that use the same attribute
const VANGUARD_JUMP = 10.0 # how far ahead of the team's front fighter Vanguard lands
const VANGUARD_MAX_REDUCTION = 0.8 # Vanguard can't reduce damage by more than this
# ----------------------------
# Enums
# ----------------------------
enum ATTRIBUTE {Pwr, Spi, Wis, Agi, Crit, Cdmg, Cdef, Acc, Eva, Datk, Ddef}
enum PERKATT {Pwr, Spi, Wis, Agi}
enum ELEMENT {Red, Blue, Yellow, Green}
enum BUFF {Burn, Freeze, Shock, Poison, Shield}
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
					  StatsCalc, ApplyBuff, ClashEvasion, ClashCrit, AttackEvasion, AttackCrit, Cast}
enum TARGETING_TYPE {Choose, Leader, Enemies, Self, NextAlly, Allies, Everyone, EveryoneButMe}
# ----------------------------
# Libraries
# ----------------------------
var skills = preload("res://Data/Libraries/SkillLibrary.tres")
var icons = preload("res://Data/Libraries/IconLibrary.tres")
var perktrees = preload("res://Data/Libraries/PerkTreeLibrary.tres")
var buffs = preload("res://Data/Libraries/BuffLibrary.tres")
var enemies: Registry = preload("res://Data/Registries/Enemies.tres")
var enemies_by_level: Array[Registry] = [
	preload("res://Data/Registries/Enemies0.tres"),
	preload("res://Data/Registries/Enemies1.tres"),
	preload("res://Data/Registries/Enemies2.tres"),
	preload("res://Data/Registries/Enemies3.tres")]

## converts seconds of battle time to turns, rounding up
func seconds_to_turns(seconds: float) -> int:
	return ceili(seconds / TURN_DURATION)
