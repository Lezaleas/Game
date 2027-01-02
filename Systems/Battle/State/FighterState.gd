extends Resource
class_name FighterState

var id: int
var parent: TeamState
## the battle the fighter is in
var battle: Battle:
	get: return parent.parent.battle
var events: BattleLog # of the battle
var attributes: Array[AttributeState]
var skills = [] as Array[Skill]
var stamina: int = Defines.MAX_STAMINA
var position_x: float = 0.0
var direction: int = 1
var dmg_del = 0 as float
var dmg_rec = 0 as float
var clash_won = 0 as int
var clash_fought = 0 as int
var buffs: BuffsState
var mana: ManaState
var element: int = 0
var clashed := false

func setup():
	events = battle.events
	buffs = BuffsState.new(self)
	mana = ManaState.new(self)
	var slot: = id - parent.id * Defines.TEAM_SIZE
	direction = parent.direction
	position_x = Defines.TEAM_START[parent.id] + slot * Defines.FIGHTER_START_GAP * direction

func load_setup(data: FighterSetup) -> void:
	for x in range(attributes.size()):
		attributes[x].base = data.attributes_base[x]
		attributes[x].mult = data.attributes_mult[x]
	skills = data.skills

func gain_stamina(amount: float) -> void:
	var before := stamina
	stamina = clamp(stamina + amount, 0, Defines.MAX_STAMINA)
	if stamina != before and events.recording:
		events.add(BattleEvent.Type.STAMINA_CHANGED, null, self, stamina - before, stamina)

## from 0 with all its stamina to 1 without any
func get_missing_stamina() -> float:
	return 1.0 - float(stamina) / Defines.MAX_STAMINA

## returns the id of its event
func walk(distance: float) -> int:
	position_x += distance
	return events.add(BattleEvent.Type.WALKED, null, self, distance, position_x)

## moves forward, or backward if it's negative
func jump(amount: float) -> void:
	position_x += amount * direction
	events.add(BattleEvent.Type.MOVED, null, self, amount * direction, position_x)

func move_to(destination: float) -> void:
	var distance := destination - position_x
	position_x = destination
	events.add(BattleEvent.Type.MOVED, null, self, distance, position_x)

## moves forward to a place, but not past the enemies: it stops where it can clash with the first one
func advance_to(destination: float) -> void:
	var enemy_front := get_enemy_team().get_front_fighter().position_x
	if (enemy_front - destination) * direction < Defines.CLASH_ENGAGE_RANGE:
		destination = enemy_front - Defines.CLASH_ENGAGE_RANGE * direction
	if (destination - position_x) * direction > 0.0:
		move_to(destination)

## if it was pushed back past its side of the screen
func is_off_screen() -> bool:
	return position_x < Defines.LEFT_BOUNDARY if direction == 1 else position_x > Defines.RIGHT_BOUNDARY

func apply_buff(buff_id: Defines.BUFF, amount: float, applier: FighterState = null):
	for buff: Buff in Utils.get_entries(Defines.buffs):
		if buff.id == buff_id:
			buffs.apply_buff(buff, amount, applier)
			return
	push_error("There is no buff %s in Buffs.tres" % Defines.BUFF.find_key(buff_id))

## receives a fighter and returns the previous fighter in the same team
func get_previous_fighter() -> FighterState:
	var fighters = parent.fighters
	var index := id as int
	var prev_index := (index - 1 + fighters.size()) % fighters.size() as int
	return fighters[prev_index]

## receives a fighter and returns the next fighter in the same team
func get_next_fighter() -> FighterState:
	var fighters = parent.fighters
	var index := id as int
	var next_index := (index + 1) % fighters.size() as int
	return fighters[next_index]

## Returns true if the other fighter is an ally (same team, but not self)
func are_allied(other: FighterState) -> bool:
	return self != other and self.parent == other.parent

## returns the opposite team resource
func get_enemy_team() -> TeamState:
	for team in parent.parent.teams:
		if self.parent != team:
			return team
	push_error("wrong return")
	return

## returns the allied team resource
func get_allied_team() -> TeamState:
	return parent

func _to_string() -> String:
	return("Fighter: " + str(id))
