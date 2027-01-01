class_name VendettaCharacter
extends RefCounted
## Faithful port of ClsJeuPerso.cls (Vendetta III).
## Internal procedures keep the VB names (snake_case) so they can be compared
## line by line with the original; the English helpers at the end are the API
## used by the UI/renderer and simply forward to the VB procedures.

# ---------------------------------------------------------------- Actions
const ACTION_IDLE: int = 0
const ACTION_MOVE: int = 1
const ACTION_GATHER: int = 2
const ACTION_GO_GATHER: int = 3
const ACTION_BUILD: int = 6
const ACTION_GO_BUILD: int = 7
const ACTION_REST: int = 100
const ACTION_WORK_INIT: int = 101
const ACTION_WORK: int = 102
const ACTION_ENTER_SHOP: int = 201
const ACTION_ENTER_OWN_CASTLE: int = 202
const ACTION_ENTER_ALLY_CASTLE: int = 203
const ACTION_PICKUP_TREASURE: int = 204
const ACTION_GIVE: int = 205
const ACTION_SELL_CASTLE: int = 206
const ACTION_SELL_MARKET: int = 207
const ACTION_ATTACK_CHAR: int = 300
const ACTION_ATTACK_HOUSE: int = 301
const ACTION_ATTACK_CASTLE: int = 302
const ACTION_ATTACK_GROUND: int = 303
const ACTION_RESURRECT: int = 400
const ACTION_CRAFT: int = 500
const ACTION_PREPARE_SERVICE: int = 600

# ---------------------------------------------------------------- VB constants
const IntervalesActions: float = 10.0
const VitesseAction: float = 400.0
const VitesseConstruction: float = 3.0 / (VitesseAction / 400.0)
const VitesseFabricationObjet: float = 0.1 / (VitesseAction / 400.0)
const VitesseFatigueDeplacement: float = 0.001 / (VitesseAction / 400.0) * IntervalesActions
const VitesseDemoralisationDeplacement: float = 0.0
const VitesseFatigueTravail: float = 10.0 / (VitesseAction * 4.0) / 20.0 * IntervalesActions * 0.8
const VitesseDemoralisationTravail: float = 2.0 / (VitesseAction * 4.0) / 20.0 * IntervalesActions * 0.8
const VitesseFatigueConstruction: float = 10.0 / (VitesseAction * 4.0) / 20.0 * IntervalesActions * 0.8
const VitesseDemoralisationConstruction: float = 2.0 / (VitesseAction * 4.0) / 20.0 * IntervalesActions * 0.8
const VitesseFatigueFabrication: float = 10.0 / (VitesseAction * 4.0) / 20.0 * IntervalesActions * 0.8
const VitesseDemoralisationFabrication: float = 2.0 / (VitesseAction * 4.0) / 20.0 * IntervalesActions * 0.8
const VitesseFatigueCombat: float = 0.0125 / (VitesseAction / 400.0) * IntervalesActions
const VitesseDemoralisationCombat: float = 0.0025 / (VitesseAction / 400.0) * IntervalesActions
const VitesseGenerationRessources: float = 1.0 / (VitesseAction / 400.0)
const VitesseRecuperationVie: float = 0.075 / 20.0 / (VitesseAction / 400.0) * IntervalesActions
const VitesseRecuperationEnergie: float = 0.1 / 20.0 / (VitesseAction / 400.0) * IntervalesActions
const VitesseRecuperationMagie: float = 0.2 / 20.0 / 2.0 / (VitesseAction / 400.0) * IntervalesActions
const VitesseRecuperationMoral: float = 0.05 / 20.0 / (VitesseAction / 400.0) * IntervalesActions
const VitesseRecuperationAttaque: float = 1.25
const VitesseRecuperationDefense: float = 0.75
const VitesseRegenerationVieEnAttente: float = 0.001 / 20.0 / (VitesseAction / 400.0) * IntervalesActions
const VitesseRegenerationEnergieEnAttente: float = 0.001 / 20.0 / (VitesseAction / 400.0) * IntervalesActions
const VitesseRegenerationMagieEnAttente: float = 0.0
const VitesseRegenerationMoralEnAttente: float = 0.0
const VitesseRegenerationVieEnRepos: float = 0.002 / 20.0 / (VitesseAction / 400.0) * IntervalesActions
const VitesseRegenerationEnergieEnRepos: float = 0.002 / 20.0 / (VitesseAction / 400.0) * IntervalesActions
const VitesseRegenerationMagieEnRepos: float = 0.0
const VitesseRegenerationMoralEnRepos: float = 0.0005 / 20.0 / (VitesseAction / 400.0) * IntervalesActions
const VitesseDeplacementFantome: int = 6
const VitesseResurrectionDepart: float = 0.25 * IntervalesActions
const CoefExpVie: float = 20.0
const CoefExpEnergie: float = 20.0
const CoefExpMagie: float = 20.0
const CoefExpMoral: float = 20.0
const CoefExpAttaque: float = 400.0
const CoefExpDefense: float = 250.0
const CoefExpCompSpeciales: float = 20.0
const CoefExpCompConstruction: float = 0.00075
const CoefExpCompConstructionObjet: float = 0.05
const CoefExpCompDestruction: float = 0.0025
const CoefExpCompDestructionObjet: float = 1.0
const CoefExpCompCoupCritique: float = 0.00125 * 4.0 * 4.0
const CoefExpCompCoupCritiqueObjet: float = 1.0
const CoefExpCompMarchandage: float = 0.02 / 20.0
const CoefExpCompMarchandageObjet: float = 1.0
const CoefExpCompRessources: float = 15.0
const CoefExpCompObjets: float = 20.0
const CoefExpCompObjetsFabrication: float = 0.0025
const CoefExpCompObjetsVie: float = 0.2
const CoefExpCompObjetsEnergie: float = 2.0
const CoefExpCompObjetsMagie: float = 0.2
const CoefExpCompObjetsMoral: float = 10.0
const CoefExpCompObjetsAttaque: float = 0.1
const CoefExpCompObjetsDefense: float = 0.16
const CoefExpCompObjetsResistance: float = 0.2
const CoefExpCompObjetsBonus: float = 1.0
const CoefExpCompPorteeBonus: float = 0.25
const CoefExpCompSurfaceBonus: float = 0.25
const CoefExpCompArmureBonus: float = 0.0
const CoefExpCompServices: float = 20.0
const NombreAttitudes: int = 5
const NombreFormations: int = 5

# Gestion_Niveau targets (the VB ByRef argument sets)
const LV_VIE: int = 0
const LV_ENERGIE: int = 1
const LV_MAGIE: int = 2
const LV_MORAL: int = 3
const LV_ATTAQUE: int = 4
const LV_DEFENSE: int = 5
const LV_RESSOURCE: int = 6
const LV_SERVICE: int = 7
const LV_OBJET: int = 8
const LV_SPECIALE: int = 9

# ---------------------------------------------------------------- Identity
var id: int = 0                      # Numero
var spawn_gen: int = 0               # incremented on each init() so pooled slot reuse is not lerped
var name: String = ""                # Nom
var race_idx: int = 0                # Race
var female: bool = false             # Feminin
var joueur: int = 0                  # Joueur (>0: human player number)
var fief_id: int = 0                 # NumeroFief
var team_id: int = 1                 # NumeroEquipe
var master_id: int = -1              # NumeroChef (>=0 => Invocation)
var incommandable: bool = false      # Incommandable
var master_offset_x: int = 0         # ChefDecalageX
var master_offset_y: int = 0         # ChefDecalageY
var master_pos_x: int = 0            # ChefPositionX
var master_pos_y: int = 0            # ChefPositionY
var attitude: int = 0                # Attitude
var formation: int = 0               # Formation
var emperor: bool = false            # Empereur
var soldiers_count: int = 0          # NombreSoldats
var protege: bool = false            # Protege
var title_idx: int = 0               # Titre
var is_player: bool = false          # ControleJoueur-ish: the local human's hero
var control_player: bool = false     # ControleJoueur

# ---------------------------------------------------------------- Position / movement
var x: float = 0.0                   # PositionX (Long)
var y: float = 0.0                   # PositionY (Long)
var width: int = 24                  # Largeur
var height: int = 32                 # Hauteur
var base_step: int = 4               # LongueurPas (race speed)
var max_step_len: int = 16           # LongueurPasMax
var acceleration: int = 1            # Acceleration
var bonus_move: int = 0              # BonusDeplacement
var bonus_speed: int = 0             # BonusVitesse
var walk_step: int = 0               # NumeroPas
var dir_x: int = 0                   # DirectionX
var dir_y: int = 0                   # DirectionY
var target_ground_x: int = 0         # CibleX
var target_ground_y: int = 0         # CibleY
var facing: int = 0                  # Direction (0 arrived, 1 up, 2 right, 3 down, 4 left)
var moving: bool = false             # EnDeplacement
var stun_ticks: float = 0.0          # DureeImmobilisation
var step_len: int = 0                # Longueur_Pas
var step_len_tmp: int = 0            # Longueur_PasTemp
var immobile: bool = false           # Immobile
var path_x: Array[int] = []          # CheminX (1-based in VB, 0-based here)
var path_y: Array[int] = []          # CheminY
var path_dir_x: int = 0              # CheminDirectionX
var path_dir_y: int = 0              # CheminDirectionY
var path_complete: bool = false      # CheminComplet

# ---------------------------------------------------------------- Flags / locations
var in_own_house: bool = false       # DansSaMaison
var in_other_house: bool = false     # DansUneMaison
var in_own_castle: bool = false      # DansSonChateau
var in_other_castle: bool = false    # DansUnChateau

# ---------------------------------------------------------------- Actions & targets
var action: int = ACTION_IDLE        # Action
var target_house_id: int = 0         # IndiceMaison
var target_castle_id: int = 0        # IndiceChateau
var target_char_id: int = 0          # IndicePerso
var target_resource_id: int = 0      # IndiceRessource
var target_treasure_id: int = 0      # IndiceTresor (index into sim.treasures)
var current_resource: int = -1       # RessourceCourante
var current_service: int = 0         # ServiceCourant
var craft_idx: int = 0               # IndiceObjet (slot in the factory list)
var craft_progress: float = 0.0      # EtatFabricationObjet

# ---------------------------------------------------------------- AI
var is_ai: bool = false              # IA
var choose_ai: bool = false          # ChoisirIA
var choose_ai_script: bool = false   # ChoisirIAScript
var ai_file: String = ""             # FichierIA
var ai_script_file: String = ""      # FichierIAScript
var ai_number: int = 0               # NumeroIA
var equip_level: int = 0             # IA_Equiper
var ai_eat: bool = true              # IA_Manger
var ai_pacific: bool = false         # IA_Pacifique
var ai_reckless: bool = false        # IA_Temeraire
var ai_protector: bool = false       # IA_Protecteur
var ai_egoist: bool = false          # IA_Egoiste
var berserk: int = 0                 # Berserk
var bonus_berserk: int = 0           # BonusBerserk
var ai_order: int = 0                # IA_Ordre
var ai_target_id: int = 0            # IA_Cible
var ai_state: Dictionary = {}        # JeuIA3 / ClsJeuIA2 runtime state

# ---------------------------------------------------------------- Appearance (display only)
var appearance_idx: int = 0          # Apparence
var choose_appearance: bool = false  # ChoisirApparence
var appearance_chosen: int = 0       # ApparenceChoisie
var appearance_locked: bool = false  # ApparenceVerouillee
var appearance_files: Array[String] = []
var race_sprite_file: String = ""
var appearance_overlays: Array[Dictionary] = []  # { "obj_idx", "is_mount" }
var mount_obj_idx: int = -1
var mount_index: int = 0             # Monture
var app_width: int = 0               # ApparenceLargeur
var app_height: int = 0              # ApparenceHauteur
var app_dx_tmp: int = 0              # ApparenceDecalageXTemp
var app_dy_tmp: int = 0              # ApparenceDecalageYTemp
var app_dx: Array[int] = [0, 0, 0, 0, 0]
var app_dy: Array[int] = [0, 0, 0, 0, 0]
var app_fg: Array[bool] = [false, false, false, false, false]

# ---------------------------------------------------------------- Life / experience
var gain_experience: bool = true     # GainExperience
var resurrection_timer: float = 0.0  # DureeRessurection
var resurrection_lives: int = -1     # ResurrectionNombre
var resurrection_speed: float = VitesseResurrectionDepart  # VitesseResurrection
var speech_text: String = ""         # Commentaires
var speech_enabled: bool = true      # Parole
var specific_comment: bool = false   # CommentairesSpecifique
var specific_comment_idx: int = 0    # CommentairesSpecifiqueIndice
var speech_time: float = 0.0         # TempsDernierCommentaire (seconds)
var speech_timer: int = 0            # UI-only countdown (kept for the HUD)
var full_restore: bool = false       # RestaurationComplete

var hp: float = 0.0                  # Vie
var max_hp: int = 0                  # MaxVie
var bonus_max_hp: int = 0            # BonusMaxVie
var hp_regen_pool: float = 0.0       # RecuperationVie
var xp_hp: float = 0.0               # ExpVie
var lvl_hp: int = 0                  # NivVie
var xp_lvl_hp: float = 0.0           # ExpNivVie
var xp_next_hp: float = CoefExpVie   # ExpNivPlusVie

var energy: float = 0.0
var max_energy: int = 0
var bonus_max_energy: int = 0
var energy_regen_pool: float = 0.0
var xp_energy: float = 0.0
var lvl_energy: int = 0
var xp_lvl_energy: float = 0.0
var xp_next_energy: float = CoefExpEnergie

var magic: float = 0.0
var max_magic: int = 0
var bonus_max_magic: int = 0
var magic_regen_pool: float = 0.0
var xp_magic: float = 0.0
var lvl_magic: int = 0
var xp_lvl_magic: float = 0.0
var xp_next_magic: float = CoefExpMagie

var morale: float = 0.0
var max_morale: int = 0
var bonus_max_morale: int = 0
var morale_regen_pool: float = 0.0
var force_sort: int = 0                 # not in VB: strength of a spell in flight, 0 for the shot of a weapon (Sorts)
var entrave_fin: int = 0                # not in VB: duree_partie until which a trap holds it (Sorts)
var voile_fin: int = 0                  # ... until which a veil hides it (Techniques), 0: seen
var envol_debut: int = 0                # ... and between which a tornado carries it
var envol_fin: int = 0
var souffle_pret: int = 0              # not in VB: duree_partie from which it can breathe again (Souffles)
var arts_faits: int = 0                # ... how many times it has, in this fight
var repas_fin: int = 0                  # not in VB: duree_partie until which a meal of the inn helps it fight (Auberge)
var compagnon: int = 0                  # not in VB: a hired mercenary or a tame wolf (Auberge), 0: neither
var nourri_fin: int = 0                 # not in VB: duree_partie until which it is well fed (Peche)
var xp_morale: float = 0.0
var lvl_morale: int = 0
var xp_lvl_morale: float = 0.0
var xp_next_morale: float = CoefExpMoral

var attack: float = 0.0
var max_attack: int = 0
var bonus_max_attack: int = 0
var xp_attack: float = 0.0
var lvl_attack: int = 0
var xp_lvl_attack: float = 0.0
var xp_next_attack: float = CoefExpAttaque

var defense: float = 0.0
var max_defense: int = 0
var bonus_max_defense: int = 0
var xp_defense: float = 0.0
var lvl_defense: int = 0
var xp_lvl_defense: float = 0.0
var xp_next_defense: float = CoefExpDefense

# regeneration speeds (VitesseRegeneration*, BonusVitesseRegeneration*)
var regen_hp: float = 0.0
var regen_energy: float = 0.0
var regen_magic: float = 0.0
var regen_morale: float = 0.0
var bonus_regen_hp: float = 0.0
var bonus_regen_energy: float = 0.0
var bonus_regen_magic: float = 0.0
var bonus_regen_morale: float = 0.0

# ---------------------------------------------------------------- Combat
var attack_range: int = 0            # PorteeAttaque
var bonus_attack_range: int = 0      # BonusPorteeAttaque
var projectile_race: int = -1        # LanceProjectile
var projectile_count: int = 1        # NombreProjectiles
var attack_effect: int = -1          # EffetAttaque
var attack_resistance: int = -1      # AttaqueResistance
var bonus_attack_resistance: int = -1  # BonusAttaqueResistance
var aoe_radius: int = 0              # SurfaceAttaque
var bonus_aoe_radius: int = 0        # BonusSurfaceAttaque
var auto_attack: bool = false        # AttaqueAutomatique
var attack_cause_effect: int = -1    # AttaqueCauseEffet
var attack_cause_effects: Array[int] = []  # BonusAttaqueCauseEffet
var kamikaze: bool = false           # Kamikaze
var force_attack: bool = false       # ForcerAttaque
var cost_hp: float = 0.0             # PerteVie
var cost_energy: float = 0.0         # PerteEnergie
var cost_magic: float = 0.0          # PerteMagie
var cost_morale: float = 0.0         # PerteMoral
var cost_gold: float = 0.0           # PerteArgent
var cost_res_idx: int = 0            # PerteRessourceIndice
var cost_res_qty: float = 0.0        # PerteRessourceQuantite
var poison_dps: int = 0              # Poison
var poison_attacker_id: int = -1     # PoisonLanceur
var attack_cooldown: int = 0         # DureeRechargeAttaque
## Fired since the attack gauge was last full. VB's attack orders set
## ForcerAttaque, which fires at once whatever the gauge: clicking the target
## again and again fired a shot per click. An order forces the shot only
## when the gauge has refilled since the last one (the first strike stays
## immediate).
var en_recharge: bool = false
var attack_cooldown_max: int = 0     # DureeRechargeAttaqueMax
var attack_cooldown_obj: int = 0     # DureeRechargeAttaqueObjet
var armor: int = 0                   # Armure
var bonus_armor: int = 0             # BonusArmure
var is_projectile: bool = false      # Projectile
var projectile_target_type: int = 0  # ProjectileCible
var trample: int = 0                 # Pietinement
var unattackable: bool = false       # Inattaquable
var projectile_launched: int = -1    # NumeroProjectileLance
var projectiles_in_flight: int = 0   # ProjectileEnCours
var used_obj_idx: int = -1           # NumeroObjetUtilise

# ---------------------------------------------------------------- Economy
var gold: float = 0.0                # Argent
var resources: PackedFloat64Array = PackedFloat64Array()  # Ressources
var max_resources_arr: PackedInt32Array = PackedInt32Array()  # MaxRessources (resource "carac")
var bonus_max_resources_race: int = 0  # BonusMaxRessourcesRace
var bonus_max_resources_obj: int = 0   # BonusMaxRessourcesObjet
var gen_enabled: bool = false        # GenerationRessources
var gen_gold: float = 0.0            # GainArgent
var gen_resources: PackedFloat64Array = PackedFloat64Array()  # GainRessource

# ---------------------------------------------------------------- Skills
var special_skills: PackedInt32Array = PackedInt32Array()        # CaracSpeciales
var xp_special_skills: PackedFloat64Array = PackedFloat64Array()  # ExpSpeciales
var lvl_special_skills: PackedInt32Array = PackedInt32Array()     # NivSpeciales
var bonus_special_skills: PackedInt32Array = PackedInt32Array()   # BonusNivSpeciales
var xp_lvl_special_skills: PackedFloat64Array = PackedFloat64Array()
var xp_next_special_skills: PackedFloat64Array = PackedFloat64Array()

var xp_resource_skills: PackedFloat64Array = PackedFloat64Array()  # ExpRessources
var resource_skills: PackedInt32Array = PackedInt32Array()         # NivRessources
var bonus_resource_skills: PackedInt32Array = PackedInt32Array()   # BonusNivRessources
var xp_lvl_resource_skills: PackedFloat64Array = PackedFloat64Array()
var xp_next_resource_skills: PackedFloat64Array = PackedFloat64Array()

var service_skills: PackedInt32Array = PackedInt32Array()          # CaracServices
var xp_service_skills: PackedFloat64Array = PackedFloat64Array()
var lvl_service_skills: PackedInt32Array = PackedInt32Array()
var bonus_service_skills: PackedInt32Array = PackedInt32Array()
var xp_lvl_service_skills: PackedFloat64Array = PackedFloat64Array()
var xp_next_service_skills: PackedFloat64Array = PackedFloat64Array()

var object_skills_start: int = 20                                  # CaracObjetsDepart
var object_skills: PackedInt32Array = PackedInt32Array()           # CaracObjets
var xp_object_skills: PackedFloat64Array = PackedFloat64Array()
var lvl_object_skills: PackedInt32Array = PackedInt32Array()
var bonus_object_skills: PackedInt32Array = PackedInt32Array()
var xp_lvl_object_skills: PackedFloat64Array = PackedFloat64Array()
var xp_next_object_skills: PackedFloat64Array = PackedFloat64Array()

var base_resistances: PackedFloat32Array = PackedFloat32Array()    # Resistances
var bonus_resistances: PackedFloat32Array = PackedFloat32Array()   # BonusResistances

var coef_race_hp: float = 1.0
var coef_race_energy: float = 1.0
var coef_race_magic: float = 1.0
var coef_race_morale: float = 1.0
var coef_race_attack: float = 1.0
var coef_race_defense: float = 1.0
var coef_race_spec: PackedFloat32Array = PackedFloat32Array()
var coef_race_res: PackedFloat32Array = PackedFloat32Array()
var coef_race_srv: PackedFloat32Array = PackedFloat32Array()
var coef_race_obj: PackedFloat32Array = PackedFloat32Array()

# ---------------------------------------------------------------- Objects
var selected_obj_idx: int = -1       # ObjetSelectionne
var selected_res_flag: bool = false  # RessourceSelectionne
var selected_resources: Dictionary = {}  # RessourcesSelectionnes (res_idx -> qty)
var selected_gold: float = 0.0       # ArgentSelectionne
var selected_from_house: bool = false
var equipped: Array[int] = []        # ObjetsEquipes(i).Numero
var equipped_count: Array[int] = []  # ObjetsEquipes(i).Nombre
var inventory: Array[Dictionary] = []  # ObjetsInventaires: { obj_idx, count }
var temp_effects: Array[Dictionary] = []  # EffetsTemp: { obj_idx, duration, max_duration, owner_id }
var cooldowns: Array[Dictionary] = []     # EffetsRecharge: { obj_idx, remaining }
var bestiary: Dictionary = {}        # Bestiaire (race -> kills)
var vitality: float = 1.0            # Vitalite
var bonus_vitality: float = 0.0      # BonusVitalite
var flying: bool = false             # Volant
var bonus_flying: bool = false       # BonusVolant

var kills_chars: int = 0             # FragsPersos
var kills_buildings: int = 0         # FragsBatiments
var kills_castles: int = 0           # FragsChateaux
var deaths: int = 0                  # Morts

# UI-only state kept from the previous port
var auto_restore: Array[bool] = [false, false, false, false]
var auto_restore_thresholds: Array[float] = [1.0, 0.5, 0.5, 0.5]
var auto_service: bool = false
var obj_hotkeys: Dictionary = {}

# ================================================================= helpers
func _S():
	return VB.sim


func _n_res() -> int:
	return GameDB.resources.size()


func _cfg(key: String, def):
	return GameDB.persos_cfg.get(key, def)


func _house(i: int) -> VendettaBuilding:
	var S = VB.sim
	if S != null and i >= 0 and i < S.houses.size():
		return S.houses[i]
	return null


func _castle(i: int) -> VendettaBuilding:
	var S = VB.sim
	if S != null and i >= 0 and i < S.castles.size():
		return S.castles[i]
	return null


func _perso(i: int) -> VendettaCharacter:
	var S = VB.sim
	if S != null and i >= 0 and i < S.characters.size():
		return S.characters[i]
	return null


func _fief(i: int) -> Fief:
	var S = VB.sim
	if S != null and i >= 0 and i < S.fiefs.size():
		return S.fiefs[i]
	return null


func _msg(n: int) -> String:
	var S = VB.sim
	if S != null:
		return S.commentaire_message(n, self)
	return ""


# Slot helpers (ClsJeuObjet)
func _eq_actif(i: int) -> bool:
	return i >= 0 and i < equipped.size() and equipped[i] >= 0


func _inv_actif(i: int) -> bool:
	return i >= 0 and i < inventory.size() and int(inventory[i]["obj_idx"]) >= 0


func _eq_num(i: int) -> int:
	if i >= 0 and i < equipped.size():
		return equipped[i]
	return -1


func _eq_cat(i: int) -> int:
	# slot.Categorie (0 when empty)
	return int(VB.of(_eq_num(i), "category", 0)) if _eq_actif(i) else 0


func _eq_comp(i: int) -> int:
	return int(VB.of(_eq_num(i), "skill_idx", 0)) if _eq_actif(i) else 0


## Cached Integer copies on the slot (ClsJeuObjet.Charger stores Integers).
func _eq_int(i: int, key: String) -> int:
	return VB.clng(float(VB.of(_eq_num(i), key, 0))) if _eq_actif(i) else 0


func _eq_float(i: int, key: String) -> float:
	return float(VB.of(_eq_num(i), key, 0.0)) if _eq_actif(i) else 0.0


func _eq_dict(i: int, key: String, idx: int) -> float:
	if not _eq_actif(i):
		return 0.0
	return float(VB.dget(VB.of(_eq_num(i), key, {}), idx, 0))


func _eq_perte_si_attaque(i: int) -> bool:
	if not _eq_actif(i):
		return false
	var o: Dictionary = VB.obj(_eq_num(i))
	return float(o.get("cost_hp", 0.0)) > 0.0 \
		or float(o.get("cost_energy", 0.0)) > 0.0 \
		or float(o.get("cost_magic", 0.0)) > 0.0 \
		or float(o.get("cost_morale", 0.0)) > 0.0 \
		or bool(o.get("single_use", false)) \
		or float(o.get("cost_gold", 0)) > 0.0 \
		or (int(o.get("cost_res_idx", 0)) >= 0 and float(o.get("cost_res_qty", 0.0)) > 0.0)


