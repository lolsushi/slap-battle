class_name BattleView
extends Control
## 전투 화면. 규칙은 Battle이 처리하고, 여기서는 입력을 받고 events를 차례로 연출한다.

signal finished(outcome: String)
signal pile_opened(title: String, ids: Array)

const DRAW_AT := Vector2(110, 985)
const DISCARD_AT := Vector2(1810, 985)
const PLAY_LINE := 715.0  # 카드를 이 선보다 위에서 놓으면 사용된다.

var battle: Battle
var office: Office
var hand: Array[CardView] = []
var held: CardView
var show_hints := false
var blocked := false  # 메뉴나 카드 목록이 위에 떠 있으면 true

var _stage := Node2D.new()
var _effects := Node2D.new()
var _cards := Control.new()
var _arrow := Line2D.new()
var _arrow_head := Polygon2D.new()
var _hero := FighterView.new()
var _enemy := FighterView.new()
var _intent := Control.new()
var _energy: Label
var _energy_orb: Control
var _draw_count: Label
var _discard_count: Label
var _end: Button
var _hint: Label
var _hint_box: Panel
var _queue: Array = []
var _pumping := false
var _my_turn := false
var _mouse := Vector2(960, 300)
var _press_at := Vector2.ZERO
var _sticky := false
var _hovered: CardView
var _shake := 0.0
var _clock := 0.0
var _plays := 0
var _title := ""
var _attack := {}        # 지금 진행 중인 공격: motion, item, count, who
var _hud_parts: Array[CanvasItem] = []


func setup(new_battle: Battle, enemy_title: String) -> void:
	battle = new_battle
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_hero.setup("hero", GameData.run.hero.name, office, Office.HERO_AT, Office.ENEMY_AT)
	_hero.pinned = Vector2(330, 690)
	_enemy.setup(battle.enemy_def.art, enemy_title, office, Office.ENEMY_AT, Office.HERO_AT)
	_title = enemy_title
	_stage.add_child(_hero)
	_stage.add_child(_enemy)
	_stage.add_child(_effects)
	add_child(_intent)
	_intent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()
	_hero.set_state(battle.hero, true)
	_enemy.set_state(battle.enemy, true)
	_energy.text = "0/%d" % int(GameData.run.hero.energy)
	_intro()


func _build_hud() -> void:
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.width = 16
	_arrow.default_color = UI.RED
	_arrow.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_arrow.visible = false
	_arrow_head.polygon = PackedVector2Array([Vector2(34, 0), Vector2(-22, -28), Vector2(-10, 0), Vector2(-22, 28)])
	_arrow_head.color = UI.RED
	_arrow.add_child(_arrow_head)

	_energy_orb = Control.new()
	UI.place(_energy_orb, Rect2(50, 770, 120, 120), self)
	_energy_orb.pivot_offset = Vector2(60, 60)
	_energy_orb.tooltip_text = "커피: 카드를 쓸 때 필요해요. 내 턴마다 다시 채워져요."
	_energy_orb.add_child(UI.panel(Rect2(0, 0, 120, 120), UI.box(Color("8a5a3b"), 60, UI.PAPER, 6)))
	UI.picture("res://assets/icons/coffee.svg", Rect2(26, -4, 68, 68), _energy_orb)
	_energy = UI.place(UI.label("", 40, Color.WHITE, true, 14), Rect2(0, 54, 120, 56), _energy_orb)
	UI.place(UI.label("커피", 22, UI.PAPER, true, 8), Rect2(0, 116, 120, 30), _energy_orb)

	_draw_count = _pile_button(DRAW_AT, "뽑을 카드", func():
		var ids := battle.draw_pile.map(func(c): return c.id)
		ids.sort()
		pile_opened.emit("뽑을 카드 (순서는 비밀)", ids))
	_discard_count = _pile_button(DISCARD_AT, "버린 카드", func():
		pile_opened.emit("버린 카드", battle.discard.map(func(c): return c.id)))

	_end = UI.button("턴 마치기", 36)
	UI.place(_end, Rect2(1600, 790, 230, 84), self)
	_end.tooltip_text = "단축키 E"
	_end.pressed.connect(end_turn)

	_hint_box = UI.panel(Rect2(610, 140, 660, 100), UI.box(Color("1f2d3ae6"), 20, UI.GOLD, 3))
	add_child(_hint_box)
	_hint = UI.place(UI.label("", 27, UI.PAPER), Rect2(10, 0, 640, 98), _hint_box)
	_hint_box.visible = false
	add_child(_arrow)
	add_child(_cards)


