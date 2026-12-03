extends Node
## Deterministic daily challenge. The seed is derived from the local date,
## so every player on a given day receives the same board and the same
## piece stream without any server.

const TARGET_KEY := "progression/daily_target"

var _cache: Dictionary = {}


func today_key() -> String:
	var date := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(date["year"]), int(date["month"]), int(date["day"])]


func key_for_date(year: int, month: int, day: int) -> String:
	return "%04d-%02d-%02d" % [year, month, day]


func seed_for(key: String) -> int:
	var hashed := int(key.replace("-", "").to_int())
	if hashed == 0:
		hashed = abs(key.hash())
	return 100000 + (hashed % 899999)


func target_score() -> int:
	return Config.as_int("progression/daily_target", 2500)


func is_completed(key: String) -> bool:
	return Save.daily_history().has(key)


func today_completed() -> bool:
	return is_completed(today_key())


func today_score() -> int:
	var entry: Dictionary = Save.daily_history().get(today_key(), {})
	return int(entry.get("score", 0))


func start_today() -> void:
	start_day(today_key())


func start_day(key: String) -> void:
	var options := {
		"goal": {"type": "score", "target": target_score()},
		"rescue_limit": 0,
		"daily_key": key
	}
	Game.new_game(seed_for(key), "daily", options)
	Game.set_meta("daily_key", key)


func finish(key: String, score: int) -> void:
	if score < target_score():
		return
	if is_completed(key):
		return
	var medal := 1
	var ratio := float(score) / float(maxi(1, target_score()))
	if ratio >= 4.0:
		medal = 3
	elif ratio >= 2.0:
		medal = 2
	Save.record_daily(key, score, medal)
	Ach.check_all()


func streak() -> int:
	var daily: Dictionary = Save.data.get("daily", {})
	return int(daily.get("streak", 0))


func month_grid(year: int, month: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var first := Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": 1,
		"hour": 0, "minute": 0, "second": 0})
	var weekday: int = int(Time.get_datetime_dict_from_unix_time(first).get("weekday", 0))
	var days := _days_in_month(year, month)
	for i in weekday:
		out.append({"empty": true})
	var today := today_key()
	var history := Save.daily_history()
	for day in range(1, days + 1):
		var key := key_for_date(year, month, day)
		out.append({
			"empty": false,
			"day": day,
			"key": key,
			"completed": history.has(key),
			"is_today": key == today,
			"medal": int((history.get(key, {}) as Dictionary).get("medal", 0))
		})
	return out


func _days_in_month(year: int, month: int) -> int:
	match month:
		1, 3, 5, 7, 8, 10, 12:
			return 31
		4, 6, 9, 11:
			return 30
		2:
			if (year % 4 == 0 and year % 100 != 0) or year % 400 == 0:
				return 29
			return 28
	return 30


func month_name(year: int, month: int) -> String:
	if Loc.language == "pt_BR":
		var names := ["", "Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho",
			"Julho", "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro"]
		return "%s %d" % [names[month], year]
	var names_en := ["", "January", "February", "March", "April", "May", "June",
		"July", "August", "September", "October", "November", "December"]
	return "%s %d" % [names_en[month], year]
