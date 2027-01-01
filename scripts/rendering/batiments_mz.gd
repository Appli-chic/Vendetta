class_name BatimentsMZ
extends RefCounted
## Player buildings redrawn with the RPG Maker MZ tiles, built at run time
## like the MZ terrain and castles (the sheets stay on the owner's computer;
## without them the classic images are used).
##
## Each stage is drawn on a canvas of 48 px MZ tiles at their own size and
## kept at that resolution: the texture only reports the building's
## footprint (192 px of canvas in 64 world px for a 4x4 canvas), so zoomed
## in on a large screen it stays sharp instead of a blown-up 64 px image.
## The rows follow the classic sheet: one per construction stage (VB picks
## it from the building's health), the finished building last; the row
## before it doubles as "finished, nothing in stock".

const DOSSIER: String = TerrainMZ.DOSSIER
const T: int = 48
const Q: int = 24
const FEUILLES: Array[String] = ["Outside_A2", "Outside_A3", "Outside_A4", "Outside_B", "Outside_C", "Nature",
	"Inside_A2", "Inside_B", "Inside_C", "IconSet"]
const ENCLOS: String = "res://assets/images/Decors/Enclos.png"   # our small beasts of the pens: ram (side, front), horse (side, front), dog
const VACHE: String = "res://assets/images/Decors/Vaches.png"   # our small cows: pied (side, front), russet (side, front)

# A3 blocks (96x96: a 2x2-tile piece cut in 24 px quarters, edges outside)
const TOIT_BARDEAUX := Vector2i(384, 0)     # wooden shingles
const TOIT_TUILES := Vector2i(192, 0)       # red clay tiles
const MUR_PLANCHES := Vector2i(384, 96)     # planks between posts
const MUR_CREPI := Vector2i(96, 96)         # beige plaster
const TOIT_ARDOISE := Vector2i(672, 0)      # slate blue
const TOIT_ROSE := Vector2i(96, 0)
const TOIT_VERT := Vector2i(0, 192)
const TOIT_GRIS := Vector2i(192, 192)
const TOIT_OR := Vector2i(288, 0)
const MUR_BRIQUE_JAUNE := Vector2i(0, 96)
const MUR_BRIQUE := Vector2i(192, 96)
const MUR_LATTES := Vector2i(480, 96)       # upright planks
const MUR_RONDINS := Vector2i(576, 96)
const MUR_PIERRE_MAUVE := Vector2i(672, 96)
const MUR_PIERRE_BLANCHE := Vector2i(0, 288)
const MUR_BLOCS := Vector2i(96, 288)
const MUR_PIERRE_SOMBRE := Vector2i(192, 288)
const MUR_MOUSSE := Vector2i(288, 288)
# A2 floor block
const SOL_TERRE := Vector2i(96, 0)           # tinted to dirt as on the map
const CLOTURE := Vector2i(576, 0)            # wooden fence
const PAVES := Vector2i(288, 0)               # stone paving
# Inside_A2 floors (their first tile is plain)
const SOL_PLANCHES := Vector2i(0, 0)          # upright boards
const SOL_LATTES := Vector2i(0, 144)          # long boards
const SOL_PARQUET := Vector2i(0, 288)
const SOL_PAVE := Vector2i(96, 0)             # grey cobbles
const SOL_DALLES := Vector2i(96, 144)         # stone slabs
const SOL_BRIQUES := Vector2i(96, 288)        # herringbone bricks
const SOL_DAMIER := Vector2i(96, 432)
const SOL_PAILLE := Vector2i(288, 0)          # woven straw
const TAPIS_ROUGE := Vector2i(192, 432)       # red carpet, gold border (autotile)
const TEINTE_TERRE := Color(0.78, 0.6, 0.45)
# Outside_B tiles (x, y, w, h)
const PORTE := Rect2i(288, 576, 48, 96)
const FENETRE := Rect2i(0, 576, 48, 48)
const ARBRE := Rect2i(624, 144, 48, 96)
const SOUCHE := Rect2i(576, 144, 48, 48)
const RONDIN := Rect2i(576, 192, 48, 48)
const BUCHES := Rect2i(480, 240, 48, 48)
const SEMIS := Rect2i(528, 240, 48, 48)
const BLE := Rect2i(576, 240, 48, 48)
# the drawn part of Outside_B doors, windows and signs (they sit across tiles)
const PORTE_BOIS := Rect2i(288, 598, 48, 48)
const PORTE_ARC := Rect2i(96, 688, 48, 60)
const FENETRE_PETITE := Rect2i(0, 578, 48, 40)
const FENETRE_FLEURS := Rect2i(96, 578, 48, 44)
const FENETRE_VOLETS := Rect2i(144, 578, 48, 40)
const FENETRE_GRANDE := Rect2i(192, 598, 48, 48)
const FENETRE_AUVENT := Rect2i(96, 628, 48, 34)
const FENETRE_ARC := Rect2i(0, 688, 48, 60)
const ENS_EPEE := Rect2i(48, 396, 48, 36)
const ENS_ARMURE := Rect2i(144, 396, 48, 36)
const ENS_SAC := Rect2i(192, 396, 48, 36)
const ENS_AUBERGE := Rect2i(288, 396, 48, 36)
const ENS_BIERE := Rect2i(336, 396, 48, 36)
const ENS_COUVERTS := Rect2i(0, 444, 48, 36)
const ENS_PIECE := Rect2i(144, 444, 48, 36)
const ENS_COLLIER := Rect2i(192, 444, 48, 36)
const ENS_MARTEAU := Rect2i(240, 444, 48, 36)
const ENS_VIDE := Rect2i(336, 444, 48, 36)
const TONNEAU := Rect2i(624, 48, 48, 48)
const JARRE := Rect2i(384, 96, 48, 48)
const SEAU := Rect2i(432, 96, 48, 48)
const SEAU_EAU := Rect2i(480, 96, 48, 48)
const PUITS := Rect2i(528, 48, 48, 48)
const CAISSE := Rect2i(576, 336, 48, 48)
const CAISSE_VIDE := Rect2i(624, 336, 48, 48)
const CAISSE_PAIN := Rect2i(672, 288, 48, 48)
const CAISSE_TOMATES := Rect2i(720, 288, 48, 48)
const CAISSE_CAROTTES := Rect2i(672, 336, 48, 48)
const CAISSE_POISSONS := Rect2i(720, 336, 48, 48)
const CAISSE_POMMES_B := Rect2i(624, 288, 48, 48)
const FOIN := Rect2i(384, 720, 48, 48)
# Outside_C
const BANNIERE_BLEUE := Rect2i(0, 576, 48, 96)
const BANNIERE_MAUVE := Rect2i(96, 576, 48, 96)
const TOUR_RONDE := Rect2i(384, 288, 96, 240)
const COLONNE := Rect2i(96, 0, 48, 96)
# Nature (character frames, 48x48): the dog
# Vaches: one row
const VACHES: int = 4
const VACHE_PROFIL: int = 0
const VACHE_ROUSSE_FACE: int = 3

# Objects: [sheet, region]. Inside_B (IB) / Inside_C (IC) furniture and
# trade goods, Outside_C (C) palace pieces, Nature (N) animals.
const IB_FOUR := ["Inside_B", Rect2i(528, 336, 48, 96)]          # brick oven and its flue
const IB_ETAGERE_PAIN := ["Inside_B", Rect2i(384, 144, 48, 96)]
const IB_VAISSELIER := ["Inside_B", Rect2i(576, 48, 48, 96)]
const IB_ETAGERE_LARGE := ["Inside_B", Rect2i(672, 48, 96, 96)]
const IB_ARMOIRE := ["Inside_B", Rect2i(480, 48, 48, 96)]
const IB_COMMODE := ["Inside_B", Rect2i(384, 48, 48, 96)]
const IB_ETAGERE_POTS := ["Inside_B", Rect2i(384, 336, 48, 48)]
const IB_ETAGERE_SACS := ["Inside_B", Rect2i(384, 384, 48, 48)]
const IB_ETAGERE_BOUTEILLES := ["Inside_B", Rect2i(432, 384, 48, 48)]
const IB_PLAN_TRAVAIL := ["Inside_B", Rect2i(480, 432, 48, 48)]
const IB_COMPTOIR := ["Inside_B", Rect2i(528, 432, 48, 48)]
const IB_JARRE := ["Inside_B", Rect2i(432, 480, 48, 48)]
const IB_SEAU := ["Inside_B", Rect2i(528, 480, 48, 48)]
const IB_TONNEAU := ["Inside_B", Rect2i(576, 480, 48, 48)]
const IB_BAQUET_EAU := ["Inside_B", Rect2i(432, 528, 48, 48)]
const IB_CUVE := ["Inside_B", Rect2i(480, 528, 48, 48)]
const IB_CUVE_VIANDE := ["Inside_B", Rect2i(528, 528, 48, 48)]
const IB_PLANCHES := ["Inside_B", Rect2i(576, 528, 48, 48)]
const IB_CAISSES := ["Inside_B", Rect2i(384, 576, 48, 48)]
const IB_CAISSE := ["Inside_B", Rect2i(528, 624, 48, 48)]
const IB_CAISSE_PAIN := ["Inside_B", Rect2i(384, 624, 48, 48)]
const IB_CAISSE_POMMES := ["Inside_B", Rect2i(432, 624, 48, 48)]
const IB_CAISSE_CAROTTES := ["Inside_B", Rect2i(384, 672, 48, 48)]
const IB_TABLE_RONDE := ["Inside_B", Rect2i(672, 624, 48, 48)]
const IB_TABOURET := ["Inside_B", Rect2i(720, 624, 48, 48)]
const IB_SAC := ["Inside_B", Rect2i(384, 720, 48, 48)]
const IB_SAC_FARINE := ["Inside_B", Rect2i(432, 720, 48, 48)]
const IB_SACS := ["Inside_B", Rect2i(480, 720, 48, 48)]
const IB_TABLE_LONGUE := ["Inside_B", Rect2i(0, 672, 96, 48)]
const IB_TABLE := ["Inside_B", Rect2i(192, 672, 48, 48)]
const IB_BANC := ["Inside_B", Rect2i(96, 720, 48, 48)]
const IB_MIROIR := ["Inside_B", Rect2i(288, 672, 48, 96)]
const IB_ROCHERS := ["Inside_B", Rect2i(144, 144, 48, 48)]
const IC_RATELIER := ["Inside_C", Rect2i(432, 96, 48, 48)]
const IC_OUTILS := ["Inside_C", Rect2i(480, 96, 48, 48)]          # hammer and tongs
const IC_CASSEROLES := ["Inside_C", Rect2i(384, 48, 48, 48)]
const IC_VIANDE := ["Inside_C", Rect2i(432, 48, 48, 48)]          # hams and sausages on a rail
const IC_MANTEAU := ["Inside_C", Rect2i(624, 48, 48, 48)]
const IC_ROBE_BLEUE := ["Inside_C", Rect2i(576, 48, 48, 48)]
const IC_MANNEQUIN := ["Inside_C", Rect2i(576, 192, 48, 48)]
const IC_MANNEQUIN_ROBE := ["Inside_C", Rect2i(672, 144, 48, 48)]
const IC_MANNEQUIN_VERT := ["Inside_C", Rect2i(720, 192, 48, 48)]
const IC_TONNEAU_ROBINET := ["Inside_C", Rect2i(0, 336, 48, 48)]
const IC_CHOPES := ["Inside_C", Rect2i(240, 144, 48, 48)]
const IC_CHOPES_ETAIN := ["Inside_C", Rect2i(288, 144, 48, 48)]
const IC_PLANCHE_A_DECOUPER := ["Inside_C", Rect2i(240, 336, 48, 48)]
const IC_PANIER_PAIN := ["Inside_C", Rect2i(144, 624, 48, 48)]
const IC_PANIER_FRUITS := ["Inside_C", Rect2i(48, 624, 48, 48)]
const IC_PANIER_POMMES := ["Inside_C", Rect2i(96, 624, 48, 48)]
const IC_TISSU := ["Inside_C", Rect2i(192, 624, 48, 48)]          # folded cloth (and leather)
const IC_TISSU_POIS := ["Inside_C", Rect2i(240, 624, 48, 48)]
const IC_TISSU_ECOSSAIS := ["Inside_C", Rect2i(288, 624, 48, 48)]
const IC_BALANCE := ["Inside_C", Rect2i(336, 624, 48, 48)]
const IC_BOURSES := ["Inside_C", Rect2i(48, 576, 48, 48)]
const C_TOUR_RONDE := ["Outside_C", Rect2i(384, 288, 96, 240)]
const C_TOUR_OCTO := ["Outside_C", Rect2i(480, 288, 96, 240)]
const C_STATUE_OR := ["Outside_C", Rect2i(336, 384, 48, 96)]
const C_STATUE_CHEVALIER := ["Outside_C", Rect2i(0, 384, 48, 96)]
const C_BANNIERE := ["Outside_C", Rect2i(96, 576, 48, 96)]
const C_BANNIERE_BLEUE := ["Outside_C", Rect2i(0, 576, 48, 96)]
const C_BANNIERE_VIOLETTE := ["Outside_C", Rect2i(96, 576, 48, 96)]
const C_COLONNE := ["Outside_C", Rect2i(96, 0, 48, 96)]
const B_VITRAIL := ["Outside_B", Rect2i(144, 686, 48, 76)]
# IconSet symbols engraved on a blank sign
const ICONE_BOTTE := Rect2i(416, 256, 32, 32)
const ICONE_GANT := Rect2i(448, 256, 32, 32)
const ICONE_MANTEAU := Rect2i(416, 288, 32, 32)
const ICONE_PEAU := Rect2i(96, 576, 32, 32)
const ICONE_PAIN := Rect2i(320, 512, 32, 32)
const ICONE_VIANDE := Rect2i(96, 512, 32, 32)
const ICONE_POISSON := Rect2i(128, 512, 32, 32)
const ICONE_ARC := Rect2i(192, 192, 32, 32)
# Iron age: the smith's, armourer's and bowyer's wares (Inside_C), beds,
# stoves, bricks (Inside_B), tents, boulders, the training dummy (Outside_B)
const IC_EPEES := ["Inside_C", Rect2i(432, 0, 48, 48)]
const IC_EPEES_CROISEES := ["Inside_C", Rect2i(480, 0, 48, 48)]
const IC_HACHES := ["Inside_C", Rect2i(528, 0, 48, 48)]
const IC_LANCES := ["Inside_C", Rect2i(576, 0, 96, 48)]
const IC_BOUCLIER_ROUGE := ["Inside_C", Rect2i(480, 48, 48, 48)]
const IC_BOUCLIER := ["Inside_C", Rect2i(528, 48, 48, 48)]
const IC_RATELIER_EPEES := ["Inside_C", Rect2i(384, 96, 48, 48)]
const IC_ARCS := ["Inside_C", Rect2i(528, 96, 48, 48)]           # bows and a quiver
const IC_ENCLUME := ["Inside_C", Rect2i(576, 96, 48, 48)]
const IC_ENCLUME_EPEE := ["Inside_C", Rect2i(624, 96, 48, 48)]
const IC_BAC_EAU := ["Inside_C", Rect2i(672, 96, 48, 48)]         # quenching tub
const IC_CHARBON := ["Inside_C", Rect2i(720, 96, 48, 48)]
const IC_CASQUE_OR := ["Inside_C", Rect2i(384, 144, 48, 48)]
const IC_HEAUME := ["Inside_C", Rect2i(432, 144, 48, 48)]
const IC_ARMURE_OR := ["Inside_C", Rect2i(384, 192, 48, 48)]      # on its stand
const IC_ARMURE := ["Inside_C", Rect2i(432, 192, 48, 48)]
const IC_PANOPLIE_EPEES := ["Inside_C", Rect2i(672, 240, 48, 96)]
const IC_PANOPLIE_LANCES := ["Inside_C", Rect2i(720, 240, 48, 96)]
const IC_LINGOT := ["Inside_C", Rect2i(480, 432, 48, 48)]         # iron ingots
const IC_LINGOTS := ["Inside_C", Rect2i(528, 432, 48, 48)]
const IB_POELE := ["Inside_B", Rect2i(576, 336, 48, 96)]          # iron stove and flue
const IB_LIT := ["Inside_B", Rect2i(528, 240, 48, 96)]            # plain brown blanket
const IB_LIT_2 := ["Inside_B", Rect2i(576, 240, 48, 96)]
const IB_PAILLASSE := ["Inside_B", Rect2i(624, 240, 48, 96)]      # bedroll
const IB_BRIQUES := ["Inside_B", Rect2i(96, 144, 48, 96)]          # a stack of bricks
const IB_ROCHERS_BRUNS := ["Inside_B", Rect2i(192, 144, 48, 48)]
const MANNEQUIN := Rect2i(384, 240, 48, 48)      # training dummy
const TROU := Rect2i(432, 240, 48, 48)
const CAILLOUX := Rect2i(528, 240, 48, 48)
const ROCHER := Rect2i(720, 144, 48, 48)
const ROCHER_BRUN := Rect2i(720, 192, 48, 48)
const FEU_DE_CAMP := Rect2i(576, 96, 48, 48)
const CHEMINEE_METAL := Rect2i(384, 0, 48, 62)   # a stovepipe's top
const TENTE := Rect2i(240, 0, 144, 144)
const TENTE_ROUGE := Rect2i(240, 144, 144, 144)
const ENS_BOUCLIER := Rect2i(96, 396, 48, 36)
# Later ages
const TOIT_MULTICOLORE := Vector2i(0, 0)
const TOIT_GLACE := Vector2i(672, 192)
const MUR_GLACE := Vector2i(672, 288)
const MUR_ENDUIT_BLANC := Vector2i(96, 288)
const IC_TONNEAU_GRAND := ["Inside_C", Rect2i(0, 336, 48, 48)]
const IC_MARMITE := ["Inside_C", Rect2i(288, 336, 48, 48)]
const IC_LIVRES := ["Inside_C", Rect2i(0, 384, 48, 48)]
const IC_LIVRE_OUVERT := ["Inside_C", Rect2i(192, 384, 48, 48)]
const IC_GRIMOIRE := ["Inside_C", Rect2i(336, 384, 48, 48)]
const IC_PAPIER := ["Inside_C", Rect2i(0, 432, 48, 48)]
const IC_PARCHEMIN := ["Inside_C", Rect2i(96, 432, 48, 48)]
const IC_PLUME := ["Inside_C", Rect2i(144, 432, 48, 48)]
const IC_PAPIERS := ["Inside_C", Rect2i(0, 480, 48, 48)]
const IC_ROULEAUX := ["Inside_C", Rect2i(144, 480, 48, 48)]
const IC_COFFRE_OR := ["Inside_C", Rect2i(0, 528, 48, 48)]
const IC_COFFRE_BIJOUX := ["Inside_C", Rect2i(48, 528, 48, 48)]
const IC_SABLIER := ["Inside_C", Rect2i(144, 528, 48, 48)]
const IC_CAISSE_POTIONS := ["Inside_C", Rect2i(240, 528, 48, 48)]
const IC_CAISSE_ROULEAUX := ["Inside_C", Rect2i(288, 528, 48, 48)]
const IC_CAISSE_PAPIERS := ["Inside_C", Rect2i(336, 528, 48, 48)]
const IC_BOCAUX := ["Inside_C", Rect2i(144, 576, 48, 48)]
const IC_POTION_BLEUE := ["Inside_C", Rect2i(192, 576, 48, 48)]
const IC_POTION_VIOLETTE := ["Inside_C", Rect2i(240, 576, 48, 48)]
const IC_POTION_VERTE := ["Inside_C", Rect2i(288, 576, 48, 48)]
const IC_POTION_ROUGE := ["Inside_C", Rect2i(336, 576, 48, 48)]
const IC_PENTACLE := ["Inside_C", Rect2i(96, 720, 48, 48)]
const IC_BOULE_CRISTAL := ["Inside_C", Rect2i(144, 720, 48, 48)]
const IC_VITRINE := ["Inside_C", Rect2i(192, 720, 48, 48)]
const IC_BUSTE_COLLIER := ["Inside_C", Rect2i(240, 720, 48, 48)]
const IC_COURONNE := ["Inside_C", Rect2i(288, 720, 48, 48)]
const IC_ECRINS := ["Inside_C", Rect2i(336, 720, 48, 48)]
const IC_AUTEL := ["Inside_C", Rect2i(384, 336, 144, 96)]
const IC_LINGOTS_OR := ["Inside_C", Rect2i(432, 432, 48, 48)]
const IC_OBELISQUE := ["Inside_C", Rect2i(384, 480, 48, 96)]
const IC_STELE := ["Inside_C", Rect2i(432, 480, 48, 48)]
const IC_STATUE_SOMBRE := ["Inside_C", Rect2i(480, 480, 48, 96)]
const IC_STATUE_DRAGON := ["Inside_C", Rect2i(528, 480, 96, 96)]
const IC_STATUE_DAME := ["Inside_C", Rect2i(432, 240, 48, 96)]
const IC_STATUE_ANGE_OR := ["Inside_C", Rect2i(480, 240, 48, 96)]
const IC_STATUE_MAGE := ["Inside_C", Rect2i(528, 240, 48, 96)]
const IC_STATUE_CHEVALIER := ["Inside_C", Rect2i(576, 240, 48, 96)]
const IC_CHAPEAU_SORCIER := ["Inside_C", Rect2i(624, 144, 48, 48)]
const IC_ROBE_MAGE := ["Inside_C", Rect2i(576, 192, 48, 48)]
const IC_ROBE_BLANCHE := ["Inside_C", Rect2i(624, 192, 48, 48)]
const IC_ARMURE_VIOLETTE := ["Inside_C", Rect2i(480, 192, 48, 48)]
const IC_ARMURE_ORNEE := ["Inside_C", Rect2i(528, 192, 48, 48)]
const IB_ETAGERE_POTIONS := ["Inside_B", Rect2i(576, 144, 48, 96)]
const IB_BIBLIO := ["Inside_B", Rect2i(624, 144, 48, 96)]
const IB_BIBLIO_LARGE := ["Inside_B", Rect2i(672, 144, 96, 96)]
const IB_LIT_BLEU := ["Inside_B", Rect2i(384, 240, 48, 96)]
const IB_TRONE_PIERRE := ["Inside_B", Rect2i(288, 576, 48, 96)]
const IB_TRONE_NOIR := ["Inside_B", Rect2i(336, 576, 48, 96)]
const IB_MIROIR_CRANE := ["Inside_B", Rect2i(336, 672, 48, 96)]
const IB_BLASON := ["Inside_B", Rect2i(96, 528, 48, 48)]
const IB_BANNIERE_ROUGE := ["Inside_B", Rect2i(0, 480, 48, 96)]
const IB_TABLE_ROUGE := ["Inside_B", Rect2i(144, 672, 48, 48)]
const IB_TABLE_VIOLETTE := ["Inside_B", Rect2i(144, 720, 48, 48)]
const C_STATUE_MAGE := ["Outside_C", Rect2i(48, 384, 48, 96)]
const C_STATUE_PRIERE := ["Outside_C", Rect2i(96, 384, 48, 96)]
const C_STATUE_DEMONE := ["Outside_C", Rect2i(144, 384, 48, 96)]
const C_SQUELETTE := ["Outside_C", Rect2i(0, 144, 48, 48)]
const C_CRANE := ["Outside_C", Rect2i(48, 144, 48, 48)]
const C_ROCHERS := ["Outside_C", Rect2i(96, 144, 48, 48)]
const C_COLONNE_BRISEE := ["Outside_C", Rect2i(48, 96, 48, 48)]
const CROIX := Rect2i(672, 48, 48, 48)
const LAMPADAIRE := Rect2i(0, 48, 48, 144)
## What has panes that shine at night
const VITREES: Array[Rect2i] = [FENETRE, FENETRE_PETITE, FENETRE_FLEURS, FENETRE_GRANDE, FENETRE_AUVENT, FENETRE_ARC, Rect2i(144, 686, 48, 76)]
const BUISSON := Rect2i(672, 192, 48, 48)
const C_FLECHE := ["Outside_C", Rect2i(576, 384, 96, 144)]   # a turret's pointed spire
const BOULET := Rect2i(432, 0, 48, 48)
const BOMBE := Rect2i(480, 0, 48, 48)
const ICONE_ROULEAU := Rect2i(480, 352, 32, 32)
const ICONE_POTION := Rect2i(0, 352, 32, 32)
const ICONE_FLACON := Rect2i(96, 352, 32, 32)
const ICONE_PAPIER := Rect2i(416, 352, 32, 32)
const ICONE_POMME := Rect2i(288, 512, 32, 32)
const ICONE_DIAMANT := Rect2i(384, 576, 32, 32)
const ICONE_CRISTAL := Rect2i(416, 576, 32, 32)
const ICONE_BOMBE := Rect2i(320, 416, 32, 32)
const ICONE_PIOCHE := Rect2i(256, 416, 32, 32)
const ICONE_COEUR := Rect2i(128, 160, 32, 32)
const ICONE_CROIX := Rect2i(416, 416, 32, 32)
const ICONE_OEUF := Rect2i(384, 512, 32, 32)
const OR := Color(0.98, 0.8, 0.25)
# Outside_A4: a rocky cliff (top autotile, face)
const FALAISE_HAUT := Vector2i(576, 480)
const FALAISE_MUR := Vector2i(576, 624)
# Enclos: its beasts, seen from the side (looking left) or facing out
const BETES: int = 5
const BELIER_PROFIL: int = 0
const BELIER_FACE: int = 1
const CHEVAL_PROFIL: int = 2
const CHEVAL_FACE: int = 3
const CHIEN_PROFIL: int = 4

