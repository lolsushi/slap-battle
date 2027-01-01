class_name Battle
extends RefCounted
## 전투 규칙만 담당한다. 화면을 전혀 모르기 때문에 화면 없이도 빠르게 시험할 수 있다.
## 일어난 일은 events에 순서대로 쌓이고, 화면(BattleView)이 그것을 꺼내 연출한다.

const MAX_HAND := 10

var rng := RandomNumberGenerator.new()
var hero := {}
var enemy := {}
var enemy_def := {}
var damage_plus := 0
var energy := 0
var turn := 0
var draw_pile: Array = []
var hand: Array = []
var discard: Array = []
var gone: Array = []
var intent: Array = []
var intent_say := ""
var intent_move := {}
var outcome := ""  # "", "win", "lose"
var events: Array = []

var _step := 0
var _raging := false


func _init(deck: Array, hero_hp: int, setup: Dictionary, rng_seed := -1) -> void:
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	hero = _fighter(hero_hp, int(GameData.run.hero.hp))
	enemy_def = GameData.enemies[setup.enemy]
	damage_plus = int(setup.get("damage_plus", 0))
	var hp := int(round(enemy_def.hp * float(setup.get("hp_rate", 1.0))))
	enemy = _fighter(hp, hp)
	for i in deck.size():
		draw_pile.append({"uid": i, "id": deck[i]})
	_shuffle(draw_pile)
	_choose_intent()
	_start_hero_turn()


func take_events() -> Array:
	var out := events
	events = []
	return out


func cost_of(card: Dictionary) -> int:
	return int(GameData.cards[card.id].cost)


func can_play(card: Dictionary) -> bool:
	return outcome == "" and hand.has(card) and cost_of(card) <= energy


func play(card: Dictionary) -> bool:
	if not can_play(card):
		return false
	var def: Dictionary = GameData.cards[card.id]
	energy -= cost_of(card)
	hand.erase(card)
	_emit("play", {"card": card, "type_of_card": def.type})
	# 효과를 처리하는 동안 이 카드를 다시 뽑지 않도록, 버리는 것은 마지막에 한다.
	for effect in def.effects:
		if outcome == "":
			_apply(effect, hero, enemy)
	(gone if def.get("gone", false) else discard).append(card)
	_emit("piles")
	return true


func end_turn() -> void:
	if outcome != "":
		return
	discard.append_array(hand)
	hand.clear()
	_emit("discard_hand")
	_fade(hero)
	_enemy_turn()
	if outcome == "":
		_start_hero_turn()


## 기세, 피곤, 당황을 모두 반영한 실제 피해량.
func damage_amount(base: int, from: Dictionary, to: Dictionary) -> int:
	var n := float(base + from.power)
	if from.weak > 0:
		n = floorf(n * 0.75)
	if to.mark > 0:
		n = floorf(n * 1.5)
	return maxi(0, int(n))


## 카드에 적을 설명. 피해량은 지금 상태를 반영해서 보여 준다.
func card_text(id: String) -> String:
	return describe(id, self)


static func describe(id: String, battle: Battle = null) -> String:
	var def: Dictionary = GameData.cards[id]
	var values := []
	for effect in def.effects:
		var n := int(effect.n)
		if battle and effect.do == "damage":
			n = battle.damage_amount(n, battle.hero, battle.enemy)
		values.append(n)
	return String(def.text).format(values)


## 적이 예고한 공격의 1회 피해량.
func intent_damage(effect: Dictionary) -> int:
	return damage_amount(int(effect.n) + damage_plus, enemy, hero)


func incoming() -> int:
	var total := 0
	for effect in intent:
		if effect.do == "damage":
			total += intent_damage(effect) * int(effect.get("times", 1))
	return total


func _fighter(hp: int, max_hp: int) -> Dictionary:
	return {"hp": hp, "max_hp": max_hp, "block": 0, "stare": 0, "mark": 0, "weak": 0, "power": 0}


func _start_hero_turn() -> void:
	turn += 1
	hero.block = 0
	energy = int(GameData.run.hero.energy)
	_emit("turn", {"turn": turn})
	_draw(int(GameData.run.hero.draw))


