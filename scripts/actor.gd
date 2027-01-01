class_name Actor
extends Node3D
## 관절이 있는 3D 등장인물. 관절마다 용수철이 달려 있어서, 자세만 정해 주면 탄력 있게 따라 움직인다.
## 각도는 도 단위의 (x, y, z). 팔은 아래로 내린 자세가 0이고 x가 음수면 앞으로 든다.

const SIDES := ["l", "r"]
const WEAVE := preload("res://assets/textures/weave_n.png")

static var _looks := {}  # 질감을 입힌 재질은 한 번만 만들어 함께 쓴다

var art := ""
var joints := {}
var home := Vector3.ZERO  # 평소에 서 있는 자리
var home_yaw := 0.0
var height := 2.4
var look_at_point := Vector3.ZERO
var mood := "calm"

var _rest := {}     # 관절의 원래 위치
var _angle := {}    # 지금 각도
var _speed := {}
var _goal := {}     # 가려는 각도
var _base := {}     # 가만히 있을 때의 자세
var _stiff := 130.0
var _damp := 0.5
var _hip := Vector3.ZERO
var _hip_speed := Vector3.ZERO
var _hip_goal := Vector3.ZERO
var _clock := randf() * 10.0
var _blink := 2.0
var _lid := 0.0
var _talk := 0.0
var _run := 0.0     # 0보다 크면 달리는 중
var _hover := 0.0
var _gaze := Vector2.ZERO
var _fallen := false
var _holding := 0.0 # 자세를 유지할 남은 시간
var _overlay: StandardMaterial3D
var _meshes: Array[MeshInstance3D] = []
var _walk: Tween


func _init(id: String) -> void:
	art = id
	var model: Node3D = load("res://assets/characters/%s.glb" % id).instantiate()
	add_child(model)
	model.scale = Vector3.ONE * (1.14 if id in ["messenger", "papers"] else 1.0)
	_collect(model)
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_overlay.albedo_color = Color(1, 1, 1, 0)
	height = {"hero": 2.62, "boss": 2.72, "messenger": 2.45, "papers": 2.5}[id]
	_base = _idle_pose()
	_goal = _base.duplicate()
	for id_ in joints:
		_angle[id_] = _base.get(id_, Vector3.ZERO)
		_speed[id_] = Vector3.ZERO
	feel("calm")


func _collect(node: Node) -> void:
	if node is Node3D and node.name != "Scene" and node.get_parent() != self:
		joints[String(node.name)] = node
		_rest[String(node.name)] = node.position
	if node is MeshInstance3D:
		_meshes.append(node)
		for i in node.mesh.get_surface_count():
			node.set_surface_override_material(i, _look(node.mesh.surface_get_material(i)))
	for child in node.get_children():
		_collect(child)


## 재질 이름을 보고 피부, 옷감, 머리카락의 질감을 더한다.
static func _look(source: BaseMaterial3D) -> BaseMaterial3D:
	var id := source.resource_name
	if _looks.has(id):
		return _looks[id]
	var m: BaseMaterial3D = source.duplicate()
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.6
	if id.begins_with("skin"):
		m.subsurf_scatter_enabled = true
		m.subsurf_scatter_strength = 0.35
		m.subsurf_scatter_skin_mode = true
		m.rim = 0.35
	elif id.begins_with("cloth"):
		m.normal_enabled = true
		m.normal_texture = WEAVE
		m.normal_scale = 0.3
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 5.0
		m.rim = 0.4
	elif id.begins_with("hair"):
		m.roughness = 0.38
		m.rim = 0.6
	elif id.begins_with("eye") or id.begins_with("mouth"):
		m.rim_enabled = false
	_looks[id] = m
	return m