func _pile_button(at: Vector2, title: String, action: Callable) -> Label:
	var b := UI.button("", 40, false)
	UI.place(b, Rect2(at - Vector2(45, 58), Vector2(90, 90)), self)
	b.pressed.connect(action)
	UI.place(UI.label(title, 20, UI.PAPER, false, 8), Rect2(at + Vector2(-80, 34), Vector2(160, 30)), self)
	return UI.place(UI.label("0", 40, Color.WHITE, true, 10), Rect2(0, 0, 90, 90), b)


# ---------------------------------------------------------------- 입력

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and held and not _sticky:
		if _mouse.distance_to(_press_at) < 20.0:
			_sticky = true  # 끌지 않고 눌렀다 떼면, 카드를 든 채로 다음 클릭을 기다린다.
		else:
			_drop()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_cancel()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if held:
				_drop()
			else:
				_grab(_card_at(_mouse))
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			end_turn()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_9 and event.keycode - KEY_1 < hand.size():
			_cancel()
			_grab(hand[event.keycode - KEY_1])
			_sticky = true


func can_act() -> bool:
	return _my_turn and battle.outcome == "" and not blocked


func _grab(view: CardView) -> void:
	if view == null or not can_act():
		return
	if not battle.can_play(view.card):
		Sfx.play("debuff", 0.0, -12.0)
		_pop_text("커피가 모자라요", Vector2(960, 640), UI.GOLD, 40)
		return
	held = view
	_sticky = false
	_press_at = _mouse
	Sfx.play("hover", 0.0, 2.0)


func _cancel() -> void:
	held = null
	_sticky = false


func _drop() -> void:
	var view := held
	_cancel()
	if view and _mouse.y < PLAY_LINE and can_act():
		play_card(view)


func play_card(view: CardView) -> void:
	if not battle.play(view.card):
		return
	_plays += 1
	hand.erase(view)
	_hovered = null
	_fly_away(view, Vector2(960, 480), Vector2(0.9, 0.9))
	_energy.text = "%d/%d" % [battle.energy, int(GameData.run.hero.energy)]
	_refresh_hand()
	_take()


func end_turn() -> void:
	if not can_act():
		return
	_cancel()
	_my_turn = false
	_end.disabled = true
	battle.end_turn()
	_take()


func _card_at(point: Vector2) -> CardView:
	# 이미 올려 둔 카드는 커진 모양 그대로 판정해야 깜빡이지 않는다.
	if _hovered and hand.has(_hovered) and Rect2(_hovered.position - Vector2(25, 45), CardView.SIZE + Vector2(50, 200)).has_point(point):
		var own := _slot(hand.find(_hovered), hand.size())
		if absf(point.x - own.x) < _spacing() * 0.5 + 8 or point.y < 830:
			return _hovered
	for i in range(hand.size() - 1, -1, -1):
		var slot := _slot(i, hand.size())
		if Rect2(slot - Vector2(CardView.SIZE.x / 2, 150), Vector2(CardView.SIZE.x, 400)).has_point(point):
			return hand[i]
	return null


func _spacing() -> float:
	return minf(190.0, 1120.0 / maxi(1, hand.size()))


func _slot(i: int, count: int) -> Vector2:
	var off := i - (count - 1) / 2.0
	return Vector2(960 + off * _spacing(), 965 + off * off * 5.0)


