# res://scenes/components/menu_gold_fx.gd
# Full-screen live Main Menu atmospheric VFX layer unlocked by equipping Gold Premium stickers.
# Supports three bespoke themes: "aurora" (Aurora Crown), "meteor" (Starfall Comet), "blossom" (Golden Blossom).
class_name MenuGoldFX
extends Control

var _theme_id: String = ""
var _is_foreground: bool = false
var _time: float = 0.0
var _particles: Array[Dictionary] = []
var _comets: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	resized.connect(queue_redraw)
	GameState.settings_changed.connect(_sync_motion)


func setup_theme(theme_id: String, foreground_layer: bool = false) -> void:
	_theme_id = theme_id
	_is_foreground = foreground_layer
	visible = not _theme_id.is_empty()
	_particles.clear()
	_comets.clear()
	if not visible:
		set_process(false)
		queue_redraw()
		return
	_seed_elements()
	_sync_motion()
	queue_redraw()


func _sync_motion() -> void:
	var active: bool = visible and not _theme_id.is_empty() and not GameState.reduce_motion
	set_process(active)
	queue_redraw()


func _seed_elements() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(_theme_id + ("_fg" if _is_foreground else "_bg"))

	match _theme_id:
		"aurora":
			var count: int = 18 if _is_foreground else 46
			for _i: int in range(count):
				_particles.append({
					"nx": rng.randf(),
					"ny": rng.randf(),
					"r": rng.randf_range(2.2, 5.8 if _is_foreground else 4.2),
					"vx": rng.randf_range(-0.012, 0.018),
					"vy": rng.randf_range(-0.045, -0.015),
					"phase": rng.randf_range(0.0, TAU),
					"kind": rng.randi_range(0, 2),
				})
		"meteor":
			var star_count: int = 24 if _is_foreground else 68
			for _i: int in range(star_count):
				_particles.append({
					"nx": rng.randf(),
					"ny": rng.randf(),
					"r": rng.randf_range(2.2, 6.2),
					"vx": rng.randf_range(-0.008, 0.008),
					"vy": rng.randf_range(-0.025, 0.010),
					"phase": rng.randf_range(0.0, TAU),
					"kind": rng.randi_range(0, 2),
				})
			if not _is_foreground:
				for i: int in range(11):
					_comets.append({
						"period": rng.randf_range(2.0, 3.6),
						"offset": float(i) * 0.34 + rng.randf_range(0.0, 0.25),
						"start_x": rng.randf_range(0.16, 1.08),
						"start_y": rng.randf_range(-0.06, 0.42),
						"dx": rng.randf_range(-0.48, -0.28),
						"dy": rng.randf_range(0.28, 0.46),
						"scale": rng.randf_range(0.85, 1.45),
						"hue": i % 3,
					})
		"blossom":
			var petal_count: int = 28 if _is_foreground else 48
			for _i: int in range(petal_count):
				_particles.append({
					"nx": rng.randf(),
					"ny": rng.randf(),
					"r": rng.randf_range(7.0, 14.0 if _is_foreground else 11.5),
					"vx": rng.randf_range(0.036, 0.082),
					"vy": rng.randf_range(0.045, 0.095),
					"rot": rng.randf_range(0.0, TAU),
					"vrot": rng.randf_range(-2.6, 2.6),
					"phase": rng.randf_range(0.0, TAU),
					"kind": rng.randi_range(0, 3),
				})
		"christmas":
			var snow_count: int = 38 if _is_foreground else 62
			for _i: int in range(snow_count):
				_particles.append({
					"nx": rng.randf(),
					"ny": rng.randf(),
					"r": rng.randf_range(3.2, 8.2 if _is_foreground else 5.8),
					"vx": rng.randf_range(-0.018, 0.028),
					"vy": rng.randf_range(0.045, 0.115 if _is_foreground else 0.085),
					"rot": rng.randf_range(0.0, TAU),
					"vrot": rng.randf_range(-1.4, 1.4),
					"phase": rng.randf_range(0.0, TAU),
					"kind": rng.randi_range(0, 2),
				})


func _process(delta: float) -> void:
	_time += delta
	for p: Dictionary in _particles:
		p["nx"] = fposmod(float(p["nx"]) + float(p["vx"]) * delta + sin(_time * 1.4 + float(p["phase"])) * 0.008 * delta, 1.0)
		p["ny"] = fposmod(float(p["ny"]) + float(p["vy"]) * delta, 1.0)
		if p.has("rot"):
			p["rot"] = float(p["rot"]) + float(p["vrot"]) * delta
	queue_redraw()