func _slot_charger_eq(i: int, obj_idx: int) -> void:
	equipped[i] = obj_idx
	equipped_count[i] = 1


func _slot_decharger_eq(i: int) -> void:
	if equipped_count[i] > 1:
		equipped_count[i] -= 1
	else:
		equipped[i] = -1
		equipped_count[i] = 0


func _slot_charger_inv(i: int, obj_idx: int) -> void:
	inventory[i]["obj_idx"] = obj_idx
	inventory[i]["count"] = 1


func _slot_decharger_inv(i: int) -> void:
	if int(inventory[i]["count"]) > 1:
		inventory[i]["count"] = int(inventory[i]["count"]) - 1
	else:
		inventory[i]["obj_idx"] = -1
		inventory[i]["count"] = 0


# ================================================================= Init
## ClsJeuPerso.Init
func init(p_id: int) -> void:
	id = p_id
	spawn_gen += 1
	walk_step = VB.vint(VB.rnd() * 3.0)
	choose_appearance = false
	gold = 0.0
	attitude = 0
	compagnon = 0
	repas_fin = 0
	master_id = -1
	used_obj_idx = -1
	force_sort = 0
	projectile_launched = -1
	selected_obj_idx = -1
	selected_res_flag = false
	selected_resources.clear()
	selected_gold = 0.0
	aoe_radius = 0
	kills_chars = 0
	kills_buildings = 0
	kills_castles = 0
	deaths = 0
	resurrection_lives = -1
	resurrection_speed = VitesseResurrectionDepart
	kamikaze = false
	is_projectile = false
	trample = 0
	unattackable = false
	attack_cooldown = 0
	projectile_count = 1
	target_resource_id = 0
	target_castle_id = fief_id
	target_char_id = id
	init_carac()
	hp = float(max_hp)
	energy = float(max_energy)
	magic = float(max_magic)
	morale = float(max_morale)
	attack = float(max_attack)
	defense = float(max_defense)
	var nr: int = _n_res()
	resources.resize(nr)
	resources.fill(0.0)
	gen_enabled = false
	gen_gold = 0.0
	gen_resources.resize(nr)
	gen_resources.fill(0.0)
	var nrs: int = GameDB.resistances.size()
	base_resistances.resize(nrs)
	base_resistances.fill(0.0)
	bonus_resistances.resize(nrs)
	bonus_resistances.fill(0.0)
	_init_competences()
	var neq: int = int(_cfg("equip_slots", 11))
	equipped.resize(neq)
	equipped.fill(-1)
	equipped_count.resize(neq)
	equipped_count.fill(0)
	var ninv: int = int(_cfg("inv_slots", 32))
	inventory.clear()
	for _i in range(ninv):
		inventory.append({"obj_idx": -1, "count": 0})
	effet_temp_effacer_tout()
	effet_recharge_effacer_tout()
	changer_race_personnage(0)
	ajuster_bonus()
	calculer_vitalite()
	bestiary.clear()
	is_ai = false   # before the stop, which would let the AI decide for who was there
	arreter()
	ai_state = {}
	choose_ai = false
	choose_ai_script = false


## ClsJeuPerso.Init_Carac
func init_carac() -> void:
	var cv: float = 1.0
	var ce: float = 1.0
	var cm: float = 1.0
	var cmo: float = 1.0
	var ca: float = 1.0
	var cd: float = 1.0
	if bonus_max_hp > 0 and bonus_max_energy > 0 and bonus_max_magic > 0 and bonus_max_morale > 0 and bonus_max_attack > 0 and bonus_max_defense > 0:
		cv = hp / bonus_max_hp
		ce = energy / bonus_max_energy
		cm = magic / bonus_max_magic
		cmo = morale / bonus_max_morale
		ca = attack / bonus_max_attack
		cd = defense / bonus_max_defense
	speech_enabled = true
	flying = false
	gain_experience = true
	choose_ai = false
	equip_level = 0
	ai_eat = true
	ai_pacific = false
	ai_reckless = false
	ai_protector = false
	ai_egoist = false
	berserk = 0
	max_hp = int(_cfg("max_hp", 20))
	hp = bonus_max_hp * cv
	max_energy = int(_cfg("max_energy", 20))
	energy = bonus_max_energy * ce
	max_magic = int(_cfg("max_magic", 20))
	magic = bonus_max_magic * cm
	max_morale = int(_cfg("max_morale", 20))
	morale = bonus_max_morale * cmo
	xp_hp = 0.0; lvl_hp = 0; xp_lvl_hp = 0.0; xp_next_hp = CoefExpVie
	xp_energy = 0.0; lvl_energy = 0; xp_lvl_energy = 0.0; xp_next_energy = CoefExpEnergie
	xp_magic = 0.0; lvl_magic = 0; xp_lvl_magic = 0.0; xp_next_magic = CoefExpMagie
	xp_morale = 0.0; lvl_morale = 0; xp_lvl_morale = 0.0; xp_next_morale = CoefExpMoral
	xp_attack = 0.0; lvl_attack = 0; xp_lvl_attack = 0.0; xp_next_attack = CoefExpAttaque
	xp_defense = 0.0; lvl_defense = 0; xp_lvl_defense = 0.0; xp_next_defense = CoefExpDefense
	max_attack = int(_cfg("attack", 20))
	attack = bonus_max_attack * ca
	attack_range = int(_cfg("attack_range", 0))
	max_defense = int(_cfg("defense", 20))
	defense = bonus_max_defense * cd
	base_step = int(_cfg("speed", 4))
	max_step_len = 16
	acceleration = int(_cfg("acceleration", 1))
	_init_competences()


func _init_competences() -> void:
	var ns: int = GameDB.special_skills.size()
	var spec0: int = int(_cfg("start_special_lvl", 20))
	special_skills.resize(ns); special_skills.fill(spec0)
	xp_special_skills.resize(ns); xp_special_skills.fill(0.0)
	lvl_special_skills.resize(ns); lvl_special_skills.fill(0)
	bonus_special_skills.resize(ns); bonus_special_skills.fill(0)
	xp_lvl_special_skills.resize(ns); xp_lvl_special_skills.fill(0.0)
	xp_next_special_skills.resize(ns); xp_next_special_skills.fill(CoefExpCompSpeciales)
	var nr: int = _n_res()
	max_resources_arr.resize(nr); max_resources_arr.fill(int(_cfg("max_resources", 20)))
	xp_resource_skills.resize(nr); xp_resource_skills.fill(0.0)
	resource_skills.resize(nr); resource_skills.fill(0)
	bonus_resource_skills.resize(nr); bonus_resource_skills.fill(0)
	xp_lvl_resource_skills.resize(nr); xp_lvl_resource_skills.fill(0.0)
	xp_next_resource_skills.resize(nr); xp_next_resource_skills.fill(CoefExpCompRessources)
	var nsv: int = maxi(0, GameDB.services.size() - 1)
	var srv0: int = int(_cfg("start_service_lvl", 20))
	service_skills.resize(nsv); service_skills.fill(srv0)
	xp_service_skills.resize(nsv); xp_service_skills.fill(0.0)
	lvl_service_skills.resize(nsv); lvl_service_skills.fill(0)
	bonus_service_skills.resize(nsv); bonus_service_skills.fill(0)
	xp_lvl_service_skills.resize(nsv); xp_lvl_service_skills.fill(0.0)
	xp_next_service_skills.resize(nsv); xp_next_service_skills.fill(CoefExpCompServices)
	object_skills_start = int(_cfg("start_object_lvl", 20))
	var no: int = GameDB.object_skills.size()
	object_skills.resize(no); object_skills.fill(object_skills_start)
	xp_object_skills.resize(no); xp_object_skills.fill(0.0)
	lvl_object_skills.resize(no); lvl_object_skills.fill(0)
	bonus_object_skills.resize(no); bonus_object_skills.fill(0)
	xp_lvl_object_skills.resize(no); xp_lvl_object_skills.fill(0.0)
	xp_next_object_skills.resize(no); xp_next_object_skills.fill(CoefExpCompObjets)


## ClsJeuPerso.Changer_Race_Personnage
func changer_race_personnage(index: int, sans_equipement: bool = false) -> void:
	var cv: float = 0.0
	var ce: float = 0.0
	var cm: float = 0.0
	var cmo: float = 0.0
	var ca: float = 0.0
	var cd: float = 0.0
	if bonus_max_hp > 0: cv = hp / bonus_max_hp
	if bonus_max_energy > 0: ce = energy / bonus_max_energy
	if bonus_max_magic > 0: cm = magic / bonus_max_magic
	if bonus_max_morale > 0: cmo = morale / bonus_max_morale
	if bonus_max_attack > 0: ca = attack / bonus_max_attack
	if bonus_max_defense > 0: cd = defense / bonus_max_defense
	var r: Dictionary = VB.race(index)
	race_idx = index
	female = VB.rnd() > 0.5 and not bool(r.get("restrict_female", false))
	if joueur <= 0:
		if bool(r.get("random_name", false)):
			name = GameDB.get_random_name(female)
		else:
			name = GameDB.get_race_name(index, female)
	width = int(r.get("width", 24))
	height = int(r.get("height", 32))
	choose_appearance = bool(r.get("define_appearance", false))
	appearance_locked = bool(r.get("appearance_locked", false))
	max_hp = int(r.get("hp", 20))
	max_energy = int(r.get("energy", 20))
	max_magic = int(r.get("magic", 20))
	max_morale = int(r.get("morale", 20))
	max_attack = int(r.get("attack", 20))
	max_defense = int(r.get("defense", 20))
	coef_race_hp = float(r.get("coef_hp", 1.0))
	coef_race_energy = float(r.get("coef_energy", 1.0))
	coef_race_magic = float(r.get("coef_magic", 1.0))
	coef_race_morale = float(r.get("coef_morale", 1.0))
	coef_race_attack = float(r.get("coef_attack", 1.0))
	coef_race_defense = float(r.get("coef_defense", 1.0))
	regen_hp = float(r.get("regen_hp", 0.0))
	regen_energy = float(r.get("regen_energy", 0.0))
	regen_magic = float(r.get("regen_magic", 0.0))
	regen_morale = float(r.get("regen_morale", 0.0))
	full_restore = bool(r.get("full_restore", false))
	coef_race_spec = PackedFloat32Array(r.get("coef_comp_special_arr", []))
	coef_race_res = PackedFloat32Array(r.get("coef_comp_resource_arr", []))
	coef_race_srv = PackedFloat32Array(r.get("coef_comp_service_arr", []))
	coef_race_obj = PackedFloat32Array(r.get("coef_comp_object_arr", []))
	var rres: Array = r.get("resistances", [])
	for i in range(base_resistances.size()):
		base_resistances[i] = float(rres[i]) if i < rres.size() else GameDB.res_default
	gain_experience = bool(r.get("experience", false))
	flying = bool(r.get("flying", false))
	speech_enabled = bool(r.get("speech", false))
	specific_comment = int(r.get("specific_comment", -1)) > 0
	specific_comment_idx = int(r.get("specific_comment", -1))
	bonus_max_resources_race = int(r.get("bonus_max_resources", 0))
	attack_range = int(r.get("attack_range", 0))
	attack_effect = int(r.get("attack_effect", -1))
	attack_cause_effect = int(r.get("attack_cause_effect", -1))
	attack_resistance = int(r.get("attack_resistance", -1))
	armor = int(r.get("armor", 0))
	base_step = int(r.get("speed", 4))
	immobile = base_step == 0
	acceleration = int(r.get("acceleration", 1))
	aoe_radius = int(r.get("aoe_radius", 0))   # not in VB: Sorts.PROJECTILES
	kamikaze = bool(r.get("kamikaze", false))
	incommandable = bool(r.get("ia_incommandable", false))
	if not sans_equipement:
		var sres: Array = r.get("start_resources_arr", [])
		for i in range(mini(_n_res(), sres.size())):
			if resources[i] < float(sres[i]):
				resources[i] = float(sres[i])
		var eq: Array = r.get("equipment", [])
		if eq.size() > 0:
			for o in eq:
				objet_ajouter_inventaire(int(o), equip_level > 0)
			actualiser_bonus()
	for i in range(equipped.size()):
		if _eq_actif(i):
			if bool(VB.of(_eq_num(i), "mount", false)) and not bool(VB.race(race_idx).get("use_mount", false)):
				objet_ranger(i)
	ajuster_bonus()
	trample = int(r.get("trample", 0))
	unattackable = bool(r.get("unattackable", false))
	equip_level = int(r.get("equip_level", 0))
	ai_eat = bool(r.get("ia_eat", false))
	ai_pacific = bool(r.get("ia_pacific", false))
	ai_reckless = bool(r.get("ia_reckless", false))
	ai_protector = bool(r.get("ia_protector", false))
	ai_egoist = bool(r.get("ia_selfish", false))
	berserk = int(r.get("ia_berserk", 0))
	var iaf: String = str(r.get("ia_file", ""))
	if iaf != "":
		choose_ai = true
		ai_file = iaf
	else:
		choose_ai = false
		ai_file = ""
	if cv > 0.0: hp = bonus_max_hp * cv
	if ce > 0.0: energy = bonus_max_energy * ce
	if cm > 0.0: magic = bonus_max_magic * cm
	if cmo > 0.0: morale = bonus_max_morale * cmo
	if ca > 0.0: attack = bonus_max_attack * ca
	if cd > 0.0: defense = bonus_max_defense * cd
	randomize_appearance()


## ClsJeuPerso.Changer_Race_Personnage_Equipement
func changer_race_personnage_equipement() -> void:
	var objs: Array = VB.race(race_idx).get("objects", [])
	for jv in objs:
		var j: int = int(jv)
		if int(VB.of(j, "treasure_points", 0)) <= 0:
			if bool(VB.of(j, "morph_appearance", false)):
				choose_appearance = false
				appearance_idx = 0
			objet_ajouter_inventaire(j, equip_level > 0)
	objets_utilisation_automatique()


## ClsJeuPerso.Objets_Utilisation_Automatique
func objets_utilisation_automatique() -> void:
	for i in range(inventory.size()):
		if _inv_actif(i):
			if bool(VB.of(int(inventory[i]["obj_idx"]), "auto_use", false)):
				objet_equiper(i)
				if VB.sim != null:
					VB.sim.gestion_utilisation_speciale()


func changer_attitude() -> void:
	attitude += 1
	if attitude >= NombreAttitudes:
		attitude = 0


func changer_formation() -> void:
	formation += 1
	if formation >= NombreFormations:
		formation = 0


## Display-only: picks the layered/sprite appearance files for the race.
func randomize_appearance() -> void:
	appearance_files.clear()
	race_sprite_file = ""
	var r: Dictionary = VB.race(race_idx)
	if r.is_empty():
		return
	var n_cat: int = int(r.get("appearance_categories", 0))
	if n_cat > 0:
		var dirs: Array = r["appearance_dirs_f"] if female else r["appearance_dirs_m"]
		for d in dirs:
			var files: Array[String] = GameDB.list_appearance_files(str(d))
			# Glowing eyes are a player's choice, not something seen in every village
			files = files.filter(func(f: String) -> bool: return not f.to_lower().begins_with("lueur"))
			if not files.is_empty():
				var tirage: int = randi()
				appearance_files.append(Coiffures.au_hasard(files, tirage) if str(d).to_lower().contains("cheveux") else files[tirage % files.size()])
			else:
				appearance_files.append("")
	if n_cat <= 0 or bool(r.get("define_appearance", false)):   # these are seen in their fixed sheet, unless their player chooses
		var pdir: String = str(r["appearance_path_f"] if female else r["appearance_path_m"])
		if not pdir.is_empty():
			var norm_dir: String = pdir.replace("\\", "/")
			if not norm_dir.to_lower().begins_with("persos/") and not norm_dir.to_lower().begins_with("apparences/"):
				norm_dir = "persos/" + norm_dir
			var files: Array[String] = GameDB.list_appearance_files(norm_dir)
			if not files.is_empty():
				race_sprite_file = files[randi() % files.size()]


# ================================================================= Commands
## Entry point used by Rentrer_Maison/Aller_Maison/Rentrer_Chateau/Aller_Chateau.
func _entry_x(b: VendettaBuilding) -> int:
	return VB.clng(b.x + b.width / 2.0 - width / 2.0 + b.entry_x)


func _entry_y(b: VendettaBuilding) -> int:
	return VB.clng(b.y + b.height / 2.0 - height / 2.0 + b.entry_y)


func _ordonner_chargez(sans_commentaire: bool = false) -> void:
	if VB.sim != null:
		VB.sim.dialogue.ordonner_chargez(id, -1, -1, false, false, false, sans_commentaire)


## Aller_A
func aller_a(px: int, py: int, sans_commentaire: bool = false) -> void:
	dir_x = px
	dir_y = py
	orienter_direction(dir_x, dir_y)
	action = 1
	set_visible(true)
	if soldiers_count > 0:
		if is_alive():
			_ordonner_chargez(sans_commentaire)


## Arreter
func arreter() -> void:
	dir_x = int(x)
	dir_y = int(y)
	decelerer()
	if in_own_house:
		action = 100
	else:
		action = 0
	current_resource = -1
	if is_ai and is_visible():
		if VB.sim != null and VB.sim.ai != null:
			VB.sim.ai.comportement_ia_persos(id, true)


func decelerer() -> void:
	step_len_tmp = 0


## Rentrer_Maison
func rentrer_maison(maison: VendettaBuilding, rentrer: bool = false) -> void:
	if maison.is_visible():
		dir_x = _entry_x(maison)
		dir_y = _entry_y(maison)
		orienter_direction(dir_x, dir_y)
		if (maison.built and maison.get_vie() == maison.max_hp) or not is_alive() or rentrer:
			action = 101
		else:
			action = 7
		target_house_id = maison.id
		set_visible(true)
	if soldiers_count > 0:
		if is_alive():
			_ordonner_chargez()


## Aller_Maison
func aller_maison(maison: VendettaBuilding, reparer: bool = false) -> void:
	if maison.is_visible():
		dir_x = _entry_x(maison)
		dir_y = _entry_y(maison)
		orienter_direction(dir_x, dir_y)
		if (maison.built and maison.get_vie() == maison.max_hp) or not is_alive() or not reparer:
			action = 201
		else:
			action = 7
		target_house_id = maison.id
		set_visible(true)
	if soldiers_count > 0:
		if is_alive():
			_ordonner_chargez()


## Rentrer_Chateau
func rentrer_chateau(chateau: VendettaBuilding) -> void:
	if not is_hostile():
		if chateau.is_visible():
			dir_x = _entry_x(chateau)
			dir_y = _entry_y(chateau)
			orienter_direction(dir_x, dir_y)
			action = 202
			set_visible(true)
		if soldiers_count > 0:
			if is_alive():
				_ordonner_chargez()


## Aller_Chateau
func aller_chateau(chateau: VendettaBuilding, indice: int) -> void:
	if chateau.is_visible():
		dir_x = _entry_x(chateau)
		dir_y = _entry_y(chateau)
		orienter_direction(dir_x, dir_y)
		action = 203
		target_castle_id = indice
		set_visible(true)
	if soldiers_count > 0:
		_ordonner_chargez()


## Aller_Ressource (VB uses LargeurRessource for both axes)
func aller_ressource(ressource: ResourceNode, indice: int, largeur_res: int, _hauteur_res: int) -> void:
	dir_x = VB.clng(ressource.x + largeur_res / 2.0 - width / 2.0)
	dir_y = VB.clng(ressource.y + largeur_res / 2.0 - height / 2.0)
	orienter_direction(dir_x, dir_y)
	target_resource_id = indice
	action = 3
	set_visible(true)
	if soldiers_count > 0:
		_ordonner_chargez()


## Aller_Tresor
func aller_tresor(tresor: Treasure, indice: int, largeur_t: int, _hauteur_t: int) -> void:
	dir_x = VB.clng(tresor.x + largeur_t / 2.0 - width / 2.0)
	dir_y = VB.clng(tresor.y + largeur_t / 2.0 - height / 2.0)
	orienter_direction(dir_x, dir_y)
	target_treasure_id = indice
	action = 204
	set_visible(true)
	if soldiers_count > 0:
		_ordonner_chargez()


## Aller_Donner
func aller_donner(indice: int) -> void:
	target_char_id = indice
	action = 205
	set_visible(true)


## Aller_Vendre
func aller_vendre(indice: int, marche: bool) -> void:
	var S = VB.sim
	if marche:
		if in_other_house and target_house_id == indice:
			S.fiefs[_perso(indice).fief_id].vendre_objets_selectionnees(self)
		else:
			aller_maison(S.houses[indice])
			action = 207
			set_visible(true)
	else:
		if fief_id == indice:
			if in_own_castle:
				S.fiefs[indice].vendre_objets_selectionnees(self)
			else:
				rentrer_chateau(S.castles[indice])
				action = 206
				set_visible(true)
		else:
			if in_other_castle and target_castle_id == indice:
				S.fiefs[indice].vendre_objets_selectionnees(self)
			else:
				aller_chateau(S.castles[indice], indice)
				action = 206
				set_visible(true)


## Attaquer_Perso
func attaquer_perso(indice: int) -> void:
	action = 300
	target_char_id = indice
	var h: VendettaBuilding = _house(target_house_id)
	if in_other_house and h != null and h.can_shoot and get_portee_attaque() > 0:
		var c: VendettaCharacter = _perso(indice)
		var pa: float = get_portee_attaque()
		if not (c.x + c.width >= x - pa and c.y + c.height >= y - pa and c.x <= x + width + pa and c.y <= y + height + pa):
			set_visible(true)
	else:
		set_visible(true)
	attack_cooldown = attack_cooldown_obj
	attack_cooldown_max = attack_cooldown_obj
	force_attack = not en_recharge
	if soldiers_count > 0:
		_ordonner_chargez()


## Attaquer_Maison
func attaquer_maison(indice: int) -> void:
	action = 301
	target_house_id = indice
	set_visible(true)
	attack_cooldown = attack_cooldown_obj
	attack_cooldown_max = attack_cooldown_obj
	force_attack = not en_recharge
	if soldiers_count > 0:
		_ordonner_chargez()


## Attaquer_Chateau
func attaquer_chateau(indice: int) -> void:
	action = 302
	target_castle_id = indice
	set_visible(true)
	attack_cooldown = attack_cooldown_obj
	attack_cooldown_max = attack_cooldown_obj
	force_attack = not en_recharge
	if soldiers_count > 0:
		_ordonner_chargez()


## Attaquer_Terrain
func attaquer_terrain(px: int, py: int, type_cible: int = 0) -> void:
	if projectile_race >= 0:
		projectile_target_type = type_cible
		action = 303
		var h: VendettaBuilding = _house(target_house_id)
		if not ((in_own_house or in_other_house) and h != null and h.can_shoot):
			set_visible(true)
		attack_cooldown = attack_cooldown_obj
		attack_cooldown_max = attack_cooldown_obj
		force_attack = not en_recharge
		target_ground_x = px
		target_ground_y = py
		orienter_direction(target_ground_x, target_ground_y)


## Attaquer_Allies
func attaquer_allies(valeur: bool) -> void:
	var S = VB.sim
	if valeur:
		team_id = -id
		arreter()
	else:
		var f: Fief = _fief(fief_id)
		if f != null:
			team_id = f.team_id
	if soldiers_count > 0 and S != null:
		for c in S.characters:
			if c.master_id == id:
				c.team_id = team_id
				c.arreter()


# ---------------------------------------------------------------- eating
func recuperer_auto_vie() -> void:
	if get_vie() < get_max_vie() * 1.0:
		recuperer_vie()


func recuperer_vie() -> void:
	_recuperer(0, "gain_hp")


func recuperer_auto_energie() -> void:
	if get_energie() < get_max_energie() * 0.5:
		recuperer_energie()


func recuperer_energie() -> void:
	_recuperer(1, "gain_energy")


func recuperer_auto_magie() -> void:
	if get_magie() < get_max_magie() * 0.5:
		recuperer_magie()


func recuperer_magie() -> void:
	_recuperer(2, "gain_magic")


func recuperer_auto_moral() -> void:
	if get_moral() < get_max_moral() * 0.5:
		recuperer_moral()


func recuperer_moral() -> void:
	_recuperer(3, "gain_morale")


func _stat_get(k: int) -> float:
	match k:
		0: return get_vie()
		1: return get_energie()
		2: return get_magie()
		_: return get_moral()


func _stat_max(k: int) -> float:
	match k:
		0: return get_max_vie()
		1: return get_max_energie()
		2: return get_max_magie()
		_: return get_max_moral()


func _recuperer(k: int, gain_key: String) -> void:
	for xr in range(_n_res()):
		var rd: Dictionary = VB.res(xr)
		if bool(rd.get("edible", false)) and float(rd.get(gain_key, 0.0)) > 0.0 and get_ressource(xr) >= 1.0:
			var guard: int = 0
			while true:
				manger_ressources(xr)
				guard += 1
				if _stat_get(k) >= _stat_max(k) - float(rd.get(gain_key, 0.0)) * manger_ressources_coef(k) or get_ressource(xr) < 1.0 or guard > 100000:
					break
			return