func _idle_pose() -> Dictionary:
	match art:
		"hero": return {"torso": Vector3(7, 0, 0), "head": Vector3(-4, 0, 0), "arm_l": Vector3(8, 0, 12), "arm_r": Vector3(-14, 0, -13), "fore_l": Vector3(-22, 0, 0), "fore_r": Vector3(-48, 20, 0)}
		"boss": return {"torso": Vector3(-5, 0, 0), "head": Vector3(6, 0, 0), "arm_l": Vector3(4, 0, 17), "arm_r": Vector3(-38, 0, -20), "fore_l": Vector3(-25, 0, 0), "fore_r": Vector3(-88, 0, 12)}
		"messenger": return {"arm_l": Vector3(-10, 0, 38), "arm_r": Vector3(-10, 0, -38), "fore_l": Vector3(-60, 0, 20), "fore_r": Vector3(-60, 0, -20)}
	return {"arm_l": Vector3(-20, 0, 48), "arm_r": Vector3(-20, 0, -48), "fore_l": Vector3(-70, 0, 0), "fore_r": Vector3(-70, 0, 0)}


func place(at: Vector3, face_to: Vector3) -> void:
	home = at
	position = at
	var d := face_to - at
	home_yaw = atan2(d.x, d.z)
	rotation.y = home_yaw
	look_at_point = face_to + Vector3(0, 1.8, 0)


# ---------------------------------------------------------------- 움직임 계산

func _process(delta: float) -> void:
	_clock += delta
	_holding -= delta
	if _holding <= 0.0 and not _fallen:
		_goal = _base.duplicate()
		_hip_goal = Vector3.ZERO
		_stiff = 110.0
		_damp = 0.55
	# 빠른 용수철이 튀지 않도록 잘게 나눠 계산한다.
	var steps := clampi(ceili(delta / 0.008), 1, 12)
	var dt := delta / steps
	for s in steps:
		var drag := 2.0 * sqrt(_stiff) * _damp
		for id in joints:
			var v: Vector3 = _speed[id]
			v += ((_goal.get(id, Vector3.ZERO) - _angle[id]) * _stiff - v * drag) * dt
			_speed[id] = v
			_angle[id] += v * dt
		_hip_speed += ((_hip_goal - _hip) * _stiff - _hip_speed * drag) * dt
		_hip += _hip_speed * dt
	_apply(delta)


func _apply(delta: float) -> void:
	var breath := sin(_clock * 2.3)
	var sway := sin(_clock * 1.15)
	for id in joints:
		var a: Vector3 = _angle[id]
		match id:
			"torso": a += Vector3(breath * 1.1, sway * 1.6, sway * 0.8)
			"head": a += Vector3(breath * -1.2 + sin(_clock * 0.7) * 1.5, sin(_clock * 0.53) * 4.0, sway * -1.2)
			"arm_l", "arm_r": a += Vector3(sway * 2.0, 0, breath * (1.2 if id == "arm_l" else -1.2))
			"bag", "tie", "badge": a += Vector3(_speed.torso.x * -0.045 + breath * 0.8, 0, _speed.torso.z * -0.05 + _hip_speed.x * -6.0)
		if id.begins_with("leg") or id.begins_with("shin") or id.begins_with("pupil") or id.begins_with("lid") or id.begins_with("brow") or id.begins_with("mouth"):
			continue
		joints[id].rotation = a * (PI / 180.0)
	var bounce := Vector3.ZERO
	if _run > 0.0:
		bounce.y = absf(sin(_clock * 15.0)) * 0.11
	if art == "messenger":
		bounce.y += maxf(0.0, sin(_clock * 3.4)) * 0.05
	joints.hips.position = _rest.hips + _hip + bounce + Vector3(0, -0.025 - breath * 0.008, 0)
	_legs()
	_face(delta)


