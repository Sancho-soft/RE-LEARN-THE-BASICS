# res://scenes/challenges/challenge_play.gd
# Node: ChallengePlay (Control)
# Powers both Timer Blitz (90s + 30s fast OST + Time's Up OST) and Endless Marathon (3 Hearts).
extends Control

const CHALLENGE_PLAY_SCENE: String = "res://scenes/challenges/challenge_play.tscn"
const CHALLENGES_SCENE: String = "res://scenes/challenges/challenges_screen.tscn"
const MAIN_MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"
const RESULTS_SCENE: String = "res://scenes/shop/results_screen.tscn"

const TIMER_DURATION_SEC: float = 90.0
const TIMER_RUSH_THRESHOLD_SEC: float = 60.0
const TIMER_FAST_THRESHOLD_SEC: float = 30.0
const MAX_HEARTS: int = 3
const MAX_SKIP_CHARGES: int = 3
const SOLVES_PER_SKIP: int = 4
const LIGHTNING_THRESHOLD_SEC: float = 2.5
const FAST_THRESHOLD_SEC: float = 5.0

const ALL_ACTIVITIES: Array[String] = [
	"little_shop", "puzzle_doors", "little_builder", "fair_sharing",
	"number_patterns", "clock_time", "rocket_shapes", "coin_jar",
	"balance_scale", "number_forge"
]
const ACT_LABELS: Dictionary = {
	"little_shop": "THE LITTLE SHOP",
	"puzzle_doors": "PUZZLE DOORS",
	"little_builder": "LITTLE BUILDER",
	"fair_sharing": "FAIR SHARING",
	"number_patterns": "NUMBER PATTERNS",
	"clock_time": "CLOCK & TIME",
	"rocket_shapes": "ROCKET SHAPES",
	"coin_jar": "COIN JAR",
	"balance_scale": "BALANCE SCALE",
	"number_forge": "NUMBER FORGE",
}
const MASCOT_TEX: Texture2D = preload("res://assets/art/mascot.svg")
const MASCOT_TALK_TEX: Texture2D = preload("res://assets/art/mascot_talk.svg")
const MASCOT_CHAMP_TEX: Texture2D = preload("res://assets/art/mascot_champion.svg")
const MASCOT_CHAMP_TALK_TEX: Texture2D = preload("res://assets/art/mascot_champion_talk.svg")
const MASCOT_XMAS_TEX: Texture2D = preload("res://assets/art/mascot_christmas.svg")
const MASCOT_XMAS_TALK_TEX: Texture2D = preload("res://assets/art/mascot_christmas_talk.svg")
const HEART_FULL_TEX: Texture2D = preload("res://assets/ui/heart.svg")
const HEART_EMPTY_TEX: Texture2D = preload("res://assets/ui/heart_empty.svg")
const COIN_TEX: Texture2D = preload("res://assets/ui/coin.svg")

@onready var _menu_btn: Button = %MenuButton
@onready var _mode_label: Label = %ModeLabel
@onready var _status_panel: PanelContainer = %StatusPanel
@onready var _status_label: Label = %StatusLabel
@onready var _phase_panel: PanelContainer = %PhasePanel
@onready var _phase_label: Label = %PhaseLabel
@onready var _hearts_row: HBoxContainer = %HeartsRow
@onready var _score_label: Label = %ScoreLabel
@onready var _streak_panel: PanelContainer = %StreakPanel
@onready var _streak_label: Label = %StreakLabel
@onready var _sticker_cheer_panel: PanelContainer = %StickerCheerPanel
@onready var _equipped_sticker_view: StickerView = %EquippedStickerView
@onready var _coins_label: Label = %SessionCoinsLabel

@onready var _hero_card: PanelContainer = %HeroCard
@onready var _hero_icon: TextureRect = %HeroIcon
@onready var _tag_label: Label = %TagLabel
@onready var _prompt_label: Label = %PromptLabel

