# res://scenes/intro/studio_intro.gd
# Node: StudioIntro (Control)
# Full-screen procedural studio splash ("ARC-BASED NEXUS") with true viewport centering,
# additive VFX, and a 44.1 kHz procedural stereo audio engine.
extends Control

@export_file("*.tscn") var next_scene_path: String = "res://scenes/title/title_screen.tscn"
@export var title_font: Font
@export var hold_final_frame: bool = false
@export_range(0.0, 1.0) var master_volume: float = 0.85

const DURATION: float = 9.4
const SPIRAL_STEPS: int = 200
const MIX_RATE: float = 44100.0

var _t: float = 0.0
var _finished: bool = false
var _shake_offset: Vector2 = Vector2.ZERO
var _cached_vp_size: Vector2 = Vector2.ZERO
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Cached typography & layers
var _fx_layer: Control
var _resolved_font: Font

# Particles & spiral geometry
var _stars: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _burst_spawned: bool = false
var _arms: Array[PackedVector2Array] = []

# Procedural Audio Engine (44.1 kHz stereo)
var _audio_player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _audio_time: float = 0.0
var _phase_sub: float = 0.0
var _phase_saw1: float = 0.0
var _phase_saw2: float = 0.0
var _phase_drop: float = 0.0
var _phase_pad: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _lp_state: float = 0.0
var _hp_prev_in: float = 0.0
var _hp_prev_out: float = 0.0
var _noise_seed: int = 133742


func _ready() -> void:
	_rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	GameState.set_bgm_context(&"silent")

	_resolved_font = _build_title_font()

	_fx_layer = Control.new()
	_fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fx_layer.material = add_mat
	_fx_layer.draw.connect(_draw_fx)
	add_child(_fx_layer)

	_init_stars()
	_ensure_geometry()
	resized.connect(_rebuild_geometry)
	_init_audio()


func _build_title_font() -> Font:
	if title_font != null:
		return title_font
	var sys_font: SystemFont = SystemFont.new()
	sys_font.font_names = PackedStringArray(["Segoe UI", "Montserrat", "Trebuchet MS", "Arial", "sans-serif"])
	sys_font.font_weight = 700
	sys_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return sys_font


func _get_canvas_size() -> Vector2:
	var vp: Vector2 = get_viewport_rect().size
	return vp if vp.x > 0.0 and vp.y > 0.0 else size


func _ensure_geometry() -> void:
	var vp: Vector2 = _get_canvas_size()
	if vp != _cached_vp_size or _arms.is_empty():
		_cached_vp_size = vp
		_rebuild_geometry()


func _init_stars() -> void:
	_stars.clear()
	for _i: int in range(100):
		_stars.append({
			"nx": _rng.randf(),
			"ny": _rng.randf(),
			"r": _rng.randf_range(0.7, 1.9),
			"a": _rng.randf_range(0.14, 0.68),
			"vx": _rng.randf_range(-0.004, 0.004),
			"vy": _rng.randf_range(-0.004, 0.004),
			"tw": _rng.randf_range(0.0, TAU),
		})


func _rebuild_geometry() -> void:
	var vp: Vector2 = _get_canvas_size()
	_cached_vp_size = vp
	var cx: float = vp.x * 0.5
	var cy: float = vp.y * 0.5
	var s: float = minf(minf(vp.x * 0.8, vp.y * 0.68), 460.0)
	var R: float = s * 0.68
	var rot: float = -0.4

	_arms.clear()
	for off: float in [0.0, PI]:
		var pts: PackedVector2Array = PackedVector2Array()
		pts.resize(SPIRAL_STEPS + 1)
		for i: int in range(SPIRAL_STEPS + 1):
			var u: float = float(i) / float(SPIRAL_STEPS)
			var th: float = -2.2 + off + u * PI * 3.4
			var r: float = R * (1.0 - 0.94 * pow(u, 0.85))
			var x: float = cos(th) * r
			var y: float = sin(th) * r * 0.56
			pts[i] = Vector2(
				cx + x * cos(rot) - y * sin(rot),
				cy + x * sin(rot) + y * cos(rot)
			)
		_arms.append(pts)


