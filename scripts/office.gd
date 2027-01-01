class_name Office
extends Node3D
## 3D 사무실. 공간, 조명, 카메라 연출을 맡는다. 1 단위가 1미터이고 창문은 뒤(-z)에 있다.

const HERO_AT := Vector3(-1.75, 0, 1.55)
const ENEMY_AT := Vector3(1.75, 0, -1.55)
const BACK := -7.0
const LEFT := -8.5
const RIGHT := 8.0
const TOP := 5.4
const QUALITY := ["낮음", "보통", "높음"]
const SETTINGS := "user://settings.cfg"
const SIZE := 1.35  # 등장인물이 커서 가구도 이만큼 키운다

var camera := Camera3D.new()
var shake := 0.0
var quality := 2       # 0 낮음, 1 보통, 2 높음
var auto_quality := true  # 화면이 느리면 스스로 낮춘다

var _env := Environment.new()
var _lens := CameraAttributesPractical.new()
var _sun := DirectionalLight3D.new()
var _probe := ReflectionProbe.new()
var _mouse := Vector2.ZERO
var _look := Vector2.ZERO
var _zoom := 0.0
var _clock := 0.0
var _at := Vector3(-4, 2.6, 6)      # 지금 카메라 위치
var _to := Vector3.ZERO             # 지금 보는 곳
var _fov := 36.0
var _want_at := Vector3.ZERO
var _want_to := Vector3.ZERO
var _want_fov := 36.0
var _speed := 3.0
var _push := Vector3.ZERO           # 장면이 이어지는 동안 천천히 움직이는 방향
var _hour_hand: Node3D
var _minute_hand: Node3D
var _sky: ShaderMaterial
var _glass: ShaderMaterial
var _slow := 0.0


func _ready() -> void:
	_build_light()
	_build_room()
	_build_city()
	_place_props()
	camera.far = 140.0
	camera.near = 0.1
	_lens.dof_blur_far_enabled = true
	_lens.dof_blur_amount = 0.06
	camera.attributes = _lens
	add_child(camera)
	set_time(17, 30)
	shot("base", true)
	_load_quality()


# ---------------------------------------------------------------- 카메라

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse = (event.position / Vector2(1920, 1080) - Vector2(0.5, 0.5)).clampf(-0.5, 0.5)


## 카메라 구도를 바꾼다. cut이면 영화처럼 바로 끊어 넘어가고, 아니면 미끄러지듯 이동한다.
func shot(id: String, cut := false, speed := 4.0) -> void:
	_push = Vector3.ZERO
	match id:
		"base": _aim(Vector3(-2.75, 2.15, 6.75), Vector3(0.25, 0.88, -0.6), 36.0)
		"clash_enemy", "clash_hero":  # 부딪치는 순간을 옆에서
			var spot := ENEMY_AT.lerp(HERO_AT, 0.17 if id == "clash_enemy" else 0.83)
			_aim(spot + Vector3(1.3, 1.25, 4.9), spot + Vector3(0.1, 1.12, 0), 40.0)
		"enemy_hit": _aim(Vector3(-0.55, 1.7, 3.3), ENEMY_AT + Vector3(-0.35, 1.2, 0), 41.0)
		"enemy_intro":
			_aim(ENEMY_AT + Vector3(-1.5, 0.75, 3.4), ENEMY_AT + Vector3(0.15, 1.5, 0), 40.0)
			_push = Vector3(0.22, 0.05, -0.3)
		"enemy_face":
			_aim(ENEMY_AT + Vector3(-1.5, 1.55, 2.5), ENEMY_AT + Vector3(-0.25, 1.75, 0), 42.0)
			_push = Vector3(0.1, 0, -0.2)
		"hero_hit": _aim(Vector3(2.5, 1.9, 0.4), HERO_AT + Vector3(0.15, 1.45, 0), 42.0)
		"hero_face":
			_aim(HERO_AT + Vector3(2.5, 1.55, -0.7), HERO_AT + Vector3(0, 1.75, 0), 36.0)
			_push = Vector3(-0.15, 0, 0.1)
		"title":
			_aim(Vector3(-0.2, 1.25, 4.6), Vector3(0.1, 1.75, 0), 40.0)
		"win":
			_aim(HERO_AT + Vector3(1.9, 0.8, 3.3), HERO_AT + Vector3(0.2, 1.6, 0), 42.0)
			_push = Vector3(-0.25, 0.1, -0.05)
		"lose":
			_aim(HERO_AT + Vector3(0.9, 3.7, 4.6), HERO_AT + Vector3(-1.35, 0.4, 1.2), 44.0)
			_push = Vector3(0, 0.25, 0)
	_speed = speed
	if cut:
		_at = _want_at
		_to = _want_to
		_fov = _want_fov