@onready var _visual_card: PanelContainer = %VisualCard
@onready var _visual_badge: Label = %VisualBadge
@onready var _groups_container: VBoxContainer = %GroupsContainer
@onready var _expression_label: Label = %ExpressionLabel

@onready var _feedback_panel: PanelContainer = %FeedbackPanel
@onready var _feedback_label: Label = %FeedbackLabel
@onready var _hint_btn: Button = %HintButton
@onready var _skip_btn: Button = %SkipButton
@onready var _number_pad: NumberPad = %NumberPad

var _mode: String = "timer"
var _time_remaining: float = TIMER_DURATION_SEC
var _blitz_phase: int = 1 # 1 = Warm-Up (1x), 2 = Rush Hour (1.5x), 3 = Final Fever (2x)
var _switched_to_fast: bool = false
var _run_finished: bool = false
var _round_locked: bool = false

var _hearts: int = MAX_HEARTS
var _score: int = 0
var _solved_count: int = 0
var _streak: int = 0
var _best_streak: int = 0
var _session_coins: int = 0
var _skips_left: int = 1
var _question_elapsed: float = 0.0
var _last_answer: int = -1
var _current_activity: String = "little_shop"
var _current_question: MathQuestion
var _last_whole_sec: int = 90

var _talker: TalkingAvatar
var _pause_overlay: ActivityPauseOverlay


func _ready() -> void:
	_mode = GameState.active_challenge_mode
	if _mode != "timer" and _mode != "endless":
		_mode = "timer"

	if _mode == "timer":
		GameState.set_bgm_context(&"timer_normal")
		_mode_label.text = "TIMER BLITZ"
		_hearts_row.visible = false
		_status_panel.visible = true
		_phase_panel.visible = true
		_skip_btn.visible = true
		_skips_left = 1
		_blitz_phase = 1
		_apply_phase_ui()
		_refresh_skip_ui()
		_update_timer_display()
	else:
		GameState.set_bgm_context(&"endless")
		_mode_label.text = "ENDLESS MARATHON"
		_status_panel.visible = false
		_phase_panel.visible = false
		_skip_btn.visible = false
		_hearts_row.visible = true
		_refresh_hearts_ui()

	_refresh_equipped_sticker()

	_talker = TalkingAvatar.new()
	add_child(_talker)
	if GameState.is_christmas_active():
		_talker.setup(_hero_icon, _prompt_label, MASCOT_XMAS_TEX, MASCOT_XMAS_TALK_TEX)
	elif GameState.is_game_completed():
		_talker.setup(_hero_icon, _prompt_label, MASCOT_CHAMP_TEX, MASCOT_CHAMP_TALK_TEX)
	else:
		_talker.setup(_hero_icon, _prompt_label, MASCOT_TEX, MASCOT_TALK_TEX)

	_pause_overlay = ActivityPauseOverlay.new()
	add_child(_pause_overlay)
	_pause_overlay.set_labels("Restart Challenge", "Back to Challenges")
	_pause_overlay.resumed.connect(_on_pause_resumed)
	_pause_overlay.restart_requested.connect(func() -> void: GameState.change_scene(CHALLENGE_PLAY_SCENE))
	_pause_overlay.activities_requested.connect(func() -> void: GameState.change_scene(CHALLENGES_SCENE))
	_pause_overlay.menu_requested.connect(func() -> void: GameState.change_scene(MAIN_MENU_SCENE))

	_menu_btn.pressed.connect(_toggle_pause)
	_hint_btn.pressed.connect(_on_hint_pressed)
	_skip_btn.pressed.connect(_on_skip_pressed)
	_number_pad.answer_submitted.connect(_on_answer_submitted)
	_load_next_question()


func _refresh_equipped_sticker() -> void:
	var sid: String = GameState.equipped_sticker
	if sid != "" and GameState.get_sticker_icon_path(sid) != "":
		_sticker_cheer_panel.visible = true
		_equipped_sticker_view.setup_sticker(sid, Vector2(40, 40), false)
	else:
		_sticker_cheer_panel.visible = false