# ================================================================= Movement
## Deplacement1
func deplacement1(perso_cible: VendettaCharacter, maison_cible: VendettaBuilding, chateau_cible: VendettaBuilding) -> void:
	calculer_vitalite()
	if action == 205 or (action >= 300 and action < 400):
		match action:
			205:
				if (perso_cible.is_visible() or perso_cible.in_own_house) and perso_cible.is_alive():
					dir_x = VB.clng(perso_cible.x + perso_cible.width / 2.0 - width / 2.0)
					dir_y = VB.clng(perso_cible.y + perso_cible.height / 2.0 - height / 2.0)
				else:
					arreter()
				orienter_direction(dir_x, dir_y)
			300:
				if perso_cible.is_visible() and perso_cible.is_alive():
					dir_x = VB.clng(perso_cible.x + perso_cible.width / 2.0 - width / 2.0)
					dir_y = VB.clng(perso_cible.y + perso_cible.height / 2.0 - height / 2.0)
				elif perso_cible.is_alive():
					if is_ai:
						if perso_cible.in_own_house:
							attaquer_maison(perso_cible.id)
						elif perso_cible.in_other_house:
							attaquer_maison(perso_cible.target_house_id)
						elif perso_cible.in_own_castle:
							attaquer_chateau(perso_cible.fief_id)
						elif perso_cible.in_other_castle:
							attaquer_chateau(perso_cible.target_castle_id)
					else:
						arreter()
					var ph: VendettaBuilding = _house(perso_cible.id)
					if ph == null or not ph.can_shoot:
						set_commentaires(_msg(15))
				else:
					arreter()
					if is_projectile:
						set_vivant(false)
				orienter_direction(dir_x, dir_y)
			301:
				if maison_cible.is_visible():
					dir_x = VB.clng(maison_cible.x + maison_cible.width / 2.0 - width / 2.0)
					dir_y = VB.clng(maison_cible.y + maison_cible.height / 2.0 - height / 2.0)
				else:
					arreter()
					if is_projectile:
						set_vivant(false)
				orienter_direction(dir_x, dir_y)
			302:
				var cc: VendettaBuilding = _castle(target_castle_id)
				if cc != null and cc.is_visible():
					dir_x = VB.clng(chateau_cible.x + chateau_cible.width / 2.0 - width / 2.0)
					dir_y = VB.clng(chateau_cible.y + chateau_cible.height / 2.0 - height / 2.0)
				else:
					arreter()
					if is_projectile:
						set_vivant(false)
				orienter_direction(dir_x, dir_y)


func _overlap_range(ox: float, oy: float, ow: float, oh: float, pa: float) -> bool:
	return ox + ow >= x - pa and oy + oh >= y - pa and ox <= x + width + pa and oy <= y + height + pa


## Deplacement2
func deplacement2(perso_cible: VendettaCharacter, maison_cible: VendettaBuilding, chateau_cible: VendettaBuilding) -> void:
	var S: GameSimulation = VB.sim
	var pa: float = bonus_attack_range
	var in_range: bool = action >= 205 and ((action == 205 and _overlap_range(perso_cible.x, perso_cible.y, perso_cible.width, perso_cible.height, 0.0)) \
		or (action == 300 and _overlap_range(perso_cible.x, perso_cible.y, perso_cible.width, perso_cible.height, pa)) \
		or (action == 301 and _overlap_range(maison_cible.x, maison_cible.y, maison_cible.width, maison_cible.height, pa)) \
		or (action == 302 and _overlap_range(chateau_cible.x, chateau_cible.y, chateau_cible.width, chateau_cible.height, pa)) \
		or action == 303)
	if in_range:
		if action == 205 and Faune.est(S, perso_cible):   # (not in VB) meat for a wolf
			Faune.apprivoiser(S, self, perso_cible)
			arreter()
		elif action == 205:
			if selected_obj_idx >= 0:
				if not bool(VB.of(selected_obj_idx, "inseparable", false)):
					perso_cible.objet_ajouter_inventaire(selected_obj_idx, true)
					selected_obj_idx = -1
			ressources_donner(perso_cible)
			if speech_enabled:
				perso_cible.set_commentaires(_msg(46))
			arreter()
		else:
			if attack_cooldown == 0:
				var pe: bool = projectiles_in_flight > 0 and projectile_race >= 0
				var cdp: float = float(GameDB.combat_cfg.get("coef_dmg_char", 1.0))
				var res_c: float = perso_cible.get_resistance(get_attaque_resistance())
				var b_cond: bool = (not pe and attack >= (perso_cible.hp + 1.0) / cdp / res_c + perso_cible.get_max_defense()) or attack == get_max_attaque()
				var c_cond: bool = false if pe else (attack == get_max_attaque())
				var d_cond: bool = false
				if not pe and action == 300:
					if _eq_perte_si_attaque(0) or _eq_perte_si_attaque(1):
						d_cond = attack >= perso_cible.hp / cdp + perso_cible.defense
					else:
						d_cond = attack > perso_cible.hp + perso_cible.defense + 1.0
				if (attack >= 1.0 and b_cond and c_cond) or force_attack or d_cond or auto_attack:
					if hp > cost_hp:
						if energy > cost_energy:
							if magic >= cost_magic:
								if morale > cost_morale:
									if get_argent() >= cost_gold:
										if _res_raw(cost_res_idx) >= cost_res_qty:
											if action <= 302 and not is_projectile:
												Souffles.porter(S, self, perso_cible if action == 300 else maison_cible if action == 301 else chateau_cible)
											if projectile_race >= 0 and not Panoplies.degaine(self):
												projectile_launched = projectile_race
												if action == 303:
													deplacement3(maison_cible)
											else:
												if bonus_aoe_radius > 0:
													match action:
														300: S.combat.perso_attaquer_surface(self, perso_cible.x, perso_cible.y, bonus_aoe_radius, control_player)
														301: S.combat.perso_attaquer_surface(self, maison_cible.x, maison_cible.y, bonus_aoe_radius, control_player)
														302: S.combat.perso_attaquer_surface(self, chateau_cible.x, chateau_cible.y, bonus_aoe_radius, control_player, target_castle_id)
												else:
													match action:
														300: S.combat.perso_attaquer_perso(self, perso_cible)
														301: S.combat.perso_attaquer_batiment(self, maison_cible, _perso(target_house_id))
														302: S.combat.perso_attaquer_batiment(self, chateau_cible, _perso(target_char_id), target_castle_id)
											if _eq_actif(0):
												set_vie(hp - _eq_float(0, "cost_hp") - _eq_float(1, "cost_hp"))
												set_energie(energy - _eq_float(0, "cost_energy") - _eq_float(1, "cost_energy"))
												set_magie(magic - _eq_float(0, "cost_magic") - _eq_float(1, "cost_magic"))
												set_moral(morale - _eq_float(0, "cost_morale") - _eq_float(1, "cost_morale"))
												if _eq_actif(0) and bool(VB.of(_eq_num(0), "single_use", false)):
													_slot_decharger_eq(0)
												if _eq_actif(1) and bool(VB.of(_eq_num(1), "single_use", false)):
													_slot_decharger_eq(1)
											force_attack = false
											en_recharge = true
											set_argent(get_argent() - cost_gold)
											set_ressource(cost_res_idx, get_ressource(cost_res_idx) - cost_res_qty)
											attack_cooldown = attack_cooldown_obj
											attack_cooldown_max = attack_cooldown_obj
											if kamikaze:
												set_vivant(false)
										else:
											set_commentaires(_msg(34))
											objet_ranger_armes()
									else:
										set_commentaires(_msg(45))
										objet_ranger_armes()
								else:
									set_commentaires(_msg(20))
									objet_ranger_armes()
							else:
								set_commentaires(_msg(19))
								objet_ranger_armes()
						else:
							set_commentaires(_msg(18))
							objet_ranger_armes()
					else:
						set_commentaires(_msg(17))
						objet_ranger_armes()
		if get_volant():
			walk_step += 1
			if walk_step > 3:
				walk_step = 0
	else:
		if action >= 300 and action <= 302 and joueur == 0 and not is_projectile and S.duree_partie >= souffle_pret:
			Souffles.approcher(S, self, perso_cible if action == 300 else maison_cible if action == 301 else chateau_cible)
		deplacement3(maison_cible)
		if moving or get_volant():
			walk_step += 1
			if walk_step > 3:
				walk_step = 0


## Ressources(i) raw read; index -1 reads as "enough" (bounds checks are off in VB).
func _res_raw(i: int) -> float:
	if i >= 0 and i < resources.size():
		return resources[i]
	return INF


## Deplacement3
func deplacement3(maison_cible: VendettaBuilding) -> void:
	if entrave_fin > 0 and Sorts.retenu(VB.sim, self):
		return
	if stun_ticks <= 0.0:
		calculer_longueur_pas()
		var de_x: float = x
		var de_y: float = y
		var avance: bool = moving and marcher3()
		if fief_id >= 0 and fief_id < VB.sim.fiefs.size() and VB.sim.fiefs[fief_id].horde and Mer.est_kraken(VB.sim, self):
			Mer.retenir(VB.sim, self, de_x, de_y)
		if avance:
			if is_projectile:
				collision_projectile()
			if action > 99:
				if action % 2 == 0 and action < 200:
					action += 1
				if action < 100:
					action = 1
			elif action == 7 and not maison_cible.is_visible():
				arreter()
			maison_cible.under_construction = false
		else:
			if is_projectile and is_alive():
				set_vivant(false)
			facing = 3 if bonus_flying else 0
			dir_x = int(x)
			dir_y = int(y)
			step_len_tmp = 0   # decelerer
			if action % 2 == 1 and action < 100:
				action -= 1
			if action == 100:
				if craft_progress > 0.0:
					if peut_construire_objet(craft_idx, maison_cible):
						creer_objet(craft_idx, maison_cible)
	else:
		stun_ticks -= 1.0
		if is_projectile:
			set_vivant(false)


func changer_pas() -> void:
	if moving or get_volant():
		walk_step += 1
		if walk_step > 3:
			walk_step = 0


## Travailler
func travailler(ressource_cible: ResourceNode, maison_cible: VendettaBuilding, chateau_cible: VendettaBuilding, fief: Fief) -> void:
	var S: GameSimulation = VB.sim
	if moving:
		return   # everything below is for who stands
	var own_castle: VendettaBuilding = S.castles[fief_id] if fief_id >= 0 and fief_id < S.castles.size() else null
	if hp > 0.0:
		if not moving:
			match action:
				0:
					current_resource = -1
					if own_castle == null or not own_castle.is_visible():
						in_own_castle = false
					if not chateau_cible.is_visible():
						in_other_castle = false
					if not (maison_cible.is_visible() and maison_cible.built):
						in_other_house = false
				2:
					current_resource = ressource_cible.resource_type
					recolter_ressources(current_resource, S.houses[id])
					in_other_house = false
				6:
					if maison_cible.is_visible():
						current_resource = -1
						maison_cible.under_construction = true
						batir_maison(fief, own_castle, maison_cible)
					else:
						arreter()
				100:
					if maison_cible.is_visible():
						in_own_house = true
						current_resource = -1
					else:
						in_own_house = false
				101, 102, 600:
					if maison_cible.is_visible():
						in_own_house = true
						current_resource = int(VB.bat(maison_cible.building_type).get("crafted_resource", -1))
						if current_resource >= 0:
							action = 102
							recolter_ressources(current_resource, maison_cible)
						elif maison_cible.service_type != 0:
							preparer_service(maison_cible)
						else:
							arreter()
					else:
						in_own_house = false
						arreter()
				204:
					S.tresor_ramasser(target_treasure_id, self)
					in_own_house = false
					arreter()
				500:
					if maison_cible.is_visible():
						fabriquer_objet(S.houses[id])
					else:
						in_own_house = false
						arreter()
				201:
					in_other_house = maison_cible.is_visible() and maison_cible.built
					arreter()
				202:
					in_own_castle = own_castle != null and own_castle.is_visible()
					action = 0
				203:
					in_other_castle = chateau_cible.is_visible()
					action = 0
				206:
					if chateau_cible.numero == fief_id:  # VB: ChateauCible.Numero (always 0 for castles)
						in_own_castle = own_castle != null and own_castle.is_visible()
					else:
						in_other_castle = chateau_cible.is_visible()
					S.fiefs[target_castle_id].vendre_objets_selectionnees(self)
					action = 0
				207:
					if maison_cible.id == id:
						var cn: VendettaBuilding = _castle(id)  # VB bug: Chateaux(Numero)
						in_own_house = cn != null and cn.is_visible()
					else:
						in_other_house = maison_cible.is_visible()
					S.fiefs[_perso(target_house_id).fief_id].vendre_objets_selectionnees(self)
					action = 0
				_:
					current_resource = -1
	elif not moving:
		match action:
			0:
				if own_castle == null or not own_castle.is_visible():
					in_own_castle = false
				if not chateau_cible.is_visible():
					in_other_castle = false
				if not (maison_cible.is_visible() and maison_cible.built):
					in_other_house = false
			100:
				in_own_house = maison_cible.is_visible()
				arreter()
			101, 102:
				in_own_house = maison_cible.is_visible()
				arreter()
			201:
				in_other_house = maison_cible.is_visible() and maison_cible.built
				arreter()
			202:
				in_own_castle = own_castle != null and own_castle.is_visible()
				action = 0


## Orienter_Direction
func orienter_direction(ox: int, oy: int) -> void:
	var half: float = step_len / 2.0
	if oy < y - half:
		if ox < x - half:
			facing = 1 if absf(oy - y) > absf(ox - x) else 4
		elif ox > x + half:
			facing = 1 if absf(oy - y) > absf(ox - x) else 2
		else:
			facing = 1
		moving = true
	elif oy > y + half:
		if ox < x - half:
			facing = 3 if absf(oy - y) > absf(ox - x) else 4
		elif ox > x + half:
			facing = 3 if absf(oy - y) > absf(ox - x) else 2
		else:
			facing = 3
		moving = true
	elif ox < x - half:
		facing = 4
		moving = true
	elif ox > x + half:
		facing = 2
		moving = true
	else:
		moving = false


## Marcher2 (straight line, used by summons following their chief)
func marcher2() -> bool:
	if moving:
		var dx: int = dir_x - int(x)
		var dy: int = dir_y - int(y)
		var l: float = sqrt(float(dx * dx + dy * dy))
		if l >= step_len and l > 0.0:
			x = VB.clng(step_len * dx / l + x)
			y = VB.clng(step_len * dy / l + y)
			set_visible(true)
		else:
			x = dir_x
			y = dir_y
			moving = false
	return moving


## Marcher3 (follows CheminX/CheminY)
func marcher3() -> bool:
	if moving:
		if path_dir_x != dir_x or path_dir_y != dir_y or not path_complete:
			if VB.sim.etapes_chemin_restantes <= 0 and not VB.sim.nopersos.has(id):
				return moving  # searched on the next tick (ETAPES_CHEMIN_PAR_TOUR)
			calculer_chemin()
			path_dir_x = dir_x
			path_dir_y = dir_y
		var dx: int = path_x[0] - int(x)
		var dy: int = path_y[0] - int(y)
		var l: float = sqrt(float(dx * dx + dy * dy))
		if l >= step_len and l > 0.0:
			var ax: float = x
			var ay: float = y
			x = VB.clng(step_len * dx / l + x)
			y = VB.clng(step_len * dy / l + y)
			if VB.sim.world.massifs:
				_longer(ax, ay, dx, dy)
			set_visible(true)
		else:
			if path_x.size() > 1:
				path_x.remove_at(0)
				path_y.remove_at(0)
				dx = path_x[0] - int(x)
				dy = path_y[0] - int(y)
				l = sqrt(float(dx * dx + dy * dy))
				orienter_direction(path_x[0], path_y[0])
				if l == 0.0:
					x = dir_x
					y = dir_y
					moving = false
				else:
					var ax: float = x
					var ay: float = y
					x = VB.clng(step_len * dx / l + x)
					y = VB.clng(step_len * dy / l + y)
					if VB.sim.world.massifs:
						_longer(ax, ay, dx, dy)
					set_visible(true)
			else:
				x = dir_x
				y = dir_y
				moving = false
	return moving


## (not in VB) Whole pixels make a slow walker leave the straight line: against
## a cliff, it goes along it. From (ax, ay), towards (dx, dy)
func _longer(ax: float, ay: float, dx: int, dy: int) -> void:
	var P: Passages = VB.sim.world.passages()
	if not P.ferme(Passages.pied(x, y, height)) or P.ferme(Passages.pied(ax, ay, height)) or is_projectile or hp <= 0.0 or get_volant():
		return
	var pas: int = maxi(1, step_len)
	var cote_x := Vector2(ax + clampi(dx, -pas, pas), ay)
	var cote_y := Vector2(ax, ay + clampi(dy, -pas, pas))
	for v: Vector2 in ([cote_x, cote_y] if absi(dx) > absi(dy) else [cote_y, cote_x]):
		if v != Vector2(ax, ay) and not P.ferme(Passages.pied(v.x, v.y, height)):
			x = v.x
			y = v.y
			return
	x = ax
	y = ay
	path_dir_x = -1   # in a corner: the way is to be searched again from there


## Calculer_Chemin (greedy 8-direction path, terrain-cost aware). Units ask
## for thousands of steps in one tick: the loops work on locals and packed
## arrays, with the arithmetic (and so the paths) of the VB code
func calculer_chemin() -> void:
	var S: GameSimulation = VB.sim
	var W: WorldMap = S.world
	var cx := PackedInt32Array()  # CheminX / CheminY
	var cy := PackedInt32Array()
	var tours := PackedVector2Array()   # to go round the ranges
	if W.massifs and is_alive() and not is_projectile and not get_volant():
		tours = _contourner(W.passages())
	if not get_volant() and is_alive() and int(S.rule_pathfinding) > 0 and not Mer.est_kraken(S, self):
		var nb_max: int = 1024
		path_complete = true
		var tgt: VendettaCharacter = _perso(target_char_id)
		if action == 300 and tgt != null and tgt.moving and tours.is_empty():
			nb_max = 2
			path_complete = false
		var pas: int = W.tile_w  # VB: IntervalX = IntervalY = Monde.LargeurCase
		# CLng(x -+ pas * 0.7) on a whole x (16-pixel cells: 11.2, never a tie)
		var diag: int = VB.clng(pas * 0.7)
		# up-left, up, up-right, left, right, down-left, down, down-right
		var dirs_x := PackedInt32Array([-diag, 0, diag, -pas, pas, -diag, 0, diag])
		var dirs_y := PackedInt32Array([-diag, -pas, -diag, 0, 0, diag, pas, diag])
		var decal_y: int = height - W.tile_h
		var lac: int = _lac_barque()
		var but_x: int = dir_x
		var but_y: int = dir_y
		var ici_x: int = int(x)  # the last step (the unit itself before the first)
		var ici_y: int = int(y)
		var temp_x: int = 0
		var temp_y: int = 0
		var temp_pi: int = -1    # direction of the previous step
		W.preparer_vitesses()
		var coefs: PackedFloat64Array = W.coefs_chemin
		var colonnes: PackedInt32Array = W.colonnes
		var rangees: PackedInt32Array = W.rangees
		var l: int = colonnes.size()
		var h: int = rangees.size()
		var etapes: int = 0
		var tour: int = 0
		var debut_tour: int = 0
		if not tours.is_empty():
			but_x = int(tours[0].x)
			but_y = int(tours[0].y)
		while (absi(temp_x - but_x) > pas or absi(temp_y - but_y) > pas) and cx.size() < nb_max:
			var dx: int = ici_x - but_x
			var dy: int = ici_y - but_y
			var l1: float = sqrt(float(dx * dx + dy * dy))
			var temp_r: float = 0.0
			var temp_ri: int = 0
			for i in range(8):
				var vx: int = ici_x + dirs_x[i]
				var vy: int = ici_y + dirs_y[i]
				dx = vx - but_x
				dy = vy - but_y
				var vb: int = vy + decal_y
				var coef: float = coefs[colonnes[vx] + rangees[vb]] if vx >= 0 and vb >= 0 and vx < l and vb < h else W.coef_vitesse_simple(vx, vb)
				if lac > 0 and coef < Barques.COEF and W.barques().lac_ici(vx, vy + decal_y) == lac:
					coef = Barques.COEF
				var tv: float = pas / coef + (sqrt(float(dx * dx + dy * dy)) - l1)
				if i == 0 or tv < temp_r:
					temp_r = tv
					temp_ri = i
					temp_x = vx
					temp_y = vy
			var n: int = cx.size()
			if n > 0 and temp_pi == temp_ri:
				cx[n - 1] = temp_x   # straight on: the step is pushed further
				cy[n - 1] = temp_y
			else:
				# going back to the step before: stuck, the path ends
				var k: int = n - 2 if n >= 2 else n - 1
				if k >= 0 and temp_x == cx[k] and temp_y == cy[k]:
					break
				cx.append(temp_x)
				cy.append(temp_y)
				if n > 0:
					temp_pi = temp_ri
			ici_x = temp_x
			ici_y = temp_y
			etapes += 1
			if tour < tours.size() and absi(ici_x - but_x) <= pas and absi(ici_y - but_y) <= pas:
				ici_x = but_x   # this turn is reached: on to the next
				ici_y = but_y
				cx.append(ici_x)
				cy.append(ici_y)
				temp_pi = -1
				tour += 1
				debut_tour = cx.size()
				but_x = int(tours[tour].x) if tour < tours.size() else dir_x
				but_y = int(tours[tour].y) if tour < tours.size() else dir_y
		S.etapes_chemin_restantes -= etapes
		if W.massifs and path_complete and (absi(temp_x - but_x) > pas or absi(temp_y - but_y) > pas):
			cx.resize(debut_tour)   # it got lost round some lake: straight on instead, no mountain is there
			cy.resize(debut_tour)
			for k in range(tour, tours.size()):
				cx.append(int(tours[k].x))
				cy.append(int(tours[k].y))
			cx.append(dir_x)
			cy.append(dir_y)
		elif not tours.is_empty():
			cx.append(dir_x)
			cy.append(dir_y)
	else:
		path_complete = true
	if cx.is_empty():
		cx.append(dir_x)
		cy.append(dir_y)
	else:
		cx[cx.size() - 1] = dir_x
		cy[cy.size() - 1] = dir_y
		if int(S.rule_pathfinding) > 1:
			var guard: int = 0
			while true:
				guard += 1
				var avant: int = cx.size()
				# one array holds both: a PackedArray argument is a copy once written
				var r: Array = _chemin_supprimer_etapes_superflues(W, cx, cy)
				cx = r[0]
				cy = r[1]
				if cx.size() == avant or cx.size() < 3 or guard > 4096:
					break
	if W.massifs and cx.size() > 1 and is_alive() and not is_projectile and not get_volant() and not _hors_des_roches(W.passages(), cx, cy):
		cx.clear()   # a corner was cut: from turn to turn, whatever the ground
		cy.clear()
		for t in tours:
			cx.append(int(t.x))
			cy.append(int(t.y))
		cx.append(dir_x)
		cy.append(dir_y)
	path_x.assign(cx)
	path_y.assign(cy)


func _hors_des_roches(P: Passages, cx: PackedInt32Array, cy: PackedInt32Array) -> bool:
	var ici: Vector2 = Passages.pied(x, y, height)
	for k in range(cx.size()):
		var la: Vector2 = Passages.pied(cx[k], cy[k], height)
		if not P.libre(ici, la) and not P.ferme(ici):
			return false
		ici = la
	return true


## (not in VB) The turns that lead round the ranges, as places for x and y;
## none when the way is straight. A place nobody can stand on is changed for the
## nearest one
func _contourner(P: Passages) -> PackedVector2Array:
	var a: Vector2 = Passages.pied(x, y, height)
	var b: Vector2 = Passages.pied(dir_x, dir_y, height)
	if P.libre(a, b):
		return PackedVector2Array()
	var tours := PackedVector2Array()
	if P.ferme(a):   # fallen there: out by the nearest side
		a = P.milieu(P.ouvert(a))
		tours.append(a)
	var chez: int = P.pays_de(a)
	if P.pays_de(b) != chez:
		b = P.milieu(P.ouvert(b, chez))
		dir_x = int(b.x) - 8
		dir_y = int(b.y) - height + 8
	if not P.libre(a, b):
		tours.append_array(P.chemin(a, b))
	var ecart := Vector2(-8, 8 - height)
	for k in range(tours.size()):
		tours[k] = (tours[k] + ecart).round()
	return tours


## Chemin_Supprimer_EtapesSuperflues: drops the steps between which the
## terrain does not change; returns [CheminX, CheminY]
## (VB collections are 1-based: i maps to index i-1)
func _chemin_supprimer_etapes_superflues(W: WorldMap, cx: PackedInt32Array, cy: PackedInt32Array) -> Array:
	var decal_y: int = height - W.tile_h
	var pas: int = base_step
	var l2: int = pas * pas
	W.preparer_vitesses()
	var coefs: PackedFloat64Array = W.coefs_chemin
	var colonnes: PackedInt32Array = W.colonnes
	var rangees: PackedInt32Array = W.rangees
	var lm: int = colonnes.size()
	var hm: int = rangees.size()
	var upper: int = cx.size() - 1  # evaluated once, like a VB For
	var i: int = 2
	while i <= upper:
		var supprimer: bool = true
		var tx: int = cx[i - 2]
		var ty: int = cy[i - 2]
		var but_x: int = cx[i]
		var but_y: int = cy[i]
		var t1: float = W.coef_vitesse_simple(tx, ty + decal_y)
		var dx: int = but_x - tx
		var dy: int = but_y - ty
		for _guard in range(10001):
			var avant_x: int = tx
			var avant_y: int = ty
			var l: float = sqrt(float(dx * dx + dy * dy))
			if l > 0.0:
				# CLng (half to even), written out
				var fx: float = pas * dx / l + tx
				var fy: float = pas * dy / l + ty
				tx = floori(fx)
				ty = floori(fy)
				var rx: float = fx - tx
				var ry: float = fy - ty
				if rx > 0.5 or (rx == 0.5 and tx & 1):
					tx += 1
				if ry > 0.5 or (ry == 0.5 and ty & 1):
					ty += 1
				var tb: int = ty + decal_y
				if (coefs[colonnes[tx] + rangees[tb]] if tx >= 0 and tb >= 0 and tx < lm and tb < hm else W.coef_vitesse_simple(tx, tb)) != t1:
					supprimer = false
					break
			# No progress (LongueurPas 0: a unit that cannot walk): every further
			# turn would be the same. Going on to the guard for each step froze
			# the game for seconds
			if tx == avant_x and ty == avant_y:
				break
			dx = but_x - tx
			dy = but_y - ty
			if dx * dx + dy * dy < l2:
				break
		if supprimer:
			cx.remove_at(i - 1)
			cy.remove_at(i - 1)
			i -= 1
		if i >= cx.size() - 1 or (not path_complete and i >= cx.size() - 2):
			break
		i += 1
	return [cx, cy]


