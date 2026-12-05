# res://scenes/menu/main_menu.gd
# Node: MainMenu (Control)
extends Control

const ACTIVITIES_SCENE: String = "res://scenes/activities/activities_screen.tscn"
const CHALLENGES_SCENE: String = "res://scenes/challenges/challenges_screen.tscn"
const PROGRESS_SCENE: String = "res://scenes/menu/progress_screen.tscn"
const SETTINGS_SCENE: String = "res://scenes/menu/settings.tscn"
const ABOUT_SCENE: String = "res://scenes/menu/about_screen.tscn"

const MASCOT_IDLE: Texture2D = preload("res://assets/art/mascot.svg")
const MASCOT_TALK: Texture2D = preload("res://assets/art/mascot_talk.svg")
const MASCOT_CHAMP_IDLE: Texture2D = preload("res://assets/art/mascot_champion.svg")
const MASCOT_CHAMP_TALK: Texture2D = preload("res://assets/art/mascot_champion_talk.svg")
const MASCOT_XMAS_IDLE: Texture2D = preload("res://assets/art/mascot_christmas.svg")
const MASCOT_XMAS_TALK: Texture2D = preload("res://assets/art/mascot_christmas_talk.svg")
const LOCK_ICON: Texture2D = preload("res://assets/ui/lock.svg")
const CROWN_ICON: Texture2D = preload("res://assets/art/stickers/sticker_crown.svg")
const SPARKLE_ICON: Texture2D = preload("res://assets/art/sparkle.svg")
const STAR_ICON: Texture2D = preload("res://assets/ui/star.svg")
const STAR_RAINBOW: Texture2D = preload("res://assets/ui/star_rainbow.svg")
const TROPHY_ICON: Texture2D = preload("res://assets/art/stickers/sticker_trophy.svg")
const JUICY_BUTTON_SCRIPT: Script = preload("res://scenes/components/juicy_button.gd")
const GAME_THEME: Theme = preload("res://assets/ui/game_theme.tres")

@onready var _sky_bg: Control = $SkyBackground
@onready var _coins_label: Label = %CoinsLabel
@onready var _stars_label: Label = %StarsLabel
@onready var _star_icon: TextureRect = $MarginContainer/CenterContainer/ContentRow/MascotColumn/StatsPanel/StatsRow/StarsBox/StarIcon
@onready var _badge_icon: StickerView = %BadgeIcon
@onready var _mascot: TextureRect = %MascotTexture
@onready var _greeting_label: Label = %GreetingLabel
@onready var _mascot_card: PanelContainer = %MascotCard
@onready var _menu_panel: PanelContainer = %MenuPanel
@onready var _version_pill: PanelContainer = $VersionPill
@onready var _version_label: Label = $VersionPill/VersionLabel

@onready var _play_btn: Button = %PlayButton
@onready var _challenges_btn: Button = %ChallengesButton
@onready var _progress_btn: Button = %ProgressButton
@onready var _settings_btn: Button = %SettingsButton
@onready var _about_btn: Button = %AboutButton
@onready var _quit_btn: Button = %QuitButton

var _talker: TalkingAvatar
var _greeting_index: int = 0
var _is_completed: bool = false
var _champion_aura: Control
var _champion_sparkles: Array[TextureRect] = []
var _champion_time: float = 0.0
var _trick_index: int = 0
var _gold_fg_fx: MenuGoldFX
var _active_gold_fx: String = ""
var _cert_layer: CanvasLayer
var _profile_layer: CanvasLayer
var _profile_btn: Button
var _quests_btn: Button
var _version_lights: Control
var _holiday_time: float = 0.0


func _ready() -> void:
	GameState.set_bgm_context(&"menu")
	_is_completed = GameState.is_game_completed()
	_setup_gold_menu_layers()
	_setup_profile_and_quests_bar()
	_setup_version_christmas_lights()
	_update_stats(GameState.coins, GameState.stars)
	GameState.stats_changed.connect(_update_stats)
	_configure_challenges_button()
	_setup_keyboard_navigation()
	_connect_signals()

	_talker = TalkingAvatar.new()
	add_child(_talker)
	if GameState.is_christmas_active():
		_talker.setup(_mascot, _greeting_label, MASCOT_XMAS_IDLE, MASCOT_XMAS_TALK)
		if _is_completed:
			_talker.is_champion_mode = true
			_setup_champion_pip()
	elif _is_completed:
		_talker.setup(_mascot, _greeting_label, MASCOT_CHAMP_IDLE, MASCOT_CHAMP_TALK)
		_setup_champion_pip()
	else:
		_talker.setup(_mascot, _greeting_label, MASCOT_IDLE, MASCOT_TALK)
	_mascot_card.gui_input.connect(_on_mascot_card_clicked)

	if not GameState.reduce_motion:
		_play_entrance()
	_say_welcome()


