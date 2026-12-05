# res://scenes/menu/settings.gd
# Node: Settings (Control)
extends Control

const MAIN_MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"
const GAME_THEME: Theme = preload("res://assets/ui/game_theme.tres")
const JUICY_BUTTON_SCRIPT: Script = preload("res://scenes/components/juicy_button.gd")

@onready var _music_toggle: CheckButton = %MusicToggle
@onready var _bgm_volume_row: HBoxContainer = %BgmVolumeRow
@onready var _bgm_slider: HSlider = %BgmVolumeSlider
@onready var _bgm_volume_label: Label = %BgmVolumeValueLabel
@onready var _sfx_toggle: CheckButton = %SfxToggle
@onready var _sfx_volume_row: HBoxContainer = %SfxVolumeRow
@onready var _sfx_slider: HSlider = %SfxVolumeSlider
@onready var _sfx_volume_label: Label = %SfxVolumeValueLabel
@onready var _motion_toggle: CheckButton = %MotionToggle
@onready var _resolution_button: Button = %ResolutionButton
@onready var _reset_button: Button = %ResetProgressButton
@onready var _back_button: Button = %BackButton

var _confirm_layer: CanvasLayer


func _ready() -> void:
	# Set current values BEFORE connecting, so loading doesn't trigger saves.
	_music_toggle.button_pressed = GameState.music_enabled
	_bgm_slider.value = GameState.bgm_volume_percent
	_refresh_bgm_volume_ui(GameState.bgm_volume_percent)
	_sfx_toggle.button_pressed = GameState.sfx_enabled
	_sfx_slider.value = GameState.sfx_volume_percent
	_refresh_sfx_volume_ui(GameState.sfx_volume_percent)
	_motion_toggle.button_pressed = GameState.reduce_motion
	_refresh_resolution_label()

	_music_toggle.toggled.connect(_on_music_toggled)
	_bgm_slider.value_changed.connect(_on_bgm_volume_changed)
	_bgm_slider.drag_ended.connect(_on_bgm_slider_drag_ended)
	_sfx_toggle.toggled.connect(_on_sfx_toggled)
	_sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	_sfx_slider.drag_ended.connect(_on_sfx_slider_drag_ended)
	_motion_toggle.toggled.connect(_on_motion_toggled)
	_resolution_button.pressed.connect(_on_resolution_pressed)
	_reset_button.pressed.connect(_open_reset_confirm)
	_back_button.pressed.connect(_go_back)

	# During December (Dec 1 - Dec 31), offer a cozy toggle so players can switch between
	# the Holiday Christmas Theme and standard/Max-Stars theme anytime.
	if GameState.is_christmas_season():
		var vbox: VBoxContainer = _resolution_button.get_parent().get_parent() as VBoxContainer
		if vbox != null:
			var xmas_toggle: CheckButton = CheckButton.new()
			xmas_toggle.text = "December Christmas Theme"
			xmas_toggle.button_pressed = GameState.christmas_theme_enabled
			xmas_toggle.set_script(JUICY_BUTTON_SCRIPT)
			xmas_toggle.hover_scale = 1.02
			xmas_toggle.press_scale = 0.98
			xmas_toggle.press_sfx = &"toggle"
			xmas_toggle.toggled.connect(func(on: bool) -> void: GameState.set_christmas_theme_enabled(on))
			vbox.add_child(xmas_toggle)
			vbox.move_child(xmas_toggle, vbox.get_child_count() - 3)


func _on_music_toggled(enabled: bool) -> void:
	GameState.set_music_enabled(enabled)
	_refresh_bgm_volume_ui(roundi(_bgm_slider.value))


func _on_bgm_volume_changed(value: float) -> void:
	var percent: int = roundi(value)
	GameState.set_bgm_volume_percent(percent)
	_refresh_bgm_volume_ui(percent)


func _on_bgm_slider_drag_ended(value_changed: bool) -> void:
	if value_changed:
		GameState.play_sfx(&"click")


func _refresh_bgm_volume_ui(percent: int) -> void:
	_bgm_volume_label.text = "%d%%" % percent
	_bgm_volume_row.modulate.a = 1.0 if GameState.music_enabled else 0.55


