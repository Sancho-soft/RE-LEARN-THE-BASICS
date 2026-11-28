# res://scenes/components/sticker_view.gd
# Reworked StickerView with dual-layer procedural Canvas2D VFX (behind + front),
# 6 completely distinct animated sticker effects, holographic shaders, and hover polish.
class_name StickerView
extends Control

const HOLO_SHADER_CODE: String = """
shader_type canvas_item;
uniform int mode = 0; // 0=gold_comet, 1=rainbow_prism, 2=cosmic_orbit, 3=solar_flame, 4=crystal_wing, 5=gold_premium
uniform float speed = 2.0;
uniform float strength = 0.45;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float sweep = sin((UV.x * 4.8 + UV.y * 3.2) - TIME * speed);
	float band = smoothstep(0.42, 1.0, sweep);
	vec3 tint = vec3(1.0, 0.92, 0.48);

	if (mode == 1) {
		float h = fract(UV.x * 0.8 + UV.y * 0.5 - TIME * 0.42);
		tint = clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
		band = max(band, 0.36);
	} else if (mode == 2) {
		float wave = sin((UV.x - 0.5) * 9.0 + TIME * 2.5) * cos((UV.y - 0.5) * 9.0 - TIME * 2.0);
		band = max(band, smoothstep(0.18, 0.96, wave) * 0.78);
		tint = mix(vec3(0.32, 0.92, 1.0), vec3(0.76, 0.48, 1.0), 0.5 + 0.5 * sin(TIME * 2.4));
	} else if (mode == 3) {
		float rise = fract(UV.y + TIME * 0.7);
		band = max(band, smoothstep(0.30, 1.0, sin(rise * 6.2831)) * 0.85);
		tint = mix(vec3(1.0, 0.40, 0.16), vec3(1.0, 0.94, 0.42), 1.0 - UV.y);
	} else if (mode == 4) {
		float shimmer = sin(UV.x * 11.0 - TIME * 3.4) * sin(UV.y * 7.0 + TIME * 2.1);
		band = max(band, smoothstep(0.25, 1.0, shimmer) * 0.82);
		tint = mix(vec3(1.0, 0.62, 0.82), vec3(0.45, 0.98, 0.90), 0.5 + 0.5 * cos(TIME * 2.6 + UV.x * 3.0));
	} else if (mode == 5) {
		float glint1 = smoothstep(0.55, 1.0, sin((UV.x * 6.5 - UV.y * 5.0) - TIME * speed * 1.25));
		float glint2 = smoothstep(0.68, 1.0, sin((UV.x * 13.0 + UV.y * 11.0) + TIME * 4.2));
		band = max(band, max(glint1 * 0.95, glint2 * 1.15));
		tint = mix(vec3(1.0, 0.82, 0.22), vec3(1.0, 0.99, 0.85), clamp(glint2 + 0.35, 0.0, 1.0));
	}

	vec3 lit = mix(tex.rgb, tex.rgb + tint * 0.72, band * strength);
	COLOR = vec4(lit, tex.a) * COLOR;
}
"""

static var _shared_shader: Shader

var _bg_fx: Control
var _icon: TextureRect
var _fg_fx: Control
var _is_animated: bool = false
var _is_gold: bool = false
var _anim_active: bool = true
var _anim_style: String = "float"
var _is_locked: bool = false
var _time: float = 0.0
var _shader_mat: ShaderMaterial
var _hover_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	GameState.settings_changed.connect(_sync_motion_state)


