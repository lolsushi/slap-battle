class_name FighterView
extends Node2D
## 캐릭터의 체력바, 상태 표시와 맞고 때리는 움직임. 그림 자체는 3D 공간의 Actor가 그린다.
## 원점은 화면에서 본 발밑이고, body는 움직임을 계산해 Actor에 전하는 틀이다.

const BAR := Vector2(300, 30)

var facing := 1.0
var height := 400.0
var state := {}
var body := Node2D.new()
var actor: Actor
var office: Office

var _flash_amount := 0.0
var _flash_tint := Color.WHITE
var _breath := randf() * TAU
var _bar: Panel
var _trail: Panel
var _hp_text: Label
var _block: Control
var _block_text: Label
var _statuses := HBoxContainer.new()
var _move: Tween
var _squash := Vector2.ONE
var _dead := false


func setup(art: String, title: String, face: float, in_office: Office, at: Vector3) -> void:
	facing = face
	office = in_office
	actor = Actor.new(art)
	actor.position = at
	office.add_child(actor)
	height = actor.pixel_height
	add_child(body)
	_follow()

	var hud := Node2D.new()
	hud.position = Vector2(-BAR.x / 2, 28)
	add_child(hud)
	hud.add_child(UI.panel(Rect2(Vector2(-4, -4), BAR + Vector2(8, 8)), UI.box(UI.INK, 16)))
	_trail = UI.panel(Rect2(Vector2.ZERO, BAR), UI.box(Color("ffe28a"), 12))
	_bar = UI.panel(Rect2(Vector2.ZERO, BAR), UI.box(Color("e6464f"), 12))
	hud.add_child(_trail)
	hud.add_child(_bar)
	_hp_text = UI.place(UI.label("", 22, Color.WHITE, false, 8), Rect2(0, -2, BAR.x, BAR.y), hud)
	UI.place(UI.label(title, 24, UI.PAPER, true, 8), Rect2(0, 32, BAR.x, 34), hud)
	_block = Control.new()
	hud.add_child(_block)
	_block.position = Vector2(-34, -16)
	_block.pivot_offset = Vector2(31, 31)
	UI.picture("res://assets/icons/block.svg", Rect2(0, 0, 62, 62), _block)
	_block_text = UI.place(UI.label("", 26, Color.WHITE, true, 10), Rect2(0, -2, 62, 62), _block)
	_block.visible = false
	hud.add_child(_statuses)
	_statuses.position = Vector2(0, 70)
	_statuses.size = Vector2(BAR.x, 46)
	_statuses.alignment = BoxContainer.ALIGNMENT_CENTER
	_statuses.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_breath += delta * 2.2
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-delta * 12.0))
	if not _dead:
		body.scale = _squash * Vector2(1.0 - sin(_breath) * 0.008, 1.0 + sin(_breath) * 0.018)
	_follow()


func _exit_tree() -> void:
	if is_instance_valid(actor):
		actor.queue_free()


func _follow() -> void:
	position = office.on_screen(actor.global_position)
	actor.body.position.x = body.position.x * Actor.METERS_PER_PIXEL
	actor.body.rotation.z = -body.rotation
	actor.body.scale = Vector3(body.scale.x, body.scale.y, 1.0)
	actor.material.set_shader_parameter("flash", _flash_amount)
	actor.material.set_shader_parameter("tint", _flash_tint)
	actor.set_fade(body.modulate.a)
	actor.contact.position.x = actor.body.position.x


func set_state(now: Dictionary, instant := false) -> void:
	var before := state
	state = now
	var width: float = BAR.x * float(now.hp) / now.max_hp
	_bar.visible = now.hp > 0
	_bar.size.x = maxf(width, 20)
	_hp_text.text = "%d / %d" % [now.hp, now.max_hp]
	if instant:
		_trail.size.x = width
	elif before.get("hp", -1) != now.hp:
		var t := create_tween()
		t.tween_interval(0.3)
		t.tween_property(_trail, "size:x", width, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_bar.add_theme_stylebox_override("panel", UI.box(Color("4f9be6") if now.block > 0 else Color("e6464f"), 12))
	_block.visible = now.block > 0
	_block_text.text = str(now.block)
	if now.block > before.get("block", 0):
		_block.scale = Vector2(1.7, 1.7)
		create_tween().tween_property(_block, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var changed := false
	for kind in UI.STATUS:
		changed = changed or before.get(kind, -1) != now[kind]
	if changed:
		_rebuild_statuses(before)


func _rebuild_statuses(before: Dictionary) -> void:
	for child in _statuses.get_children():
		_statuses.remove_child(child)
		child.queue_free()
	for kind in UI.STATUS:
		if state[kind] == 0:
			continue
		var chip := Control.new()
		chip.custom_minimum_size = Vector2(62, 46)
		chip.pivot_offset = Vector2(31, 23)
		chip.tooltip_text = "%s %d\n%s" % [UI.STATUS[kind][0], state[kind], UI.STATUS[kind][1]]
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		UI.picture("res://assets/icons/%s.svg" % kind, Rect2(0, 2, 40, 40), chip)
		UI.place(UI.label(str(state[kind]), 26, Color.WHITE, true, 9), Rect2(26, 10, 38, 38), chip)
		_statuses.add_child(chip)
		if state[kind] > before.get(kind, 0):
			chip.scale = Vector2(1.6, 1.6)
			chip.create_tween().tween_property(chip, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 몸을 뒤로 뺐다가 앞으로 내지르는 동작. 닿는 순간까지 기다린다.
func lunge() -> void:
	_restart_move()
	_move.tween_property(body, "position:x", -26.0 * facing, 0.07).set_ease(Tween.EASE_OUT)
	_move.tween_property(body, "position:x", 120.0 * facing, 0.07).set_ease(Tween.EASE_IN)
	_move.tween_property(body, "position:x", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(0.14).timeout


func hit(strength: float, tint := Color.WHITE) -> void:
	_flash(tint, 0.9)
	_squash = Vector2(1.0 + 0.16 * strength, 1.0 - 0.14 * strength)
	_restart_move()
	body.position.x = -50.0 * strength * facing
	body.rotation = -0.09 * strength * facing
	_move.set_parallel()
	_move.tween_property(body, "position:x", 0.0, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_move.tween_property(body, "rotation", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func cast(tint: Color) -> void:
	_flash(tint, 0.55)
	_squash = Vector2(0.93, 1.1)


func die() -> void:
	_dead = true
	_restart_move()
	_flash(Color.WHITE, 1.0)
	_move.set_parallel()
	_move.tween_property(body, "rotation", -0.5 * facing, 0.7).set_ease(Tween.EASE_IN)
	_move.tween_property(body, "scale", Vector2(0.75, 0.75), 0.7)
	_move.tween_property(body, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)


func center() -> Vector2:
	return position + Vector2(0, -height * 0.5)


func _flash(tint: Color, amount: float) -> void:
	_flash_tint = tint
	_flash_amount = amount
	create_tween().tween_property(self, "_flash_amount", 0.0, 0.22)


func _restart_move() -> void:
	if _move:
		_move.kill()
	body.position = Vector2.ZERO
	body.rotation = 0.0
	_move = create_tween()
