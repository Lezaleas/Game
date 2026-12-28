extends RefCounted
## How the game looks, moves and sounds. Use these constants as Defines.Visuals.NAME
##
## To change a color of the theme, change it here and run the game. The theme and the panel scenes ask
## for the colors by name (see ThemeBox.gd and GameTheme.gd in Assets/Themes), so if you rename one,
## rename it there too

# ----------------------------
# Theme
# ----------------------------
const SCREEN_BACKGROUND = Color(0.02, 0.07, 0.13) # behind everything
# big panels
const PANEL_BACKGROUND = Color(0, 0.25882354, 0.45490196) # also inside small panels, buttons and bars
const PANEL_BORDER = Color(0.012920001, 0.6507289, 1) # line that glows around the background
const PANEL_BORDER_EDGE = Color(0, 0.12582114, 0.24165773) # dark line around the one that glows
const PANEL_FRAME = Color(0.39215687, 0.43137255, 0.50980395, 0.45490196) # metal frame around both
const PANEL_FRAME_SHINE = Color(0.5418828, 0.59422946, 0.6989228) # corners of the frame and line under it
# small panels and buttons. Bars and portraits have the same borders
const SMALL_PANEL_BORDER = Color(0.018783314, 0.59601384, 0.9999861)
const SMALL_PANEL_BORDER_EDGE = Color(0, 0.1764706, 0.37254903)
# sunken panels: lists, tooltips and the space for the bars
const INSET_BACKGROUND = Color(0, 0.235, 0.43)
const INSET_BORDER = Color(0.014161607, 0.20548022, 0.35441586)
# panels without the blue style
const PLAIN_PANEL_BACKGROUND = Color(0.1, 0.1, 0.1, 0.6)
# bars
const BAR_BORDER = Color(8.1822276e-07, 0.28475982, 0.5725693) # around the empty bar
const BAR_FILL_EDGE = Color(0.61339027, 0.61339027, 0.61339027) # around the filled part
const BAR_FILL_TIP = Color(0.25882354, 0.8352941, 1) # where the filled part ends
const BAR_RADIUS = 6 # of the corners
const BAR_SMALL_RADIUS = 8
const BAR_DRAW_SCALE = 2.0 # some bars are drawn this many times bigger and then shrunk, to look sharper
# text
const TEXT = Color(0.92, 0.96, 1)
const TEXT_BRIGHT = Color(1, 1, 1) # buttons under the mouse or with the focus
const TEXT_DISABLED = Color(0.55, 0.6, 0.68)
const TEXT_TITLE = Color(1, 0.9, 0.55) # also buttons while pressed
const TEXT_TITLE_OUTLINE = Color(0, 0.08, 0.17)
const TEXT_HINT = Color(0.6, 0.6, 0.6)
const TEXT_DETAIL = Color(0.7, 0.7, 0.7)
const TEXT_NUMBER_NAME = Color(0.62, 0.76, 0.88) # what each number of a battle is about
# tints that buttons get. Above 1 they get brighter
const BUTTON_HOVER = Color(1.3, 1.3, 1.3)
const BUTTON_PRESSED = Color(0.7, 0.75, 0.8)
const BUTTON_DISABLED = Color(0.45, 0.45, 0.5)
const TILE_PRESSED = Color(0.75, 0.8, 0.85) # buttons as big as a panel
const BUTTON_FOCUS = Color(0.26, 0.84, 1) # border of the button with the focus
const MENU_HIGHLIGHT = Color(1, 1, 1, 0.1764706) # over the button of the bottom menu with the focus
# others
const SCROLLBAR = Color(0.02, 0.6, 1)
const SCROLLBAR_TRACK = Color(0, 0.08, 0.17)
const SEPARATOR = Color(0.02, 0.6, 1, 0.6)
# what the player can change in the settings. They pick the first color of each group, and the others
# change as much as that one did
const THEME_COLORS = {
	"Background": [&"SCREEN_BACKGROUND"],
	"Panels": [&"PANEL_BACKGROUND", &"INSET_BACKGROUND", &"INSET_BORDER", &"PANEL_BORDER_EDGE",
		&"SMALL_PANEL_BORDER_EDGE", &"SKILL_BACKGROUND", &"SKILL_PICKED_BACKGROUND", &"SCROLLBAR_TRACK",
		&"TEXT_TITLE_OUTLINE"],
	"Borders": [&"PANEL_BORDER", &"SMALL_PANEL_BORDER", &"BAR_BORDER", &"BAR_FILL_TIP", &"BUTTON_FOCUS",
		&"SCROLLBAR", &"SEPARATOR", &"SKILL_BORDER", &"SKILL_PICKED_BORDER"],
	"Frames": [&"PANEL_FRAME", &"PANEL_FRAME_SHINE"],
	"Text": [&"TEXT", &"TEXT_BRIGHT", &"TEXT_DISABLED", &"TEXT_HINT", &"TEXT_DETAIL", &"TEXT_NUMBER_NAME",
		&"BUILDINGS_DESCRIPTION"],
	"Titles": [&"TEXT_TITLE", &"SKILL_NAME"]}