## 골반이 움직여도 발은 바닥에 붙어 있도록 무릎을 굽힌다. 달릴 때는 다리를 번갈아 흔든다.
func _legs() -> void:
	if _rest.get("leg_l") == null or art == "papers":
		return
	for side: String in SIDES:
		var leg: Node3D = joints["leg_" + side]
		var shin: Node3D = joints["shin_" + side]
		var flip := 1.0 if side == "l" else -1.0
		if _run > 0.0:
			var swing := sin(_clock * 15.0) * flip
			leg.rotation = Vector3(-swing * 0.95 - 0.15, 0, 0)
			shin.rotation = Vector3(0.35 + maxf(0.0, -cos(_clock * 15.0) * flip) * 1.3, 0, 0)
			continue
		var rest: Vector3 = _rest.hips + _rest["leg_" + side]
		var hip: Vector3 = joints.hips.position + _rest["leg_" + side]
		var upper := absf(_rest["shin_" + side].y)
		var lower := rest.y - upper
		var to: Vector3 = Vector3(rest.x + flip * 0.03, 0, rest.z + flip * 0.04) - hip
		var length := clampf(to.length(), absf(upper - lower) + 0.02, upper + lower - 0.001)
		var lean := atan2(to.z, -to.y)
		var open := acos(clampf((upper * upper + length * length - lower * lower) / (2 * upper * length), -1, 1))
		var knee := PI - acos(clampf((upper * upper + lower * lower - length * length) / (2 * upper * lower), -1, 1))
		leg.rotation = Vector3(-(lean + open), 0, atan2(to.x, -to.y))
		shin.rotation = Vector3(knee, 0, 0)


func _face(delta: float) -> void:
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.2, 4.5)
	_lid = lerpf(_lid, 1.0 if _blink < 0.0 else 0.0, 1.0 - exp(-delta * 45.0))
	var open: float = {"calm": -52.0, "angry": -40.0, "shock": -88.0, "tired": -24.0, "smug": -30.0, "pain": 12.0, "happy": -60.0}[mood]
	_talk -= delta
	if _talk > 0.0:
		_mouth("open" if fmod(_clock, 0.19) < 0.115 else "calm")
	else:
		_mouth({"calm": "calm", "angry": "grit", "shock": "open", "tired": "calm", "smug": "calm", "pain": "grit", "happy": "open"}[mood])
	var target := Vector2.ZERO
	var head: Node3D = joints.head
	if head.is_inside_tree():
		var local := head.global_transform.affine_inverse() * look_at_point
		target = Vector2(clampf(atan2(-local.y + 0.4, local.z), -0.3, 0.3), clampf(atan2(local.x, local.z), -0.45, 0.45))
	_gaze = _gaze.lerp(target, 1.0 - exp(-delta * 9.0))
	var brow: Array = {"calm": [0.0, 0.0], "angry": [-17.0, -0.035], "shock": [8.0, 0.07], "tired": [9.0, -0.01], "smug": [-12.0, 0.0], "pain": [14.0, -0.03], "happy": [6.0, 0.05]}[mood]
	for side: String in SIDES:
		var flip := 1.0 if side == "l" else -1.0
		joints["lid_" + side].rotation.x = lerpf(deg_to_rad(open), deg_to_rad(38.0), _lid)
		joints["pupil_" + side].rotation = Vector3(_gaze.x, _gaze.y, 0)
		var b: Node3D = joints["brow_" + side]
		b.rotation.z = lerp_angle(b.rotation.z, deg_to_rad(-brow[0] * flip), 1.0 - exp(-delta * 16.0))
		b.position.y = lerpf(b.position.y, _rest["brow_" + side].y + brow[1], 1.0 - exp(-delta * 16.0))


func _mouth(shape: String) -> void:
	for id: String in ["calm", "open", "grit"]:
		joints["mouth_" + id].visible = id == shape
	if art == "papers":  # 서류탑은 윗부분이 통째로 들썩이는 것이 입이다
		_goal["head"] = Vector3({"calm": -1.5, "open": -19.0, "grit": -5.0}[shape], 0, 0)


func feel(new_mood: String) -> void:
	mood = "smug" if new_mood == "calm" and art != "hero" else new_mood  # 적은 평소에도 능글맞다


func talk(seconds: float) -> void:
	_talk = seconds