func _process(delta: float) -> void:
	if _run_finished or _pause_overlay.visible:
		return

	if not _round_locked:
		_question_elapsed += delta

	if _mode != "timer":
		return

	_time_remaining = maxf(0.0, _time_remaining - delta)
	_update_timer_display()

	if _time_remaining <= TIMER_RUSH_THRESHOLD_SEC and _blitz_phase < 2:
		_blitz_phase = 2
		_apply_phase_ui()
		_pop_node(_phase_panel)
		_pop_node(_status_panel)
		GameState.play_sfx(&"toggle", 0.0)
		var rush_pos: Vector2 = _phase_panel.global_position + Vector2(_phase_panel.size.x * 0.5, 42.0)
		CelebrationFX.spawn_ring_burst(self, rush_pos, Color(1.0, 0.78, 0.28, 1.0), 56.0)
		CelebrationFX.spawn_floating_text(
			self,
			rush_pos,
			"RUSH HOUR! 1.5x PTS!",
			Color(1.0, 0.72, 0.16, 1.0)
		)

	if _time_remaining <= TIMER_FAST_THRESHOLD_SEC and not _switched_to_fast:
		_switched_to_fast = true
		_blitz_phase = 3
		_apply_phase_ui()
		GameState.set_bgm_context(&"timer_fast")
		_status_panel.self_modulate = Color(1.0, 0.72, 0.72, 1.0)
		_pop_node(_status_panel)
		_pop_node(_phase_panel)
		_talker.react_dance()
		var fever_pos: Vector2 = _status_panel.global_position + Vector2(_status_panel.size.x * 0.5, 44.0)
		CelebrationFX.spawn_ring_burst(self, fever_pos, Color(1.0, 0.36, 0.42, 1.0), 74.0)
		CelebrationFX.spawn_sparkles(self, fever_pos)
		CelebrationFX.spawn_floating_text(
			self,
			fever_pos,
			"30s FINAL FEVER! 2x PTS & COINS!",
			Color(1.0, 0.36, 0.36, 1.0)
		)

	if _time_remaining <= 0.0:
		_finish_timer_run()


func _apply_phase_ui() -> void:
	match _blitz_phase:
		1:
			_phase_label.text = "WARM-UP 1x"
			_phase_panel.self_modulate = Color(0.92, 1.0, 0.94, 1.0)
		2:
			_phase_label.text = "RUSH 1.5x"
			_phase_panel.self_modulate = Color(1.0, 0.90, 0.58, 1.0)
		_:
			_phase_label.text = "FEVER 2x!"
			_phase_panel.self_modulate = Color(1.0, 0.66, 0.66, 1.0)


func _refresh_skip_ui() -> void:
	if _mode != "timer":
		return
	_skip_btn.text = "Skip (%d)" % _skips_left
	_skip_btn.disabled = _skips_left <= 0 or _round_locked or _run_finished


func _get_phase_multiplier() -> float:
	if _mode != "timer":
		return 1.0
	match _blitz_phase:
		2:
			return 1.5
		3:
			return 2.0
		_:
			return 1.0


func _update_timer_display() -> void:
	var secs: int = ceili(_time_remaining)
	var mins: int = secs / 60
	var rem: int = secs % 60
	_status_label.text = "%d:%02d" % [mins, rem]
	if secs <= 10 and secs != _last_whole_sec and secs > 0:
		_pop_node(_status_panel)
		GameState.play_sfx(&"hover", -1.5 if secs <= 3 else -6.0)
	_last_whole_sec = secs


func _refresh_hearts_ui() -> void:
	for child: Node in _hearts_row.get_children():
		child.queue_free()
	for i: int in MAX_HEARTS:
		var heart: TextureRect = TextureRect.new()
		heart.custom_minimum_size = Vector2(30, 30)
		heart.texture = HEART_FULL_TEX if i < _hearts else HEART_EMPTY_TEX
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_hearts_row.add_child(heart)


