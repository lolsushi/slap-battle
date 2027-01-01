class_name FighterView
extends Node2D
## 등장인물 한 명의 체력바와 상태 표시. 움직임은 3D Actor에 맡긴다.

const BAR := Vector2(300, 30)

var office: Office
var actor: Actor
var state := {}
var pinned := Vector2.ZERO  # 정해 두면 화면의 이 자리에 고정되고, 아니면 발밑을 따라다닌다

var _hud := Node2D.new()
var _bar: Panel
var _trail: Panel
var _hp_text: Label
var _block: Control
var _block_text: Label
var _statuses := HBoxContainer.new()


func setup(art: String, title: String, in_office: Office, at: Vector3, face_to: Vector3) -> void:
	office = in_office
	actor = Actor.new(art)
	office.add_child(actor)
	actor.place(at, face_to)
	add_child(_hud)
	var back := UI.box(Color("16202bcc"), 20)
	_hud.add_child(UI.panel(Rect2(-16, -14, BAR.x + 32, 84), back))
	_hud.add_child(UI.panel(Rect2(Vector2(-4, -4), BAR + Vector2(8, 8)), UI.box(UI.INK, 16)))
	_trail = UI.panel(Rect2(Vector2.ZERO, BAR), UI.box(Color("ffe28a"), 12))
	_bar = UI.panel(Rect2(Vector2.ZERO, BAR), UI.box(Color("e6464f"), 12))
	_hud.add_child(_trail)
	_hud.add_child(_bar)
	_hp_text = UI.place(UI.label("", 22, Color.WHITE, false, 8), Rect2(0, -2, BAR.x, BAR.y), _hud)
	UI.place(UI.label(title, 23, UI.PAPER, true), Rect2(0, 34, BAR.x, 32), _hud)
	_block = Control.new()
	_hud.add_child(_block)
	_block.position = Vector2(-40, -18)
	_block.pivot_offset = Vector2(33, 33)
	UI.picture("res://assets/icons/block.svg", Rect2(0, 0, 66, 66), _block)
	_block_text = UI.place(UI.label("", 27, Color.WHITE, true, 10), Rect2(0, -2, 66, 66), _block)
	_block.visible = false
	_hud.add_child(_statuses)
	_statuses.position = Vector2(0, 74)
	_statuses.size = Vector2(BAR.x, 46)
	_statuses.alignment = BoxContainer.ALIGNMENT_CENTER
	_statuses.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_process(0.0)


func _process(_delta: float) -> void:
	var at := pinned
	if pinned == Vector2.ZERO:
		at = office.on_screen(actor.home) + Vector2(0, 26)
		at = at.clamp(Vector2(190, 200), Vector2(1730, 700))
	_hud.position = at - Vector2(BAR.x / 2, 0)


func _exit_tree() -> void:
	if is_instance_valid(actor):
		actor.queue_free()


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


## 화면에서 본 가슴 위치. 숫자와 효과를 여기에 띄운다.
func center() -> Vector2:
	return office.on_screen(actor.chest())


func head() -> Vector2:
	return office.on_screen(actor.top())