func _aim(at: Vector3, to: Vector3, fov: float) -> void:
	_want_at = at
	_want_to = to
	_want_fov = fov


func _process(delta: float) -> void:
	_clock += delta
	_want_at += _push * delta
	_look = _look.lerp(_mouse, 1.0 - exp(-delta * 3.0))
	_zoom = lerpf(_zoom, 0.0, 1.0 - exp(-delta * 6.0))
	var k := 1.0 - exp(-delta * _speed)
	_at = _at.lerp(_want_at, k)
	_to = _to.lerp(_want_to, k)
	_fov = lerpf(_fov, _want_fov, k)
	_move_camera()
	_watch_speed(delta)


func _move_camera() -> void:
	var drift := Vector3(sin(_clock * 0.35) * 0.05, sin(_clock * 0.5) * 0.03, 0)
	camera.look_at_from_position(_at + drift, _to + drift * 0.4)
	camera.translate_object_local(Vector3(_look.x * 0.55, -_look.y * 0.3, 0))
	camera.look_at(_to + drift * 0.4)
	camera.translate_object_local(Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.0052)
	camera.rotate_object_local(Vector3.FORWARD, randf_range(-1, 1) * shake * 0.0006)
	camera.fov = _fov - _zoom
	_lens.dof_blur_far_distance = _at.distance_to(_to) + 2.6
	_lens.dof_blur_far_transition = 7.0


## 세게 맞는 순간 카메라가 훅 다가간다.
func punch(strength: float) -> void:
	_zoom = maxf(_zoom, strength)


func on_screen(at: Vector3) -> Vector2:
	if camera.is_position_behind(at):
		return Vector2(-3000, 0)
	return camera.unproject_position(at)


# ---------------------------------------------------------------- 그래픽 품질

## 화면이 계속 느리면 품질을 한 단계 내린다.
func _watch_speed(delta: float) -> void:
	_slow = _slow + delta if Engine.get_frames_per_second() < 38.0 and _clock > 4.0 else maxf(0.0, _slow - delta * 2.0)
	if _slow > 3.0 and quality > 0 and auto_quality:
		set_quality(quality - 1)
		_slow = -3.0


## 메뉴에서 누를 때마다 자동, 높음, 보통, 낮음 순서로 바뀐다.
func next_quality() -> void:
	if auto_quality:
		auto_quality = false
		set_quality(2)
	elif quality > 0:
		set_quality(quality - 1)
	else:
		auto_quality = true
		set_quality(2)
	var file := ConfigFile.new()
	file.set_value("graphics", "quality", -1 if auto_quality else quality)
	file.save(SETTINGS)


func quality_name() -> String:
	return ("자동 (%s)" if auto_quality else "%s") % QUALITY[quality]


func _load_quality() -> void:
	var file := ConfigFile.new()
	file.load(SETTINGS)
	var saved: int = file.get_value("graphics", "quality", -1)
	auto_quality = saved < 0
	if saved >= 0:
		set_quality(clampi(saved, 0, 2))


