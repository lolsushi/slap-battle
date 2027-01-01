class_name Sfx
extends Node
## 효과음과 배경음 재생. 어디서든 Sfx.play("hit")처럼 부른다.

static var me: Sfx

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	me = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 12:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	var music := AudioStreamPlayer.new()
	var stream: AudioStreamOggVorbis = load("res://assets/sfx/music.ogg")
	stream.loop = true
	music.stream = stream
	music.volume_db = -15.0
	add_child(music)
	music.play()


static func play(id: String, pitch_wobble := 0.06, volume_db := -3.0) -> void:
	if me == null:
		return
	if not me._streams.has(id):
		me._streams[id] = load("res://assets/sfx/%s.wav" % id)
	var player := me._players[me._next]
	me._next = (me._next + 1) % me._players.size()
	player.stream = me._streams[id]
	player.pitch_scale = randf_range(1.0 - pitch_wobble, 1.0 + pitch_wobble)
	player.volume_db = volume_db
	player.play()


static func toggle_mute() -> bool:
	var muted := not AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, muted)
	return muted
