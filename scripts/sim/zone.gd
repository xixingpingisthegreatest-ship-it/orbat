class_name Zone
extends RefCounted
## Capture zone / home staging area.
##
## `capture` is a signed channel bar:
##   -1.0 = fully channeled for team 0, +1.0 = fully channeled for team 1.
## When a team reaches its end (and does not already own the zone) ownership
## flips and the bar resets to 0. Interrupting the channel lets the bar decay
## toward 0 instead of resetting.

const DECAY_RATE := 0.10
const ERASE_RATE := 0.20

var id := 0
var name := ""
var center := Vector2.ZERO
var radius := 2.5
var owner := -1          # -1 neutral, 0 blue, 1 red
var capturable := true
var income := 2.0
var capture := 0.0
var contested := false
var channeling := [0, 0]  # squads channeling this tick per team


func contains(p: Vector2) -> bool:
	return p.distance_to(center) <= radius


func is_owned_by(team: int) -> bool:
	return owner == team


## Team currently making capture progress (-1 none).
func capturing_team() -> int:
	if absf(capture) < 0.01:
		return -1
	return 0 if capture < 0.0 else 1


## 0..1 progress a team has toward flipping the zone (for the HUD).
func progress_for(team: int) -> float:
	if owner == team:
		return 0.0
	if team == 0 and capture < 0.0:
		return absf(capture)
	if team == 1 and capture > 0.0:
		return absf(capture)
	return 0.0
