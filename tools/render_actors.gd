extends SceneTree
## 캐릭터 SVG를 2배 크기 PNG로 바꾼다. 실행: godot --headless --path . -s tools/render_actors.gd
## 이어서 python3 tools/make_normals.py를 실행하면 입체 음영용 그림(_n.png)이 만들어진다.

func _init() -> void:
	for id in ["hero", "messenger", "papers", "boss"]:
		var image := Image.new()
		image.load_svg_from_string(FileAccess.get_file_as_string("res://assets/art/%s.svg" % id), 2.0)
		image.fix_alpha_edges()
		image.save_png("res://assets/actors/%s.png" % id)
	quit()
