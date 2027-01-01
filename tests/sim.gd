extends SceneTree
## 화면 없이 규칙을 검사하고, 자동 플레이어로 난이도를 재 본다.
## 실행: godot --headless --path . -s tests/sim.gd -- [판 수]

var fails := 0


func _init() -> void:
	_check_rules()
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 400
	for smart in [false, true]:
		_simulate(runs, smart)
	print("규칙 검사 실패: %d" % fails)
	quit(1 if fails > 0 else 0)


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		printerr("실패: " + what)


func _fresh(deck: Array, enemy := "messenger") -> Battle:
	return Battle.new(deck, 60, {"enemy": enemy}, 1)


func _check_rules() -> void:
	check(GameData.cards.size() == 15, "카드는 15장")
	check(GameData.enemies.size() == 3, "적은 3종")
	for id in GameData.cards:
		var b := _fresh([id, id, id, id, id, id, id])
		b.enemy.stare = 3
		b.energy = 9
		check(b.play(b.hand[0]), id + " 사용 가능")
		check(not Battle.describe(id).contains("{"), id + " 설명 완성")
		var total := b.hand.size() + b.draw_pile.size() + b.discard.size() + b.gone.size()
		check(total == 7, id + " 사용 뒤 카드 수 보존")
		check(ResourceLoader.exists("res://assets/icons/card_%s.svg" % id), id + " 그림 있음")

	var b := _fresh(["strike", "strike", "strike", "strike", "strike", "strike"])
	check(b.hand.size() == 5 and b.energy == 3, "시작은 카드 5장, 커피 3")
	b.play(b.hand[0])
	check(b.enemy.hp == 30, "기본 피해 6")
	b.enemy.mark = 1
	b.play(b.hand[0])
	check(b.enemy.hp == 21, "당황이면 피해 1.5배")
	b.hero.weak = 1
	b.enemy.mark = 0
	b.play(b.hand[0])
	check(b.enemy.hp == 17, "피곤이면 피해 0.75배")
	check(not b.play(b.hand[0]), "커피가 없으면 사용 불가")
	b.hero.block = 5
	b.end_turn()
	check(b.hero.hp == 57 and b.hero.block == 0, "방어가 먼저 깎이고 다음 턴에 사라짐")
	check(b.hero.weak == 0 and b.hand.size() == 5, "피곤이 줄고 다시 5장 뽑음")

	b = _fresh(["clock", "burst", "burst", "burst", "burst"])
	b.enemy.stare = 6
	b.enemy.block = 50
	b.end_turn()
	check(b.enemy.hp == 30 and b.enemy.stare == 5, "눈치은 방어를 무시하고 1씩 줄어듦")
	b.play(b.hand.filter(func(c): return c.id == "burst")[0])
	check(b.enemy.hp == 20 and b.enemy.stare == 0, "갑분싸")

	b = _fresh(["counter", "counter", "counter", "counter", "counter"])
	b.hero.block = 6
	b.play(b.hand[0])
	check(b.hero.block == 10 and b.enemy.hp == 31, "그쪽 업무인데요는 방어의 절반 피해")

	b = _fresh(["strike"])
	b.hero.hp = 1
	b.end_turn()
	check(b.outcome == "lose" and not b.play({"uid": 0, "id": "strike"}), "쓰러지면 전투 종료")

	b = _fresh(["guard"], "boss")
	b.enemy.hp = 60
	b.end_turn()
	check(b.intent == GameData.enemies.boss.moves.coffee.effects, "보스는 체력 절반부터 행동이 바뀜")


func _simulate(runs: int, smart: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var wins := 0
	var turns := 0
	var plays := 0
	var lost_at := {}
	var hp_before_boss := 0
	var boss_reached := 0
	var with_card := {}
	var won_card := {}
	for r in runs:
		var deck: Array = GameData.run.starter_deck.duplicate()
		var hp := int(GameData.run.hero.hp)
		var alive := true
		for i in GameData.run.battles.size():
			if i == GameData.run.battles.size() - 1:
				boss_reached += 1
				hp_before_boss += hp
			var b := Battle.new(deck, hp, GameData.run.battles[i], rng.randi())
			while b.outcome == "" and b.turn < 100:
				var card = _pick(b, smart, rng)
				while card != null and b.play(card):
					plays += 1
					card = _pick(b, smart, rng)
				b.end_turn()
			turns += b.turn
			check(b.turn < 100, "전투가 끝나지 않음")
			if b.outcome != "win":
				alive = false
				lost_at[i + 1] = lost_at.get(i + 1, 0) + 1
				break
			hp = mini(int(GameData.run.hero.hp), b.hero.hp + int(GameData.run.hero.heal_after_win))
			if i < GameData.run.battles.size() - 1:
				deck.append(GameData.roll_rewards(rng)[0])
		wins += int(alive)
		for id in GameData.reward_pool():
			if deck.has(id):
				with_card[id] = with_card.get(id, 0) + 1
				won_card[id] = won_card.get(id, 0) + int(alive)
	print("%s: %d판 승률 %.0f%%, 한 판 평균 %.1f턴 / 카드 %.0f장, 보스 도달 %d, 보스 전 체력 %.0f, 진 곳 %s" % [
		"생각하는 자동 플레이" if smart else "아무 카드나 쓰는 플레이", runs, 100.0 * wins / runs,
		float(turns) / runs, float(plays) / runs, boss_reached, float(hp_before_boss) / maxi(1, boss_reached), lost_at])
	if smart:
		var line := []
		for id in with_card:
			line.append("%s %.0f%%" % [GameData.cards[id].name, 100.0 * won_card[id] / with_card[id]])
		print("  카드별 승률: " + ", ".join(line))


func _pick(b: Battle, smart: bool, rng: RandomNumberGenerator) -> Variant:
	var options := b.hand.filter(func(c): return b.can_play(c))
	if options.is_empty() or b.outcome != "":
		return null
	if not smart:
		return options[rng.randi_range(0, options.size() - 1)]
	var best = null
	var best_score := 0.0
	for card in options:
		var score := 0.0
		var danger := maxi(0, b.incoming() - b.hero.block)
		for effect in GameData.cards[card.id].effects:
			var n := int(effect.n)
			match effect.do:
				"damage":
					var total := b.damage_amount(n, b.hero, b.enemy) * int(effect.get("times", 1))
					score += total + (100 if total >= b.enemy.hp + b.enemy.block else 0)
				"block_strike": score += (b.hero.block + 4) / 2.0
				"stare_burst": score += b.enemy.stare * 2 - b.enemy.stare * (b.enemy.stare + 1) / 4.0
				"block": score += mini(n, danger) * 1.4
				"stare": score += n * 1.7
				"stare_multiply": score += b.enemy.stare * 1.5 - 5
				"weak": score += 3.0 if b.incoming() > 0 else 1.0
				"mark": score += 5.0
				"power": score += 12.0 if b.turn < 4 else 3.0
				"draw": score += 3.0 * n
				"energy": score += 8.0
		score /= maxf(0.5, b.cost_of(card))
		if score > best_score:
			best_score = score
			best = card
	return best