## Buildings with an MZ design (image name): a drawing function of their
## own, or a shop described by data (see _boutique). A shop's "meubles" are
## its furnishings, [object, position from the house's top-left corner],
## in the order they come in while it is built.
const DESSINS: Dictionary = {
	"Scierie": "_scierie",
	"Ferme de ble": "_ferme_ble",
	"Ferme d'orge": "_ferme_orge",
	"Elevage": "_elevage",
	"Bergerie": "_bergerie",
	"Palais": "_palais",
	"Ecurie": "_ecurie",
	"Carriere de pierre": "_carriere",
	"Tour de defense": "_tour",
	"Tour a torche": "_tour_torche",
	"Phare arcanique": "_phare",
	"Marche": "_marche",
	"Quartier general": "_qg",
	"Nid de dragons": "_nid",
	"Boucherie": {"taille": Vector2i(192, 192), "mur": MUR_PIERRE_MAUVE, "toit": TOIT_TUILES, "sol": SOL_PAVE,
		"icone": ICONE_VIANDE, "fenetre_d": FENETRE_AUVENT,
		"meubles": [[IC_VIANDE, Vector2i(0, 2)], [IB_PLAN_TRAVAIL, Vector2i(50, 58)], [IB_CUVE_VIANDE, Vector2i(96, 6)],
			[IC_PLANCHE_A_DECOUPER, Vector2i(52, 50)], [IC_CASSEROLES, Vector2i(48, 2)], [IC_TONNEAU_ROBINET, Vector2i(2, 60)],
			[IB_SEAU, Vector2i(98, 62)], [IB_CAISSE, Vector2i(16, 112)], [IB_JARRE, Vector2i(76, 114)]],
		"chantier": [IB_CAISSES], "stock": [IC_VIANDE, IB_CUVE_VIANDE], "decor": [IB_SEAU]},
	"Atelier de renfort": {"taille": Vector2i(192, 192), "mur": MUR_LATTES, "toit": TOIT_BARDEAUX, "sol": SOL_PARQUET,
		"enseigne": ENS_MARTEAU, "fenetre_d": FENETRE_GRANDE,
		"meubles": [[IB_PLANCHES, Vector2i(0, 4)], [IC_OUTILS, Vector2i(48, 2)], [IB_CAISSES, Vector2i(96, 4)],
			[IB_PLAN_TRAVAIL, Vector2i(50, 62)], [IB_TONNEAU, Vector2i(2, 62)], [IB_PLANCHES, Vector2i(96, 114)]],
		"chantier": [IB_PLANCHES], "stock": [IB_PLANCHES, IB_CAISSES], "decor": [IB_TONNEAU]},
	"Forge d ecailles": {"taille": Vector2i(192, 216), "mur": MUR_BLOCS, "toit": TOIT_VERT, "sol": SOL_DALLES,
		"enseigne": ENS_BOUCLIER, "fenetre_d": FENETRE_PETITE,
		"meubles": [[IB_FOUR, Vector2i(0, -20)], [IC_ENCLUME, Vector2i(48, 70)], [IC_LINGOT, Vector2i(54, 4)],
			[IC_BAC_EAU, Vector2i(96, 4)], [IC_ARMURE, Vector2i(96, 62)], [IB_TONNEAU, Vector2i(2, 118)], [IC_BOUCLIER, Vector2i(96, 118)]],
		"chantier": [IB_BRIQUES], "stock": [IC_ARMURE, IC_LINGOTS], "decor": [SEAU_EAU]},
	"Forge runique": {"taille": Vector2i(192, 216), "mur": MUR_PIERRE_MAUVE, "toit": TOIT_ARDOISE, "sol": SOL_PAVE,
		"icone": ICONE_CRISTAL, "fenetre_d": FENETRE_PETITE,
		"meubles": [[IB_FOUR, Vector2i(0, -20)], [IC_ENCLUME_EPEE, Vector2i(50, 72)], [IC_CHARBON, Vector2i(48, 4)],
			[IC_BAC_EAU, Vector2i(96, 4)], [IC_LINGOTS, Vector2i(96, 62)], [IC_LINGOT, Vector2i(2, 118)], [IB_JARRE, Vector2i(96, 118)]],
		"chantier": [IB_BRIQUES], "stock": [IC_LINGOTS, IB_JARRE], "decor": [IC_CHARBON]},
	"Grande fonderie": {"taille": Vector2i(192, 216), "mur": MUR_BRIQUE, "toit": TOIT_OR, "sol": SOL_BRIQUES,
		"ciel": 2, "enseigne": ENS_MARTEAU, "fenetre_d": FENETRE_PETITE,
		"meubles": [[IB_FOUR, Vector2i(0, -20)], [IB_FOUR, Vector2i(48, -20)], [IC_CHARBON, Vector2i(96, 4)],
			[IC_ENCLUME, Vector2i(50, 72)], [IC_BAC_EAU, Vector2i(96, 62)], [IC_LINGOTS, Vector2i(2, 118)], [IC_CASQUE_OR, Vector2i(96, 118)]],
		"exterieur": [[CHEMINEE_METAL, Vector2i(26, 0)]],
		"chantier": [IB_BRIQUES], "stock": [IC_LINGOTS, IC_ARMURE_OR], "decor": [IC_CHARBON]},
	"Laboratoire astral": {"taille": Vector2i(264, 192), "mur": MUR_ENDUIT_BLANC, "toit": TOIT_ARDOISE, "sol": SOL_DAMIER,
		"icone": ICONE_DIAMANT, "fenetre_g": FENETRE_ARC, "fenetre_d": FENETRE_ARC,
		"meubles": [[IB_BIBLIO, Vector2i(0, -20)], [IC_BOULE_CRISTAL, Vector2i(56, 6)], [IB_TABLE_LONGUE, Vector2i(56, 62)],
			[IC_GRIMOIRE, Vector2i(62, 50)], [IC_POTION_VIOLETTE, Vector2i(102, 50)], [IB_ETAGERE_POTIONS, Vector2i(168, -20)],
			[IC_SABLIER, Vector2i(110, 6)], [IC_LIVRE_OUVERT, Vector2i(120, 112)], [IC_CAISSE_POTIONS, Vector2i(6, 112)],
			[IC_BOULE_CRISTAL, Vector2i(166, 108)]],
		"chantier": [IB_CAISSES], "stock": [IC_POTION_VIOLETTE, IC_BOULE_CRISTAL], "decor": [IB_JARRE]},
	"Scriptorium": {"taille": Vector2i(192, 192), "mur": MUR_LATTES, "toit": TOIT_ARDOISE, "sol": SOL_LATTES,
		"icone": ICONE_ROULEAU, "fenetre_d": FENETRE_ARC,
		"meubles": [[IB_BIBLIO, Vector2i(0, -20)], [IC_ROULEAUX, Vector2i(48, 4)], [IB_ETAGERE_POTIONS, Vector2i(96, -20)],
			[IB_TABLE_LONGUE, Vector2i(24, 62)], [IC_PARCHEMIN, Vector2i(26, 50)], [IC_PLUME, Vector2i(66, 50)],
			[IC_CAISSE_ROULEAUX, Vector2i(2, 112)], [IC_TISSU, Vector2i(96, 114)]],
		"chantier": [IB_PLANCHES], "stock": [IC_CAISSE_ROULEAUX, IC_ROULEAUX], "decor": [IB_JARRE]},
	"Sanctuaire": {"taille": Vector2i(264, 192), "mur": MUR_PIERRE_BLANCHE, "toit": TOIT_OR, "sol": SOL_DAMIER,
		"icone": ICONE_COEUR, "fenetre_g": B_VITRAIL, "fenetre_d": B_VITRAIL, "porte": PORTE_ARC,
		"meubles": [[IC_STATUE_DAME, Vector2i(0, -20)], [IC_AUTEL, Vector2i(40, 0)], [IC_STATUE_ANGE_OR, Vector2i(168, -20)],
			[IC_GRIMOIRE, Vector2i(88, 62)], [IB_BANC, Vector2i(40, 112)], [IB_BANC, Vector2i(120, 112)], [IC_POTION_VERTE, Vector2i(6, 100)]],
		"chantier": [IB_BRIQUES], "stock": [C_STATUE_PRIERE, IC_CAISSE_POTIONS], "decor": [C_STATUE_PRIERE]},
	"Academie elementaire": {"taille": Vector2i(264, 192), "mur": MUR_PIERRE_MAUVE, "toit": TOIT_GLACE, "sol": SOL_DALLES,
		"icone": ICONE_CRISTAL, "fenetre_g": FENETRE_ARC, "fenetre_d": FENETRE_ARC, "porte": PORTE_ARC,
		"meubles": [[IB_BIBLIO_LARGE, Vector2i(0, -20)], [IB_POELE, Vector2i(104, -20)], [IC_STATUE_MAGE, Vector2i(168, -20)],
			[IC_BOULE_CRISTAL, Vector2i(60, 64)], [IC_LIVRE_OUVERT, Vector2i(110, 70)], [IC_POTION_BLEUE, Vector2i(10, 100)], [IC_POTION_ROUGE, Vector2i(160, 100)]],
		"chantier": [IB_BRIQUES], "stock": [C_STATUE_MAGE, IC_LIVRES], "decor": [C_STATUE_MAGE]},
	"Ossuaire": {"taille": Vector2i(192, 216), "mur": MUR_PIERRE_SOMBRE, "toit": TOIT_GRIS, "sol": SOL_PAVE,
		"porte": PORTE_ARC, "sans_fenetres": true,
		"meubles": [[IB_MIROIR_CRANE, Vector2i(0, -20)], [IC_STELE, Vector2i(50, 4)], [IC_STATUE_SOMBRE, Vector2i(96, -20)],
			[IC_PENTACLE, Vector2i(48, 66)], [C_SQUELETTE, Vector2i(2, 118)], [C_CRANE, Vector2i(96, 118)]],
		"exterieur": [[C_CRANE, Vector2i(6, 158)], [C_CRANE, Vector2i(92, 158)]],
		"chantier": [IB_BRIQUES], "stock": [C_STATUE_DEMONE, C_SQUELETTE], "decor": [C_STATUE_DEMONE]},
	"Cercle des invocateurs": {"taille": Vector2i(264, 192), "mur": MUR_MOUSSE, "toit": TOIT_VERT, "sol": SOL_DALLES,
		"porte": PORTE_ARC, "fenetre_g": FENETRE_PETITE, "fenetre_d": FENETRE_PETITE, "icone": ICONE_OEUF,
		"meubles": [[IC_OBELISQUE, Vector2i(0, -20)], [IC_STATUE_DRAGON, Vector2i(60, -20)], [IC_OBELISQUE, Vector2i(168, -20)],
			[IC_PENTACLE, Vector2i(84, 78)], [IC_GRIMOIRE, Vector2i(20, 88)], [IC_CAISSE_ROULEAUX, Vector2i(150, 104)]],
		"exterieur": [[C_ROCHERS, Vector2i(2, 146)]],
		"chantier": [IB_BRIQUES], "stock": [IC_OBELISQUE, IC_PENTACLE], "decor": [IC_OBELISQUE]},
	"Salle d armes": {"taille": Vector2i(264, 192), "mur": MUR_BRIQUE, "toit": TOIT_TUILES, "sol": SOL_PARQUET,
		"enseigne": ENS_EPEE, "fenetre_g": FENETRE_PETITE, "fenetre_d": FENETRE_PETITE, "porte": PORTE_ARC,
		"meubles": [[IC_RATELIER, Vector2i(0, 2)], [IC_BOUCLIER_ROUGE, Vector2i(56, 2)], [IC_ARMURE, Vector2i(168, -10)],
			[IC_MANNEQUIN, Vector2i(30, 66)], [IC_MANNEQUIN, Vector2i(120, 66)], [IB_BANC, Vector2i(66, 118)], [IC_HEAUME, Vector2i(168, 104)]],
		"chantier": [IB_BRIQUES], "stock": [IC_ARMURE, IC_RATELIER], "decor": [IC_MANNEQUIN]},
	"Repaire des ombres": {"taille": Vector2i(192, 216), "mur": MUR_PIERRE_SOMBRE, "toit": TOIT_ARDOISE, "sol": SOL_LATTES,
		"fenetre_g": FENETRE_VOLETS, "fenetre_d": FENETRE_VOLETS,
		"meubles": [[IB_ARMOIRE, Vector2i(0, -20)], [IC_MANTEAU, Vector2i(56, 2)], [IB_ETAGERE_POTIONS, Vector2i(96, -20)],
			[IB_TABLE, Vector2i(48, 66)], [IC_POTION_VERTE, Vector2i(54, 52)], [IB_CAISSE, Vector2i(2, 118)], [IB_TONNEAU, Vector2i(98, 118)]],
		"chantier": [IB_CAISSES], "stock": [IB_CAISSE, IC_MANTEAU], "decor": [IB_TONNEAU]},
	"Atelier d ingenieur": {"taille": Vector2i(264, 192), "mur": MUR_BLOCS, "toit": TOIT_GRIS, "sol": SOL_PAVE,
		"enseigne": ENS_MARTEAU, "fenetre_g": FENETRE_GRANDE, "fenetre_d": FENETRE_GRANDE,
		"meubles": [[IB_FOUR, Vector2i(0, -20)], [IC_OUTILS, Vector2i(56, 2)], [IC_RATELIER, Vector2i(168, 2)],
			[IB_PLAN_TRAVAIL, Vector2i(56, 62)], [IC_ROULEAUX, Vector2i(110, 62)], [IC_ENCLUME, Vector2i(8, 74)], [IB_CAISSES, Vector2i(160, 100)]],
		"chantier": [IB_PLANCHES], "stock": [IB_CAISSES, IC_ENCLUME], "decor": [IB_CAISSE]},
	"Pecherie": {"taille": Vector2i(192, 192), "mur": MUR_RONDINS, "toit": TOIT_ARDOISE, "sol": SOL_PLANCHES,
		"icone": ICONE_POISSON, "fenetre_d": FENETRE_PETITE,
		"meubles": [[IB_BAQUET_EAU, Vector2i(0, 4)], [IB_POELE, Vector2i(48, -20)], [CAISSE_POISSONS, Vector2i(96, 6)],
			[IB_PLAN_TRAVAIL, Vector2i(50, 62)], [IB_SEAU, Vector2i(98, 62)], [IB_TONNEAU, Vector2i(2, 62)],
			[CAISSE_VIDE, Vector2i(16, 112)], [IB_JARRE, Vector2i(76, 114)]],
		"chantier": [IB_PLANCHES], "stock": [CAISSE_POISSONS, CAISSE_POISSONS], "decor": [SEAU_EAU]},
	"Cabane de chasseur": {"taille": Vector2i(192, 192), "mur": MUR_RONDINS, "toit": TOIT_VERT, "sol": SOL_PLANCHES,
		"icone": ICONE_ARC, "fenetre_d": FENETRE_PETITE,
		"meubles": [[IC_VIANDE, Vector2i(0, 2)], [IC_ARCS, Vector2i(48, 2)], [IB_TONNEAU, Vector2i(96, 6)],
			[IB_PLAN_TRAVAIL, Vector2i(50, 62)], [IC_TISSU, Vector2i(98, 62)], [IB_JARRE, Vector2i(2, 62)],
			[IB_CAISSE, Vector2i(16, 112)], [IC_TISSU, Vector2i(76, 114)]],
		"chantier": [IB_PLANCHES], "stock": [IC_VIANDE, IC_TISSU], "decor": [IB_TONNEAU]},
	"Auberge": {"taille": Vector2i(264, 192), "mur": MUR_CREPI, "toit": TOIT_TUILES, "sol": SOL_PARQUET,
		"enseigne": ENS_COUVERTS, "fenetre_g": FENETRE_FLEURS, "fenetre_d": FENETRE_FLEURS,
		"meubles": [[IB_FOUR, Vector2i(0, -20)], [IC_CASSEROLES, Vector2i(48, 2)], [IB_VAISSELIER, Vector2i(96, -20)],
			[IB_TABLE_LONGUE, Vector2i(14, 62)], [IC_CHOPES, Vector2i(26, 50)], [IC_PANIER_PAIN, Vector2i(62, 50)],
			[IC_TONNEAU_ROBINET, Vector2i(150, 2)], [IB_LIT, Vector2i(168, 50)], [IB_TABLE_RONDE, Vector2i(94, 108)],
			[IB_TABOURET, Vector2i(56, 116)], [IB_TABOURET, Vector2i(8, 116)], [IC_MARMITE, Vector2i(120, 62)]],
		"chantier": [IB_CAISSES], "stock": [IC_PANIER_PAIN, IC_TONNEAU_ROBINET], "decor": [IB_JARRE]},
	"Boulangerie": {"taille": Vector2i(192, 192), "mur": MUR_BRIQUE_JAUNE, "toit": TOIT_TUILES, "sol": SOL_BRIQUES,
		"icone": ICONE_PAIN, "fenetre_d": FENETRE_AUVENT, "cour_gauche": true,
		"meubles": [[IB_FOUR, Vector2i(0, -20)], [IB_SACS, Vector2i(98, 8)], [IB_ETAGERE_PAIN, Vector2i(48, -20)],
			[IB_PLAN_TRAVAIL, Vector2i(50, 62)], [IC_PANIER_PAIN, Vector2i(98, 60)], [IB_SAC_FARINE, Vector2i(2, 84)],
			[IB_TONNEAU, Vector2i(48, 112)], [IB_SAC, Vector2i(96, 112)]],
		"chantier": [IB_SACS], "stock": [IB_CAISSE_PAIN, IC_PANIER_PAIN], "decor": [IB_SAC_FARINE]},
	"Taverne": {"taille": Vector2i(192, 192), "mur": MUR_BRIQUE, "toit": TOIT_BARDEAUX, "sol": SOL_LATTES,
		"enseigne": ENS_BIERE, "fenetre_g": FENETRE_FLEURS, "fenetre_d": FENETRE_GRANDE,
		"meubles": [[IC_TONNEAU_ROBINET, Vector2i(0, 2)], [IB_TABLE_LONGUE, Vector2i(14, 62)], [IC_TONNEAU_ROBINET, Vector2i(44, 2)],
			[IC_CHOPES, Vector2i(26, 50)], [IB_ETAGERE_BOUTEILLES, Vector2i(96, 6)], [IC_CHOPES_ETAIN, Vector2i(62, 52)],
			[IB_TABLE_RONDE, Vector2i(94, 104)], [IB_TABOURET, Vector2i(56, 116)], [IB_TABOURET, Vector2i(8, 116)]],
		"chantier": [IB_TONNEAU], "stock": [IC_TONNEAU_ROBINET, IB_TONNEAU], "decor": [IB_JARRE]},
	"Magasin de vetements": {"taille": Vector2i(216, 192), "mur": MUR_CREPI, "toit": TOIT_GRIS, "sol": SOL_PLANCHES,
		"icone": ICONE_MANTEAU, "fenetre_g": FENETRE_VOLETS, "fenetre_d": FENETRE_AUVENT,
		"meubles": [[IC_TISSU, Vector2i(4, 74)], [IC_TISSU_POIS, Vector2i(50, 74)], [IC_TISSU_ECOSSAIS, Vector2i(96, 74)],
			[IB_ARMOIRE, Vector2i(0, -20)], [IB_MIROIR, Vector2i(48, -20)], [IC_MANTEAU, Vector2i(96, 2)],
			[IC_ROBE_BLEUE, Vector2i(120, 2)], [IC_MANNEQUIN, Vector2i(120, 66)], [IB_TABLE, Vector2i(44, 116)],
			[IB_BANC, Vector2i(96, 122)]],
		"chantier": [IC_TISSU], "stock": [IC_MANNEQUIN_ROBE, IC_MANNEQUIN_VERT], "decor": [IC_TISSU_POIS]},
	"Atelier": {"taille": Vector2i(192, 192), "mur": MUR_BLOCS, "toit": TOIT_TUILES, "sol": SOL_PARQUET,
		"enseigne": ENS_MARTEAU, "fenetre_d": FENETRE_GRANDE, "cour_gauche": true,
		"meubles": [[IB_PLANCHES, Vector2i(0, 62)], [IC_RATELIER, Vector2i(0, 2)], [IB_TABLE_LONGUE, Vector2i(46, 60)],
			[IC_OUTILS, Vector2i(48, 2)], [IC_OUTILS, Vector2i(70, 46)], [IB_CAISSES, Vector2i(96, 4)],
			[IB_CAISSE, Vector2i(4, 112)], [IB_SEAU, Vector2i(96, 114)]],
		"chantier": [IB_PLANCHES], "stock": [IB_CAISSES, IB_PLANCHES], "decor": [IB_TONNEAU]},
	"Boutique": {"taille": Vector2i(192, 216), "mur": MUR_PIERRE_BLANCHE, "toit": TOIT_ROSE, "sol": SOL_DAMIER,
		"enseigne": ENS_PIECE, "fenetre_g": FENETRE_FLEURS, "fenetre_d": FENETRE_AUVENT,
		"meubles": [[IB_VAISSELIER, Vector2i(0, -18)], [IB_ETAGERE_LARGE, Vector2i(48, -18)], [IB_COMPTOIR, Vector2i(4, 84)],
			[IC_BALANCE, Vector2i(4, 72)], [IC_PANIER_FRUITS, Vector2i(56, 84)], [IC_PANIER_POMMES, Vector2i(98, 84)],
			[IC_BOURSES, Vector2i(20, 132)], [IB_CAISSE_POMMES, Vector2i(76, 136)]],
		"chantier": [IB_CAISSES], "stock": [IB_CAISSE_POMMES, IB_CAISSE_CAROTTES], "decor": [IB_TONNEAU]},
	"Tannerie": {"taille": Vector2i(192, 192), "mur": MUR_PIERRE_SOMBRE, "toit": TOIT_TUILES, "sol": SOL_DALLES,
		"icone": ICONE_PEAU, "fenetre_d": FENETRE_VOLETS, "cour_gauche": true,
		"meubles": [[IB_CUVE, Vector2i(0, 4)], [IB_BAQUET_EAU, Vector2i(48, 4)], [IC_RATELIER, Vector2i(96, 2)],
			[IC_TISSU, Vector2i(50, 62)], [IB_TONNEAU, Vector2i(0, 60)], [IC_TISSU, Vector2i(96, 62)],
			[IB_SEAU, Vector2i(20, 112)], [IB_CAISSE, Vector2i(80, 112)]],
		"chantier": [IB_CUVE], "stock": [IC_TISSU, IB_BAQUET_EAU], "decor": [IB_SEAU]},
	"Cordonnerie": {"taille": Vector2i(144, 192), "mur": MUR_LATTES, "toit": TOIT_ARDOISE, "sol": SOL_PARQUET,
		"icone": ICONE_BOTTE,
		"meubles": [[IB_ETAGERE_POTS, Vector2i(0, 4)], [IB_BANC, Vector2i(6, 64)], [IB_ETAGERE_SACS, Vector2i(48, 4)],
			[IC_OUTILS, Vector2i(48, 58)], [IC_TISSU, Vector2i(4, 112)], [IB_CAISSE, Vector2i(50, 112)]],
		"chantier": [IC_TISSU], "stock": [IB_CAISSE, IB_SAC], "decor": [IB_SEAU]},
	"Ganterie": {"taille": Vector2i(192, 192), "mur": MUR_RONDINS, "toit": TOIT_BARDEAUX, "sol": SOL_LATTES,
		"icone": ICONE_GANT, "fenetre_d": FENETRE_PETITE, "cour_gauche": true,
		"meubles": [[IC_TISSU_ECOSSAIS, Vector2i(0, 4)], [IB_TABLE, Vector2i(10, 64)], [IC_TISSU, Vector2i(48, 4)],
			[IB_COMMODE, Vector2i(96, -20)], [IB_TABOURET, Vector2i(62, 72)], [IC_TISSU_POIS, Vector2i(96, 76)],
			[IC_BOURSES, Vector2i(24, 112)], [IB_CAISSE, Vector2i(80, 112)]],
		"chantier": [IC_TISSU], "stock": [IC_TISSU_ECOSSAIS, IB_CAISSE], "decor": [IB_JARRE]},
	# Iron age
	"Forge": {"taille": Vector2i(192, 216), "mur": MUR_PIERRE_SOMBRE, "toit": TOIT_ARDOISE, "sol": SOL_PAVE,
		"enseigne": ENS_EPEE, "fenetre_d": FENETRE_GRANDE,
		"meubles": [[IB_FOUR, Vector2i(0, -20)], [IC_ENCLUME, Vector2i(48, 70)], [IC_CHARBON, Vector2i(48, 4)],
			[IC_BAC_EAU, Vector2i(96, 4)], [IC_OUTILS, Vector2i(96, 62)], [IC_RATELIER_EPEES, Vector2i(2, 114)],
			[IC_ENCLUME_EPEE, Vector2i(50, 120)], [IB_TONNEAU, Vector2i(96, 118)]],
		"chantier": [IB_ROCHERS], "stock": [IC_PANOPLIE_EPEES, IC_PANOPLIE_LANCES], "decor": [SEAU_EAU]},
	"Armurerie": {"taille": Vector2i(240, 192), "mur": MUR_BLOCS, "toit": TOIT_VERT, "sol": SOL_DALLES,
		"enseigne": ENS_ARMURE, "fenetre_g": FENETRE_GRANDE, "fenetre_d": FENETRE_VOLETS,
		"meubles": [[IC_ARMURE, Vector2i(0, 2)], [IB_TABLE_LONGUE, Vector2i(48, 62)], [IC_ARMURE_OR, Vector2i(48, 2)],
			[IC_HEAUME, Vector2i(56, 50)], [IC_BOUCLIER_ROUGE, Vector2i(96, 2)], [IC_ENCLUME, Vector2i(144, 66)],
			[IC_BOUCLIER, Vector2i(144, 2)], [IC_CASQUE_OR, Vector2i(96, 50)], [IB_CAISSE, Vector2i(8, 112)],
			[IC_ARMURE, Vector2i(144, 112)]],
		"chantier": [IB_CAISSES], "stock": [IC_ARMURE, IC_BOUCLIER], "decor": [IB_TONNEAU]},
	"Archerie": {"taille": Vector2i(216, 192), "mur": MUR_LATTES, "toit": TOIT_VERT, "sol": SOL_PLANCHES,
		"icone": ICONE_ARC, "fenetre_d": FENETRE_VOLETS, "cour_gauche": true,
		"meubles": [[IB_PLANCHES, Vector2i(2, 62)], [IC_ARCS, Vector2i(0, 2)], [IB_TABLE_LONGUE, Vector2i(50, 62)],
			[IC_ARCS, Vector2i(48, 2)], [IC_LANCES, Vector2i(52, 48)], [IB_TONNEAU, Vector2i(118, 4)],
			[IB_CAISSE, Vector2i(6, 112)], [IB_TABOURET, Vector2i(66, 112)], [IC_ARCS, Vector2i(118, 108)]],
		"chantier": [IB_PLANCHES], "stock": [IC_ARCS, IB_TONNEAU], "decor": [FOIN],
		"exterieur_cour": true},
	"Fonderie": {"taille": Vector2i(216, 216), "mur": MUR_BRIQUE, "toit": TOIT_GRIS, "sol": SOL_DALLES,
		"ciel": 2, "fenetre_d": FENETRE_PETITE,
		"meubles": [[IB_POELE, Vector2i(0, -20)], [IC_CHARBON, Vector2i(96, 4)], [IB_FOUR, Vector2i(48, -20)],
			[IC_BAC_EAU, Vector2i(120, 60)], [IC_LINGOT, Vector2i(54, 76)], [IC_ENCLUME, Vector2i(4, 80)],
			[IB_SEAU, Vector2i(60, 118)], [IB_CAISSE, Vector2i(112, 116)], [IC_LINGOTS, Vector2i(6, 122)]],
		"exterieur": [[CHEMINEE_METAL, Vector2i(26, 0)]],
		"chantier": [IB_BRIQUES], "stock": [IC_LINGOTS, IC_LINGOT], "decor": [IC_CHARBON]},
	"Baraquement": {"taille": Vector2i(216, 192), "mur": MUR_PIERRE_BLANCHE, "toit": TOIT_TUILES, "sol": SOL_LATTES,
		"enseigne": ENS_BOUCLIER, "fenetre_d": FENETRE_PETITE, "sans_stock": true,
		"meubles": [[IB_LIT, Vector2i(0, -20)], [IB_LIT_2, Vector2i(48, -20)], [IB_PAILLASSE, Vector2i(96, -20)],
			[IB_TABLE, Vector2i(30, 86)], [IC_RATELIER_EPEES, Vector2i(120, 70)], [IB_TABOURET, Vector2i(4, 92)],
			[IC_BOUCLIER, Vector2i(120, 116)], [IB_CAISSE, Vector2i(66, 118)]],
		"chantier": [IB_PLANCHES], "decor": [MANNEQUIN]},
	# Age of ether
	"Parcheminerie": {"taille": Vector2i(192, 192), "mur": MUR_LATTES, "toit": TOIT_TUILES, "sol": SOL_PARQUET,
		"icone": ICONE_ROULEAU, "fenetre_d": FENETRE_VOLETS,
		"meubles": [[IC_TISSU, Vector2i(4, 4)], [IB_BIBLIO, Vector2i(96, -20)], [IB_TABLE_LONGUE, Vector2i(22, 62)],
			[IC_PARCHEMIN, Vector2i(26, 50)], [IC_PLUME, Vector2i(66, 50)], [IC_CAISSE_ROULEAUX, Vector2i(48, 4)],
			[IB_TABOURET, Vector2i(48, 108)], [IC_PAPIERS, Vector2i(2, 112)], [IC_ROULEAUX, Vector2i(96, 112)]],
		"chantier": [IC_TISSU], "stock": [IC_CAISSE_ROULEAUX, IC_ROULEAUX], "decor": [IB_TONNEAU]},
	"Eglise": {"taille": Vector2i(240, 288), "mur": MUR_PIERRE_BLANCHE, "toit": TOIT_ARDOISE, "sol": SOL_DALLES,
		"sans_cour": true, "murs": 5, "ciel": 3, "porte": PORTE_ARC, "clocher": true,
		"fenetre_g": B_VITRAIL, "fenetre_d": B_VITRAIL, "tapis": Rect2i(2, 2, 1, 4),
		"meubles": [[IC_AUTEL, Vector2i(48, 2)], [IB_BANC, Vector2i(34, 104)], [IB_BANC, Vector2i(158, 104)],
			[IC_STATUE_ANGE_OR, Vector2i(2, -18)], [IC_STATUE_ANGE_OR, Vector2i(190, -18)], [IB_BANC, Vector2i(34, 144)],
			[IB_BANC, Vector2i(158, 144)], [IB_BANC, Vector2i(34, 184)], [IB_BANC, Vector2i(158, 184)]]},
	"Laboratoire": {"taille": Vector2i(144, 192), "mur": MUR_PIERRE_MAUVE, "toit": TOIT_TUILES, "sol": SOL_DAMIER,
		"icone": ICONE_POTION,
		"meubles": [[IB_ETAGERE_POTIONS, Vector2i(2, -20)], [IB_TABLE, Vector2i(26, 62)], [IC_POTION_ROUGE, Vector2i(26, 48)],
			[IB_ETAGERE_BOUTEILLES, Vector2i(46, 4)], [IC_CAISSE_POTIONS, Vector2i(2, 112)], [IC_BOCAUX, Vector2i(46, 112)]],
		"chantier": [IB_CAISSES], "stock": [IC_POTION_ROUGE, IC_CAISSE_POTIONS], "decor": [IB_JARRE]},
	"Laboratoire d'ether": {"taille": Vector2i(264, 192), "mur": MUR_GLACE, "toit": TOIT_GLACE, "sol": SOL_DALLES,
		"icone": ICONE_CRISTAL, "fenetre_g": FENETRE_GRANDE, "fenetre_d": FENETRE_GRANDE,
		"meubles": [[IB_ETAGERE_POTIONS, Vector2i(0, -20)], [IC_BOULE_CRISTAL, Vector2i(56, 6)], [IB_TABLE_LONGUE, Vector2i(56, 62)],
			[IC_BOCAUX, Vector2i(62, 50)], [IC_POTION_BLEUE, Vector2i(102, 50)], [IB_BIBLIO, Vector2i(168, -20)],
			[IC_SABLIER, Vector2i(110, 6)], [IC_POTION_VIOLETTE, Vector2i(120, 112)], [IC_CAISSE_POTIONS, Vector2i(6, 112)],
			[IB_BAQUET_EAU, Vector2i(166, 108)]],
		"chantier": [IB_CAISSES], "stock": [IC_POTION_BLEUE, IC_BOCAUX], "decor": [IB_JARRE]},
	"Guilde de magie": {"taille": Vector2i(384, 192), "mur": MUR_BLOCS, "toit": TOIT_ARDOISE, "sol": SOL_PARQUET,
		"fenetre_g": FENETRE_ARC, "fenetre_d": FENETRE_ARC,
		"meubles": [[IB_BIBLIO_LARGE, Vector2i(0, -20)], [IC_PENTACLE, Vector2i(144, 72)], [IC_STATUE_MAGE, Vector2i(144, -20)],
			[IB_BIBLIO, Vector2i(240, -20)], [IC_BOULE_CRISTAL, Vector2i(96, 60)], [IC_CHAPEAU_SORCIER, Vector2i(288, 4)],
			[IC_LIVRE_OUVERT, Vector2i(200, 60)], [IB_TABLE_LONGUE, Vector2i(10, 112)], [IC_GRIMOIRE, Vector2i(30, 100)],
			[IC_ROBE_MAGE, Vector2i(240, 108)], [IC_ROBE_BLANCHE, Vector2i(288, 108)], [IB_TABOURET, Vector2i(120, 116)]],
		"chantier": [IC_CAISSE_ROULEAUX], "stock": [IC_CHAPEAU_SORCIER, IC_ROBE_MAGE], "decor": [C_STATUE_MAGE]},
	"Necropole": {"taille": Vector2i(288, 288), "mur": MUR_PIERRE_SOMBRE, "toit": TOIT_GRIS, "sol": SOL_DALLES,
		"sans_cour": true, "devant": 72, "porte": PORTE_ARC, "fenetre_g": FENETRE_ARC, "fenetre_d": FENETRE_ARC,
		"meubles": [[IB_TRONE_NOIR, Vector2i(120, -20)], [IC_STATUE_SOMBRE, Vector2i(48, -20)], [IC_STATUE_SOMBRE, Vector2i(192, -20)],
			[IC_PENTACLE, Vector2i(120, 84)], [IC_OBELISQUE, Vector2i(2, -20)], [IB_MIROIR_CRANE, Vector2i(238, -20)],
			[C_CRANE, Vector2i(60, 96)], [C_SQUELETTE, Vector2i(190, 104)], [IC_GRIMOIRE, Vector2i(20, 140)],
			[IB_CAISSES, Vector2i(230, 140)]],
		"exterieur": [[IC_STELE, Vector2i(8, 232)], [CROIX, Vector2i(56, 230)], [IC_OBELISQUE, Vector2i(232, 188)],
			[CROIX, Vector2i(186, 232)]],
		"chantier": [[IB_ROCHERS, Vector2i(20, 232)], [IB_CAISSES, Vector2i(220, 232)]],
		"stock": [[C_SQUELETTE, Vector2i(96, 236)], [C_CRANE, Vector2i(150, 240)]], "decor": [[C_CRANE, Vector2i(96, 240)]]},
	"Ecole aquavitae": {"taille": Vector2i(288, 240), "mur": MUR_CREPI, "toit": TOIT_TUILES, "sol": SOL_DALLES,
		"icone": ICONE_COEUR, "fenetre_g": FENETRE_FLEURS, "fenetre_d": FENETRE_FLEURS,
		"meubles": [[IB_BAQUET_EAU, Vector2i(96, 72)], [IB_LIT_BLEU, Vector2i(0, -20)], [IB_LIT_BLEU, Vector2i(48, -20)],
			[IC_STATUE_DAME, Vector2i(96, -20)], [IB_BIBLIO, Vector2i(144, -20)], [IB_ETAGERE_POTIONS, Vector2i(192, -20)],
			[IB_TABLE_LONGUE, Vector2i(130, 100)], [IC_LIVRE_OUVERT, Vector2i(140, 88)], [IC_POTION_ROUGE, Vector2i(180, 88)],
			[IB_BANC, Vector2i(18, 140)], [IB_BANC, Vector2i(66, 140)], [IC_BOCAUX, Vector2i(186, 150)]],
		"chantier": [IB_CAISSES], "stock": [IC_POTION_ROUGE, IC_BOCAUX], "decor": [PUITS]},
	# Golden age
	"Papeterie": {"taille": Vector2i(192, 192), "mur": MUR_ENDUIT_BLANC, "toit": TOIT_VERT, "sol": SOL_LATTES,
		"icone": ICONE_PAPIER, "fenetre_d": FENETRE_GRANDE,
		"meubles": [[IB_CUVE, Vector2i(0, 4)], [IB_BAQUET_EAU, Vector2i(48, 4)], [IB_TABLE_LONGUE, Vector2i(22, 62)],
			[IC_PAPIERS, Vector2i(28, 50)], [IC_PAPIER, Vector2i(68, 52)], [IC_CAISSE_PAPIERS, Vector2i(96, 4)],
			[IB_SEAU, Vector2i(2, 112)], [IC_PARCHEMIN, Vector2i(52, 112)], [IB_CAISSE, Vector2i(96, 112)]],
		"chantier": [IB_PLANCHES], "stock": [IC_CAISSE_PAPIERS, IC_PAPIERS], "decor": [IB_SEAU]},
	"Cidrerie": {"taille": Vector2i(216, 216), "mur": MUR_BRIQUE_JAUNE, "toit": TOIT_VERT, "sol": SOL_LATTES,
		"icone": ICONE_POMME, "fenetre_d": FENETRE_FLEURS, "cour_gauche": true,
		"meubles": [[IC_PANIER_POMMES, Vector2i(4, 62)], [IC_TONNEAU_GRAND, Vector2i(0, 4)], [IC_TONNEAU_GRAND, Vector2i(48, 4)],
			[IB_CAISSE_POMMES, Vector2i(52, 62)], [IC_TONNEAU_ROBINET, Vector2i(116, 4)], [IB_TABLE, Vector2i(112, 70)],
			[IC_CHOPES, Vector2i(112, 58)], [IB_TONNEAU, Vector2i(4, 124)], [IC_PANIER_POMMES, Vector2i(60, 128)],
			[IB_TONNEAU, Vector2i(116, 128)]],
		"chantier": [IB_CAISSE_POMMES], "stock": [IC_TONNEAU_GRAND, IB_TONNEAU], "decor": [ARBRE]},
	"Bijouterie": {"taille": Vector2i(240, 192), "mur": MUR_ENDUIT_BLANC, "toit": TOIT_MULTICOLORE, "sol": SOL_PARQUET,
		"icone": ICONE_DIAMANT, "fenetre_g": FENETRE_FLEURS, "fenetre_d": FENETRE_GRANDE,
		"meubles": [[IC_VITRINE, Vector2i(0, 4)], [IB_TABLE_ROUGE, Vector2i(60, 66)], [IC_BUSTE_COLLIER, Vector2i(48, 4)],
			[IC_ECRINS, Vector2i(60, 54)], [IB_MIROIR, Vector2i(96, -20)], [IC_COFFRE_BIJOUX, Vector2i(144, 4)],
			[IC_COURONNE, Vector2i(120, 64)], [IC_LINGOTS_OR, Vector2i(8, 112)], [IB_TABOURET, Vector2i(70, 114)],
			[IC_COFFRE_OR, Vector2i(144, 112)]],
		"chantier": [IB_CAISSES], "stock": [IC_COFFRE_BIJOUX, IC_ECRINS], "decor": [IB_JARRE]},
	"Arsenal": {"taille": Vector2i(240, 240), "mur": MUR_BRIQUE, "toit": TOIT_ARDOISE, "sol": SOL_PAVE,
		"icone": ICONE_BOMBE, "fenetre_g": FENETRE_PETITE, "fenetre_d": FENETRE_PETITE,
		"meubles": [[IB_TONNEAU, Vector2i(0, 4)], [IB_TONNEAU, Vector2i(40, 4)], [BOMBE, Vector2i(96, 4)],
			[BOULET, Vector2i(144, 4)], [IB_TABLE_LONGUE, Vector2i(48, 72)], [IC_LANCES, Vector2i(48, 60)],
			[IC_ENCLUME, Vector2i(0, 72)], [IB_CAISSES, Vector2i(144, 72)], [IC_BOUCLIER, Vector2i(8, 132)],
			[BOMBE, Vector2i(82, 136)], [IB_CAISSE, Vector2i(148, 132)]],
		"chantier": [IB_CAISSES], "stock": [BOMBE, IB_CAISSES], "decor": [BOULET]},
	"Atelier tectonique": {"taille": Vector2i(336, 288), "mur": MUR_BLOCS, "toit": TOIT_GRIS, "sol": SOL_DALLES,
		"icone": ICONE_PIOCHE, "murs": 5, "fenetre_g": FENETRE_GRANDE, "fenetre_d": FENETRE_GRANDE,
		"meubles": [[C_ROCHERS, Vector2i(0, 4)], [IB_ROCHERS, Vector2i(48, 4)], [IC_STATUE_CHEVALIER, Vector2i(120, -20)],
			[IC_ENCLUME, Vector2i(192, 10)], [IC_OUTILS, Vector2i(240, 10)], [IB_TABLE_LONGUE, Vector2i(60, 96)],
			[IB_ROCHERS_BRUNS, Vector2i(200, 92)], [C_COLONNE_BRISEE, Vector2i(4, 96)], [IB_CAISSES, Vector2i(240, 96)],
			[IC_STATUE_CHEVALIER, Vector2i(120, 130)], [IB_ROCHERS, Vector2i(30, 170)], [IB_CAISSE, Vector2i(200, 176)]],
		"chantier": [IB_ROCHERS], "stock": [C_STATUE_CHEVALIER, IB_ROCHERS], "decor": [C_ROCHERS]},
	"Guilde du chaos": {"taille": Vector2i(384, 240), "mur": MUR_PIERRE_SOMBRE, "toit": TOIT_ARDOISE, "sol": SOL_DALLES,
		"fenetre_g": FENETRE_ARC, "fenetre_d": FENETRE_ARC,
		"meubles": [[IB_TRONE_NOIR, Vector2i(144, -20)], [IC_STATUE_DRAGON, Vector2i(0, -20)], [IC_PENTACLE, Vector2i(144, 92)],
			[IB_MIROIR_CRANE, Vector2i(240, -20)], [C_BANNIERE, Vector2i(96, -20)], [IC_ARMURE_VIOLETTE, Vector2i(288, 4)],
			[C_CRANE, Vector2i(60, 100)], [IC_GRIMOIRE, Vector2i(250, 100)], [C_SQUELETTE, Vector2i(20, 150)],
			[IB_TABLE_VIOLETTE, Vector2i(200, 150)], [IC_STATUE_SOMBRE, Vector2i(288, 110)]],
		"chantier": [IB_CAISSES], "stock": [IC_ARMURE_VIOLETTE, IC_GRIMOIRE], "decor": [C_STATUE_DEMONE]},
	"Guilde de l'ordre": {"taille": Vector2i(384, 240), "mur": MUR_PIERRE_BLANCHE, "toit": TOIT_OR, "sol": SOL_DAMIER,
		"fenetre_g": B_VITRAIL, "fenetre_d": B_VITRAIL,
		"meubles": [[IC_STATUE_ANGE_OR, Vector2i(0, -20)], [IB_TRONE_PIERRE, Vector2i(144, -20)], [IC_STATUE_ANGE_OR, Vector2i(288, -20)],
			[C_BANNIERE_BLEUE, Vector2i(96, -20)], [C_BANNIERE_BLEUE, Vector2i(192, -20)], [IC_ARMURE_ORNEE, Vector2i(240, 4)],
			[IB_TABLE_LONGUE, Vector2i(120, 104)], [IC_LIVRE_OUVERT, Vector2i(140, 92)], [IC_EPEES, Vector2i(48, 60)],
			[IC_ARMURE, Vector2i(20, 140)], [IC_BOUCLIER, Vector2i(288, 140)]],
		"chantier": [IB_CAISSES], "stock": [IC_ARMURE_ORNEE, IC_EPEES], "decor": [C_STATUE_PRIERE]},
	"Laboratoire d'elixirs": {"taille": Vector2i(240, 240), "mur": MUR_PIERRE_MAUVE, "toit": TOIT_VERT, "sol": SOL_BRIQUES,
		"icone": ICONE_FLACON, "fenetre_g": FENETRE_VOLETS, "fenetre_d": FENETRE_VOLETS,
		"meubles": [[IB_ETAGERE_POTIONS, Vector2i(0, -20)], [IC_MARMITE, Vector2i(96, 8)], [IB_ETAGERE_BOUTEILLES, Vector2i(48, 4)],
			[IB_TABLE_LONGUE, Vector2i(48, 84)], [IC_POTION_VERTE, Vector2i(56, 72)], [IC_POTION_VIOLETTE, Vector2i(92, 72)],
			[IB_ETAGERE_POTIONS, Vector2i(144, -20)], [IC_BOCAUX, Vector2i(0, 92)], [IC_CAISSE_POTIONS, Vector2i(150, 100)],
			[IC_POTION_ROUGE, Vector2i(20, 150)], [IB_TABOURET, Vector2i(90, 144)]],
		"chantier": [IB_CAISSES], "stock": [IC_POTION_VERTE, IC_CAISSE_POTIONS], "decor": [IB_JARRE]},
	# Imperial era
	"Forge imperiale": {"taille": Vector2i(192, 240), "mur": MUR_BLOCS, "toit": TOIT_OR, "sol": SOL_DALLES,
		"enseigne": ENS_EPEE, "fenetre_d": FENETRE_GRANDE,
		"meubles": [[IB_FOUR, Vector2i(0, -20)], [IC_ENCLUME_EPEE, Vector2i(48, 74)], [IC_LINGOTS_OR, Vector2i(48, 4)],
			[IC_BAC_EAU, Vector2i(96, 4)], [IC_CHARBON, Vector2i(96, 64)], [IC_PANOPLIE_EPEES, Vector2i(2, 92)],
			[IC_EPEES, Vector2i(50, 124)], [IB_BLASON, Vector2i(96, 118)], [IC_ENCLUME, Vector2i(52, 166)]],
		"chantier": [IC_LINGOTS_OR], "stock": [IC_PANOPLIE_EPEES, IC_EPEES_CROISEES], "decor": [SEAU_EAU]},
	"Armurerie imperiale": {"taille": Vector2i(216, 192), "mur": MUR_PIERRE_BLANCHE, "toit": TOIT_OR, "sol": SOL_DAMIER,
		"enseigne": ENS_ARMURE, "fenetre_d": FENETRE_GRANDE,
		"meubles": [[IC_ARMURE_OR, Vector2i(0, 2)], [IC_ARMURE_ORNEE, Vector2i(48, 2)], [IB_BANNIERE_ROUGE, Vector2i(96, -20)],
			[IB_TABLE_LONGUE, Vector2i(14, 66)], [IC_CASQUE_OR, Vector2i(24, 54)], [IB_BLASON, Vector2i(116, 4)],
			[IC_BOUCLIER_ROUGE, Vector2i(116, 60)], [IC_HEAUME, Vector2i(62, 54)], [IC_ARMURE_OR, Vector2i(2, 112)],
			[IB_CAISSE, Vector2i(112, 112)]],
		"chantier": [IB_CAISSES], "stock": [IC_ARMURE_OR, IB_BLASON], "decor": [IB_TONNEAU]},
	"Caserne": {"taille": Vector2i(144, 288), "mur": MUR_BRIQUE_JAUNE, "toit": TOIT_TUILES, "sol": SOL_LATTES,
		"sans_cour": true, "sans_stock": true, "murs": 7, "sans_fenetres": true, "enseigne": ENS_BOUCLIER,
		"meubles": [[IB_LIT, Vector2i(0, -20)], [IB_LIT_2, Vector2i(48, -20)], [IB_PAILLASSE, Vector2i(96, -20)],
			[IC_RATELIER_EPEES, Vector2i(2, 92)], [IC_ARMURE, Vector2i(48, 92)], [IC_PANOPLIE_LANCES, Vector2i(94, 70)],
			[IB_TABLE, Vector2i(46, 150)], [IB_TABOURET, Vector2i(4, 160)], [IC_BOUCLIER, Vector2i(94, 170)],
			[IB_CAISSE, Vector2i(48, 204)]],
		"exterieur": [[FENETRE_PETITE, Vector2i(12, 118)], [FENETRE_PETITE, Vector2i(84, 118)],
			[IB_BLASON, Vector2i(2, 228)], [IB_BLASON, Vector2i(94, 228)]]},
}

