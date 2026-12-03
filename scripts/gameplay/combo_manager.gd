class_name ComboManager
extends RefCounted
## A combo step is counted once per clearing play, regardless of how many
## lines were removed. Up to `max_idle` non-clearing plays keep it alive.

var count: int = 0
var idle_plays: int = 0
var best: int = 0
var max_idle: int = 2


func _init(p_max_idle: int = 2) -> void:
	max_idle = maxi(0, p_max_idle)


func register(lines_cleared: int) -> int:
	if lines_cleared > 0:
		count += 1
		idle_plays = 0
		best = maxi(best, count)
	else:
		if count > 0:
			idle_plays += 1
			if idle_plays > max_idle:
				reset()
	return count


func reset() -> void:
	count = 0
	idle_plays = 0


func is_active() -> bool:
	return count > 0


func to_dict() -> Dictionary:
	return {"count": count, "idle": idle_plays, "best": best, "max_idle": max_idle}


func from_dict(data: Dictionary) -> void:
	count = int(data.get("count", 0))
	idle_plays = int(data.get("idle", 0))
	best = int(data.get("best", 0))
	max_idle = int(data.get("max_idle", 2))