func _shake_hearts_row() -> void:
	if GameState.reduce_motion or _hearts_row == null:
		return
	var origin_x: float = _hearts_row.position.x
	var tw: Tween = create_tween()
	tw.tween_property(_hearts_row, "position:x", origin_x - 8.0, 0.04)
	tw.tween_property(_hearts_row, "position:x", origin_x + 8.0, 0.05)
	tw.tween_property(_hearts_row, "position:x", origin_x - 5.0, 0.05)
	tw.tween_property(_hearts_row, "position:x", origin_x, 0.05)
	var center: Vector2 = _hearts_row.global_position + _hearts_row.size * 0.5
	CelebrationFX.spawn_ring_burst(self, center, Color(1.0, 0.36, 0.45, 0.90), 48.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _run_finished:
		get_viewport().set_input_as_handled()
		GameState.play_sfx(&"back")
		_toggle_pause()
		return
	if _pause_overlay.visible or _run_finished or _round_locked:
		return
	var key_ev: InputEventKey = event as InputEventKey
	if key_ev != null and key_ev.pressed and not key_ev.echo:
		if key_ev.keycode == KEY_H and not _hint_btn.disabled:
			get_viewport().set_input_as_handled()
			GameState.play_sfx(&"hint")
			_on_hint_pressed()
		elif key_ev.keycode == KEY_S and _mode == "timer" and not _skip_btn.disabled:
			get_viewport().set_input_as_handled()
			GameState.play_sfx(&"toggle")
			_on_skip_pressed()


func _toggle_pause() -> void:
	if _run_finished:
		return
	if _pause_overlay.visible:
		_pause_overlay.close_pause()
	else:
		_number_pad.set_locked(true)
		_pause_overlay.open_pause()


func _on_pause_resumed() -> void:
	_number_pad.set_locked(_round_locked or _run_finished)
	_refresh_skip_ui()


func _pick_tier_for_challenge() -> int:
	if _mode == "timer":
		# Snappy Blitz pacing: Warm-Up (1-3), Rush Hour (3-5), Final Fever (4-6) so 90s stays rapid-fire.
		match _blitz_phase:
			1:
				return clampi(1 + (_solved_count / 3), 1, 3)
			2:
				return clampi(3 + (_solved_count / 5), 3, 5)
			_:
				return clampi(4 + (_solved_count / 6), 4, 6)
	return clampi(2 + (_solved_count / 4), 2, 8)


func _generate_challenge_question(act_id: String, tier: int) -> MathQuestion:
	match act_id:
		"little_shop":
			return ShopQuestionGenerator.generate(tier)
		"puzzle_doors":
			return DoorsQuestionGenerator.generate(tier)
		"little_builder":
			return BuilderQuestionGenerator.generate(tier)
		"fair_sharing":
			return SharingQuestionGenerator.generate(tier)
		"number_patterns":
			return PatternsQuestionGenerator.generate(tier)
		"clock_time":
			return TimeQuestionGenerator.generate(tier)
		"rocket_shapes":
			return ShapesQuestionGenerator.generate(tier)
		"coin_jar":
			return CoinJarQuestionGenerator.generate(tier)
		"balance_scale":
			return BalanceScaleQuestionGenerator.generate(tier)
		"number_forge":
			return NumberForgeQuestionGenerator.generate(tier)
	return ShopQuestionGenerator.generate(tier)


func _load_next_question() -> void:
	if _run_finished:
		return
	_round_locked = false
	_question_elapsed = 0.0
	_hint_btn.disabled = false
	_refresh_skip_ui()
	_number_pad.clear_input()
	_number_pad.set_locked(false)

	var tier: int = _pick_tier_for_challenge()
	for _try: int in 5:
		_current_activity = ALL_ACTIVITIES[randi() % ALL_ACTIVITIES.size()]
		_current_question = _generate_challenge_question(_current_activity, tier)
		if _current_question.correct_answer != _last_answer:
			break
	_last_answer = _current_question.correct_answer

	_apply_unit_format()
	_render_question()


func _apply_unit_format() -> void:
	if _current_question == null:
		_number_pad.set_unit_format("")
		return
	var expr: String = _current_question.expression_text
	if _current_activity == "little_shop":
		_number_pad.set_unit_format("", "", true)
	elif _current_activity == "coin_jar" and _current_question.operation != "avg" and _current_question.visual_badge_text != "Master Vault Riddle":
		_number_pad.set_unit_format("", "", true)
	elif _current_activity == "little_builder" and _current_question.operation == "pct":
		_number_pad.set_unit_format("", "", true)
	elif _current_activity == "clock_time":
		if expr.ends_with("min"):
			_number_pad.set_unit_format("", "min")
		elif expr.ends_with("hrs"):
			_number_pad.set_unit_format("", "hrs")
		elif expr.ends_with("days"):
			_number_pad.set_unit_format("", "days")
		elif expr.ends_with("km"):
			_number_pad.set_unit_format("", "km")
		else:
			_number_pad.set_unit_format("")
	elif _current_activity == "rocket_shapes" and (_current_question.visual_badge_text.contains("180°") or _current_question.visual_badge_text.contains("360°")):
		_number_pad.set_unit_format("", "°")
	else:
		_number_pad.set_unit_format("")


func _render_question() -> void:
	_score_label.text = "Score: %d" % _score
	_coins_label.text = "+%d" % _session_coins

	var act_title: String = str(ACT_LABELS.get(_current_activity, "CHALLENGE"))
	_tag_label.text = "CHALLENGE  •  %s  •  TIER %d" % [act_title, _current_question.tier]
	_talker.say(_current_question.prompt)

	if _current_activity == "little_shop":
		_visual_badge.text = "Shop Counter" if _current_question.operation == "add" else "Customer Change"
	else:
		_visual_badge.text = _current_question.visual_badge_text
	_expression_label.text = _current_question.expression_text

	_rebuild_visuals()
	_set_feedback("Solve quickly and press CHECK!", Color(1.0, 0.9725, 0.9059, 1.0))
	_pop_node(_visual_card)


func _rebuild_visuals() -> void:
	for child: Node in _groups_container.get_children():
		child.queue_free()

	if _current_activity == "little_shop":
		_build_shop_pair_row()
		return
	if _current_activity == "number_patterns":
		_build_pattern_stones()
		return

	var icon_tex: Texture2D = GameState.load_texture_safe(_current_question.visual_icon_path)
	var groups: int = clampi(_current_question.group_count, 1, 5)
	if icon_tex != null:
		var badge_row: HBoxContainer = HBoxContainer.new()
		badge_row.alignment = BoxContainer.ALIGNMENT_CENTER
		badge_row.add_theme_constant_override("separation", 12)
		for _i: int in groups:
			var icon: TextureRect = TextureRect.new()
			icon.texture = icon_tex
			icon.custom_minimum_size = Vector2(42, 42)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			badge_row.add_child(icon)
		_groups_container.add_child(badge_row)


func _build_shop_pair_row() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)

	if _current_question.operation == "add":
		row.add_child(_make_item_pill(
			_current_question.left_icon_path, _current_question.left_label, str(_current_question.left_price)
		))
		var op: Label = Label.new()
		op.text = "+"
		op.add_theme_font_size_override("font_size", 32)
		row.add_child(op)
		row.add_child(_make_item_pill(
			_current_question.right_icon_path, _current_question.right_label, str(_current_question.right_price)
		))
	else:
		row.add_child(_make_item_pill("res://assets/ui/coin.svg", "Paid", str(_current_question.paid_amount)))
		var op: Label = Label.new()
		op.text = "-"
		op.add_theme_font_size_override("font_size", 32)
		row.add_child(op)
		row.add_child(_make_item_pill(
			_current_question.left_icon_path, _current_question.left_label, str(_current_question.left_price)
		))

	_groups_container.add_child(row)