func setup_sticker(sticker_id: String, icon_size: Vector2 = Vector2(68, 68), locked_dim: bool = false, animate_active: bool = true) -> void:
	var item: Dictionary = GameState.get_sticker_info(sticker_id)
	if item.is_empty():
		visible = false
		set_process(false)
		return
	visible = true
	clip_contents = false
	_is_locked = locked_dim
	_is_animated = bool(item.get("animated", false))
	_is_gold = bool(item.get("gold", false))
	_anim_active = animate_active
	_anim_style = str(item.get("anim_style", "float"))

	custom_minimum_size = icon_size
	size = icon_size
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER

	_ensure_nodes(icon_size)
	_icon.texture = GameState.load_texture_safe(str(item.get("icon", "")))
	_icon.modulate = Color(0.80, 0.82, 0.88, 0.84) if _is_locked else Color.WHITE

	_time = randf() * 4.0
	_sync_motion_state()


func set_anim_active(active: bool) -> void:
	_anim_active = active
	_sync_motion_state()


func set_hover_lift(active: bool) -> void:
	if _icon == null or _is_animated or GameState.reduce_motion:
		return
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	_icon.pivot_offset = _icon.size * 0.5
	_hover_tween = create_tween().set_parallel(true)
	if active:
		_hover_tween.tween_property(_icon, "scale", Vector2(1.13, 1.13), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_hover_tween.tween_property(_icon, "rotation", -0.07, 0.16).set_ease(Tween.EASE_OUT)
	else:
		_hover_tween.tween_property(_icon, "scale", Vector2.ONE, 0.18).set_ease(Tween.EASE_OUT)
		_hover_tween.tween_property(_icon, "rotation", 0.0, 0.18).set_ease(Tween.EASE_OUT)


func _ensure_nodes(icon_size: Vector2) -> void:
	if _bg_fx == null:
		_bg_fx = Control.new()
		_bg_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bg_fx.clip_contents = false
		_bg_fx.draw.connect(_draw_bg_fx)
		add_child(_bg_fx)

	if _icon == null:
		_icon = TextureRect.new()
		_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_icon)

	if _fg_fx == null:
		_fg_fx = Control.new()
		_fg_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fg_fx.clip_contents = false
		_fg_fx.draw.connect(_draw_fg_fx)
		add_child(_fg_fx)

	_bg_fx.position = Vector2.ZERO
	_bg_fx.size = icon_size
	_icon.position = Vector2.ZERO
	_icon.size = icon_size
	_icon.custom_minimum_size = icon_size
	_icon.pivot_offset = icon_size * 0.5
	_fg_fx.position = Vector2.ZERO
	_fg_fx.size = icon_size


func _apply_shimmer_material() -> void:
	if _shared_shader == null:
		_shared_shader = Shader.new()
		_shared_shader.code = HOLO_SHADER_CODE
	if _shader_mat == null:
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = _shared_shader

	var shader_mode: int = 0
	var shader_speed: float = 2.0
	match _anim_style:
		"rainbow":
			shader_mode = 1
			shader_speed = 2.4
		"orbit":
			shader_mode = 2
			shader_speed = 2.1
		"flame":
			shader_mode = 3
			shader_speed = 2.6
		"flutter":
			shader_mode = 4
			shader_speed = 2.5
		"gold_aurora", "gold_celestial", "gold_sakura":
			shader_mode = 5
			shader_speed = 2.8
		_:
			shader_mode = 0
			shader_speed = 2.0

	_shader_mat.set_shader_parameter("mode", shader_mode)
	var base_strength: float = 0.62 if _is_gold else 0.48
	_shader_mat.set_shader_parameter("strength", 0.34 if _is_locked else base_strength)
	_shader_mat.set_shader_parameter("speed", shader_speed)
	_icon.material = _shader_mat


func _sync_motion_state() -> void:
	var show_anim: bool = _is_animated and _anim_active
	if _icon != null:
		if show_anim:
			_apply_shimmer_material()
		else:
			_icon.material = null

	var should_run: bool = show_anim and not GameState.reduce_motion
	set_process(should_run)
	if not should_run and _icon != null:
		_icon.position = Vector2.ZERO
		_icon.rotation = 0.0
		_icon.scale = Vector2.ONE
	if _bg_fx != null:
		_bg_fx.visible = show_anim
		_bg_fx.queue_redraw()
	if _fg_fx != null:
		_fg_fx.visible = show_anim
		_fg_fx.queue_redraw()