func _draw() -> void:
	if _theme_id.is_empty():
		return
	var sz: Vector2 = size
	if sz.x < 10.0 or sz.y < 10.0:
		sz = get_viewport_rect().size
	if sz.x < 10.0 or sz.y < 10.0:
		return

	match _theme_id:
		"aurora":
			if not _is_foreground:
				_draw_aurora_bg(sz)
			_draw_aurora_motes(sz)
		"meteor":
			if not _is_foreground:
				_draw_meteor_bg(sz)
			_draw_meteor_sparkles(sz)
		"blossom":
			if not _is_foreground:
				_draw_blossom_bg(sz)
			_draw_blossom_petals(sz)
		"christmas":
			if not _is_foreground:
				_draw_christmas_bg(sz)
			_draw_christmas_snow(sz)


func _draw_vertical_gradient(sz: Vector2, top_col: Color, mid_col: Color, bot_col: Color) -> void:
	var mid_y: float = sz.y * 0.55
	var top_pts: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(sz.x, 0.0), Vector2(sz.x, mid_y), Vector2(0.0, mid_y)
	])
	draw_polygon(top_pts, PackedColorArray([top_col, top_col, mid_col, mid_col]))
	var bot_pts: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, mid_y), Vector2(sz.x, mid_y), Vector2(sz.x, sz.y), Vector2(0.0, sz.y)
	])
	draw_polygon(bot_pts, PackedColorArray([mid_col, mid_col, bot_col, bot_col]))


func _draw_aurora_bg(sz: Vector2) -> void:
	# Deep Polar Night to Aurora Teal horizon gradient
	_draw_vertical_gradient(
		sz,
		Color(0.04, 0.07, 0.18, 1.0),
		Color(0.08, 0.20, 0.34, 1.0),
		Color(0.14, 0.38, 0.46, 1.0)
	)

	# Luminous Golden Crescent Moon in upper-right sky
	var moon_c: Vector2 = Vector2(sz.x - 116.0, 108.0)
	var moon_pulse: float = 1.0 + 0.05 * sin(_time * 1.8)
	draw_circle(moon_c, 86.0 * moon_pulse, Color(0.45, 0.95, 0.88, 0.12))
	draw_circle(moon_c, 62.0 * moon_pulse, Color(1.0, 0.92, 0.56, 0.20))
	draw_circle(moon_c, 42.0, Color(1.0, 0.95, 0.72, 0.98))
	draw_circle(moon_c + Vector2(15.0, -9.0), 34.0, Color(0.05, 0.10, 0.22, 1.0))

	# 3 undulating silky Northern Lights curtains with smooth vertical alpha fade (convex strips)
	var bands: Array[Dictionary] = [
		{"y": 0.10, "amp": 38.0, "freq": 2.2, "spd": 0.95, "h": 185.0, "col": Color(0.22, 0.98, 0.78, 0.52)},
		{"y": 0.21, "amp": 46.0, "freq": 1.8, "spd": -0.80, "h": 195.0, "col": Color(1.0, 0.86, 0.34, 0.42)},
		{"y": 0.32, "amp": 32.0, "freq": 2.6, "spd": 1.20, "h": 165.0, "col": Color(0.68, 0.48, 1.0, 0.44)},
	]
	var steps: int = 36
	for b: Dictionary in bands:
		var top_pts: PackedVector2Array = PackedVector2Array()
		var bot_pts: PackedVector2Array = PackedVector2Array()
		var base_y: float = sz.y * float(b["y"])
		var amp: float = float(b["amp"])
		var freq: float = float(b["freq"])
		var spd: float = float(b["spd"])
		var bh: float = float(b["h"])
		var col: Color = b["col"]
		var col_fade: Color = Color(col.r, col.g, col.b, 0.0)
		for i: int in range(steps + 1):
			var u: float = float(i) / float(steps)
			var x: float = u * sz.x
			var wave: float = sin(u * TAU * freq + _time * spd) * amp + cos(u * TAU * 0.9 - _time * spd * 0.7) * (amp * 0.45)
			var y: float = base_y + wave
			top_pts.append(Vector2(x, y))
			bot_pts.append(Vector2(x, y + bh * (0.72 + 0.28 * sin(u * PI))))
		for i: int in range(steps):
			var quad: PackedVector2Array = PackedVector2Array([
				top_pts[i], top_pts[i + 1], bot_pts[i + 1], bot_pts[i]
			])
			draw_polygon(quad, PackedColorArray([col, col, col_fade, col_fade]))
		var rim: Color = col
		rim.a = minf(0.92, col.a * 1.8)
		draw_polyline(top_pts, rim, 4.5, true)

	# Warm golden crown aura behind left/right cards
	var glow_p: float = 0.92 + 0.08 * sin(_time * 2.1)
	draw_circle(Vector2(sz.x * 0.26, sz.y * 0.56), 210.0 * glow_p, Color(1.0, 0.88, 0.42, 0.12))
	draw_circle(Vector2(sz.x * 0.70, sz.y * 0.52), 230.0 * glow_p, Color(0.42, 0.94, 0.88, 0.10))


