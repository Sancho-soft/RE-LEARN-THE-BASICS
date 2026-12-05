# res://scripts/ui/talking_avatar.gd
# Expressive character animation + typewriter talking controller for Pip and NPC portraits.
# Features grounded squash-and-stretch breathing, natural blinking, idle perks,
# smooth syllable talking motion, and joyful reaction animations.
class_name TalkingAvatar
extends Node

const CHARS_PER_SEC: float = 48.0
const FLAP_INTERVAL: float = 0.085
const PIP_IDLE_PATH: String = "res://assets/art/mascot.svg"
const PIP_BLINK_TEX: Texture2D = preload("res://assets/art/mascot_blink.svg")
const PIP_HAPPY_TEX: Texture2D = preload("res://assets/art/mascot_happy.svg")
const PIP_CHAMP_IDLE_PATH: String = "res://assets/art/mascot_champion.svg"
const PIP_CHAMP_BLINK_TEX: Texture2D = preload("res://assets/art/mascot_champion_blink.svg")
const PIP_CHAMP_HAPPY_TEX: Texture2D = preload("res://assets/art/mascot_champion_happy.svg")
const PIP_XMAS_IDLE_PATH: String = "res://assets/art/mascot_christmas.svg"
const PIP_XMAS_BLINK_TEX: Texture2D = preload("res://assets/art/mascot_christmas_blink.svg")
const PIP_XMAS_HAPPY_TEX: Texture2D = preload("res://assets/art/mascot_christmas_happy.svg")

var portrait: TextureRect
var speech_label: Label
var idle_texture: Texture2D
var talk_texture: Texture2D
var blink_texture: Texture2D
var happy_texture: Texture2D
var talk_volume_db: float = -9.0
var is_champion_mode: bool = false

var _is_talking: bool = false
var _char_progress: float = 0.0
var _target_chars: int = 0
var _flap_timer: float = 0.0
var _mouth_open: bool = false
var _chirp_counter: int = 0

var _idle_time: float = 0.0
var _blink_cooldown: float = 2.6
var _blink_remaining: float = 0.0
var _perk_cooldown: float = 6.5
var _target_scale: Vector2 = Vector2.ONE
var _target_rot: float = 0.0
var _base_y: float = 0.0
var _has_base_y: bool = false
var _react_tween: Tween


func setup(p_portrait: TextureRect, p_label: Label, p_idle: Texture2D, p_talk: Texture2D = null) -> void:
	portrait = p_portrait
	speech_label = p_label
	set_textures(p_idle, p_talk)
	if portrait != null:
		_sync_grounded_pivot()
		portrait.texture = idle_texture
		_blink_cooldown = randf_range(2.2, 4.4)
		_perk_cooldown = randf_range(5.5, 9.0)


func set_textures(p_idle: Texture2D, p_talk: Texture2D = null) -> void:
	idle_texture = p_idle
	talk_texture = p_talk if p_talk != null else p_idle
	var res_path: String = idle_texture.resource_path if idle_texture != null else ""
	if res_path == PIP_XMAS_IDLE_PATH:
		blink_texture = PIP_XMAS_BLINK_TEX
		happy_texture = PIP_XMAS_HAPPY_TEX
	elif res_path == PIP_CHAMP_IDLE_PATH:
		blink_texture = PIP_CHAMP_BLINK_TEX
		happy_texture = PIP_CHAMP_HAPPY_TEX
		is_champion_mode = true
	elif res_path == PIP_IDLE_PATH:
		blink_texture = PIP_BLINK_TEX
		happy_texture = PIP_HAPPY_TEX
	else:
		blink_texture = null
		happy_texture = talk_texture
	if portrait != null and not _mouth_open and _blink_remaining <= 0.0:
		portrait.texture = idle_texture


func _sync_grounded_pivot() -> void:
	if portrait == null:
		return
	var sz: Vector2 = portrait.size if portrait.size.x > 1.0 and portrait.size.y > 1.0 else portrait.custom_minimum_size
	# Anchor pivot near Pip's feet for natural grounded squash & stretch
	portrait.pivot_offset = Vector2(sz.x * 0.5, sz.y * 0.88)


func _capture_base_y() -> void:
	if portrait != null and not _has_base_y and portrait.size.y > 0.0:
		_base_y = portrait.position.y
		_has_base_y = true


func say(text: String) -> void:
	if speech_label == null:
		return
	speech_label.text = text
	if GameState.reduce_motion:
		speech_label.visible_characters = -1
		_stop_talking()
		return

	_target_chars = text.length()
	_char_progress = 0.0
	speech_label.visible_characters = 0
	_is_talking = true
	_flap_timer = 0.0
	_chirp_counter = 0
	_mouth_open = true
	_blink_remaining = 0.0
	if portrait != null and (_react_tween == null or not _react_tween.is_running()):
		_sync_grounded_pivot()
		portrait.texture = talk_texture


func finish_now() -> void:
	if speech_label != null:
		speech_label.visible_characters = -1
	_stop_talking()