func _process(delta: float) -> void:
	if _icon == null:
		return
	_time += delta
	_icon.pivot_offset = _icon.size * 0.5
	var amp: float = 0.78 if _is_locked else 1.0

	match _anim_style:
		"comet":
			# Snappy diagonal comet swoop with crisp banking tilt
			var swoop: float = sin(_time * 3.4)
			_icon.position = Vector2(swoop * 5.0, -absf(swoop) * 4.5) * amp
			_icon.rotation = -0.14 + swoop * 0.18 * amp
			var s_c: float = 1.0 + sin(_time * 4.8) * 0.075 * amp
			_icon.scale = Vector2(s_c, s_c)
		"orbit":
			# Smooth zero-gravity bob + subtle planetary axis tilt
			_icon.position = Vector2(0.0, sin(_time * 2.2) * 3.8 * amp)
			_icon.rotation = sin(_time * 1.5) * 0.10 * amp
			var s_o: float = 1.0 + sin(_time * 2.6) * 0.045 * amp
			_icon.scale = Vector2(s_o, s_o)
		"flutter":
			# Authentic 3D-like wing-beat horizontal squeeze along figure-8 flight path
			_icon.position = Vector2(sin(_time * 2.6) * 5.5, sin(_time * 5.2) * 3.8) * amp
			_icon.rotation = sin(_time * 2.6) * 0.20 * amp
			var flap: float = 0.70 + 0.34 * absf(cos(_time * 8.2))
			_icon.scale = Vector2(flap, 1.02 + (1.0 - flap) * 0.24)
		"rainbow":
			# Playful perch hop + squash-and-stretch bounce
			var hop: float = absf(sin(_time * 3.5))
			_icon.position = Vector2(sin(_time * 1.75) * 3.0, -hop * 6.5) * amp
			_icon.rotation = sin(_time * 3.5) * 0.15 * amp
			_icon.scale = Vector2(1.0 + (1.0 - hop) * 0.09 * amp, 1.0 - (1.0 - hop) * 0.08 * amp)
		"flame":
			# Heroic solar soar + blazing pulse
			_icon.position = Vector2(cos(_time * 2.3) * 2.6, -2.5 + sin(_time * 3.8) * 5.0) * amp
			_icon.rotation = sin(_time * 2.3) * 0.11 * amp
			var blaze: float = 1.02 + sin(_time * 5.6) * 0.08 * amp
			_icon.scale = Vector2(blaze, blaze)
		"gold_aurora":
			# Regal floating levitation + radiant royal sway & golden heartbeat
			_icon.position = Vector2(sin(_time * 1.9) * 3.2, -3.0 + sin(_time * 3.2) * 5.2) * amp
			_icon.rotation = sin(_time * 1.9) * 0.13 * amp
			var g_au: float = 1.04 + sin(_time * 4.4) * 0.08 * amp
			_icon.scale = Vector2(g_au, g_au)
		"gold_celestial":
			# Dynamic celestial comet swirl + energetic star pulse
			_icon.position = Vector2(cos(_time * 2.8) * 5.0, sin(_time * 3.6) * 4.6) * amp
			_icon.rotation = -0.10 + sin(_time * 3.2) * 0.20 * amp
			var g_ce: float = 1.04 + sin(_time * 5.2) * 0.09 * amp
			_icon.scale = Vector2(g_ce, g_ce)
		"gold_sakura":
			# Graceful enchanted blossom breeze + rhythmic bloom breathe
			_icon.position = Vector2(sin(_time * 2.4) * 4.8, cos(_time * 3.0) * 4.0) * amp
			_icon.rotation = sin(_time * 2.0) * 0.18 * amp
			var g_sa: float = 1.03 + sin(_time * 3.8) * 0.08 * amp
			_icon.scale = Vector2(g_sa, 2.06 - g_sa)
		_:
			# "float" (Galaxy Dragon): majestic figure-8 hover + breath squash
			_icon.position = Vector2(sin(_time * 2.1) * 4.5, cos(_time * 3.1) * 4.0) * amp
			_icon.rotation = sin(_time * 2.1) * 0.12 * amp
			var br: float = 1.0 + sin(_time * 3.2) * 0.07 * amp
			_icon.scale = Vector2(br, 2.0 - br)

	if _bg_fx != null:
		_bg_fx.queue_redraw()
	if _fg_fx != null:
		_fg_fx.queue_redraw()