## Collision_Projectile
func collision_projectile() -> void:
	var S = VB.sim
	var temp: int = S.ai.obstacle(id, x, y, width, height, true)
	var io: int = S.ai.indice_obstacle
	if temp >= 9 and temp <= 11:
		var chef: VendettaCharacter = _perso(master_id)
		if bonus_aoe_radius > 0:
			match temp:
				9:
					if projectile_target_type == 0:
						S.combat.perso_attaquer_surface(self, S.characters[io].x, S.characters[io].y, bonus_aoe_radius, control_player)
						if kamikaze or (chef != null and chef.attack == 0.0):
							set_vivant(false)
				10:
					if projectile_target_type == 1:
						S.combat.perso_attaquer_surface(self, S.houses[io].x, S.houses[io].y, bonus_aoe_radius, control_player)
						set_vivant(false)
				11:
					if projectile_target_type == 2:
						S.combat.perso_attaquer_surface(self, S.castles[io].x, S.castles[io].y, bonus_aoe_radius, control_player, io)
						set_vivant(false)
		else:
			match temp:
				9:
					if projectile_target_type == 0:
						S.combat.perso_attaquer_perso(self, S.characters[io])
						if kamikaze or (chef != null and chef.attack == 0.0):
							set_vivant(false)
				10:
					if projectile_target_type == 1:
						S.combat.perso_attaquer_batiment(self, S.houses[io], S.characters[io])
						set_vivant(false)
				11:
					if projectile_target_type == 2:
						S.combat.perso_attaquer_batiment(self, S.castles[io], S.characters[io], io)
						set_vivant(false)


# ================================================================= Recovery (slow: every 10 ticks)
## RecuperationLente
func recuperation_lente(maison: VendettaBuilding, fief: Fief) -> void:
	var S = VB.sim
	var pmr: int = int(_cfg("max_resources", 20))
	if is_alive():
		if moving:
			set_energie(energy - VitesseFatigueDeplacement)
			set_moral(morale - VitesseDemoralisationDeplacement)
			if trample > 0:
				S.combat.perso_pietinement(self)
		else:
			match action:
				0:
					set_vie(hp + VitesseRegenerationVieEnAttente * get_max_vie())
					set_energie(energy + VitesseRegenerationEnergieEnAttente * get_max_energie())
					set_magie(magic + VitesseRegenerationMagieEnAttente * get_max_magie())
					set_moral(morale + VitesseRegenerationMoralEnAttente * get_max_moral())
				2:
					var nv: int = _arr_i(resource_skills, current_resource)
					set_energie(energy - VitesseFatigueTravail * (nv + pmr))
					set_moral(morale - VitesseDemoralisationTravail * (nv + pmr))
				6:
					set_energie(energy - VitesseFatigueConstruction * _arr_i(special_skills, 0))
					set_moral(morale - VitesseDemoralisationConstruction * _arr_i(special_skills, 0))
				100:
					set_vie(hp + VitesseRegenerationVieEnRepos * get_max_vie())
					set_energie(energy + VitesseRegenerationEnergieEnRepos * get_max_energie())
					set_magie(magic + VitesseRegenerationMagieEnRepos * get_max_magie())
					set_moral(morale + VitesseRegenerationMoralEnRepos * get_max_moral())
				102:
					if current_resource >= 0:
						var nv2: int = _arr_i(resource_skills, current_resource)
						set_energie(energy - VitesseFatigueTravail * (nv2 + pmr))
						set_moral(morale - VitesseDemoralisationTravail * (nv2 + pmr))
					else:
						var cs: int = _arr_i(service_skills, current_service - 1)
						set_energie(energy - VitesseFatigueTravail * cs)
						set_moral(morale - VitesseDemoralisationTravail * cs)
				500:
					var co: Array = VB.bat(maison.building_type).get("crafted_objects", [])
					var oi: int = int(co[craft_idx]) if craft_idx >= 0 and craft_idx < co.size() else -1
					var cc: int = _arr_i(object_skills, int(VB.of(oi, "skill_idx", 0)))
					set_energie(energy - VitesseFatigueFabrication * cc)
					set_moral(morale - VitesseDemoralisationFabrication * cc)
		if hp_regen_pool > 0.0:
			if hp_regen_pool >= VitesseRecuperationVie * get_max_vie():
				set_vie(hp + VitesseRecuperationVie * get_max_vie())
				hp_regen_pool -= VitesseRecuperationVie * get_max_vie()
			else:
				set_vie(hp + hp_regen_pool)
				hp_regen_pool = 0.0
		if energy_regen_pool > 0.0:
			if energy_regen_pool >= VitesseRecuperationEnergie * get_max_energie():
				set_energie(energy + VitesseRecuperationEnergie * get_max_energie())
				energy_regen_pool -= VitesseRecuperationEnergie * get_max_energie()
			else:
				set_energie(energy + energy_regen_pool)
				energy_regen_pool = 0.0
		if magic_regen_pool > 0.0:
			if magic_regen_pool >= VitesseRecuperationMagie * get_max_magie():
				set_magie(magic + VitesseRecuperationMagie * get_max_magie())
				magic_regen_pool -= VitesseRecuperationMagie * get_max_magie()
			else:
				set_magie(magic + magic_regen_pool)
				magic_regen_pool = 0.0
		if morale_regen_pool > 0.0:
			if morale_regen_pool >= VitesseRecuperationMoral * get_max_moral():
				set_moral(morale + VitesseRecuperationMoral * get_max_moral())
				morale_regen_pool -= VitesseRecuperationMoral * get_max_moral()
			else:
				set_moral(morale + morale_regen_pool)
				morale_regen_pool = 0.0
		if get_attaque() < get_max_attaque():
			set_energie(energy - VitesseFatigueCombat * vitality)
			set_moral(morale - VitesseDemoralisationCombat * vitality)
		if get_defense() < get_max_defense():
			set_energie(energy - VitesseFatigueCombat * vitality)
			set_moral(morale - VitesseDemoralisationCombat * vitality)
		set_vie(hp + bonus_regen_hp * get_max_vie())
		set_energie(energy + bonus_regen_energy * get_max_energie())
		if nourri_fin > 0:
			set_energie(energy + Peche.energie(S, self, int(IntervalesActions)))
		set_magie(magic + bonus_regen_magic * get_max_magie())
		set_moral(morale + bonus_regen_morale * get_max_moral())
		generer_ressource()
		gestion_effets_temporaires()
		gestion_effets_recharge()
		if poison_dps >= 1:
			set_vie(hp - poison_dps)
			S.ajouter_degat(x + width / 2.0, y, poison_dps)
			if not is_alive():
				if poison_attacker_id >= 0:
					S.combat.perso_tuer_perso(_perso(poison_attacker_id), self)
	elif in_own_castle:
		var cs: VendettaBuilding = _castle(fief_id)
		if cs != null and cs.is_visible():
			if resurrection_lives > 0 or resurrection_lives == -1:
				if fief.citizen_count - fief.dead_count == 0:
					resurrection_timer -= resurrection_speed / fief.citizen_count
				else:
					resurrection_timer -= resurrection_speed / (float(fief.citizen_count) / float(fief.citizen_count - fief.dead_count))
				if resurrection_timer <= 0.0:
					set_vivant(true)
					if resurrection_lives != -1:
						resurrection_lives -= 1
				else:
					action = 400
			else:
				action = 0
		else:
			action = 0
			in_own_castle = false
	elif is_summon:
		var mh: VendettaBuilding = _house(id)
		if in_own_house and mh != null and mh.is_visible():
			resurrection_timer -= resurrection_speed
			if resurrection_timer <= 0.0:
				set_vivant(true)
	elif S.confrontation:
		set_vivant(true)
		x = VB.clng(VB.rnd() * (S.world.width * S.world.tile_w - width))
		y = VB.clng(VB.rnd() * (S.world.height * S.world.tile_h - height))


func _arr_i(a, i: int) -> int:
	if i >= 0 and i < a.size():
		return int(a[i])
	return 0


func _arr_f(a, i: int) -> float:
	if i >= 0 and i < a.size():
		return float(a[i])
	return 0.0


## RecuperationRapide (every tick)
func recuperation_rapide() -> void:
	if attack >= bonus_max_attack and defense >= bonus_max_defense and attack_cooldown <= 0:
		if hp > 0.0:
			en_recharge = false   # rested: nearly everybody, every tick
	elif is_alive():
		var nourri: float = Peche.coef_recharge(VB.sim, self) if nourri_fin > 0 else 1.0
		if get_attaque() < get_max_attaque():
			set_attaque(get_attaque() + VitesseRecuperationAttaque * nourri * vitality * bonus_max_attack / maxf(1.0, max_attack))
		if get_attaque() >= get_max_attaque():
			en_recharge = false
		if get_defense() < get_max_defense():
			set_defense(get_defense() + VitesseRecuperationDefense * nourri * vitality * bonus_max_defense / maxf(1.0, max_defense))
		if attack_cooldown > 0:
			attack_cooldown -= 1
			if attack_cooldown < 0:
				attack_cooldown = 0


func generer_ressource() -> void:
	if gen_enabled:
		set_argent(get_argent() + gen_gold * VitesseGenerationRessources)
		for i in range(gen_resources.size()):
			set_ressource(i, get_ressource(i) + gen_resources[i] * VitesseGenerationRessources)


## Gestion_Effets_Temporaires (only one expiry handled per call)
func gestion_effets_temporaires() -> void:
	for i in range(temp_effects.size()):
		var e: Dictionary = temp_effects[i]
		if int(e["duration"]) != -1:
			_effet_set_duree(i, int(e["duration"]) - 1)
			if int(temp_effects[i]["duration"]) <= 0:
				effet_temp_effacer(i)
				actualiser_bonus()
				return


func gestion_effets_recharge() -> void:
	for i in range(cooldowns.size()):
		cooldowns[i]["remaining"] = int(cooldowns[i]["remaining"]) - 1
		if int(cooldowns[i]["remaining"]) <= 0:
			cooldowns.remove_at(i)
			return


# ================================================================= Work
## Recolter_Ressources
func recolter_ressources(index: int, maison: VendettaBuilding) -> void:
	var S = VB.sim
	var pmr: int = int(_cfg("max_resources", 20))
	var rd: Dictionary = VB.res(index)
	var mats: Array = Alliages.matieres(index)   # VB: one at most
	var vit_ext: float = float(rd.get("extract_speed", 0.0))
	var vr: float = 1.0 / VitesseAction * vitality * (get_niveau_comp_ressources(index) + pmr)
	var gain: float = vit_ext * vr * EvenementsMonde.coef_recolte(S, index) * Saisons.coef_recolte(S, index) * Peche.coef_recolte(S, index)   # world events, seasons, rain (not in VB)
	if index == Faune.VIANDE and in_own_house and Chasse.est_cabane(maison.building_type):   # snares, no cattle
		mats = []
		gain *= Chasse.COLLETS
		maison.stock_cuir = minf(Chasse.MAX_CUIR, maison.stock_cuir + gain * Chasse.CUIR_PAR_VIANDE)
	if index >= 0:
		if get_ressource(index) < get_max_ressources(index):
			if not mats.is_empty():
				if Alliages.consommer(self, mats, vit_ext * vr):
					set_ressource(index, get_ressource(index) + gain)
				else:
					action = 100
					S.no_commentaire = 1
			else:
				set_ressource(index, get_ressource(index) + gain)
				if index == Peche.POISSON:
					Peche.prise(S, self, gain)
			if get_ressource(index) == get_max_ressources(index):
				if is_ai:
					arreter()
		elif in_own_house and maison.get_stock() < maison.max_stock:
			if not mats.is_empty():
				if Alliages.consommer(self, mats, vit_ext * vr):
					maison.set_stock(maison.get_stock() + gain)
				else:
					action = 100
					S.no_commentaire = 1
			else:
				maison.set_stock(maison.get_stock() + gain)
		else:
			arreter()
			S.no_commentaire = 0
	if index == Auberge.REPAS and in_own_house:
		Auberge.garnir(self, maison)
	if action != 0 and action != 100:
		if bonus_competence_ressources(index):
			vr = vr * (_arr_i(resource_skills, index) + pmr) / float(_arr_i(bonus_resource_skills, index) + pmr)
			for i in range(equipped.size()):
				if _eq_dict(i, "bonus_resource_skills", index) > 0:
					gestion_niveau(LV_OBJET, _eq_comp(i), vr)
		gestion_niveau(LV_RESSOURCE, index, vr)


## Preparer_Service
func preparer_service(maison: VendettaBuilding) -> void:
	var S = VB.sim
	current_service = maison.service_type
	var sd: Dictionary = VB.srv(current_service)
	var mp: int = int(sd.get("raw_material", -1))
	var vcr: float = float(sd.get("craft_speed", 0.0))
	var qmp: float = float(sd.get("raw_qty", 0.0))
	var cexp: float = float(sd.get("xp_coef", 0.0))
	var vc: float = 1.0 / VitesseAction * vitality * get_niveau_comp_services(current_service - 1)
	if maison.get_stock() < maison.max_stock:
		if mp >= 0:
			if get_ressource(mp) >= vcr * vc * qmp:
				set_ressource(mp, get_ressource(mp) - vcr * vc * qmp)
				maison.set_stock(maison.get_stock() + vcr * vc)
			else:
				action = 100
				S.no_commentaire = 1
		else:
			maison.set_stock(maison.get_stock() + vcr * vc)
		action = 600
	else:
		arreter()
		S.no_commentaire = 0
	if action != 0 and action != 100:
		gestion_niveau(LV_SERVICE, current_service - 1, vcr * vc * cexp)
		if bonus_competence_services(current_service - 1):
			for i in range(equipped.size()):
				if _eq_dict(i, "bonus_service_skills", current_service) > 0:
					gestion_niveau(LV_OBJET, _eq_comp(i), vcr * vc * cexp)


## Manger_Ressources
func manger_ressources(index: int) -> void:
	if index >= 0 and index < resources.size() and resources[index] >= 1.0:
		resources[index] -= 1.0
		var rd: Dictionary = VB.res(index)
		hp_regen_pool += float(rd.get("gain_hp", 0.0)) * manger_ressources_coef(0)
		energy_regen_pool += float(rd.get("gain_energy", 0.0)) * manger_ressources_coef(1)
		magic_regen_pool += float(rd.get("gain_magic", 0.0)) * manger_ressources_coef(2)
		morale_regen_pool += float(rd.get("gain_morale", 0.0)) * manger_ressources_coef(3)
		Peche.nourrir(VB.sim, self, index)
		if index == Auberge.REPAS:
			Auberge.rassasier(VB.sim, self)


func manger_ressources_coef(no: int) -> float:
	match no:
		0: return float(bonus_max_hp) / maxf(1.0, max_hp)
		1: return float(bonus_max_energy) / maxf(1.0, max_energy)
		2: return float(bonus_max_magic) / maxf(1.0, max_magic)
		_: return float(bonus_max_morale) / maxf(1.0, max_morale)


## Batir_Maison
func batir_maison(fief: Fief, chateau: VendettaBuilding, maison: VendettaBuilding) -> void:
	var spec0: float = float(_cfg("start_special_lvl", 20))
	var vb: float = VitesseConstruction * vitality * (get_niveau_comp_speciales(0) + spec0) / spec0 \
		* float(VB.bat(maison.building_type).get("build_speed_coef", 1.0))
	maison.set_vie(maison.get_vie() + vb)
	gestion_niveau(LV_SPECIALE, 0, vb * CoefExpCompConstruction * CoefExpCompSpeciales)
	if bonus_competence_speciales(0):
		for i in range(equipped.size()):
			if _eq_dict(i, "bonus_special_skills", 0) > 0:
				gestion_niveau(LV_OBJET, _eq_comp(i), vb * CoefExpCompConstruction * CoefExpCompSpeciales)
	if maison.built and maison.get_vie() == maison.max_hp:
		if maison.id == id:
			action = 101
		else:
			in_other_house = true
			arreter()
		if int(VB.bat(maison.building_type).get("age", 0)) > fief.age:
			fief.changer_epoque(chateau)
	else:
		action = 6


## PeutConstruire_Maison
func peut_construire_maison(type_maison: int) -> bool:
	var ok: bool = false
	if Peche.est_pecherie(type_maison) and not Peche.il_y_en_a(VB.sim):
		return false
	if Alliages.a_part(type_maison) and not Alliages.actifs:
		return false
	if Chasse.est_cabane(type_maison) and not Chasse.possible(VB.sim):
		return false
	if Phares.est(type_maison) and not Phares.possible(VB.sim, type_maison):
		return false
	if type_maison >= 0:
		var bd: Dictionary = VB.bat(type_maison)
		ok = get_argent() >= float(bd.get("price_gold", 0))
		if ok:
			var pr: Dictionary = bd.get("price_resources", {})
			for i in range(_n_res()):
				if get_ressource(i) < float(VB.dget(pr, i, 0)):
					ok = false
					break
			if bool(bd.get("emperor_only", false)):
				if not emperor:
					ok = false
	return ok


## PeutDevenir_Empereur
func peut_devenir_empereur(fief: Fief) -> bool:
	return not (fief.emperor_id >= 0) and gold >= fief.empereur_prix() and is_alive()


## Definir_Empereur (Let)
func set_empereur(valeur: bool) -> void:
	var S = VB.sim
	if valeur:
		for i in range(GameDB.objects.size()):
			if bool(VB.of(i, "emperor_only", false)):
				objet_ajouter_inventaire_fast(i)
	else:
		S.fiefs[fief_id].empereur_changer(-1)
		var mh: VendettaBuilding = S.houses[id]
		if bool(VB.bat(mh.building_type).get("emperor_only", false)):
			if mh.is_visible():
				mh.demolir(self, true)
				S.activer_effet(int(GameDB.global_effects.get("house_destroy", -1)), mh.x, mh.y, mh.width, mh.height)
		for i in range(equipped.size()):
			if _eq_actif(i):
				if bool(VB.of(_eq_num(i), "emperor_only", false)):
					objet_equipes_detruire(i)
		for i in range(inventory.size()):
			if _inv_actif(i):
				if bool(VB.of(int(inventory[i]["obj_idx"]), "emperor_only", false)):
					_slot_decharger_inv(i)
	emperor = valeur


## Creer_Objet
func creer_objet(numero_objet: int, _maison: VendettaBuilding) -> void:
	if numero_objet != craft_idx:
		craft_idx = numero_objet
		craft_progress = 0.0
	action = 500


## Fabriquer_Objet
func fabriquer_objet(maison: VendettaBuilding) -> void:
	var S = VB.sim
	if peut_construire_objet(craft_idx, maison):
		var co: Array = VB.bat(maison.building_type).get("crafted_objects", [])
		var objet: int = int(co[craft_idx])
		var comp: int = int(VB.of(objet, "skill_idx", 0))
		var vf: float = VitesseFabricationObjet * vitality * get_niveau_comp_objets(comp)
		craft_progress += vf
		vf = vf * CoefExpCompObjets * CoefExpCompObjetsFabrication * float(VB.of(objet, "craft_xp_coef", 1.0)) * _arr_i(object_skills, comp) / float(maxi(1, _arr_i(bonus_object_skills, comp)))
		if bonus_competence_objets(comp):
			for i in range(equipped.size()):
				if _eq_dict(i, "bonus_object_skills", comp) > 0:
					gestion_niveau(LV_OBJET, _eq_comp(i), vf)
		gestion_niveau(LV_OBJET, comp, vf)
		if craft_progress >= float(VB.of(objet, "craft_duration", 0)):
			craft_progress = 0.0
			maison.set_stock_objets(craft_idx, maison.get_stock_objets(craft_idx) + 1.0)
			S.no_commentaire = 0
			action = 100
			var pr: Dictionary = VB.of(objet, "price_resources", {})
			for i in range(_n_res()):
				set_ressource(i, get_ressource(i) - float(VB.dget(pr, i, 0)))
		else:
			action = 500
	else:
		arreter()


## PeutConstruire_Objet
func peut_construire_objet(numero_objet: int, maison: VendettaBuilding) -> bool:
	if numero_objet >= 0 and maison.get_stock() <= maison.max_stock - 1.0:
		var co: Array = VB.bat(maison.building_type).get("crafted_objects", [])
		if numero_objet >= co.size():
			return false   # nothing of the kind is made there
		var pr: Dictionary = VB.of(int(co[numero_objet]), "price_resources", {})
		for i in range(_n_res()):
			if get_ressource(i) < float(VB.dget(pr, i, 0)):
				return false
		return true
	return false


## Objet_Acheter_Maison
func objet_acheter_maison(numero_objet: int, maison: VendettaBuilding, quantite: int = 1) -> void:
	var S = VB.sim
	var co: Array = VB.bat(maison.building_type).get("crafted_objects", [])
	var oi: int = int(co[numero_objet]) if numero_objet >= 0 and numero_objet < co.size() else -1
	for _i in range(quantite):
		var prix: int = prix_marchandee(float(VB.of(oi, "sell_price", 0)) * float(_cfg("buy_multiplier", 2.0)))
		if gold >= prix:
			gold -= prix
			maison.gold += prix
			objet_ramasser_maison(numero_objet, maison)
			S.ajouter_degat(maison.x + maison.width / 2.0, maison.y, prix, 2)
			gestion_niveau_comp_speciale(3, prix)
		else:
			break


## Objet_Ramasser_Maison
func objet_ramasser_maison(numero_objet: int, maison: VendettaBuilding, quantite: int = 1) -> void:
	var co: Array = VB.bat(maison.building_type).get("crafted_objects", [])
	for _i in range(quantite):
		if maison.get_stock_objets(numero_objet) >= 1.0 and not inventaire_plein():
			objet_ajouter_inventaire(int(co[numero_objet]), true)
			maison.set_stock_objets(numero_objet, maison.get_stock_objets(numero_objet) - 1.0)
		else:
			break


## Objet_Deposer_Maison (keeps the VB stack bug: a stack is not decremented)
func objet_deposer_maison(numero_objet: int, maison: VendettaBuilding, objet_inventaire: bool = true) -> void:
	var temp: int = int(inventory[numero_objet]["obj_idx"]) if objet_inventaire else numero_objet
	var depose: bool = false
	if maison.get_stock() <= maison.max_stock - 1.0:
		var co: Array = VB.bat(maison.building_type).get("crafted_objects", [])
		for i in range(co.size()):
			if temp == int(co[i]):
				if objet_inventaire:
					if int(inventory[numero_objet]["count"]) >= 2:
						pass  # VB decrements .Quantite (a data copy), not .Nombre
					else:
						_slot_decharger_inv(numero_objet)
				maison.set_stock_objets(i, maison.get_stock_objets(i) + 1.0)
				depose = true
				break
	if not depose:
		objet_deposer_inventaire_maison(temp, maison)


## Objet_DeposerInventaire_Maison
func objet_deposer_inventaire_maison(numero_objet: int, maison: VendettaBuilding) -> void:
	for i in range(maison.house_inventory.size()):
		if maison.house_inventory[i] == -1:
			maison.house_inventory[i] = numero_objet
			return
	objet_deposer_sol(numero_objet, false)


## Objet_Deposer_Sol
func objet_deposer_sol(numero_objet: int, objet_inventaire: bool = true) -> void:
	var S = VB.sim
	var index_tresor: int = -1
	var temp: int = int(inventory[numero_objet]["obj_idx"]) if objet_inventaire else numero_objet
	if not bool(VB.of(temp, "inseparable", false)):
		index_tresor = S.tresor_creer(int(x), int(y))
		S.treasures[index_tresor].ajouter_objet(temp)
		if objet_inventaire:
			_slot_decharger_inv(numero_objet)
		else:
			selected_obj_idx = -1
	ressources_deposer_sol(index_tresor)


## Objet_Vendre_Chateau
func objet_vendre_chateau(numero_objet: int, fief: Fief, objet_inventaire: bool = true) -> void:
	var temp: int = int(inventory[numero_objet]["obj_idx"]) if objet_inventaire else numero_objet
	if not bool(VB.of(temp, "inseparable", false)):
		set_argent(get_argent() + float(VB.of(temp, "sell_price", 0)) * EvenementsMonde.coef_vente(VB.sim, fief.id))
		var pr: Dictionary = VB.of(temp, "price_resources", {})
		for i in range(_n_res()):
			fief.set_ressource(i, fief.get_ressource(i) + float(VB.dget(pr, i, 0)))
		if objet_inventaire:
			_slot_decharger_inv(numero_objet)


func objet_equipes_detruire(i: int) -> void:
	if bool(VB.of(_eq_num(i), "morph_appearance", false)):
		choose_appearance = false
		appearance_idx = 0
	_slot_decharger_eq(i)
	actualiser_bonus()


func objet_equipes_vider_tout() -> void:
	for i in range(equipped.size()):
		objet_equipes_detruire(i)


func objet_inventaire_detruire(i: int) -> void:
	_slot_decharger_inv(i)


func objet_inventaire_vider_tout() -> void:
	for i in range(inventory.size()):
		objet_inventaire_detruire(i)


## Objet_Ajouter_Inventaire
func objet_ajouter_inventaire(indice_objet: int, nouveau_objet: bool = false) -> void:
	if equip_level == 0:
		nouveau_objet = false
	for i in range(inventory.size()):
		if not _inv_actif(i):
			_slot_charger_inv(i, indice_objet)
			if nouveau_objet and equipement_libre(indice_objet) and not bool(VB.of(indice_objet, "usable", false)):
				objet_equiper(i)
			return
		elif int(inventory[i]["obj_idx"]) == indice_objet:
			if int(inventory[i]["count"]) < int(VB.of(indice_objet, "stackable", 0)):
				inventory[i]["count"] = int(inventory[i]["count"]) + 1
				return