func _process(delta: float) -> void:
	_clock += delta
	_shake = maxf(0.0, _shake - delta * 60.0)
	office.shake = _shake
	_intent.position = (_enemy.head() + Vector2(0, -64 + sin(_clock * 2.5) * 6)).clamp(Vector2(240, 158), Vector2(1680, 600))
	office.shake = _shake

	var over := _card_at(_mouse) if can_act() and held == null else null
	if over != _hovered:
		_hovered = over
		if over:
			Sfx.play("hover")
	var ease_by := 1.0 - exp(-delta * 18.0)
	for i in hand.size():
		var view := hand[i]
		var target := _slot(i, hand.size())
		var angle := (i - (hand.size() - 1) / 2.0) * 0.05
		var zoom := 1.0
		view.z_index = i
		if view == held:
			zoom = 1.15
			angle = 0.0
			view.z_index = 50
			target = Vector2(960, 860) if _is_attack(view) else _mouse
		elif view == _hovered:
			zoom = 1.25
			angle = 0.0
			view.z_index = 40
			target.y = 1080 - CardView.SIZE.y * zoom / 2 - 8
		elif _hovered:
			target.x += signf(i - hand.find(_hovered)) * 48
		view.position = view.position.lerp(target - CardView.SIZE / 2, ease_by)
		view.rotation = lerp_angle(view.rotation, angle, ease_by)
		view.scale = view.scale.lerp(Vector2(zoom, zoom), ease_by)
	_update_arrow()


func _is_attack(view: CardView) -> bool:
	return GameData.cards[view.id].type == "attack"


func _update_arrow() -> void:
	_arrow.visible = held != null and _is_attack(held)
	if not _arrow.visible:
		return
	var from := Vector2(960, 700)
	var bend := Vector2(from.x, _mouse.y - 60)
	var points := PackedVector2Array()
	for i in 21:
		var t := i / 20.0
		points.append(from.lerp(bend, t).lerp(bend.lerp(_mouse, t), t))
	_arrow.points = points
	_arrow_head.position = _mouse
	_arrow_head.rotation = (points[20] - points[18]).angle()
	var ready := _mouse.y < PLAY_LINE
	_arrow.default_color = UI.RED if ready else Color("8fa0ad")
	_arrow_head.color = _arrow.default_color


# ---------------------------------------------------------------- 연출

func _take() -> void:
	_queue.append_array(battle.take_events())
	if not _pumping:
		_pump()


func _pump() -> void:
	_pumping = true
	while not _queue.is_empty():
		await _show(_queue.pop_front())
		if not is_inside_tree():
			return
	_pumping = false