# ---------------------------------------------------------------- 동작

## 자세를 잡는다. 적지 않은 관절은 평소 자세로 돌아간다.
func pose(angles: Dictionary, hold: float, hip := Vector3.ZERO, stiff := 260.0, damp := 0.5) -> void:
	_goal = _base.duplicate()
	_goal.merge(angles, true)
	_hip_goal = hip
	_holding = hold
	_stiff = stiff
	_damp = damp


func _after(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _go(to: Vector3, seconds: float, running := true) -> void:
	if _walk:
		_walk.kill()
	_run = 1.0 if running else 0.0
	var d := to - position
	if running and d.length() > 0.1:
		rotation.y = atan2(d.x, d.z)
	_walk = create_tween()
	_walk.tween_property(self, "position", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _walk.finished
	_run = 0.0


## 상대 앞까지 달려간다. motion이 "throw"처럼 멀리서 하는 동작이면 제자리에서 준비만 한다.
func approach(motion: String, target: Actor) -> void:
	feel("angry")
	if motion in ["dash", "slam"]:
		pose({"torso": Vector3(16, 0, 0), "arm_l": Vector3(-50, 0, 14), "arm_r": Vector3(50, 0, -14), "fore_l": Vector3(-95, 0, 0), "fore_r": Vector3(-95, 0, 0)}, 0.6)
		var away := (position - target.position).normalized()
		await _go(target.position + away * (1.55 if target.art != "boss" else 1.75), 0.3)
	else:
		pose({"torso": Vector3(-10, -34, 0), "arm_r": Vector3(60, 0, -40), "fore_r": Vector3(-105, 0, 0), "arm_l": Vector3(-55, 0, 10)}, 0.5, Vector3(0, -0.06, -0.1))
		await _after(0.14)


## 한 번 때린다. 닿는 순간에 끝난다.
func swing(motion: String, index: int, target: Actor, item := "") -> void:
	var side := "r" if index % 2 == 0 else "l"
	var other := "l" if side == "r" else "r"
	var s := -1.0 if side == "r" else 1.0
	match motion:
		"dash":
			pose({"torso": Vector3(-4, s * 38, 0), "arm_" + side: Vector3(28, 0, s * 42), "fore_" + side: Vector3(-120, 0, 0), "arm_" + other: Vector3(-60, 0, -s * 8)}, 0.3, Vector3(0, -0.1, -0.12), 520.0)
			await _after(0.11)
			pose({"torso": Vector3(14, -s * 34, 0), "head": Vector3(-10, s * 20, 0), "arm_" + side: Vector3(-96, 0, s * 4), "fore_" + side: Vector3(-4, 0, 0), "arm_" + other: Vector3(40, 0, -s * 22)}, 0.34, Vector3(0, -0.06, 0.26), 900.0, 0.42)
			await _after(0.06)
		"slam":
			pose({"torso": Vector3(-22, 0, 0), "arm_l": Vector3(-172, 0, 10), "arm_r": Vector3(-172, 0, -10), "fore_l": Vector3(-24, 0, 0), "fore_r": Vector3(-24, 0, 0)}, 0.5, Vector3(0, 0.34, -0.1), 300.0)
			await _after(0.27)
			pose({"torso": Vector3(46, 0, 0), "head": Vector3(-24, 0, 0), "arm_l": Vector3(-66, 0, 8), "arm_r": Vector3(-66, 0, -8), "fore_l": Vector3(-6, 0, 0), "fore_r": Vector3(-6, 0, 0)}, 0.45, Vector3(0, -0.24, 0.22), 1100.0, 0.42)
			await _after(0.07)
		"stare":
			feel("smug")
			pose({"torso": Vector3(22, 0, 0), "head": Vector3(-8, 0, 0), "arm_l": Vector3(18, 0, 34), "arm_r": Vector3(18, 0, -34), "fore_l": Vector3(-75, 0, -40), "fore_r": Vector3(-75, 0, 40)}, 0.6, Vector3(0, -0.05, 0.16))
			await _after(0.3)
		"breath":
			pose({"torso": Vector3(-14, 0, 0), "head": Vector3(-20, 0, 0)}, 0.3, Vector3(0, 0.03, -0.04))
			await _after(0.2)
			feel("shock")
			pose({"torso": Vector3(24, 0, 0), "head": Vector3(6, 0, 0), "arm_l": Vector3(20, 0, 16), "arm_r": Vector3(20, 0, -16), "fore_r": Vector3(-10, 0, 0)}, 0.5, Vector3(0, -0.08, 0.1))
			await _throw("puff", target, 0.26, joints.head.global_position + global_basis.z * 0.5)
		_:
			pose({"torso": Vector3(-8, s * 36, 0), "arm_" + side: Vector3(64, 0, s * 44), "fore_" + side: Vector3(-110, 0, 0), "arm_" + other: Vector3(-70, 0, 0)}, 0.3, Vector3(0, -0.06, -0.1), 620.0)
			await _after(0.085)
			pose({"torso": Vector3(18, -s * 30, 0), "arm_" + side: Vector3(-104, 0, 0), "fore_" + side: Vector3(-8, 0, 0), "arm_" + other: Vector3(36, 0, -s * 20)}, 0.3, Vector3(0, -0.06, 0.16), 900.0, 0.45)
			await _throw(item if item != "" else "folder", target, 0.17, joints["fore_" + side].global_position + global_basis.z * 0.3)


func _throw(item: String, target: Actor, seconds: float, from: Vector3) -> void:
	var thing: Node3D = load("res://assets/models/%s.glb" % item).instantiate()
	get_parent().add_child(thing)
	thing.global_position = from
	var to := target.chest() + Vector3(randf_range(-0.25, 0.25), randf_range(-0.15, 0.3), 0)
	var spin := Vector3(randf_range(-7, 7), randf_range(-9, 9), randf_range(-7, 7)) if item != "puff" else Vector3.ZERO
	var arc := 0.35
	var t := thing.create_tween()
	t.tween_method(func(k: float):
		thing.global_position = from.lerp(to, k) + Vector3(0, sin(k * PI) * arc, 0)
		thing.rotation = spin * k
		thing.scale = Vector3.ONE * lerpf(0.9, 2.0 if item == "puff" else 1.25, k), 0.0, 1.0, seconds)
	await t.finished
	thing.queue_free()


## 공격을 마치고 제자리로 돌아간다.
func retreat() -> void:
	feel("calm")
	if position.distance_to(home) > 0.1:
		await _go(home, 0.32)
		rotation.y = home_yaw


func hit(strength: float, tint := Color.WHITE) -> void:
	flash(tint, 0.55)
	var was := mood
	feel("pain")
	var side := randf_range(-1, 1)
	pose({"torso": Vector3(-30, side * 20, side * 8) * strength, "head": Vector3(-26, side * 30, 0) * strength, "arm_l": Vector3(-46 * strength, 0, 52), "arm_r": Vector3(-46 * strength, 0, -52), "fore_l": Vector3(-30, 0, 0), "fore_r": Vector3(-30, 0, 0)}, 0.2, Vector3(0, -0.1, -0.24) * strength, 620.0, 0.4)
	get_tree().create_timer(0.5).timeout.connect(func(): if mood == "pain": feel("calm" if was == "pain" else was))


func guard() -> void:
	feel("tired")
	if art == "hero":  # 귀를 막고 못 들은 척
		pose({"torso": Vector3(4, 0, 0), "head": Vector3(6, -14, 0), "arm_l": Vector3(-12, 0, 104), "arm_r": Vector3(-12, 0, -104), "fore_l": Vector3(-8, 0, 104), "fore_r": Vector3(-8, 0, -104)}, 0.75, Vector3(0, -0.05, 0))
	else:
		pose({"torso": Vector3(10, 0, 0), "arm_l": Vector3(-82, 0, -16), "arm_r": Vector3(-82, 0, 16), "fore_l": Vector3(-82, -50, 0), "fore_r": Vector3(-82, 50, 0)}, 0.8, Vector3(0, -0.08, 0))
	get_tree().create_timer(0.8).timeout.connect(func(): if mood == "tired": feel("calm"))


func cheer(hold := 0.8) -> void:
	feel("happy")
	pose({"torso": Vector3(-10, 0, 0), "head": Vector3(-12, 0, 0), "arm_l": Vector3(-165, 0, 26), "arm_r": Vector3(-165, 0, -26), "fore_l": Vector3(-18, 0, 0), "fore_r": Vector3(-18, 0, 0)}, hold, Vector3(0, 0.03, 0), 340.0, 0.35)
	if hold < 2.0:
		get_tree().create_timer(hold).timeout.connect(func(): if mood == "happy": feel("calm"))


## 상태가 바뀔 때의 작은 몸짓.
func react(good: bool) -> void:
	if good:
		pose({"torso": Vector3(-8, 0, 0), "head": Vector3(-8, 0, 0), "arm_l": Vector3(-30, 0, 30), "arm_r": Vector3(-118, 0, -16), "fore_r": Vector3(-72, 0, 0), "fore_l": Vector3(-85, 0, 0)}, 0.5, Vector3(0, 0.02, 0), 340.0, 0.4)
	else:
		feel("shock")
		pose({"torso": Vector3(-12, 0, 0), "head": Vector3(-6, 10, 0), "arm_l": Vector3(-40, 0, 46), "arm_r": Vector3(-40, 0, -46), "fore_l": Vector3(-70, 0, 0), "fore_r": Vector3(-70, 0, 0)}, 0.45, Vector3(0, -0.04, -0.08), 420.0, 0.4)
		get_tree().create_timer(0.7).timeout.connect(func(): if mood == "shock": feel("calm"))


## 말하면서 손짓한다.
func speak(seconds: float) -> void:
	talk(seconds)
	if art == "boss":
		pose({"torso": Vector3(12, 0, 0), "head": Vector3(-4, 8, 4), "arm_r": Vector3(-112, 0, -6), "fore_r": Vector3(-22, 0, 0), "arm_l": Vector3(16, 0, 34), "fore_l": Vector3(-70, 0, -30)}, seconds, Vector3(0, 0, 0.12), 240.0, 0.4)
	else:
		pose({"torso": Vector3(10, 0, 0), "arm_l": Vector3(-60, 0, 40), "arm_r": Vector3(-60, 0, -40), "fore_l": Vector3(-60, 0, 0), "fore_r": Vector3(-60, 0, 0)}, seconds, Vector3(0, 0.04, 0.1), 240.0, 0.35)


func die() -> void:
	_fallen = true
	feel("pain")
	flash(Color.WHITE, 0.9)
	pose({"torso": Vector3(-24, 0, 10), "head": Vector3(-34, 20, 0), "arm_l": Vector3(-130, 0, 60), "arm_r": Vector3(-130, 0, -60)}, 99.0, Vector3.ZERO, 300.0, 0.4)
	var t := create_tween().set_parallel()
	t.tween_property(self, "position", position - global_basis.z * 1.5, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(self, "rotation:x", -PI / 2 * 0.96, 0.75).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	t.tween_property(self, "position:y", 0.22, 0.75)


func flash(tint: Color, amount: float) -> void:
	for m in _meshes:
		m.material_overlay = _overlay
	_overlay.albedo_color = Color(tint, amount)
	var t := create_tween()
	t.tween_property(_overlay, "albedo_color:a", 0.0, 0.2)
	t.tween_callback(func():
		for m in _meshes:
			m.material_overlay = null)


func chest() -> Vector3:
	return global_position + Vector3(0, height * 0.55, 0)


func top() -> Vector3:
	return home + Vector3(0, height, 0)
