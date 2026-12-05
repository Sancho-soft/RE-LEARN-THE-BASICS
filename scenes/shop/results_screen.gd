# res://scenes/shop/results_screen.gd
# Node: ResultsScreen (Control)
extends Control

const LITTLE_SHOP_SCENE: String = "res://scenes/shop/little_shop.tscn"
const MATH_ACTIVITY_SCENE: String = "res://scenes/play/math_activity.tscn"
const ACTIVITIES_SCENE: String = "res://scenes/activities/activities_screen.tscn"
const CHALLENGES_SCENE: String = "res://scenes/challenges/challenges_screen.tscn"
const CHALLENGE_PLAY_SCENE: String = "res://scenes/challenges/challenge_play.tscn"
const MAIN_MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"

const STAR_FILLED: Texture2D = preload("res://assets/ui/star.svg")
const STAR_RAINBOW: Texture2D = preload("res://assets/ui/star_rainbow.svg")
const STAR_EMPTY: Texture2D = preload("res://assets/ui/star_empty.svg")
const SPARKLE_TEX: Texture2D = preload("res://assets/art/sparkle.svg")
const MASCOT_IDLE: Texture2D = preload("res://assets/art/mascot.svg")
const MASCOT_TALK: Texture2D = preload("res://assets/art/mascot_talk.svg")
const MASCOT_CHAMP_IDLE: Texture2D = preload("res://assets/art/mascot_champion.svg")
const MASCOT_CHAMP_TALK: Texture2D = preload("res://assets/art/mascot_champion_talk.svg")
const MASCOT_XMAS_IDLE: Texture2D = preload("res://assets/art/mascot_christmas.svg")
const MASCOT_XMAS_TALK: Texture2D = preload("res://assets/art/mascot_christmas_talk.svg")
const GAME_THEME: Theme = preload("res://assets/ui/game_theme.tres")
const JUICY_BUTTON_SCRIPT: Script = preload("res://scenes/components/juicy_button.gd")

@onready var _card: PanelContainer = %Card
@onready var _mascot: TextureRect = %MascotTexture
@onready var _equipped_sticker_view: StickerView = %EquippedStickerView
@onready var _title_label: Label = %TitleLabel
@onready var _mascot_speech_label: Label = %MascotSpeechLabel
@onready var _stars_row: HBoxContainer = %StarsRow
@onready var _score_hero_panel: PanelContainer = %ScoreHeroPanel
@onready var _score_hero_label: Label = %ScoreHeroLabel
@onready var _coins_earned_label: Label = %CoinsEarnedLabel
@onready var _detail_label: Label = %DetailLabel
@onready var _totals_label: Label = %TotalsLabel
@onready var _unlock_banner_label: Label = %UnlockBannerLabel

@onready var _next_level_btn: Button = %NextLevelButton
@onready var _play_again_btn: Button = %PlayAgainButton
@onready var _activities_btn: Button = %ActivitiesButton
@onready var _menu_btn: Button = %MenuButton

var _activity_id: String = "little_shop"
var _played_tier: int = 1
var _next_tier: int = 0
var _run_mode: String = "activity"
var _missed_questions: Array = []
var _recap_layer: CanvasLayer


func _ready() -> void:
	GameState.set_bgm_context(&"menu")
	_populate_summary()
	_next_level_btn.pressed.connect(_on_next_level)
	_play_again_btn.pressed.connect(_on_play_again)
	_activities_btn.pressed.connect(_on_hub_pressed)
	_menu_btn.pressed.connect(func() -> void: GameState.change_scene(MAIN_MENU_SCENE))


func _on_hub_pressed() -> void:
	if _run_mode == "timer" or _run_mode == "endless":
		GameState.change_scene(CHALLENGES_SCENE)
	else:
		GameState.change_scene(ACTIVITIES_SCENE)


func _on_next_level() -> void:
	if _next_tier < 1:
		return
	GameState.set_activity_tier(_activity_id, _next_tier, true)
	_launch_activity()


func _on_play_again() -> void:
	if _run_mode == "timer" or _run_mode == "endless":
		GameState.active_challenge_mode = _run_mode
		GameState.change_scene(CHALLENGE_PLAY_SCENE)
		return
	GameState.set_activity_tier(_activity_id, _played_tier, true)
	_launch_activity()


func _launch_activity() -> void:
	GameState.active_activity_id = _activity_id
	if _activity_id == "little_shop":
		GameState.change_scene(LITTLE_SHOP_SCENE)
	else:
		GameState.change_scene(MATH_ACTIVITY_SCENE)


func _get_tier_text(activity_id: String, tier: int) -> String:
	return GameState.get_activity_tier_label(activity_id, tier)


