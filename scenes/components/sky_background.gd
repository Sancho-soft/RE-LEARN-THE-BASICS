# res://scenes/components/sky_background.gd
# Node: SkyBackground (Control)
extends Control

@export var cloud_speeds: Array[float] = [24.0, 16.0, 30.0, 19.0]

@onready var _sky_color: ColorRect = $SkyColor
@onready var _clouds_layer: Control = $CloudsLayer
@onready var _birds_layer: Control = $BirdsLayer
@onready var _sun: TextureRect = $Sun
@onready var _hills: TextureRect = $Hills

const DEFAULT_SKY_COLOR: Color = Color(0.556863, 0.792157, 0.901961, 1.0)
const HILLS_DEFAULT_TEX: Texture2D = preload("res://assets/art/hills_bg.svg")
const HILLS_SNOW_TEX: Texture2D = preload("res://assets/art/hills_snow.svg")

var _time: float = 0.0
var _cloud_base_y: Array[float] = []
var _bird_base_y: Array[float] = []
var _gold_bg_fx: MenuGoldFX
var _gold_fg_fx: MenuGoldFX
var _active_theme: String = "__init__"


func _ready() -> void:
	_sun.pivot_offset = _sun.size * 0.5
	for c: Node in _clouds_layer.get_children():
		var ctrl: Control = c as Control
		_cloud_base_y.append(ctrl.position.y if ctrl != null else 0.0)
	for b: Node in _birds_layer.get_children():
		var ctrl: Control = b as Control
		if ctrl != null:
			ctrl.pivot_offset = ctrl.size * 0.5
			_bird_base_y.append(ctrl.position.y)

	_gold_bg_fx = MenuGoldFX.new()
	add_child(_gold_bg_fx)
	move_child(_gold_bg_fx, 1) # Right above SkyColor, behind Sun, Clouds, Birds, and Hills

	_gold_fg_fx = MenuGoldFX.new()
	add_child(_gold_fg_fx) # In front of Hills & Clouds on every screen for petals/sparkles depth!

	GameState.settings_changed.connect(_on_settings_changed)
	GameState.stats_changed.connect(_on_stats_changed)
	_apply_motion_setting()
	_sync_gold_theme()


func _on_settings_changed() -> void:
	_apply_motion_setting()
	_sync_gold_theme()


func _on_stats_changed(_c: int, _s: int) -> void:
	_sync_gold_theme()


func _sync_gold_theme() -> void:
	var fx_theme: String = GameState.get_active_world_bg_theme()
	if fx_theme == _active_theme:
		return
	apply_gold_theme(fx_theme)


func apply_gold_theme(theme_id: String) -> void:
	_active_theme = theme_id
	if _gold_bg_fx != null:
		_gold_bg_fx.setup_theme(theme_id, false)
	if _gold_fg_fx != null:
		_gold_fg_fx.setup_theme(theme_id, true)
	_hills.texture = HILLS_SNOW_TEX if theme_id == "christmas" else HILLS_DEFAULT_TEX
	match theme_id:
		"aurora":
			# Arctic Northern Lights night sky
			_sky_color.color = Color(0.06, 0.11, 0.24, 1.0)
			_sun.visible = false
			_clouds_layer.modulate = Color(0.58, 0.76, 0.95, 0.42)
			_birds_layer.visible = false
			_hills.modulate = Color(0.42, 0.66, 0.80, 1.0)
		"meteor":
			# Cosmic Starfall royal twilight sky
			_sky_color.color = Color(0.09, 0.06, 0.22, 1.0)
			_sun.visible = false
			_clouds_layer.modulate = Color(0.76, 0.60, 0.94, 0.34)
			_birds_layer.visible = false
			_hills.modulate = Color(0.46, 0.38, 0.68, 1.0)
		"blossom":
			# Golden-hour Sakura Sunset sky
			_sky_color.color = Color(0.98, 0.70, 0.58, 1.0)
			_sun.visible = true
			_sun.modulate = Color(1.0, 0.94, 0.70, 1.0)
			_clouds_layer.modulate = Color(1.0, 0.88, 0.84, 0.88)
			_birds_layer.visible = true
			_birds_layer.modulate = Color(0.96, 0.72, 0.58, 0.88)
			_hills.modulate = Color(1.0, 0.78, 0.70, 1.0)
		"christmas":
			# Cozy December Snowy Winter Wonderland (default background only; never overrides Gold stickers!)
			_sky_color.color = Color(0.10, 0.20, 0.36, 1.0)
			_sun.visible = false
			_clouds_layer.modulate = Color(0.88, 0.95, 1.0, 0.58)
			_birds_layer.visible = false
			_hills.modulate = Color.WHITE
		_:
			# Classic cozy daytime sky
			_sky_color.color = DEFAULT_SKY_COLOR
			_sun.visible = true
			_sun.modulate = Color.WHITE
			_clouds_layer.modulate = Color.WHITE
			_birds_layer.visible = true
			_birds_layer.modulate = Color.WHITE
			_hills.modulate = Color.WHITE


# With Reduce Motion on, the sky becomes a calm still picture.
func _apply_motion_setting() -> void:
	set_process(not GameState.reduce_motion)
	if GameState.reduce_motion:
		_sun.rotation = 0.0
		_sun.scale = Vector2.ONE


func _process(delta: float) -> void:
	_time += delta
	_sun.rotation = sin(_time * 0.4) * 0.08
	var sun_pulse: float = 1.0 + sin(_time * 1.2) * 0.03
	_sun.scale = Vector2(sun_pulse, sun_pulse)

	var view_width: float = size.x if size.x > 0.0 else 1280.0
	var clouds: Array[Node] = _clouds_layer.get_children()
	for i: int in clouds.size():
		var cloud: Control = clouds[i] as Control
		if cloud == null:
			continue
		var speed: float = cloud_speeds[i] if i < cloud_speeds.size() else 20.0
		cloud.position.x += speed * delta
		if i < _cloud_base_y.size():
			cloud.position.y = _cloud_base_y[i] + sin(_time * 0.9 + float(i) * 1.6) * 5.0
		if cloud.position.x > view_width + 40.0:
			cloud.position.x = -cloud.size.x - 40.0

	var birds: Array[Node] = _birds_layer.get_children()
	for i: int in birds.size():
		var bird: Control = birds[i] as Control
		if bird == null:
			continue
		var b_speed: float = 52.0 if i == 0 else 42.0
		bird.position.x += b_speed * delta
		if i < _bird_base_y.size():
			bird.position.y = _bird_base_y[i] + sin(_time * 2.2 + float(i) * 2.1) * 8.0
		# Subtle wing-flap squash
		bird.scale = Vector2(1.0, 0.85 + 0.2 * absf(sin(_time * 5.5 + float(i))))
		if bird.position.x > view_width + 60.0:
			bird.position.x = -bird.size.x - 80.0