func _enemy_turn() -> void:
	enemy.block = 0
	_emit("enemy_turn", {"say": intent_say, "move": intent_move})
	if enemy.stare > 0:
		var stare: int = enemy.stare
		enemy.stare -= 1
		_hurt(enemy, stare, "stare", true)
		if outcome != "":
			return
	for effect in intent:
		if outcome != "":
			return
		var adjusted: Dictionary = effect
		if effect.do == "damage" and damage_plus != 0:
			adjusted = effect.duplicate()
			adjusted.n = int(effect.n) + damage_plus
		_apply(adjusted, enemy, hero)
	if outcome != "":
		return
	_fade(enemy)
	_choose_intent()
	_emit("intent")


func _choose_intent() -> void:
	if not _raging and enemy_def.has("rage_pattern") and enemy.hp <= enemy.max_hp * float(enemy_def.rage_at):
		_raging = true
		_step = 0
		_emit("rage")
	var pattern: Array = enemy_def.rage_pattern if _raging else enemy_def.pattern
	var move: Dictionary = enemy_def.moves[pattern[_step % pattern.size()]]
	intent = move.effects
	intent_say = move.say
	intent_move = move
	_step += 1


func _apply(effect: Dictionary, from: Dictionary, to: Dictionary) -> void:
	var n := int(effect.n)
	match effect.do:
		"damage":
			for i in int(effect.get("times", 1)):
				if outcome == "":
					_hurt(to, damage_amount(n, from, to), "hit")
		"block_strike":
			_hurt(to, damage_amount(int(from.block * n / 100.0), from, to), "hit")
		"stare_burst":
			var burst: int = to.stare * n
			to.stare = 0
			_hurt(to, burst, "stare")
		"block":
			from.block += n
			_emit("block", {"who": _name(from), "n": n})
		"power":
			from.power += n
			_emit("status", {"who": _name(from), "kind": "power", "n": n})
		"stare", "mark", "weak":
			to[effect.do] += n
			_emit("status", {"who": _name(to), "kind": effect.do, "n": n})
		"stare_multiply":
			var added: int = to.stare * (n - 1)
			to.stare += added
			_emit("status", {"who": _name(to), "kind": "stare", "n": added})
		"draw":
			_draw(n)
		"energy":
			energy += n
			_emit("energy")
		_:
			push_error("모르는 효과: " + str(effect.do))


func _hurt(target: Dictionary, amount: int, kind: String, ignore_block := false) -> void:
	var blocked := 0 if ignore_block else mini(target.block, amount)
	target.block -= blocked
	var lost := mini(target.hp, amount - blocked)
	target.hp -= lost
	_emit("hurt", {"who": _name(target), "n": lost, "blocked": blocked, "kind": kind})
	if target.hp <= 0 and outcome == "":
		outcome = "lose" if _name(target) == "hero" else "win"
		_emit("end", {"outcome": outcome})


func _fade(who: Dictionary) -> void:
	who.weak = maxi(0, who.weak - 1)
	who.mark = maxi(0, who.mark - 1)
	_emit("refresh")


func _draw(count: int) -> void:
	for i in count:
		if hand.size() >= MAX_HAND:
			return
		if draw_pile.is_empty():
			if discard.is_empty():
				return
			draw_pile = discard
			discard = []
			_shuffle(draw_pile)
			_emit("shuffle")
		var card: Dictionary = draw_pile.pop_back()
		hand.append(card)
		_emit("draw", {"card": card})


func _shuffle(pile: Array) -> void:
	for i in range(pile.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held = pile[i]
		pile[i] = pile[j]
		pile[j] = held


func _name(who: Dictionary) -> String:
	return "hero" if is_same(who, hero) else "enemy"


## 연출이 늦게 재생돼도 숫자가 어긋나지 않도록, 그 순간의 상태를 함께 담는다.
func _emit(type: String, extra := {}) -> void:
	var event := {
		"type": type,
		"hero": hero.duplicate(),
		"enemy": enemy.duplicate(),
		"energy": energy,
		"draw_count": draw_pile.size(),
		"discard_count": discard.size(),
		"intent": intent,
	}
	event.merge(extra)
	events.append(event)