func _populate_summary() -> void:
	var summary: Dictionary = GameState.last_run_summary
	_run_mode = str(summary.get("mode", "activity"))
	if _run_mode == "timer" or _run_mode == "endless":
		_populate_challenge_summary(summary)
		return

	_stars_row.visible = true
	_score_hero_panel.visible = false
	_activity_id = str(summary.get("activity_id", "little_shop"))
	var activity_name: String = str(summary.get("activity_name", "The Little Shop"))
	var earned_coins: int = int(summary.get("coins_earned", 0))
	var earned_stars: int = int(summary.get("stars_earned", 1))
	var clean: int = int(summary.get("clean_answers", 0))
	var total_q: int = int(summary.get("total_questions", 8))
	var tier: int = int(summary.get("tier_reached", GameState.get_activity_tier(_activity_id)))
	var unlocked_next_tier: int = int(summary.get("unlocked_next_tier", 0))
	_played_tier = tier

	var is_max_tier: bool = tier >= GameState.MAX_ACTIVITY_TIER
	var cheer_line: String = "You finished the whole round! That takes real heart!"
	if is_max_tier:
		_title_label.text = "%s: RAINBOW STARS!" % activity_name.to_upper()
		cheer_line = "Amazing! You beat Max Level %d and earned Rainbow Stars!" % GameState.MAX_ACTIVITY_TIER
	else:
		match earned_stars:
			3:
				_title_label.text = "%s: SUPER!" % activity_name.to_upper()
				cheer_line = "Hooray! You shone like a true math star today!"
			2:
				_title_label.text = "%s: GREAT!" % activity_name.to_upper()
				cheer_line = "Great teamwork! Every round gets smoother and brighter!"
			_:
				_title_label.text = "%s COMPLETE!" % activity_name.to_upper()

	if GameState.equipped_sticker != "" and GameState.get_sticker_icon_path(GameState.equipped_sticker) != "":
		_equipped_sticker_view.visible = true
		_equipped_sticker_view.setup_sticker(GameState.equipped_sticker, Vector2(68, 68), false, true)
	else:
		_equipped_sticker_view.visible = false

	var talker: TalkingAvatar = TalkingAvatar.new()
	add_child(talker)
	if GameState.is_christmas_active():
		talker.setup(_mascot, _mascot_speech_label, MASCOT_XMAS_IDLE, MASCOT_XMAS_TALK)
	elif GameState.is_game_completed():
		talker.setup(_mascot, _mascot_speech_label, MASCOT_CHAMP_IDLE, MASCOT_CHAMP_TALK)
	else:
		talker.setup(_mascot, _mascot_speech_label, MASCOT_IDLE, MASCOT_TALK)
	talker.say(cheer_line)
	talker.finish_now()
	talker.react_happy()

	var level_best: int = GameState.get_level_stars(_activity_id, tier)
	var act_stars: int = GameState.get_activity_total_stars(_activity_id)
	_detail_label.text = "Solved %d / %d smoothly  •  %s (Lvl Best: %d/3 ★  •  All: %d/%d ★)" % [
		clean, total_q, _get_tier_text(_activity_id, tier), level_best, act_stars, GameState.get_max_activity_stars()
	]
	_totals_label.text = "Total Saved:  %d Coins   |   %d / %d Stars" % [GameState.coins, GameState.stars, GameState.get_max_total_stars()]

	if unlocked_next_tier > 0:
		_unlock_banner_label.visible = true
		_unlock_banner_label.text = "Level %d Unlocked! Ready for a new challenge?" % unlocked_next_tier
		_next_tier = unlocked_next_tier
		_next_level_btn.visible = true
		_next_level_btn.text = "Level %d →" % unlocked_next_tier
	elif tier < GameState.MAX_ACTIVITY_TIER and GameState.is_level_unlocked(_activity_id, tier + 1):
		_unlock_banner_label.visible = false
		_next_tier = tier + 1
		_next_level_btn.visible = true
		_next_level_btn.text = "Level %d →" % _next_tier
	else:
		_unlock_banner_label.visible = false
		_next_tier = 0
		_next_level_btn.visible = false

	if GameState.reduce_motion or earned_coins <= 0:
		_coins_earned_label.text = "+%d Coins Earned!" % earned_coins
	else:
		_coins_earned_label.text = "+0 Coins Earned!"
		var coin_tween: Tween = create_tween()
		coin_tween.tween_method(_set_coin_rollup, 0, earned_coins, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var filled_tex: Texture2D = STAR_RAINBOW if is_max_tier else STAR_FILLED
	var star_nodes: Array[Node] = _stars_row.get_children()
	for i: int in star_nodes.size():
		var rect: TextureRect = star_nodes[i] as TextureRect
		if rect == null:
			continue
		var is_earned: bool = i < earned_stars
		rect.texture = filled_tex if is_earned else STAR_EMPTY
		if is_earned and not GameState.reduce_motion:
			rect.pivot_offset = rect.custom_minimum_size * 0.5
			rect.scale = Vector2.ZERO
			var tween: Tween = create_tween()
			tween.tween_interval(0.15 * float(i))
			tween.tween_property(rect, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.tween_callback(_play_star_sparkle.bind(rect))

	if (earned_stars == 3 or unlocked_next_tier > 0) and not GameState.reduce_motion:
		call_deferred("_trigger_confetti")

	var raw_missed: Variant = summary.get("missed_questions", [])
	if raw_missed is Array and not (raw_missed as Array).is_empty():
		_missed_questions = raw_missed as Array
		_inject_mistake_recap_button()


func _inject_mistake_recap_button() -> void:
	var vbox: VBoxContainer = _unlock_banner_label.get_parent() as VBoxContainer
	if vbox == null:
		return
	var btn: Button = Button.new()
	btn.text = "Review %d Tricky Question%s" % [
		_missed_questions.size(), "s" if _missed_questions.size() != 1 else ""
	]
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.set_script(JUICY_BUTTON_SCRIPT)
	btn.add_theme_font_size_override("font_size", 18)
	btn.pressed.connect(_open_mistake_recap)
	vbox.add_child(btn)
	vbox.move_child(btn, vbox.get_child_count() - 2)


func _open_mistake_recap() -> void:
	if _recap_layer != null and is_instance_valid(_recap_layer):
		return
	_recap_layer = CanvasLayer.new()
	_recap_layer.layer = 60
	add_child(_recap_layer)

	var root_ctrl: Control = Control.new()
	root_ctrl.theme = GAME_THEME
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	_recap_layer.add_child(root_ctrl)

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.14, 0.22, 0.65)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	root_ctrl.add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(680, 0)
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var title: Label = Label.new()
	title.text = "PIP'S STUDY RECAP"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.45, 0.25, 0.78, 1.0))
	vbox.add_child(title)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 300)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	for item_v: Variant in _missed_questions:
		if not (item_v is Dictionary):
			continue
		var item: Dictionary = item_v as Dictionary
		var row_card: PanelContainer = PanelContainer.new()
		var st: StyleBoxFlat = StyleBoxFlat.new()
		st.content_margin_left = 16.0
		st.content_margin_top = 10.0
		st.content_margin_right = 16.0
		st.content_margin_bottom = 10.0
		st.bg_color = Color(1.0, 0.96, 0.84, 1.0)
		st.border_width_left = 3
		st.border_width_top = 3
		st.border_width_right = 3
		st.border_width_bottom = 5
		st.border_color = Color(0.184314, 0.282353, 0.345098, 0.7)
		st.corner_radius_top_left = 14
		st.corner_radius_top_right = 14
		st.corner_radius_bottom_right = 14
		st.corner_radius_bottom_left = 14
		row_card.add_theme_stylebox_override("panel", st)

		var rv: VBoxContainer = VBoxContainer.new()
		rv.add_theme_constant_override("separation", 4)
		row_card.add_child(rv)

		var solved_expr: String = str(item.get("expression", "")).replace("?", str(item.get("answer", "")))
		var e_lbl: Label = Label.new()
		e_lbl.text = "%s   (Answer: %s)" % [solved_expr, str(item.get("answer", ""))]
		e_lbl.add_theme_font_size_override("font_size", 21)
		rv.add_child(e_lbl)

		var h_lbl: Label = Label.new()
		h_lbl.text = "Pip's Tip: %s" % str(item.get("hint", ""))
		h_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h_lbl.add_theme_font_size_override("font_size", 17)
		h_lbl.add_theme_color_override("font_color", Color(0.24, 0.38, 0.46, 1.0))
		rv.add_child(h_lbl)

		list.add_child(row_card)

	var close_btn: Button = Button.new()
	close_btn.text = "Got It!"
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.set_script(JUICY_BUTTON_SCRIPT)
	close_btn.press_sfx = &"back"
	close_btn.pressed.connect(func() -> void:
		if _recap_layer != null and is_instance_valid(_recap_layer):
			_recap_layer.queue_free()
			_recap_layer = null
	)
	vbox.add_child(close_btn)


