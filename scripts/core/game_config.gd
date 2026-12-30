extends Node
## Holds match launch configuration passed from Main Menu / Setup Panel into GameWorld.

enum LaunchMode {
	CUSTOM_WORLD,
	BATTLEFIELD,
	SCENARIO,
	CAMPAIGN,
	LOAD_SAVE,
}

var mode: int = LaunchMode.CUSTOM_WORLD

# World settings
var use_premade_map: bool = false
var premade_map_name: String = "(02) Confrontation"
var world_width: int = 400
var world_height: int = 400
var world_preset_idx: int = 1
var resource_count: int = 420
var resource_density: float = 0.015  # fallback fraction of tiles if resource_count <= 0
var starting_age: int = 0  # 0-based (Age 1 = 0)
var starting_resources_tier: int = 1  # 0..4
var age_speed_idx: int = 1  # 0..N
var difficulty: int = 1  # 0=Easy, 1=Normal, 2=Hard
var resurrection_lives: int = -1  # -1 unlimited
var resurrection_speed: float = 1.0
var repaires: int = 0                 # monster lairs: 0 none .. 3 many (Repaires.QUANTITES)
var intelligence: int = 1              # of the computer's nations: 0 as in VB .. 2 formidable (Strategie)
var brouillard: bool = false           # fog of war (Brouillard)
var bonus_xp: int = 0                 # FrmParam.BonusXP (difficulty)
var castle_hp_coef: float = 1.0       # FrmParam.CoefVieChateaux (difficulty)

# Fief configurations for Custom World / Battlefield:
# Array of { "people_idx": int, "team_id": int, "citizens": int, "name": String }
var fief_configs: Array[Dictionary] = []

# Battlefield army config
var battle_equip_enabled: Array = [false, false]   # CheckEquipementArmee(i)
var battle_objects: Array = [[], []]               # LstObjets(i) checked objects

# Player persistent character names (empty = quick default human; [0] is primary active hero)
var selected_character_name: String = ""
## Network game (host): the friends' hero files, placed like selected heroes
var heros_reseau: Array[Dictionary] = []
var selected_character_names: Array[String] = []
var quick_hero: Dictionary = {
	"name": "Héros",
	"race_idx": 0,
	"female": false,
	"appearance_files": [],
	"treasures": [],
}


func set_selected_characters(names: Array[String]) -> void:
	selected_character_names = names.duplicate()
	selected_character_name = names[0] if not names.is_empty() else ""

# Scenario / Campaign / Save paths
var scenario_name: String = ""
var campaign_name: String = ""
var campaign_mission: String = ""
var save_name: String = ""


func _ready() -> void:
	reset_default_fiefs()


func reset_default_fiefs() -> void:
	fief_configs = [
		{"people_idx": 0, "team_id": 1, "citizens": 12, "name": "Valoria"},
		{"people_idx": 0, "team_id": 2, "citizens": 12, "name": "Kragorn"},
		{"people_idx": 1, "team_id": 3, "citizens": 10, "name": "Faune"},
		{"people_idx": 4, "team_id": 4, "citizens": 10, "name": "Nécropole"},
	]
