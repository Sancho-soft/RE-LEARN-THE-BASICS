# res://scenes/components/quests_trophies_modal.gd
# Cozy modal overlay for Daily Quests (3 per day) and Trophy Shelf (10 achievements with coin rewards).
class_name QuestsTrophiesModal
extends CanvasLayer

const GAME_THEME: Theme = preload("res://assets/ui/game_theme.tres")
const JUICY_BUTTON_SCRIPT: Script = preload("res://scenes/components/juicy_button.gd")
const COIN_ICON: Texture2D = preload("res://assets/ui/coin.svg")
const STAR_ICON: Texture2D = preload("res://assets/ui/star.svg")
const TROPHY_ICON: Texture2D = preload("res://assets/art/stickers/sticker_trophy.svg")

var _root_ctrl: Control
var _tab_quests_btn: Button
var _tab_trophies_btn: Button
var _list_vbox: VBoxContainer
var _subtitle_lbl: Label
var _active_tab: String = "quests"


func _ready() -> void:
	layer = 65
	_build_ui()
	_refresh_list()


func _build_ui() -> void:
	_root_ctrl = Control.new()
	_root_ctrl.theme = GAME_THEME
	_root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root_ctrl)

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.14, 0.22, 0.66)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_root_ctrl.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(760, 560)
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	var header_row: HBoxContainer = HBoxContainer.new()
	header_row.alignment = BoxContainer.ALIGNMENT_CENTER
	header_row.add_theme_constant_override("separation", 12)
	vbox.add_child(header_row)

	var trophy_tex: TextureRect = TextureRect.new()
	trophy_tex.texture = TROPHY_ICON
	trophy_tex.custom_minimum_size = Vector2(36, 36)
	trophy_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trophy_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header_row.add_child(trophy_tex)

	var title: Label = Label.new()
	title.text = "QUESTS & TROPHY SHELF"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.45, 0.25, 0.78, 1.0))
	header_row.add_child(title)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_lbl.add_theme_font_size_override("font_size", 17)
	_subtitle_lbl.add_theme_color_override("font_color", Color(0.26, 0.38, 0.46, 1.0))
	vbox.add_child(_subtitle_lbl)

	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 14)
	vbox.add_child(tabs)

	_tab_quests_btn = Button.new()
	_tab_quests_btn.text = "Daily Quests"
	_tab_quests_btn.set_script(JUICY_BUTTON_SCRIPT)
	_tab_quests_btn.press_sfx = &"toggle"
	_tab_quests_btn.pressed.connect(func() -> void:
		_active_tab = "quests"
		_refresh_list()
	)
	tabs.add_child(_tab_quests_btn)

	_tab_trophies_btn = Button.new()
	_tab_trophies_btn.text = "Trophy Shelf (10)"
	_tab_trophies_btn.set_script(JUICY_BUTTON_SCRIPT)
	_tab_trophies_btn.press_sfx = &"toggle"
	_tab_trophies_btn.pressed.connect(func() -> void:
		_active_tab = "trophies"
		_refresh_list()
	)
	tabs.add_child(_tab_trophies_btn)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_list_vbox = VBoxContainer.new()
	_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(_list_vbox)

	var close_btn: Button = Button.new()
	close_btn.text = "Close"
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.set_script(JUICY_BUTTON_SCRIPT)
	close_btn.press_sfx = &"back"
	close_btn.pressed.connect(queue_free)
	vbox.add_child(close_btn)


