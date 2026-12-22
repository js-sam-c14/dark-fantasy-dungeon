extends Node
class_name Sfx

static var current: Sfx
static var mix_ready := false
static var mix := {
	"master": 1.0,
	"music": 1.0,
	"ambient": 1.0,
	"effects": 1.0,
	"ui": 1.0,
}

const LOOPS: Array[String] = ["ambience", "torch", "tension", "music", "music_delve", "music_boss", "heartbeat"]
const GAIN := {
	"step_a": -7.0,
	"step_b": -7.0,
	"step_c": -7.0,
	"step_heavy": -5.0,
	"swing": -4.0,
	"swing_heavy": -2.0,
	"hit": -3.0,
	"spark": -8.0,
	"hurt": -1.0,
	"die": -3.0,
	"die_enemy": -5.0,
	"die_boss": -2.0,
	"magic": -5.0,
	"fire": -4.0,
	"arrow": -6.0,
	"chest": -3.0,
	"pickup": -7.0,
	"drink": -5.0,
	"ui": -10.0,
	"ui_open": -8.0,
	"dodge": -6.0,
	"roar": -5.0,
	"hiss": -9.0,
	"bone": -8.0,
	"ghost": -9.0,
	"slam": -1.0,
	"tick": -14.0,
	"descend": -5.0,
	"level": -8.0,
	"rubble": -18.0,
	"gust": -20.0,
	"drip_a": -16.0,
	"drip_b": -16.0,
	"drip_c": -16.0,
	"unlock": -6.0,
}

var streams: Dictionary = {}
var flat: Array[AudioStreamPlayer] = []
var spatial: Array[AudioStreamPlayer2D] = []
var flat_i := 0
var spatial_i := 0
var bed: AudioStreamPlayer
var torch: AudioStreamPlayer
var tension: AudioStreamPlayer
var music: AudioStreamPlayer
var delve: AudioStreamPlayer
var boss_music: AudioStreamPlayer
var heartbeat: AudioStreamPlayer
var bed_db := -17.0
var music_db := -13.0
var tension_db := -20.0
var torch_db := -23.0
var place := "hall"
var pitch_base := 1.0
var pitch_target := 1.0
var music_target := -26.0
var delve_target := -60.0
var boss_target := -60.0
var bed_target := -11.0
var tension_target := -58.0
var torch_target := -15.0
var drip_time := 1.6
var rumble_time := 7.0
var whisper_time := 16.0
var gust_next := true
var world_id := "crypt"


func _ready() -> void:
	current = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_buses()
	_load()
	_pools()
	_beds()