static var _feuilles: Dictionary = {}
static var _essaye: bool = false
static var _cache: Dictionary = {}
const TAILLES_GARDEES: int = 4      # sizes kept per stage
const TACHES_MAX: int = 4           # sizes being made at once, on worker threads
const ACCENTUATION: float = 0.5
const EPAISSEUR_NEIGE: int = 5        # px of the drawings (3 to a world pixel)
static var _feuilles_neige: Dictionary = {}   # the sheets with snow on the roofs and the greenery
static var _taches: Array[_Mise] = []
static var _image_relevee: int = -1  # frame the finished ones were last collected


## One size of a stage, made on a worker thread (a few ms each: made on the
## main thread they stuttered the zoom)
class _Mise extends RefCounted:
	var base: Image
	var taille: Vector2i    # pixels of the image
	var emprise: Vector2i   # world pixels it covers
	var tailles: Dictionary # the stage's sizes, where it goes
	var img: Image
	var tache: int = -1


## On a worker thread
static func _faire(mise: _Mise) -> void:
	var img: Image = mise.base.duplicate()
	img.resize(mise.taille.x, mise.taille.y, Image.INTERPOLATE_LANCZOS)
	_accentuer(img, ACCENTUATION)
	mise.img = img


## The texture of a building's stage (the classic sheet's row `e`), sharp
## at `densite` screen pixels per world pixel, or null without a design or
## without the MZ sheets. It measures the footprint (w x h) whatever its
## resolution, and is a texture of its own (sharing a sheet, smooth
## filtering bled a line of the row above into each stage).
##
## Its pixels are exactly the size it takes on screen: shrunk once with
## Lanczos, then lightly sharpened, and drawn 1:1 at a whole-pixel position
## (the renderer aligns it). Mipmaps, or a prepared size the GPU shrinks a
## little more, blurred the RPG Maker pixel art. A new size is made on a
## worker thread; for those few frames the closest one already made (or the
## full drawing) stands in. Only the last few sizes are kept.
static func etape(nom: String, w: int, h: int, lignes: int, e: int, densite: float, neige: bool = false) -> Texture2D:
	var entree: Dictionary = _entree(nom, w, h, lignes, neige)
	if entree.is_empty():
		return null
	_relever_taches()
	e = clampi(e, 0, entree.images.size() - 1)
	var base: Image = entree.images[e]
	# the width it takes on screen, at most the drawing's own (closer in, the
	# GPU enlarges the full drawing)
	var lw: int = clampi(roundi(maxf(densite, 0.25) * float(w)), 1, base.get_width())
	var tailles: Dictionary = entree.tailles[e]
	var image_actuelle: int = Engine.get_process_frames()
	if not tailles.has(lw):
		if lw < base.get_width():
			_demander(base, Vector2i(lw, maxi(1, roundi(float(lw) * float(h) / float(w)))), Vector2i(w, h), tailles)
			if not tailles.is_empty():
				var proche: int = -1
				for t in tailles:
					if proche < 0 or absi(int(t) - lw) < absi(proche - lw):
						proche = int(t)
				lw = proche
			else:
				lw = base.get_width()
		if not tailles.has(lw):
			_ranger(tailles, base, Vector2i(w, h))   # the full drawing
	tailles[lw].vu = image_actuelle
	return tailles[lw].tex


