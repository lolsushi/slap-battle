extends Control
## 제목 -> 전투 -> 카드 보상 -> ... -> 결과로 이어지는 전체 흐름.

var screen: Control
var office := Office.new()
var deck: Array = []
var hp := 0
var stage := 0
var rng := RandomNumberGenerator.new()

var _holder := Control.new()
var _top := Control.new()
var _top_text: Label
var _overlay: Control
var _fade := ColorRect.new()
var _seen_hints := false
var _turns := 0
var _started := 0


func _ready() -> void:
	rng.randomize()
	theme = UI.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Sfx.new())
	add_child(office)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_holder, Rect2(0, 0, 1920, 1080), self)
	_build_top()
	_fade.color = Color("1f2d3a")
	_fade.z_index = 90
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(_fade, Rect2(0, 0, 1920, 1080), self)
	show_title()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F11:
				var full := get_window().mode == Window.MODE_FULLSCREEN
				get_window().mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
			KEY_M:
				Sfx.toggle_mute()
			KEY_ESCAPE:
				if _overlay:
					close_overlay()
				elif _top.visible:
					_show_menu()


func _build_top() -> void:
	UI.place(_top, Rect2(0, 0, 1920, 64), self)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(UI.panel(Rect2(0, 0, 1920, 64), UI.box(Color("1f2d3ae6"), 0)))
	_top_text = UI.place(UI.label("", 27), Rect2(560, 0, 800, 64), _top)
	var deck_button := UI.button("내 덱", 24, false)
	UI.place(deck_button, Rect2(1600, 6, 140, 52), _top)
	deck_button.pressed.connect(func(): show_cards("내 덱 (%d장)" % deck.size(), deck))
	var menu := UI.button("메뉴", 24, false)
	UI.place(menu, Rect2(1755, 6, 140, 52), _top)
	menu.pressed.connect(_show_menu)


func _switch(next: Control) -> void:
	close_overlay()
	_fade.color.a = 1.0
	if screen:
		screen.queue_free()
	screen = next
	_holder.add_child(next)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.35)


func _blank() -> Control:
	var c := Control.new()
	c.size = Vector2(1920, 1080)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


# ---------------------------------------------------------------- 화면

func show_title() -> void:
	_top.visible = false
	var s := _blank()
	_switch(s)
	office.set_time(17, 30)
	office.shot("title", true)
	var boss := Actor.new("boss")
	var hero := Actor.new("hero")
	for pair: Array in [[boss, Vector3(1.75, 0, -1.3)], [hero, Vector3(-1.75, 0, 0.6)]]:
		office.add_child(pair[0])
		pair[0].place(pair[1], Vector3(0.1, 0, 5.0))
		s.tree_exiting.connect(pair[0].queue_free)
	hero.look_at_point = Vector3(0.3, 1.6, 4.6)
	boss.look_at_point = Vector3(-1.75, 2.0, 0.6)
	boss.feel("angry")
	UI.place(UI.label("퇴근 사수", 190, UI.GOLD, true, 36), Rect2(360, 130, 1200, 220), s)
	UI.place(UI.label("정시에 나가고 싶다면, 전부 받아쳐라!", 34, UI.PAPER, false, 10), Rect2(360, 365, 1200, 50), s)
	UI.place(UI.label("시험판 %s" % UI.version(), 22, UI.PAPER, false, 8), Rect2(1600, 1030, 300, 36), s)
	var start := UI.button("시작하기", 50)
	UI.place(start, Rect2(800, 560, 320, 110), s)
	start.pressed.connect(start_run)
	var leave := UI.button("끝내기", 32, false)
	UI.place(leave, Rect2(850, 695, 220, 72), s)
	leave.pressed.connect(func(): get_tree().quit())
	s.add_child(UI.panel(Rect2(430, 980, 1060, 56), UI.box(Color("16202bb0"), 28)))
	UI.place(UI.label("카드: 위로 끌어 올리기   ·   턴 마치기: E   ·   전체 화면: F11   ·   소리 끄기: M", 24, UI.PAPER), Rect2(260, 985, 1400, 40), s)


