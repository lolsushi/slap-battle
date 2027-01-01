extends Control
## 게임을 켤 때 가장 먼저 도는 화면. 새 버전이 있으면 받아서 덮어씌운 뒤 본 게임을 연다.
## 덮어씌우기 전에 읽은 파일은 옛 버전으로 남으므로, 여기서는 다른 스크립트나 그림을 쓰지 않는다.
## 인터넷이 안 되거나 문제가 생기면 이미 가진 버전으로 그냥 시작한다.

## 새 버전을 찾아볼 곳. 차례로 보고 가장 새로운 것을 받는다.
const FEEDS := [
	"https://raw.githubusercontent.com/lolsushi/slap-battle/play/",
	"https://raw.githubusercontent.com/lolsushi/slap-battle/main/dist/",
]
const DIR := "user://update"
const PACK := DIR + "/game.pck"
const PART := DIR + "/game.part"
const INFO := DIR + "/info.json"

var _label := Label.new()
var _http: HTTPRequest


func _ready() -> void:
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 40)
	_label.add_theme_color_override("font_color", Color("1f2d3a"))
	_label.add_theme_font_override("font", _system_font())
	add_child(_label)
	if not OS.has_feature("editor"):
		await _update()
	get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")


func _process(_delta: float) -> void:
	if _http and _http.download_file != "" and _http.get_body_size() > 0:
		_label.text = "새 버전을 받고 있어요  %d%%" % (100.0 * _http.get_downloaded_bytes() / _http.get_body_size())


func _update() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var built_in := _build_of(_read("res://build.json"))
	var saved := _read(INFO)
	var have := maxi(built_in, _build_of(saved))
	_label.text = "새 버전이 있는지 확인하고 있어요"
	var feeds: Array = FEEDS
	if OS.get_environment("LEAVE_ON_TIME_FEED") != "":  # 시험할 때만 쓴다
		feeds = OS.get_environment("LEAVE_ON_TIME_FEED").split(",")
	var latest := {}
	var latest_feed := ""
	for feed in feeds:
		var info := await _fetch_info(feed + "latest.json")
		if _build_of(info) > _build_of(latest):
			latest = info
			latest_feed = feed
	if _build_of(latest) > have and await _download(latest_feed, latest):
		saved = latest
	# 받아 둔 파일이 온전하고 실행 파일에 든 것보다 새로울 때만 덮어씌운다.
	if _build_of(saved) > built_in and FileAccess.get_sha256(PACK) == str(saved.get("sha256", "")):
		ProjectSettings.load_resource_pack(PACK, true)


func _fetch_info(url: String) -> Dictionary:
	var answer := await _request(url, "", 4.0)
	if answer.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(answer[3].get_string_from_utf8())
	return parsed if parsed is Dictionary else {}


func _download(feed: String, info: Dictionary) -> bool:
	var answer := await _request(feed + "game-%d.pck" % _build_of(info), PART, 180.0)
	if answer.is_empty() or FileAccess.get_sha256(PART) != str(info.get("sha256", "")):
		DirAccess.remove_absolute(PART)
		return false
	DirAccess.remove_absolute(PACK)
	if DirAccess.rename_absolute(PART, PACK) != OK:
		return false
	var file := FileAccess.open(INFO, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(info))
	file.close()
	return true


## 성공하면 [결과, 응답 코드, 헤더, 내용]을, 실패하면 빈 배열을 돌려준다.
func _request(url: String, to_file: String, seconds: float) -> Array:
	_http = HTTPRequest.new()
	_http.timeout = seconds
	_http.download_file = to_file
	add_child(_http)
	var answer := []
	if _http.request(url) == OK:
		answer = await _http.request_completed
	_http.queue_free()
	_http = null
	if answer.is_empty() or answer[0] != HTTPRequest.RESULT_SUCCESS or answer[1] != 200:
		return []
	return answer


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _build_of(info: Dictionary) -> int:
	return int(info.get("build", 0))


func _system_font() -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Malgun Gothic", "Apple SD Gothic Neo", "Noto Sans CJK KR", "sans-serif"])
	font.font_weight = 700
	return font