func _draw_aurora_motes(sz: Vector2) -> void:
	var cols: Array[Color] = [
		Color(1.0, 0.90, 0.42),
		Color(0.45, 0.98, 0.86),
		Color(0.84, 0.68, 1.0),
	]
	for p: Dictionary in _particles:
		var pos: Vector2 = Vector2(float(p["nx"]) * sz.x, float(p["ny"]) * sz.y)
		var tw: float = 0.45 + 0.55 * absf(sin(_time * 2.6 + float(p["phase"])))
		var col: Color = cols[int(p["kind"]) % cols.size()]
		col.a = (0.76 if _is_foreground else 0.72) * tw
		var r: float = float(p["r"]) * (0.75 + 0.35 * tw)
		if int(p["kind"]) == 0:
			_draw_star4(pos, r * 1.9, col)
		else:
			draw_circle(pos, r, col)


func _draw_meteor_bg(sz: Vector2) -> void:
	# Deep Cosmic Space Violet to Warm Nebula Magenta-Gold horizon gradient
	_draw_vertical_gradient(
		sz,
		Color(0.06, 0.04, 0.17, 1.0),
		Color(0.16, 0.10, 0.34, 1.0),
		Color(0.36, 0.20, 0.46, 1.0)
	)

	# Glowing cosmic nebula clouds
	draw_circle(Vector2(sz.x * 0.22, sz.y * 0.24), sz.x * 0.26, Color(0.58, 0.32, 0.92, 0.16))
	draw_circle(Vector2(sz.x * 0.72, sz.y * 0.30), sz.x * 0.28, Color(0.24, 0.72, 0.98, 0.12))
	draw_circle(Vector2(sz.x * 0.50, sz.y * 0.78), sz.x * 0.38, Color(1.0, 0.72, 0.36, 0.14))

	# Golden Ringed Celestial Planet in upper-right sky
	var orb_c: Vector2 = Vector2(sz.x - 118.0, 110.0)
	var orb_p: float = 1.0 + 0.04 * sin(_time * 2.0)
	draw_circle(orb_c, 74.0 * orb_p, Color(1.0, 0.82, 0.32, 0.16))
	draw_circle(orb_c, 36.0, Color(1.0, 0.84, 0.34, 0.96))
	draw_circle(orb_c + Vector2(-9.0, -9.0), 12.0, Color(1.0, 0.98, 0.84, 0.80))
	var ring_pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(37):
		var a: float = float(i) / 36.0 * TAU
		ring_pts.append(orb_c + Vector2(cos(a) * 66.0, sin(a) * 18.0).rotated(-0.34))
	draw_polyline(ring_pts, Color(1.0, 0.92, 0.58, 0.85), 4.5, true)

	# Sweeping golden shooting comets across the sky
	for cm: Dictionary in _comets:
		var period: float = float(cm["period"])
		var u: float = fmod(_time + float(cm["offset"]), period) / period
		if u > 0.78:
			continue
		var t: float = u / 0.78
		var ease_t: float = 1.0 - pow(1.0 - t, 1.8)
		var head: Vector2 = Vector2(
			(float(cm["start_x"]) + float(cm["dx"]) * ease_t) * sz.x,
			(float(cm["start_y"]) + float(cm["dy"]) * ease_t) * sz.y
		)
		var dir: Vector2 = Vector2(float(cm["dx"]) * sz.x, float(cm["dy"]) * sz.y).normalized()
		var tail_len: float = 210.0 * float(cm["scale"]) * sin(t * PI)
		var fade: float = sin(t * PI)
		var tail_end: Vector2 = head - dir * tail_len
		var mid_pt: Vector2 = head - dir * (tail_len * 0.45)

		var outer_col: Color = Color(1.0, 0.80, 0.24, 0.82 * fade)
		if int(cm["hue"]) == 2:
			outer_col = Color(0.48, 0.92, 1.0, 0.78 * fade)
		draw_line(tail_end, head, outer_col, 7.5 * float(cm["scale"]), true)
		draw_line(mid_pt, head, Color(1.0, 0.99, 0.86, 0.96 * fade), 3.4 * float(cm["scale"]), true)
		_draw_star4(head, 15.0 * float(cm["scale"]) * fade, Color(1.0, 0.96, 0.72, 1.0 * fade))
		draw_circle(head, 5.0 * float(cm["scale"]) * fade, Color(1.0, 1.0, 1.0, fade))


