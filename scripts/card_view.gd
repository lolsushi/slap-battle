class_name CardView
extends Control
## 카드 한 장의 모양. 어디에 놓일지는 이 카드를 쓰는 화면이 정한다.

const SIZE := Vector2(220, 310)

var card := {}
var id := ""
var glow: Panel
var _text: Label
var _cost: Label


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
	var art := UI.box(tone.darkened(0.25), 10, UI.INK, 3)
	add_child(UI.panel(Rect2(13, 56, 194, 122), art))
	UI.picture("res://assets/icons/card_%s.svg" % id, Rect2(20, 59, 180, 116), self)
	var ribbon := UI.box(tone, 10, UI.INK, 3)
	add_child(UI.panel(Rect2(34, 12, 176, 42), ribbon))
	UI.place(UI.label(def.name, 22, Color.WHITE, true), Rect2(50, 12, 158, 42), self)
	add_child(UI.panel(Rect2(-12, -12, 62, 62), UI.box(Color("8a5a3b"), 31, UI.INK, 5)))
	_cost = UI.place(UI.label(str(int(def.cost)), 36, Color.WHITE, true, 10), Rect2(-12, -13, 62, 62), self)
	_text = UI.place(UI.label("", 19, UI.INK), Rect2(12, 180, 196, 104), self)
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