func _show(e: Dictionary) -> void:
	match e.type:
		"play":
			Sfx.play("play")
			var def: Dictionary = GameData.cards[e.card.id]
			if def.type == "attack":
				_attack = {"who": "hero", "motion": def.motion, "item": def.get("item", ""), "count": 0}
			elif def.effects.any(func(x): return x.do == "block"):
				_hero.actor.guard()
		"piles":
			_counts(e)
			await _finish_attack()
			_sync(e)
		"turn":
			_sync(e)
			_set_intent()
			if e.turn > 1:
				_banner("내 턴", UI.GOLD)
			_pulse(_energy_orb)
		"draw":
			_add_card(e.card)
			_counts(e)
			Sfx.play("draw")
			await _wait(0.07)
			if _queue.is_empty() and not _my_turn and battle.outcome == "":
				_my_turn = true
				_end.disabled = false
				_refresh_hand()
				_update_hint()
			elif _my_turn:
				_refresh_hand()
		"shuffle":
			_counts(e)
			Sfx.play("play", 0.0)
			await _wait(0.15)
		"discard_hand":
			for view in hand.duplicate():
				_fly_away(view, DISCARD_AT, Vector2(0.2, 0.2))
			hand.clear()
			_hint_box.visible = false
			_counts(e)
			await _wait(0.25)
		"enemy_turn":
			_banner("적의 턴", UI.RED)
			await _wait(0.65)
			_sync(e)
			_intent.visible = false
			_attack = {"who": "enemy", "motion": e.move.get("motion", "dash"), "item": e.move.get("item", ""), "count": 0}
			if battle.outcome != "win" or e.enemy.stare == 0:
				office.shot("enemy_face", false, 7.0)
				_enemy.actor.speak(0.95)
				_say(e.say)
				await _wait(1.0)
		"hurt":
			await _show_hurt(e)
		"block":
			_sync(e)
			_side(e.who).actor.guard()
			office.burst(_side(e.who).actor.chest(), UI.BLUE, 16, 3.0)
			Sfx.play("block")
			await _wait(0.16 if e.who == "hero" else 0.4)
		"status":
			await _show_status(e)
		"energy":
			_energy.text = "%d/%d" % [e.energy, int(GameData.run.hero.energy)]
			_pulse(_energy_orb)
			Sfx.play("buff")
		"rage":
			Sfx.play("roar", 0.0, 2.0)
			_shake = 26.0
			office.shot("enemy_intro", true)
			_enemy.actor.feel("angry")
			_enemy.actor.cheer(1.0)
			_enemy.actor.feel("angry")
			office.burst(_enemy.actor.chest(), UI.RED, 40, 6.0)
			_banner(battle.enemy_def.rage_say, UI.RED)
			await _wait(1.0)
		"end":
			_sync(e)
			await _show_end(e)
		"intent":
			await _finish_attack()
			_sync(e)
		_:
			_sync(e)
			_counts(e)


func _show_hurt(e: Dictionary) -> void:
	var target := _side(e.who)
	var total: int = e.n + e.blocked
	var strength := clampf(total / 16.0, 0.35, 1.5)
	var from_card: bool = e.kind == "hit" or (not _attack.is_empty() and _attack.who == "hero" and _attack.motion == "stare")
	if from_card:
		await _deliver(target)
	if e.kind == "stare":
		target.actor.hit(strength * 0.6, UI.PURPLE)
		office.burst(target.actor.chest(), UI.PURPLE, 26, 4.0)
		Sfx.play("stare")
	elif e.n == 0:
		target.actor.guard()
		office.burst(target.actor.chest(), UI.BLUE, 18, 4.5)
		Sfx.play("block")
	else:
		target.actor.hit(strength)
		_slash(target)
		office.burst(target.actor.chest(), UI.GOLD if e.who == "enemy" else UI.RED, int(10 + 16 * strength), 5.0 + 2.0 * strength)
		if e.who == "enemy" and target.actor.art == "papers" or total >= 9:
			office.burst(target.actor.chest(), Color("fbfaf4"), int(8 + 14 * strength), 4.5, true)
		Sfx.play("heavy" if total >= 12 else ("hit" if e.who == "enemy" else "hurt"))
	_sync(e)
	if e.n > 0:
		_shake = maxf(_shake, 7.0 + 16.0 * strength)
		office.punch(1.5 + 2.6 * strength)
		_pop_text(str(e.n), target.center() + Vector2(randf_range(-60, 60), -80), UI.PURPLE.lightened(0.3) if e.kind == "stare" else Color.WHITE, int(84 + 56 * strength))
		await _freeze(0.045 + 0.055 * strength)
	else:
		_pop_text("막음!" if total > 0 else "0", target.center() + Vector2(0, -80), UI.BLUE, 66)
	await _wait(0.13 if e.who == "enemy" else 0.2)