func start_run() -> void:
	deck = GameData.run.starter_deck.duplicate()
	hp = int(GameData.run.hero.hp)
	stage = 0
	_turns = 0
	_started = Time.get_ticks_msec()
	_start_battle()


func _enemy_title(index: int) -> String:
	var setup: Dictionary = GameData.run.battles[index]
	return setup.get("title", "") + GameData.enemies[setup.enemy].name


func _start_battle() -> void:
	_top.visible = true
	_top_text.text = "%s   ·   %s   ·   남은 고비 %d" % [GameData.run.battles[stage].clock, _enemy_title(stage), GameData.run.battles.size() - stage]
	office.set_time(17, int(GameData.run.battles[stage].clock.get_slice(":", 1)))
	var view := BattleView.new()
	view.office = office
	view.show_hints = not _seen_hints
	_seen_hints = true
	_switch(view)
	Sfx.play("ding", 0.0)
	view.pile_opened.connect(show_cards)
	view.finished.connect(_on_battle_finished)
	view.setup(Battle.new(deck, hp, GameData.run.battles[stage], rng.randi()), _enemy_title(stage))


func _on_battle_finished(outcome: String) -> void:
	var battle: Battle = screen.battle
	_turns += battle.turn
	if outcome == "lose":
		_show_result(false)
		return
	var healed := mini(int(GameData.run.hero.hp), battle.hero.hp + int(GameData.run.hero.heal_after_win)) - int(battle.hero.hp)
	hp = battle.hero.hp + healed
	stage += 1
	if stage >= GameData.run.battles.size():
		_show_result(true)
	else:
		_show_reward(healed)


func _show_reward(healed: int) -> void:
	_top_text.text = "멘탈 %d / %d" % [hp, int(GameData.run.hero.hp)]
	var s := _blank()
	_switch(s)
	s.add_child(UI.panel(Rect2(0, 64, 1920, 1016), UI.box(Color("1f2d3ab3"), 0)))
	UI.place(UI.label("받아쳤어요! 덱에 넣을 카드를 골라주세요", 64, UI.GOLD, true, 20), Rect2(260, 130, 1400, 100), s)
	UI.place(UI.label("숨 좀 돌리며 멘탈을 %d 회복했어요.   다음 상대: %s" % [healed, _enemy_title(stage)], 30, UI.PAPER, false, 10), Rect2(260, 235, 1400, 50), s)
	var ids := GameData.roll_rewards(rng)
	for i in ids.size():
		var view := CardView.new(ids[i])
		view.name = "Reward%d" % i
		view.mouse_filter = Control.MOUSE_FILTER_STOP
		view.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		UI.place(view, Rect2(Vector2(560 + i * 400, 600) - CardView.SIZE / 2, CardView.SIZE), s)
		view.scale = Vector2.ZERO
		view.create_tween().tween_property(view, "scale", Vector2(1.45, 1.45), 0.35).set_delay(0.2 + i * 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		view.mouse_entered.connect(_lift.bind(view, true))
		view.mouse_exited.connect(_lift.bind(view, false))
		view.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_take_reward(ids[i]))
	var skip := UI.button("받지 않고 넘어가기", 30, false)
	UI.place(skip, Rect2(800, 940, 320, 76), s)
	skip.pressed.connect(_take_reward.bind(""))


func _lift(view: CardView, up: bool) -> void:
	view.glow.visible = up
	if up:
		Sfx.play("hover")
	view.create_tween().tween_property(view, "scale", Vector2.ONE * (1.6 if up else 1.45), 0.12)


func _take_reward(id: String) -> void:
	if screen.has_meta("done"):
		return
	screen.set_meta("done", true)
	if id != "":
		deck.append(id)
		Sfx.play("buff", 0.0)
	_start_battle()