# ---------------------------------------------------------------- Background VFX (Behind Icon)

func _draw_bg_fx() -> void:
	if not (_is_animated and _anim_active):
		return
	var sz: Vector2 = _bg_fx.size
	var c: Vector2 = sz * 0.5
	var r: float = minf(sz.x, sz.y) * 0.5
	var alpha_m: float = 0.55 if _is_locked else 1.0

	match _anim_style:
		"comet":
			# Glowing curved tri-color plasma tail streaming down-left
			var tail_cols: Array[Color] = [
				Color(1.0, 0.42, 0.44, 0.55 * alpha_m),
				Color(1.0, 0.82, 0.28, 0.65 * alpha_m),
				Color(0.36, 0.84, 1.0, 0.52 * alpha_m),
			]
			for t_i: int in range(3):
				var pts: PackedVector2Array = PackedVector2Array()
				var spread: float = (float(t_i) - 1.0) * r * 0.22
				for s_i: int in range(10):
					var u: float = float(s_i) / 9.0
					var wave: float = sin(_time * 6.5 - u * 5.0 + float(t_i)) * r * 0.10 * u
					var pt: Vector2 = c + Vector2(-u * r * 1.15, u * r * 0.92) + Vector2(spread * (1.0 - u * 0.5) + wave, spread * 0.4 + wave)
					pts.append(pt)
				_bg_fx.draw_polyline(pts, tail_cols[t_i], maxf(2.0, r * 0.18 * (1.0 - float(t_i) * 0.12)), true)
		"orbit":
			# Soft cosmic aura + BACK half of tilted orbital ring + far-side moon
			_bg_fx.draw_circle(c, r * 1.08, Color(0.24, 0.72, 0.98, 0.16 * alpha_m))
			_draw_tilted_ring_half(_bg_fx, c, r * 1.18, r * 0.42, -0.36, true, Color(0.38, 0.88, 1.0, 0.52 * alpha_m))
			for m_i: int in range(2):
				var ang: float = _time * (2.2 if m_i == 0 else -1.55) + float(m_i) * PI
				if sin(ang) <= 0.0:
					var mp: Vector2 = c + Vector2(cos(ang) * r * 1.18, sin(ang) * r * 0.42).rotated(-0.36)
					var mcol: Color = Color(1.0, 0.84, 0.34, 0.9 * alpha_m) if m_i == 0 else Color(0.76, 0.52, 1.0, 0.88 * alpha_m)
					_bg_fx.draw_circle(mp, r * (0.16 if m_i == 0 else 0.12), mcol)
		"rainbow":
			# Rotating 8-beam rainbow prism sunburst behind Prism Owl
			var rays: int = 8
			for i: int in range(rays):
				var ang: float = _time * 0.9 + float(i) * (TAU / float(rays))
				var hue: float = fmod(float(i) / float(rays) + _time * 0.18, 1.0)
				var col: Color = Color.from_hsv(hue, 0.72, 1.0, 0.28 * alpha_m)
				var half_w: float = 0.20
				var p1: Vector2 = c + Vector2(cos(ang - half_w), sin(ang - half_w)) * r * 1.24
				var p2: Vector2 = c + Vector2(cos(ang + half_w), sin(ang + half_w)) * r * 1.24
				_bg_fx.draw_colored_polygon(PackedVector2Array([c, p1, p2]), col)
		"flame":
			# Flickering layered stylized flame petals behind Golden Phoenix
			_bg_fx.draw_circle(c, r * (1.05 + 0.08 * sin(_time * 6.0)), Color(1.0, 0.48, 0.18, 0.22 * alpha_m))
			for f_i: int in range(7):
				var base_ang: float = -PI * 0.5 + (float(f_i) - 3.0) * 0.42
				var flicker: float = 0.88 + 0.22 * sin(_time * 8.5 + float(f_i) * 1.7)
				var tip_len: float = r * (1.28 if f_i == 3 else 1.08) * flicker
				var tip: Vector2 = c + Vector2(cos(base_ang), sin(base_ang)) * tip_len
				var side_l: Vector2 = c + Vector2(cos(base_ang - 0.28), sin(base_ang - 0.28)) * r * 0.56
				var side_r: Vector2 = c + Vector2(cos(base_ang + 0.28), sin(base_ang + 0.28)) * r * 0.56
				var fcol: Color = Color(1.0, 0.36 + float(f_i % 3) * 0.18, 0.14, 0.48 * alpha_m)
				_bg_fx.draw_colored_polygon(PackedVector2Array([c, side_l, tip, side_r]), fcol)
		"flutter":
			# Soft pastel twin fairy halo
			var pulse: float = 0.94 + 0.10 * sin(_time * 4.5)
			_bg_fx.draw_circle(c + Vector2(-r * 0.22, 0.0), r * 0.82 * pulse, Color(1.0, 0.58, 0.78, 0.20 * alpha_m))
			_bg_fx.draw_circle(c + Vector2(r * 0.22, 0.0), r * 0.82 * pulse, Color(0.45, 0.95, 0.88, 0.20 * alpha_m))
		"gold_aurora":
			# Royal golden aura + twin undulating Northern Lights ribbon arcs
			_bg_fx.draw_circle(c, r * (1.16 + 0.10 * sin(_time * 3.6)), Color(1.0, 0.86, 0.28, 0.28 * alpha_m))
			for b_i: int in range(2):
				var pts: PackedVector2Array = PackedVector2Array()
				for s_i: int in range(16):
					var u: float = float(s_i) / 15.0
					var ang: float = lerpf(-PI * 0.92, -PI * 0.08, u)
					var rad: float = r * (1.06 + float(b_i) * 0.20 + 0.10 * sin(_time * 4.2 + u * 6.0 + float(b_i)))
					pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
				var bcol: Color = Color(0.32, 0.98, 0.82, 0.65 * alpha_m) if b_i == 0 else Color(0.74, 0.52, 1.0, 0.55 * alpha_m)
				_bg_fx.draw_polyline(pts, bcol, maxf(2.5, r * 0.16), true)
			_bg_fx.draw_arc(c, r * 1.18, _time * 1.2, _time * 1.2 + TAU, 36, Color(1.0, 0.88, 0.34, 0.52 * alpha_m), maxf(2.0, r * 0.07), true)
		"gold_celestial":
			# Rotating 12-beam golden celestial starburst + counter-rotating astrolabe rings
			_bg_fx.draw_circle(c, r * 1.16, Color(1.0, 0.82, 0.24, 0.26 * alpha_m))
			for i: int in range(12):
				var ang: float = _time * 1.15 + float(i) * (TAU / 12.0)
				var r_len: float = r * (1.34 if i % 2 == 0 else 1.06)
				var p1: Vector2 = c + Vector2(cos(ang - 0.11), sin(ang - 0.11)) * r_len
				var p2: Vector2 = c + Vector2(cos(ang + 0.11), sin(ang + 0.11)) * r_len
				var rcol: Color = Color(1.0, 0.90, 0.38, 0.36 * alpha_m) if i % 2 == 0 else Color(0.42, 0.90, 1.0, 0.28 * alpha_m)
				_bg_fx.draw_colored_polygon(PackedVector2Array([c, p1, p2]), rcol)
			_draw_tilted_ring_half(_bg_fx, c, r * 1.24, r * 0.44, -0.45, true, Color(1.0, 0.88, 0.32, 0.72 * alpha_m))
		"gold_sakura":
			# Warm golden-rose glow + spinning golden lotus halo ring
			var pulse_s: float = 1.0 + 0.10 * sin(_time * 3.8)
			_bg_fx.draw_circle(c, r * 1.16 * pulse_s, Color(1.0, 0.84, 0.34, 0.26 * alpha_m))
			_bg_fx.draw_circle(c, r * 0.92 * pulse_s, Color(1.0, 0.62, 0.78, 0.24 * alpha_m))
			for i: int in range(6):
				var ang: float = _time * 0.85 + float(i) * (TAU / 6.0)
				_bg_fx.draw_arc(c, r * 1.18, ang, ang + 0.65, 12, Color(1.0, 0.86, 0.32, 0.68 * alpha_m), maxf(2.2, r * 0.08), true)
		_:
			# "float" (Galaxy Dragon): Swirling cosmic nebula rings
			_bg_fx.draw_circle(c, r * 1.08, Color(0.22, 0.78, 0.88, 0.18 * alpha_m))
			for ring_i: int in range(2):
				var rot0: float = _time * (1.6 if ring_i == 0 else -1.2)
				var rad: float = r * (1.02 + float(ring_i) * 0.18)
				var col: Color = Color(0.42, 0.92, 0.85, 0.45 * alpha_m) if ring_i == 0 else Color(1.0, 0.82, 0.34, 0.40 * alpha_m)
				_bg_fx.draw_arc(c, rad, rot0, rot0 + PI * 1.15, 24, col, maxf(2.0, r * 0.08), true)