# the themes that the player can pick in the settings, with the color of each group. The groups that a
# theme doesn't have stay like above. The game starts with the first theme
const THEMES = {
	"Classic Blue": {},
	"Red Gold": {"Background": Color("160407"), "Panels": Color("6e0f1c"), "Borders": Color("ffb52e"),
		"Frames": Color("b8975a"), "Text": Color("fff3e0"), "Titles": Color("ffd75e")},
	"Blue White": {"Background": Color("0a1020"), "Panels": Color("1f4fa8"), "Borders": Color("ffffff"),
		"Frames": Color("c3cede"), "Text": Color("ffffff"), "Titles": Color("d6e6ff")},
	"Light Blue Green": {"Background": Color("05181c"), "Panels": Color("1a6a8a"), "Borders": Color("6dffa0"),
		"Frames": Color("8fb5b0"), "Text": Color("f0fffb"), "Titles": Color("b4ffc4")},
	"Yellow Magenta": {"Background": Color("1a0414"), "Panels": Color("7d1166"), "Borders": Color("ffe02e"),
		"Frames": Color("c9a94e"), "Text": Color("fff6fd"), "Titles": Color("ffe95c")},
	"Green Gold": {"Background": Color("05140a"), "Panels": Color("135231"), "Borders": Color("e8b93c"),
		"Frames": Color("a8925a"), "Text": Color("f3fbee"), "Titles": Color("ffdf7a")},
	"Purple Cyan": {"Background": Color("0e0620"), "Panels": Color("45208a"), "Borders": Color("3df0ff"),
		"Frames": Color("8a7fb5"), "Text": Color("f2eeff"), "Titles": Color("8df6ff")},
	"Black Orange": {"Background": Color("080808"), "Panels": Color("2b2b30"), "Borders": Color("ff8a1f"),
		"Frames": Color("77777f"), "Text": Color("f4f0ec"), "Titles": Color("ffb066")},
	"Brown Cream": {"Background": Color("140c06"), "Panels": Color("5c3a20"), "Borders": Color("e9cfa0"),
		"Frames": Color("a68a64"), "Text": Color("fff5e6"), "Titles": Color("ffe3b0")},
	"Gray White": {"Background": Color("0e0f12"), "Panels": Color("4d525c"), "Borders": Color("f0f3f8"),
		"Frames": Color("a3a9b5"), "Text": Color("f5f7fa"), "Titles": Color("ffffff")}}
const SETTINGS_FILE = "user://settings.cfg" # here because the theme loads before Defines
const SETTINGS_SAVE_DELAY = 0.5 # seconds after the last change