func _show_result(won: bool) -> void:
	_top.visible = false
	var s := _blank()
	_switch(s)
	s.add_child(UI.panel(Rect2(0, 0, 1920, 1080), UI.box(Color("1f2d3a66"), 0)))
	office.shot("title", true)
	var hero := Actor.new("hero")
	office.add_child(hero)
	s.tree_exiting.connect(hero.queue_free)
	hero.place(Vector3(-1.95, 0, 0.3), Vector3(0.1, 0, 5.0))
	hero.look_at_point = Vector3(0.0, 1.4, 4.6)
	if won:
		hero.cheer(9999.0)
	else:
		hero.guard()
		hero.feel("pain")
		var boss := Actor.new("boss")
		office.add_child(boss)
		s.tree_exiting.connect(boss.queue_free)
		boss.place(Vector3(2.35, 0, -0.9), Vector3(-0.3, 0, 5.0))
	UI.place(UI.label("칼퇴 성공!" if won else "오늘도 야근…", 130, UI.GOLD if won else UI.RED, true, 30), Rect2(260, 240, 1400, 180), s)
	var seconds := (Time.get_ticks_msec() - _started) / 1000
	var facts := "%d분 %d초   ·   %d턴   ·   덱 %d장" % [seconds / 60, seconds % 60, _turns, deck.size()]
	if not won:
		facts = "%s, %s에게 붙잡혔어요\n" % [GameData.run.battles[stage].clock, _enemy_title(stage)] + facts
	UI.place(UI.label(facts, 36, UI.PAPER, false, 10), Rect2(260, 440, 1400, 110), s)
	var again := UI.button("한 판 더", 50)
	UI.place(again, Rect2(790, 620, 340, 110), s)
	again.pressed.connect(start_run)
	var home := UI.button("처음 화면으로", 32, false)
	UI.place(home, Rect2(820, 755, 280, 76), s)
	home.pressed.connect(show_title)


# ---------------------------------------------------------------- 겹쳐 뜨는 창

func _open_overlay() -> Control:
	close_overlay()
	_overlay = Control.new()
	_overlay.z_index = 100  # 손패(z_index 최대 50)보다 위
	UI.place(_overlay, Rect2(0, 0, 1920, 1080), self)
	if screen is BattleView:
		screen.blocked = true
		screen._cancel()
	var shade := UI.panel(Rect2(0, 0, 1920, 1080), UI.box(Color("1f2d3aeb"), 0))
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(shade)
	return _overlay


func close_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null
		if screen is BattleView:
			screen.blocked = false


func show_cards(title: String, ids: Array) -> void:
	var o := _open_overlay()
	UI.place(UI.label(title, 56, UI.GOLD, true), Rect2(260, 50, 1400, 90), o)
	var scroll := ScrollContainer.new()
	UI.place(scroll, Rect2(240, 160, 1460, 770), o)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 24)
	scroll.add_child(grid)
	for id in ids:
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(220, 330)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.add_child(cell)
		var view := CardView.new(id)
		view.position = Vector2(14, 16)
		cell.add_child(view)
	if ids.is_empty():
		UI.place(UI.label("아직 카드가 없어요", 34), Rect2(260, 460, 1400, 60), o)
	var close := UI.button("닫기", 34)
	UI.place(close, Rect2(850, 955, 220, 80), o)
	close.pressed.connect(close_overlay)


func _show_menu() -> void:
	var o := _open_overlay()
	UI.place(UI.label("잠깐 멈춤", 90, UI.GOLD, true), Rect2(260, 220, 1400, 130), o)
	var items := [["계속하기", close_overlay], ["그래픽: " + office.quality_name(), func(): office.next_quality(); _show_menu()], ["처음 화면으로", show_title], ["게임 끝내기", func(): get_tree().quit()]]
	for i in items.size():
		var b := UI.button(items[i][0], 38, i == 0)
		UI.place(b, Rect2(730, 390 + i * 122, 460, 96), o)
		b.pressed.connect(items[i][1])
