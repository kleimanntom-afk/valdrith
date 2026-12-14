class_name Arena
## The arena of Westmark: ranked champions (solo) and duels / trading between co-op players.

const NAME := "arena"
const PRICE_RANK := [0, 300, 600, 1200, 2500, 5000]
## [name, kind, variant, level bonus, hp factor]
const CHAMPIONS := [
	["Rokk, der Grünschnabel", "pirate", "", 0, 3.0],
	["Isra Zweiklinge", "skeleton", "riss", 2, 4.0],
	["Der Bär von Tannfurt", "bear", "", 3, 4.5],
	["Morra, die Kultklinge", "shade", "kult", 4, 5.0],
	["Champion Valerian", "golem", "riss", 6, 6.0],
]

const LAYOUT := [
	"######################",
	"##t____________t######",
	"#__________________###",
	"#__P____________P___##",
	"#____________________#",
	"#____________________#",
	"#____________________#",
	"#____________________#",
	"#__P____________P____#",
	"#____________________#",
	"##__________________##",
	"#########UU###########",
]


static func text() -> String:
	return "\n".join(LAYOUT)


static func rank() -> int:
	return int(Game.flags.get("arena_rank", 0))