func _setup_version_christmas_lights() -> void:
	if _version_pill == null or not GameState.is_christmas_active():
		return
	var v_style: StyleBoxFlat = StyleBoxFlat.new()
	v_style.content_margin_left = 18.0
	v_style.content_margin_top = 7.0
	v_style.content_margin_right = 18.0
	v_style.content_margin_bottom = 7.0
	v_style.bg_color = Color(0.11, 0.24, 0.22, 0.94)
	v_style.border_width_left = 3
	v_style.border_width_top = 3
	v_style.border_width_right = 3
	v_style.border_width_bottom = 5
	v_style.border_color = Color(0.95, 0.78, 0.24, 1.0)
	v_style.corner_radius_top_left = 16
	v_style.corner_radius_top_right = 16
	v_style.corner_radius_bottom_right = 16
	v_style.corner_radius_bottom_left = 16
	_version_pill.add_theme_stylebox_override("panel", v_style)
	if _version_label != null:
		_version_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80, 1.0))

	_version_lights = Control.new()
	_version_lights.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_version_lights.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_version_lights.clip_contents = false
	_version_lights.draw.connect(_draw_version_christmas_lights)
	# Add as sibling on MainMenu (not inside PanelContainer!) so content_margin never offsets the lights!
	add_child(_version_lights)


func _draw_version_christmas_lights() -> void:
	if _version_lights == null or _version_pill == null or not GameState.is_christmas_active():
		return
	var r: Rect2 = _version_pill.get_rect()
	if r.size.x < 10.0 or r.size.y < 10.0:
		return
	var palette: Array[Color] = [
		Color(1.0, 0.28, 0.32, 1.0), # Ruby Red
		Color(1.0, 0.86, 0.24, 1.0), # Warm Gold
		Color(0.28, 0.94, 0.50, 1.0), # Emerald Green
		Color(0.36, 0.86, 1.0, 1.0), # Ice Cyan
	]
	# String glowing fairy light bulbs cleanly along the exact outer golden rim of VersionPill!
	var x0: float = r.position.x
	var y0: float = r.position.y
	var x1: float = r.position.x + r.size.x
	var y1: float = r.position.y + r.size.y
	var w: float = r.size.x
	var h: float = r.size.y
	var pts: Array[Vector2] = [
		Vector2(x0 + 16.0, y0 + 1.0),
		Vector2(x0 + w * 0.36, y0 + 1.0),
		Vector2(x0 + w * 0.64, y0 + 1.0),
		Vector2(x1 - 16.0, y0 + 1.0),
		Vector2(x1 - 1.0, y0 + h * 0.50),
		Vector2(x1 - 16.0, y1 - 2.0),
		Vector2(x0 + w * 0.64, y1 - 2.0),
		Vector2(x0 + w * 0.36, y1 - 2.0),
		Vector2(x0 + 16.0, y1 - 2.0),
		Vector2(x0 + 1.0, y0 + h * 0.50),
	]
	for i: int in pts.size():
		var bp: Vector2 = pts[i]
		var col: Color = palette[i % palette.size()]
		var wave: float = 0.85 if GameState.reduce_motion else (0.45 + 0.55 * absf(sin(_holiday_time * 4.2 + float(i) * 0.85)))
		var halo: Color = col
		halo.a = 0.28 * wave
		_version_lights.draw_circle(bp, 8.2 * (0.78 + 0.30 * wave), halo)
		var core: Color = col
		core.a = 0.80 + 0.20 * wave
		_version_lights.draw_circle(bp, 3.6, core)
		_version_lights.draw_circle(bp - Vector2(1.0, 1.0), 1.3, Color(1.0, 1.0, 1.0, 0.92 * wave))

	# Cozy hand-drawn snowdrift frosting caps resting on top of MascotCard & MenuPanel during December!
	if GameState.get_sticker_menu_fx(GameState.equipped_sticker).is_empty():
		if _mascot_card != null and _mascot_card.modulate.a > 0.85:
			_draw_card_snow_cap(_mascot_card.get_global_rect())
		if _menu_panel != null and _menu_panel.modulate.a > 0.85:
			_draw_card_snow_cap(_menu_panel.get_global_rect())


func _draw_card_snow_cap(card_rect: Rect2) -> void:
	if card_rect.size.x < 60.0:
		return
	var x0: float = card_rect.position.x + 18.0
	var x1: float = card_rect.position.x + card_rect.size.x - 18.0
	var y_top: float = card_rect.position.y - 3.0
	var steps: int = 24
	var top_pts: PackedVector2Array = PackedVector2Array()
	var bot_pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(steps + 1):
		var u: float = float(i) / float(steps)
		var x: float = lerpf(x0, x1, u)
		var mound: float = sin(u * PI) * 8.0 + sin(u * PI * 3.0) * 2.5
		var drip: float = 5.0 + sin(u * PI) * 5.0 + absf(sin(u * PI * 4.5)) * 7.5
		top_pts.append(Vector2(x, y_top - mound))
		bot_pts.append(Vector2(x, y_top + drip))
	var poly: PackedVector2Array = PackedVector2Array()
	for pt: Vector2 in top_pts:
		poly.append(pt)
	for i: int in range(bot_pts.size() - 1, -1, -1):
		poly.append(bot_pts[i])
	_version_lights.draw_colored_polygon(poly, Color(0.95, 0.98, 1.0, 0.96))
	_version_lights.draw_polyline(top_pts, Color(0.184314, 0.282353, 0.345098, 0.82), 3.2, true)
	_version_lights.draw_polyline(bot_pts, Color(0.76, 0.88, 0.97, 0.90), 2.8, true)