## The drawings of every stage, made once: {} without a design or the sheets
static func _entree(nom: String, w: int, h: int, lignes: int, neige: bool = false) -> Dictionary:
	if not DESSINS.has(nom) or w <= 0 or h <= 0 or lignes <= 0:
		return {}
	var cle: String = "%s %dx%d %d%s" % [nom, w, h, lignes, " neige" if neige else ""]
	if _cache.has(cle):
		return _cache[cle]
	if not _charger():
		return {}
	var images: Array = []
	var tailles: Array = []
	var feuilles_ete: Dictionary = _feuilles
	if neige:
		if _feuilles_neige.is_empty():
			_feuilles_neige = _feuilles.duplicate()
			_feuilles_neige["Outside_A3"] = NeigeBatiments.toits(_feuilles["Outside_A3"])
			for f in ["Outside_A2", "Outside_B"]:
				_feuilles_neige[f] = NeigeBatiments.verdure(_feuilles[f])
		_feuilles = _feuilles_neige
	var releves: Array = []
	for i in range(lignes):
		_releve = {"fenetres": [], "facade": {}}
		var img: Image = _dessiner(DESSINS[nom], i, lignes)
		_releve["vitres"] = _vitres(img, _releve["fenetres"]) if i >= lignes - 2 and not neige else null
		_releve["taille"] = img.get_size()
		releves.append(_releve)
		if neige:
			NeigeBatiments.coiffer(img, EPAISSEUR_NEIGE)
		var ph: int = roundi(float(img.get_width()) * float(h) / float(w))
		if img.get_height() != ph:
			img.resize(img.get_width(), ph, Image.INTERPOLATE_LANCZOS)
		images.append(img)
		tailles.append({})
	_feuilles = feuilles_ete
	_cache[cle] = {"images": images, "tailles": tailles, "releves": releves}
	return _cache[cle]