## Objet_Supprimer
func objet_supprimer(indice_objet: int) -> void:
	for i in range(equipped.size()):
		if _eq_actif(i) and equipped[i] == indice_objet:
			objet_equipes_detruire(i)
			return
	for i in range(inventory.size()):
		if _inv_actif(i) and int(inventory[i]["obj_idx"]) == indice_objet:
			objet_inventaire_detruire(i)
			return


func objet_ajouter_inventaire_fast(indice_objet: int) -> void:
	for i in range(inventory.size()):
		if not _inv_actif(i):
			_slot_charger_inv(i, indice_objet)
			return
		elif int(inventory[i]["obj_idx"]) == indice_objet:
			if int(inventory[i]["count"]) < int(VB.of(indice_objet, "stackable", 0)):
				inventory[i]["count"] = int(inventory[i]["count"]) + 1
				return


func inventaire_plein() -> bool:
	for i in range(inventory.size()):
		if not _inv_actif(i):
			return false
	return true


## Objet_Equiper
func objet_equiper(numero_objet: int, objet_inventaire: bool = true, cote_droit: bool = false) -> bool:
	var result: bool = false
	var t1: int = -1
	var t2: int = -1
	var temp: int = int(inventory[numero_objet]["obj_idx"]) if objet_inventaire else numero_objet
	var od: Dictionary = VB.obj(temp)
	if not bool(od.get("mount", false)) or bool(VB.race(race_idx).get("use_mount", false)):
		var cat: int = int(od.get("category", 0))
		if not bool(od.get("usable", false)):
			result = true
			if not equipement_libre(temp):
				match cat:
					0:
						if cote_droit:
							if _eq_actif(0) and _eq_actif(1):
								t1 = _eq_num(1)
								objet_equipes_detruire(1)
						elif _eq_actif(1) or (_eq_actif(0) and _eq_cat(0) == 1):
							t1 = _eq_num(0)
							objet_equipes_detruire(0)
					1:
						t1 = _eq_num(0)
						objet_equipes_detruire(0)
						if _eq_actif(1):
							t2 = _eq_num(1)
							objet_equipes_detruire(1)
					6, 7:
						if cote_droit:
							if _eq_actif(6) and _eq_actif(7):
								t1 = _eq_num(7)
								objet_equipes_detruire(7)
						elif _eq_actif(7) or (_eq_actif(6) and _eq_cat(6) == 7):
							t1 = _eq_num(6)
							objet_equipes_detruire(6)
					_:
						t1 = _eq_num(cat)
						objet_equipes_detruire(cat)
			if bool(od.get("morph_appearance", false)):
				choose_appearance = true
				appearance_idx = appearance_chosen
			match cat:
				0:
					if cote_droit:
						if _eq_actif(1):
							if _eq_actif(0):
								_slot_charger_eq(1, temp)
							else:
								_slot_charger_eq(0, _eq_num(1))
								_slot_charger_eq(1, temp)
						else:
							if _eq_actif(0) and _eq_cat(0) == 1:
								objet_ranger(0)
							_slot_charger_eq(1, temp)
					else:
						if _eq_actif(0):
							if _eq_actif(1):
								objet_ranger(1)
								_slot_charger_eq(1, _eq_num(0))
								_slot_charger_eq(0, temp)
							else:
								if objet_inventaire:
									_slot_charger_eq(1, temp)
								else:
									_slot_charger_eq(1, _eq_num(0))
									_slot_charger_eq(0, temp)
						else:
							_slot_charger_eq(0, temp)
				1:
					_slot_charger_eq(0, temp)
				6, 7:
					if cote_droit:
						if _eq_actif(7):
							if _eq_actif(6):
								_slot_charger_eq(7, temp)
							else:
								_slot_charger_eq(6, _eq_num(7))
								_slot_charger_eq(7, temp)
						else:
							_slot_charger_eq(7, temp)
					else:
						if _eq_actif(6):
							if _eq_actif(7):
								objet_ranger(7)
								_slot_charger_eq(7, _eq_num(6))
								_slot_charger_eq(6, temp)
							else:
								if objet_inventaire:
									_slot_charger_eq(7, temp)
								else:
									_slot_charger_eq(7, _eq_num(6))
									_slot_charger_eq(6, temp)
						else:
							_slot_charger_eq(6, temp)
				_:
					if cat >= 0 and cat < equipped.size():
						_slot_charger_eq(cat, temp)
			if objet_inventaire:
				_slot_decharger_inv(numero_objet)
			else:
				selected_obj_idx = -1
			if t1 >= 0:
				objet_ajouter_inventaire(t1)
			if t2 >= 0:
				objet_ajouter_inventaire(t2)
			if _eq_actif(0) and _eq_cat(0) == 1 and _eq_actif(1):
				_slot_decharger_eq(1)
			actualiser_bonus()
		elif effet_recharge_pret(temp) and Sorts.utilisable(VB.sim, self, od):
			var alive_now: bool = is_alive()
			if (alive_now or bool(od.get("usable_dead", false))) and used_obj_idx == -1 and not (alive_now and bool(od.get("self_resurrect", false))):
				if hp > float(od.get("cost_hp", 0.0)) or not alive_now:
					if energy > float(od.get("cost_energy", 0.0)):
						if magic >= float(od.get("cost_magic", 0.0)):
							if morale > float(od.get("cost_morale", 0.0)):
								if gold >= float(od.get("cost_gold", 0)):
									if _res_raw(int(od.get("cost_res_idx", 0))) >= float(od.get("cost_res_qty", 0.0)):
										used_obj_idx = temp
										gestion_niveau(LV_OBJET, int(od.get("skill_idx", 0)), float(od.get("xp", 0.0)))
										set_vie(hp - float(od.get("cost_hp", 0.0)))
										set_energie(energy - float(od.get("cost_energy", 0.0)))
										set_magie(magic - float(od.get("cost_magic", 0.0)))
										set_moral(morale - float(od.get("cost_morale", 0.0)))
										if bool(od.get("single_use", false)):
											if objet_inventaire:
												_slot_decharger_inv(numero_objet)
											else:
												selected_obj_idx = -1
										set_argent(get_argent() - float(od.get("cost_gold", 0)))
										if float(od.get("cost_res_qty", 0.0)) > 0.0:
											var ri: int = int(od.get("cost_res_idx", 0))
											set_ressource(ri, get_ressource(ri) - float(od.get("cost_res_qty", 0.0)))
										if int(od.get("cooldown", 0)) > 0:
											effet_recharge_ajouter(temp, int(od.get("cooldown", 0)))
										result = true
									else:
										set_commentaires(_msg(47))
								else:
									set_commentaires(_msg(45))
							else:
								set_commentaires(_msg(20))
						else:
							set_commentaires(_msg(19))
					else:
						set_commentaires(_msg(18))
				else:
					set_commentaires(_msg(17))
	return result


## Equipement_Libre
func equipement_libre(indice_objet: int) -> bool:
	var cat: int = int(VB.of(indice_objet, "category", 0))
	match cat:
		0:
			return not (_eq_actif(0) and _eq_actif(1)) and not (_eq_actif(0) and _eq_cat(0) == 1)
		1:
			return not (_eq_actif(0) or _eq_actif(1))
		6, 7:
			return not (_eq_actif(6) and _eq_actif(7))
		_:
			return not _eq_actif(cat)


func objet_posseder(numero_objet: int) -> bool:
	return objet_nombre_type(numero_objet) > 0


func objet_equipe_nombre_type(numero_objet: int) -> int:
	var n: int = 0
	for i in range(equipped.size()):
		if _eq_actif(i) and equipped[i] == numero_objet:
			n += 1
	return n


func objet_nombre_type(numero_objet: int) -> int:
	var n: int = 0
	for i in range(equipped.size()):
		if _eq_actif(i) and equipped[i] == numero_objet:
			n += 1
	for i in range(inventory.size()):
		if _inv_actif(i) and int(inventory[i]["obj_idx"]) == numero_objet:
			n += int(inventory[i]["count"])
	return n


func objet_nombre_total(inventaire: bool = false) -> int:
	var n: int = 0
	if not inventaire:
		for i in range(equipped.size()):
			if _eq_actif(i):
				n += 1
	for i in range(inventory.size()):
		if _inv_actif(i):
			n += 1
	return n


func ressources_total_prix() -> int:
	var total: int = 0
	for i in range(resources.size()):
		total = VB.clng(total + resources[i] * float(VB.res(i).get("sell_price", 0.0)))
	return total


func objets_total_prix() -> int:
	var total: int = 0
	for i in range(equipped.size()):
		if _eq_actif(i) and not bool(VB.of(equipped[i], "inseparable", false)):
			total += int(VB.of(equipped[i], "sell_price", 0))
	for i in range(inventory.size()):
		if _inv_actif(i) and not bool(VB.of(int(inventory[i]["obj_idx"]), "inseparable", false)):
			total += int(VB.of(int(inventory[i]["obj_idx"]), "sell_price", 0))
	return total


## Objet_Ranger
func objet_ranger(numero_objet: int) -> void:
	if not inventaire_plein():
		objet_ajouter_inventaire(_eq_num(numero_objet))
		objet_equipes_detruire(numero_objet)
		actualiser_bonus()
		if attack > get_max_attaque():
			attack = get_max_attaque()
		if defense > get_max_defense():
			defense = get_max_defense()


func objet_ranger_armes() -> void:
	arreter()
	if _eq_actif(0):
		objet_ranger(0)
	if _eq_actif(1):
		objet_ranger(1)


## Objet_Prendre_Premier (VB has no Exit For: ends on the last stack)
func objet_prendre_premier() -> void:
	for i in range(inventory.size()):
		if _inv_actif(i):
			selected_obj_idx = int(inventory[i]["obj_idx"])
			_slot_decharger_inv(i)


# ================================================================= Bonuses
## Actualiser_Bonus
func actualiser_bonus() -> void:
	var S = VB.sim
	bonus_vitality = 1.0
	bonus_berserk = berserk
	gen_enabled = false
	auto_attack = false
	attack_cause_effects.clear()
	if attack_cause_effect >= 0:
		attack_cause_effects.append(attack_cause_effect)
	gen_gold = 0.0
	for i in range(gen_resources.size()):
		gen_resources[i] = 0.0
	var t_vie: int = bonus_max_hp
	var t_ene: int = bonus_max_energy
	var t_mag: int = bonus_max_magic
	var t_mor: int = bonus_max_morale
	var t_att: int = bonus_max_attack
	var t_def: int = bonus_max_defense
	cost_hp = 0.0
	cost_energy = 0.0
	cost_magic = 0.0
	cost_morale = 0.0
	cost_gold = 0.0
	cost_res_idx = 0
	cost_res_qty = 0.0
	poison_dps = 0
	poison_attacker_id = -1
	attack_cooldown_obj = 0
	projectile_count = 1
	ajuster_bonus()
	for i in range(equipped.size()):
		if _eq_actif(i):
			var lvl: int = get_niveau_comp_objets(_eq_comp(i))
			var bo: Dictionary = VB.of(_eq_num(i), "bonus_object_skills", {})
			for j in range(bonus_object_skills.size()):
				bonus_object_skills[j] = bonus_object_skills[j] + objet_equipe_bonus_sup(lvl, float(VB.clng(float(VB.dget(bo, j, 0)))))
	for e in temp_effects:
		var oi: int = int(e["obj_idx"])
		var lvl2: int = get_niveau_comp_objets(int(VB.of(oi, "skill_idx", 0)))
		var bo2: Dictionary = VB.of(oi, "bonus_object_skills", {})
		for j in range(bonus_object_skills.size()):
			bonus_object_skills[j] = bonus_object_skills[j] + objet_equipe_bonus_sup(lvl2, float(VB.dget(bo2, j, 0)))
	for i in range(bonus_object_skills.size()):
		bonus_object_skills[i] = VB.clng(bonus_object_skills[i] * _arr_f(coef_race_obj, i))
	appearance_overlays.clear()
	mount_obj_idx = -1
	for i in range(2, equipped.size()):
		if equipped[i] > -1:
			ajouter_bonus_objet(equipped[i])
	for i in range(0, mini(2, equipped.size())):
		if equipped[i] > -1:
			ajouter_bonus_objet(equipped[i])
	for e in temp_effects.duplicate():
		ajouter_bonus_objet(int(e["obj_idx"]), true, int(e["owner_id"]))
	bonus_max_hp = VB.clng(bonus_max_hp * coef_race_hp)
	bonus_max_energy = VB.clng(bonus_max_energy * coef_race_energy)
	bonus_max_magic = VB.clng(bonus_max_magic * coef_race_magic)
	bonus_max_morale = VB.clng(bonus_max_morale * coef_race_morale)
	bonus_max_attack = VB.clng(bonus_max_attack * coef_race_attack)
	bonus_max_defense = VB.clng(bonus_max_defense * coef_race_defense)
	for i in range(bonus_special_skills.size()):
		bonus_special_skills[i] = VB.clng(bonus_special_skills[i] * _arr_f(coef_race_spec, i))
	var pmr: int = int(_cfg("max_resources", 20))
	for i in range(bonus_resource_skills.size()):
		bonus_resource_skills[i] = VB.clng(bonus_resource_skills[i] + pmr * _arr_f(coef_race_res, i) - pmr)
	for i in range(bonus_service_skills.size()):
		bonus_service_skills[i] = VB.clng(bonus_service_skills[i] * _arr_f(coef_race_srv, i))
	if bonus_move <= 1:
		bonus_move = 0 if immobile else 1
	if bonus_max_hp <= 0: bonus_max_hp = 1
	if bonus_max_energy <= 0: bonus_max_energy = 1
	if bonus_max_magic <= 0: bonus_max_magic = 1
	if bonus_max_morale <= 0: bonus_max_morale = 1
	if bonus_max_attack <= 0: bonus_max_attack = 1
	if bonus_max_defense <= 0: bonus_max_defense = 1
	bonus_move = bonus_move + bonus_speed
	if bonus_speed < 0 and bonus_move < 1 and not immobile and VB.sim != null and not VB.sim.evenement.is_empty():
		bonus_move = 1   # the slowest creatures still crawl in the frost
	# VB divides by the previous maxima (a MsgBox reports 0); guard against 0.
	if t_vie != 0: hp = hp * bonus_max_hp / t_vie
	if t_ene != 0: energy = energy * bonus_max_energy / t_ene
	if t_mag != 0: magic = magic * bonus_max_magic / t_mag
	if t_mor != 0: morale = morale * bonus_max_morale / t_mor
	if t_vie != 0: hp_regen_pool = hp_regen_pool * bonus_max_hp / t_vie
	if t_ene != 0: energy_regen_pool = energy_regen_pool * bonus_max_energy / t_ene
	if t_mag != 0: magic_regen_pool = magic_regen_pool * bonus_max_magic / t_mag
	if t_mor != 0: morale_regen_pool = morale_regen_pool * bonus_max_morale / t_mor
	if t_att != 0: attack = attack * bonus_max_attack / t_att
	if t_def != 0: defense = defense * bonus_max_defense / t_def
	if attack > bonus_max_attack:
		attack = bonus_max_attack
	if armor > bonus_max_defense:
		bonus_max_defense = armor
	if defense > bonus_max_defense:
		defense = bonus_max_defense
	for i in range(resources.size()):
		if resources[i] > get_max_ressources(i):
			resources[i] = get_max_ressources(i)


## Ajouter_Bonus_Objet
func ajouter_bonus_objet(numero: int, effet_temp: bool = false, proprietaire: int = -1) -> void:
	var od: Dictionary = VB.obj(numero)
	var comp: int
	if proprietaire == -1:
		comp = get_niveau_comp_objets(int(od.get("skill_idx", 0)))
	else:
		var p: VendettaCharacter = _perso(proprietaire)
		comp = p.get_niveau_comp_objets(int(od.get("skill_idx", 0))) if p != null else get_niveau_comp_objets(int(od.get("skill_idx", 0)))
	var b_move: float = float(od.get("bonus_move", 0.0))
	if not get_volant():
		if objet_equipe_bonus_sup(comp, b_move) >= 1:
			bonus_move = base_step + objet_equipe_bonus_sup(comp, b_move)
	if objet_equipe_bonus_sup(comp, b_move) < 0:
		bonus_move = VB.clng(base_step + b_move)
	bonus_speed = bonus_speed + objet_equipe_bonus_sup(comp, float(od.get("bonus_speed", 0.0)))
	bonus_vitality = bonus_vitality + float(od.get("bonus_vitality", 0.0))
	bonus_max_hp = bonus_max_hp + objet_equipe_bonus_sup(comp, float(od.get("bonus_hp", 0)))
	bonus_max_energy = bonus_max_energy + objet_equipe_bonus_sup(comp, float(od.get("bonus_energy", 0)))
	bonus_max_magic = bonus_max_magic + objet_equipe_bonus_sup(comp, float(od.get("bonus_magic", 0)))
	bonus_max_morale = bonus_max_morale + objet_equipe_bonus_sup(comp, float(od.get("bonus_morale", 0)))
	bonus_max_attack = bonus_max_attack + objet_equipe_bonus_sup(comp, float(od.get("bonus_attack", 0)))
	bonus_max_defense = bonus_max_defense + objet_equipe_bonus_sup(comp, float(od.get("bonus_defense", 0)))
	if int(od.get("attack_resistance", -1)) > 0 and not effet_temp:
		bonus_attack_resistance = int(od.get("attack_resistance", -1))
	bonus_attack_range = bonus_attack_range + objet_equipe_portee_sup(comp, float(od.get("bonus_range", 0)))
	if int(od.get("projectile_race", -1)) > 0:
		projectile_race = int(od.get("projectile_race", -1))
	bonus_aoe_radius = bonus_aoe_radius + objet_equipe_surface_sup(comp, float(od.get("aoe_radius", 0)))
	if int(od.get("attack_cause_effect", -1)) >= 0:
		attack_cause_effects.append(int(od.get("attack_cause_effect", -1)))
	if bool(od.get("auto_attack", false)):
		auto_attack = true
	if int(od.get("berserk", 0)) > 0:
		bonus_berserk = int(od.get("berserk", 0))
	if not effet_temp:
		cost_hp += float(od.get("cost_hp", 0.0))
		cost_energy += float(od.get("cost_energy", 0.0))
		cost_magic += float(od.get("cost_magic", 0.0))
		cost_morale += float(od.get("cost_morale", 0.0))
		cost_gold += float(od.get("cost_gold", 0))
		if int(od.get("cost_res_idx", 0)) > 0:
			cost_res_idx = int(od.get("cost_res_idx", 0))
		cost_res_qty += float(od.get("cost_res_qty", 0.0))
	if float(od.get("poison", 0.0)) > 0.0:
		var ps: int = objet_equipe_bonus_sup(comp, float(od.get("poison", 0.0)))
		poison_dps = poison_dps + (1 if ps < 1 else ps)
		if proprietaire >= 0:
			poison_attacker_id = proprietaire
	attack_cooldown_obj = attack_cooldown_obj + int(od.get("attack_cooldown", 0))
	projectile_count = projectile_count + objet_equipe_bonus_sup(comp, float(od.get("extra_projectiles", 0.0)))
	var bs: Dictionary = od.get("bonus_special_skills", {})
	for j in range(bonus_special_skills.size()):
		bonus_special_skills[j] = bonus_special_skills[j] + objet_equipe_bonus_sup(comp, float(VB.dget(bs, j, 0)))
	var br: Dictionary = od.get("bonus_resource_skills", {})
	for j in range(bonus_resource_skills.size()):
		bonus_resource_skills[j] = bonus_resource_skills[j] + objet_equipe_bonus_sup(comp, float(VB.dget(br, j, 0)))
	var bsv: Dictionary = od.get("bonus_service_skills", {})
	for j in range(bonus_service_skills.size()):
		bonus_service_skills[j] = bonus_service_skills[j] + objet_equipe_bonus_sup(comp, float(VB.dget(bsv, j, 0)))
	if float(od.get("gain_gold", 0.0)) > 0.0:
		gen_gold = gen_gold + objet_equipe_gain_sup(comp, float(od.get("gain_gold", 0.0)))
		gen_enabled = true
	var gr: Dictionary = od.get("gain_resources", {})
	for j in range(gen_resources.size()):
		var g: float = float(VB.dget(gr, j, 0.0))
		if g > 0.0:
			gen_resources[j] = gen_resources[j] + objet_equipe_gain_sup(comp, g)
			gen_enabled = true
	bonus_armor = bonus_armor + objet_equipe_armure_sup(comp, float(od.get("bonus_armor", 0)))
	bonus_max_resources_obj = bonus_max_resources_obj + objet_equipe_bonus_sup(comp, float(od.get("bonus_max_resources", 0)))
	bonus_regen_hp += float(od.get("bonus_regen_hp", 0.0))
	bonus_regen_energy += float(od.get("bonus_regen_energy", 0.0))
	bonus_regen_magic += float(od.get("bonus_regen_magic", 0.0))
	bonus_regen_morale += float(od.get("bonus_regen_morale", 0.0))
	var bres: Dictionary = od.get("bonus_resistances", {})
	for j in range(bonus_resistances.size()):
		var bv: float = float(VB.dget(bres, j, 0.0))
		if bv != 0.0:
			bonus_resistances[j] = bonus_resistances[j] - bv
			if bonus_resistances[j] < GameDB.res_min:
				bonus_resistances[j] = GameDB.res_min
			elif bonus_resistances[j] > GameDB.res_max:
				bonus_resistances[j] = GameDB.res_max
	# appearance overlays (display)
	if not (choose_appearance or appearance_locked) or bool(od.get("mount", false)):
		if str(od.get("appearance_file_m", "")) != "" or str(od.get("appearance_file_f", "")) != "":
			var is_mount: bool = bool(od.get("mount", false))
			appearance_overlays.append({"file": str(od.get("appearance_file_f" if female else "appearance_file_m", "")), "is_mount": is_mount, "obj_idx": numero})
			if is_mount:
				mount_obj_idx = numero
				mount_index = appearance_overlays.size()
				app_width = int(od.get("appearance_w", 0))
				app_height = int(od.get("appearance_h", 0))
				if app_width == 0:
					app_width = width
					app_dx_tmp = 0
				else:
					app_dx_tmp = VB.clng(-((app_width - width) / 2.0))
				if app_height == 0:
					app_height = height
					app_dy_tmp = 0
				else:
					app_dy_tmp = VB.clng(-((app_height - height) / 2.0))
				var adx: Array = od.get("appearance_dx", [0, 0, 0, 0, 0])
				var ady: Array = od.get("appearance_dy", [0, 0, 0, 0, 0])
				var afg: Array = od.get("appearance_fg", [false, false, false, false, false])
				app_dx[0] = int(adx[3]); app_dy[0] = int(ady[3]); app_fg[0] = not bool(afg[3])
				for j in range(1, 5):
					app_dx[j] = int(adx[j]); app_dy[j] = int(ady[j]); app_fg[j] = not bool(afg[j])
	if bool(od.get("flying", false)):
		bonus_flying = true


## Ajuster_Bonus
func ajuster_bonus() -> void:
	bonus_regen_hp = regen_hp
	bonus_regen_energy = regen_energy
	bonus_regen_magic = regen_magic
	bonus_regen_morale = regen_morale
	bonus_move = base_step
	bonus_speed = 0
	bonus_max_hp = max_hp
	bonus_max_energy = max_energy
	bonus_max_magic = max_magic
	bonus_max_morale = max_morale
	bonus_max_attack = max_attack
	bonus_max_defense = max_defense
	bonus_attack_range = attack_range
	projectile_race = int(VB.race(race_idx).get("projectile_race", -1))   # Phares: the mage needs no weapon
	for j in range(bonus_special_skills.size()):
		bonus_special_skills[j] = special_skills[j]
	for j in range(bonus_resource_skills.size()):
		bonus_resource_skills[j] = resource_skills[j]
	for j in range(bonus_service_skills.size()):
		bonus_service_skills[j] = service_skills[j]
	for j in range(bonus_object_skills.size()):
		bonus_object_skills[j] = object_skills[j]
	for j in range(bonus_resistances.size()):
		bonus_resistances[j] = base_resistances[j]
	bonus_max_resources_obj = bonus_max_resources_race
	bonus_attack_resistance = attack_resistance
	bonus_aoe_radius = aoe_radius
	bonus_armor = armor
	mount_index = 0
	bonus_flying = flying


func objet_equipe_bonus_sup(comp: int, v: float) -> int:
	return VB.vint((((v * comp / object_skills_start) - v) * CoefExpCompObjetsBonus) + v)


func objet_equipe_gain_sup(comp: int, v: float) -> float:
	return (((v * comp / object_skills_start) - v) * CoefExpCompObjetsBonus) + v


func objet_equipe_portee_sup(comp: int, v: float) -> int:
	return VB.vint((((v * comp / object_skills_start) - v) * CoefExpCompPorteeBonus) + v)


func objet_equipe_surface_sup(comp: int, v: float) -> int:
	return VB.vint((((v * comp / object_skills_start) - v) * CoefExpCompSurfaceBonus) + v)


func objet_equipe_armure_sup(comp: int, v: float) -> int:
	return VB.vint((((v * comp / object_skills_start) - v) * CoefExpCompArmureBonus) + v)


func objet_equipe_invocation_sup(comp: int, v: float) -> float:
	var regle1: float = float(VB.sim.rule_multiple_summons) if VB.sim != null else 50.0
	var t: float = (((v * comp / object_skills_start) - v) * (regle1 / 100.0)) + v
	return 1.0 if t < 1.0 else t