func _setup_profile_and_quests_bar() -> void:
	var mascot_col: VBoxContainer = _mascot_card.get_parent() as VBoxContainer
	if mascot_col == null:
		return
	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size = Vector2(340, 0)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	mascot_col.add_child(row)
	mascot_col.move_child(row, 1)

	_profile_btn = Button.new()
	_profile_btn.text = GameState.player_name
	_profile_btn.tooltip_text = "Change player name or switch between 3 Save Slots"
	_profile_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_profile_btn.set_script(JUICY_BUTTON_SCRIPT)
	_profile_btn.add_theme_font_size_override("font_size", 15)
	_apply_pill_btn_style(_profile_btn, Color(0.89, 0.95, 1.0, 1.0), Color(0.80, 0.92, 1.0, 1.0))
	_profile_btn.pressed.connect(_open_profiles_modal)
	row.add_child(_profile_btn)

	_quests_btn = Button.new()
	_quests_btn.text = "Quests"
	_quests_btn.icon = TROPHY_ICON
	_quests_btn.expand_icon = true
	_quests_btn.tooltip_text = "Daily Math Quests & Lifetime Trophy Rewards"
	_quests_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quests_btn.set_script(JUICY_BUTTON_SCRIPT)
	_quests_btn.add_theme_font_size_override("font_size", 15)
	_apply_pill_btn_style(_quests_btn, Color(1.0, 0.94, 0.74, 1.0), Color(1.0, 0.89, 0.56, 1.0))
	_quests_btn.pressed.connect(_open_quests_modal)
	row.add_child(_quests_btn)


func _apply_pill_btn_style(btn: Button, bg: Color, hover_bg: Color) -> void:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.content_margin_left = 12.0
	st.content_margin_top = 7.0
	st.content_margin_right = 12.0
	st.content_margin_bottom = 9.0
	st.bg_color = bg
	st.border_width_left = 3
	st.border_width_top = 3
	st.border_width_right = 3
	st.border_width_bottom = 6
	st.border_color = Color(0.184314, 0.282353, 0.345098, 1.0)
	st.corner_radius_top_left = 16
	st.corner_radius_top_right = 16
	st.corner_radius_bottom_right = 16
	st.corner_radius_bottom_left = 16
	var h_st: StyleBoxFlat = st.duplicate() as StyleBoxFlat
	h_st.bg_color = hover_bg
	var p_st: StyleBoxFlat = st.duplicate() as StyleBoxFlat
	p_st.content_margin_top = 9.0
	p_st.content_margin_bottom = 7.0
	p_st.border_width_top = 5
	p_st.border_width_bottom = 4
	p_st.bg_color = hover_bg.darkened(0.08)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", h_st)
	btn.add_theme_stylebox_override("pressed", p_st)


func _open_quests_modal() -> void:
	var modal: QuestsTrophiesModal = QuestsTrophiesModal.new()
	add_child(modal)


func _open_profiles_modal() -> void:
	if _profile_layer != null and is_instance_valid(_profile_layer):
		return
	_profile_layer = CanvasLayer.new()
	_profile_layer.layer = 62
	add_child(_profile_layer)

	var root_ctrl: Control = Control.new()
	root_ctrl.theme = GAME_THEME
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	_profile_layer.add_child(root_ctrl)

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.14, 0.22, 0.65)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	root_ctrl.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(580, 0)
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var title: Label = Label.new()
	title.text = "PLAYER PROFILES (3 SLOTS)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.45, 0.25, 0.78, 1.0))
	vbox.add_child(title)

	var name_row: HBoxContainer = HBoxContainer.new()
	name_row.alignment = BoxContainer.ALIGNMENT_CENTER
	name_row.add_theme_constant_override("separation", 10)
	vbox.add_child(name_row)

	var name_lbl: Label = Label.new()
	name_lbl.text = "Name:"
	name_lbl.add_theme_font_size_override("font_size", 20)
	name_row.add_child(name_lbl)

	var name_edit: LineEdit = LineEdit.new()
	name_edit.text = GameState.player_name
	name_edit.max_length = 16
	name_edit.custom_minimum_size = Vector2(240, 42)
	name_edit.add_theme_font_size_override("font_size", 20)
	name_row.add_child(name_edit)

	var save_name_btn: Button = Button.new()
	save_name_btn.text = "Save Name"
	save_name_btn.set_script(JUICY_BUTTON_SCRIPT)
	save_name_btn.add_theme_font_size_override("font_size", 18)
	save_name_btn.pressed.connect(func() -> void:
		GameState.set_player_name(name_edit.text)
		GameState.play_sfx(&"correct")
		_close_profiles_modal()
		_say_welcome()
	)
	name_row.add_child(save_name_btn)

	for s: Dictionary in GameState.get_all_slot_summaries():
		var slot_num: int = int(s["slot"])
		var is_active: bool = bool(s["active"])
		var s_btn: Button = Button.new()
		s_btn.set_script(JUICY_BUTTON_SCRIPT)
		s_btn.add_theme_font_size_override("font_size", 19)
		var tag: String = "  [ACTIVE]" if is_active else ""
		s_btn.text = "Slot %d: %s  •  %d Stars  •  %d Coins%s" % [
			slot_num, str(s["name"]), int(s["stars"]), int(s["coins"]), tag
		]
		s_btn.disabled = is_active
		s_btn.pressed.connect(func() -> void:
			GameState.switch_save_slot(slot_num)
			_close_profiles_modal()
			GameState.change_scene("res://scenes/menu/main_menu.tscn")
		)
		vbox.add_child(s_btn)

	var close_btn: Button = Button.new()
	close_btn.text = "Close"
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.set_script(JUICY_BUTTON_SCRIPT)
	close_btn.press_sfx = &"back"
	close_btn.pressed.connect(_close_profiles_modal)
	vbox.add_child(close_btn)