func _init_audio() -> void:
	if not GameState.music_enabled and not GameState.sfx_enabled:
		return
	var vol_scale: float = master_volume * (float(GameState.bgm_volume_percent) / 100.0)
	if vol_scale <= 0.001:
		return

	_audio_player = AudioStreamPlayer.new()
	_audio_player.bus = &"Master"
	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.16
	_audio_player.stream = gen
	_audio_player.volume_db = linear_to_db(vol_scale)
	add_child(_audio_player)
	_audio_player.play()
	_playback = _audio_player.get_stream_playback() as AudioStreamGeneratorPlayback
	_fill_audio_buffer()


func _process(delta: float) -> void:
	if _finished:
		return

	_ensure_geometry()
	var step_dt: float = minf(delta, 0.05)
	_t += step_dt
	_fill_audio_buffer()
	_update_particles(step_dt)

	if not GameState.reduce_motion and _t >= 4.2 and _t < 4.78:
		var decay: float = exp(-(_t - 4.2) * 9.2)
		_shake_offset = Vector2(
			sin(_t * 78.0) * 6.5 * decay,
			cos(_t * 64.0) * 4.8 * decay
		)
	else:
		_shake_offset = Vector2.ZERO

	if hold_final_frame and _t > 7.6:
		_t = 7.6

	if not hold_final_frame and _t >= DURATION:
		_finish()
		return

	queue_redraw()
	_fx_layer.queue_redraw()