# ================================================================= Stats
func get_max_vie() -> float: return float(bonus_max_hp)
func get_max_energie() -> float: return float(bonus_max_energy)
func get_max_magie() -> float: return float(bonus_max_magic)
func get_max_moral() -> float: return float(bonus_max_morale)
func get_max_attaque() -> float: return float(bonus_max_attack)
func get_max_defense() -> float: return float(bonus_max_defense)
func get_portee_attaque() -> float: return float(bonus_attack_range)
func get_bonus_vie() -> float: return float(VB.vint(bonus_max_hp - max_hp * coef_race_hp))
func get_bonus_energie() -> float: return float(VB.vint(bonus_max_energy - max_energy * coef_race_energy))
func get_bonus_magie() -> float: return float(VB.vint(bonus_max_magic - max_magic * coef_race_magic))
func get_bonus_moral() -> float: return float(VB.vint(bonus_max_morale - max_morale * coef_race_morale))
func get_bonus_attaque() -> float: return float(VB.vint(bonus_max_attack - max_attack * coef_race_attack))
func get_bonus_defense() -> float: return float(VB.vint(bonus_max_defense - max_defense * coef_race_defense))
func get_bonus_deplacement() -> float: return float(bonus_move - base_step)
func get_armure() -> int: return bonus_armor
func get_attaque() -> float: return attack
func get_defense() -> float: return defense


func get_vie() -> float:
	return get_max_vie() if hp + hp_regen_pool > get_max_vie() else hp + hp_regen_pool


func get_energie() -> float:
	return get_max_energie() if energy + energy_regen_pool > get_max_energie() else energy + energy_regen_pool


func get_magie() -> float:
	return get_max_magie() if magic + magic_regen_pool > get_max_magie() else magic + magic_regen_pool


func get_moral() -> float:
	return get_max_moral() if morale + morale_regen_pool > get_max_moral() else morale + morale_regen_pool


func _obj_xp_for(bonus_key: String, delta: float) -> void:
	for i in range(equipped.size()):
		if _eq_int(i, bonus_key) > 0:
			gestion_niveau(LV_OBJET, _eq_comp(i), delta)


## Definir_Vie (Let)
func set_vie(valeur: float) -> void:
	if is_alive() and valeur <= 0.0:
		valeur = 0.0
		set_vivant(false)
	if valeur < hp:
		var d: float = hp - valeur
		gestion_niveau(LV_VIE, 0, d * max_hp / maxf(1.0, bonus_max_hp))
		if get_bonus_vie() > 0:
			_obj_xp_for("bonus_hp", d * max_hp / maxf(1.0, bonus_max_hp) * CoefExpCompObjetsVie)
	hp = valeur
	if hp > get_max_vie():
		hp = get_max_vie()


func set_energie(valeur: float) -> void:
	if valeur < energy:
		var d: float = energy - valeur
		gestion_niveau(LV_ENERGIE, 0, d)
		if get_bonus_energie() > 0:
			_obj_xp_for("bonus_energy", d * CoefExpCompObjetsEnergie)
	energy = valeur
	if energy < 0.0:
		energy = 0.0
	elif energy > get_max_energie():
		energy = get_max_energie()


func set_magie(valeur: float) -> void:
	if valeur < magic:
		var d: float = magic - valeur
		gestion_niveau(LV_MAGIE, 0, d * max_magic / maxf(1.0, bonus_max_magic))
		if get_bonus_magie() > 0:
			_obj_xp_for("bonus_magic", d * max_magic / maxf(1.0, bonus_max_magic) * CoefExpCompObjetsMagie)
	magic = valeur
	if magic < 0.0:
		magic = 0.0
	elif magic > get_max_magie():
		magic = get_max_magie()


func set_moral(valeur: float) -> void:
	if valeur < morale:
		var d: float = morale - valeur
		gestion_niveau(LV_MORAL, 0, d)
		if get_bonus_moral() > 0:
			_obj_xp_for("bonus_morale", d * CoefExpCompObjetsMoral)
	morale = valeur
	if morale < 0.0:
		morale = 0.0
	elif morale > get_max_moral():
		morale = get_max_moral()


func set_attaque(valeur: float) -> void:
	if valeur < 0.0:
		valeur = 0.0
	elif valeur > get_max_attaque():
		valeur = get_max_attaque()
	if valeur < attack:
		var d: float = attack - valeur
		gestion_niveau(LV_ATTAQUE, 0, d * max_attack / maxf(1.0, bonus_max_attack))
		if get_bonus_attaque() > 0:
			_obj_xp_for("bonus_attack", d * max_attack / maxf(1.0, bonus_max_attack) * CoefExpCompObjetsAttaque)
	attack = valeur


func set_defense(valeur: float) -> void:
	if valeur < get_armure():
		valeur = get_armure()
	if valeur > get_max_defense():
		valeur = get_max_defense()
	if valeur < defense:
		var d: float = defense - valeur
		gestion_niveau(LV_DEFENSE, 0, d * max_defense / maxf(1.0, bonus_max_defense))
		if get_bonus_defense() > 0:
			_obj_xp_for("bonus_defense", d * max_defense / maxf(1.0, bonus_max_defense) * CoefExpCompObjetsDefense)
	defense = valeur


# ================================================================= Leveling
## Gestion_Niveau: kind selects the VB ByRef set (Carac, Exp, Niv, ExpNiv, ExpNivPlus).
func gestion_niveau(kind: int, idx: int, gain: float) -> void:
	if not gain_experience:
		return
	match kind:
		LV_VIE:
			xp_hp += gain
			while xp_hp >= xp_next_hp:
				max_hp += 1; lvl_hp += 1; xp_lvl_hp = xp_next_hp
				xp_next_hp += (lvl_hp + 1) * CoefExpVie
				actualiser_bonus()
		LV_ENERGIE:
			xp_energy += gain
			while xp_energy >= xp_next_energy:
				max_energy += 1; lvl_energy += 1; xp_lvl_energy = xp_next_energy
				xp_next_energy += (lvl_energy + 1) * CoefExpEnergie
				actualiser_bonus()
		LV_MAGIE:
			xp_magic += gain
			while xp_magic >= xp_next_magic:
				max_magic += 1; lvl_magic += 1; xp_lvl_magic = xp_next_magic
				xp_next_magic += (lvl_magic + 1) * CoefExpMagie
				actualiser_bonus()
		LV_MORAL:
			xp_morale += gain
			while xp_morale >= xp_next_morale:
				max_morale += 1; lvl_morale += 1; xp_lvl_morale = xp_next_morale
				xp_next_morale += (lvl_morale + 1) * CoefExpMoral
				actualiser_bonus()
		LV_ATTAQUE:
			xp_attack += gain
			while xp_attack >= xp_next_attack:
				max_attack += 1; lvl_attack += 1; xp_lvl_attack = xp_next_attack
				xp_next_attack += (lvl_attack + 1) * CoefExpAttaque
				actualiser_bonus()
		LV_DEFENSE:
			xp_defense += gain
			while xp_defense >= xp_next_defense:
				max_defense += 1; lvl_defense += 1; xp_lvl_defense = xp_next_defense
				xp_next_defense += (lvl_defense + 1) * CoefExpDefense
				actualiser_bonus()
		LV_RESSOURCE:
			if idx < 0 or idx >= xp_resource_skills.size():
				return
			xp_resource_skills[idx] += gain
			while xp_resource_skills[idx] >= xp_next_resource_skills[idx]:
				max_resources_arr[idx] += 1; resource_skills[idx] += 1
				xp_lvl_resource_skills[idx] = xp_next_resource_skills[idx]
				xp_next_resource_skills[idx] += (resource_skills[idx] + 1) * CoefExpCompRessources
				actualiser_bonus()
		LV_SERVICE:
			if idx < 0 or idx >= xp_service_skills.size():
				return
			xp_service_skills[idx] += gain
			while xp_service_skills[idx] >= xp_next_service_skills[idx]:
				service_skills[idx] += 1; lvl_service_skills[idx] += 1
				xp_lvl_service_skills[idx] = xp_next_service_skills[idx]
				xp_next_service_skills[idx] += (lvl_service_skills[idx] + 1) * CoefExpCompServices
				actualiser_bonus()
		LV_OBJET:
			if idx < 0 or idx >= xp_object_skills.size():
				return
			xp_object_skills[idx] += gain
			while xp_object_skills[idx] >= xp_next_object_skills[idx]:
				object_skills[idx] += 1; lvl_object_skills[idx] += 1
				xp_lvl_object_skills[idx] = xp_next_object_skills[idx]
				xp_next_object_skills[idx] += (lvl_object_skills[idx] + 1) * CoefExpCompObjets
				actualiser_bonus()
		LV_SPECIALE:
			if idx < 0 or idx >= xp_special_skills.size():
				return
			xp_special_skills[idx] += gain
			while xp_special_skills[idx] >= xp_next_special_skills[idx]:
				special_skills[idx] += 1; lvl_special_skills[idx] += 1
				xp_lvl_special_skills[idx] = xp_next_special_skills[idx]
				xp_next_special_skills[idx] += (lvl_special_skills[idx] + 1) * CoefExpCompSpeciales
				actualiser_bonus()


func gestion_tous_niveaux() -> void:
	for k in [LV_VIE, LV_ENERGIE, LV_MAGIE, LV_MORAL, LV_ATTAQUE, LV_DEFENSE]:
		gestion_niveau(k, 0, 0.0)
	for i in range(special_skills.size()):
		gestion_niveau(LV_SPECIALE, i, 0.0)
	for i in range(resource_skills.size()):
		gestion_niveau(LV_RESSOURCE, i, 0.0)
	for i in range(service_skills.size()):
		gestion_niveau(LV_SERVICE, i, 0.0)
	for i in range(object_skills.size()):
		gestion_niveau(LV_OBJET, i, 0.0)


## Gestion_Niveau_Comp_Speciale
func gestion_niveau_comp_speciale(indice: int, score: float) -> void:
	var ce: float = 0.0
	var ceo: float = 0.0
	match indice:
		0:
			ce = CoefExpCompConstruction; ceo = CoefExpCompConstructionObjet
		1:
			ce = CoefExpCompDestruction; ceo = CoefExpCompDestructionObjet
		2:
			if score > attack:
				score = attack
			ce = CoefExpCompCoupCritique; ceo = CoefExpCompCoupCritiqueObjet
		3:
			ce = CoefExpCompMarchandage; ceo = CoefExpCompMarchandageObjet
	gestion_niveau(LV_SPECIALE, indice, score * ce * CoefExpCompSpeciales)
	if bonus_competence_speciales(indice):
		for i in range(equipped.size()):
			if _eq_dict(i, "bonus_special_skills", indice) > 0:
				gestion_niveau(LV_OBJET, _eq_comp(i), score * ce * CoefExpCompSpeciales * ceo)


## Prix_Marchandee (returns a VB Integer)
func prix_marchandee(prix: float) -> int:
	var lvl: float = maxf(1.0, get_niveau_comp_speciales(3))
	return VB.clng(prix / 2.0 * (1.0 + 1.0 * float(_cfg("start_special_lvl", 20)) / lvl))


## Gestion_Niveau_Prime
func gestion_niveau_prime(score: float) -> void:
	var c2: float = float(VB.srv(2).get("xp_coef", 0.0))
	gestion_niveau(LV_SERVICE, 1, score * c2)
	if bonus_competence_services(1):
		for i in range(equipped.size()):
			if _eq_dict(i, "bonus_service_skills", 1) > 0:
				gestion_niveau(LV_OBJET, _eq_comp(i), score * c2)


## Gestion_Niveau_Resistances
func gestion_niveau_resistances(indice: int, score: float) -> void:
	if indice >= 0 and bonus_resistance(indice):
		for i in range(equipped.size()):
			if _eq_actif(i):
				var bv: float = float(VB.dget(VB.of(_eq_num(i), "bonus_resistances", {}), indice, 0.0))
				if bv > 0.0:
					gestion_niveau(LV_OBJET, _eq_comp(i), score * max_hp / maxf(1.0, bonus_max_hp) * CoefExpCompObjetsResistance * bv)


func _prog(xp: float, lvl_xp: float, next_xp: float) -> float:
	var d: float = next_xp - lvl_xp
	return (xp - lvl_xp) / d if d != 0.0 else 0.0


func progression_vie() -> float: return _prog(xp_hp, xp_lvl_hp, xp_next_hp)
func progression_energie() -> float: return _prog(xp_energy, xp_lvl_energy, xp_next_energy)
func progression_magie() -> float: return _prog(xp_magic, xp_lvl_magic, xp_next_magic)
func progression_moral() -> float: return _prog(xp_morale, xp_lvl_morale, xp_next_morale)
func progression_attaque() -> float: return _prog(xp_attack, xp_lvl_attack, xp_next_attack)
func progression_defense() -> float: return _prog(xp_defense, xp_lvl_defense, xp_next_defense)
func progression_comp_speciale(i: int) -> float: return _prog(xp_special_skills[i], xp_lvl_special_skills[i], xp_next_special_skills[i])
func progression_comp_ressource(i: int) -> float: return _prog(xp_resource_skills[i], xp_lvl_resource_skills[i], xp_next_resource_skills[i])
func progression_comp_service(i: int) -> float: return _prog(xp_service_skills[i], xp_lvl_service_skills[i], xp_next_service_skills[i])
func progression_comp_objet(i: int) -> float: return _prog(xp_object_skills[i], xp_lvl_object_skills[i], xp_next_object_skills[i])


# ================================================================= Resources & skills getters
func get_ressource(i: int) -> float:
	if i >= 0 and i < resources.size():
		return resources[i]
	return 0.0


func set_ressource(i: int, v: float) -> void:
	if i < 0 or i >= resources.size():
		return  # VB writes out of bounds (bounds checks off): ignored here
	resources[i] = v
	if resources[i] > get_max_ressources(i):
		resources[i] = get_max_ressources(i)
	elif resources[i] < 0.0:
		resources[i] = 0.0


func get_ressources_totales() -> float:
	var t: float = 0.0
	for v in resources:
		t += v
	return t


func get_max_ressources(i: int) -> float:
	if i >= 0 and i < max_resources_arr.size():
		return float(max_resources_arr[i] + bonus_max_resources_obj)
	return 0.0


func get_niveau_comp_speciales(i: int) -> int: return _arr_i(bonus_special_skills, i)
func get_niveau_comp_ressources(i: int) -> int: return _arr_i(bonus_resource_skills, i)
func get_niveau_comp_services(i: int) -> int: return _arr_i(bonus_service_skills, i)
func get_niveau_comp_objets(i: int) -> int: return _arr_i(bonus_object_skills, i)


func bonus_competence_speciales(i: int) -> bool:
	return _arr_i(bonus_special_skills, i) > _arr_i(special_skills, i) * _arr_f(coef_race_spec, i)


func bonus_competence_ressources(i: int) -> bool:
	var pmr: int = int(_cfg("max_resources", 20))
	return _arr_i(bonus_resource_skills, i) + pmr > (_arr_i(resource_skills, i) + pmr) * _arr_f(coef_race_res, i)


func bonus_competence_services(i: int) -> bool:
	return _arr_i(bonus_service_skills, i) > _arr_i(service_skills, i) * _arr_f(coef_race_srv, i)


func bonus_competence_objets(i: int) -> bool:
	return _arr_i(bonus_object_skills, i) > _arr_i(object_skills, i) * _arr_f(coef_race_obj, i)


## Not in VB: a player's hero for whom no IA was chosen in the menu plays, in
## "mode auto", the one of its race (IA_Defaut). "": does not apply.
func ia_par_defaut() -> String:
	if joueur <= 0 or is_summon or choose_ai or choose_ai_script:
		return ""
	return str(VB.race(race_idx).get("ia_default", ""))


func is_inactif() -> bool:
	return action == 0 or action == 100


func get_ia_berserk() -> int:
	return bonus_berserk


## Calculer_Vitalite
func calculer_vitalite() -> void:
	if is_alive():
		vitality = bonus_vitality
		var r: float = hp / bonus_max_hp
		if r < 0.5:
			vitality -= 0.45 if r < 0.1 else (0.25 if r < 0.25 else 0.125)
		r = energy / bonus_max_energy
		if r < 0.5:
			vitality -= 0.45 if r < 0.1 else (0.25 if r < 0.25 else 0.125)
		r = morale / bonus_max_morale
		if r < 0.5:
			vitality -= 0.45 if r < 0.1 else (0.25 if r < 0.25 else 0.125)
		if vitality < 0.1:
			vitality = 0.1
	else:
		vitality = 0.0


func get_effet_attaque() -> int:
	var montre: int = Panoplies.effet(self) if joueur == 0 and not is_projectile else -1   # (not in VB) that of the weapon they are seen with
	if montre >= 0:
		return montre
	if _eq_actif(0):
		return int(VB.of(_eq_num(0), "attack_effect", -1))
	for i in range(1, equipped.size()):   # (not in VB) bare-handed: their fangs, if they have them on
		if _eq_cat(i) == 3 and int(VB.of(_eq_num(i), "attack_effect", -1)) >= 0:
			return int(VB.of(_eq_num(i), "attack_effect", -1))
	return attack_effect


func get_attaque_resistance() -> int:
	return bonus_attack_resistance


func get_argent() -> float:
	return gold


func set_argent(v: float) -> void:
	gold = v
	if gold < 0.0:
		gold = 0.0
	elif gold > 10000000.0:
		gold = 10000000.0


func set_duree_immobilisation(v: float) -> void:
	stun_ticks = v
	current_resource = -1


## (not in VB) The lake where this character goes by boat, 0: none
func _lac_barque() -> int:
	var S: GameSimulation = VB.sim
	if id < 0 or id >= S.houses.size() or not Peche.est_pecherie(S.houses[id].building_type):
		return 0   # nearly everybody
	return S.world.barques().lac_de(S, self)


## Calculer_Longueur_Pas
func calculer_longueur_pas() -> void:
	if hp > 0.0:
		step_len = floori(bonus_move * vitality)
		if not bonus_flying:
			var S: GameSimulation = VB.sim
			var W: WorldMap = S.world
			var coef: float = 0.0
			# a fisherman's boat: nearly nobody, not worth a call for the others
			var lac: int = _lac_barque() if id >= 0 and id < S.houses.size() and S.houses[id].building_type == S.type_pecherie else 0
			if lac > 0 and W.barques().lac_ici(int(x), int(y) + height - W.tile_h) == lac:
				coef = Barques.COEF   # and stays dry
			elif fief_id >= 0 and fief_id < S.fiefs.size() and S.fiefs[fief_id].horde and Mer.est_kraken(S, self):
				coef = Mer.VITESSE
			else:
				coef = W.coef_vitesse(self, int(x), int(y) + height - W.tile_h)
			step_len = floori(step_len * coef)
		if step_len < 1 and bonus_move != 0:
			step_len = 1
		elif step_len > max_step_len:
			step_len = max_step_len
		step_len_tmp = step_len_tmp + acceleration
		if step_len_tmp > step_len:
			step_len_tmp = step_len
		step_len = step_len_tmp
	else:
		step_len = VitesseDeplacementFantome


# ================================================================= Status properties
func is_visible() -> bool:
	return not (in_own_house or in_other_house or in_own_castle or in_other_castle)


## Visible (Let): False puts the character "inside" every building kind (VB).
func set_visible(v: bool) -> void:
	in_own_house = not v
	in_other_house = not v
	in_own_castle = not v
	in_other_castle = not v


func is_attackable() -> bool:
	return hp > 0.0 and not (in_own_house or in_other_house or in_own_castle or in_other_castle or unattackable) and (voile_fin == 0 or VB.sim == null or voile_fin <= VB.sim.duree_partie)


func is_alive() -> bool:
	return hp > 0.0


var alive: bool:
	get:
		return hp > 0.0


var is_summon: bool:
	get:
		return master_id >= 0
	set(v):
		master_id = 0 if v else -1


## Vivant (Let)
func set_vivant(valeur: bool) -> void:
	var S = VB.sim
	if valeur:
		arreter()
		hp = get_max_vie()
		set_attaque(get_max_attaque())
		set_defense(get_max_defense())
		if is_summon:
			if not is_projectile:
				var chef: VendettaCharacter = _perso(master_id)
				if chef != null:
					chef.soldiers_count += 1
		else:
			var f: Fief = _fief(fief_id)
			if f != null:
				f.dead_count -= 1
		if full_restore:
			var sres: Array = VB.race(race_idx).get("start_resources_arr", [])
			for i in range(_n_res()):
				var rv: float = float(sres[i]) if i < sres.size() else 0.0
				if get_ressource(i) < rv:
					set_ressource(i, rv)
			for o in VB.race(race_idx).get("equipment", []):
				if objet_nombre_type(int(o)) == 0:
					objet_ajouter_inventaire(int(o), equip_level > 0)
			energy = get_max_energie()
			magic = get_max_magie()
			morale = get_max_moral()
		elif S != null and S.confrontation:
			energy = get_max_energie()
			magic = get_max_magie()
			morale = get_max_moral()
		else:
			if energy == 0.0:
				energy = get_max_energie()
			if morale == 0.0:
				morale = get_max_moral()
	else:
		deaths += 1
		speech_text = ""
		arreter()
		hp = 0.0
		if S != null:
			S.activer_effet(int(VB.race(race_idx).get("death_effect", -1)), x, y, width, height)
		hp_regen_pool = 0.0
		energy_regen_pool = 0.0
		magic_regen_pool = 0.0
		morale_regen_pool = 0.0
		nourri_fin = 0
		repas_fin = 0
		entrave_fin = 0
		voile_fin = 0
		envol_fin = 0
		stun_ticks = 0.0
		resurrection_timer = 100.0
		effet_temp_effacer_mort()
		attaquer_allies(false)
		if is_summon:
			var chef2: VendettaCharacter = _perso(master_id)
			if chef2 != null:
				if is_projectile:
					chef2.projectiles_in_flight -= 1
				else:
					chef2.soldiers_count -= 1
			var mh: VendettaBuilding = _house(id)
			if mh != null and mh.is_visible():
				if not mh.built:
					mh.demolir(self)
		else:
			var f2: Fief = _fief(fief_id)
			if f2 != null:
				f2.dead_count += 1
		if emperor:
			set_empereur(false)


func is_hostile() -> bool:
	return team_id <= 0


func is_in_combat() -> bool:
	return action >= 300 and action < 400


func is_idle() -> bool:
	return is_inactif()


func get_volant() -> bool:
	return bonus_flying


func effective_flying() -> bool:
	return bonus_flying


## Niveau
func niveau() -> float:
	var n: float = (lvl_hp + lvl_energy + lvl_magic + lvl_morale + lvl_attack + lvl_defense) * 0.1 + 1.0
	for v in lvl_special_skills: n += v * 0.01
	for v in resource_skills: n += v * 0.01
	for v in lvl_service_skills: n += v * 0.01
	for v in lvl_object_skills: n += v * 0.01
	return n


## Defnir_Score_Tresor
func score_tresor() -> int:
	var s: int = 0
	for v in lvl_special_skills: s += v
	for v in resource_skills: s += v
	for v in lvl_service_skills: s += v
	for v in lvl_object_skills: s += v
	return VB.vint(s / 12.0)


## Metier
func metier() -> String:
	var best: String = ""
	var mx: float = 0.0
	for i in range(GameDB.buildings.size()):
		var bd: Dictionary = GameDB.buildings[i]
		if bd.is_empty() or not bool(bd.get("playable", false)):
			continue
		var t: float = 0.0
		if bool(bd.get("is_factory", false)):
			var co: Array = bd.get("crafted_objects", [])
			for o in co:
				var c: int = int(VB.of(int(o), "skill_idx", 0))
				t += _arr_i(lvl_object_skills, c) + progression_comp_objet(c)
			t = t / co.size() if co.size() > 0 else 0.0
			if t <= 0.0: t = 0.0
		elif int(bd.get("service", 0)) > 0:
			var s: int = int(bd.get("service", 0)) - 1
			t = _arr_i(lvl_service_skills, s) + progression_comp_service(s)
			if t <= 0.0: t = 0.0
		elif int(bd.get("crafted_resource", -1)) >= 0:
			var r: int = int(bd.get("crafted_resource", -1))
			t = _arr_i(resource_skills, r) + progression_comp_ressource(r)
			if t <= 0.0: t = 0.0
		if t > mx:
			best = str(bd.get("job_f" if female else "job_m", ""))
			mx = t
	return best


func objet_equipes_2_mains() -> bool:
	return _eq_cat(0) == 1


## Definir_Commentaires (Let)
func set_commentaires(valeur: String) -> void:
	if BullesParole.est_chat(speech_text):
		return   # what the player wrote stays its time
	if (speech_text == "" or valeur == "") and speech_enabled:
		speech_text = valeur
		if valeur != "":
			speech_time = Time.get_ticks_msec() / 1000.0
			speech_timer = 0


func get_bestiaire(i: int) -> int:
	return int(bestiary.get(i, 0))


func set_bestiaire(i: int, v: int) -> void:
	bestiary[i] = v


func get_bestiaire_total() -> int:
	var t: int = 0
	for k in bestiary.keys():
		t += int(bestiary[k])
	return t


# ================================================================= Selection (cursor)
func has_selection() -> bool:
	return selected_gold > 0.0 or selected_obj_idx >= 0 or selected_res_flag


## Definir_ObjetSelectionne (Let False): puts everything back.
func clear_selection() -> void:
	selected_gold = 0.0
	selected_resources.clear()
	selected_res_flag = false
	selected_from_house = false
	if selected_obj_idx >= 0:
		for i in range(inventory.size()):
			if not _inv_actif(i):
				_slot_charger_inv(i, selected_obj_idx)
				break
			elif int(inventory[i]["obj_idx"]) == selected_obj_idx:
				if int(inventory[i]["count"]) < int(VB.of(selected_obj_idx, "stackable", 0)):
					inventory[i]["count"] = int(inventory[i]["count"]) + 1
					break
		selected_obj_idx = -1


func get_sel_res(i: int) -> float:
	return float(selected_resources.get(i, 0.0))


func argent_prendre(quantite: float, maximum: bool = false) -> void:
	quantite = quantite + selected_gold
	if maximum:
		quantite = VB.clng(gold)
	elif gold < quantite:
		quantite = gold
	if quantite >= 1.0:
		selected_gold = quantite