func _close_profiles_modal() -> void:
	if _profile_layer != null and is_instance_valid(_profile_layer):
		_profile_layer.queue_free()
		_profile_layer = null


func _setup_gold_menu_layers() -> void:
	# Background world theme is handled globally by SkyBackground; add subtle foreground drift on MainMenu.
	_gold_fg_fx = MenuGoldFX.new()
	add_child(_gold_fg_fx)


func _apply_gold_menu_theme() -> void:
	var fx_theme: String = GameState.get_sticker_menu_fx(GameState.equipped_sticker)
	_active_gold_fx = fx_theme
	if _sky_bg != null and _sky_bg.has_method("apply_gold_theme"):
		_sky_bg.apply_gold_theme(GameState.get_active_world_bg_theme())
	if _gold_fg_fx != null:
		_gold_fg_fx.setup_theme(fx_theme, true)

	if not fx_theme.is_empty():
		var gold_panel: StyleBoxFlat = StyleBoxFlat.new()
		gold_panel.content_margin_left = 20.0
		gold_panel.content_margin_top = 16.0
		gold_panel.content_margin_right = 20.0
		gold_panel.content_margin_bottom = 18.0
		gold_panel.bg_color = Color(1.0, 0.985, 0.92, 0.97)
		gold_panel.border_width_left = 5
		gold_panel.border_width_top = 5
		gold_panel.border_width_right = 5
		gold_panel.border_width_bottom = 9
		gold_panel.border_color = Color(0.88, 0.60, 0.06, 1.0)
		gold_panel.corner_radius_top_left = 26
		gold_panel.corner_radius_top_right = 26
		gold_panel.corner_radius_bottom_right = 26
		gold_panel.corner_radius_bottom_left = 26
		_menu_panel.add_theme_stylebox_override("panel", gold_panel)
		if not _is_completed:
			_mascot_card.add_theme_stylebox_override("panel", gold_panel.duplicate())
	else:
		_menu_panel.remove_theme_stylebox_override("panel")
		if not _is_completed:
			_mascot_card.remove_theme_stylebox_override("panel")


func _configure_challenges_button() -> void:
	if _is_completed:
		_challenges_btn.disabled = false
		_challenges_btn.icon = CROWN_ICON
		_challenges_btn.expand_icon = true
		_challenges_btn.text = "CHALLENGES"
		_challenges_btn.tooltip_text = "Timer Blitz & Endless Marathon!"

		var normal: StyleBoxFlat = StyleBoxFlat.new()
		normal.content_margin_left = 20.0
		normal.content_margin_top = 12.0
		normal.content_margin_right = 20.0
		normal.content_margin_bottom = 14.0
		normal.bg_color = Color(0.62, 0.44, 0.96, 1.0)
		normal.border_width_left = 4
		normal.border_width_top = 4
		normal.border_width_right = 4
		normal.border_width_bottom = 8
		normal.border_color = Color(0.184314, 0.282353, 0.345098, 1.0)
		normal.corner_radius_top_left = 18
		normal.corner_radius_top_right = 18
		normal.corner_radius_bottom_right = 18
		normal.corner_radius_bottom_left = 18

		var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color(0.70, 0.54, 1.0, 1.0)
		var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
		pressed.bg_color = Color(0.52, 0.34, 0.86, 1.0)

		_challenges_btn.add_theme_color_override("font_color", Color(1.0, 0.9725, 0.9059, 1.0))
		_challenges_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.9725, 0.9059, 1.0))
		_challenges_btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.9725, 0.9059, 1.0))
		_challenges_btn.add_theme_stylebox_override("normal", normal)
		_challenges_btn.add_theme_stylebox_override("hover", hover)
		_challenges_btn.add_theme_stylebox_override("pressed", pressed)
	else:
		var done: int = GameState.get_completed_activities_count()
		var total_act: int = GameState.activity_stars.size()
		_challenges_btn.disabled = true
		_challenges_btn.icon = LOCK_ICON
		_challenges_btn.expand_icon = true
		_challenges_btn.text = "CHALLENGES (%d/%d)" % [done, total_act]
		_challenges_btn.tooltip_text = "Complete Level 8 in all %d activities to unlock Challenges!" % total_act