func react_happy() -> void:
	if portrait == null or GameState.reduce_motion:
		return
	_sync_grounded_pivot()
	_capture_base_y()
	portrait.texture = happy_texture if happy_texture != null else talk_texture
	_kill_react_tween()

	_react_tween = create_tween()
	# Anticipation crouch
	_react_tween.tween_property(portrait, "scale", Vector2(1.13, 0.86), 0.07).set_ease(Tween.EASE_OUT)
	# Springy joyful hop up
	_react_tween.tween_property(portrait, "scale", Vector2(0.92, 1.14), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_react_tween.parallel().tween_property(portrait, "position:y", _base_y - 18.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_react_tween.parallel().tween_property(portrait, "rotation", 0.07, 0.14)
	# Soft cushioned landing
	_react_tween.tween_property(portrait, "position:y", _base_y, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_react_tween.parallel().tween_property(portrait, "scale", Vector2(1.10, 0.90), 0.10)
	_react_tween.parallel().tween_property(portrait, "rotation", -0.04, 0.10)
	# Elastic settle
	_react_tween.tween_property(portrait, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_react_tween.parallel().tween_property(portrait, "rotation", 0.0, 0.14)
	_react_tween.tween_callback(_restore_idle_pose)


func react_dance() -> void:
	if portrait == null or GameState.reduce_motion:
		return
	_sync_grounded_pivot()
	_capture_base_y()
	portrait.texture = happy_texture if happy_texture != null else talk_texture
	_kill_react_tween()

	_react_tween = create_tween()
	for beat: int in range(3):
		var dir: float = 1.0 if beat % 2 == 0 else -1.0
		_react_tween.tween_property(portrait, "rotation", dir * 0.13, 0.11).set_trans(Tween.TRANS_SINE)
		_react_tween.parallel().tween_property(portrait, "scale", Vector2(1.08, 0.92), 0.09)
		_react_tween.parallel().tween_property(portrait, "position:y", _base_y - 10.0, 0.09).set_ease(Tween.EASE_OUT)
		_react_tween.tween_property(portrait, "position:y", _base_y, 0.09).set_ease(Tween.EASE_IN)
		_react_tween.parallel().tween_property(portrait, "scale", Vector2(0.95, 1.06), 0.09)
	_react_tween.tween_property(portrait, "rotation", 0.0, 0.14).set_ease(Tween.EASE_OUT)
	_react_tween.parallel().tween_property(portrait, "scale", Vector2.ONE, 0.14).set_ease(Tween.EASE_OUT)
	_react_tween.tween_callback(_restore_idle_pose)


func react_spin_hop() -> void:
	if portrait == null or GameState.reduce_motion:
		return
	var sz: Vector2 = portrait.size if portrait.size.x > 1.0 else portrait.custom_minimum_size
	portrait.pivot_offset = sz * 0.5
	_capture_base_y()
	portrait.texture = happy_texture if happy_texture != null else talk_texture
	_kill_react_tween()

	_react_tween = create_tween()
	_react_tween.tween_property(portrait, "scale", Vector2(1.12, 0.86), 0.07)
	_react_tween.tween_property(portrait, "position:y", _base_y - 26.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_react_tween.parallel().tween_property(portrait, "rotation", TAU, 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_react_tween.parallel().tween_property(portrait, "scale", Vector2(0.96, 1.08), 0.18)
	_react_tween.tween_property(portrait, "position:y", _base_y, 0.20).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_react_tween.parallel().tween_property(portrait, "scale", Vector2.ONE, 0.18)
	_react_tween.tween_callback(func() -> void:
		if portrait != null:
			portrait.rotation = 0.0
			_sync_grounded_pivot()
		_restore_idle_pose()
	)


func react_curious() -> void:
	if portrait == null or GameState.reduce_motion:
		return
	_sync_grounded_pivot()
	_kill_react_tween()
	_react_tween = create_tween()
	_react_tween.tween_property(portrait, "rotation", -0.13, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_react_tween.parallel().tween_property(portrait, "scale", Vector2(0.96, 1.05), 0.13)
	_react_tween.tween_interval(0.12)
	_react_tween.tween_property(portrait, "rotation", 0.04, 0.13)
	_react_tween.tween_property(portrait, "rotation", 0.0, 0.12)
	_react_tween.parallel().tween_property(portrait, "scale", Vector2.ONE, 0.12)


func react_royal_bow() -> void:
	if portrait == null or GameState.reduce_motion:
		return
	_sync_grounded_pivot()
	_capture_base_y()
	portrait.texture = happy_texture if happy_texture != null else talk_texture
	_kill_react_tween()

	_react_tween = create_tween()
	# Heroic cape puff tall pose
	_react_tween.tween_property(portrait, "scale", Vector2(0.93, 1.12), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_react_tween.parallel().tween_property(portrait, "position:y", _base_y - 10.0, 0.14)
	# Regal theatrical bow
	_react_tween.tween_property(portrait, "rotation", 0.22, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_react_tween.parallel().tween_property(portrait, "scale", Vector2(1.10, 0.88), 0.18)
	_react_tween.parallel().tween_property(portrait, "position:y", _base_y + 4.0, 0.18)
	_react_tween.tween_interval(0.16)
	# Triumphant rebound pop
	_react_tween.tween_property(portrait, "rotation", -0.06, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_react_tween.parallel().tween_property(portrait, "scale", Vector2(0.96, 1.09), 0.14)
	_react_tween.parallel().tween_property(portrait, "position:y", _base_y - 16.0, 0.14)
	_react_tween.tween_property(portrait, "position:y", _base_y, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_react_tween.parallel().tween_property(portrait, "scale", Vector2.ONE, 0.16)
	_react_tween.parallel().tween_property(portrait, "rotation", 0.0, 0.16)
	_react_tween.tween_callback(_restore_idle_pose)


func _kill_react_tween() -> void:
	if _react_tween != null and _react_tween.is_valid():
		_react_tween.kill()


func _restore_idle_pose() -> void:
	if portrait == null:
		return
	if _has_base_y:
		portrait.position.y = _base_y
	if not _is_talking:
		portrait.texture = idle_texture


func _process(delta: float) -> void:
	if portrait == null or GameState.reduce_motion:
		return

	if _is_talking:
		_char_progress += CHARS_PER_SEC * delta
		var shown: int = mini(_target_chars, int(_char_progress))
		speech_label.visible_characters = shown

		var react_active: bool = _react_tween != null and _react_tween.is_running()
		_flap_timer += delta
		if _flap_timer >= FLAP_INTERVAL:
			_flap_timer = 0.0
			_mouth_open = not _mouth_open
			if not react_active:
				portrait.texture = talk_texture if _mouth_open else idle_texture
				_target_scale = Vector2(1.05, 0.94) if _mouth_open else Vector2(0.96, 1.05)
				_target_rot = 0.045 if _mouth_open else -0.045
			if _mouth_open:
				_chirp_counter += 1
				if _chirp_counter % 2 == 1:
					GameState.play_sfx(&"talk", talk_volume_db)

		if not react_active:
			var smooth: float = clampf(delta * 20.0, 0.0, 1.0)
			portrait.scale = portrait.scale.lerp(_target_scale, smooth)
			portrait.rotation = lerpf(portrait.rotation, _target_rot, smooth)

		if shown >= _target_chars:
			speech_label.visible_characters = -1
			_is_talking = false
			_mouth_open = false
			if not react_active:
				_stop_talking()
	else:
		if _react_tween == null or not _react_tween.is_running():
			_sync_grounded_pivot()
			_capture_base_y()
			_idle_time += delta

			# Cozy volume-preserving breathing + playful gentle feather sway (extra regal energy for Champion Pip!)
			var breath_amp: float = 0.040 if is_champion_mode else 0.032
			var breath: float = sin(_idle_time * (2.9 if is_champion_mode else 2.5)) * breath_amp
			var sway: float = sin(_idle_time * 1.45) * (0.042 if is_champion_mode else 0.030) + sin(_idle_time * 2.9) * 0.010
			portrait.scale = portrait.scale.lerp(Vector2(1.0 - breath * 0.72, 1.0 + breath), clampf(delta * 10.0, 0.0, 1.0))
			portrait.rotation = lerpf(portrait.rotation, sway, clampf(delta * 10.0, 0.0, 1.0))

			# Natural autonomous blinking
			if blink_texture != null:
				if _blink_remaining > 0.0:
					_blink_remaining -= delta
					if _blink_remaining <= 0.0:
						portrait.texture = idle_texture
				else:
					_blink_cooldown -= delta
					if _blink_cooldown <= 0.0:
						portrait.texture = blink_texture
						_blink_remaining = 0.13
						_blink_cooldown = randf_range(0.18, 0.24) if randf() < 0.22 else randf_range(2.6, 5.2)

			# Occasional cute mini perk-hop so Pip feels alive while idling
			_perk_cooldown -= delta
			if _perk_cooldown <= 0.0:
				_perk_cooldown = randf_range(6.5, 11.0)
				_play_idle_perk()


func _play_idle_perk() -> void:
	if portrait == null or _is_talking or GameState.reduce_motion:
		return
	_capture_base_y()
	_kill_react_tween()
	_react_tween = create_tween()
	_react_tween.tween_property(portrait, "scale", Vector2(1.07, 0.93), 0.08)
	_react_tween.tween_property(portrait, "position:y", _base_y - 8.0, 0.11).set_ease(Tween.EASE_OUT)
	_react_tween.parallel().tween_property(portrait, "scale", Vector2(0.96, 1.06), 0.11)
	_react_tween.tween_property(portrait, "position:y", _base_y, 0.12).set_ease(Tween.EASE_IN)
	_react_tween.parallel().tween_property(portrait, "scale", Vector2.ONE, 0.12)


func _stop_talking() -> void:
	_is_talking = false
	_mouth_open = false
	if portrait != null:
		portrait.texture = idle_texture
		portrait.scale = Vector2.ONE
		portrait.rotation = 0.0
		if _has_base_y:
			portrait.position.y = _base_y