# ----------------------------
# Battle
# ----------------------------
# The times are in seconds when the battle goes at speed 1
const BATTLE_SPEED = 1.0 # speed that battles start at
const BATTLE_SPEED_KEYS = [0.0, 0.2, 1.0, 5.0] # speed set by the keys 1 to 4. With 0 each press plays a turn
const SCREEN_SIZE = Vector2(1920, 1080) # the window that the battle is drawn for. In others it stretches
const FIRST_ROW = 315 # height on the screen of the first fighter of each team
const ROW_GAP = 60 # from each fighter to the next one
const FIGHTER_SIZE = Vector2(48, 48) # around the center of a fighter, to know if the mouse is over it
# what stops the fighters, and for how long. Nothing else does
const CLASH_DURATION = 0.5 # longer than the three times of the run together
const ULTIMATE_PAUSE = 0.5
# clashes
const CLASH_DASH_IN = 0.2 # the winner runs to the loser, or both to the middle with the same strength
const CLASH_HIT = 0.1 # stays there
const CLASH_DASH_OUT = 0.1 # and goes back
const CLASH_INFO_DURATION = 0.3 # how long the strengths and the bar are shown, at any battle speed
const CLASH_STRENGTH_OFFSET = Vector2(200, -20) # from each fighter to its strength, away from the other one
const CLASH_BAR_GAP = 20 # from the bar to each fighter
const CLASH_BAR_HEIGHT = 10
const CLASH_BAR_BLUE = Color(0, 0, 0.8)
const CLASH_BAR_RED = Color(0.8, 0, 0)
const AFTERIMAGE_INTERVAL = 0.03
const AFTERIMAGE_DURATION = 0.2
const AFTERIMAGE_COLOR = Color(1, 1, 1, 0.6)
# attacks
const PROJECTILE_DURATION = 0.2 # from the caster to the target, no matter how far it is
const PUSH_DURATION = 0.2 # for pushes, jumps and teleports
const HIT_COLOR = Color.RED # tint of a fighter that gets hit
const HIT_FADE = 0.1 # time to get the tint, and the same again to lose it
# rings around the fighters with some buffs. Their colors are in the Buffs registry
const BUFF_RING_RADIUS = 32.0
const BUFF_RING_GAP = 6.0 # from each one to the next, on fighters with several
const BUFF_RING_WIDTH = 4.0
const BUFF_RING_FILL = 0.25 # how solid it is inside, compared to the ring
# name shown when an ultimate is cast
const ULTIMATE_COLOR = Color(1, 0.87, 0.45)
const ULTIMATE_OUTLINE_COLOR = Color.BLACK
const ULTIMATE_OUTLINE = 8
const ULTIMATE_FONT_SIZE = 30
const ULTIMATE_HEIGHT = 80.0 # over its fighter
const ULTIMATE_RISE = 70.0 # how much it goes up until it fades
const ULTIMATE_DURATION = 1.2
const TEAM_COLORS = [Color(0.35, 0.65, 1), Color(1, 0.35, 0.3)] # blue and red, in the numbers of a battle
# controls and line of the battle
const CONTROL_SYMBOL_SIZE = 14.0
const MARK_SIZE = Vector2(2, 8) # clashes and ultimates on the line
const MARK_NEAR = 4.0 # distance from the mouse to a mark to explain it
const MARK_MAX_LINES = 12 # of the explanation
const INFO_OFFSET = Vector2(18, 18) # from the mouse to the box with information
const INFO_WIDTH = 380.0 # longer lines are split
const NUMBER_DECIMALS_UNTIL = 10.0 # numbers from this one are shown without decimals
# panel of each fighter
const STAT_BAR_MAX = 40.0 # attribute that fills a bar
const MANA_ACTIVE = Color(1, 0.87, 0.45) # text of the mana skills when it's the turn of the fighter
const MANA_WAITING = Color(0.62, 0.72, 0.82)
const NUMBER_FONT_SIZES = [18, 17, 16, 15] # the first one that fits in the line
const LAST_BATTLE_FONT_SIZES = [24, 22, 20, 18] # the same, in the screen of each fighter
# summary at the end of a battle
const SUMMARY_DELAY = 1.0 # after the battle ends, to see how it ended
const SUMMARY_FONT_SIZE = 26
const REMATCH_SHOWN_SKILLS = 3 # the best ones and the worst ones, and the ones that decided the battle
const FRONT_LINE_WIDTH = 3.0 # chart of how far each team got
const FRONT_FILL_ALPHA = 0.35
const FRONT_ULTIMATE_SIZE = 8.0

