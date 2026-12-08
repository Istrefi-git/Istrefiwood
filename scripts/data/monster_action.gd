extends Resource
## One attack a monster can use. Picked by enemy_ai.gd, resolved by
## combat_rules.gd, shown by the battle scene (`style`).

@export var id := ""
@export var display_name := ""
## Battle log text. %s = the monster's name.
@export var message := "%s angriper!"
@export var power := 1.0
## Number of separate hits (each hit uses `power`).
@export var hits := 1
@export var accuracy := 0.95
@export var crit_bonus := 0.0
## Relative chance of being chosen.
@export var weight := 10.0
## Weight used instead when the monster is below 40 % health (0 = same as weight).
@export var enrage_weight := 0.0
## Turns to wait before the action can be used again.
@export var cooldown := 0
## Earliest round the action may be used (1 = from the start).
@export var min_round := 1
## Charged attack: announced one turn ahead, then unleashed.
@export var charge := false
@export var charge_message := "%s samler kraft ..."
## Heals the monster by this fraction of its max health.
@export_range(0.0, 1.0) var heal_self_percent := 0.0
## Magic attack: faces less of the hero's defense (combat_rules.gd).
@export var magic := false
## Element for the battle log and effects ("frost", "gift", "natur", "arkan").
@export var element := ""
## Area attack: cannot be softened by "Forsvar" as much (bosses).
@export var aoe := false
## Share of the hero's defense the blow ignores (bosses: crushing blows).
@export_range(0.0, 1.0) var pierce := 0.0
## Visual style: "slash", "heavy_slash", "bite", "claws", "heavy_bite",
## "branch", "roots", "wrath", and for phase 6 monsters "slam", "spell",
## "shadow", "frost", "arrow", "rock", "breath", "smite".
@export var style := "slash"

## Phase 10: status effect the attack may put on the hero (status_effects.gd
## id), its chance per landed attack and how many turns it lasts (0 = default).
@export var status := ""
@export_range(0.0, 1.0) var status_chance := 0.0
@export var status_turns := 0