func _populate_challenge_summary(summary: Dictionary) -> void:
	var score: int = int(summary.get("score", 0))
	var solved: int = int(summary.get("solved_count", 0))
	var best_streak: int = int(summary.get("best_streak", 0))
	var earned_coins: int = int(summary.get("coins_earned", 0))
	var is_new_record: bool = bool(summary.get("is_new_record", false))

	_stars_row.visible = false
	_score_hero_panel.visible = true

	if _run_mode == "timer":
		_title_label.text = "TIMER BLITZ: TIME'S UP!"
	else:
		_title_label.text = "ENDLESS MARATHON COMPLETE!"

	var cheer_line: String = "What a thrilling run! You never gave up!"
	if is_new_record:
		cheer_line = "NEW PERSONAL BEST! Pip is cheering for you!"
	elif score >= 1000:
		cheer_line = "Lightning-fast math mastery across every world!"

	if GameState.equipped_sticker != "" and GameState.get_sticker_icon_path(GameState.equipped_sticker) != "":
		_equipped_sticker_view.visible = true
		_equipped_sticker_view.setup_sticker(GameState.equipped_sticker, Vector2(68, 68), false, true)
	else:
		_equipped_sticker_view.visible = false

	var talker: TalkingAvatar = TalkingAvatar.new()
	add_child(talker)
	if GameState.is_christmas_active():
		talker.setup(_mascot, _mascot_speech_label, MASCOT_XMAS_IDLE, MASCOT_XMAS_TALK)
	elif GameState.is_game_completed():
		talker.setup(_mascot, _mascot_speech_label, MASCOT_CHAMP_IDLE, MASCOT_CHAMP_TALK)
	else:
		talker.setup(_mascot, _mascot_speech_label, MASCOT_IDLE, MASCOT_TALK)
	talker.say(cheer_line)
	talker.finish_now()
	talker.react_happy()

	var record_val: int = GameState.timer_best_score if _run_mode == "timer" else GameState.endless_best_score
	_detail_label.text = "Solved: %d  •  Best Streak: %d" % [solved, best_streak]
	_totals_label.text = "Personal Best: %d pts   |   Total Saved: %d Coins" % [record_val, GameState.coins]

	_unlock_banner_label.visible = is_new_record
	if is_new_record:
		_unlock_banner_label.text = "NEW HIGH SCORE! Champion Challenge Record!"
	_next_tier = 0
	_next_level_btn.visible = false
	_activities_btn.text = "Challenges"

	if GameState.reduce_motion or score <= 0:
		_score_hero_label.text = "%d PTS" % score
	else:
		_score_hero_label.text = "0 PTS"
		_score_hero_panel.pivot_offset = Vector2(120, 44)
		_score_hero_panel.scale = Vector2(0.85, 0.85)
		var score_tween: Tween = create_tween()
		score_tween.tween_property(_score_hero_panel, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var rollup_tween: Tween = create_tween()
		rollup_tween.tween_method(_set_score_rollup, 0, score, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if GameState.reduce_motion or earned_coins <= 0:
		_coins_earned_label.text = "+%d Coins Earned!" % earned_coins
	else:
		_coins_earned_label.text = "+0 Coins Earned!"
		var coin_tween: Tween = create_tween()
		coin_tween.tween_method(_set_coin_rollup, 0, earned_coins, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if (is_new_record or score >= 1000) and not GameState.reduce_motion:
		call_deferred("_trigger_confetti")


func _set_score_rollup(val: int) -> void:
	_score_hero_label.text = "%d PTS" % val


func _trigger_confetti() -> void:
	if not is_inside_tree():
		return
	var origin: Vector2 = _card.global_position + Vector2(_card.size.x * 0.5, 90.0)
	CelebrationFX.spawn_confetti_burst(self, origin, 22)


func _set_coin_rollup(val: int) -> void:
	_coins_earned_label.text = "+%d Coins Earned!" % val


func _play_star_sparkle(star_rect: TextureRect) -> void:
	if not is_inside_tree():
		return
	GameState.play_sfx(&"toggle", -4.0)
	var spr: TextureRect = TextureRect.new()
	spr.texture = SPARKLE_TEX
	spr.custom_minimum_size = Vector2(28, 28)
	spr.size = Vector2(28, 28)
	spr.pivot_offset = Vector2(14, 14)
	spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spr.global_position = star_rect.global_position + Vector2(star_rect.size.x * 0.5 - 14.0, -10.0)
	spr.scale = Vector2.ZERO
	add_child(spr)

	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(spr, "position:y", spr.position.y - 26.0, 0.45).set_ease(Tween.EASE_OUT)
	tween.tween_property(spr, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(spr, "modulate:a", 0.0, 0.25).set_delay(0.22)
	tween.chain().tween_callback(spr.queue_free)