# ----------------------------
# Screens
# ----------------------------
# pictures under the mouse while dragging something
const DRAG_SIZE = Vector2(64, 64)
const DRAG_ALPHA = 0.5
const FIGHTER_NAMES = ["Red Fighter", "Blue Fighter", "Green Fighter", "Yellow Fighter"] # by id
# names of the attributes, by ATTRIBUTE. The last two have none yet, because nothing uses them
const ATTRIBUTE_NAMES = ["Power", "Spirit", "Wisdom", "Agility", "Critical", "Critical damage",
	"Critical defense", "Accuracy", "Evasion"]
# skills
const SKILL_GAP = 14 # between the skills of the same cell
const SKILL_BACKGROUND = Color(0, 0.1, 0.22)
const SKILL_BORDER = Color(0.02, 0.45, 0.75)
const SKILL_PICKED_BACKGROUND = Color(0.1, 0.5, 0.82)
const SKILL_PICKED_BORDER = Color(0.55, 0.95, 1)
const SKILL_FAVORITE_BORDER = Color(0.9329882, 0.8148947, 0.28781402)
const SKILL_NAME = Color(0.904, 0.9017, 0.7943)
const SKILL_EXCLUSIVE_SHADE = Color(1, 1, 1, 0.5) # on the ones that can't go with the generator of the fighter
# equipment
const ITEM_SELECTED = Color(1.5, 1.5, 1.0) # tint
const ITEM_ICON = preload("res://Assets/Sprites/Common/ElementalIcons/Grey.tres") # items that don't set one
const EQUIP_ICONS = [ # by EQUIP_TYPE
	preload("res://Assets/Sprites/Common/ElementalIcons/Red.tres"),
	preload("res://Assets/Sprites/Common/ElementalIcons/Blue.tres"),
	preload("res://Assets/Sprites/Common/ElementalIcons/Green.tres"),
	preload("res://Assets/Sprites/Common/ElementalIcons/Yellow.tres")]
# events
const CHOICE_ICON = preload("res://Assets/Sprites/Common/ElementalIcons/White.tres")
# buildings
const BUILDINGS_BACKGROUND = Color(0.1, 0.1, 0.12, 0.95)
const BUILDINGS_PRESSURE = Color(0, 0.8, 1)
const BUILDINGS_RESULTS = Color(1, 0.8, 0)
const BUILDINGS_DESCRIPTION = Color(0.8, 0.8, 0.8)
const VILLAGER_SELECTED = Color(1.5, 1.5, 1.5) # tint
const VILLAGER_TAGS = Color.AQUAMARINE
const SKILL_POOLS_SHADE = Color(0, 0, 0, 0.8) # over the screen behind the list
const SKILL_POOLS_TITLE = Color(1.0, 0.8, 0.2)
const SKILL_POOLS_EMPTY = Color(0.5, 0.5, 0.5)
# level editor and debug text
const EDITOR_MARGIN = 5
const EDITOR_ENEMY_GAP = Vector2i(25, 15)
const EDITOR_LEVEL_GAP = 10
const ATTRIBUTE_COLORS = [Color.RED, Color.LIGHT_BLUE, Color.GREEN, Color.YELLOW] # by Defines.MAIN_ATTRIBUTES
const DEBUG_TEXT_POSITION = Vector2(10, 10)

# ----------------------------
# Sounds
# ----------------------------
const SOUNDS = {
	"magic": preload("res://Assets/Sfx/Ice4.ogg"),
	"damaged": preload("res://Assets/Sfx/damaged.wav")}