static func ui(id: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if current:
		current._ui(id, volume_db, pitch)


static func world(id: String, at: Vector2, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if current:
		current._world(id, at, volume_db, pitch)


static func step(at: Vector2, heavy: bool, volume_db: float, pitch: float) -> void:
	var id := "step_heavy" if heavy else _step_id()
	world(id, at, volume_db, pitch)


static func set_tension(on: bool) -> void:
	set_place("boss" if on else "delve")


static func set_place(id: String) -> void:
	if current == null:
		return
	current.place = id
	current._retarget()


static func set_world(id: String) -> void:
	if current == null:
		return
	var pitch := 1.0
	if id == "tombs":
		pitch = 0.94
	elif id == "basements":
		pitch = 1.04
	elif id == "pit":
		pitch = 0.9
	elif id == "heart":
		pitch = 0.82
	current.pitch_base = pitch
	current.world_id = id
	current._retarget()


func _retarget() -> void:
	if place == "hall":
		music_target = -26.0
		delve_target = -60.0
		boss_target = -60.0
		bed_target = -11.0
		tension_target = -58.0
		torch_target = -15.0
		pitch_target = pitch_base * 0.9
	elif place == "boss":
		music_target = -60.0
		delve_target = -60.0
		boss_target = -5.5
		bed_target = -20.0
		tension_target = -8.0
		torch_target = -26.0
		pitch_target = pitch_base * 0.97
	else:
		music_target = -60.0
		delve_target = -9.0
		boss_target = -60.0
		bed_target = -15.0
		tension_target = -56.0
		torch_target = torch_db
		pitch_target = pitch_base * 1.08


static func duck(amount_db: float) -> void:
	if current and current.bed:
		current.bed.volume_db = current.bed_db + amount_db


static func _step_id() -> String:
	var n: int = randi() % 3
	if n == 0:
		return "step_a"
	if n == 1:
		return "step_b"
	return "step_c"


func _buses() -> void:
	if AudioServer.get_bus_index("Ambient") == -1:
		_bus("Ambient", 0.22, 0.62, 0.18)
	if AudioServer.get_bus_index("World") == -1:
		_bus("World", 0.34, 0.78, 0.28)
	if AudioServer.get_bus_index("Ui") == -1:
		var ui_bus := AudioServer.bus_count
		AudioServer.add_bus(ui_bus)
		AudioServer.set_bus_name(ui_bus, "Ui")
		AudioServer.set_bus_send(ui_bus, "Master")
	if AudioServer.get_bus_index("Music") == -1:
		var music_bus := AudioServer.bus_count
		AudioServer.add_bus(music_bus)
		AudioServer.set_bus_name(music_bus, "Music")
		AudioServer.set_bus_send(music_bus, "Master")
	apply_mix()


func _bus(bus_name: String, wet: float, room: float, damp: float) -> void:
	var idx := AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")
	var rev := AudioEffectReverb.new()
	rev.room_size = room
	rev.damping = damp
	rev.wet = wet
	rev.dry = 1.0 - wet * 0.35
	rev.spread = 0.9
	AudioServer.add_bus_effect(idx, rev)


func _load() -> void:
	var names: Array[String] = [
		"ambience", "torch", "tension", "music", "music_delve", "music_boss", "heartbeat",
		"drip_a", "drip_b", "drip_c",
		"step_a", "step_b", "step_c", "step_heavy",
		"swing", "swing_heavy", "hit", "spark", "hurt",
		"die", "die_enemy", "die_boss",
		"magic", "fire", "arrow",
		"chest", "pickup", "drink",
		"ui", "ui_open", "dodge",
		"roar", "hiss", "bone", "ghost",
		"slam", "tick", "descend", "level",
		"rubble", "gust", "unlock",
	]
	for id in names:
		var path := "res://assets/audio/%s.ogg" % id
		if not ResourceLoader.exists(path):
			continue
		var loaded: AudioStream = load(path)
		if LOOPS.has(id) and loaded is AudioStreamOggVorbis:
			var looped := loaded.duplicate() as AudioStreamOggVorbis
			looped.loop = true
			streams[id] = looped
		else:
			streams[id] = loaded


func _pools() -> void:
	for _i in 8:
		var player := AudioStreamPlayer.new()
		player.bus = "Ui"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		flat.append(player)
	for _i in 24:
		var voice := AudioStreamPlayer2D.new()
		voice.bus = "World"
		voice.max_distance = 780.0
		voice.attenuation = 1.15
		voice.panning_strength = 1.35
		voice.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(voice)
		spatial.append(voice)


func _beds() -> void:
	bed = _loop_player("ambience", "Ambient", bed_db)
	torch = _loop_player("torch", "Ambient", -23.0)
	tension = _loop_player("tension", "Ambient", -60.0)
	music = _loop_player("music", "Music", music_db)
	delve = _loop_player("music_delve", "Music", -60.0)
	boss_music = _loop_player("music_boss", "Music", -60.0)
	heartbeat = _loop_player("heartbeat", "Ambient", -22.0)
	_retarget()
	_snap_music()
	if bed:
		bed.play()
	if torch:
		torch.play()
	if music:
		music.play()
	if delve:
		delve.play()
	if boss_music:
		boss_music.play()
	if tension:
		tension.play()


func _snap_music() -> void:
	if music:
		music.volume_db = music_target
		music.pitch_scale = pitch_target
	if delve:
		delve.volume_db = delve_target
		delve.pitch_scale = pitch_target
	if boss_music:
		boss_music.volume_db = boss_target
		boss_music.pitch_scale = pitch_target
	if bed:
		bed.volume_db = bed_target
	if tension:
		tension.volume_db = tension_target
	if torch:
		torch.volume_db = torch_target


func _loop_player(id: String, bus: String, volume_db: float) -> AudioStreamPlayer:
	if not streams.has(id):
		return null
	var player := AudioStreamPlayer.new()
	player.stream = streams[id]
	player.bus = bus
	player.volume_db = volume_db
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	return player


func _process(delta: float) -> void:
	_glide(delta)
	drip_time -= delta
	rumble_time -= delta
	whisper_time -= delta
	var host := get_tree().get_first_node_in_group("player") as Node2D
	if host == null:
		return
	_heartbeat(host)
	if drip_time <= 0.0:
		var wait := randf_range(2.4, 6.8)
		if world_id == "tombs":
			wait *= 2.2
		elif world_id == "basements":
			wait *= 0.45
		elif world_id == "pit":
			wait *= 0.7
		elif world_id == "heart":
			wait *= 0.4
		drip_time = wait
		var which: int = randi() % 3
		var id := "drip_a"
		if which == 1:
			id = "drip_b"
		elif which == 2:
			id = "drip_c"
		var pos := _near(host.global_position, 120.0, 520.0)
		_world(id, pos, randf_range(-4.0, 2.0), randf_range(0.86, 1.16))
	if rumble_time <= 0.0:
		rumble_time = randf_range(12.0, 22.0)
		var far := _near(host.global_position, 280.0, 640.0)
		if gust_next:
			_world("gust", far, 0.0, randf_range(0.85, 1.05))
		else:
			_world("rubble", far, 0.0, randf_range(0.75, 1.05))
		gust_next = not gust_next
	if whisper_time <= 0.0:
		whisper_time = randf_range(18.0, 36.0)
		if randf() < 0.65:
			_world("ghost", _near(host.global_position, 70.0, 240.0), -10.0, randf_range(0.62, 0.82))


func _glide(delta: float) -> void:
	var k := 1.0 - exp(-delta * 1.6)
	_glide_player(music, music_target, pitch_target, k)
	_glide_player(delve, delve_target, pitch_target, k)
	_glide_player(boss_music, boss_target, pitch_target, k)
	_glide_player(bed, bed_target, pitch_target, k)
	_glide_player(tension, tension_target, pitch_target * 0.98, k)
	_glide_player(torch, torch_target, 1.0, k)


func _glide_player(player: AudioStreamPlayer, volume: float, pitch: float, k: float) -> void:
	if player == null:
		return
	player.volume_db = lerpf(player.volume_db, volume, k)
	player.pitch_scale = lerpf(player.pitch_scale, pitch, k)


func _heartbeat(host: Node2D) -> void:
	if heartbeat == null:
		return
	var hp := 1.0
	var mx := 1.0
	if "health" in host:
		hp = float(host.health)
	if "max_health" in host:
		mx = float(host.max_health)
	var low: bool = hp > 0.0 and mx > 0.0 and hp / mx < 0.35
	if low:
		if not heartbeat.playing:
			heartbeat.play()
	elif heartbeat.playing:
		heartbeat.stop()


func _near(origin: Vector2, close: float, far: float) -> Vector2:
	var ang: float = randf() * TAU
	var dist: float = randf_range(close, far)
	return origin + Vector2.from_angle(ang) * dist


func _ui(id: String, volume_db: float, pitch: float = 1.0) -> void:
	if not streams.has(id) or flat.is_empty():
		return
	var player: AudioStreamPlayer = flat[flat_i]
	flat_i = (flat_i + 1) % flat.size()
	player.stream = streams[id]
	player.volume_db = float(GAIN.get(id, -8.0)) + volume_db
	player.pitch_scale = clampf(pitch, 0.5, 1.8)
	player.bus = "Ui"
	player.play()


func _world(id: String, at: Vector2, volume_db: float, pitch: float) -> void:
	if not streams.has(id) or spatial.is_empty():
		return
	var host := get_tree().get_first_node_in_group("player") as Node2D
	if host and host.global_position.distance_to(at) > 900.0:
		return
	var voice: AudioStreamPlayer2D = spatial[spatial_i]
	spatial_i = (spatial_i + 1) % spatial.size()
	voice.stream = streams[id]
	voice.volume_db = float(GAIN.get(id, -6.0)) + volume_db
	voice.pitch_scale = clampf(pitch, 0.5, 1.8)
	voice.global_position = at
	voice.bus = "World"
	voice.play()


static func ensure_mix() -> void:
	if mix_ready:
		return
	mix_ready = true
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") != OK:
		return
	for key in mix.keys():
		mix[key] = clampf(float(cfg.get_value("audio", key, mix[key])), 0.0, 1.0)


static func mix_linear(key: String) -> float:
	ensure_mix()
	return clampf(float(mix.get(key, 1.0)), 0.0, 1.0)


static func set_volume(key: String, linear: float) -> void:
	ensure_mix()
	if not mix.has(key):
		return
	mix[key] = clampf(linear, 0.0, 1.0)
	_push_bus(key)
	var cfg := ConfigFile.new()
	cfg.load("user://settings.cfg")
	for saved in mix.keys():
		cfg.set_value("audio", saved, mix[saved])
	cfg.save("user://settings.cfg")


static func apply_mix() -> void:
	ensure_mix()
	for key in mix.keys():
		_push_bus(key)


static func _push_bus(key: String) -> void:
	var bus_name := "Master"
	if key == "music":
		bus_name = "Music"
	elif key == "ambient":
		bus_name = "Ambient"
	elif key == "effects":
		bus_name = "World"
	elif key == "ui":
		bus_name = "Ui"
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var linear := clampf(float(mix.get(key, 1.0)), 0.0, 1.0)
	var db := -80.0 if linear <= 0.001 else linear_to_db(linear)
	AudioServer.set_bus_volume_db(idx, db)