func _draw_meteor_sparkles(sz: Vector2) -> void:
	for p: Dictionary in _particles:
		var pos: Vector2 = Vector2(float(p["nx"]) * sz.x, float(p["ny"]) * sz.y)
		var tw: float = 0.35 + 0.65 * absf(sin(_time * 3.2 + float(p["phase"])))
		var col: Color = Color(1.0, 0.90, 0.45, (0.82 if _is_foreground else 0.76) * tw)
		if int(p["kind"]) == 2:
			col = Color(0.58, 0.94, 1.0, (0.76 if _is_foreground else 0.70) * tw)
		var r: float = float(p["r"]) * (0.7 + 0.5 * tw)
		if int(p["kind"]) != 1:
			_draw_star4(pos, r * 2.0, col)
		else:
			draw_circle(pos, r * 0.7, col)


func _draw_blossom_bg(sz: Vector2) -> void:
	# Golden-Hour Sakura Sunset sky gradient (warm apricot -> blush pink -> glowing gold horizon)
	_draw_vertical_gradient(
		sz,
		Color(0.96, 0.62, 0.66, 1.0),
		Color(1.0, 0.78, 0.68, 1.0),
		Color(1.0, 0.91, 0.66, 1.0)
	)

	# Warm golden-hour diagonal sunbeams streaming from top-right sun
	var beam_alpha: float = 0.14 + 0.04 * sin(_time * 1.6)
	for i: int in range(4):
		var x0: float = sz.x * (0.12 + float(i) * 0.24) + sin(_time * 0.6 + float(i)) * 22.0
		var w: float = 115.0 + float(i % 2) * 48.0
		var poly: PackedVector2Array = PackedVector2Array([
			Vector2(x0, 0.0),
			Vector2(x0 + w, 0.0),
			Vector2(x0 + w - sz.y * 0.38, sz.y),
			Vector2(x0 - sz.y * 0.38, sz.y),
		])
		draw_colored_polygon(poly, Color(1.0, 0.94, 0.68, beam_alpha))

	# Warm radiant sunset sun halo behind top-right Sun
	draw_circle(Vector2(sz.x - 116.0, 108.0), 210.0, Color(1.0, 0.90, 0.52, 0.24))
	draw_circle(Vector2(sz.x * 0.14, sz.y * 0.82), 240.0, Color(1.0, 0.72, 0.82, 0.18))


func _draw_blossom_petals(sz: Vector2) -> void:
	var cols: Array[Color] = [
		Color(1.0, 0.84, 0.36),
		Color(1.0, 0.72, 0.84),
		Color(1.0, 0.94, 0.62),
		Color(1.0, 0.64, 0.78),
	]
	for p: Dictionary in _particles:
		var pos: Vector2 = Vector2(float(p["nx"]) * sz.x, float(p["ny"]) * sz.y)
		var kind: int = int(p["kind"])
		var r: float = float(p["r"])
		var col: Color = cols[kind % cols.size()]
		col.a = 0.78 if _is_foreground else 0.58
		if kind == 2:
			# Floating golden pollen firefly
			var tw: float = 0.5 + 0.5 * sin(_time * 3.8 + float(p["phase"]))
			col.a *= tw
			draw_circle(pos, r * 0.42, col)
			_draw_star4(pos, r * 0.95 * tw, Color(1.0, 0.97, 0.76, col.a))
		else:
			# Tumbling stylized sakura petal (rotated diamond-leaf polygon)
			var rot: float = float(p["rot"])
			var flutter: float = 0.55 + 0.45 * absf(cos(_time * 2.8 + float(p["phase"])))
			var local_pts: Array[Vector2] = [
				Vector2(-r, 0.0),
				Vector2(-r * 0.15, -r * 0.55 * flutter),
				Vector2(r * 0.95, -r * 0.18 * flutter),
				Vector2(r * 0.62, 0.0),
				Vector2(r * 0.95, r * 0.18 * flutter),
				Vector2(-r * 0.15, r * 0.55 * flutter),
			]
			var poly: PackedVector2Array = PackedVector2Array()
			for lp: Vector2 in local_pts:
				poly.append(pos + lp.rotated(rot))
			draw_colored_polygon(poly, col)
			draw_circle(pos, r * 0.16, Color(1.0, 0.97, 0.85, col.a * 0.8))