## 공격하는 쪽이 다가가거나 던져서, 닿는 순간까지 기다린다.
func _deliver(target: FighterView) -> void:
	var me := _hero if target == _enemy else _enemy
	if _attack.is_empty():
		_attack = {"who": "hero" if me == _hero else "enemy", "motion": "dash", "item": "", "count": 0}
	if _attack.count == 0:
		var near: bool = _attack.motion in ["dash", "slam"]
		if me == _hero:
			office.shot("clash_enemy" if near else "enemy_hit", false, 6.5)
		else:
			office.shot("clash_hero" if near else "hero_hit", true, 6.5)  # 달려오는 적이 카메라를 가리지 않게 끊어 넘긴다
		await me.actor.approach(_attack.motion, target.actor)
	await me.actor.swing(_attack.motion, _attack.count, target.actor, _attack.item)
	_attack.count += 1


func _finish_attack() -> void:
	if _attack.is_empty():
		return
	var me := _hero if _attack.who == "hero" else _enemy
	var moved: bool = _attack.count > 0
	_attack = {}
	if moved and battle.outcome == "":
		office.shot("base", false, 4.5)
		await me.actor.retreat()
	elif battle.outcome == "":
		office.shot("base", false, 4.5)


func _show_status(e: Dictionary) -> void:
	_sync(e)
	var target := _side(e.who)
	var color: Color = {"stare": UI.PURPLE, "mark": UI.RED, "weak": Color("6f93ab"), "power": UI.GOLD}[e.kind]
	target.actor.react(e.kind == "power")
	office.burst(target.actor.chest(), color, 16, 3.2)
	Sfx.play("stare" if e.kind == "stare" else ("buff" if e.kind == "power" else "debuff"))
	_pop_text("%s +%d" % [UI.STATUS[e.kind][0], e.n], target.center() + Vector2(0, -120), color, 46)
	_set_intent()
	await _wait(0.16 if _my_turn else 0.45)


func _show_end(e: Dictionary) -> void:
	_my_turn = false
	_end.disabled = true
	_hint_box.visible = false
	_intent.visible = false
	var loser := _side("enemy" if e.outcome == "win" else "hero")
	Engine.time_scale = 0.35
	_shake = 30.0
	office.punch(6.0)
	var winner := _hero if loser == _enemy else _enemy
	loser.actor.die()
	office.burst(loser.actor.chest(), UI.GOLD, 46, 7.5)
	office.burst(loser.actor.chest(), Color("fbfaf4"), 40, 6.5, true)
	await get_tree().create_timer(0.55, true, false, true).timeout
	Engine.time_scale = 1.0
	Sfx.play("win" if e.outcome == "win" else "lose", 0.0)
	_hide_hud()
	office.shot("win" if winner == _hero else "lose", true)
	winner.actor.position = winner.actor.home
	winner.actor.rotation.y = atan2(1.9, 3.3) if winner == _hero else winner.actor.home_yaw
	winner.actor.cheer(3.0)
	winner.actor.look_at_point = office.camera.global_position
	await _wait(1.5)
	finished.emit(e.outcome)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	office.shake = 0.0


func _sync(e: Dictionary) -> void:
	_hero.set_state(e.hero)
	_enemy.set_state(e.enemy)
	if e.type == "turn":
		_energy.text = "%d/%d" % [e.energy, int(GameData.run.hero.energy)]
	if _my_turn:
		_refresh_hand()


func _counts(e: Dictionary) -> void:
	_draw_count.text = str(e.draw_count)
	_discard_count.text = str(e.discard_count)


