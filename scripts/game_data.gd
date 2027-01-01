class_name GameData
extends RefCounted
## data 폴더의 표(JSON)를 읽어 오는 곳. 숫자를 바꾸고 싶으면 data/*.json만 고치면 된다.

static var cards: Dictionary = _read("res://data/cards.json")
static var enemies: Dictionary = _read("res://data/enemies.json")
static var run: Dictionary = _read("res://data/run.json")


static func _read(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(parsed is Dictionary, "JSON 형식이 잘못됐습니다: " + path)
	return parsed


static func reward_pool() -> Array:
	return cards.keys().filter(func(id): return cards[id].get("reward", false))


## 서로 다른 보상 카드 count장을 무작위로 고른다.
static func roll_rewards(rng: RandomNumberGenerator, count := 3) -> Array:
	var pool := reward_pool()
	var picked := []
	while picked.size() < count and not pool.is_empty():
		picked.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return picked