## What the drawing of a finished stage says to the lights (LumieresRendu), so
## that they always sit where the walls and windows really are:
## {"taille": the canvas, "facade": see _boutique, "vitres": the panes alone,
## as they shine when somebody is in}, or {} without a design
static func releve(nom: String, w: int, h: int, lignes: int, e: int) -> Dictionary:
	var entree: Dictionary = _entree(nom, w, h, lignes)
	return {} if entree.is_empty() else entree.releves[clampi(e, 0, lignes - 1)]


static var _releve: Dictionary = {"fenetres": [], "facade": {}}

## The panes of the windows [source, position] put on `img`: black ones turn to
## candle light, stained glass keeps its colours. What stands before them hides them.
static func _vitres(img: Image, fenetres: Array) -> Image:
	if fenetres.is_empty():
		return null
	var b: Image = _feuilles["Outside_B"]
	var out := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for f in fenetres:
		var src: Rect2i = f[0]
		var vitrail: bool = src == B_VITRAIL[1]
		for y in range(src.size.y):
			for x in range(src.size.x):
				var p: Vector2i = Vector2i(f[1]) + Vector2i(x, y)
				if p.x < 0 or p.y < 0 or p.x >= img.get_width() or p.y >= img.get_height():
					continue
				var c: Color = b.get_pixel(src.position.x + x, src.position.y + y)
				if c.a < 0.99 or not img.get_pixelv(p).is_equal_approx(c):
					continue
				if vitrail:
					if c.s > 0.25 and c.v > 0.5:
						out.set_pixelv(p, c)
				elif c.v < 0.09:
					out.set_pixelv(p, Color(1.0, 0.86, 0.50).lerp(Color(1.0, 0.60, 0.22), float(y) / src.size.y))
	return out


## Draws every building of the game ahead, on the loading thread: the first
## one of a type to come into view stopped the game for up to 50 ms
static func preparer(avec_neige: bool = false) -> void:
	for bd in GameDB.buildings:
		if int(bd.get("anim_frames", 1)) <= 1:
			for neige in ([false, true] if avec_neige else [false]):
				_entree(str(bd.get("image", "")), int(bd.get("width", 64)), int(bd.get("height", 64)), int(bd.get("build_stages", 5)) + 1, neige)


## At most one size per stage under way: while the zoom glides, the sizes it
## only passes through are skipped
static func _demander(base: Image, taille: Vector2i, emprise: Vector2i, tailles: Dictionary) -> void:
	if _taches.size() >= TACHES_MAX:
		return
	for m in _taches:
		if is_same(m.tailles, tailles):
			return
	var mise := _Mise.new()
	mise.base = base
	mise.taille = taille
	mise.emprise = emprise
	mise.tailles = tailles
	mise.tache = WorkerThreadPool.add_task(_faire.bind(mise), true, "Image de batiment")
	_taches.append(mise)