func _make_item_pill(icon_path: String, item_name: String, price_str: String) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.content_margin_left = 14.0
	st.content_margin_top = 8.0
	st.content_margin_right = 14.0
	st.content_margin_bottom = 8.0
	st.bg_color = Color(0.95, 0.98, 1.0, 1.0)
	st.border_width_left = 3
	st.border_width_top = 3
	st.border_width_right = 3
	st.border_width_bottom = 5
	st.border_color = Color(0.184314, 0.282353, 0.345098, 1.0)
	st.corner_radius_top_left = 16
	st.corner_radius_top_right = 16
	st.corner_radius_bottom_right = 16
	st.corner_radius_bottom_left = 16
	card.add_theme_stylebox_override("panel", st)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	card.add_child(hbox)

	var tex: TextureRect = TextureRect.new()
	tex.custom_minimum_size = Vector2(44, 44)
	tex.texture = GameState.load_texture_safe(icon_path)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hbox.add_child(tex)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	hbox.add_child(v)

	var n_lbl: Label = Label.new()
	n_lbl.text = item_name
	n_lbl.add_theme_font_size_override("font_size", 18)
	v.add_child(n_lbl)

	var p_row: HBoxContainer = HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 4)
	v.add_child(p_row)

	var c_ico: TextureRect = TextureRect.new()
	c_ico.custom_minimum_size = Vector2(18, 18)
	c_ico.texture = COIN_TEX
	c_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_row.add_child(c_ico)

	var p_lbl: Label = Label.new()
	p_lbl.text = price_str
	p_lbl.add_theme_font_size_override("font_size", 20)
	p_row.add_child(p_lbl)

	return card