func _on_sfx_toggled(enabled: bool) -> void:
	GameState.set_sfx_enabled(enabled)
	_refresh_sfx_volume_ui(roundi(_sfx_slider.value))


func _on_sfx_volume_changed(value: float) -> void:
	var percent: int = roundi(value)
	GameState.set_sfx_volume_percent(percent)
	_refresh_sfx_volume_ui(percent)


func _on_sfx_slider_drag_ended(value_changed: bool) -> void:
	if value_changed:
		GameState.play_sfx(&"correct")


func _refresh_sfx_volume_ui(percent: int) -> void:
	_sfx_volume_label.text = "%d%%" % percent
	_sfx_volume_row.modulate.a = 1.0 if GameState.sfx_enabled else 0.55


func _open_reset_confirm() -> void:
	if _confirm_layer != null and is_instance_valid(_confirm_layer):
		return
	_confirm_layer = CanvasLayer.new()
	_confirm_layer.layer = 60
	add_child(_confirm_layer)

	var root_ctrl: Control = Control.new()
	root_ctrl.theme = GAME_THEME
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_layer.add_child(root_ctrl)

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.10, 0.16, 0.22, 0.65)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	root_ctrl.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(520, 0)
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	var title: Label = Label.new()
	title.text = "RESET ALL PROGRESS?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.84, 0.24, 0.24, 1.0))
	vbox.add_child(title)

	var desc: Label = Label.new()
	desc.text = "This will erase all Stars, Coins, Stickers, and Challenge Records.\nYour Audio and Display settings will stay safe."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 19)
	vbox.add_child(desc)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_row)

	var cancel_btn: Button = Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.set_script(JUICY_BUTTON_SCRIPT)
	cancel_btn.press_sfx = &"back"
	cancel_btn.pressed.connect(_close_reset_confirm)
	btn_row.add_child(cancel_btn)

	var confirm_btn: Button = Button.new()
	confirm_btn.text = "Yes, Reset Save"
	confirm_btn.set_script(JUICY_BUTTON_SCRIPT)
	confirm_btn.press_sfx = &"toggle"
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.content_margin_left = 18.0
	st.content_margin_top = 10.0
	st.content_margin_right = 18.0
	st.content_margin_bottom = 12.0
	st.bg_color = Color(0.96, 0.36, 0.36, 1.0)
	st.border_width_left = 4
	st.border_width_top = 4
	st.border_width_right = 4
	st.border_width_bottom = 7
	st.border_color = Color(0.184314, 0.282353, 0.345098, 1.0)
	st.corner_radius_top_left = 16
	st.corner_radius_top_right = 16
	st.corner_radius_bottom_right = 16
	st.corner_radius_bottom_left = 16
	confirm_btn.add_theme_stylebox_override("normal", st)
	confirm_btn.add_theme_stylebox_override("hover", st)
	confirm_btn.add_theme_stylebox_override("pressed", st)
	confirm_btn.add_theme_color_override("font_color", Color(1.0, 0.9725, 0.9059, 1.0))
	confirm_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.9725, 0.9059, 1.0))
	confirm_btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.9725, 0.9059, 1.0))
	confirm_btn.pressed.connect(func() -> void:
		GameState.reset_progress()
		_close_reset_confirm()
		CelebrationFX.spawn_floating_text(self, size * 0.5, "SAVE RESET!", Color(1.0, 0.55, 0.38, 1.0))
	)
	btn_row.add_child(confirm_btn)


func _close_reset_confirm() -> void:
	if _confirm_layer != null and is_instance_valid(_confirm_layer):
		_confirm_layer.queue_free()
		_confirm_layer = null


func _on_motion_toggled(enabled: bool) -> void:
	GameState.set_reduce_motion(enabled)


func _on_resolution_pressed() -> void:
	GameState.set_resolution_index(GameState.resolution_index + 1)
	_refresh_resolution_label()


func _refresh_resolution_label() -> void:
	_resolution_button.text = GameState.get_resolution_label()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		GameState.play_sfx(&"back")
		_go_back()


func _go_back() -> void:
	GameState.change_scene(MAIN_MENU_SCENE)