func _side(who: String) -> FighterView:
	return _hero if who == "hero" else _enemy


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## 맞는 순간 아주 잠깐 멈춰서 타격감을 준다.
func _freeze(seconds: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0


func _add_card(card: Dictionary) -> void:
	var view := CardView.new(card.id)
	view.card = card
	view.position = DRAW_AT - CardView.SIZE / 2
	view.scale = Vector2(0.2, 0.2)
	view.rotation = -0.6
	_cards.add_child(view)
	hand.append(view)


func _fly_away(view: CardView, to: Vector2, zoom: Vector2) -> void:
	view.glow.visible = false
	view.z_index = 45
	var t := view.create_tween().set_parallel()
	t.tween_property(view, "position", to - CardView.SIZE / 2, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(view, "scale", zoom, 0.2)
	t.tween_property(view, "modulate:a", 0.0, 0.14).set_delay(0.12)
	t.chain().tween_callback(view.queue_free)


func _refresh_hand() -> void:
	for view in hand:
		view.refresh(battle, can_act() and battle.can_play(view.card))
	_end.modulate = Color(1.25, 1.2, 1.0) if can_act() and not battle.hand.any(battle.can_play) else Color.WHITE
	_set_intent()
	_update_hint()


func _set_intent() -> void:
	for child in _intent.get_children():
		_intent.remove_child(child)
		child.queue_free()
	_intent.visible = battle.outcome == ""
	var x := 0.0
	var lines := []
	var parts := []
	for effect in battle.intent:
		var n := int(effect.n)
		match effect.do:
			"damage":
				var times := int(effect.get("times", 1))
				n = battle.intent_damage(effect)
				parts.append(["attack", "%d x%d" % [n, times] if times > 1 else str(n), 84 + (70 if times > 1 else 30)])
				lines.append("%d 피해로 %s공격하려고 해요." % [n, "%d번 " % times if times > 1 else ""])
			"block":
				parts.append(["block", str(n), 110])
				lines.append("방어를 %d 얻으려고 해요." % n)
			_:
				parts.append([effect.do, str(n), 100])
				lines.append("%s %d을(를) %s 해요." % [UI.STATUS[effect.do][0], n, "얻으려고" if effect.do == "power" else "나에게 걸려고"])
	for part in parts:
		x += part[2]
	var box := UI.panel(Rect2(-x / 2 - 14, -38, x + 28, 76), UI.box(Color("1f2d3ad9"), 22, UI.RED if parts.any(func(p): return p[0] == "attack") else UI.BLUE, 3))
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.tooltip_text = "적의 다음 행동: %s\n" % battle.intent_say + "\n".join(lines)
	_intent.add_child(box)
	var say := UI.label("“%s”" % battle.intent_say, 24, UI.PAPER, false, 10)
	UI.place(say, Rect2(x / 2 + 14 - 250, -42, 500, 38), box)
	var at := 14.0
	for part in parts:
		UI.picture("res://assets/icons/%s.svg" % part[0], Rect2(at, 10, 56, 56), box)
		UI.place(UI.label(part[1], 38, Color.WHITE, true, 10), Rect2(at + 54, 8, part[2] - 58, 58), box)
		at += part[2]


func _update_hint() -> void:
	if not show_hints or not _my_turn:
		_hint_box.visible = false
		return
	var text := ""
	if _plays == 0:
		text = "카드를 위로 끌어 올리면 사용돼요.\n카드 왼쪽 위 숫자만큼 커피를 써요."
	elif battle.turn == 1 and battle.hand.any(battle.can_play):
		text = "적 머리 위 표시는 적의 다음 행동이에요.\n공격이 오면 [못 들은 척]로 막아보세요."
	elif battle.turn == 1:
		text = "커피를 다 썼네요.\n오른쪽 [턴 마치기]를 눌러주세요."
	elif battle.turn == 2:
		text = "방어는 내 턴이 오면 사라져요.\n아이콘에 마우스를 올리면 설명이 나와요."
	_hint.text = text
	_hint_box.visible = text != ""


func _pulse(node: Control) -> void:
	node.scale = Vector2(1.25, 1.25)
	node.create_tween().tween_property(node, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _banner(text: String, color: Color) -> void:
	var l := UI.label(text, 92, color, true, 24)
	UI.place(l, Rect2(360, 190, 1200, 140), self)
	l.pivot_offset = l.size / 2
	l.scale = Vector2(1.6, 1.6)
	l.modulate.a = 0.0
	var t := l.create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.12)
	t.parallel().tween_property(l, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.4)
	t.tween_property(l, "modulate:a", 0.0, 0.2)
	t.tween_callback(l.queue_free)


func _pop_text(text: String, at: Vector2, color: Color, font_size: int) -> void:
	var l := UI.label(text, font_size, color, true, 20)
	UI.place(l, Rect2(at - Vector2(300, 70), Vector2(600, 140)), _effects)
	l.pivot_offset = l.size / 2
	l.scale = Vector2(1.5, 1.5)
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "position:y", l.position.y - 90, 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.25).set_delay(0.5)
	t.tween_callback(l.queue_free)


func _slash(target: FighterView) -> void:
	var s := Sprite2D.new()
	s.texture = load("res://assets/art/pow.svg")
	s.position = target.center()
	s.rotation = randf_range(-0.7, 0.7)
	s.scale = Vector2(0.3, 0.3)
	s.modulate = Color("ffe04a")
	_effects.add_child(s)
	var t := s.create_tween()
	t.tween_property(s, "scale", Vector2(1.0, 1.0), 0.07)
	t.tween_property(s, "modulate:a", 0.0, 0.12)
	t.tween_callback(s.queue_free)


## 적이 행동하면서 하는 말. 카메라가 움직여도 머리 옆을 따라다닌다.
func _say(text: String) -> void:
	var width := UI.title_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x + 80
	var bubble := UI.panel(Rect2(0, 0, width, 100), UI.box(Color.WHITE, 36, UI.INK, 6))
	var tail := Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(width - 8, 40), Vector2(width + 44, 84), Vector2(width - 8, 76)])
	tail.color = UI.INK
	bubble.add_child(tail)
	UI.place(UI.label(text, 46, UI.INK, true), Rect2(0, 5, width, 94), bubble)
	add_child(bubble)
	bubble.pivot_offset = Vector2(width, 80)
	var t := bubble.create_tween()
	t.tween_method(func(k: float):
		bubble.position = (_enemy.head() + Vector2(-width - 190, 40)).clamp(Vector2(40, 90), Vector2(1900 - width, 700))
		bubble.scale = Vector2.ONE * minf(1.0, k * 7.0) * (1.0 + 0.12 * maxf(0.0, sin(minf(k * 9.0, PI))))
		bubble.modulate.a = clampf((1.0 - k) * 9.0, 0.0, 1.0), 0.0, 1.0, 1.25)
	t.tween_callback(bubble.queue_free)
	Sfx.play("ding", 0.1, -8.0)