func _build_pattern_stones() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	var tokens: PackedStringArray = _current_question.expression_text.split(",")
	for i: int in tokens.size():
		var tok: String = tokens[i].strip_edges()
		if tok.is_empty():
			continue
		var stone: PanelContainer = PanelContainer.new()
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.content_margin_left = 12.0
		style.content_margin_top = 6.0
		style.content_margin_right = 12.0
		style.content_margin_bottom = 6.0
		style.border_width_left = 3
		style.border_width_top = 3
		style.border_width_right = 3
		style.border_width_bottom = 5
		style.border_color = Color(0.184314, 0.282353, 0.345098, 1.0)
		style.corner_radius_top_left = 14
		style.corner_radius_top_right = 14
		style.corner_radius_bottom_right = 14
		style.corner_radius_bottom_left = 14
		style.bg_color = Color(1.0, 0.86, 0.42, 1.0) if tok == "?" else Color(0.84, 0.96, 0.86, 1.0)
		stone.add_theme_stylebox_override("panel", style)
		var lbl: Label = Label.new()
		lbl.text = tok
		lbl.add_theme_font_size_override("font_size", 22)
		stone.add_child(lbl)
		row.add_child(stone)
	_groups_container.add_child(row)


func _on_hint_pressed() -> void:
	if _current_question == null or _round_locked or _run_finished:
		return
	_hint_btn.disabled = true
	_set_feedback(_current_question.hint_text, Color(1.0, 0.93, 0.72, 1.0))


func _on_skip_pressed() -> void:
	if _mode != "timer" or _current_question == null or _round_locked or _run_finished or _skips_left <= 0:
		return
	_skips_left -= 1
	_streak = 0
	_update_streak_ui()
	_refresh_skip_ui()
	_talker.finish_now()
	CelebrationFX.spawn_floating_text(
		self,
		_skip_btn.global_position + Vector2(_skip_btn.size.x * 0.5, -8.0),
		"SKIPPED!",
		Color(0.28, 0.72, 0.96, 1.0)
	)
	_load_next_question()