func _refresh_list() -> void:
	for c: Node in _list_vbox.get_children():
		c.queue_free()

	_tab_quests_btn.modulate = Color(1.0, 0.94, 0.72, 1.0) if _active_tab == "quests" else Color.WHITE
	_tab_trophies_btn.modulate = Color(0.92, 0.86, 1.0, 1.0) if _active_tab == "trophies" else Color.WHITE

	if _active_tab == "quests":
		_subtitle_lbl.text = "3 fresh math quests every day! Complete & claim bonus coins for the Sticker Shop."
		for q: Dictionary in GameState.get_today_quests():
			_list_vbox.add_child(_build_reward_row(
				str(q["title"]),
				"Progress: %d / %d" % [int(q["current"]), int(q["target"])],
				int(q["reward"]),
				bool(q["completed"]),
				bool(q["claimed"]),
				func(row_ctrl: Control) -> void:
					var gained: int = GameState.claim_daily_quest(str(q["id"]))
					if gained > 0:
						_celebrate_claim(row_ctrl, gained)
						_refresh_list()
			))
	else:
		var unlocked_cnt: int = 0
		for item: Dictionary in GameState.ACHIEVEMENT_CATALOG:
			var info: Dictionary = GameState.get_achievement_progress(str(item["id"]))
			if bool(info.get("unlocked", false)):
				unlocked_cnt += 1
		_subtitle_lbl.text = "Unlocked %d / %d Lifetime Trophies! Claim coins toward Gold Premium Stickers." % [
			unlocked_cnt, GameState.ACHIEVEMENT_CATALOG.size()
		]
		for item: Dictionary in GameState.ACHIEVEMENT_CATALOG:
			var info: Dictionary = GameState.get_achievement_progress(str(item["id"]))
			var aid: String = str(info["id"])
			_list_vbox.add_child(_build_reward_row(
				str(info["title"]),
				"%s  (%d / %d)" % [str(info["desc"]), int(info["current"]), int(info["target"])],
				int(info["reward"]),
				bool(info["unlocked"]),
				bool(info["claimed"]),
				func(row_ctrl: Control) -> void:
					var gained: int = GameState.claim_achievement(aid)
					if gained > 0:
						_celebrate_claim(row_ctrl, gained)
						_refresh_list()
			))


func _build_reward_row(title_txt: String, sub_txt: String, reward: int, ready: bool, claimed: bool, on_claim: Callable) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.content_margin_left = 16.0
	st.content_margin_top = 10.0
	st.content_margin_right = 16.0
	st.content_margin_bottom = 10.0
	if claimed:
		st.bg_color = Color(0.92, 0.96, 0.92, 1.0)
		st.border_color = Color(0.36, 0.68, 0.44, 1.0)
	elif ready:
		st.bg_color = Color(1.0, 0.95, 0.78, 1.0)
		st.border_color = Color(0.88, 0.60, 0.06, 1.0)
	else:
		st.bg_color = Color(0.97, 0.98, 1.0, 1.0)
		st.border_color = Color(0.184314, 0.282353, 0.345098, 0.55)
	st.border_width_left = 3
	st.border_width_top = 3
	st.border_width_right = 3
	st.border_width_bottom = 5
	st.corner_radius_top_left = 16
	st.corner_radius_top_right = 16
	st.corner_radius_bottom_right = 16
	st.corner_radius_bottom_left = 16
	panel.add_theme_stylebox_override("panel", st)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)

	var icon: TextureRect = TextureRect.new()
	icon.texture = TROPHY_ICON if ready else STAR_ICON
	icon.custom_minimum_size = Vector2(34, 34)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = Color.WHITE if ready else Color(0.75, 0.78, 0.82, 0.65)
	row.add_child(icon)

	var text_col: VBoxContainer = VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 2)
	row.add_child(text_col)

	var t_lbl: Label = Label.new()
	t_lbl.text = title_txt
	t_lbl.add_theme_font_size_override("font_size", 20)
	text_col.add_child(t_lbl)

	var s_lbl: Label = Label.new()
	s_lbl.text = sub_txt
	s_lbl.add_theme_font_size_override("font_size", 15)
	s_lbl.add_theme_color_override("font_color", Color(0.28, 0.40, 0.48, 1.0))
	text_col.add_child(s_lbl)

	var btn: Button = Button.new()
	btn.set_script(JUICY_BUTTON_SCRIPT)
	btn.custom_minimum_size = Vector2(142, 0)
	btn.add_theme_font_size_override("font_size", 17)
	if claimed:
		btn.text = "Claimed"
		btn.disabled = true
	elif ready:
		btn.icon = COIN_ICON
		btn.expand_icon = true
		btn.text = "Claim +%d" % reward
		btn.pressed.connect(on_claim.bind(panel))
	else:
		btn.icon = COIN_ICON
		btn.expand_icon = true
		btn.text = "+%d" % reward
		btn.disabled = true
	row.add_child(btn)

	return panel


func _celebrate_claim(row_ctrl: Control, gained: int) -> void:
	GameState.play_sfx(&"win", -3.0)
	var pos: Vector2 = row_ctrl.global_position + row_ctrl.size * 0.5 if row_ctrl != null else _root_ctrl.size * 0.5
	CelebrationFX.spawn_sparkles(_root_ctrl, pos)
	CelebrationFX.spawn_floating_text(_root_ctrl, pos - Vector2(0, 14), "+%d COINS!" % gained, Color(1.0, 0.80, 0.16, 1.0))