func _update_particles(dt: float) -> void:
	var vp: Vector2 = _get_canvas_size()
	var cx: float = vp.x * 0.5
	var cy: float = vp.y * 0.5

	var star_speed: float = 0.25 if GameState.reduce_motion else 1.0
	for st: Dictionary in _stars:
		st["nx"] = fposmod(float(st["nx"]) + float(st["vx"]) * dt * star_speed, 1.0)
		st["ny"] = fposmod(float(st["ny"]) + float(st["vy"]) * dt * star_speed, 1.0)

	if GameState.reduce_motion:
		return

	if _t >= 0.8 and _t < 4.25 and _arms.size() == 2:
		for k: int in range(2):
			var p: float = _ease_io(clampf((_t - 0.8 - float(k) * 0.25) / 3.4, 0.0, 1.0))
			var idx: int = int(p * float(SPIRAL_STEPS))
			if idx > 1 and idx < SPIRAL_STEPS and _rng.randf() < 0.72:
				var head: Vector2 = _arms[k][idx]
				var ang: float = _rng.randf_range(0.0, TAU)
				var spd: float = _rng.randf_range(20.0, 82.0)
				_sparks.append({
					"pos": head,
					"vel": Vector2(cos(ang), sin(ang)) * spd,
					"life": 1.0,
					"decay": _rng.randf_range(1.6, 2.7),
					"r": _rng.randf_range(1.2, 2.6),
				})

	if _t >= 4.2 and not _burst_spawned:
		_burst_spawned = true
		for _i: int in range(84):
			var ang: float = _rng.randf_range(0.0, TAU)
			var spd: float = _rng.randf_range(85.0, 460.0)
			_sparks.append({
				"pos": Vector2(cx, cy),
				"vel": Vector2(cos(ang), sin(ang) * 0.74) * spd,
				"life": 1.0,
				"decay": _rng.randf_range(0.72, 1.55),
				"r": _rng.randf_range(1.5, 3.8),
			})

	for i: int in range(_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _sparks[i]
		sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * dt
		sp["vel"] = (sp["vel"] as Vector2) * pow(0.18, dt)
		sp["life"] = float(sp["life"]) - float(sp["decay"]) * dt
		if float(sp["life"]) <= 0.0:
			_sparks.remove_at(i)


# ==============================================================================
# BASE LAYER: Deep Space Backdrop, Starfield, Centered Emblem & Typography
# ==============================================================================
func _draw() -> void:
	_ensure_geometry()
	var vp: Vector2 = _get_canvas_size()
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.008, 0.012, 0.022, 1.0))

	var center: Vector2 = vp * 0.5 + _shake_offset
	var base_size: float = minf(minf(vp.x * 0.8, vp.y * 0.68), 460.0)

	# Ambient midnight-cyan radial depth centered cleanly on screen
	var ambient_fade: float = 1.0 if hold_final_frame else (1.0 - clampf((_t - 7.9) / 1.2, 0.0, 1.0))
	var charge_glow: float = clampf(_t / 4.2, 0.0, 1.0)
	var bg_pulse: float = 0.88 + 0.12 * sin(_t * 2.4)
	for step_i: int in range(4):
		var frac: float = float(4 - step_i) / 4.0
		var rad: float = base_size * (0.45 + frac * 0.62)
		var a: float = 0.032 * (1.0 - frac * 0.55) * charge_glow * bg_pulse * ambient_fade
		draw_circle(center, rad, Color(0.08, 0.36, 0.54, a))

	# Starfield
	var star_fade: float = 1.0 if hold_final_frame else (1.0 - clampf((_t - 7.8) / 1.2, 0.0, 1.0))
	for st: Dictionary in _stars:
		var tw: float = 0.62 + 0.38 * sin(_t * 1.9 + float(st["tw"]))
		var col: Color = Color(0.72, 0.90, 1.0, float(st["a"]) * tw * star_fade)
		draw_circle(Vector2(float(st["nx"]) * vp.x, float(st["ny"]) * vp.y) + _shake_offset * 0.35, float(st["r"]), col)

	var wp: float = clampf((_t - 4.0) / 2.4, 0.0, 1.0)
	var out_alpha: float = 1.0 if hold_final_frame else (1.0 - clampf((_t - 8.0) / 1.15, 0.0, 1.0))
	var logo_alpha: float = out_alpha * _gp(wp, 0.02, 0.25)
	if logo_alpha <= 0.001:
		return

	var scale_pop: float = 1.0 if GameState.reduce_motion else (1.065 - 0.065 * _ease_io(wp))
	var sc: float = (base_size / 400.0) * scale_pop

	# Map 400x400 design space symmetrically around true screen center
	var to_scr: Callable = func(x: float, y: float) -> Vector2:
		return center + Vector2(x - 200.0, y - 200.0) * sc

	# 1. Circular Dark Badge, Rim & Precision Calibration Ticks
	draw_circle(center, 190.0 * sc, Color(0.018, 0.024, 0.036, logo_alpha))
	draw_arc(center, 190.0 * sc, 0.0, TAU, 96, Color(0.18, 0.28, 0.36, 0.90 * logo_alpha), 2.4 * sc, true)
	draw_arc(center, 183.0 * sc, 0.0, TAU, 96, Color(0.32, 0.72, 0.86, 0.22 * logo_alpha), 1.2 * sc, true)

	var tick_a: float = _gp(wp, 0.18, 0.62) * logo_alpha * 0.45
	if tick_a > 0.01:
		var tick_rot: float = 0.0 if GameState.reduce_motion else (_t - 4.0) * 0.08
		for ti: int in range(24):
			var ang: float = (float(ti) / 24.0) * TAU + tick_rot
			var is_major: bool = (ti % 6) == 0
			var r0: float = (176.0 if is_major else 180.0) * sc
			var r1: float = 186.0 * sc
			var dir: Vector2 = Vector2(cos(ang), sin(ang))
			draw_line(center + dir * r0, center + dir * r1, Color(0.42, 0.82, 0.96, tick_a * (1.4 if is_major else 0.7)), (2.0 if is_major else 1.2) * sc, true)

	# 2. 8-Zone Segmented Arc-Reactor Ring (centered at 200, 152 for balanced vertical weight)
	var ring_a: float = _gp(wp, 0.0, 0.45) * logo_alpha
	if ring_a > 0.01:
		var ring_c: Vector2 = to_scr.call(200.0, 152.0)
		var rot_deg: float = -45.0 * (1.0 - _ease_io(_gp(wp, 0.0, 0.72)))
		var rot_rad: float = deg_to_rad(rot_deg)
		var cell_a: float = _gp(wp, 0.15, 0.55) * logo_alpha
		var reactor_pulse: float = 0.92 + 0.08 * sin(_t * 3.0)

		for deg: float in [0.0, 90.0, 180.0, 270.0]:
			var a0: float = deg_to_rad(deg - 15.0) + rot_rad
			var a1: float = deg_to_rad(deg + 15.0) + rot_rad
			draw_arc(ring_c, 81.0 * sc, a0, a1, 20, Color(0.92, 0.97, 1.0, ring_a), 5.0 * sc, true)
			if cell_a > 0.01:
				draw_arc(ring_c, 71.0 * sc, a0 + 0.04, a1 - 0.04, 16, Color(0.36, 0.84, 0.96, cell_a * reactor_pulse), 6.5 * sc, true)

		for deg: float in [45.0, 135.0, 225.0, 315.0]:
			var a0: float = deg_to_rad(deg - 19.0) + rot_rad
			var a1: float = deg_to_rad(deg + 19.0) + rot_rad
			draw_arc(ring_c, 81.0 * sc, a0, a1, 20, Color(0.88, 0.94, 0.98, ring_a), 4.5 * sc, true)
			draw_arc(ring_c, 72.0 * sc, a0 + 0.05, a1 - 0.05, 18, Color(0.75, 0.85, 0.92, ring_a * 0.9), 3.0 * sc, true)

	# 3. Split-Top Inverted Triangle & Inner Cyan Energy Rails
	var tri_p: float = _ease_io(_gp(wp, 0.14, 0.68))
	if tri_p > 0.01:
		var tri_col: Color = Color(0.96, 0.99, 1.0, logo_alpha * clampf(tri_p * 1.4, 0.0, 1.0))
		var ko_col: Color = Color(0.018, 0.024, 0.036, logo_alpha)
		var left_arm: PackedVector2Array = PackedVector2Array([to_scr.call(174.0, 120.0), to_scr.call(130.0, 120.0), to_scr.call(200.0, 232.0)])
		var right_arm: PackedVector2Array = PackedVector2Array([to_scr.call(226.0, 120.0), to_scr.call(270.0, 120.0), to_scr.call(200.0, 232.0)])
		draw_polyline(left_arm, ko_col, 10.5 * sc, true)
		draw_polyline(right_arm, ko_col, 10.5 * sc, true)
		_draw_partial_polyline(left_arm, tri_p, tri_col, 5.2 * sc)
		_draw_partial_polyline(right_arm, tri_p, tri_col, 5.2 * sc)

		var rail_p: float = _ease_io(_gp(wp, 0.28, 0.78))
		if rail_p > 0.01:
			var rail_col: Color = Color(0.38, 0.85, 0.97, logo_alpha * rail_p)
			draw_line(to_scr.call(148.0, 136.0), (to_scr.call(148.0, 136.0) as Vector2).lerp(to_scr.call(191.0, 206.0), rail_p), rail_col, 4.2 * sc, true)
			draw_line(to_scr.call(252.0, 136.0), (to_scr.call(252.0, 136.0) as Vector2).lerp(to_scr.call(209.0, 206.0), rail_p), rail_col, 4.2 * sc, true)

	# 4. Custom Geometric Interlocking A / BN Monogram
	var mono_p: float = _ease_io(_gp(wp, 0.42, 0.85))
	if mono_p > 0.01:
		var m_col: Color = Color(0.97, 0.99, 1.0, logo_alpha * clampf(mono_p * 1.5, 0.0, 1.0))
		var a_path: PackedVector2Array = PackedVector2Array([to_scr.call(172.0, 142.0), to_scr.call(200.0, 102.0), to_scr.call(228.0, 142.0)])
		_draw_partial_polyline(a_path, mono_p, m_col, 5.2 * sc)
		if mono_p > 0.45:
			var bar_t: float = clampf((mono_p - 0.45) / 0.55, 0.0, 1.0)
			draw_line(to_scr.call(183.0, 131.0), (to_scr.call(183.0, 131.0) as Vector2).lerp(to_scr.call(217.0, 131.0), bar_t), m_col, 4.4 * sc, true)

		var b_path: PackedVector2Array = PackedVector2Array([
			to_scr.call(167.0, 151.0), to_scr.call(193.0, 151.0),
			to_scr.call(193.0, 168.0), to_scr.call(177.0, 168.0),
			to_scr.call(193.0, 168.0), to_scr.call(193.0, 198.0),
			to_scr.call(187.0, 190.0), to_scr.call(167.0, 151.0),
		])
		_draw_partial_polyline(b_path, mono_p, m_col, 4.2 * sc)

		var n_path: PackedVector2Array = PackedVector2Array([
			to_scr.call(207.0, 198.0), to_scr.call(207.0, 151.0),
			to_scr.call(225.0, 180.0), to_scr.call(233.0, 151.0),
		])
		_draw_partial_polyline(n_path, mono_p, m_col, 4.4 * sc)

	# 5. Wordmark: Exact Measured Centering for ARC-BASED / N E X U S + Symmetrical Flanking Bars
	var txt_a: float = _gp(wp, 0.65, 0.98) * logo_alpha
	if txt_a > 0.01:
		var title_size: int = maxi(12, int(round(34.0 * sc)))
		var sub_size: int = maxi(9, int(round(16.0 * sc)))
		var title_str: String = "ARC-BASED"
		var sub_str: String = "N  E  X  U  S"

		var title_w: float = _resolved_font.get_string_size(title_str, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
		var sub_w: float = _resolved_font.get_string_size(sub_str, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size).x

		draw_string(
			_resolved_font,
			Vector2(center.x - title_w * 0.5, (to_scr.call(200.0, 290.0) as Vector2).y),
			title_str,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			title_size,
			Color(0.95, 0.98, 1.0, txt_a)
		)
		draw_string(
			_resolved_font,
			Vector2(center.x - sub_w * 0.5, (to_scr.call(200.0, 324.0) as Vector2).y),
			sub_str,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			sub_size,
			Color(0.62, 0.76, 0.84, txt_a)
		)

		var bar_p: float = _ease_io(_gp(wp, 0.72, 1.0))
		var bar_col: Color = Color(0.32, 0.78, 0.86, txt_a)
		var bar_y: float = (to_scr.call(200.0, 318.0) as Vector2).y
		var bar_gap: float = sub_w * 0.5 + 14.0 * sc
		var bar_len: float = 44.0 * sc * bar_p
		draw_line(Vector2(center.x - bar_gap, bar_y), Vector2(center.x - bar_gap - bar_len, bar_y), bar_col, 4.2 * sc, true)
		draw_line(Vector2(center.x + bar_gap, bar_y), Vector2(center.x + bar_gap + bar_len, bar_y), bar_col, 4.2 * sc, true)

	# 6. Diagonal Specular Light-Sweep (6.2s -> 7.45s)
	if not GameState.reduce_motion and _t >= 6.2 and _t <= 7.45:
		var sw: float = (_t - 6.2) / 1.25
		var sx: float = lerpf(-220.0, 220.0, sw) * sc
		var sw_alpha: float = sin(sw * PI) * 0.24 * logo_alpha
		var p1: Vector2 = center + Vector2(sx - 60.0 * sc, -170.0 * sc)
		var p2: Vector2 = center + Vector2(sx + 60.0 * sc, 170.0 * sc)
		draw_line(p1, p2, Color(0.75, 0.96, 1.0, sw_alpha), 38.0 * sc, true)


# ==============================================================================
# ADDITIVE FX LAYER: Dual Spirals, Comet Heads, Emblem Bloom, Flare, Shockwaves
# ==============================================================================
func _draw_fx() -> void:
	_ensure_geometry()
	var vp: Vector2 = _get_canvas_size()
	var center: Vector2 = vp * 0.5 + _shake_offset
	var cx: float = center.x
	var cy: float = center.y
	var s: float = minf(minf(vp.x * 0.8, vp.y * 0.68), 460.0)
	var R: float = s * 0.68

	var sa: float = 1.0 - clampf((_t - 4.5) / 1.0, 0.0, 1.0)
	if sa > 0.005 and _arms.size() == 2:
		for k: int in range(2):
			var arm: PackedVector2Array = _arms[k]
			var p: float = _ease_io(clampf((_t - 0.8 - float(k) * 0.25) / 3.4, 0.0, 1.0))
			var end_idx: int = int(p * float(SPIRAL_STEPS))
			if end_idx < 2:
				continue
			for i: int in range(1, end_idx + 1):
				var u: float = float(i) / float(SPIRAL_STEPS)
				var age: float = p - u
				var hot: float = (1.0 - age / 0.12) if age < 0.12 else 0.0
				var w: float = (0.8 + 4.2 * pow(sin(PI * minf(1.0, u * 1.03)), 0.8)) * (0.6 if k == 1 else 1.0)
				var glow_col: Color = Color(0.35 + hot * 0.5, 0.82 + hot * 0.18, 1.0, (0.14 + hot * 0.22) * sa)
				var core_col: Color = Color(0.85 + hot * 0.15, 0.96 + hot * 0.04, 1.0, (0.75 + hot * 0.25) * sa)
				_fx_layer.draw_line(arm[i - 1] + _shake_offset, arm[i] + _shake_offset, glow_col, w * 3.8, true)
				_fx_layer.draw_line(arm[i - 1] + _shake_offset, arm[i] + _shake_offset, core_col, w, true)

			if end_idx < SPIRAL_STEPS:
				var head: Vector2 = arm[end_idx] + _shake_offset
				_fx_layer.draw_circle(head, 26.0, Color(0.36, 0.88, 1.0, 0.24 * sa))
				_fx_layer.draw_circle(head, 10.5, Color(0.75, 0.96, 1.0, 0.58 * sa))
				_fx_layer.draw_circle(head, 4.2, Color(1.0, 1.0, 1.0, 0.96 * sa))

	# Additive bloom on Arc-Reactor cyan cells after reveal
	var wp: float = clampf((_t - 4.0) / 2.4, 0.0, 1.0)
	var out_alpha: float = 1.0 if hold_final_frame else (1.0 - clampf((_t - 8.0) / 1.15, 0.0, 1.0))
	var bloom_a: float = out_alpha * _gp(wp, 0.15, 0.60) * (0.28 + 0.08 * sin(_t * 3.0))
	if bloom_a > 0.005:
		var scale_pop: float = 1.0 if GameState.reduce_motion else (1.065 - 0.065 * _ease_io(wp))
		var sc: float = (s / 400.0) * scale_pop
		var ring_c: Vector2 = center + Vector2(0.0, -48.0 * sc)
		var rot_deg: float = -45.0 * (1.0 - _ease_io(_gp(wp, 0.0, 0.72)))
		var rot_rad: float = deg_to_rad(rot_deg)
		for deg: float in [0.0, 90.0, 180.0, 270.0]:
			var a0: float = deg_to_rad(deg - 15.0) + rot_rad
			var a1: float = deg_to_rad(deg + 15.0) + rot_rad
			_fx_layer.draw_arc(ring_c, 71.0 * sc, a0, a1, 16, Color(0.28, 0.85, 1.0, bloom_a), 14.0 * sc, true)
		_fx_layer.draw_circle(ring_c, 48.0 * sc, Color(0.22, 0.76, 0.95, bloom_a * 0.35))

	# 4.2s Convergence Impact: Anamorphic Lens Flare & Dual Shockwaves
	if _t >= 4.2 and _t < 6.0:
		var st: float = _t - 4.2
		var fa: float = maxf(0.0, 1.0 - st / 1.55)
		var flare_mult: float = 0.55 if GameState.reduce_motion else 1.0
		var flare_w: float = vp.x * (0.42 + st * 0.65)
		_fx_layer.draw_line(
			Vector2(cx - flare_w, cy), Vector2(cx + flare_w, cy),
			Color(0.55, 0.92, 1.0, 0.48 * fa * fa * flare_mult), 14.0 * fa + 2.0, true
		)
		_fx_layer.draw_line(
			Vector2(cx - flare_w * 0.65, cy), Vector2(cx + flare_w * 0.65, cy),
			Color(1.0, 1.0, 1.0, 0.85 * fa * fa * flare_mult), 3.5 * fa + 1.0, true
		)
		_fx_layer.draw_circle(center, R * (0.35 + st * 0.75), Color(0.55, 0.90, 1.0, 0.28 * fa * fa * flare_mult))
		_fx_layer.draw_arc(center, R * st * 1.35, 0.0, TAU, 72, Color(0.56, 0.91, 1.0, 0.58 * fa * flare_mult), 2.6, true)
		_fx_layer.draw_arc(center, R * st * 0.85, 0.0, TAU, 64, Color(0.80, 0.96, 1.0, 0.38 * fa * flare_mult), 1.6, true)

	for sp: Dictionary in _sparks:
		var lf: float = float(sp["life"])
		var pos: Vector2 = (sp["pos"] as Vector2) + _shake_offset
		_fx_layer.draw_circle(pos, float(sp["r"]) * (0.5 + 0.5 * lf), Color(0.68, 0.94, 1.0, lf * 0.9))


# ==============================================================================
# PROCEDURAL AAA STUDIO AUDIO ENGINE (44.1 kHz Stereo AudioStreamGenerator)
# ==============================================================================
func _fill_audio_buffer() -> void:
	if _playback == null:
		return
	var frames: int = _playback.get_frames_available()
	if frames <= 0:
		return

	var dt: float = 1.0 / MIX_RATE
	var pad_freqs: Array[float] = [146.83, 147.25, 220.0, 293.66, 329.63, 440.0]
	var bell_times: Array[float] = [4.85, 5.35, 5.85]
	var bell_freqs: Array[float] = [440.0, 659.25, 587.33]

	for _i: int in range(frames):
		var t: float = _audio_time
		var sample_l: float = 0.0
		var sample_r: float = 0.0

		if t < 4.08:
			var charge: float = clampf(t / 4.0, 0.0, 1.0)
			var env: float = clampf(t / 1.15, 0.0, 1.0) * (1.0 - clampf((t - 3.92) / 0.16, 0.0, 1.0))
			var sub_f: float = lerpf(36.7, 73.4, charge)
			_phase_sub += sub_f * dt * TAU
			var pulse: float = 0.74 + 0.26 * sin(t * 5.5 * TAU)
			var sub: float = sin(_phase_sub) * 0.30 * env * pulse

			var saw_f: float = lerpf(73.4, 220.0, pow(charge, 1.6))
			_phase_saw1 += saw_f * dt
			_phase_saw2 += (saw_f * 1.0055) * dt
			var saw1: float = (fposmod(_phase_saw1, 1.0) * 2.0 - 1.0) * 0.095 * env
			var saw2: float = (fposmod(_phase_saw2, 1.0) * 2.0 - 1.0) * 0.095 * env
			var cutoff: float = lerpf(0.025, 0.24, charge)
			_lp_state += (saw1 + saw2 - _lp_state) * cutoff

			_noise_seed = (_noise_seed * 1103515245 + 12345) & 0x7fffffff
			var wn: float = (float(_noise_seed) / 1073741824.0) - 1.0
			_hp_prev_out = 0.88 * (_hp_prev_out + wn - _hp_prev_in)
			_hp_prev_in = wn
			var whoosh: float = _hp_prev_out * 0.055 * pow(charge, 2.2) * env

			sample_l += sub + _lp_state * 0.85 + whoosh * 0.9
			sample_r += sub + _lp_state * 1.15 + whoosh * 1.1

		if t >= 4.20 and t < 7.20:
			var it: float = t - 4.20
			var drop_f: float = 36.7 + 98.0 * exp(-it * 14.0)
			_phase_drop += drop_f * dt * TAU
			var drop_env: float = minf(it / 0.012, 1.0) * exp(-it * 1.42)
			var thump: float = tanh(sin(_phase_drop) * 1.65) * 0.54 * drop_env
			var ping: float = sin(it * 520.0 * TAU + sin(it * 1435.0 * TAU) * 2.1) * exp(-it * 11.5) * 0.16
			sample_l += thump + ping
			sample_r += thump + ping

		if t >= 4.25 and t < 9.35:
			var pt: float = t - 4.25
			var pad_env: float = clampf(pt / 1.1, 0.0, 1.0) * (1.0 - clampf((t - 7.65) / 1.6, 0.0, 1.0))
			for p_idx: int in range(pad_freqs.size()):
				_phase_pad[p_idx] += pad_freqs[p_idx] * dt * TAU
				var ph: float = _phase_pad[p_idx]
				var amp: float = 0.036 if p_idx == 5 else 0.064
				var v: float = (sin(ph) + 0.24 * sin(ph * 2.0)) * amp * pad_env
				if p_idx % 2 == 0:
					sample_l += v * 1.15
					sample_r += v * 0.85
				else:
					sample_l += v * 0.85
					sample_r += v * 1.15

			for b_idx: int in range(3):
				var bt: float = t - bell_times[b_idx]
				if bt >= 0.0 and bt < 3.0:
					var bf: float = bell_freqs[b_idx]
					var benv: float = minf(bt / 0.014, 1.0) * exp(-bt * 1.85)
					var bell: float = sin(bt * bf * TAU + sin(bt * bf * 2.0 * TAU) * 0.65 * benv) * 0.105 * benv
					var shimmer: float = sin(bt * bf * 3.0 * TAU) * 0.022 * exp(-bt * 3.5)
					var pan: float = -0.35 + 0.35 * float(b_idx)
					sample_l += (bell + shimmer) * (1.0 - pan)
					sample_r += (bell + shimmer) * (1.0 + pan)

		_playback.push_frame(Vector2(tanh(sample_l), tanh(sample_r)))
		_audio_time += dt


# ==============================================================================
# HELPERS
# ==============================================================================
func _draw_partial_polyline(pts: PackedVector2Array, progress: float, col: Color, width: float) -> void:
	if pts.size() < 2 or progress <= 0.0:
		return
	var total: float = 0.0
	for i: int in range(pts.size() - 1):
		total += pts[i].distance_to(pts[i + 1])
	var target: float = total * clampf(progress, 0.0, 1.0)
	var acc: float = 0.0
	for i: int in range(pts.size() - 1):
		var seg: float = pts[i].distance_to(pts[i + 1])
		if acc + seg <= target:
			draw_line(pts[i], pts[i + 1], col, width, true)
			acc += seg
		else:
			var rem: float = (target - acc) / maxf(seg, 0.0001)
			draw_line(pts[i], pts[i].lerp(pts[i + 1], rem), col, width, true)
			break


func _gp(w: float, a: float, b: float) -> float:
	return clampf((w - a) / (b - a), 0.0, 1.0)


func _ease_io(x: float) -> float:
	return 2.0 * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 2.0) * 0.5


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if _audio_player != null:
		_audio_player.stop()
	if next_scene_path != "":
		GameState.change_scene(next_scene_path, 0.28)
