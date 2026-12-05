class_name AmbientDirector
extends Node
## Direção de atmosfera por sala: partículas sutis e eventos sonoros contextuais.
## Não altera puzzles, navegação, percepção dos inimigos ou progresso.

const EVENT_INTERVAL_MIN := 22.0
const EVENT_INTERVAL_MAX := 38.0
const MIN_PLAYER_DISTANCE := 88.0
const MAX_PLAYER_DISTANCE := 260.0

var room: Room
var player: Player
var particles: CPUParticles2D
var _rng := RandomNumberGenerator.new()
var _elapsed := 0.0
var _next_event := 28.0

func setup(p_room: Room, p_player: Player) -> void:
	room = p_room
	player = p_player
	_rng.seed = hash("%s:%d" % [room.id, Time.get_ticks_usec()])
	_build_ambient_particles()
	_schedule_event()

func _build_ambient_particles() -> void:
	if room == null:
		return
	particles = CPUParticles2D.new()
	particles.name = "AmbientDust"
	var bounds := room.pixel_size()
	particles.position = bounds * 0.5
	particles.amount = clampi(int(bounds.x * bounds.y / 12000.0), 10, 26)
	particles.lifetime = 8.0
	particles.preprocess = 3.0
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = bounds * 0.48
	particles.direction = Vector2(1.0, -0.25)
	particles.spread = 35.0
	particles.gravity = Vector2(-1.0, -1.5)
	particles.initial_velocity_min = 1.0
	particles.initial_velocity_max = 4.0
	particles.angular_velocity_min = -8.0
	particles.angular_velocity_max = 8.0
	particles.scale_amount_min = 1.0
	particles.scale_amount_max = 1.0
	particles.color = _particle_color(str(room.spec.get("theme", "orfanato")))
	particles.emitting = not SettingsManager.reduce_distortion
	room.add_child(particles)
	SettingsManager.settings_changed.connect(_on_settings_changed)

func _particle_color(theme_name: String) -> Color:
	match theme_name:
		"laboratorio":
			return Color(0.68, 0.79, 0.88, 0.32)
		"organico":
			return Color(0.62, 0.76, 0.55, 0.34)
		"exterior":
			return Color(0.76, 0.78, 0.67, 0.28)
		_:
			return Color(0.78, 0.74, 0.63, 0.3)

func _on_settings_changed() -> void:
	if is_instance_valid(particles):
		particles.emitting = not SettingsManager.reduce_distortion

func _schedule_event() -> void:
	_elapsed = 0.0
	_next_event = _rng.randf_range(EVENT_INTERVAL_MIN, EVENT_INTERVAL_MAX)

func _process(delta: float) -> void:
	if GameManager.test_mode or get_tree().paused or GameManager.is_chased():
		return
	if room == null or player == null or not is_instance_valid(room) or not is_instance_valid(player):
		return
	if player.hiding or player.captured:
		return
	_elapsed += delta
	if _elapsed < _next_event:
		return
	_play_contextual_event()
	_schedule_event()

func _pick_event_position() -> Vector2:
	if room == null or player == null:
		return Vector2.ZERO
	var player_pos := player.position
	for attempt in 18:
		var tx := _rng.randi_range(2, maxi(2, room.size_tiles.x - 3))
		var ty := _rng.randi_range(2, maxi(2, room.size_tiles.y - 3))
		var candidate := room.nav.center_of(Vector2i(tx, ty))
		var distance := candidate.distance_to(player_pos)
		if distance < MIN_PLAYER_DISTANCE or distance > MAX_PLAYER_DISTANCE:
			continue
		if room.nav.is_free_point(candidate):
			return candidate
	return player_pos + Vector2(120.0, 0.0)

func _play_contextual_event() -> void:
	if _rng.randf() < 0.22:
		return
	var event_pos := _pick_event_position()
	var sound := "whisper"
	var subtitle := "[Sussurro distante]"
	var volume := -18.0
	match _rng.randi_range(0, 8):
		0:
			sound = "whisper"
			subtitle = "[Uma voz atravessa o corredor]"
		1:
			sound = "drag"
			subtitle = ""
			volume = -20.0
		2:
			sound = "door_open"
			subtitle = "[Uma porta range ao longe]"
			volume = -22.0
		3:
			sound = "rumble"
			subtitle = "[A estrutura estala]"
			volume = -21.0
		4:
			sound = "breath"
			subtitle = "[Respiração distante]"
			volume = -19.0
		5:
			sound = "drop"
			subtitle = "[Algo caiu em outra sala]"
			volume = -20.0
		6:
			sound = "metal_creak"
			subtitle = "[Metal range lentamente]"
			volume = -23.0
		7:
			sound = "pipe_drip"
			subtitle = ""
			volume = -17.0
		8:
			sound = "radio_static"
			subtitle = "[Um rádio chia ao longe]"
			volume = -24.0
	AudioManager.play_at(sound, event_pos, volume, subtitle)