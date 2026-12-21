class_name CityMinimapControl
extends Control

## Büyük Şehirler (320x320m) ve Online Çok Oyunculu Mod için Canlı Şehir Radarı / Mini-Harita

var world_controller: WorldController


func _ready() -> void:
	custom_minimum_size = Vector2(158, 158)
	mouse_filter = Control.MOUSE_FILTER_PASS


func _world_to_map(wx: float, wz: float, half_span: float, sz: Vector2) -> Vector2:
	var nx := clampf((wx + half_span) / (half_span * 2.0), 0.04, 0.96)
	var nz := clampf((wz + half_span) / (half_span * 2.0), 0.04, 0.96)
	return Vector2(nx * sz.x, nz * sz.y)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if world_controller == null or world_controller.player == null:
			return
		var layout: Dictionary = world_controller.get_active_city_layout()
		var half_span: float = float(layout.get("bounds", 118.0))
		var mb := event as InputEventMouseButton
		var uv := Vector2(clampf(mb.position.x / maxf(size.x, 1.0), 0.0, 1.0), clampf(mb.position.y / maxf(size.y, 1.0), 0.0, 1.0))
		var wx := lerpf(-half_span, half_span, uv.x)
		var wz := lerpf(-half_span, half_span, uv.y)
		var wy := WorldBuilder3D.sample_height(wx, wz, world_controller.active_theme_id)
		world_controller.command_player_walk_to(Vector3(wx, wy, wz), null)
		accept_event()


func _draw() -> void:
	var sz := size
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.11, 0.10, 0.08, 0.94), true)

	if world_controller == null or world_controller.player == null:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.76, 0.60, 0.34, 0.85), false, 2.0)
		return

	var layout: Dictionary = world_controller.get_active_city_layout()
	var half_span: float = float(layout.get("bounds", 118.0))

	# 1. Deniz veya Nehir Coğrafyası
	if bool(layout.get("coastal", false)):
		var sea_x := ((-56.0 + half_span) / (half_span * 2.0)) * sz.x
		draw_rect(Rect2(Vector2.ZERO, Vector2(maxf(14.0, sea_x), sz.y)), Color(0.10, 0.36, 0.54, 0.78), true)
	if bool(layout.get("has_river", false)):
		var ry := ((-2.0 + half_span) / (half_span * 2.0)) * sz.y
		draw_rect(Rect2(Vector2(0.0, ry - 4.0), Vector2(sz.x, 8.0)), Color(0.12, 0.42, 0.60, 0.78), true)

	# 2. Şehir Surları
	if bool(layout.get("walled", false)):
		var p0 := _world_to_map(-94.0, -94.0, half_span, sz)
		var p1 := _world_to_map(94.0, 94.0, half_span, sz)
		draw_rect(Rect2(p0, p1 - p0), Color(0.68, 0.58, 0.42, 0.65), false, 1.5)

	# 3. Ana Bulvarlar
	var center_m := _world_to_map(0.0, 0.0, half_span, sz)
	draw_line(Vector2(center_m.x, 6.0), Vector2(center_m.x, sz.y - 6.0), Color(0.54, 0.48, 0.38, 0.50), 2.0)
	draw_line(Vector2(6.0, center_m.y), Vector2(sz.x - 6.0, center_m.y), Color(0.54, 0.48, 0.38, 0.50), 2.0)

	# 4. Şehir Bölgeleri
	var zone_colors := {
		"home": Color(0.45, 0.84, 0.56),
		"work": Color(0.90, 0.62, 0.28),
		"market": Color(0.96, 0.82, 0.34),
		"social": Color(0.76, 0.68, 0.94),
		"basin": Color(0.32, 0.78, 0.96),
		"farm": Color(0.62, 0.82, 0.34)
	}
	for zk in zone_colors.keys():
		if layout.has(zk):
			var zp: Vector3 = layout[zk]
			var mp := _world_to_map(zp.x, zp.z, half_span, sz)
			draw_line(center_m, mp, Color(0.52, 0.46, 0.36, 0.36), 1.2)
			draw_circle(mp, 4.2, zone_colors[zk])

	# 5. Aktif Görev Hedefi (Altın Parlayan Halka)
	if world_controller.player.has_quest_target:
		var qt := world_controller.player.active_quest_target_pos
		var qm := _world_to_map(qt.x, qt.z, half_span, sz)
		draw_arc(qm, 7.0, 0.0, TAU, 18, Color(1.0, 0.86, 0.26, 0.96), 2.0)
		draw_circle(qm, 3.0, Color(1.0, 0.92, 0.45))

	# 6. Diğer Online Gerçek Oyuncular (Parlak Turkuaz-Zümrüt Noktalar)
	for rp_id in world_controller.remote_players.keys():
		var rp_node := world_controller.remote_players[rp_id] as Node3D
		if is_instance_valid(rp_node):
			var rmp := _world_to_map(rp_node.global_position.x, rp_node.global_position.z, half_span, sz)
			draw_circle(rmp, 4.6, Color(0.18, 0.96, 0.74))
			draw_arc(rmp, 6.2, 0.0, TAU, 14, Color(0.90, 1.0, 0.96, 0.85), 1.4)

	# 7. Yerel Oyuncu ve Bakış Yönü Oku
	var pp := world_controller.player.global_position
	var p_map := _world_to_map(pp.x, pp.z, half_span, sz)
	var yaw := world_controller.player.rig.rotation.y if world_controller.player.rig else 0.0
	var fwd := Vector2(sin(yaw), cos(yaw)) * 7.5
	draw_line(p_map, p_map + fwd, Color(1.0, 1.0, 1.0), 2.2)
	draw_circle(p_map, 4.2, Color(1.0, 0.98, 0.92))

	# Antik Bronz Çerçeve
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.76, 0.60, 0.34, 0.92), false, 2.0)