func ressources_prendre(index: int, quantite: float, maximum: bool = false, negatif: bool = false) -> void:
	if negatif:
		if maximum:
			selected_resources.erase(index)
		else:
			var rem: float = get_sel_res(index) - quantite
			if rem < 1.0:
				selected_resources.erase(index)
			else:
				selected_resources[index] = rem
		ressources_verifications()
	else:
		if maximum:
			quantite = resources[index]
		elif resources[index] < quantite:
			quantite = resources[index]
		if quantite >= 1.0:
			selected_resources[index] = get_sel_res(index) + VB.clng(quantite)
			selected_res_flag = true


func ressources_prendre_tout() -> void:
	for i in range(_n_res()):
		ressources_prendre(i, 0.0, true)


func ressources_verifications() -> void:
	if selected_gold > gold:
		selected_gold = gold
	if selected_gold < 1.0:
		selected_gold = 0.0
	selected_res_flag = false
	for i in range(_n_res()):
		var cur_sel: float = get_sel_res(i)
		if cur_sel > get_ressource(i):
			cur_sel = get_ressource(i)
		if cur_sel < 1.0:
			selected_resources.erase(i)
		else:
			selected_resources[i] = cur_sel
			selected_res_flag = true


func ressources_donner(cible: VendettaCharacter) -> void:
	ressources_verifications()
	cible.set_argent(cible.get_argent() + selected_gold)
	set_argent(get_argent() - selected_gold)
	for i in range(_n_res()):
		var qm: float = get_sel_res(i)
		if qm > cible.get_max_ressources(i) - cible.get_ressource(i):
			qm = cible.get_max_ressources(i) - cible.get_ressource(i)
		cible.set_ressource(i, cible.get_ressource(i) + qm)
		set_ressource(i, get_ressource(i) - qm)
	clear_selection()


func ressources_deposer_sol(index_tresor: int = -1) -> void:
	var S = VB.sim
	ressources_verifications()
	if index_tresor == -1:
		index_tresor = S.tresor_creer(int(x), int(y))
	var tr: Treasure = S.treasures[index_tresor]
	if selected_gold > 0.0:
		tr.set_argent(tr.get_argent() + selected_gold)
		set_argent(get_argent() - selected_gold)
	for i in range(_n_res()):
		if get_sel_res(i) > 0.0:
			tr.set_ressource(i, tr.get_ressource(i) + get_sel_res(i))
			set_ressource(i, get_ressource(i) - get_sel_res(i))
	clear_selection()
	S.tresors_verifier(index_tresor)


# ================================================================= Resistances & effects
func get_resistance(i: int) -> float:
	if i >= 0 and i < bonus_resistances.size():
		return bonus_resistances[i]
	return 1.0


func bonus_resistance(i: int) -> bool:
	return bonus_resistances[i] < base_resistances[i]


func _effet_set_duree(i: int, v: int) -> void:
	if v > 1000000:
		v = 1000000
	temp_effects[i]["duration"] = v
	if v > int(temp_effects[i]["max_duration"]):
		temp_effects[i]["max_duration"] = v


## EffetTemp_Ajouter
func effet_temp_ajouter(no: int, duree: int, duree_max: int = -1, proprietaire: int = -1) -> void:
	if proprietaire == -1:
		proprietaire = id
	for i in range(temp_effects.size()):
		if int(temp_effects[i]["obj_idx"]) == no and int(temp_effects[i]["owner_id"]) == proprietaire:
			_effet_set_duree(i, int(temp_effects[i]["duration"]) + duree)
			if duree_max > -1 and int(temp_effects[i]["duration"]) > duree_max:
				_effet_set_duree(i, duree_max)
				temp_effects[i]["max_duration"] = duree_max
			return
	temp_effects.append({"obj_idx": no, "duration": duree, "max_duration": duree, "owner_id": proprietaire})
	actualiser_bonus()


## EffetTemp_Effacer
func effet_temp_effacer(i: int) -> void:
	var oi: int = int(temp_effects[i]["obj_idx"])
	if bool(VB.of(oi, "restore_on_expire", false)):
		objet_ajouter_inventaire_fast(oi)
	temp_effects.remove_at(i)
	actualiser_bonus()


func effet_temp_effacer_tout() -> void:
	while temp_effects.size() > 0:
		effet_temp_effacer(0)


func effet_temp_effacer_mort() -> void:
	if temp_effects.is_empty():
		return
	var j: int = 0
	while true:
		var done: bool = true
		for i in range(j, temp_effects.size()):
			if bool(VB.of(int(temp_effects[i]["obj_idx"]), "remove_on_death", false)):
				effet_temp_effacer(i)
				j = i
				done = false
				break
		if done:
			break


func effet_recharge_ajouter(no: int, duree: int) -> void:
	for c in cooldowns:
		if int(c["obj_idx"]) == no:
			c["remaining"] = int(c["remaining"]) + duree
			return
	cooldowns.append({"obj_idx": no, "remaining": duree})


func effet_recharge_effacer_tout() -> void:
	cooldowns.clear()


## EffetRecharge_Pret
func effet_recharge_pret(indice_objet: int) -> bool:
	var od: Dictionary = VB.obj(indice_objet)
	var dr: int = int(od.get("cooldown", 0))
	if dr > 0:
		for c in cooldowns:
			if int(c["obj_idx"]) == indice_objet:
				var rm: float = float(od.get("multiple_cooldowns", 0.0))
				if rm == 0.0:
					return false
				var lvl: int = get_niveau_comp_objets(int(od.get("skill_idx", 0)))
				if VB.vint(objet_equipe_bonus_sup(lvl, rm) - effet_recharge_temps_restant(indice_objet) / float(dr)) <= 0:
					return false
				return true
	return true


func effet_recharge_temps_restant(indice_objet: int) -> int:
	for c in cooldowns:
		if int(c["obj_idx"]) == indice_objet:
			return int(c["remaining"])
	return 0


# ================================================================= UI-facing API
# These helpers keep the names the HUD/windows/tests use and forward to the
# VB procedures above.

func init_from_race(p_id: int, p_race_idx: int, p_female: bool = false, p_fief_id: int = 0, p_team_id: int = 1) -> void:
	fief_id = p_fief_id
	team_id = p_team_id
	init(p_id)
	changer_race_personnage(clampi(p_race_idx, 0, maxi(0, GameDB.races.size() - 1)))
	female = p_female
	if joueur <= 0 and not bool(VB.race(race_idx).get("random_name", false)):
		name = GameDB.get_race_name(race_idx, female)
	randomize_appearance()
	hp = get_max_vie()
	energy = get_max_energie()
	magic = get_max_magie()
	morale = get_max_moral()
	attack = get_max_attaque()
	defense = get_max_defense()


func give_race_starting_equipment() -> void:
	changer_race_personnage_equipement()


func recalculate_bonuses() -> void:
	actualiser_bonus()


func compute_vitality() -> void:
	calculer_vitalite()


func max_resources(res_idx: int = 0) -> float:
	return get_max_ressources(res_idx)


func get_resource(res_idx: int) -> float:
	return get_ressource(res_idx)


func set_resource(res_idx: int, val: float) -> void:
	set_ressource(res_idx, val)


func add_resource(res_idx: int, delta: float) -> void:
	set_ressource(res_idx, get_ressource(res_idx) + delta)


func total_resources_held() -> float:
	return get_ressources_totales()


func bartered_price(base_price: float) -> float:
	return float(prix_marchandee(base_price))


func can_add_inventory_item(obj_idx: int) -> bool:
	for s in inventory:
		var oi: int = int(s["obj_idx"])
		if oi < 0:
			return true
		if oi == obj_idx and int(s["count"]) < int(VB.of(obj_idx, "stackable", 0)):
			return true
	return false


func add_inventory_item(obj_idx: int, qty: int = 1) -> bool:
	var ok: bool = true
	for _i in range(qty):
		if not can_add_inventory_item(obj_idx):
			ok = false
			break
		objet_ajouter_inventaire(obj_idx)
	return ok


func remove_inventory_slot(slot: int, _qty: int = 1) -> int:
	if not _inv_actif(slot):
		return -1
	var oi: int = int(inventory[slot]["obj_idx"])
	_slot_decharger_inv(slot)
	return oi


func remove_all_of_item(obj_idx: int) -> void:
	objet_supprimer(obj_idx)


func count_item_owned(obj_idx: int) -> int:
	return objet_nombre_type(obj_idx)


func find_inventory_slot(obj_idx: int) -> int:
	for i in range(inventory.size()):
		if int(inventory[i]["obj_idx"]) == obj_idx:
			return i
	return -1


func equip_from_inventory(inv_slot: int, right_hand: bool = false) -> bool:
	if not _inv_actif(inv_slot):
		return false
	var r: bool = objet_equiper(inv_slot, true, right_hand)
	if r and VB.sim != null:
		VB.sim.gestion_utilisation_speciale()
	return r


func unequip_slot(eq_slot: int) -> bool:
	if not _eq_actif(eq_slot) or inventaire_plein():
		return false
	objet_ranger(eq_slot)
	return true


func equip_best_slot_from_inventory_item(obj_idx: int) -> bool:
	var s: int = find_inventory_slot(obj_idx)
	if s < 0:
		return false
	return objet_equiper(s)


func use_object(inv_slot: int) -> bool:
	return equip_from_inventory(inv_slot)


func eat_for_stat(stat_idx: int) -> bool:
	match stat_idx:
		0: recuperer_vie()
		1: recuperer_energie()
		2: recuperer_magie()
		3: recuperer_moral()
	return true


func get_total_level() -> float:
	return niveau()


func get_stat_progress(stat_kind: String) -> float:
	match stat_kind:
		"hp": return progression_vie()
		"energy": return progression_energie()
		"magic": return progression_magie()
		"morale": return progression_moral()
		"attack": return progression_attaque()
		"defense": return progression_defense()
	var n: float = niveau()
	return n - floorf(n)


func deselect_all(_own_house: VendettaBuilding = null) -> void:
	clear_selection()


func pick_up_inventory_item(inv_slot: int) -> int:
	if not _inv_actif(inv_slot):
		return -1
	var prev: int = selected_obj_idx
	var picked: int = int(inventory[inv_slot]["obj_idx"])
	_slot_decharger_inv(inv_slot)
	if prev >= 0:
		objet_ajouter_inventaire_fast(prev)
	selected_obj_idx = picked
	selected_from_house = false
	return picked


func pick_up_equipped_item(eq_slot: int) -> int:
	if not _eq_actif(eq_slot):
		return -1
	var prev: int = selected_obj_idx
	var picked: int = equipped[eq_slot]
	objet_equipes_detruire(eq_slot)
	if prev >= 0:
		objet_ajouter_inventaire_fast(prev)
	selected_obj_idx = picked
	selected_from_house = false
	return picked


func pick_up_house_item(h: VendettaBuilding, h_slot: int) -> int:
	if h == null or h_slot < 0 or h_slot >= h.house_inventory.size() or h.house_inventory[h_slot] < 0:
		return -1
	var prev: int = selected_obj_idx
	var picked: int = h.house_inventory[h_slot]
	h.house_inventory[h_slot] = prev
	selected_obj_idx = picked
	selected_from_house = true
	return picked


func place_selected_into_inventory_or_swap(inv_slot: int) -> bool:
	if selected_obj_idx < 0 or inv_slot < 0 or inv_slot >= inventory.size():
		return false
	var oi: int = selected_obj_idx
	var cur: int = int(inventory[inv_slot]["obj_idx"])
	if cur < 0:
		_slot_charger_inv(inv_slot, oi)
		selected_obj_idx = -1
	elif cur == oi and int(inventory[inv_slot]["count"]) < int(VB.of(oi, "stackable", 0)):
		inventory[inv_slot]["count"] = int(inventory[inv_slot]["count"]) + 1
		selected_obj_idx = -1
	else:
		selected_obj_idx = cur
		_slot_decharger_inv(inv_slot)
		if _inv_actif(inv_slot):
			objet_ajouter_inventaire_fast(oi)
		else:
			_slot_charger_inv(inv_slot, oi)
	selected_from_house = false
	return true


func equip_selected_object(target_slot: int = -1) -> bool:
	if selected_obj_idx < 0:
		return false
	var right: bool = target_slot == 1 or target_slot == 7
	var r: bool = objet_equiper(selected_obj_idx, false, right)
	if r and VB.sim != null:
		VB.sim.gestion_utilisation_speciale()
	return r


func is_valid_slot_for_object(obj_idx: int, slot: int) -> bool:
	var od: Dictionary = VB.obj(obj_idx)
	if od.is_empty() or slot < 0 or slot >= equipped.size() or bool(od.get("usable", false)):
		return false
	var cat: int = int(od.get("category", 0))
	match cat:
		0, 1: return slot == 0 or slot == 1
		6, 7: return slot == 6 or slot == 7
	if bool(od.get("mount", false)) and not bool(VB.race(race_idx).get("use_mount", false)):
		return false
	return slot == cat


func set_obj_hotkey(obj_idx: int, slot_1_to_27: int) -> void:
	if obj_idx < 0:
		return
	if slot_1_to_27 <= 0:
		obj_hotkeys.erase(obj_idx)
	else:
		obj_hotkeys[obj_idx] = slot_1_to_27


func save_loadout_to_hotkey(slot_1_to_27: int) -> void:
	for oi in equipped:
		if oi >= 0:
			set_obj_hotkey(oi, slot_1_to_27)


func clear_all_hotkeys() -> void:
	obj_hotkeys.clear()


## ClsIntTouches object hotkeys: equips/uses every carried object bound to the key.
func trigger_obj_hotkey(slot_1_to_27: int, _sim = null) -> bool:
	var acted: bool = false
	var hand: bool = false
	var ring: bool = false
	var types: Array[int] = []
	for i in range(inventory.size()):
		var oi: int = int(inventory[i]["obj_idx"])
		if oi >= 0 and int(obj_hotkeys.get(oi, 0)) == slot_1_to_27 and not types.has(oi):
			types.append(oi)
	for oi in types:
		var slot: int = find_inventory_slot(oi)
		if slot < 0:
			continue
		var cat: int = int(VB.of(oi, "category", 0))
		var right: bool = false
		if cat == 0:
			right = hand
			hand = true
		elif cat == 6:
			right = ring
			ring = true
		if equip_from_inventory(slot, right):
			acted = true
	return acted


func add_temp_effect(obj_idx: int, duration_ticks: int, owner_id: int = -1) -> void:
	effet_temp_ajouter(obj_idx, duration_ticks, -1, owner_id)


func add_cooldown(obj_idx: int, ticks: int) -> void:
	effet_recharge_ajouter(obj_idx, ticks)


func is_cooldown_ready(obj_idx: int) -> bool:
	return effet_recharge_pret(obj_idx)


func cooldown_remaining(obj_idx: int) -> int:
	return effet_recharge_temps_restant(obj_idx)


func stop_action() -> void:
	arreter()


func go_to(px: float, py: float) -> void:
	aller_a(VB.clng(px), VB.clng(py))


func go_enter_castle(castle: VendettaBuilding, _sell_mode: bool = false) -> void:
	if castle == null:
		return
	if castle.id == fief_id:
		rentrer_chateau(castle)
	else:
		aller_chateau(castle, castle.id)


func go_attack_char(other_id: int, _keep_turret: bool = false) -> void:
	attaquer_perso(other_id)


func go_attack_house(house_id: int, _keep_turret: bool = false) -> void:
	attaquer_maison(house_id)


func go_attack_castle(castle_fief_id: int, _keep_turret: bool = false) -> void:
	attaquer_chateau(castle_fief_id)


func go_give_to_char(other_id: int) -> void:
	aller_donner(other_id)


## ClsInterface.Afficher_Action
func get_action_status_text(sim) -> String:
	var msgs: Array = GameDB.action_messages
	var m: Callable = func(i: int) -> String:
		return str(msgs[i]) if i >= 0 and i < msgs.size() else ""
	var msg: String
	match action:
		0: msg = m.call(0)
		1: msg = m.call(1)
		2: msg = m.call(2)
		3: msg = m.call(3)
		6: msg = m.call(4)
		7: msg = m.call(5)
		100: msg = m.call(6)
		101: msg = m.call(7)
		102: msg = m.call(8)
		201: msg = m.call(9)
		202: msg = m.call(10)
		203: msg = m.call(11)
		204: msg = m.call(12)
		205: msg = m.call(13)
		206, 207: msg = m.call(14)
		300: msg = m.call(15)
		301: msg = m.call(16)
		302: msg = m.call(17)
		400: msg = m.call(18)
		500: msg = m.call(19)
		600: msg = m.call(20)
		_: msg = m.call(21)
	var maison: VendettaBuilding = _house(target_house_id) if action == 6 or action == 201 else _house(id)
	if action == 6 and maison != null and maison.get_vie() < maison.max_hp:
		return "%s : %d%%" % [msg, VB.vint(maison.get_vie() / maison.max_hp * 100.0)]
	if (action == 2 or action == 102) and current_resource >= 0:
		if action == 102 and in_own_house and maison != null and maison.max_stock > 0.0 and get_ressource(current_resource) >= get_max_ressources(current_resource):
			return "%s (%s) : %d / %d" % [str(VB.res(current_resource).get("skill_name", "")), GameDB.tr_ui("EtiquetteStock", "Stock"), VB.vint(maison.get_stock()), VB.vint(maison.max_stock)]
		return "%s : %d / %d" % [str(VB.res(current_resource).get("skill_name", "")), VB.vint(get_ressource(current_resource)), int(get_max_ressources(current_resource))]
	match action:
		3:
			if sim != null and target_resource_id >= 0 and target_resource_id < sim.resources.size():
				return "%s : %s" % [msg, sim.resources[target_resource_id].name]
		201:
			if maison != null:
				return "%s : %s" % [msg, str(VB.bat(maison.building_type).get("name", ""))]
		300:
			var c: VendettaCharacter = _perso(target_char_id)
			if c != null:
				var nm: String = c.name if c.name != "" else GameDB.get_race_name(c.race_idx, c.female)
				return "%s : %s (%s:%d%%)" % [msg, nm, GameDB.tr_ui("EtiquetteVie", "Vie"), VB.vint(c.get_vie() / c.get_max_vie() * 100.0)]
		400:
			return "%s : %d%%" % [msg, VB.vint(100.0 - resurrection_timer)]
		500:
			if maison != null:
				var co: Array = VB.bat(maison.building_type).get("crafted_objects", [])
				if craft_idx >= 0 and craft_idx < co.size():
					var oi: int = int(co[craft_idx])
					return "%s %s : %d%%" % [msg, str(VB.of(oi, "name", "")).to_lower(), VB.vint(craft_progress / maxf(1.0, float(VB.of(oi, "craft_duration", 1))) * 100.0)]
		600:
			if maison != null:
				return "%s : %d / %d" % [str(VB.srv(maison.service_type).get("skill_name", "")), VB.vint(maison.get_stock()), VB.vint(maison.max_stock)]
	return msg


# ================================================================= Persistence
func _eq_list() -> Array:
	var a: Array = []
	for i in range(equipped.size()):
		a.append({"obj_idx": equipped[i], "count": equipped_count[i]})
	return a


func _etat_dict() -> Dictionary:
	return {
		"name": name,
		"race_idx": race_idx,
		"female": female,
		"appearance_files": appearance_files.duplicate(),
		"race_sprite_file": race_sprite_file,
		# Enregistrer_Sauvegarde_Monde: Apparence, ChoisirApparence, ApparenceChoisie
		"appearance_idx": appearance_idx,
		"choose_appearance": choose_appearance,
		"appearance_chosen": appearance_chosen,
		"max_hp": max_hp, "max_energy": max_energy, "max_magic": max_magic, "max_morale": max_morale,
		"max_attack": max_attack, "max_defense": max_defense,
		"xp_hp": xp_hp, "lvl_hp": lvl_hp, "xp_lvl_hp": xp_lvl_hp, "xp_next_hp": xp_next_hp,
		"xp_energy": xp_energy, "lvl_energy": lvl_energy, "xp_lvl_energy": xp_lvl_energy, "xp_next_energy": xp_next_energy,
		"xp_magic": xp_magic, "lvl_magic": lvl_magic, "xp_lvl_magic": xp_lvl_magic, "xp_next_magic": xp_next_magic,
		"xp_morale": xp_morale, "lvl_morale": lvl_morale, "xp_lvl_morale": xp_lvl_morale, "xp_next_morale": xp_next_morale,
		"xp_attack": xp_attack, "lvl_attack": lvl_attack, "xp_lvl_attack": xp_lvl_attack, "xp_next_attack": xp_next_attack,
		"xp_defense": xp_defense, "lvl_defense": lvl_defense, "xp_lvl_defense": xp_lvl_defense, "xp_next_defense": xp_next_defense,
		"special_skills": Array(special_skills), "lvl_special_skills": Array(lvl_special_skills),
		"xp_special_skills": Array(xp_special_skills), "xp_lvl_special_skills": Array(xp_lvl_special_skills),
		"xp_next_special_skills": Array(xp_next_special_skills),
		"max_resources_arr": Array(max_resources_arr), "resource_skills": Array(resource_skills),
		"xp_resource_skills": Array(xp_resource_skills), "xp_lvl_resource_skills": Array(xp_lvl_resource_skills),
		"xp_next_resource_skills": Array(xp_next_resource_skills),
		"service_skills": Array(service_skills), "lvl_service_skills": Array(lvl_service_skills),
		"xp_service_skills": Array(xp_service_skills), "xp_lvl_service_skills": Array(xp_lvl_service_skills),
		"xp_next_service_skills": Array(xp_next_service_skills),
		"object_skills": Array(object_skills), "lvl_object_skills": Array(lvl_object_skills),
		"xp_object_skills": Array(xp_object_skills), "xp_lvl_object_skills": Array(xp_lvl_object_skills),
		"xp_next_object_skills": Array(xp_next_object_skills),
		"equipped": _eq_list(),
		"inventory": inventory.duplicate(true),
		"obj_hotkeys": obj_hotkeys.duplicate(),
		"gold": gold,
		"resources": Array(resources),
		"bestiary": bestiary.duplicate(),
		"kills_chars": kills_chars,
		"kills_buildings": kills_buildings,
		"kills_castles": kills_castles,
		"deaths": deaths,
		"auto_restore": auto_restore.duplicate(),
		"auto_restore_thresholds": auto_restore_thresholds.duplicate(),
	}


static func _cp_i(src: Array, dst: PackedInt32Array) -> void:
	for i in range(mini(dst.size(), src.size())):
		dst[i] = int(src[i])


static func _cp_f(src: Array, dst: PackedFloat64Array) -> void:
	for i in range(mini(dst.size(), src.size())):
		dst[i] = float(src[i])


func _appliquer_etat_dict(d: Dictionary) -> void:
	name = str(d.get("name", name))
	female = bool(d.get("female", female))
	var af: Array = d.get("appearance_files", [])
	if not af.is_empty():
		appearance_files.clear()
		for item in af:
			appearance_files.append(Coiffures.moderne(str(item)))
	race_sprite_file = str(d.get("race_sprite_file", race_sprite_file))
	appearance_idx = int(d.get("appearance_idx", appearance_idx))
	choose_appearance = bool(d.get("choose_appearance", choose_appearance))
	appearance_chosen = int(d.get("appearance_chosen", appearance_chosen))
	max_hp = int(d.get("max_hp", max_hp)); max_energy = int(d.get("max_energy", max_energy))
	max_magic = int(d.get("max_magic", max_magic)); max_morale = int(d.get("max_morale", max_morale))
	max_attack = int(d.get("max_attack", max_attack)); max_defense = int(d.get("max_defense", max_defense))
	xp_hp = float(d.get("xp_hp", 0.0)); lvl_hp = int(d.get("lvl_hp", 0)); xp_lvl_hp = float(d.get("xp_lvl_hp", 0.0)); xp_next_hp = float(d.get("xp_next_hp", CoefExpVie))
	xp_energy = float(d.get("xp_energy", 0.0)); lvl_energy = int(d.get("lvl_energy", 0)); xp_lvl_energy = float(d.get("xp_lvl_energy", 0.0)); xp_next_energy = float(d.get("xp_next_energy", CoefExpEnergie))
	xp_magic = float(d.get("xp_magic", 0.0)); lvl_magic = int(d.get("lvl_magic", 0)); xp_lvl_magic = float(d.get("xp_lvl_magic", 0.0)); xp_next_magic = float(d.get("xp_next_magic", CoefExpMagie))
	xp_morale = float(d.get("xp_morale", 0.0)); lvl_morale = int(d.get("lvl_morale", 0)); xp_lvl_morale = float(d.get("xp_lvl_morale", 0.0)); xp_next_morale = float(d.get("xp_next_morale", CoefExpMoral))
	xp_attack = float(d.get("xp_attack", 0.0)); lvl_attack = int(d.get("lvl_attack", 0)); xp_lvl_attack = float(d.get("xp_lvl_attack", 0.0)); xp_next_attack = float(d.get("xp_next_attack", CoefExpAttaque))
	xp_defense = float(d.get("xp_defense", 0.0)); lvl_defense = int(d.get("lvl_defense", 0)); xp_lvl_defense = float(d.get("xp_lvl_defense", 0.0)); xp_next_defense = float(d.get("xp_next_defense", CoefExpDefense))
	_cp_i(d.get("special_skills", []), special_skills); _cp_i(d.get("lvl_special_skills", []), lvl_special_skills)
	_cp_f(d.get("xp_special_skills", []), xp_special_skills); _cp_f(d.get("xp_lvl_special_skills", []), xp_lvl_special_skills)
	_cp_f(d.get("xp_next_special_skills", []), xp_next_special_skills)
	_cp_i(d.get("max_resources_arr", []), max_resources_arr); _cp_i(d.get("resource_skills", []), resource_skills)
	_cp_f(d.get("xp_resource_skills", []), xp_resource_skills); _cp_f(d.get("xp_lvl_resource_skills", []), xp_lvl_resource_skills)
	_cp_f(d.get("xp_next_resource_skills", []), xp_next_resource_skills)
	_cp_i(d.get("service_skills", []), service_skills); _cp_i(d.get("lvl_service_skills", []), lvl_service_skills)
	_cp_f(d.get("xp_service_skills", []), xp_service_skills); _cp_f(d.get("xp_lvl_service_skills", []), xp_lvl_service_skills)
	_cp_f(d.get("xp_next_service_skills", []), xp_next_service_skills)
	_cp_i(d.get("object_skills", []), object_skills); _cp_i(d.get("lvl_object_skills", []), lvl_object_skills)
	_cp_f(d.get("xp_object_skills", []), xp_object_skills); _cp_f(d.get("xp_lvl_object_skills", []), xp_lvl_object_skills)
	_cp_f(d.get("xp_next_object_skills", []), xp_next_object_skills)
	var eq: Array = d.get("equipped", [])
	for i in range(mini(equipped.size(), eq.size())):
		if eq[i] is Dictionary:
			equipped[i] = int(eq[i].get("obj_idx", -1))
			equipped_count[i] = int(eq[i].get("count", 1 if equipped[i] >= 0 else 0))
		else:
			equipped[i] = int(eq[i])
			equipped_count[i] = 1 if equipped[i] >= 0 else 0
	var inv: Array = d.get("inventory", [])
	for i in range(mini(inventory.size(), inv.size())):
		if inv[i] is Dictionary:
			inventory[i] = {"obj_idx": int(inv[i].get("obj_idx", -1)), "count": int(inv[i].get("count", 0))}
	gold = float(d.get("gold", gold))
	_cp_f(d.get("resources", []), resources)
	bestiary.clear()
	var bd: Dictionary = d.get("bestiary", {})
	for k in bd.keys():
		bestiary[int(k)] = int(bd[k])
	kills_chars = int(d.get("kills_chars", 0))
	kills_buildings = int(d.get("kills_buildings", 0))
	kills_castles = int(d.get("kills_castles", 0))
	deaths = int(d.get("deaths", 0))
	var ar: Array = d.get("auto_restore", [])
	for i in range(mini(4, ar.size())):
		auto_restore[i] = bool(ar[i])
	var art: Array = d.get("auto_restore_thresholds", [])
	for i in range(mini(4, art.size())):
		auto_restore_thresholds[i] = clampf(float(art[i]), 0.0, 1.0)
	obj_hotkeys.clear()
	var ohk: Dictionary = d.get("obj_hotkeys", {})
	for k in ohk.keys():
		obj_hotkeys[int(k)] = int(ohk[k])
	actualiser_bonus()
	hp = get_max_vie()
	energy = get_max_energie()
	magic = get_max_magie()
	morale = get_max_moral()
	attack = get_max_attaque()
	defense = get_max_defense()