func set_quality(level: int) -> void:
	quality = level
	_env.ssao_enabled = level >= 1
	_env.ssil_enabled = level >= 2
	_env.ssr_enabled = level >= 2
	_env.volumetric_fog_enabled = level >= 2
	_lens.dof_blur_far_enabled = level >= 1
	get_viewport().scaling_3d_scale = [0.67, 0.85, 1.0][level]
	get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]


# ---------------------------------------------------------------- 조명

## 벽시계를 맞추고, 시간이 흐를수록 해를 낮고 붉게 만든다.
func set_time(hour: int, minute: int) -> void:
	_minute_hand.rotation.z = -TAU * minute / 60.0
	_hour_hand.rotation.z = -TAU * (hour % 12 + minute / 60.0) / 12.0
	var late := clampf((minute - 30) / 30.0, 0.0, 1.0)
	_sun.rotation_degrees = Vector3(lerpf(-30, -21, late), 180 + lerpf(-34, -46, late), 0)
	_sun.light_color = Color("ffe9c4").lerp(Color("ff9a52"), late)
	_sun.light_energy = lerpf(2.6, 3.3, late)
	_env.ambient_light_color = Color("cfdcf0").lerp(Color("cdb9d6"), late)
	_env.volumetric_fog_albedo = Color("fff4e0").lerp(Color("ffcf9e"), late)
	_sky.set_shader_parameter("top", Color("4aa6e6").lerp(Color("4f6fc4"), late))
	_sky.set_shader_parameter("low", Color("d2eefa").lerp(Color("ffab66"), late))
	_sky.set_shader_parameter("late", late)
	_glass.set_shader_parameter("late", late)
	_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	_probe.position.y += 0.0001  # 반사 그림을 새로 찍게 한다


func _build_light() -> void:
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("bfe0f0")
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_energy = 0.36
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_env.tonemap_exposure = 1.18
	_env.adjustment_enabled = true
	_env.adjustment_contrast = 1.1
	_env.adjustment_saturation = 1.28
	_env.ssao_enabled = true
	_env.ssao_radius = 0.9
	_env.ssao_intensity = 2.6
	_env.ssil_enabled = true
	_env.ssil_radius = 4.0
	_env.ssil_intensity = 0.9
	_env.ssr_enabled = true
	_env.ssr_max_steps = 48
	_env.glow_enabled = true
	_env.glow_intensity = 0.34
	_env.glow_bloom = 0.06
	_env.glow_hdr_threshold = 1.15
	_env.volumetric_fog_enabled = true
	_env.volumetric_fog_density = 0.007
	_env.volumetric_fog_anisotropy = 0.55
	_env.volumetric_fog_length = 26.0
	_env.volumetric_fog_ambient_inject = 0.0
	var world := WorldEnvironment.new()
	world.environment = _env
	add_child(world)

	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.2
	_sun.light_angular_distance = 0.6
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 24.0
	_sun.shadow_bias = 0.05
	_sun.shadow_normal_bias = 2.0
	add_child(_sun)
	# 인물을 입체로 깎아 주는 세 방향의 빛
	_spot(Vector3(-5.5, 4.9, 6.5), Vector3(0.3, 1.1, -0.3), Color("fff0dc"), 5.0, 34.0, true)
	_spot(Vector3(6.8, 4.4, 4.0), Vector3(0.2, 1.2, 0.0), Color("bcd6ff"), 2.6, 36.0, false)
	_spot(Vector3(4.6, 4.6, -5.6), Vector3(0.0, 1.4, 0.2), Color("ffc98e"), 8.0, 36.0, false)
	_probe.size = Vector3(17.5, 6.5, 18)
	_probe.position = Vector3(0, 2.4, 0.5)
	_probe.box_projection = true
	_probe.interior = true
	_probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	_probe.intensity = 0.75
	add_child(_probe)


func _spot(at: Vector3, to: Vector3, color: Color, energy: float, angle: float, shadow: bool) -> void:
	var l := SpotLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.spot_range = 18.0
	l.spot_angle = angle
	l.spot_angle_attenuation = 0.6
	l.spot_attenuation = 0.7
	l.shadow_enabled = shadow
	l.shadow_blur = 2.5
	l.shadow_bias = 0.08
	l.shadow_normal_bias = 2.0
	l.light_size = 0.35
	l.light_volumetric_fog_energy = 0.0
	add_child(l)
	l.look_at_from_position(at, to)