# ---------------------------------------------------------------- Foreground VFX (In Front of Icon)

func _draw_fg_fx() -> void:
	if not (_is_animated and _anim_active):
		return
	var sz: Vector2 = _fg_fx.size
	var c: Vector2 = sz * 0.5
	var r: float = minf(sz.x, sz.y) * 0.5
	var alpha_m: float = 0.65 if _is_locked else 1.0

	match _anim_style:
		"comet":
			# Shooting 4-point mini stars streaking off the comet
			for i: int in range(5):
				var phase: float = fmod(_time * 1.75 + float(i) * 0.20, 1.0)
				var p: Vector2 = c + Vector2(0.25 * r, -0.20 * r) + Vector2(-1.25 * r, 1.02 * r) * phase
				p += Vector2(sin(phase * 8.0 + float(i)) * r * 0.14, cos(phase * 6.0 + float(i)) * r * 0.10)
				var s_r: float = r * 0.20 * (1.0 - phase * 0.75)
				var col: Color = Color(1.0, 0.92, 0.42, (1.0 - phase) * alpha_m) if i % 2 == 0 else Color(1.0, 1.0, 1.0, (1.0 - phase) * alpha_m)
				_draw_star4(_fg_fx, p, s_r, col)
		"orbit":
			# FRONT half of tilted ring + near-side orbiting moons + twinkling stars
			_draw_tilted_ring_half(_fg_fx, c, r * 1.18, r * 0.42, -0.36, false, Color(1.0, 0.86, 0.40, 0.72 * alpha_m))
			for m_i: int in range(2):
				var ang: float = _time * (2.2 if m_i == 0 else -1.55) + float(m_i) * PI
				if sin(ang) > 0.0:
					var mp: Vector2 = c + Vector2(cos(ang) * r * 1.18, sin(ang) * r * 0.42).rotated(-0.36)
					var mcol: Color = Color(1.0, 0.86, 0.36, alpha_m) if m_i == 0 else Color(0.76, 0.52, 1.0, alpha_m)
					_fg_fx.draw_circle(mp, r * (0.20 if m_i == 0 else 0.15), mcol)
					_fg_fx.draw_circle(mp - Vector2(r * 0.04, r * 0.04), r * 0.06, Color(1.0, 1.0, 1.0, 0.85 * alpha_m))
			for s_i: int in range(3):
				var sa: float = _time * 0.9 + float(s_i) * 2.1
				var sp: Vector2 = c + Vector2(cos(sa) * r * 1.05, sin(sa) * r * 0.95)
				var tw: float = 0.4 + 0.6 * absf(sin(_time * 4.2 + float(s_i)))
				_draw_star4(_fg_fx, sp, r * 0.16 * tw, Color(0.65, 0.96, 1.0, tw * alpha_m))
		"flutter":
			# Drifting iridescent fairy-dust diamonds + glowing pastel bokeh bubbles
			var cols: Array[Color] = [
				Color(1.0, 0.62, 0.80), Color(0.48, 0.98, 0.88),
				Color(1.0, 0.90, 0.45), Color(0.80, 0.62, 1.0),
			]
			for i: int in range(6):
				var phase: float = fmod(_time * 0.95 + float(i) * 0.17, 1.0)
				var x_off: float = sin(_time * 3.0 + float(i) * 1.4) * r * 0.95
				var y_off: float = (0.55 - phase * 1.65) * r
				var a: float = sin(phase * PI) * alpha_m
				var col: Color = cols[i % cols.size()]
				col.a = a
				var pt: Vector2 = c + Vector2(x_off, y_off)
				if i % 2 == 0:
					_draw_diamond(_fg_fx, pt, r * 0.14 * (0.5 + 0.5 * a), col)
				else:
					_fg_fx.draw_circle(pt, r * 0.09 * (0.5 + 0.5 * a), col)
		"rainbow":
			# Orbiting multi-colored prism crystal diamonds
			for i: int in range(5):
				var ang: float = _time * 2.0 + float(i) * (TAU / 5.0)
				var pt: Vector2 = c + Vector2(cos(ang) * r * 1.08, sin(ang) * r * 0.98)
				var hue: float = fmod(float(i) / 5.0 + _time * 0.35, 1.0)
				var tw: float = 0.55 + 0.45 * absf(sin(_time * 4.4 + float(i)))
				_draw_diamond(_fg_fx, pt, r * 0.18 * tw, Color.from_hsv(hue, 0.78, 1.0, tw * alpha_m))
		"flame":
			# Rising blazing embers & radiant golden sparkles
			for i: int in range(6):
				var phase: float = fmod(_time * 1.45 + float(i) * 0.165, 1.0)
				var x_off: float = (float(i % 5) - 2.0) * r * 0.34 + sin(_time * 5.2 + float(i)) * r * 0.14
				var y_off: float = (0.65 - phase * 1.85) * r
				var a: float = sin(phase * PI) * alpha_m
				var col: Color = Color(1.0, 0.48 + phase * 0.42, 0.18, a)
				_fg_fx.draw_circle(c + Vector2(x_off, y_off), r * 0.10 * (1.0 - phase * 0.5), col)
				if i % 2 == 0:
					_draw_star4(_fg_fx, c + Vector2(x_off, y_off), r * 0.15 * a, Color(1.0, 0.95, 0.65, a))
		"gold_aurora":
			# Orbiting golden diamonds + rising aurora starlight sparks
			for i: int in range(6):
				var ang: float = _time * 1.8 + float(i) * (TAU / 6.0)
				var pt: Vector2 = c + Vector2(cos(ang) * r * 1.14, sin(ang) * r * 1.02)
				var tw: float = 0.55 + 0.45 * absf(sin(_time * 4.5 + float(i)))
				var col: Color = Color(1.0, 0.92, 0.42, tw * alpha_m) if i % 2 == 0 else Color(0.45, 0.98, 0.88, tw * alpha_m)
				if i % 2 == 0:
					_draw_star4(_fg_fx, pt, r * 0.22 * tw, col)
				else:
					_draw_diamond(_fg_fx, pt, r * 0.17 * tw, col)
		"gold_celestial":
			# Front golden astrolabe ring + fast shooting gold star streaks + orbiting diamond moons
			_draw_tilted_ring_half(_fg_fx, c, r * 1.24, r * 0.44, -0.45, false, Color(1.0, 0.94, 0.55, 0.86 * alpha_m))
			for i: int in range(6):
				var phase: float = fmod(_time * 1.9 + float(i) * 0.165, 1.0)
				var p: Vector2 = c + Vector2(0.42 * r, -0.35 * r) + Vector2(-1.45 * r, 1.20 * r) * phase
				var a: float = sin(phase * PI) * alpha_m
				var col: Color = Color(1.0, 0.94, 0.46, a) if i % 2 == 0 else Color(0.54, 0.95, 1.0, a)
				_draw_star4(_fg_fx, p, r * 0.22 * (1.0 - phase * 0.45), col)
		"gold_sakura":
			# Swirling gilded blossom petals + radiant golden pollen stars
			for i: int in range(7):
				var ang: float = _time * 1.65 + float(i) * (TAU / 7.0)
				var rad: float = r * (0.98 + 0.22 * sin(_time * 3.0 + float(i)))
				var pt: Vector2 = c + Vector2(cos(ang) * rad, sin(ang) * rad)
				var tw: float = 0.60 + 0.40 * absf(sin(_time * 3.8 + float(i)))
				if i % 2 == 0:
					var pcol: Color = Color(1.0, 0.82, 0.34, tw * alpha_m) if i % 4 == 0 else Color(1.0, 0.68, 0.82, tw * alpha_m)
					_draw_diamond(_fg_fx, pt, r * 0.20 * tw, pcol)
				else:
					_draw_star4(_fg_fx, pt, r * 0.19 * tw, Color(1.0, 0.96, 0.68, tw * alpha_m))
		_:
			# "float" (Galaxy Dragon): Rising golden-cyan magic sparks
			for i: int in range(5):
				var phase: float = fmod(_time * 1.15 + float(i) * 0.20, 1.0)
				var ang: float = _time * 1.5 + float(i) * 1.3
				var pt: Vector2 = c + Vector2(cos(ang) * r * 0.85, (0.55 - phase * 1.6) * r)
				var a: float = sin(phase * PI) * alpha_m
				var col: Color = Color(1.0, 0.86, 0.35, a) if i % 2 == 0 else Color(0.45, 0.95, 0.90, a)
				_draw_star4(_fg_fx, pt, r * 0.18 * (0.4 + 0.6 * a), col)


