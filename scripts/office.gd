class_name Office
extends Node3D
## 3D 사무실. 소품 배치, 햇빛과 그림자, 카메라 움직임을 맡는다. 1 단위가 1미터다.

const HERO_AT := Vector3(-2.62, 0, 0)
const ENEMY_AT := Vector3(2.6, 0, 0)
const CAMERA_AT := Vector3(0.3, 2.5, 9.1)
const LOOK_AT := Vector3(0.3, 0.84, 0)
const FOV := 35.0
const BACK := -5.6  # 뒷벽 위치
const PROP_SCALE := 1.35

var camera := Camera3D.new()
var lean := 0.0  # -1이면 내 쪽, 1이면 적 쪽으로 카메라가 살짝 기운다
var shake := 0.0

var _env := Environment.new()
var _sun := DirectionalLight3D.new()
var _mouse := Vector2.ZERO
var _look := Vector2.ZERO
var _lean_now := 0.0
var _zoom := 0.0
var _clock := 0.0
var _hour_hand: Node3D
var _minute_hand: Node3D
var _sky: ShaderMaterial


func _ready() -> void:
	_build_light()
	_build_room()
	_build_city()
	_place_props()
	camera.fov = FOV
	camera.far = 120.0
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = 11.5
	lens.dof_blur_far_transition = 9.0
	lens.dof_blur_amount = 0.05
	camera.attributes = lens
	add_child(camera)
	_move_camera()
	set_time(17, 30)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse = (event.position / Vector2(1920, 1080) - Vector2(0.5, 0.5)).clampf(-0.5, 0.5)


func _process(delta: float) -> void:
	_clock += delta
	_look = _look.lerp(_mouse, 1.0 - exp(-delta * 3.0))
	_lean_now = lerpf(_lean_now, lean, 1.0 - exp(-delta * 5.0))
	_zoom = lerpf(_zoom, 0.0, 1.0 - exp(-delta * 6.0))
	_move_camera()


func _move_camera() -> void:
	var drift := Vector3(sin(_clock * 0.35) * 0.06, sin(_clock * 0.5) * 0.03, 0)
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * Actor.METERS_PER_PIXEL
	camera.position = CAMERA_AT + drift + Vector3(_look.x * 0.9 + _lean_now * 0.35, -_look.y * 0.35, 0)
	camera.look_at_from_position(camera.position, LOOK_AT + Vector3(_lean_now * 0.18, 0, 0))
	camera.position += jolt
	camera.fov = FOV - _zoom


## 세게 맞는 순간 카메라가 훅 다가간다.
func punch(strength: float) -> void:
	_zoom = maxf(_zoom, strength)


func on_screen(at: Vector3) -> Vector2:
	# 창 크기와 상관없이 설계 크기(1920x1080) 좌표로 돌려준다.
	return camera.unproject_position(at)


## 벽시계를 맞추고, 시간이 흐를수록 해를 낮고 붉게 만든다.
func set_time(hour: int, minute: int) -> void:
	_minute_hand.rotation.z = -TAU * minute / 60.0
	_hour_hand.rotation.z = -TAU * (hour % 12 + minute / 60.0) / 12.0
	var late := clampf((minute - 30) / 30.0, 0.0, 1.0)
	_sun.rotation_degrees = Vector3(lerpf(-29, -21, late), 180 + lerpf(-22, -34, late), 0)
	_sun.light_color = Color("fff0d0").lerp(Color("ffb36b"), late)
	_sun.light_energy = lerpf(2.1, 2.5, late)
	_env.ambient_light_color = Color("dfeaf5").lerp(Color("e6cfd8"), late)
	_sky.set_shader_parameter("top", Color("58b4ea").lerp(Color("6f8fd0"), late))
	_sky.set_shader_parameter("low", Color("d8f0f8").lerp(Color("ffc58a"), late))


