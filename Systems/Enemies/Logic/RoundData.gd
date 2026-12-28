extends Resource
class_name RoundData

## How hard one of the rounds of a run is. LevelGenerator makes its levels with it. The rounds go in the
## order of their names in the Rounds registry, and the run ends after the last one

@export_range(0, Defines.NUMBER_OF_STAGES - 1) var stage: int = 0 # sets how fast mana decays
@export_range(0, Defines.NUMBER_OF_STAGES - 1) var creature_stage: int = 0 # of the enemies
@export_range(0, Defines.TEAM_SIZE) var evolved: int = 0 # how many of the enemies are from the next stage
@export var strength: float = 1.0 # of the enemies in battle. The one that the player catches is a normal one