func _on_answer_submitted(value: int) -> void:
	if _current_question == null or _round_locked or _run_finished:
		return
	if value == _current_question.correct_answer:
		_handle_correct_answer()
	else:
		_handle_wrong_answer(value)


func _handle_correct_answer() -> void:
	_round_locked = true
	_skip_btn.disabled = true
	_number_pad.lock_and_clear()
	GameState.play_sfx(&"correct")
	_talker.finish_now()

	_solved_count += 1
	_streak += 1
	_best_streak = maxi(_best_streak, _streak)

	var base_pts: int = 100 + (_streak - 1) * 15
	var speed_bonus: int = 0
	var speed_tag: String = ""
	if _mode == "timer":
		if _question_elapsed <= LIGHTNING_THRESHOLD_SEC:
			speed_bonus = 100
			speed_tag = "LIGHTNING!"
		elif _question_elapsed <= FAST_THRESHOLD_SEC:
			speed_bonus = 50
			speed_tag = "FAST!"

	var mult: float = _get_phase_multiplier()
	var pts: int = int(roundf(float(base_pts + speed_bonus) * mult))
	_score += pts

	var coin_gain: int = 6 + (2 if _streak >= 3 else 0)
	if _mode == "timer":
		coin_gain = 8 + (3 if _streak >= 3 else 0) + (2 if _blitz_phase == 2 else 0)
		if _blitz_phase == 3:
			coin_gain *= 2

	var milestone_coins: int = 0
	if _mode == "timer" and _solved_count % 10 == 0:
		if _solved_count == 10:
			milestone_coins = 25
		elif _solved_count == 20:
			milestone_coins = 50
		else:
			milestone_coins = 100

	_session_coins += coin_gain + milestone_coins

	var gained_skip: bool = false
	if _mode == "timer" and _solved_count % SOLVES_PER_SKIP == 0 and _skips_left < MAX_SKIP_CHARGES:
		_skips_left += 1
		gained_skip = true
		_refresh_skip_ui()
		_pop_node(_skip_btn)

	_score_label.text = "Score: %d" % _score
	_coins_label.text = "+%d" % _session_coins
	_update_streak_ui()

	_expression_label.text = _current_question.expression_text.replace("?", str(_current_question.correct_answer))
	var fb_text: String = "+%d pts  •  +%d coins!" % [pts, coin_gain]
	if not speed_tag.is_empty():
		fb_text = "%s  +%d pts  •  +%d coins!" % [speed_tag, pts, coin_gain]
	if milestone_coins > 0:
		fb_text = "%d SOLVED CHEST! +%d bonus coins!" % [_solved_count, milestone_coins]
	elif gained_skip:
		fb_text += "  •  +1 Skip!"
	_set_feedback(fb_text, Color(0.82, 0.96, 0.84, 1.0))

	var hero_center: Vector2 = _hero_card.global_position + _hero_card.size * 0.5
	if milestone_coins > 0:
		_talker.react_dance()
		GameState.play_sfx(&"win", -3.0)
		CelebrationFX.spawn_confetti_burst(self, hero_center, 22)
		CelebrationFX.spawn_ring_burst(self, hero_center, Color(1.0, 0.82, 0.24, 1.0), 80.0)
		CelebrationFX.spawn_floating_text(
			self,
			hero_center + Vector2(0.0, -24.0),
			"%d SOLVED! +%d COINS!" % [_solved_count, milestone_coins],
			Color(1.0, 0.78, 0.16, 1.0)
		)
	else:
		_talker.react_happy()
		CelebrationFX.spawn_sparkles(self, hero_center)
		if speed_bonus >= 100:
			CelebrationFX.spawn_ring_burst(self, hero_center, Color(1.0, 0.84, 0.28, 1.0), 54.0)
		var float_label: String = "+%d!" % pts if speed_tag.is_empty() else "%s +%d!" % [speed_tag, pts]
		var float_color: Color = Color(1.0, 0.72, 0.16, 1.0) if not speed_tag.is_empty() else Color(0.20, 0.74, 0.44, 1.0)
		CelebrationFX.spawn_floating_text(
			self,
			_hero_card.global_position + Vector2(_hero_card.size.x * 0.5, 16.0),
			float_label,
			float_color
		)

	var delay: float = 0.26 if _mode == "timer" else 0.70
	if GameState.reduce_motion:
		delay = 0.22 if _mode == "timer" else 0.28
	await get_tree().create_timer(delay).timeout
	if is_inside_tree() and not _run_finished:
		_load_next_question()