const _SAVE_FIELDS: Array[String] = [
	"id", "spawn_gen", "fief_id", "team_id", "joueur", "is_player", "control_player", "is_ai", "choose_ai", "ai_file",
	"master_id", "incommandable", "master_offset_x", "master_offset_y", "emperor", "soldiers_count",
	"x", "y", "dir_x", "dir_y", "facing", "moving", "walk_step", "step_len_tmp",
	"in_own_house", "in_other_house", "in_own_castle", "in_other_castle",
	"action", "target_house_id", "target_castle_id", "target_char_id", "target_resource_id",
	"target_treasure_id", "current_resource", "current_service", "craft_idx", "craft_progress",
	"hp", "energy", "magic", "morale", "attack", "defense",
	"hp_regen_pool", "energy_regen_pool", "magic_regen_pool", "morale_regen_pool", "nourri_fin", "repas_fin", "compagnon",
	"force_sort", "entrave_fin", "voile_fin", "envol_debut", "envol_fin",
	"attitude", "formation", "resurrection_lives", "resurrection_speed", "resurrection_timer",
	"stun_ticks", "attack_cooldown", "is_projectile", "projectile_target_type",
	"target_ground_x", "target_ground_y", "projectiles_in_flight", "kamikaze", "trample",
	"unattackable", "auto_service", "equip_level", "berserk", "ai_pacific", "ai_reckless",
	"ai_protector", "ai_egoist", "ai_eat", "speech_enabled", "gain_experience", "base_step",
]


func to_dict() -> Dictionary:
	var d: Dictionary = _etat_dict()
	for k in _SAVE_FIELDS:
		d[k] = get(k)
	d["temp_effects"] = temp_effects.duplicate(true)
	d["cooldowns"] = cooldowns.duplicate(true)
	return d


func from_dict(d: Dictionary) -> void:
	fief_id = int(d.get("fief_id", 0))
	team_id = int(d.get("team_id", 1))
	init(int(d.get("id", 0)))
	changer_race_personnage(int(d.get("race_idx", 0)), true)
	_appliquer_etat_dict(d)
	for k in _SAVE_FIELDS:
		if d.has(k):
			var cur = get(k)
			if cur is int:
				set(k, int(d[k]))
			elif cur is float:
				set(k, float(d[k]))
			elif cur is bool:
				set(k, bool(d[k]))
			else:
				set(k, d[k])
	temp_effects.clear()
	for te in d.get("temp_effects", []):
		if te is Dictionary:
			temp_effects.append(te.duplicate())
	cooldowns.clear()
	for cd in d.get("cooldowns", []):
		if cd is Dictionary:
			cooldowns.append(cd.duplicate())
	var keep_hp: float = hp
	actualiser_bonus()
	hp = keep_hp


# ================================================================= network
# What the host sends of a character is its to_dict, but building the 180 keys of
# everybody each tick only to find what moved is slow: the same fields are read
# here as plain arrays, compared in one go with those of the previous tick, and
# only what differs is written out. _test_reseau checks that no key is missing.
const _CLES_VIVES: Array[String] = [
	"x", "y", "dir_x", "dir_y", "facing", "moving", "walk_step", "step_len_tmp", "action", "hp", "energy", "magic",
	"morale", "attack", "defense", "hp_regen_pool", "energy_regen_pool", "magic_regen_pool", "morale_regen_pool",
	"attack_cooldown", "stun_ticks", "craft_progress", "gold", "target_house_id", "target_char_id",
	"target_resource_id", "target_treasure_id", "target_castle_id", "in_own_house", "in_other_house", "in_own_castle",
	"in_other_castle", "current_resource", "current_service", "resurrection_timer", "xp_hp", "xp_lvl_hp", "xp_next_hp",
	"xp_energy", "xp_lvl_energy", "xp_next_energy", "xp_magic", "xp_lvl_magic", "xp_next_magic", "xp_morale",
	"xp_lvl_morale", "xp_next_morale", "xp_attack", "xp_lvl_attack", "xp_next_attack", "xp_defense", "xp_lvl_defense",
	"xp_next_defense",
]


func _valeurs_vives() -> Array:
	return [
		x, y, dir_x, dir_y, facing, moving, walk_step, step_len_tmp, action, hp, energy, magic, morale, attack, defense,
		hp_regen_pool, energy_regen_pool, magic_regen_pool, morale_regen_pool, attack_cooldown, stun_ticks, craft_progress,
		gold, target_house_id, target_char_id, target_resource_id, target_treasure_id, target_castle_id, in_own_house,
		in_other_house, in_own_castle, in_other_castle, current_resource, current_service, resurrection_timer, xp_hp,
		xp_lvl_hp, xp_next_hp, xp_energy, xp_lvl_energy, xp_next_energy, xp_magic, xp_lvl_magic, xp_next_magic, xp_morale,
		xp_lvl_morale, xp_next_morale, xp_attack, xp_lvl_attack, xp_next_attack, xp_defense, xp_lvl_defense,
		xp_next_defense,
	]


const _CLES_STABLES: Array[String] = [
	"id", "spawn_gen", "fief_id", "team_id", "joueur", "is_player", "control_player", "is_ai", "choose_ai", "ai_file",
	"master_id", "incommandable", "master_offset_x", "master_offset_y", "emperor", "soldiers_count", "craft_idx",
	"nourri_fin", "repas_fin", "compagnon", "force_sort", "entrave_fin", "voile_fin", "envol_debut", "envol_fin", "attitude",
	"formation", "resurrection_lives", "resurrection_speed", "is_projectile", "projectile_target_type",
	"target_ground_x", "target_ground_y", "projectiles_in_flight", "kamikaze", "trample", "unattackable",
	"auto_service", "equip_level", "berserk", "ai_pacific", "ai_reckless", "ai_protector", "ai_egoist", "ai_eat",
	"speech_enabled", "gain_experience", "base_step", "name", "race_idx", "female", "race_sprite_file",
	"appearance_idx", "choose_appearance", "appearance_chosen", "max_hp", "max_energy", "max_magic", "max_morale",
	"max_attack", "max_defense", "lvl_hp", "lvl_energy", "lvl_magic", "lvl_morale", "lvl_attack", "lvl_defense",
	"kills_chars", "kills_buildings", "kills_castles", "deaths",
]


func _valeurs_stables() -> Array:
	return [
		id, spawn_gen, fief_id, team_id, joueur, is_player, control_player, is_ai, choose_ai, ai_file, master_id,
		incommandable, master_offset_x, master_offset_y, emperor, soldiers_count, craft_idx, nourri_fin, repas_fin,
		compagnon, force_sort, entrave_fin, voile_fin, envol_debut, envol_fin, attitude, formation, resurrection_lives,
		resurrection_speed, is_projectile, projectile_target_type, target_ground_x, target_ground_y, projectiles_in_flight,
		kamikaze, trample, unattackable, auto_service, equip_level, berserk, ai_pacific, ai_reckless, ai_protector,
		ai_egoist, ai_eat, speech_enabled, gain_experience, base_step, name, race_idx, female, race_sprite_file,
		appearance_idx, choose_appearance, appearance_chosen, max_hp, max_energy, max_magic, max_morale, max_attack,
		max_defense, lvl_hp, lvl_energy, lvl_magic, lvl_morale, lvl_attack, lvl_defense, kills_chars, kills_buildings,
		kills_castles, deaths,
	]


# held by reference: the copy to compare with is made when one changes
const _CLES_LISTES: Array[String] = [
	"special_skills", "lvl_special_skills", "xp_special_skills", "xp_lvl_special_skills", "xp_next_special_skills",
	"max_resources_arr", "resource_skills", "xp_resource_skills", "xp_lvl_resource_skills", "xp_next_resource_skills",
	"service_skills", "lvl_service_skills", "xp_service_skills", "xp_lvl_service_skills", "xp_next_service_skills",
	"object_skills", "lvl_object_skills", "xp_object_skills", "xp_lvl_object_skills", "xp_next_object_skills",
	"resources", "appearance_files", "inventory", "obj_hotkeys", "bestiary", "auto_restore", "auto_restore_thresholds",
	"temp_effects", "cooldowns", "equipped", "equipped_count",
]


func _valeurs_listes() -> Array:
	return [
		special_skills, lvl_special_skills, xp_special_skills, xp_lvl_special_skills, xp_next_special_skills,
		max_resources_arr, resource_skills, xp_resource_skills, xp_lvl_resource_skills, xp_next_resource_skills,
		service_skills, lvl_service_skills, xp_service_skills, xp_lvl_service_skills, xp_next_service_skills, object_skills,
		lvl_object_skills, xp_object_skills, xp_lvl_object_skills, xp_next_object_skills, resources, appearance_files,
		inventory, obj_hotkeys, bestiary, auto_restore, auto_restore_thresholds, temp_effects, cooldowns, equipped,
		equipped_count,
	]


# seen by the players, but not part of a save: what the cursor holds, the words said
const _CLES_RESEAU: Array[String] = [
	"selected_gold", "selected_obj_idx", "selected_res_flag", "speech_text", "selected_resources", "step_len",
]


func _valeurs_reseau() -> Array:
	return [
		selected_gold, selected_obj_idx, selected_res_flag, speech_text, selected_resources, step_len,
	]


## What a new `etat` holds, for `changements`
func etat_reseau() -> Array:
	return [_valeurs_vives(), _valeurs_stables(), _valeurs_listes().duplicate(true), _valeurs_reseau().duplicate(true)]


func vu_reseau() -> Dictionary:
	var d: Dictionary = {}
	var v: Array = _valeurs_reseau()
	for i in range(v.size()):
		d[_CLES_RESEAU[i]] = v[i].duplicate() if v[i] is Dictionary else v[i]
	return d


## The keys of to_dict (and of _CLES_RESEAU) that changed since `etat`, which is brought up to date
func changements(etat: Array) -> Dictionary:
	var ch: Dictionary = {}
	var v: Array = _valeurs_vives()
	if v != etat[0]:
		_differences(etat[0], v, _CLES_VIVES, ch)
		etat[0] = v
	v = _valeurs_stables()
	if v != etat[1]:
		_differences(etat[1], v, _CLES_STABLES, ch)
		etat[1] = v
	v = _valeurs_reseau()
	if v != etat[3]:
		v = v.duplicate(true)
		_differences(etat[3], v, _CLES_RESEAU, ch)
		etat[3] = v
	v = _valeurs_listes()
	if v != etat[2]:
		var avant: Array = etat[2]
		for i in range(v.size()):
			if v[i] != avant[i]:
				var cle: String = _CLES_LISTES[i]
				if typeof(v[i]) >= TYPE_PACKED_BYTE_ARRAY:
					avant[i] = v[i].duplicate()
					ch[cle] = Array(v[i])
				else:
					avant[i] = v[i].duplicate(true)
					if cle.begins_with("equipped"):
						ch["equipped"] = _eq_list()
					else:
						ch[cle] = v[i].duplicate(true)
	return ch


static func _differences(avant: Array, apres: Array, cles: Array[String], ch: Dictionary) -> void:
	for i in range(apres.size()):
		if apres[i] != avant[i]:
			ch[cles[i]] = apres[i]


## Client: these can be written as they are, nothing else follows from them.
## The others (race, equipment, skills, effects...) go through from_dict
const _CLES_SIMPLES: Dictionary = {
	"x": true, "y": true, "dir_x": true, "dir_y": true, "facing": true, "moving": true, "walk_step": true,
	"step_len_tmp": true, "action": true, "hp": true, "energy": true, "magic": true, "morale": true, "attack": true,
	"defense": true, "hp_regen_pool": true, "energy_regen_pool": true, "magic_regen_pool": true,
	"morale_regen_pool": true, "attack_cooldown": true, "stun_ticks": true, "craft_progress": true, "gold": true,
	"target_house_id": true, "target_char_id": true, "target_resource_id": true, "target_treasure_id": true,
	"target_castle_id": true, "in_own_house": true, "in_other_house": true, "in_own_castle": true,
	"in_other_castle": true, "current_resource": true, "current_service": true, "resurrection_timer": true,
	"xp_hp": true, "xp_lvl_hp": true, "xp_next_hp": true, "xp_energy": true, "xp_lvl_energy": true,
	"xp_next_energy": true, "xp_magic": true, "xp_lvl_magic": true, "xp_next_magic": true, "xp_morale": true,
	"xp_lvl_morale": true, "xp_next_morale": true, "xp_attack": true, "xp_lvl_attack": true, "xp_next_attack": true,
	"xp_defense": true, "xp_lvl_defense": true, "xp_next_defense": true, "compagnon": true, "nourri_fin": true,
	"repas_fin": true, "projectiles_in_flight": true, "auto_service": true, "attitude": true, "formation": true,
	"force_sort": true, "entrave_fin": true, "voile_fin": true, "soldiers_count": true, "kills_chars": true, "kills_buildings": true,
	"kills_castles": true, "deaths": true, "is_player": true, "control_player": true, "target_ground_x": true,
	"target_ground_y": true,
	"selected_gold": true, "selected_obj_idx": true, "selected_res_flag": true, "speech_text": true,
	"selected_resources": true, "step_len": true, "resources": true, "inventory": true,
	"xp_special_skills": true, "xp_resource_skills": true, "xp_service_skills": true, "xp_object_skills": true,
}


## Client: writes `ch`, the keys the host sent, into this replica; `d`: all its keys, `ch` included
func appliquer_changements(ch: Dictionary, d: Dictionary) -> void:
	if _CLES_SIMPLES.has_all(ch.keys()):
		for k: String in ch:
			match k:
				"speech_text", "selected_resources": pass
				"resources": _cp_f(ch[k], resources)
				"xp_special_skills": _cp_f(ch[k], xp_special_skills)
				"xp_resource_skills": _cp_f(ch[k], xp_resource_skills)
				"xp_service_skills": _cp_f(ch[k], xp_service_skills)
				"xp_object_skills": _cp_f(ch[k], xp_object_skills)
				"inventory":
					var inv: Array = ch[k]
					for i in range(mini(inventory.size(), inv.size())):
						inventory[i] = (inv[i] as Dictionary).duplicate()
				_: set(k, ch[k])
	else:
		var parole: String = speech_text
		var quand: float = speech_time
		from_dict(d)
		actualiser_bonus()
		speech_text = parole
		speech_time = quand
		selected_gold = float(d.get("selected_gold", 0.0))
		selected_obj_idx = int(d.get("selected_obj_idx", -1))
		selected_res_flag = bool(d.get("selected_res_flag", false))
		step_len = int(d.get("step_len", 0))
		ch = ch.merged({"selected_resources": d.get("selected_resources", {})})
	if ch.has("selected_resources"):
		selected_resources = (ch["selected_resources"] as Dictionary).duplicate()
	if ch.has("speech_text"):
		speech_text = str(ch["speech_text"])
		speech_time = Time.get_ticks_msec() / 1000.0
	calculer_vitalite()


# ================================================================= ModSavPerso (hero files)
## Enregistrer_Sauvegarde_Perso: the keys of the [Perso] section. SaveManager
## merges them into the hero file, so "equipe", "tresors" and "interface"
## written elsewhere are kept, as the VB INI key writes do. No gold, no
## inventory and no current stats are saved: only experience.
const CLE_CRC: String = "XPBestiaire"   # ModSavPerso.CleCRC


## ModSavPerso.PersoToCRC + CRC16. Val() of the French runtime keeps the
## integer part of a Double, and Val(Boolean) is 0.
func perso_crc() -> int:
	var hx := func(v: float) -> String: return "%X" % int(v)
	var t: String = name + "0" + "0"
	for v in [xp_hp, xp_energy, xp_magic, xp_morale, xp_attack, xp_defense]:
		t += hx.call(v)
	for a in [xp_special_skills, xp_resource_skills, xp_service_skills, xp_object_skills]:
		for v in a:
			if float(v) >= 1.0:
				t += hx.call(float(v))
	var cles: Array = bestiary.keys()
	cles.sort()
	for k in cles:
		if int(bestiary[k]) >= 1:
			t += hx.call(float(bestiary[k]))
	var somme: int = 0
	for i in range(t.length()):
		var c: int = t.unicode_at(i)
		somme += c if c < 256 else 63
	var crc: int = -(somme % 65536)        # (Not (S Mod &H10000)) + 1
	if crc == 0:
		return 0
	var h: String = "%08X" % (crc & 0xFFFFFFFF)
	var v: int = (h.substr(6, 2) + h.substr(4, 2)).hex_to_int()   # Right$(h, 2) & Mid$(h, 5, 2)
	return v - 65536 if v >= 0x8000 else v                            # CLng("&h" & 4 digits)


## Enregistrer_Sauvegarde_Perso: the CRC is written for a new or still protected hero
func to_persistent_dict(nouveau_perso: bool = false) -> Dictionary:
	var best: Dictionary = {}
	for k in bestiary.keys():
		best[str(k)] = int(bestiary[k])
	var d: Dictionary = _persistent_dict(best)
	if nouveau_perso or protege:
		d[CLE_CRC] = str(perso_crc())
	return d


func _persistent_dict(best: Dictionary) -> Dictionary:
	return {
		"name": name,
		"female": female,
		"race_idx": race_idx,
		"choose_appearance": choose_appearance,
		"race_sprite_file": race_sprite_file,
		"appearance_files": appearance_files.duplicate(),
		"choose_ai": choose_ai,
		"ai_file": ai_file,
		"choose_ai_script": choose_ai_script,
		"ai_script_file": ai_script_file,
		"attitude": attitude,
		"formation": formation,
		"xp_hp": xp_hp,
		"xp_energy": xp_energy,
		"xp_magic": xp_magic,
		"xp_morale": xp_morale,
		"xp_attack": xp_attack,
		"xp_defense": xp_defense,
		"xp_special_skills": Array(xp_special_skills),
		"xp_resource_skills": Array(xp_resource_skills),
		"xp_service_skills": Array(xp_service_skills),
		"xp_object_skills": Array(xp_object_skills),
		"bestiary": best,
	}


## Enregistrer_Sauvegarde_Interface (auto recovery, auto service). Not in VB: the
## object hotkeys stay out of the hero's file, or they came back in every new
## game; a saved world keeps its own (to_dict).
func to_interface_dict() -> Dictionary:
	return {"interface": {
		"auto_restore": auto_restore.duplicate(),
		"auto_restore_thresholds": auto_restore_thresholds.duplicate(),
		"auto_service": auto_service,
	}}


## Charger_Sauvegarde_Perso: the current stat ratios survive the reload.
func charger_sauvegarde(d: Dictionary) -> void:
	var paires: Array = [[hp, get_max_vie()], [energy, get_max_energie()], [magic, get_max_magie()],
		[morale, get_max_moral()], [attack, get_max_attaque()], [defense, get_max_defense()]]
	var coefs: Array[float] = []
	for pair in paires:
		coefs.append(float(pair[0]) / float(pair[1]) if float(pair[1]) != 0.0 else 1.0)
	init_carac()
	changer_race_personnage(int(d.get("race_idx", 0)))
	name = str(d.get("name", name))
	female = bool(d.get("female", false))
	if d.has("equipe"):
		fief_id = int(d["equipe"])  # NumeroFief = Val(Equipe)
	# Files without the key: a hero with layers was customised (Personnalisée);
	# the race's DefinirApparence (set by changer_race_personnage) still wins
	choose_appearance = bool(d.get("choose_appearance", choose_appearance or (d.get("appearance_files", []) as Array).is_empty()))
	var af: Array = d.get("appearance_files", [])
	if not af.is_empty():
		appearance_files.clear()
		for a in af:
			appearance_files.append(Coiffures.moderne(str(a)))
	if str(d.get("race_sprite_file", "")) != "":
		race_sprite_file = str(d["race_sprite_file"])
	choose_ai = bool(d.get("choose_ai", false))
	ai_file = str(d.get("ai_file", ""))
	choose_ai_script = bool(d.get("choose_ai_script", false))
	ai_script_file = str(d.get("ai_script_file", ""))
	attitude = int(d.get("attitude", 0))
	formation = int(d.get("formation", 0))
	xp_hp = float(d.get("xp_hp", 0.0))
	xp_energy = float(d.get("xp_energy", 0.0))
	xp_magic = float(d.get("xp_magic", 0.0))
	xp_morale = float(d.get("xp_morale", 0.0))
	xp_attack = float(d.get("xp_attack", 0.0))
	xp_defense = float(d.get("xp_defense", 0.0))
	_cp_f(d.get("xp_special_skills", []), xp_special_skills)
	_cp_f(d.get("xp_resource_skills", []), xp_resource_skills)
	_cp_f(d.get("xp_service_skills", []), xp_service_skills)
	_cp_f(d.get("xp_object_skills", []), xp_object_skills)
	bestiary.clear()
	var bd: Dictionary = d.get("bestiary", {})
	for k in bd.keys():
		bestiary[int(k)] = int(bd[k])
	gestion_tous_niveaux()
	protege = str(perso_crc()) == str(d.get(CLE_CRC, ""))
	hp = get_max_vie() * coefs[0]
	energy = get_max_energie() * coefs[1]
	magic = get_max_magie() * coefs[2]
	morale = get_max_moral() * coefs[3]
	attack = get_max_attaque() * coefs[4]
	defense = get_max_defense() * coefs[5]
	actualiser_bonus()


## Charger_Sauvegarde_Interface: defaults when a key is missing or out of range
## The look chosen in the menu (FrmParam "Fixée" / FrmApparence), from the
## hero's file: a loaded world shows it rather than the one it was saved
## with. Only for the same race and sex (another race's layers do not fit).
func appliquer_apparence_sauvegarde(d: Dictionary) -> void:
	if d.is_empty() or int(d.get("race_idx", -1)) != race_idx or bool(d.get("female", female)) != female:
		return
	var af: Array = d.get("appearance_files", [])
	if not af.is_empty():
		appearance_files.clear()
		for a in af:
			appearance_files.append(Coiffures.moderne(str(a)))
	if str(d.get("race_sprite_file", "")) != "":
		race_sprite_file = str(d["race_sprite_file"])
	if d.has("choose_appearance") and not equipped.any(func(o: int) -> bool: return o >= 0 and bool(VB.of(o, "morph_appearance", false))):
		choose_appearance = bool(d["choose_appearance"])   # else they are a wolf for now


func charger_sauvegarde_interface(d: Dictionary) -> void:
	var it: Dictionary = d.get("interface", d)
	var ar: Array = it.get("auto_restore", [])
	var art: Array = it.get("auto_restore_thresholds", [])
	for i in range(4):
		auto_restore[i] = bool(ar[i]) if i < ar.size() else false
		var defaut: float = 1.0 if i == 0 else 0.5
		var v: float = float(art[i]) if i < art.size() else defaut
		auto_restore_thresholds[i] = defaut if (v <= 0.01 or v >= 1.0) else v
	auto_service = bool(it.get("auto_service", false))


## Preview of a hero file outside a game (menus): full stats.
func apply_persistent_dict(d: Dictionary) -> void:
	charger_sauvegarde(d)
	charger_sauvegarde_interface(d)
	hp = get_max_vie()
	energy = get_max_energie()
	magic = get_max_magie()
	morale = get_max_moral()
	attack = get_max_attaque()
	defense = get_max_defense()