func _draw_christmas_bg(sz: Vector2) -> void:
	# Cozy Festive Winter Night gradient (deep holiday navy -> icy pine blue -> snowy twilight)
	_draw_vertical_gradient(
		sz,
		Color(0.06, 0.12, 0.26, 1.0),
		Color(0.11, 0.25, 0.42, 1.0),
		Color(0.24, 0.44, 0.58, 1.0)
	)

	# Glowing Christmas North Star & Snowy Moon in upper-right sky
	var star_c: Vector2 = Vector2(sz.x - 116.0, 108.0)
	var pulse: float = 1.0 + 0.07 * sin(_time * 2.2)
	draw_circle(star_c, 92.0 * pulse, Color(1.0, 0.92, 0.58, 0.13))
	draw_circle(star_c, 52.0 * pulse, Color(1.0, 0.96, 0.76, 0.24))
	_draw_star4(star_c, 42.0 * pulse, Color(1.0, 0.95, 0.72, 0.96))
	_draw_star4(star_c, 22.0, Color(1.0, 1.0, 1.0, 0.98))

	# Snow-dusted Pine Trees planted solidly into the snowy winter hills in visible menu framing spots!
	var pine_specs: Array[Dictionary] = [
		{"x": 0.045, "h": 116.0, "y_off": 0.0},
		{"x": 0.115, "h": 92.0, "y_off": 8.0},
		{"x": 0.475, "h": 106.0, "y_off": 4.0},
		{"x": 0.895, "h": 96.0, "y_off": 6.0},
		{"x": 0.958, "h": 122.0, "y_off": -2.0},
	]
	for idx: int in pine_specs.size():
		var spec: Dictionary = pine_specs[idx]
		var px: float = sz.x * float(spec["x"])
		var base_y: float = sz.y - 120.0 + float(spec["y_off"])
		var ph: float = float(spec["h"])
		var pw: float = ph * 0.46
		# Cozy wooden tree trunk anchored deep behind the snow hills so it never floats!
		var trunk_w: float = maxf(11.0, pw * 0.28)
		var trunk_h: float = 110.0
		draw_rect(Rect2(px - trunk_w * 0.5, base_y - 6.0, trunk_w, trunk_h), Color(0.38, 0.22, 0.12, 1.0))
		draw_rect(Rect2(px - trunk_w * 0.16, base_y - 4.0, trunk_w * 0.26, trunk_h), Color(0.52, 0.33, 0.20, 1.0))
		var tree_col: Color = Color(0.08, 0.32, 0.28, 1.0)
		var tree_shade: Color = Color(0.11, 0.39, 0.34, 1.0)
		# 3 opaque layered pine tiers with crisp snow caps
		for tier: int in range(3):
			var ty: float = base_y - ph * (0.28 * float(tier))
			var tw: float = pw * (1.0 - 0.24 * float(tier))
			var th: float = ph * 0.48
			var tri: PackedVector2Array = PackedVector2Array([
				Vector2(px, ty - th),
				Vector2(px - tw, ty),
				Vector2(px + tw, ty),
			])
			draw_colored_polygon(tri, tree_shade if tier == 2 else tree_col)
			if tier == 2:
				# Bright snow cap on the top peak
				var snow_top: PackedVector2Array = PackedVector2Array([
					Vector2(px, ty - th),
					Vector2(px - tw * 0.44, ty - th * 0.54),
					Vector2(px, ty - th * 0.62),
					Vector2(px + tw * 0.44, ty - th * 0.54),
				])
				draw_colored_polygon(snow_top, Color(0.95, 0.98, 1.0, 0.96))
			else:
				# Crisp snow frosting along the outer branch tips of lower tiers
				draw_line(Vector2(px - tw * 0.96, ty - 2.0), Vector2(px - tw * 0.50, ty - th * 0.44), Color(0.94, 0.98, 1.0, 0.88), 4.0, true)
				draw_line(Vector2(px + tw * 0.96, ty - 2.0), Vector2(px + tw * 0.50, ty - th * 0.44), Color(0.94, 0.98, 1.0, 0.88), 4.0, true)
		# Mini golden star topper on each pine
		var top_y: float = base_y - ph * 0.56 - ph * 0.48
		_draw_star4(Vector2(px, top_y), 7.0, Color(1.0, 0.90, 0.36, 0.96))
		# Tiny twinkling holiday fairy lights on each pine
		var bulb_cols: Array[Color] = [
			Color(1.0, 0.36, 0.36), Color(1.0, 0.86, 0.32),
			Color(0.36, 0.92, 0.56), Color(0.45, 0.86, 1.0),
		]
		for b: int in range(3):
			var bcol: Color = bulb_cols[(idx + b) % bulb_cols.size()]
			var tw_b: float = 0.45 + 0.55 * absf(sin(_time * 2.8 + float(idx * 2 + b)))
			bcol.a = tw_b
			var bx: float = px + (float(b) - 1.0) * (pw * 0.36)
			var by: float = base_y - ph * (0.22 + float(b) * 0.22)
			draw_circle(Vector2(bx, by), 3.6, bcol)

	# Festive Draped Holiday String Lights across the top of the sky
	var swag_count: int = 3
	var swag_w: float = sz.x / float(swag_count)
	var bulb_palette: Array[Color] = [
		Color(1.0, 0.34, 0.34, 1.0),
		Color(1.0, 0.86, 0.28, 1.0),
		Color(0.32, 0.90, 0.50, 1.0),
		Color(0.42, 0.84, 1.0, 1.0),
	]
	for sw: int in range(swag_count):
		var x_start: float = float(sw) * swag_w
		var cord_pts: PackedVector2Array = PackedVector2Array()
		var steps: int = 16
		for i: int in range(steps + 1):
			var u: float = float(i) / float(steps)
			var cx: float = x_start + u * swag_w
			var cy: float = 6.0 + sin(u * PI) * 28.0
			cord_pts.append(Vector2(cx, cy))
		draw_polyline(cord_pts, Color(0.14, 0.26, 0.24, 0.78), 3.0, true)
		for i: int in range(2, steps, 3):
			var bp: Vector2 = cord_pts[i] + Vector2(0.0, 6.0)
			var bcol: Color = bulb_palette[(sw * 5 + i) % bulb_palette.size()]
			var glow: float = 0.55 + 0.45 * absf(sin(_time * 3.0 + float(sw * 4 + i) * 0.8))
			var halo: Color = bcol
			halo.a = 0.28 * glow
			draw_circle(bp, 13.0 * glow, halo)
			draw_circle(bp, 5.2, bcol)
			draw_circle(bp - Vector2(1.5, 1.5), 1.8, Color(1.0, 1.0, 1.0, 0.9))