func _setup_champion_pip() -> void:
	# Royal golden-violet border on Pip's card
	var champ_style: StyleBoxFlat = StyleBoxFlat.new()
	champ_style.content_margin_left = 20.0
	champ_style.content_margin_top = 16.0
	champ_style.content_margin_right = 20.0
	champ_style.content_margin_bottom = 18.0
	champ_style.bg_color = Color(1.0, 0.985, 0.91, 1.0)
	champ_style.border_width_left = 5
	champ_style.border_width_top = 5
	champ_style.border_width_right = 5
	champ_style.border_width_bottom = 9
	champ_style.border_color = Color(0.92, 0.65, 0.08, 1.0)
	champ_style.corner_radius_top_left = 26
	champ_style.corner_radius_top_right = 26
	champ_style.corner_radius_bottom_right = 26
	champ_style.corner_radius_bottom_left = 26
	_mascot_card.add_theme_stylebox_override("panel", champ_style)

	# Clickable Grand Champion banner that opens the 100% Math Master Certificate
	var vbox: VBoxContainer = _mascot.get_parent() as VBoxContainer
	if vbox != null:
		var cert_btn: Button = Button.new()
		cert_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cert_btn.text = "GRAND CHAMPION • CERTIFICATE"
		cert_btn.tooltip_text = "View your 240/240 Math Master Certificate!"
		cert_btn.set_script(JUICY_BUTTON_SCRIPT)
		cert_btn.add_theme_font_size_override("font_size", 14)
		cert_btn.add_theme_color_override("font_color", Color(1.0, 0.9725, 0.9059, 1.0))
		cert_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.9725, 0.9059, 1.0))
		cert_btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.9725, 0.9059, 1.0))
		var b_style: StyleBoxFlat = StyleBoxFlat.new()
		b_style.content_margin_left = 14.0
		b_style.content_margin_top = 5.0
		b_style.content_margin_right = 14.0
		b_style.content_margin_bottom = 6.0
		b_style.bg_color = Color(0.58, 0.36, 0.94, 1.0)
		b_style.border_width_left = 3
		b_style.border_width_top = 3
		b_style.border_width_right = 3
		b_style.border_width_bottom = 5
		b_style.border_color = Color(0.92, 0.65, 0.08, 1.0)
		b_style.corner_radius_top_left = 999
		b_style.corner_radius_top_right = 999
		b_style.corner_radius_bottom_right = 999
		b_style.corner_radius_bottom_left = 999
		var b_hover: StyleBoxFlat = b_style.duplicate() as StyleBoxFlat
		b_hover.bg_color = Color(0.68, 0.46, 1.0, 1.0)
		cert_btn.add_theme_stylebox_override("normal", b_style)
		cert_btn.add_theme_stylebox_override("hover", b_hover)
		cert_btn.add_theme_stylebox_override("pressed", b_style)
		cert_btn.pressed.connect(_open_champion_certificate)
		vbox.add_child(cert_btn)
		vbox.move_child(cert_btn, 0)

	# Procedural Royal Sunburst & Golden Halo behind Grand Champion Pip
	_champion_aura = Control.new()
	_champion_aura.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_champion_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_champion_aura.show_behind_parent = true
	_champion_aura.draw.connect(_draw_champion_aura)
	_mascot.add_child(_champion_aura)

	# Orbiting rainbow stars & sparkles framing Grand Champion Pip cleanly from behind
	for i: int in 6:
		var sp: TextureRect = TextureRect.new()
		sp.texture = STAR_RAINBOW if i % 2 == 0 else SPARKLE_ICON
		var sz_s: float = 24.0 if i % 2 == 0 else 20.0
		sp.custom_minimum_size = Vector2(sz_s, sz_s)
		sp.size = Vector2(sz_s, sz_s)
		sp.pivot_offset = Vector2(sz_s, sz_s) * 0.5
		sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sp.show_behind_parent = true
		_mascot.add_child(sp)
		_champion_sparkles.append(sp)

	if not GameState.reduce_motion:
		call_deferred("_play_champion_entrance")


