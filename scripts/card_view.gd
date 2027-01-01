class_name CardView
extends Control
## 카드 한 장의 모양. 어디에 놓일지는 이 카드를 쓰는 화면이 정한다.

const SIZE := Vector2(220, 310)

var card := {}
var id := ""
var glow: Panel
var _text: Label
var _cost: Label
var _art: TextureRect
var _lift := 0.0

static var _shader: Shader


func _init(card_id: String) -> void:
	id = card_id
	size = SIZE
	pivot_offset = SIZE / 2
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var def: Dictionary = GameData.cards[id]
	var attack: bool = def.type == "attack"
	var tone := Color("dd4f45") if attack else Color("3e78b8")

	var halo := UI.box(Color.TRANSPARENT, 22, Color("ffd84d"), 5)
	halo.shadow_color = Color("ffc93388")
	halo.shadow_size = 14
	halo.draw_center = false
	glow = UI.panel(Rect2(Vector2(-5, -5), SIZE + Vector2(10, 10)), halo)
	add_child(glow)
	var frame := UI.box(UI.PAPER, 18, UI.INK, 5)
	frame.shadow_color = Color(0, 0, 0, 0.35)
	frame.shadow_size = 6
	add_child(UI.panel(Rect2(Vector2.ZERO, SIZE), frame))
	_art = UI.picture("res://assets/cards/%s.png" % id, Rect2(8, 30, 204, 140), self)
	_art.stretch_mode = TextureRect.STRETCH_SCALE
	_art.material = ShaderMaterial.new()
	_art.material.shader = _shine()
	var ribbon := UI.box(tone, 10, UI.INK, 3)
	add_child(UI.panel(Rect2(28, 8, 184, 40), ribbon))
	UI.place(UI.label(def.name, 22, Color.WHITE, true), Rect2(48, 8, 162, 40), self)
	add_child(UI.panel(Rect2(-12, -12, 62, 62), UI.box(Color("8a5a3b"), 31, UI.INK, 5)))
	_cost = UI.place(UI.label(str(int(def.cost)), 36, Color.WHITE, true, 10), Rect2(-12, -13, 62, 62), self)
	_text = UI.place(UI.label("", 19, UI.INK), Rect2(12, 174, 196, 108), self)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_constant_override("line_spacing", 0)
	UI.place(UI.label("공격" if attack else "기술", 15, tone.darkened(0.15)), Rect2(0, 281, 220, 22), self)
	refresh(null, false)


func refresh(battle: Battle, playable: bool) -> void:
	_text.text = Battle.describe(id, battle)
	glow.visible = playable
	var short := battle != null and int(GameData.cards[id].cost) > battle.energy
	_cost.add_theme_color_override("font_color", Color("ffb3a8") if short else Color.WHITE)
	modulate = Color(0.7, 0.72, 0.76) if short else Color.WHITE


## 카드를 크게 들면 그림에 빛이 한 번 스치고, 그림이 살짝 다가온다.
func _process(delta: float) -> void:
	var up := scale.x > 1.08
	_lift = clampf(_lift + delta * (2.2 if up else -6.0), 0.0, 1.0)
	_art.material.set_shader_parameter("lift", _lift)


static func _shine() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = "
shader_type canvas_item;
uniform float lift = 0.0;
void fragment() {
	float zoom = 1.0 - 0.08 * smoothstep(0.0, 1.0, lift);
	vec3 c = texture(TEXTURE, (UV - 0.5) * zoom + 0.5).rgb;
	float band = UV.x + UV.y * 0.35 - lift * 2.0 + 0.35;
	c += vec3(1.0, 0.95, 0.8) * smoothstep(0.16, 0.0, abs(band)) * 0.55 * step(0.001, lift) * step(lift, 0.999);
	vec2 p = abs(UV - 0.5) * vec2(204.0, 140.0) - vec2(102.0, 70.0) + 11.0;
	float edge = length(max(p, 0.0)) - 11.0;
	COLOR = vec4(mix(c, vec3(0.09, 0.14, 0.2), smoothstep(-4.0, -3.0, edge)), COLOR.a * (1.0 - smoothstep(-0.7, 0.5, edge)));
}"
	return _shader