## Once per frame: the finished sizes become textures
static func _relever_taches() -> void:
	if _taches.is_empty() or Engine.get_process_frames() == _image_relevee:
		return
	_image_relevee = Engine.get_process_frames()
	for k in range(_taches.size() - 1, -1, -1):
		var mise: _Mise = _taches[k]
		if WorkerThreadPool.is_task_completed(mise.tache):
			WorkerThreadPool.wait_for_task_completion(mise.tache)
			_taches.remove_at(k)
			_ranger(mise.tailles, mise.img, mise.emprise)


static func _ranger(tailles: Dictionary, img: Image, emprise: Vector2i) -> void:
	var img_tex := ImageTexture.create_from_image(img)
	img_tex.set_size_override(emprise)
	var tex := CanvasTexture.new()
	tex.diffuse_texture = img_tex
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tailles[img.get_width()] = {"tex": tex, "vu": Engine.get_process_frames()}
	# keep the sizes seen last
	while tailles.size() > TAILLES_GARDEES:
		var vieille: int = -1
		for t in tailles:
			if vieille < 0 or int(tailles[t].vu) < int(tailles[vieille].vu):
				vieille = int(t)
		tailles.erase(vieille)


## Unsharp mask: each pixel pushed away from a blurred copy of the image by
## `force` (shrinking pixel art softens its 1-pixel details). Alpha untouched.
static func _accentuer(img: Image, force: float) -> void:
	var lw: int = img.get_width()
	var lh: int = img.get_height()
	if lw < 4 or lh < 4:
		return
	var flou: Image = img.duplicate()
	flou.resize(maxi(1, lw / 2), maxi(1, lh / 2), Image.INTERPOLATE_BILINEAR)
	flou.resize(lw, lh, Image.INTERPOLATE_BILINEAR)
	var a: PackedByteArray = img.get_data()
	var b: PackedByteArray = flou.get_data()
	var i: int = 0
	var n: int = a.size()
	while i < n:
		if a[i + 3] != 0:
			for k in range(3):
				a[i + k] = clampi(roundi(a[i + k] + (a[i + k] - b[i + k]) * force), 0, 255)
		i += 4
	img.set_data(lw, lh, false, Image.FORMAT_RGBA8, a)


static func _dessiner(dessin: Variant, e: int, n: int) -> Image:
	if dessin is Dictionary:
		return _boutique(e, n, dessin)
	match str(dessin):
		"_ferme_ble":
			return _ferme(e, n, TOIT_TUILES, Color.WHITE)
		"_ferme_orge":   # paler, greener grain under a slate roof
			return _ferme(e, n, TOIT_ARDOISE, Color(0.9, 1.0, 0.72))
		"_elevage":
			return _elevage(e, n)
		"_bergerie":
			return _bergerie(e, n)
		"_palais":
			return _palais(e, n)
		"_ecurie":
			return _ecurie(e, n)
		"_carriere":
			return _carriere(e, n)
		"_tour":
			return _tour(e, n)
		"_tour_torche":
			return _tour_torche(e, n)
		"_phare":
			return _phare(e, n)
		"_marche":
			return _marche(e, n)
		"_qg":
			return _qg(e, n)
		"_nid":
			return _nid(e, n)
		_:
			return _scierie(e, n)