func _draw_champion_aura() -> void:
	if _champion_aura == null:
		return
	var sz: Vector2 = _mascot.size
	if sz.x < 10.0:
		sz = _mascot.custom_minimum_size
	var c: Vector2 = sz * 0.5 + Vector2(0.0, 4.0)
	var r: float = minf(sz.x, sz.y) * 0.52
	var pulse: float = 1.0 + 0.06 * sin(_champion_time * 3.0)

	# Soft golden-violet royal radial halo
	_champion_aura.draw_circle(c, r * 1.04 * pulse, Color(1.0, 0.86, 0.32, 0.16))
	_champion_aura.draw_circle(c, r * 0.82 * pulse, Color(0.64, 0.42, 1.0, 0.12))

	# Rotating 12-beam royal sunburst rays
	for i: int in range(12):
		var ang: float = _champion_time * 0.55 + float(i) * (TAU / 12.0)
		var ray_len: float = r * (1.12 if i % 2 == 0 else 0.94) * pulse
		var p1: Vector2 = c + Vector2(cos(ang - 0.10), sin(ang - 0.10)) * ray_len
		var p2: Vector2 = c + Vector2(cos(ang + 0.10), sin(ang + 0.10)) * ray_len
		var rcol: Color = Color(1.0, 0.86, 0.34, 0.22) if i % 2 == 0 else Color(0.68, 0.46, 1.0, 0.16)
		_champion_aura.draw_colored_polygon(PackedVector2Array([c, p1, p2]), rcol)

	# Shimmering royal emblem ring
	_champion_aura.draw_arc(c, r * 0.96 * pulse, _champion_time * 0.8, _champion_time * 0.8 + TAU, 48, Color(1.0, 0.84, 0.28, 0.45), 3.0, true)


func _play_champion_entrance() -> void:
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.32).timeout
	if not is_inside_tree():
		return
	_talker.react_royal_bow()
	CelebrationFX.spawn_confetti_burst(self, _mascot.global_position + _mascot.size * 0.5, 24)


func _process(delta: float) -> void:
	if GameState.reduce_motion:
		return
	if _version_lights != null:
		_holiday_time += delta
		_version_lights.queue_redraw()
		if _version_label != null:
			var glow: float = 0.90 + 0.10 * sin(_holiday_time * 3.6)
			_version_label.modulate = Color(1.0, 0.97 * glow + 0.03, 0.86 * glow + 0.14, 1.0)
	if not _is_completed:
		return
	_champion_time += delta
	if _champion_aura != null:
		_champion_aura.queue_redraw()
	var center: Vector2 = _mascot.size * 0.5
	for i: int in _champion_sparkles.size():
		var sp: TextureRect = _champion_sparkles[i]
		var ang: float = _champion_time * (1.25 if i % 2 == 0 else -0.95) + float(i) * (TAU / float(_champion_sparkles.size()))
		var rx: float = 122.0 if i % 2 == 0 else 108.0
		var ry: float = 114.0 if i % 2 == 0 else 102.0
		sp.position = center + Vector2(cos(ang) * rx, sin(ang) * ry) - sp.size * 0.5
		var tw: float = 0.55 + 0.45 * absf(sin(_champion_time * 3.6 + float(i) * 1.1))
		sp.scale = Vector2(tw, tw)
		sp.rotation = _champion_time * (1.8 if i % 2 == 0 else -1.5)


func _say_welcome() -> void:
	var pname: String = GameState.player_name
	if _is_completed:
		_talker.say("%s BEAT ALL 10 WORLDS!\nTap me or enter Challenges!" % pname.to_upper())
	elif GameState.is_christmas_active() and _active_gold_fx.is_empty():
		_talker.say("Merry December, %s!\nLet's play in the snow!" % pname)
	elif _active_gold_fx == "aurora":
		_talker.say("Whoa, %s! Your Aurora Crown\nlights up the whole sky!" % pname)
	elif _active_gold_fx == "meteor":
		_talker.say("Look, %s! Shooting stars\nfrom your Starfall Comet!" % pname)
	elif _active_gold_fx == "blossom":
		_talker.say("Golden blossoms drifting\nfor you, %s!" % pname)
	elif GameState.stars >= 9:
		_talker.say("Look at all %d stars, %s!\nYou're a math superstar!" % [GameState.stars, pname])
	elif GameState.total_solved > 0:
		_talker.say("Welcome back, %s!\n%d puzzles solved so far!" % [pname, GameState.total_solved])
	else:
		_talker.say("Hi %s, I'm Pip! Ready\nto play with numbers?" % pname)