# ---------------------------------------------------------------- 공간

func _material(color: Color, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


func _block(from: Vector3, to: Vector3, material: Material, shadow := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = (to - from).abs()
	node.mesh = shape
	node.material_override = material
	node.position = (from + to) / 2.0
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _textured(color: Color, scale_by: float, picture := "", bumps := "", rough := 0.8) -> StandardMaterial3D:
	var m := _material(color, rough)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale_by
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if picture != "":
		m.albedo_texture = load("res://assets/textures/%s.png" % picture)
	if bumps != "":
		m.normal_enabled = true
		m.normal_texture = load("res://assets/textures/%s.png" % bumps)
	return m


func _build_room() -> void:
	var wood := _textured(Color("f2dcc2"), 0.42, "wood", "wood_n", 0.9)
	wood.roughness_texture = load("res://assets/textures/wood_r.png")
	wood.metallic_specular = 0.55
	wood.normal_scale = 0.6
	_block(Vector3(LEFT - 1, -0.2, BACK), Vector3(RIGHT + 1, 0, 11), wood)
	# 가운데 둥근 러그: 둘이 맞서는 무대
	for ring: Array in [[3.75, "e9e2d4", 0.012], [3.6, "174a54", 0.016], [2.9, "1f5f68", 0.019], [2.75, "d9a441", 0.021], [2.66, "24707a", 0.023]]:
		var rug := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = ring[0]
		disc.bottom_radius = ring[0]
		disc.height = ring[2] * 2
		disc.radial_segments = 96
		rug.mesh = disc
		rug.material_override = _textured(Color(ring[1]), 2.2, "", "weave_n", 0.96)
		rug.position.y = 0.001
		add_child(rug)
	var wall := _textured(Color("f1e4cf"), 0.35, "", "plaster_n", 0.92)
	var accent := _textured(Color("2c6f78"), 0.35, "", "plaster_n", 0.88)
	var trim := _material(Color("fbf8f2"), 0.45)
	var sill := 1.35
	var head := 4.55
	var left := -7.3
	var right := 4.7
	_block(Vector3(LEFT - 1, 0, BACK - 0.35), Vector3(RIGHT + 1, sill, BACK), accent)
	_block(Vector3(LEFT - 1, head, BACK - 0.35), Vector3(RIGHT + 1, TOP + 0.3, BACK), wall)
	_block(Vector3(LEFT - 1, sill, BACK - 0.35), Vector3(left, head, BACK), wall)
	_block(Vector3(right, sill, BACK - 0.35), Vector3(RIGHT + 1, head, BACK), wall)
	for i in 5:
		var x := lerpf(left, right, i / 4.0)
		_block(Vector3(x - 0.08, sill, BACK - 0.25), Vector3(x + 0.08, head, BACK + 0.07), trim)
	_block(Vector3(left - 0.12, sill - 0.1, BACK - 0.25), Vector3(right + 0.12, sill + 0.03, BACK + 0.3), trim)
	_block(Vector3(left - 0.12, head - 0.05, BACK - 0.25), Vector3(right + 0.12, head + 0.09, BACK + 0.1), trim)
	_block(Vector3(left, 3.55, BACK - 0.2), Vector3(right, 3.62, BACK - 0.05), trim)
	for side: Array in [[LEFT - 0.3, LEFT, LEFT + 0.05], [RIGHT + 0.3, RIGHT, RIGHT - 0.05]]:
		_block(Vector3(side[0], 1.35, BACK), Vector3(side[1], TOP + 0.3, 11), wall)
		_block(Vector3(side[0], 0, BACK), Vector3(side[1], 1.35, 11), accent)
		_block(Vector3(side[1], 1.33, BACK), Vector3(side[2], 1.42, 11), trim)
		_block(Vector3(side[1], 0, BACK), Vector3(side[2], 0.18, 11), trim)
	_block(Vector3(LEFT - 1, 1.33, BACK), Vector3(left - 0.12, 1.42, BACK + 0.05), trim)
	_block(Vector3(right + 0.12, 1.33, BACK), Vector3(RIGHT, 1.42, BACK + 0.05), trim)
	_block(Vector3(LEFT - 1, 0, BACK), Vector3(RIGHT, 0.18, BACK + 0.05), trim)
	_block(Vector3(LEFT - 1, TOP, BACK - 0.35), Vector3(RIGHT + 1, TOP + 0.3, 11), _material(Color("f5f1ea")))
	_block(Vector3(LEFT - 1, 0, 10.7), Vector3(RIGHT + 1, TOP, 11), wall)
	for x: float in [-6.0, -2.0, 2.0, 6.0]:  # 천장 들보와 배관
		_block(Vector3(x - 0.13, TOP - 0.3, BACK), Vector3(x + 0.13, TOP, 11), _material(Color("d8c8ae"), 0.7))
	var pipe := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.17
	tube.bottom_radius = 0.17
	tube.height = 17.0
	pipe.mesh = tube
	pipe.material_override = _material(Color("c3ccd3"), 0.3)
	pipe.material_override.metallic = 0.8
	pipe.rotation.z = PI / 2
	pipe.position = Vector3(0, TOP - 0.55, -5.2)
	add_child(pipe)
	# 반쯤 내린 블라인드
	var blind := _material(Color("f2efe8"), 0.55)
	for panel: Array in [[0, 9], [1, 4], [2, 2], [3, 7]]:
		var x0 := lerpf(left, right, panel[0] / 4.0) + 0.12
		var x1 := lerpf(left, right, (panel[0] + 1) / 4.0) - 0.12
		for i in panel[1]:
			var slat := _block(Vector3(x0, 4.42 - i * 0.12, BACK - 0.03), Vector3(x1, 4.432 - i * 0.12, BACK + 0.09), blind)
			slat.rotation.x = 0.55
		_block(Vector3(x1 - 0.2, 4.4 - panel[1] * 0.12 - 0.5, BACK + 0.06), Vector3(x1 - 0.19, 4.4, BACK + 0.07), blind)


func _build_city() -> void:
	var sky := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(150, 60)
	sky.mesh = plane
	sky.position = Vector3(8, 12, -60)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = "
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec4 top : source_color;
uniform vec4 low : source_color;
uniform float late = 0.0;
float n2(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = smoothstep(0.0, 1.0, fract(p)); return mix(mix(n2(i), n2(i + vec2(1, 0)), f.x), mix(n2(i + vec2(0, 1)), n2(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { s += a * noise(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }
void fragment() {
	vec2 p = vec2(UV.x * 150.0, 42.0 - UV.y * 60.0);
	float h = smoothstep(-4.0, 26.0, p.y);
	vec3 c = mix(low.rgb, top.rgb, h);
	float cloud = smoothstep(0.52, 0.78, fbm(vec2(p.x * 0.06 + TIME * 0.006, p.y * 0.13)));
	vec3 lit = mix(vec3(1.0), vec3(1.0, 0.82, 0.68), late);
	c = mix(c, lit * 1.15, cloud * 0.85);
	float d = length(p - vec2(64.0, mix(15.0, 7.0, late)));
	c += vec3(1.0, 0.75, 0.4) * (smoothstep(2.6, 2.2, d) * 2.2 + exp(-d * 0.16) * mix(0.35, 0.8, late));
	ALBEDO = c * 1.1;
}"
	_sky.shader = shader
	sky.material_override = _sky
	add_child(sky)
	var glass := ShaderMaterial.new()
	_glass = glass
	var tower := Shader.new()
	tower.code = "
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform float late = 0.0;
instance uniform vec4 tone : source_color = vec4(0.5, 0.6, 0.7, 1.0);
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 cell = vec2((at.x + at.z) * 2.1, at.y * 2.3);
	vec2 f = fract(cell);
	float pane = step(0.18, f.x) * step(f.x, 0.82) * step(0.22, f.y) * step(f.y, 0.8);
	float on = step(0.66, fract(sin(dot(floor(cell), vec2(12.9, 78.2))) * 43758.5));
	vec3 window = mix(tone.rgb * 0.72, mix(tone.rgb * 1.35, vec3(1.25, 1.02, 0.7), on * 0.8), 0.75);
	ALBEDO = mix(tone.rgb, window, pane) * mix(0.9, 1.1, clamp(at.y * 0.08 + 0.4, 0.0, 1.0)) * mix(vec3(1.0), vec3(1.12, 0.74, 0.72), late);
}"
	glass.shader = tower
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for row in 4:
		var z := -50.0 + row * 9.0
		var x := -34.0
		while x < 40.0:
			var w := rng.randf_range(3.0, 5.6)
			var h := rng.randf_range(-3.0, 7.0) - row * 2.0
			var block := _block(Vector3(x, -25, z - 4), Vector3(x + w, h, z), glass, false)
			block.set_instance_shader_parameter("tone", Color("a7c6e2").lerp(Color("587ea6"), row / 3.0).lightened(rng.randf() * 0.12))
			x += w + rng.randf_range(0.1, 0.9)


func _prop(id: String, at: Vector3, turn := 0.0, size := SIZE) -> Node3D:
	var node: Node3D = load("res://assets/models/%s.glb" % id).instantiate()
	node.position = at
	node.rotation_degrees.y = turn
	node.scale = Vector3.ONE * size
	add_child(node)
	return node


func _desk(at: Vector3, turn: float, seed_by: int) -> void:
	var desk := _prop("desk", at, turn)
	for item: Array in [["stack", Vector3(0.7, 0.79, -0.1), 1.0], ["mug", Vector3(-0.76, 0.79, 0.16), 1.0], ["stack", Vector3(-0.74, 0.79, -0.22), 0.8]]:
		if (seed_by + item[1].x * 10.0) as int % 3 == 0:
			continue
		var node: Node3D = load("res://assets/models/%s.glb" % item[0]).instantiate()
		node.position = item[1]
		node.rotation.y = seed_by * 1.7
		node.scale = Vector3.ONE * item[2]
		desk.add_child(node)
	var chair := _prop("chair", at + Basis(Vector3.UP, deg_to_rad(turn)) * Vector3(-0.2, 0, 1.15), turn + 25.0 * sin(seed_by * 2.1))
	chair.scale = Vector3.ONE * SIZE


func _place_props() -> void:
	_desk(Vector3(-5.6, 0, -5.5), 0, 1)
	_desk(Vector3(-2.7, 0, -5.5), 0, 2)
	_desk(Vector3(0.9, 0, -5.5), 0, 3)
	_desk(Vector3(3.8, 0, -5.5), 0, 4)
	_desk(Vector3(-7.2, 0, -1.4), 90, 5)
	_desk(Vector3(-7.2, 0, 1.6), 90, 7)
	_prop("partition", Vector3(-0.9, 0, -5.6), 90, 1.1)
	_prop("partition", Vector3(-7.3, 0, 0.1), 0, 0.95)
	_prop("shelf", Vector3(7.65, 0, -1.2), -90, 1.35)
	_prop("vending", Vector3(7.35, 0, 1.6), -90, 1.3)
	_prop("sofa", Vector3(7.1, 0, 4.6), -90, 1.3)
	_prop("whiteboard", Vector3(LEFT + 0.08, 2.9, -0.6), 90, 1.35)
	_prop("cabinet", Vector3(-7.9, 0, 4.6), 90, 1.3)
	_prop("printer", Vector3(-5.2, 0, 7.5), 150, 1.3)
	_prop("cooler", Vector3(7.5, 0, -3.1), -90, 1.45)
	_prop("plant", Vector3(-7.6, 0, -5.9), 40, 1.75)
	_prop("plant", Vector3(5.1, 0, -6.1), 190, 1.6)
	_prop("plant", Vector3(7.4, 0, 2.95), 100, 1.5)
	_prop("bin", Vector3(5.2, 0, -4.8))
	_prop("bin", Vector3(-5.9, 0, 3.1))
	_prop("door", Vector3(6.55, 0, BACK + 0.06), 0, 1.3)
	_prop("board", Vector3(RIGHT - 0.08, 3.2, 1.6 + 2.6), -90, 1.2)
	for x: float in [-4.0, 0.0, 4.0]:
		for z: float in [-3.0, 2.5]:
			_prop("ceiling_panel", Vector3(x, TOP - 0.34, z), 0, 1.5)
	var clock := _prop("clock", Vector3(5.1, 3.9, BACK + 0.08), 0, 1.35)
	_minute_hand = _hand(clock, 0.27, 0.02, Color("2e3a46"))
	_hour_hand = _hand(clock, 0.17, 0.032, Color("f0433f"))
	_poster(Vector3(RIGHT - 0.03, 3.35, -5.3), -90, "정시\n퇴근", Color("e9c46a"), Color("1f2d3a"))
	_poster(Vector3(LEFT + 0.03, 3.1, -4.3), 90, "야근은\n선택", Color("e76f51"), Color("fff6e6"))


func _poster(at: Vector3, turn: float, words: String, paper: Color, ink: Color) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation_degrees.y = turn
	add_child(root)
	for layer: Array in [[Vector3(1.32, 1.72, 0.05), Color("3a2c22"), 0.0], [Vector3(1.2, 1.6, 0.02), paper, 0.025]]:
		var node := MeshInstance3D.new()
		var shape := BoxMesh.new()
		shape.size = layer[0]
		node.mesh = shape
		node.material_override = _material(layer[1], 0.6)
		node.position.z = layer[2]
		root.add_child(node)
	var label := Label3D.new()
	label.text = words
	label.font = load("res://assets/fonts/BlackHanSans.ttf")
	label.font_size = 120
	label.pixel_size = 0.0033
	label.outline_size = 0
	label.modulate = ink
	label.shaded = true
	label.position.z = 0.045
	root.add_child(label)


func _hand(clock: Node3D, length: float, width: float, color: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position.z = 0.07
	clock.add_child(pivot)
	var node := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(width, length, 0.01)
	node.mesh = shape
	node.position.y = length / 2 - 0.02
	node.material_override = _material(color)
	pivot.add_child(node)
	return pivot


# ---------------------------------------------------------------- 효과

## 맞은 자리에서 종이와 조각이 튄다.
func burst(at: Vector3, color: Color, amount: int, power := 4.5, paper := false) -> void:
	var p := CPUParticles3D.new()
	var bit: Mesh
	if paper:
		bit = BoxMesh.new()
		bit.size = Vector3(0.24, 0.006, 0.17)
	else:
		bit = SphereMesh.new()
		bit.radius = 0.045
		bit.height = 0.09
		bit.radial_segments = 10
		bit.rings = 5
	var m := _material(color, 0.5)
	if not paper:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 1.6
	bit.material = m
	p.mesh = bit
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.96
	p.lifetime = 1.5 if paper else 0.65
	p.direction = Vector3.UP
	p.spread = 85.0
	p.initial_velocity_min = power * 0.4
	p.initial_velocity_max = power
	p.gravity = Vector3(0, -3.2 if paper else -9.0, 0)
	p.damping_min = 1.0
	p.damping_max = 2.5
	p.angular_velocity_min = -420
	p.angular_velocity_max = 420
	p.particle_flag_rotate_y = paper
	p.angle_max = 360
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(0.7, 0.9))
	shrink.add_point(Vector2(1, 0))
	p.scale_amount_curve = shrink
	add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
