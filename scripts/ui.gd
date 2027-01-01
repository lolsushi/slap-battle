class_name UI
extends RefCounted
## 글꼴, 색, 버튼처럼 여러 화면이 함께 쓰는 모양.

const INK := Color("1f2d3a")
const PAPER := Color("fffaf0")
const MAIN := Color("ffb02e")
const GOLD := Color("ffd84d")
const RED := Color("f0433f")
const PURPLE := Color("8a5bd6")
const BLUE := Color("4a9be8")

const STATUS := {
	"stare": ["눈치", "적의 턴이 시작될 때 이 숫자만큼 피해를 줘요.\n방어를 무시하고, 매번 1씩 줄어요."],
	"mark": ["당황", "받는 피해가 1.5배가 돼요. 턴마다 1씩 줄어요."],
	"weak": ["피곤", "주는 피해가 4분의 3으로 줄어요. 턴마다 1씩 줄어요."],
	"power": ["기세", "공격할 때마다 이 숫자만큼 피해가 늘어요."],
}

static var title_font: Font = load("res://assets/fonts/BlackHanSans.ttf")
static var body_font: Font = _weight(700)


static func _weight(weight: int) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = load("res://assets/fonts/NotoSansKR.ttf")
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return font


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = body_font
	t.default_font_size = 26
	t.set_font_size("font_size", "TooltipLabel", 24)
	t.set_color("font_color", "TooltipLabel", PAPER)
	t.set_stylebox("panel", "TooltipPanel", box(Color("1f2d3af2"), 12, GOLD, 2, 14))
	return t


static func box(color: Color, radius := 16, border := Color.TRANSPARENT, border_width := 0, margin := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.corner_detail = 10
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_content_margin_all(margin)
	return style


## 제목 글꼴이 위로 치우쳐 있어서, 단추 글자를 조금 내려 준다.
static func _button_box(color: Color, border: Color, font_size: int) -> StyleBoxFlat:
	var style := box(color, 18, border, 5, 8)
	style.content_margin_top = 8 + font_size * 0.2
	return style


static func panel(rect: Rect2, style: StyleBox) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", style)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func label(text: String, size: int, color := PAPER, title := false, outline := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", title_font if title else body_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func place(node: Control, rect: Rect2, parent: Node) -> Control:
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size
	return node


static func button(text: String, size := 34, main := true) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", title_font)
	b.add_theme_font_size_override("font_size", size)
	var base := MAIN if main else Color("4d6478")
	var ink := INK if main else PAPER
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, ink)
	b.add_theme_color_override("font_disabled_color", Color("9fb0bd"))
	b.add_theme_stylebox_override("normal", _button_box(base, INK, size))
	b.add_theme_stylebox_override("hover", _button_box(base.lightened(0.25), PAPER, size))
	b.add_theme_stylebox_override("pressed", _button_box(base.darkened(0.2), PAPER, size))
	b.add_theme_stylebox_override("disabled", _button_box(Color("3b4c5b"), INK, size))
	b.mouse_entered.connect(func(): if not b.disabled: Sfx.play("hover"))
	b.pressed.connect(func(): Sfx.play("click"))
	return b


static func picture(path: String, rect: Rect2, parent: Node) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(t, rect, parent)
	return t


## build.json은 새 버전을 낼 때 tools/publish.sh가 올린다.
static func version() -> String:
	return "0.%d" % int(JSON.parse_string(FileAccess.get_file_as_string("res://build.json")).build)