func _on_mascot_card_clicked(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return

	if _is_completed:
		_play_champion_party_trick()
		return

	var lines: Array[String] = [
		"Mistakes just mean\nwe're learning!",
		"Check Progress & Sticker\nShop sometime!",
		"Every puzzle earns\nyou shiny coins!",
		"Try Timer Blitz or Endless\nin Challenges!",
	]
	var center: Vector2 = _mascot.global_position + _mascot.size * 0.5
	match _greeting_index % 4:
		0:
			_talker.react_happy()
			CelebrationFX.spawn_sparkles(self, center)
		1:
			_talker.react_dance()
			CelebrationFX.spawn_ring_burst(self, center, Color(1.0, 0.84, 0.35, 0.75), 76.0)
		2:
			_talker.react_curious()
		3:
			_talker.react_spin_hop()
			CelebrationFX.spawn_sparkles(self, center)
	_talker.say(lines[_greeting_index % lines.size()])
	_greeting_index += 1


func _play_champion_party_trick() -> void:
	var lines: Array[String] = [
		"Hooray! Royal cape flip!\nNothing can stop us!",
		"Timer Blitz & Endless\nawait in Challenges!",
		"A royal bow to you,\nMath Grand Champion!",
		"All 240 stars mastered!\nTap Certificate above!",
	]
	var center: Vector2 = _mascot.global_position + _mascot.size * 0.5
	_talker.say(lines[_trick_index % lines.size()])

	if not GameState.reduce_motion:
		match _trick_index % 4:
			0:
				_talker.react_spin_hop()
				CelebrationFX.spawn_confetti_burst(self, center, 24)
			1:
				_talker.react_dance()
				CelebrationFX.spawn_ring_burst(self, center, Color(1.0, 0.84, 0.28, 0.90), 96.0)
				CelebrationFX.spawn_sparkles(self, center)
				CelebrationFX.spawn_floating_text(self, center - Vector2(0, 46), "GRAND CHAMPION!")
			2:
				_talker.react_royal_bow()
				CelebrationFX.spawn_ring_burst(self, center, Color(0.68, 0.44, 1.0, 0.88), 88.0)
				CelebrationFX.spawn_floating_text(self, center - Vector2(0, 44), "240 / 240 STARS!", Color(0.74, 0.46, 1.0, 1.0))
			3:
				_talker.react_happy()
				CelebrationFX.spawn_sparkles(self, center)
				CelebrationFX.spawn_confetti_burst(self, center, 18)
	_trick_index += 1


func _open_champion_certificate() -> void:
	if _cert_layer != null and is_instance_valid(_cert_layer):
		return
	GameState.play_sfx(&"win", -2.0)

	_cert_layer = CanvasLayer.new()
	_cert_layer.layer = 60
	add_child(_cert_layer)

	var root_ctrl: Control = Control.new()
	root_ctrl.theme = GAME_THEME
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	_cert_layer.add_child(root_ctrl)

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.14, 0.22, 0.68)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	root_ctrl.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.add_child(center)

	var cert_card: PanelContainer = PanelContainer.new()
	cert_card.custom_minimum_size = Vector2(760, 0)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.content_margin_left = 34.0
	style.content_margin_top = 24.0
	style.content_margin_right = 34.0
	style.content_margin_bottom = 26.0
	style.bg_color = Color(1.0, 0.985, 0.92, 1.0)
	style.border_width_left = 7
	style.border_width_top = 7
	style.border_width_right = 7
	style.border_width_bottom = 11
	style.border_color = Color(0.90, 0.62, 0.06, 1.0)
	style.corner_radius_top_left = 28
	style.corner_radius_top_right = 28
	style.corner_radius_bottom_right = 28
	style.corner_radius_bottom_left = 28
	cert_card.add_theme_stylebox_override("panel", style)
	center.add_child(cert_card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	cert_card.add_child(vbox)

	var ribbon: Label = Label.new()
	ribbon.text = "RE-LEARN THE BASICS  •  OFFICIAL AWARD"
	ribbon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ribbon.add_theme_font_size_override("font_size", 16)
	ribbon.add_theme_color_override("font_color", Color(0.68, 0.40, 0.0, 1.0))
	vbox.add_child(ribbon)

	var title: Label = Label.new()
	title.text = "GRAND MATH MASTER CERTIFICATE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(0.45, 0.25, 0.78, 1.0))
	vbox.add_child(title)

	var hero_row: HBoxContainer = HBoxContainer.new()
	hero_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_row.add_theme_constant_override("separation", 24)
	vbox.add_child(hero_row)

	var pip_img: TextureRect = TextureRect.new()
	pip_img.texture = MASCOT_CHAMP_IDLE
	pip_img.custom_minimum_size = Vector2(148, 158)
	pip_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pip_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_row.add_child(pip_img)

	var info_col: VBoxContainer = VBoxContainer.new()
	info_col.alignment = BoxContainer.ALIGNMENT_CENTER
	info_col.add_theme_constant_override("separation", 6)
	hero_row.add_child(info_col)

	var msg: Label = Label.new()
	msg.text = "Proudly awarded to %s for conquering Level 8\nacross all 10 Math Worlds with Rainbow Mastery!" % GameState.player_name
	msg.add_theme_font_size_override("font_size", 21)
	info_col.add_child(msg)

	var stats_box: PanelContainer = PanelContainer.new()
	var s_st: StyleBoxFlat = StyleBoxFlat.new()
	s_st.content_margin_left = 18.0
	s_st.content_margin_top = 10.0
	s_st.content_margin_right = 18.0
	s_st.content_margin_bottom = 10.0
	s_st.bg_color = Color(0.95, 0.92, 1.0, 1.0)
	s_st.border_width_left = 3
	s_st.border_width_top = 3
	s_st.border_width_right = 3
	s_st.border_width_bottom = 5
	s_st.border_color = Color(0.55, 0.30, 0.88, 1.0)
	s_st.corner_radius_top_left = 16
	s_st.corner_radius_top_right = 16
	s_st.corner_radius_bottom_right = 16
	s_st.corner_radius_bottom_left = 16
	stats_box.add_theme_stylebox_override("panel", s_st)
	info_col.add_child(stats_box)

	var stats_lbl: Label = Label.new()
	stats_lbl.text = "Stars: %d / %d   •   Solved: %d\nTimer Blitz Best: %d pts   •   Endless Best: %d pts\nStickers Collected: %d / %d" % [
		GameState.stars,
		GameState.get_max_total_stars(),
		GameState.total_solved,
		GameState.timer_best_score,
		GameState.endless_best_score,
		GameState.unlocked_stickers.size(),
		GameState.STICKER_CATALOG.size(),
	]
	stats_lbl.add_theme_font_size_override("font_size", 18)
	stats_lbl.add_theme_color_override("font_color", Color(0.184314, 0.282353, 0.345098, 1.0))
	stats_box.add_child(stats_lbl)

	var close_btn: Button = Button.new()
	close_btn.text = "Back to Menu"
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.set_script(JUICY_BUTTON_SCRIPT)
	close_btn.press_sfx = &"back"
	close_btn.pressed.connect(func() -> void:
		if _cert_layer != null and is_instance_valid(_cert_layer):
			_cert_layer.queue_free()
			_cert_layer = null
	)
	vbox.add_child(close_btn)

	if not GameState.reduce_motion:
		cert_card.modulate.a = 0.0
		cert_card.pivot_offset = Vector2(380, 220)
		cert_card.scale = Vector2(0.88, 0.88)
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(cert_card, "modulate:a", 1.0, 0.22)
		tw.tween_property(cert_card, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		CelebrationFX.spawn_confetti_burst(root_ctrl, get_viewport_rect().size * Vector2(0.5, 0.32), 30)


func _play_entrance() -> void:
	for i: int in 2:
		var card: Control = _mascot_card if i == 0 else _menu_panel
		card.modulate.a = 0.0
		card.pivot_offset = card.size * 0.5
		card.scale = Vector2(0.95, 0.95)
		var tween: Tween = create_tween().set_parallel(true)
		tween.tween_property(card, "modulate:a", 1.0, 0.25).set_delay(0.06 * float(i))
		tween.tween_property(card, "scale", Vector2.ONE, 0.3).set_delay(0.06 * float(i)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _update_stats(new_coins: int, new_stars: int) -> void:
	_coins_label.text = str(new_coins)
	_stars_label.text = str(new_stars)
	if _star_icon != null:
		_star_icon.texture = STAR_RAINBOW if GameState.has_max_stars() else STAR_ICON
	var badge_path: String = GameState.get_sticker_icon_path(GameState.equipped_sticker)
	if badge_path != "":
		_badge_icon.setup_sticker(GameState.equipped_sticker, Vector2(42, 42), false)
		_badge_icon.visible = true
	else:
		_badge_icon.visible = false
	if _profile_btn != null:
		_profile_btn.text = GameState.player_name
	if _quests_btn != null:
		var unclaimed: int = GameState.get_unclaimed_rewards_count()
		_quests_btn.text = "Quests (%d!)" % unclaimed if unclaimed > 0 else "Quests"
	_apply_gold_menu_theme()


func _setup_keyboard_navigation() -> void:
	var buttons: Array[Button] = [
		_play_btn,
		_challenges_btn,
		_progress_btn,
		_settings_btn,
		_about_btn,
		_quit_btn,
	]
	var count: int = buttons.size()
	for i: int in count:
		var prev_idx: int = (i - 1 + count) % count
		var next_idx: int = (i + 1) % count
		buttons[i].focus_neighbor_top = buttons[i].get_path_to(buttons[prev_idx])
		buttons[i].focus_neighbor_bottom = buttons[i].get_path_to(buttons[next_idx])


func _connect_signals() -> void:
	_play_btn.pressed.connect(_on_play_pressed)
	_challenges_btn.pressed.connect(_on_challenges_pressed)
	_progress_btn.pressed.connect(_on_progress_pressed)
	_settings_btn.pressed.connect(_on_settings_pressed)
	_about_btn.pressed.connect(_on_about_pressed)
	_quit_btn.pressed.connect(_on_quit_pressed)


func _on_play_pressed() -> void:
	GameState.change_scene(ACTIVITIES_SCENE)


func _on_challenges_pressed() -> void:
	GameState.change_scene(CHALLENGES_SCENE)


func _on_progress_pressed() -> void:
	GameState.change_scene(PROGRESS_SCENE)


func _on_settings_pressed() -> void:
	GameState.change_scene(SETTINGS_SCENE)


func _on_about_pressed() -> void:
	GameState.change_scene(ABOUT_SCENE)


func _on_quit_pressed() -> void:
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()