## 전투 시작: 적을 가까이서 보여 준 뒤 내 등 뒤로 돌아온다.
func _intro() -> void:
	_hud_parts.assign(get_children().filter(func(c): return c is CanvasItem and c != _effects))
	for part in _hud_parts:
		part.modulate.a = 0.0
	office.shot("enemy_intro", true)
	_enemy.actor.speak(1.1)
	if battle.enemy_def.get("boss", false):
		Sfx.play("roar", 0.0, -4.0)
	var plate := UI.panel(Rect2(0, 720, 1920, 170), UI.box(Color("16202be0"), 0))
	add_child(plate)
	UI.place(UI.label(_title, 104, UI.GOLD, true), Rect2(0, 8, 1920, 150), plate)
	plate.scale.y = 0.0
	plate.pivot_offset = Vector2(960, 85)
	plate.create_tween().tween_property(plate, "scale:y", 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _wait(1.55)
	var out := plate.create_tween()
	out.tween_property(plate, "modulate:a", 0.0, 0.2)
	out.tween_callback(plate.queue_free)
	office.shot("base", false, 3.6)
	await _wait(0.55)
	for part in _hud_parts:
		part.create_tween().tween_property(part, "modulate:a", 1.0, 0.25)
	_take()


func _hide_hud() -> void:
	for part in _hud_parts:
		part.create_tween().tween_property(part, "modulate:a", 0.0, 0.2)