func _build_light() -> void:
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("bfe0f0")
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_energy = 0.5
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_white = 1.6
	_env.adjustment_enabled = true
	_env.adjustment_contrast = 1.06
	_env.adjustment_saturation = 1.18
	_env.ssao_enabled = true
	_env.ssao_radius = 0.7
	_env.ssao_intensity = 2.2
	_env.glow_enabled = true
	_env.glow_intensity = 0.35
	_env.glow_bloom = 0.04
	_env.glow_hdr_threshold = 1.1
	var world := WorldEnvironment.new()
	world.environment = _env
	add_child(world)
	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.4
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 26.0
	_sun.shadow_bias = 0.04
	add_child(_sun)
	# 앞에서 비추는 부드러운 빛. 캐릭터 얼굴이 역광에 묻히지 않게 한다.
	var front := DirectionalLight3D.new()
	front.rotation_degrees = Vector3(-38, -32, 0)
	front.light_color = Color("fff8ee")
	front.light_energy = 0.75
	add_child(front)


func _material(color: Color, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


func _block(from: Vector3, to: Vector3, material: Material, shadow := true) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = (to - from).abs()
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = (from + to) / 2.0
	if not shadow:
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	return mesh


func _build_room() -> void:
	var carpet := _material(Color.WHITE, 0.95)
	carpet.albedo_texture = load("res://assets/textures/carpet.png")
	carpet.uv1_triplanar = true
	carpet.uv1_scale = Vector3(0.5, 0.5, 0.5)
	carpet.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_block(Vector3(-11, -0.2, BACK), Vector3(11, 0, 8), carpet)
	var wall := _material(Color("f0e6d3"))
	var trim := _material(Color("ffffff"), 0.5)
	# 창문 네 칸짜리 뒷벽: 창 아래, 창 위, 창 양옆
	var left := -6.1
	var right := 3.8
	_block(Vector3(-11, 0, BACK - 0.3), Vector3(11, 1.35, BACK), wall)
	_block(Vector3(-11, 4.25, BACK - 0.3), Vector3(11, 6.2, BACK), wall)
	_block(Vector3(-11, 1.35, BACK - 0.3), Vector3(left, 4.25, BACK), wall)
	_block(Vector3(right, 1.35, BACK - 0.3), Vector3(11, 4.25, BACK), wall)
	for i in 5:
		var x := lerpf(left, right, i / 4.0)
		_block(Vector3(x - 0.07, 1.35, BACK - 0.2), Vector3(x + 0.07, 4.25, BACK + 0.06), trim)
	_block(Vector3(left - 0.1, 1.25, BACK - 0.2), Vector3(right + 0.1, 1.38, BACK + 0.22), trim)
	_block(Vector3(left - 0.1, 4.2, BACK - 0.2), Vector3(right + 0.1, 4.33, BACK + 0.08), trim)
	_block(Vector3(left, 3.3, BACK - 0.16), Vector3(right, 3.36, BACK - 0.04), trim)
	_block(Vector3(-11, 0, BACK), Vector3(11, 0.16, BACK + 0.05), trim)
	for side: float in [-1.0, 1.0]:
		_block(Vector3(side * 9.3, 0, BACK), Vector3(side * 9.6, 6.2, 8), wall)
		_block(Vector3(side * 9.3, 0, BACK), Vector3(side * 9.25, 0.16, 8), trim)
	_block(Vector3(-11, 6.2, BACK - 0.3), Vector3(11, 6.4, 9.5), _material(Color("f5f3ee")))  # 천장
	# 반쯤 내린 블라인드
	var blind := _material(Color("e9eef0"), 0.6)
	for panel in [[0, 7], [1, 3], [3, 5]]:
		var x0 := lerpf(left, right, panel[0] / 4.0) + 0.1
		var x1 := lerpf(left, right, (panel[0] + 1) / 4.0) - 0.1
		for i in panel[1]:
			var slat := _block(Vector3(x0, 4.14 - i * 0.11, BACK - 0.02), Vector3(x1, 4.15 - i * 0.11, BACK + 0.08), blind)
			slat.rotation.x = 0.5


func _build_city() -> void:
	var sky := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(90, 40)
	sky.mesh = plane
	sky.position = Vector3(0, 8, -50)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = "
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec4 top : source_color;
uniform vec4 low : source_color;
float puff(vec2 p, vec2 at, float r) { return smoothstep(r, r - 0.12, length((p - at) * vec2(1.0, 1.25))); }
float cloud(vec2 p, vec2 at) {
	return max(max(puff(p, at, 1.5), puff(p, at + vec2(1.8, 0.5), 2.0)), max(puff(p, at + vec2(3.8, 0.0), 1.4), 0.0)) * step(at.y - 0.9, p.y);
}
void fragment() {
	vec2 p = vec2(UV.x * 90.0 - 45.0, 28.0 - UV.y * 40.0);
	vec3 c = mix(low.rgb, top.rgb, smoothstep(-1.0, 15.0, p.y));
	float move = TIME * 0.12;
	float w = max(cloud(p, vec2(-22.0 + move, 8.0)), max(cloud(p, vec2(-6.0 + move * 0.7, 10.0)), cloud(p, vec2(9.0 + move, 7.0))));
	ALBEDO = mix(c, vec3(1.0), w * 0.9);
}"
	_sky.shader = shader
	sky.material_override = _sky
	add_child(sky)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for row in 3:
		var z := -38.0 + row * 8.0
		var tone := Color("a9cbe3").lerp(Color("6f94b8"), row / 2.0)
		var x := -26.0
		while x < 24.0:
			var w := rng.randf_range(2.2, 4.2)
			var h := rng.randf_range(2.0, 7.5) - row * 1.6
			var m := _material(tone.lightened(rng.randf() * 0.12))
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_block(Vector3(x, -12, z - 2), Vector3(x + w, h, z), m, false)
			var lit := _material(tone.lightened(0.45))
			lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			for wx in int(w / 0.8):
				for wy in int(maxf(0, h + 3) / 0.9):
					if rng.randf() < 0.7:
						var at := Vector3(x + 0.4 + wx * 0.8, h - 0.7 - wy * 0.9, z)
						_block(at, at + Vector3(0.36, 0.45, 0.03), lit, false)
			x += w + rng.randf_range(0.1, 1.2)


func _prop(id: String, at: Vector3, turn := 0.0, size := PROP_SCALE) -> Node3D:
	var node: Node3D = load("res://assets/models/%s.glb" % id).instantiate()
	node.position = at
	node.rotation_degrees.y = turn
	node.scale = Vector3.ONE * size
	add_child(node)
	return node


func _place_props() -> void:
	# 뒷줄 책상
	for x: float in [-6.4, -3.2, 0.0, 3.2]:
		var turn := sin(x * 7.0) * 3.0
		_prop("desk", Vector3(x, 0, -4.1), turn)
		_prop("stack", Vector3(x + 0.95, 1.07, -4.15), 8.0 + x)
		_prop("mug", Vector3(x - 1.05, 1.07, -3.85), x * 50)
		_prop("chair", Vector3(x + sin(x * 3.0) * 0.3 - 0.1, 0, -2.95), 20 * sin(x * 5.0))
	_prop("plant", Vector3(-8.5, 0, -4.7), 40, 1.7)
	_prop("plant", Vector3(8.4, 0, -4.6), 190, 1.55)
	_prop("cabinet", Vector3(-8.7, 0, -2.2), 90)
	_prop("printer", Vector3(8.55, 0, -2.5), -90)
	_prop("cooler", Vector3(4.85, 0, -5.15), 0, 1.5)
	_prop("bin", Vector3(7.5, 0, -3.4))
	_prop("door", Vector3(6.55, 0, BACK + 0.06), 0, 1.25)
	_prop("board", Vector3(-6.98, 2.85, BACK + 0.06), 0, 0.95)
	for x: float in [-5.0, 0.0, 5.0]:
		_prop("ceiling_panel", Vector3(x, 5.6, -1.5), 0, 1.6)
	var clock := _prop("clock", Vector3(4.75, 3.75, BACK + 0.08), 0, 1.35)
	_minute_hand = _hand(clock, 0.27, 0.02, Color("2e3a46"))
	_hour_hand = _hand(clock, 0.17, 0.032, Color("f0433f"))


func _hand(clock: Node3D, length: float, width: float, color: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position.z = 0.07
	clock.add_child(pivot)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, length, 0.01)
	mesh.mesh = box
	mesh.position.y = length / 2 - 0.02
	mesh.material_override = _material(color)
	pivot.add_child(mesh)
	return pivot