static func _image(chemin: String) -> Image:
	var img: Image = (load(chemin) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


static func _charger() -> bool:
	if not _essaye:
		_essaye = true
		for f in FEUILLES:
			if not ResourceLoader.exists(DOSSIER + f + ".png"):
				_feuilles.clear()
				return false
			_feuilles[f] = _image(DOSSIER + f + ".png")
		_feuilles["Enclos"] = _image(ENCLOS)
		_feuilles["Vache"] = _image(VACHE)
	return not _feuilles.is_empty()


## Building progress t in (0, 1) of a construction row (the finished rows
## are 1): row e of `fini` construction rows
static func _t(e: int, fini: int) -> float:
	if e >= fini:
		return 1.0
	return float(e + 1) / float(fini + 1)


## Of `n` things that come in over [debut, fin] of the progress, how many by t
static func _parmi(t: float, debut: float, fin: float, n: int) -> int:
	return roundi(clampf((t - debut) / maxf(0.001, fin - debut), 0.0, 1.0) * float(n))


## Sawmill, 4x4 tiles: the house on the right three columns (roof over a
## plank wall) is fitted out first (boards, logs, tools), then walled and
## roofed; the tree to fell in the yard, then its stump and the cut wood.
static func _scierie(e: int, n: int) -> Image:
	var c := Image.create(4 * T, 4 * T, false, Image.FORMAT_RGBA8)
	var fini: int = n - 2
	var t: float = _t(e, fini)
	var maison := Rect2i(T, 0, 3 * T, 4 * T)
	_plancher(c, SOL_LATTES, Rect2i(maison.position + Vector2i(0, Q), maison.size - Vector2i(0, Q)))
	_meubles(c, maison.position, [[IB_PLANCHES, Vector2i(2, 28)], [IC_OUTILS, Vector2i(50, 28)], [IB_PLANCHES, Vector2i(96, 28)],
		[RONDIN, Vector2i(10, 86)], [IB_CAISSES, Vector2i(90, 86)], [BUCHES, Vector2i(50, 132)]], _parmi(t, 0.0, 0.45, 6))
	_chantier(c, maison, 4, 4, MUR_PLANCHES, TOIT_BARDEAUX, t)
	if e >= fini:
		_tuile(c, PORTE_BOIS, Vector2i(T + 6, 4 * T - 50))
		_tuile(c, FENETRE_PETITE, Vector2i(3 * T - 6, 4 * T - 82))
	if e < fini:
		_tuile(c, ARBRE, Vector2i(0, T))
	else:
		_tuile(c, SOUCHE, Vector2i(0, 2 * T - 4))
	if e > fini:
		_tuile(c, RONDIN, Vector2i(-4, 2 * T + 30))
		_tuile(c, BUCHES, Vector2i(2, 3 * T))
	return c


## Farm, 5x5 tiles: the field on the left is tilled from the start (sown,
## then grain when in stock, fenced once finished); the farmhouse on the
## right gets its sacks and barrel first, then its walls and roof.
static func _ferme(e: int, n: int, toit: Vector2i, teinte_grain: Color) -> Image:
	var c := Image.create(5 * T, 5 * T, false, Image.FORMAT_RGBA8)
	var fini: int = n - 2
	var t: float = _t(e, fini)
	_sol(c, Rect2i(0, 1, 3, 4))
	var maison := Rect2i(3 * T, T, 2 * T, 4 * T)
	_plancher(c, SOL_LATTES, Rect2i(maison.position + Vector2i(0, Q), maison.size - Vector2i(0, Q)))
	_meubles(c, maison.position, [[IB_SACS, Vector2i(0, 28)], [IB_TONNEAU, Vector2i(48, 30)], [IB_SAC_FARINE, Vector2i(2, 84)],
		[IB_CAISSE, Vector2i(48, 88)]], _parmi(t, 0.0, 0.45, 4))
	_chantier(c, maison, 4, 4, MUR_CREPI, toit, t)
	# the field: sown furrow by furrow while the farm is built, ripe grain
	# once it is finished; in stock, the front row is reaped into sheaves
	for y in range(3):
		for x in range(2):
			var pos := Vector2i(Q + x * T, T + Q + y * T)
			if e > fini and y == 2:
				_tuile(c, SEMIS, pos, teinte_grain)
				_tuile(c, FOIN, pos + Vector2i(0, 2), teinte_grain)
			elif e >= fini:
				_tuile(c, BLE, pos, teinte_grain)
			elif (x + y * 2) < _parmi(t, 0.0, 1.0, 6):
				_tuile(c, SEMIS, pos, teinte_grain)
	if e >= fini:
		_tuile(c, PORTE_BOIS, Vector2i(3 * T + 2, 5 * T - 50))
		_tuile(c, FENETRE_PETITE, Vector2i(4 * T - 2, 5 * T - 82))
		_enclos(c, Vector2i(0, T), Vector2i(3, 4))
	return c


## The walls and roof of a house over `r` (pixels) as it is built: the
## frame round the room, the front wall rising, then the roof from the
## front back; finished (t = 1) it is whole. `toit`, `murs`: quarters high.
static func _chantier(c: Image, r: Rect2i, toit: int, murs: int, bloc_mur: Vector2i, bloc_toit: Vector2i, t: float) -> void:
	var l: int = r.size.x / Q
	var mq: int = _parmi(t, 0.35, 0.75, murs)
	var tq: int = 0 if t < 1.0 else toit
	if t < 1.0:
		tq = _parmi(t, 0.6, 1.0, toit)
	if t >= 0.4 and tq < toit:
		# the frame: the back wall and both side walls, a quarter thick
		_bloc_a3_px(c, bloc_mur, r.position, Vector2i(l, 1))
		_bloc_a3_px(c, bloc_mur, r.position, Vector2i(1, toit + murs))
		_bloc_a3_px(c, bloc_mur, r.position + Vector2i(r.size.x - Q, 0), Vector2i(1, toit + murs))
	_bloc_a3_px(c, bloc_mur, r.position + Vector2i(0, (toit + murs - mq) * Q), Vector2i(l, mq))
	_bloc_a3_px(c, bloc_toit, r.position + Vector2i(0, (toit - tq) * Q), Vector2i(l, tq))


## The first `nombre` furnishings, [object, offset], from `origine`, cut
## to `dans` (a tall cupboard stays inside the house)
static func _meubles(c: Image, origine: Vector2i, liste: Array, nombre: int, dans: Rect2i = Rect2i()) -> void:
	for i in range(mini(nombre, liste.size())):
		_objet(c, liste[i][0], origine + Vector2i(liste[i][1]), dans)


## An object's height and width in pixels
static func _hauteur(obj: Variant) -> int:
	return (obj as Rect2i).size.y if obj is Rect2i else (obj[1] as Rect2i).size.y


static func _largeur(obj: Variant) -> int:
	return (obj as Rect2i).size.x if obj is Rect2i else (obj[1] as Rect2i).size.x


## An object: a Rect2i of Outside_B, or [sheet, Rect2i]
static func _objet(c: Image, obj: Variant, pos: Vector2i, dans: Rect2i = Rect2i()) -> void:
	var feuille: String = "Outside_B" if obj is Rect2i else str(obj[0])
	var src: Rect2i = obj if obj is Rect2i else obj[1]
	if dans.has_area():
		var vu: Rect2i = Rect2i(pos, src.size).intersection(dans)
		if not vu.has_area():
			return
		src = Rect2i(src.position + vu.position - pos, vu.size)
		pos = vu.position
	_tuile(c, src, pos, Color.WHITE, feuille)


## An A2 floor (its autotile's plain middle repeated) over `r` (pixels)
static func _plancher(c: Image, bloc: Vector2i, r: Rect2i, feuille: String = "Inside_A2") -> void:
	var a2: Image = _feuilles[feuille]
	bloc += Vector2i(Q, 3 * Q)   # the autotile's middle: plain floor
	for y in range(r.position.y, r.end.y, T):
		for x in range(r.position.x, r.end.x, T):
			var w: int = mini(T, r.end.x - x)
			var h: int = mini(T, r.end.y - y)
			c.blit_rect(a2, Rect2i(bloc, Vector2i(w, h)), Vector2i(x, y))


## A blank sign with an IconSet symbol burnt into it (its white glyph, dark)
static func _enseigne_icone(c: Image, icone: Rect2i, pos: Vector2i) -> void:
	_tuile(c, ENS_VIDE, pos)
	_glyphe(c, icone, pos + Vector2i(13, 7), Color(0.24, 0.13, 0.05), 22)


## An IconSet symbol's white glyph alone, in `couleur`, `cote` pixels wide;
## its light shades keep a little relief
static func _glyphe(c: Image, icone: Rect2i, pos: Vector2i, couleur: Color, cote: int) -> void:
	var g: Image = _feuilles["IconSet"].get_region(icone)
	for y in range(g.get_height()):
		for x in range(g.get_width()):
			var p: Color = g.get_pixel(x, y)
			var blanc: float = minf(p.r, minf(p.g, p.b))
			if blanc > 0.72 and p.a > 0.5:
				var k: float = lerpf(0.75, 1.0, clampf((blanc - 0.72) / 0.28, 0.0, 1.0))
				g.set_pixel(x, y, Color(couleur.r * k, couleur.g * k, couleur.b * k, clampf((blanc - 0.72) / 0.2, 0.0, 1.0)))
			else:
				g.set_pixel(x, y, Color(0, 0, 0, 0))
	g.resize(cote, cote, Image.INTERPOLATE_LANCZOS)
	c.blend_rect(g, Rect2i(0, 0, cote, cote), pos)


## A shop or workshop from its description: a house on the canvas's width
## less a yard of one tile (right, or left with "cour_gauche"), a roof down to
## two tiles above the ground over a two-tile wall. Built from the inside:
## its floor and trade furnishings come in, then the walls and the roof;
## door, windows and sign once finished; the yard holds the material while
## it is built, its "decor" once finished and its goods when it has some.
static func _boutique(e: int, n: int, d: Dictionary) -> Image:
	var taille: Vector2i = d.taille
	var c := Image.create(taille.x, taille.y, false, Image.FORMAT_RGBA8)
	var fini: int = n - 1 if d.get("sans_stock", false) else n - 2
	var t: float = _t(e, fini)
	var gauche: bool = bool(d.get("cour_gauche", false))
	var sans_cour: bool = bool(d.get("sans_cour", false))
	var x0: int = 0 if sans_cour or not gauche else T
	var largeur: int = taille.x if sans_cour else taille.x - T
	var bas: int = taille.y - int(d.get("devant", 0))
	var porte: Variant = d.get("porte", PORTE_BOIS)
	var fg: Variant = d.get("fenetre_g", FENETRE_PETITE)
	var fd: Variant = d.get("fenetre_d", FENETRE_PETITE)
	# walls high enough for the door and its sign, and a window with a margin
	# above and below it
	var murs: int = maxi(int(d.get("murs", 4)), _murs_pour(d, porte, fg, fd))
	var toit: int = (bas - murs * Q - int(d.get("ciel", 1)) * Q) / Q   # some sky above
	var haut: int = bas - (toit + murs) * Q
	var cour_x: int = 0 if gauche else taille.x - T
	var maison := Rect2i(x0, haut, largeur, bas - haut)
	if t < 1.0:
		_plancher(c, d.sol, maison)
		if d.has("tapis"):   # tiles of the canvas
			var r: Rect2i = d.tapis
			var cellules: Dictionary = {}
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					cellules[Vector2i(x, y)] = true
			_autotuile(c, TAPIS_ROUGE, cellules, false, Vector2i.ZERO, "Inside_A2", false)
		var liste: Array = d.get("meubles", [])
		_meubles(c, maison.position, liste, maxi(1, _parmi(t, 0.0, 0.45, liste.size())), maison)
	_chantier(c, maison, toit, murs, d.mur, d.toit, t)
	var cour := func(item: Variant) -> Vector2i:   # an item standing in the yard
		return Vector2i(cour_x, bas - _hauteur(item) - 2)
	if e >= fini:
		# the front, by the painted part of each piece (MZ's windows and
		# doors have transparent margins): the door in the middle and a
		# window centred each side of it, between the corner post and the
		# door; where the wall is too narrow for two, the door and one
		# window side by side, centred together; else the door alone
		var pv: Rect2i = _visible(porte)
		var vg: Rect2i = _visible(fg)
		var vd: Rect2i = _visible(fd)
		var g0: int = x0 + Q
		var d1: int = x0 + largeur - Q
		var porte_x: int = x0 + largeur / 2 - pv.size.x / 2 - pv.position.x
		var fenetres: Array = []   # [object, x of its painted part]
		if not d.get("sans_fenetres", false):
			var pg: int = porte_x + pv.position.x - g0
			var pd: int = d1 - (porte_x + pv.end.x)
			if pg >= vg.size.x + 8 and pd >= vd.size.x + 8:
				fenetres = [[fg, g0 + (pg - vg.size.x) / 2], [fd, porte_x + pv.end.x + (pd - vd.size.x) / 2]]
			elif pv.size.x + 6 + vd.size.x <= d1 - g0 - 2:
				var debut: int = g0 + (d1 - g0 - (pv.size.x + 6 + vd.size.x)) / 2
				porte_x = debut - pv.position.x
				fenetres = [[fd, debut + pv.size.x + 6]]
		var porte_haut: int = bas - _hauteur(porte) - 2
		_objet(c, porte, Vector2i(porte_x, porte_haut))
		var mur_haut: int = bas - murs * Q
		for f in fenetres:
			var v: Rect2i = _visible(f[0])
			_objet(c, f[0], Vector2i(int(f[1]) - v.position.x, mur_haut + (murs * Q - v.size.y) / 2 - v.position.y - 2))
		var baies: Array = [Vector2i(porte_x + pv.position.x, porte_x + pv.end.x)]   # what the wall opens on, left to right
		for f in fenetres:
			baies.append(Vector2i(int(f[1]), int(f[1]) + _visible(f[0]).size.x))
		baies.sort()
		_releve["facade"] = {"gauche": x0, "droite": x0 + largeur, "mur": mur_haut, "bas": bas, "baies": baies,
			"porte": Vector2i(porte_x + pv.position.x, porte_x + pv.end.x), "cour": 1 if gauche else 0 if sans_cour else -1}
		var enseigne := Vector2i(porte_x + _largeur(porte) / 2 - Q, porte_haut - 42)
		if d.has("enseigne"):
			_tuile(c, d.enseigne, enseigne)
		elif d.has("icone"):
			_enseigne_icone(c, d.icone, enseigne)
		if d.get("clocher", false):
			# a belfry on the ridge, of the same stone and slate, its
			# gilt cross on the front
			var bx: int = x0 + largeur / 2 - Q
			_bloc_a3_px(c, d.mur, Vector2i(bx, haut - Q), Vector2i(2, 4))
			_bloc_a3_px(c, d.toit, Vector2i(bx, haut - 3 * Q), Vector2i(2, 2))
			_glyphe(c, ICONE_CROIX, Vector2i(bx + 8, haut + 6), OR, 32)
		if d.has("symbole"):   # gilt on the roof's ridge
			_glyphe(c, d.symbole, Vector2i(x0 + largeur / 2 - 18, haut - 30), OR, 36)
		for item in d.get("exterieur", []):
			_objet(c, item[0], Vector2i(x0, 0) + Vector2i(item[1]))
		if e == fini:
			for item in d.get("decor", []):
				_poser(c, item, cour)
	else:
		for item in d.get("chantier", []):
			_poser(c, item, cour)
	if e > fini:
		# the goods: in the yard, then before the house's far corner
		var stock: Array = d.get("stock", [])
		if stock.size() > 0:
			_poser(c, stock[0], cour)
		if stock.size() > 1:
			var coin_x: int = x0 + largeur - T - 2 if gauche else x0 + 2
			_poser(c, stock[1], func(item: Variant) -> Vector2i: return Vector2i(coin_x, bas - _hauteur(item) + 4))
	return c


## Wall quarters a shop's front needs: its door (and the sign above it),
## its tallest window with 12 px above and below
static func _murs_pour(d: Dictionary, porte: Variant, fg: Variant, fd: Variant) -> int:
	var px: int = _hauteur(porte) + 6
	if d.has("enseigne") or d.has("icone"):
		px += 42
	if not d.get("sans_fenetres", false):
		px = maxi(px, maxi(_visible(fg).size.y, _visible(fd).size.y) + 24)
	return ceili(float(px) / float(Q))


## The painted part of an object's frame (its transparent margins left out)
static var _visibles: Dictionary = {}
static func _visible(obj: Variant) -> Rect2i:
	var cle: String = str(obj)
	if not _visibles.has(cle):
		var feuille: String = "Outside_B" if obj is Rect2i else str(obj[0])
		var src: Rect2i = obj if obj is Rect2i else obj[1]
		var u: Rect2i = (_feuilles[feuille] as Image).get_region(src).get_used_rect()
		_visibles[cle] = u if u.has_area() else Rect2i(Vector2i.ZERO, src.size)
	return _visibles[cle]


## An item where it says ([object, position]), or where `defaut` puts it
static func _poser(c: Image, item: Variant, defaut: Callable) -> void:
	if item is Array and item.size() == 2 and item[1] is Vector2i:
		_objet(c, item[0], item[1])
	else:
		_objet(c, item, defaut.call(item))


## Livestock farm, 4x4 tiles: a log barn on the right (straw, hay and
## trough first), the pen on the left whose fence goes up post by post,
## its cows when in stock (our own sprites, whole pixels: MZ has none)
static func _elevage(e: int, n: int) -> Image:
	var c := Image.create(4 * T, 4 * T, false, Image.FORMAT_RGBA8)
	var fini: int = n - 2
	var t: float = _t(e, fini)
	_sol(c, Rect2i(0, 0, 2, 2), Vector2i(Q, 3 * Q))
	var grange := Rect2i(5 * Q, 2 * Q, 3 * Q, 6 * Q)
	_plancher(c, SOL_PAILLE, Rect2i(grange.position + Vector2i(0, Q), grange.size - Vector2i(0, Q)))
	_meubles(c, grange.position, [[FOIN, Vector2i(10, 26)], [IB_SAC, Vector2i(14, 80)]], _parmi(t, 0.0, 0.4, 2))
	_chantier(c, grange, 3, 3, MUR_RONDINS, TOIT_TUILES, t)
	if t >= 0.2:
		_tuile(c, SEAU_EAU, Vector2i(14, 64))
	if e >= fini:
		_tuile(c, PORTE_BOIS, Vector2i(5 * Q + 12, 4 * T - 50))
	_enclos(c, Vector2i(0, T), Vector2i(3, 3), _parmi(t, 0.0, 1.0, 8))
	if e >= fini:
		# one at the trough as soon as it is finished, a second facing out when
		# there are some to sell: in front of the far rails, behind the near ones
		_vache(c, VACHE_PROFIL, Vector2i(76, 130))
		if e > fini:
			_vache(c, VACHE_ROUSSE_FACE, Vector2i(92, 166))
		var cl := Image.create(3 * T, 4 * T, false, Image.FORMAT_RGBA8)
		_enclos(cl, Vector2i(0, T), Vector2i(3, 3), 8)
		c.blend_rect(cl, Rect2i(0, 3 * T - 6, 3 * T, T + 6), Vector2i(0, 3 * T - 6))
	return c


## Sheepfold, 6x6 tiles: a stone hut on the left (straw, hay first), the
## pasture's fence going up post by post, its rams (the game's sprite, whole
## pixels) and the dog once it runs
static func _bergerie(e: int, n: int) -> Image:
	var c := Image.create(6 * T, 6 * T, false, Image.FORMAT_RGBA8)
	var fini: int = n - 2
	var t: float = _t(e, fini)
	var hutte := Rect2i(0, T + Q, 2 * T, 8 * Q)
	_plancher(c, SOL_PAILLE, Rect2i(hutte.position + Vector2i(0, Q), hutte.size - Vector2i(0, Q)))
	_meubles(c, hutte.position, [[FOIN, Vector2i(4, 30)], [IB_SAC, Vector2i(48, 30)], [IB_SEAU, Vector2i(24, 100)]], _parmi(t, 0.0, 0.4, 3))
	_chantier(c, hutte, 4, 4, MUR_PIERRE_MAUVE, TOIT_ARDOISE, t)
	if t >= 0.2:
		_tuile(c, FOIN, Vector2i(2 * T + 18, 2 * T))
		_tuile(c, SEAU_EAU, Vector2i(2 * T + 18, 4 * T + 4))
	if e >= fini:
		_tuile(c, PORTE_BOIS, Vector2i(Q, 4 * T + Q - 50))
		_bete(c, BELIER_PROFIL, Vector2i(164, 106), true)
		if e > fini:
			_bete(c, BELIER_PROFIL, Vector2i(236, 122))
			_bete(c, BELIER_PROFIL, Vector2i(160, 204), true)
		_bete(c, BELIER_FACE, Vector2i(228, 206))
		_bete(c, CHIEN_PROFIL, Vector2i(194, 252))
	_enclos(c, Vector2i(2 * T, 0), Vector2i(4, 6), _parmi(t, 0.0, 1.0, 16))
	return c


## Palace, 10x10 tiles (160x160), all white stone under blue slate, gold
## only in its touches: a tall central keep (stained glass over the great
## gate, banners, arched windows), a wing each side with its arched window,
## a slender tower at each corner; before it a paved court, the red carpet
## between gold statues and lamp posts, trees and hedges at its corners.
static func _palais(e: int, n: int) -> Image:
	var W: int = 10 * T
	var H: int = 10 * T
	var c := Image.create(W, H, false, Image.FORMAT_RGBA8)
	# A factory with one stage: row 0 is drawn both while it is built and
	# once built with nothing in stock, so it is the finished palace; the
	# other row adds its treasure to the court.
	var tresor: bool = e >= 1
	var front: int = 13 * Q   # the facade's foot (312)
	var mur := MUR_PIERRE_BLANCHE
	var toit := TOIT_ARDOISE
	# [x, width, roof top, roof quarters] in quarters/pixels; walls down to the front
	var tours: Array = [[0, 2, Q, 3], [W - 2 * Q, 2, Q, 3]]
	var ailes: Array = [[2 * Q, 4, 4 * Q, 4], [W - 6 * Q, 4, 4 * Q, 4]]
	var donjon: Array = [6 * Q, 8, 0, 5]
	# the court: paving, the carpet up to the gate
	var paves: Dictionary = {}
	var tapis: Dictionary = {}
	for y in range(6, 10):
		for x in range(10):
			paves[Vector2i(x, y)] = true
		tapis[Vector2i(4, y)] = true
		tapis[Vector2i(5, y)] = true
	_autotuile(c, PAVES, paves, false, Vector2i(0, Q), "Outside_A2", false)
	_autotuile(c, TAPIS_ROUGE, tapis, false, Vector2i(0, Q), "Inside_A2", false)
	# back to front: keep, wings, towers (each roof over its walls)
	for p in [donjon] + ailes + tours:
		var x: int = int(p[0])
		var l: int = int(p[1])
		var haut: int = int(p[2])
		var tq: int = int(p[3])
		var mq: int = (front - haut) / Q - tq
		_bloc_a3_px(c, mur, Vector2i(x, haut + tq * Q), Vector2i(l, mq))
		_bloc_a3_px(c, toit, Vector2i(x, haut), Vector2i(l, tq))
		if p == donjon:
			# the gate under its stained glass, banners and arched windows
			var cx: int = x + l * Q / 2
			_tuile(c, PORTE_ARC, Vector2i(cx - Q, front - 62))
			_objet(c, B_VITRAIL, Vector2i(cx - Q, haut + tq * Q + 12))
			_objet(c, C_BANNIERE, Vector2i(x + Q, haut + tq * Q + 6))
			_objet(c, C_BANNIERE, Vector2i(x + l * Q - Q - T, haut + tq * Q + 6))
			_tuile(c, FENETRE_ARC, Vector2i(x + Q, front - 66))
			_tuile(c, FENETRE_ARC, Vector2i(x + l * Q - Q - T, front - 66))
		elif l >= 4:
			_tuile(c, FENETRE_ARC, Vector2i(x + l * Q / 2 - Q, haut + tq * Q + (mq * Q - 60) / 2))
		else:
			# a tower: its banner, a window under it
			_objet(c, C_BANNIERE, Vector2i(x, haut + tq * Q + 8))
			_tuile(c, FENETRE_PETITE, Vector2i(x, front - 70))
	# the court's finery
	_objet(c, C_STATUE_OR, Vector2i(3 * T, front + 12))
	_objet(c, C_STATUE_OR, Vector2i(6 * T, front + 12))
	_tuile(c, LAMPADAIRE, Vector2i(2 * T - 6, H - 150))
	_tuile(c, LAMPADAIRE, Vector2i(7 * T + 6, H - 150))
	_tuile(c, ARBRE, Vector2i(2, H - 100))
	_tuile(c, ARBRE, Vector2i(W - T - 2, H - 100))
	_tuile(c, BUISSON, Vector2i(T + 4, H - T - 4))
	_tuile(c, BUISSON, Vector2i(W - 2 * T - 4, H - T - 4))
	if tresor:
		_objet(c, IC_COFFRE_OR, Vector2i(3 * T - 6, H - T - 6))
		_objet(c, IC_LINGOTS_OR, Vector2i(6 * T + 6, H - T - 6))
	return c


## Stable, 6x4 tiles: a plank barn on the left (straw, hay, oats and the
## trough first, then its walls and roof), the paddock on the right whose
## fence goes up post by post; its horses when it has some to sell.
static func _ecurie(e: int, n: int) -> Image:
	var c := Image.create(6 * T, 4 * T, false, Image.FORMAT_RGBA8)
	var fini: int = n - 2
	var t: float = _t(e, fini)
	_sol(c, Rect2i(3, 0, 3, 4), Vector2i(Q, Q))
	var grange := Rect2i(0, Q, 3 * T, 7 * Q)
	_plancher(c, SOL_PAILLE, Rect2i(grange.position + Vector2i(0, Q), grange.size - Vector2i(0, Q)))
	_meubles(c, grange.position, [[FOIN, Vector2i(4, 26)], [SEAU_EAU, Vector2i(52, 30)], [IB_SACS, Vector2i(96, 26)],
		[IB_SAC_FARINE, Vector2i(6, 92)], [FOIN, Vector2i(96, 96)], [IB_SEAU, Vector2i(54, 112)]], _parmi(t, 0.0, 0.45, 6), grange)
	_chantier(c, grange, 3, 4, MUR_PLANCHES, TOIT_VERT, t)
	# the paddock: trough and hay at the front, the horses behind them
	# one once it is finished, a second when there are some to sell
	if e >= fini:
		_bete(c, CHEVAL_PROFIL, Vector2i(3 * T + 62, 94))
	if e > fini:
		_bete(c, CHEVAL_FACE, Vector2i(4 * T + 56, 142))
	if t >= 0.3:
		_tuile(c, SEAU_EAU, Vector2i(3 * T + 22, 3 * T - 26))
	if e >= fini:
		_tuile(c, PORTE_BOIS, Vector2i(Q, 4 * T - 50))
		_tuile(c, FENETRE_PETITE, Vector2i(T + 30, 4 * T - 82))
		if e == fini:
			_tuile(c, FOIN, Vector2i(5 * T - 30, 3 * T - 30))
	_enclos(c, Vector2i(3 * T, 0), Vector2i(3, 4), _parmi(t, 0.05, 1.0, 10))
	return c


## Stone quarry, 5x4 tiles: a rocky face dug into the hill at the back,
## the pit before it; the first boulders and stones come out, then the
## blocks are cut and a tool shed goes up; its stacked bricks when in stock.
static func _carriere(e: int, n: int) -> Image:
	var c := Image.create(5 * T, 4 * T, false, Image.FORMAT_RGBA8)
	var fini: int = n - 2
	var t: float = _t(e, fini)
	_sol(c, Rect2i(0, 1, 5, 3), Vector2i(0, Q))
	# the hill, running off the canvas but at its rim, and its face, deeper
	# as it is dug: MZ's rocky cliff turned to grey stone
	var colline := Image.create(c.get_width(), c.get_height(), false, Image.FORMAT_RGBA8)
	var haut: Dictionary = {}
	for x in range(-1, 6):
		haut[Vector2i(x, -1)] = true
		haut[Vector2i(x, 0)] = true
	_autotuile(colline, FALAISE_HAUT, haut, false, Vector2i.ZERO, "Outside_A4", false)
	_bloc_a3_px(colline, FALAISE_MUR, Vector2i(-Q, T), Vector2i(12, 1 + _parmi(t, 0.0, 0.6, 2)), "Outside_A4")
	_griser(colline, 0.8)
	c.blend_rect(colline, Rect2i(Vector2i.ZERO, colline.get_size()), Vector2i.ZERO)
	_meubles(c, Vector2i.ZERO, [[TROU, Vector2i(12, 2 * T + 4)], [ROCHER, Vector2i(4, T + 30)], [CAILLOUX, Vector2i(52, 3 * T - 8)],
		[IB_ROCHERS, Vector2i(58, T + 40)], [ROCHER_BRUN, Vector2i(100, T + 34)], [IB_ROCHERS_BRUNS, Vector2i(98, 2 * T + 30)]],
		_parmi(t, 0.0, 0.7, 6))
	# the tool shed on the right
	var cabane := Rect2i(3 * T, T + Q, 2 * T, 5 * Q)
	if t >= 0.45:
		_plancher(c, SOL_PAVE, Rect2i(cabane.position + Vector2i(0, Q), cabane.size - Vector2i(0, Q)))
		_meubles(c, cabane.position, [[IC_OUTILS, Vector2i(24, 20)], [IB_CAISSES, Vector2i(26, 64)]], _parmi(t, 0.45, 0.7, 2), cabane)
		_chantier(c, cabane, 2, 3, MUR_PIERRE_BLANCHE, TOIT_GRIS, clampf((t - 0.45) / 0.55, 0.0, 1.0))
	if e >= fini:
		_tuile(c, PORTE_BOIS, Vector2i(4 * T - Q, 4 * T - 50))
		_objet(c, IB_BRIQUES, Vector2i(2 * T + 2, 2 * T - 4))
	if e > fini:
		_objet(c, IB_BRIQUES, Vector2i(T + 6, 2 * T + 2))
		_objet(c, IB_ROCHERS, Vector2i(4, 3 * T - 6))
		_objet(c, IB_BRIQUES, Vector2i(2 * T + 2, 2 * T + 40))
	return c


## Pixels pulled towards a cool grey of their own lightness by `force`
static func _griser(img: Image, force: float) -> void:
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var p: Color = img.get_pixel(x, y)
			if p.a <= 0.0:
				continue
			var l: float = 0.3 * p.r + 0.59 * p.g + 0.11 * p.b
			img.set_pixel(x, y, p.lerp(Color(l * 0.96, l * 0.98, l * 1.03, p.a), force))


## Defence tower, 3x5 tiles: a round stone tower rising course by course
## (stone and timber at its foot), crowned and bannered once finished
static func _tour(e: int, n: int) -> Image:
	var W: int = 3 * T
	var H: int = 5 * T
	var c := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var fini: int = n - 1   # nothing in stock
	var tour: Rect2i = C_TOUR_RONDE[1]
	var x: int = (W - tour.size.x) / 2
	if e >= fini:
		_objet(c, C_TOUR_RONDE, Vector2i(x, H - tour.size.y))
		_objet(c, C_BANNIERE, Vector2i(x + 24, 104))
		_objet(c, IB_TONNEAU, Vector2i(-6, H - T - 2))
	else:
		var t: float = _t(e, fini)
		var h: int = roundi(float(tour.size.y) * (0.2 + 0.6 * t))
		_tuile(c, Rect2i(tour.position + Vector2i(0, tour.size.y - h), Vector2i(tour.size.x, h)), Vector2i(x, H - h), Color.WHITE, "Outside_C")
		_objet(c, IB_ROCHERS, Vector2i(-8, H - T + 4))
		_objet(c, IB_PLANCHES, Vector2i(W - T + 8, H - T + 2))
		if e >= 1:
			_objet(c, IB_CAISSES, Vector2i(W - T + 10, H - 2 * T + 8))
	return c


## Torch tower, 3x5 tiles: lower than the defence tower, logs at its foot; its
## fire is drawn over it (PharesRendu)
static func _tour_torche(e: int, n: int) -> Image:
	var W: int = 3 * T
	var H: int = 5 * T
	var c := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var fini: int = n - 1   # nothing in stock
	var tour: Rect2i = C_TOUR_RONDE[1]
	var x: int = (W - tour.size.x) / 2
	const HAUT: int = 96     # its crown
	const BAS: int = 72      # its foot, with the door
	if e >= fini:
		_tuile(c, Rect2i(tour.position + Vector2i(0, tour.size.y - BAS), Vector2i(tour.size.x, BAS)), Vector2i(x, H - BAS), Color.WHITE, "Outside_C")
		_tuile(c, Rect2i(tour.position, Vector2i(tour.size.x, HAUT)), Vector2i(x, H - BAS - HAUT), Color.WHITE, "Outside_C")
		_objet(c, IB_PLANCHES, Vector2i(-8, H - T + 2))
		_objet(c, IB_TONNEAU, Vector2i(W - T + 8, H - T))
	else:
		var h: int = roundi(BAS * (0.45 + 0.55 * _t(e, fini)))
		_tuile(c, Rect2i(tour.position + Vector2i(0, tour.size.y - h), Vector2i(tour.size.x, h)), Vector2i(x, H - h), Color.WHITE, "Outside_C")
		_objet(c, IB_PLANCHES, Vector2i(W - T + 8, H - T + 2))
		if e >= 1:
			_objet(c, IB_ROCHERS, Vector2i(-8, H - T + 4))
	return c


## Arcane beacon, 3x5 tiles: a tall eight-sided tower between two mages of
## stone, a purple banner; its magic flame is drawn over it (PharesRendu)
static func _phare(e: int, n: int) -> Image:
	var W: int = 3 * T
	var H: int = 5 * T
	var c := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var fini: int = n - 1   # nothing in stock
	var tour: Rect2i = C_TOUR_OCTO[1]
	var x: int = (W - tour.size.x) / 2
	if e >= fini:
		_objet(c, C_TOUR_OCTO, Vector2i(x, H - tour.size.y))
		_objet(c, C_BANNIERE_VIOLETTE, Vector2i(x + 24, 82))
		_objet(c, C_STATUE_MAGE, Vector2i(-2, H - 2 * T))
		_objet(c, C_STATUE_MAGE, Vector2i(W - T + 2, H - 2 * T))
	else:
		var h: int = roundi(float(tour.size.y) * (0.2 + 0.6 * _t(e, fini)))
		_tuile(c, Rect2i(tour.position + Vector2i(0, tour.size.y - h), Vector2i(tour.size.x, h)), Vector2i(x, H - h), Color.WHITE, "Outside_C")
		_objet(c, IB_ROCHERS, Vector2i(-8, H - T + 4))
		if e >= 1:
			_objet(c, IB_CAISSES, Vector2i(W - T + 10, H - T))
	return c


## Market, 6x6 tiles: the square is paved, the goods come in crates and
## barrels, then the two stalls' tents go up; finished, every stall shows
## its goods round the well.
static func _marche(e: int, n: int) -> Image:
	var W: int = 6 * T
	var H: int = 6 * T
	var c := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var fini: int = n - 1   # nothing in stock
	var t: float = _t(e, fini)
	var paves: Dictionary = {}
	var nb: int = _parmi(t, 0.0, 0.5, 36)
	for i in range(36):
		if i < nb or t >= 0.5:
			paves[Vector2i(i % 6, i / 6)] = true
	_autotuile(c, PAVES, paves, false, Vector2i.ZERO, "Outside_A2", false)
	if t >= 0.6:
		_tuile(c, TENTE, Vector2i(0, 0))
	if t >= 0.8:
		_tuile(c, TENTE_ROUGE, Vector2i(3 * T, 0))
	# the goods: before the stalls and along the square
	var biens: Array = [[CAISSE, Vector2i(6, 3 * T + 2)], [TONNEAU, Vector2i(4 * T + 44, 4 * T + 2)], [IB_SACS, Vector2i(6, 4 * T + 2)],
		[CAISSE_POMMES_B, Vector2i(54, 3 * T + 2)], [CAISSE_TOMATES, Vector2i(3 * T + 6, 3 * T + 2)], [CAISSE_CAROTTES, Vector2i(3 * T + 54, 3 * T + 2)],
		[CAISSE_PAIN, Vector2i(102, 3 * T + 2)], [CAISSE_POISSONS, Vector2i(5 * T - 2, 3 * T + 2)],
		[IC_PANIER_FRUITS, Vector2i(54, 4 * T + 6)], [IC_PANIER_PAIN, Vector2i(3 * T + 54, 4 * T + 6)], [JARRE, Vector2i(5 * T - 2, 5 * T)]]
	_meubles(c, Vector2i.ZERO, biens, 2 + _parmi(t, 0.0, 1.0, biens.size() - 2))
	if e >= fini:
		_tuile(c, PUITS, Vector2i(2 * T + Q, 4 * T + Q))
	return c


## Imperial headquarters, 6x4.5 tiles: the great red command tent on a
## paved square between banners and guards' statues; its single other row
## (a conscription ready) arms the square with spears, swords and crates.
static func _qg(e: int, n: int) -> Image:
	var W: int = 6 * T
	var H: int = 4 * T + Q
	var c := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var paves: Dictionary = {}
	for y in range(1, 5):
		for x in range(6):
			paves[Vector2i(x, y)] = true
	_autotuile(c, PAVES, paves, false, Vector2i(0, -Q), "Outside_A2", false)
	_objet(c, C_BANNIERE, Vector2i(26, 12))
	_objet(c, C_BANNIERE, Vector2i(W - 74, 12))
	_tuile(c, TENTE_ROUGE, Vector2i(T + Q, 0))
	_objet(c, C_STATUE_CHEVALIER, Vector2i(14, H - 100))
	_objet(c, C_STATUE_CHEVALIER, Vector2i(W - 62, H - 100))
	if e >= n - 1 and n > 1:
		_objet(c, IC_PANOPLIE_LANCES, Vector2i(T + 8, H - 100))
		_objet(c, IC_PANOPLIE_EPEES, Vector2i(W - T - 56, H - 100))
		_objet(c, IB_CAISSES, Vector2i(2 * T + 4, H - T - 2))
		_objet(c, IB_BLASON, Vector2i(3 * T + 2, H - T - 2))
	return c


## Dragon nest, 3x3 tiles: stones gathered, then a bed of hay in a ring of
## rocks under a dragon's statue; its speckled egg when there is one.
static func _nid(e: int, n: int) -> Image:
	var c := Image.create(3 * T, 3 * T, false, Image.FORMAT_RGBA8)
	var fini: int = n - 2
	var t: float = _t(e, fini)
	if e >= fini:
		_objet(c, IC_STATUE_DRAGON, Vector2i(24, -8))
	_meubles(c, Vector2i.ZERO, [[IB_ROCHERS, Vector2i(0, 86)], [IB_ROCHERS_BRUNS, Vector2i(96, 86)], [C_ROCHERS, Vector2i(0, 40)],
		[ROCHER, Vector2i(96, 40)], [FOIN, Vector2i(48, 82)], [C_CRANE, Vector2i(100, 104)]], _parmi(t, 0.0, 1.0, 6))
	if e > fini:
		_glyphe(c, ICONE_OEUF, Vector2i(53, 72), Color(0.25, 0.16, 0.08), 40)   # its shadow
		_glyphe(c, ICONE_OEUF, Vector2i(51, 69), Color(1.0, 0.96, 0.86), 40)
	return c


## One beast of the pens, its feet at `pied`: whole pixels, never resized
static func _bete(c: Image, rang: int, pied: Vector2i, vers_la_droite: bool = false) -> void:
	var f: Image = _feuilles["Enclos"]
	var t := Vector2i(f.get_width() / BETES, f.get_height())
	var m: Image = f.get_region(Rect2i(rang * t.x, 0, t.x, t.y))
	if vers_la_droite:
		m.flip_x()
	c.blend_rect(m, Rect2i(Vector2i.ZERO, t), pied - Vector2i(t.x / 2, t.y))


## One cow of the pen, its feet at `pied`: whole pixels, never resized
static func _vache(c: Image, rang: int, pied: Vector2i) -> void:
	var f: Image = _feuilles["Vache"]
	var t := Vector2i(f.get_width() / VACHES, f.get_height())
	c.blend_rect(f, Rect2i(rang * t.x, 0, t.x, t.y), pied - Vector2i(t.x / 2, t.y))


static func _tuile(c: Image, src: Rect2i, pos: Vector2i, teinte: Color = Color.WHITE, feuille: String = "Outside_B", echelle: float = 1.0) -> void:
	var f: Image = _feuilles[feuille]
	if feuille == "Outside_B" and echelle == 1.0 and src in VITREES:
		_releve["fenetres"].append([src, pos])
	if teinte == Color.WHITE and echelle == 1.0:
		c.blend_rect(f, src, pos)
		return
	var m: Image = f.get_region(src)
	if teinte != Color.WHITE:
		for y in range(m.get_height()):
			for x in range(m.get_width()):
				var p: Color = m.get_pixel(x, y)
				m.set_pixel(x, y, Color(p.r * teinte.r, p.g * teinte.g, p.b * teinte.b, p.a))
	if echelle != 1.0:   # the game's own animals, smaller than the MZ ones
		m.resize(roundi(m.get_width() * echelle), roundi(m.get_height() * echelle), Image.INTERPOLATE_BILINEAR)
	c.blend_rect(m, Rect2i(Vector2i.ZERO, m.get_size()), pos)


## An A3 roof or wall over a rectangle of tiles: each 24 px quarter comes from
## the block's edge column/row on the rectangle's edges, its middle elsewhere
static func _bloc_a3(c: Image, bloc: Vector2i, r: Rect2i) -> void:
	_bloc_a3_px(c, bloc, r.position * T, r.size * 2)


## The same at a pixel position, `quarts` 24 px quarters wide and high
static func _bloc_a3_px(c: Image, bloc: Vector2i, pos: Vector2i, quarts: Vector2i, feuille: String = "Outside_A3") -> void:
	var nx: int = quarts.x
	var ny: int = quarts.y
	if nx <= 0 or ny <= 0:
		return
	for qy in range(ny):
		for qx in range(nx):
			var sx: int = 0 if qx == 0 else (3 if qx == nx - 1 else 1 + qx % 2)
			var sy: int = 0 if qy == 0 else (3 if qy == ny - 1 else 1 + qy % 2)
			c.blend_rect(_feuilles[feuille], Rect2i(bloc + Vector2i(sx, sy) * Q, Vector2i(Q, Q)),
				pos + Vector2i(qx, qy) * Q)


## Bare earth over a rectangle of tiles, with the floor autotile's ragged edges
static func _sol(c: Image, r: Rect2i, origine: Vector2i = Vector2i.ZERO) -> void:
	var cellules: Dictionary = {}
	for ty in range(r.position.y, r.end.y):
		for tx in range(r.position.x, r.end.x):
			cellules[Vector2i(tx, ty)] = true
	_autotuile(c, SOL_TERRE, cellules, true, origine)


## An A2 autotile over a set of tiles, each joined to its neighbours in the
## set. `terre`: tint it to the map's dirt and drop its own grass rim;
## otherwise it is a fence, joined only to its straight neighbours.
static func _autotuile(c: Image, bloc: Vector2i, cellules: Dictionary, terre: bool, origine: Vector2i = Vector2i.ZERO,
		feuille: String = "Outside_A2", cloture: bool = true) -> void:
	var a2: Image = _feuilles[feuille]
	const VOISINS: Array = [[Vector2i(0, -1), 1], [Vector2i(0, 1), 2], [Vector2i(-1, 0), 4], [Vector2i(1, 0), 8],
		[Vector2i(-1, -1), 16], [Vector2i(1, -1), 32], [Vector2i(-1, 1), 64], [Vector2i(1, 1), 128]]
	for cel in cellules:
		var m: int = 0
		for v in VOISINS:
			if cellules.has(cel + v[0]) and (terre or not cloture or int(v[1]) < 16):
				m |= int(v[1])
		var k: int = TerrainMZ._cle(m)
		for coin in range(3, -1, -1):
			var look: int = k % 5
			k /= 5
			var q: Vector2i = TerrainMZ.QUARTS[coin][look]
			var morceau: Image = a2.get_region(Rect2i(bloc + q * Q, Vector2i(Q, Q)))
			if cloture and not terre:
				# a fence: drop its half-transparent black shadow, a dark
				# rectangle over whatever stands in the pen
				for y in range(Q):
					for x in range(Q):
						if morceau.get_pixel(x, y).a < 0.9:
							morceau.set_pixel(x, y, Color(0, 0, 0, 0))
			if terre:
				for y in range(Q):
					for x in range(Q):
						var p: Color = morceau.get_pixel(x, y)
						if p.a <= 0.0:
							continue
						if p.g > p.r and p.g > p.b:
							morceau.set_pixel(x, y, Color(0, 0, 0, 0))  # its own grass rim: the map's grass shows instead
						else:
							morceau.set_pixel(x, y, Color(p.r * TEINTE_TERRE.r, p.g * TEINTE_TERRE.g, p.b * TEINTE_TERRE.b, p.a))
			c.blend_rect(morceau, Rect2i(0, 0, Q, Q), origine + cel * T + Vector2i((coin % 2) * Q, (coin / 2) * Q))


## A fence all round a block of `taille` tiles at `origine` (pixels): it runs
## through the middle of its ring of tiles
static func _enclos(c: Image, origine: Vector2i, taille: Vector2i, nombre: int = 1 << 20) -> void:
	# the ring, clockwise from the top-left corner: the first `nombre` posts
	var anneau: Array = []
	for x in range(taille.x):
		anneau.append(Vector2i(x, 0))
	for y in range(1, taille.y):
		anneau.append(Vector2i(taille.x - 1, y))
	for x in range(taille.x - 2, -1, -1):
		anneau.append(Vector2i(x, taille.y - 1))
	for y in range(taille.y - 2, 0, -1):
		anneau.append(Vector2i(0, y))
	var cellules: Dictionary = {}
	for i in range(mini(nombre, anneau.size())):
		cellules[anneau[i]] = true
	_autotuile(c, CLOTURE, cellules, false, origine)