func _draw_christmas_snow(sz: Vector2) -> void:
	for p: Dictionary in _particles:
		var pos: Vector2 = Vector2(float(p["nx"]) * sz.x, float(p["ny"]) * sz.y)
		var r: float = float(p["r"])
		var tw: float = 0.65 + 0.35 * sin(_time * 2.4 + float(p["phase"]))
		var alpha: float = (0.88 if _is_foreground else 0.68) * tw
		var col: Color = Color(0.96, 0.99, 1.0, alpha)
		if int(p["kind"]) == 0 and r >= 5.0:
			# Crisp 6-spoke winter crystal snowflake
			var rot: float = float(p.get("rot", 0.0))
			for sp: int in range(3):
				var ang: float = rot + float(sp) * (PI / 3.0)
				var dv: Vector2 = Vector2(cos(ang), sin(ang)) * r
				draw_line(pos - dv, pos + dv, col, 1.8, true)
			draw_circle(pos, r * 0.24, col)
		else:
			draw_circle(pos, r * 0.62, col)
			draw_circle(pos, r * 0.28, Color(1.0, 1.0, 1.0, alpha))


func _draw_star4(center: Vector2, radius: float, col: Color) -> void:
	if radius <= 0.6:
		return
	var inner: float = radius * 0.30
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
	draw_colored_polygon(pts, col)
