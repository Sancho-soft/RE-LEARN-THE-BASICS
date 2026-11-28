# res://scenes/components/celebration_fx.gd
# Shared visual celebration helpers (ring pulses, star sparkles, floating badges, confetti).
class_name CelebrationFX
extends RefCounted

const SPARKLE_TEX: Texture2D = preload("res://assets/art/sparkle.svg")
const CONFETTI_COLORS: Array[Color] = [
	Color(1.0, 0.42, 0.46, 1.0),
	Color(1.0, 0.84, 0.34, 1.0),
	Color(0.40, 0.84, 0.50, 1.0),
	Color(0.16, 0.68, 0.86, 1.0),
	Color(0.64, 0.38, 0.96, 1.0),
	Color(1.0, 0.62, 0.80, 1.0),
]


static func spawn_ring_burst(host: Control, center: Vector2, ring_color: Color = Color(1.0, 0.84, 0.35, 0.85), max_radius: float = 82.0) -> void:
	if host == null or GameState.reduce_motion:
		return
	var ring: Panel = Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sz: float = max_radius * 2.0
	ring.size = Vector2(sz, sz)
	ring.pivot_offset = Vector2(max_radius, max_radius)
	ring.global_position = center - Vector2(max_radius, max_radius)
	ring.scale = Vector2(0.15, 0.15)
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	st.border_width_left = 5
	st.border_width_top = 5
	st.border_width_right = 5
	st.border_width_bottom = 5
	st.border_color = ring_color
	st.corner_radius_top_left = 999
	st.corner_radius_top_right = 999
	st.corner_radius_bottom_right = 999
	st.corner_radius_bottom_left = 999
	ring.add_theme_stylebox_override("panel", st)
	host.add_child(ring)

	var tw: Tween = host.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, 0.42).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(ring.queue_free)


static func spawn_sparkles(host: Control, center: Vector2) -> void:
	if host == null or GameState.reduce_motion:
		return
	spawn_ring_burst(host, center, Color(1.0, 0.86, 0.38, 0.72), 72.0)

	var offsets: Array[Vector2] = [
		Vector2(-108, -32),
		Vector2(-58, -82),
		Vector2(0, -96),
		Vector2(58, -80),
		Vector2(108, -30),
		Vector2(-75, 22),
		Vector2(75, 22),
	]
	for i: int in offsets.size():
		var spr: TextureRect = TextureRect.new()
		spr.texture = SPARKLE_TEX
		var sz: float = randf_range(26.0, 40.0)
		spr.custom_minimum_size = Vector2(sz, sz)
		spr.size = Vector2(sz, sz)
		spr.pivot_offset = Vector2(sz, sz) * 0.5
		spr.self_modulate = CONFETTI_COLORS[i % CONFETTI_COLORS.size()] if i % 2 == 1 else Color.WHITE
		spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spr.global_position = center - Vector2(sz, sz) * 0.5
		spr.scale = Vector2.ZERO
		host.add_child(spr)

		var target_pos: Vector2 = spr.global_position + offsets[i]
		var delay: float = float(i) * 0.025
		var tween: Tween = host.create_tween().set_parallel(true)
		tween.tween_property(spr, "global_position", target_pos, 0.52).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spr, "scale", Vector2.ONE, 0.20).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(spr, "rotation", randf_range(-1.4, 1.4), 0.52).set_delay(delay)
		tween.tween_property(spr, "modulate:a", 0.0, 0.25).set_delay(delay + 0.32)
		tween.chain().tween_callback(spr.queue_free)


static func spawn_floating_text(host: Control, origin: Vector2, text_str: String, text_color: Color = Color(1.0, 0.86, 0.28, 1.0)) -> void:
	if host == null or GameState.reduce_motion:
		return
	var badge: Label = Label.new()
	badge.text = text_str
	badge.add_theme_font_size_override("font_size", 29)
	badge.add_theme_color_override("font_color", text_color)
	badge.add_theme_color_override("font_outline_color", Color(0.1843, 0.2824, 0.3451, 1.0))
	badge.add_theme_constant_override("outline_size", 6)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.global_position = origin - Vector2(72.0, 14.0)
	badge.pivot_offset = Vector2(72.0, 16.0)
	badge.scale = Vector2(0.5, 0.5)
	host.add_child(badge)

	var tween: Tween = host.create_tween().set_parallel(true)
	tween.tween_property(badge, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(badge, "global_position:y", badge.global_position.y - 58.0, 0.82).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(badge, "modulate:a", 0.0, 0.30).set_delay(0.52)
	tween.chain().tween_callback(badge.queue_free)


static func spawn_confetti_burst(host: Control, origin: Vector2, count: int = 24) -> void:
	if host == null or GameState.reduce_motion:
		return
	spawn_ring_burst(host, origin, Color(0.64, 0.38, 0.96, 0.65), 110.0)

	for i: int in count:
		var use_star: bool = (i % 5 == 0)
		var piece: Control
		if use_star:
			var star: TextureRect = TextureRect.new()
			star.texture = SPARKLE_TEX
			var sz: float = randf_range(16.0, 24.0)
			star.size = Vector2(sz, sz)
			star.pivot_offset = Vector2(sz, sz) * 0.5
			star.self_modulate = CONFETTI_COLORS[i % CONFETTI_COLORS.size()]
			piece = star
		else:
			var rect: Panel = Panel.new()
			var w: float = randf_range(9.0, 15.0)
			var h: float = randf_range(6.0, 13.0)
			rect.size = Vector2(w, h)
			rect.pivot_offset = Vector2(w, h) * 0.5
			var st: StyleBoxFlat = StyleBoxFlat.new()
			st.bg_color = CONFETTI_COLORS[i % CONFETTI_COLORS.size()]
			var rad: int = 999 if (i % 3 == 0) else 3
			st.corner_radius_top_left = rad
			st.corner_radius_top_right = rad
			st.corner_radius_bottom_right = rad
			st.corner_radius_bottom_left = rad
			rect.add_theme_stylebox_override("panel", st)
			piece = rect

		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		piece.global_position = origin - piece.pivot_offset
		host.add_child(piece)

		var angle: float = randf_range(-PI * 0.94, -PI * 0.06)
		var dist: float = randf_range(95.0, 260.0)
		var apex: Vector2 = piece.global_position + Vector2(cos(angle) * dist, sin(angle) * dist)
		var fall_y: float = apex.y + randf_range(130.0, 240.0)
		var dur: float = randf_range(0.80, 1.25)

		var tween: Tween = host.create_tween().set_parallel(true)
		tween.tween_property(piece, "global_position:x", apex.x + randf_range(-38.0, 38.0), dur).set_ease(Tween.EASE_OUT)
		tween.tween_property(piece, "global_position:y", apex.y, dur * 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(piece, "global_position:y", fall_y, dur * 0.58).set_delay(dur * 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(piece, "rotation", randf_range(-6.5, 6.5), dur)
		tween.tween_property(piece, "modulate:a", 0.0, 0.32).set_delay(dur - 0.32)
		tween.chain().tween_callback(piece.queue_free)