func _handle_wrong_answer(submitted_value: int) -> void:
	_streak = 0
	_update_streak_ui()
	GameState.play_sfx(&"hint")
	_number_pad.clear_input()
	_number_pad.nudge_gentle()
	_talker.react_curious()

	if _mode == "endless":
		_hearts -= 1
		_refresh_hearts_ui()
		_shake_hearts_row()
		if _hearts <= 0:
			_finish_endless_run()
			return
		_set_feedback("Oops (%d)! %d heart%s left — %s" % [
			submitted_value, _hearts, "s" if _hearts != 1 else "", _current_question.hint_text
		], Color(1.0, 0.86, 0.86, 1.0))
	else:
		_set_feedback("Not %d! %s" % [submitted_value, _current_question.hint_text], Color(1.0, 0.93, 0.72, 1.0))
	_pop_node(_feedback_panel)


func _update_streak_ui() -> void:
	if _streak >= 2:
		_streak_panel.visible = true
		_streak_label.text = "%d Streak!" % _streak
		_pop_node(_streak_panel)
	else:
		_streak_panel.visible = false


func _finish_timer_run() -> void:
	if _run_finished:
		return
	_run_finished = true
	_round_locked = true
	_number_pad.lock_and_clear()
	_hint_btn.disabled = true
	_skip_btn.disabled = true
	_menu_btn.disabled = true

	GameState.play_times_up_music()
	_set_feedback("TIME'S UP! Tallying your Timer Blitz score...", Color(1.0, 0.88, 0.76, 1.0))
	_talker.react_happy()
	CelebrationFX.spawn_floating_text(
		self,
		_visual_card.global_position + _visual_card.size * 0.5,
		"TIME'S UP!",
		Color(1.0, 0.45, 0.35, 1.0)
	)

	await get_tree().create_timer(2.35).timeout
	if is_inside_tree():
		_submit_and_exit()


func _finish_endless_run() -> void:
	if _run_finished:
		return
	_run_finished = true
	_round_locked = true
	_number_pad.lock_and_clear()
	_hint_btn.disabled = true
	_skip_btn.disabled = true
	_menu_btn.disabled = true

	_expression_label.text = _current_question.expression_text.replace("?", str(_current_question.correct_answer))
	_set_feedback("Out of hearts! Amazing Endless Marathon run!", Color(0.95, 0.86, 1.0, 1.0))
	GameState.play_sfx(&"win")

	await get_tree().create_timer(1.5).timeout
	if is_inside_tree():
		_submit_and_exit()


func _submit_and_exit() -> void:
	var is_new_record: bool = GameState.record_challenge_run(_mode, _score, _solved_count, _best_streak, _session_coins)
	GameState.last_run_summary = {
		"mode": _mode,
		"score": _score,
		"solved_count": _solved_count,
		"best_streak": _best_streak,
		"coins_earned": _session_coins,
		"is_new_record": is_new_record,
	}
	GameState.change_scene(RESULTS_SCENE)


func _set_feedback(message: String, bg_color: Color) -> void:
	_feedback_label.text = message
	_feedback_panel.self_modulate = bg_color


func _pop_node(target: Control) -> void:
	if GameState.reduce_motion:
		return
	target.pivot_offset = target.size * 0.5
	var tween: Tween = create_tween()
	tween.tween_property(target, "scale", Vector2(1.05, 1.05), 0.08).set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "scale", Vector2.ONE, 0.12).set_ease(Tween.EASE_OUT)
