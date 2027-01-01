extends SceneTree
## 진짜 마우스 입력으로 한 판을 끝까지 해 보고, 화면을 그림 파일로 남긴다.
## 실행: xvfb-run -s "-screen 0 1920x1080x24" godot --path . -s tests/ui_test.gd -- 저장할폴더 [win|lose]
## --fixed-fps 60과 함께 실행해야 한다. 저장하지 않는 화면은 그리지 않아서 빠르다.

var out := "/tmp/shots"
var main: Node
var shots := {}
var mode := "win"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		mode = args[1]
	RenderingServer.render_loop_enabled = false
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func snap(id: String) -> void:
	if shots.has(id):
		return
	shots[id] = true
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, id])
	RenderingServer.render_loop_enabled = false


func wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func move(to: Vector2, held := false) -> void:
	var e := InputEventMouseMotion.new()
	e.position = root.get_final_transform() * to
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(e)
	await process_frame


func press(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = root.get_final_transform() * at
	e.global_position = e.position
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	Input.parse_input_event(e)
	await process_frame


func click(at: Vector2) -> void:
	await move(at)
	await process_frame
	await press(at, true)
	await press(at, false)


func fail(why: String) -> void:
	printerr("실패: " + why)
	await snap("fail")
	quit(1)


func _run() -> void:
	await wait(0.8)
	await snap("01_title")
	await click(Vector2(960, 615))
	await wait(0.3)
	if not main.screen is BattleView:
		await fail("시작하기를 눌러도 전투가 열리지 않음")
		return
	if mode == "lose" and not await _check_controls():
		return
	var started := Engine.get_process_frames()
	while Engine.get_process_frames() - started < 60 * 900:
		if main.screen is BattleView:
			if not await _fight():
				return
		elif main.screen.has_node("Reward0"):
			await wait(0.9)
			await move(Vector2(960, 600))
			await wait(0.25)
			await snap("20_reward")
			var before: int = main.deck.size()
			await click(Vector2(960, 600))
			if main.deck.size() != before + 1:
				await fail("보상 카드가 덱에 들어가지 않음")
				return
		else:
			await wait(0.6)
			await snap("30_result")
			if (main.stage == 5) != (mode == "win"):
				await fail("결과가 예상과 다름")
				return
			print("한 판 완료: %d번째 전투까지, 덱 %d장, 저장한 화면 %d개" % [main.stage, main.deck.size(), shots.size()])
			quit(0)
			return
		await wait(0.1)
	await fail("시간 안에 한 판이 끝나지 않음")


func _fight() -> bool:
	var view: BattleView = main.screen
	var tag: String = view.battle.enemy_def.art
	# 모든 화면을 보기 위해, 턴마다 체력을 채우거나(win) 1로 만든다(lose).
	while is_instance_valid(view) and main.screen == view and view.battle.outcome == "":
		if not view.can_act():
			await wait(0.03)
			continue
		view.battle.hero.hp = 60 if mode == "win" else 1
		await wait(0.35)
		await snap("10_%s_turn%d" % [tag, mini(view.battle.turn, 2)])
		var options := view.hand.filter(func(v): return view.battle.can_play(v.card))
		if options.is_empty():
			await snap("11_%s_empty" % tag)
			var turn: int = view.battle.turn
			await click(Vector2(1715, 832))
			if view.battle.turn == turn and view.battle.outcome == "":
				await fail("턴 마치기 단추이 눌리지 않음")
				return false
			await wait(0.9)
			await snap("12_%s_enemy_turn" % tag)
			continue
		options.sort_custom(func(a, b): return view._is_attack(a) and not view._is_attack(b))
		var card: CardView = options[0]
		var slot: Vector2 = view._slot(view.hand.find(card), view.hand.size()) + Vector2(-50, 30)
		await move(slot)
		await wait(0.12)
		await snap("13_%s_hover" % tag)
		if view._hovered != card:
			await fail("마우스를 올린 카드가 아닌 다른 카드가 선택됨")
			return false
		var size_before: int = view.battle.hand.size()
		await press(slot, true)
		await move(Vector2(1100, 700), true)
		await move(Vector2(1390, 480), true)
		await wait(0.12)
		await snap("14_%s_aim" % tag)
		await press(Vector2(1390, 480), false)
		if view.battle.hand.has(card.card) and view.battle.hand.size() == size_before:
			await fail("끌어 올린 카드가 사용되지 않음: " + card.id)
			return false
		await wait(0.17)
		await snap("15_%s_hit" % tag)
	while is_instance_valid(view) and main.screen == view:
		await wait(0.05)
	return true


func key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame


## 메뉴, 카드 목록, 클릭 두 번으로 쓰기, 취소, 단축키를 확인한다.
func _check_controls() -> bool:
	var view: BattleView = main.screen
	while not view.can_act():
		await wait(0.05)
	await key(KEY_ESCAPE)
	await snap("40_menu")
	await key(KEY_E)
	if view.battle.turn != 1:
		await fail("메뉴가 떠 있는데 턴이 넘어감")
		return false
	await key(KEY_ESCAPE)
	await click(Vector2(1670, 32))
	await wait(0.2)
	await snap("41_deck")
	await key(KEY_ESCAPE)
	await wait(0.2)
	await click(Vector2(960, 1000))
	if view.held == null:
		await fail("카드를 눌러도 들리지 않음")
		return false
	await click(Vector2(960, 900))
	if view.held != null or view.battle.hand.size() != 5:
		await fail("아래쪽을 누르면 취소돼야 함")
		return false
	await click(Vector2(960, 1000))
	await click(Vector2(1390, 480))
	if view.battle.hand.size() != 4:
		await fail("클릭 두 번으로 카드가 사용되지 않음")
		return false
	await key(KEY_1)
	await click(Vector2(1390, 480))
	if view.battle.hand.size() != 3:
		await fail("숫자 키로 카드가 사용되지 않음")
		return false
	view.battle.hero.hp = 1
	view.battle.hero.block = 0
	await wait(0.5)
	await key(KEY_E)
	if view.battle.outcome != "lose":
		await fail("E 키로 턴이 끝나지 않음")
		return false
	return true