func _draw_tilted_ring_half(canvas: Control, c: Vector2, rx: float, ry: float, tilt: float, is_back: bool, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var start_a: float = PI if is_back else 0.0
	var end_a: float = TAU if is_back else PI
	var steps: int = 20
	for i: int in range(steps + 1):
		var a: float = lerpf(start_a, end_a, float(i) / float(steps))
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(tilt))
	canvas.draw_polyline(pts, col, maxf(2.0, rx * 0.08), true)


func _draw_star4(canvas: Control, center: Vector2, radius: float, col: Color) -> void:
	if radius <= 0.5:
		return
	var inner: float = radius * 0.32
	var pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(inner, -inner),
		center + Vector2(radius, 0.0),
		center + Vector2(inner, inner),
		center + Vector2(0.0, radius),
		center + Vector2(-inner, inner),
		center + Vector2(-radius, 0.0),
		center + Vector2(-inner, -inner),
	])
	canvas.draw_colored_polygon(pts, col)


func _draw_diamond(canvas: Control, center: Vector2, radius: float, col: Color) -> void:
	if radius <= 0.5:
		return
	var pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius * 0.72, 0.0),
		center + Vector2(0.0, radius),
		center + Vector2(-radius * 0.72, 0.0),
	])
	canvas.draw_colored_polygon(pts, col)
