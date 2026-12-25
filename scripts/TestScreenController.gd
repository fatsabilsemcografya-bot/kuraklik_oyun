extends Control

## TEST EKRANI: solda ekleme paneli, sağda oyunun canlı 3D önizlemesi.
## Yapılan her değişiklik anında önizlemede görünür ve data/ozel_eklemeler.json dosyasına kaydedilir;
## asıl oyun da aynı dosyayı yüklediği için eklemeler oyunda da yer alır.

const CustomContent = preload("res://scripts/CustomContent.gd")
const MAIN_SCENE := "res://scenes/Main.tscn"
const STATE_PATH := "user://test_ekrani.cfg"
const WATCHED_DIRS := ["res://scripts", "res://scenes"]
const UNDO_LIMIT := 60
const BASE_VIEW := Vector2(1440.0, 860.0)

const COL_BG := Color(0.11, 0.10, 0.09)
const COL_PANEL := Color(0.17, 0.15, 0.13)
const COL_BTN := Color(0.25, 0.22, 0.18)
const COL_ACCENT := Color(0.88, 0.70, 0.34)
const COL_TEXT := Color(0.95, 0.91, 0.83)
const COL_MUTED := Color(0.70, 0.64, 0.55)


## Fare/klavye olaylarını oyuna geçmeden önce test ekranına soran önizleme alanı.
class PreviewContainer extends SubViewportContainer:
	var filter: Callable

	func _propagate_input_event(event: InputEvent) -> bool:
		return not filter.is_valid() or bool(filter.call(event))


# Dünya
var preview: PreviewContainer
var viewport: SubViewport
var world: WorldController
var play_instance: Node = null
var characters: Array[Dictionary] = [] # {era, char, id, name}
var char_id: String = ""

# Eklemeler
var data: Dictionary = {}
var nodes: Dictionary = {} # id -> Node3D
var selected_id: String = ""
var undo_stack: Array = []
var undo_tag: String = ""
var dirty: bool = false
var save_timer: float = 0.0
var data_locked: bool = false # Dosya bozuksa üzerine yazma

# Yerleştirme ve sürükleme
var placing_type: String = ""
var ghost: Node3D = null
var dragging: bool = false
var drag_offset: Vector3 = Vector3.ZERO
var select_ring: MeshInstance3D = null

# Dosya izleme
var watch_timer: float = 0.0
var code_stamp: int = 0
var data_stamp: int = 0

# Arayüz
var side: PanelContainer
var char_option: OptionButton
var play_btn: Button
var reload_btn: Button
var undo_btn: Button
var tabs: TabContainer
var type_group := ButtonGroup.new()
var item_list: ItemList
var props_box: VBoxContainer
var name_edit: LineEdit
var text_edit: LineEdit
var text_row: Control
var walk_check: CheckBox
var yaw_slider: HSlider
var scale_slider: HSlider
var yaw_lbl: Label
var scale_lbl: Label
var pos_lbl: Label
var zone_bar: HBoxContainer
var water_slider: HSlider
var hint_lbl: Label
var save_lbl: Label
var updating_ui: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_window().title = "Test Ekranı — Çağlar Boyunca Kuraklıklar"
	for e in range(GameData.eras.size()):
		var chars: Array = GameData.eras[e]["characters"]
		for c in range(chars.size()):
			characters.append({"era": e, "char": c, "id": chars[c]["id"], "name": chars[c]["name"]})

	_build_ui()
	_read_data_file()
	code_stamp = _compute_code_stamp()

	var cfg := ConfigFile.new()
	var start_idx := 0
	if cfg.load(STATE_PATH) == OK:
		for i in range(characters.size()):
			if characters[i]["id"] == cfg.get_value("test", "character", ""):
				start_idx = i
	char_option.select(start_idx)
	_enter_edit_mode()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		_flush_save()


# =============================================================================
# ARAYÜZ
# =============================================================================
func _flat(col: Color, pad: int = 10, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = col
	st.set_corner_radius_all(5)
	st.set_content_margin_all(pad)
	if border.a > 0.0:
		st.border_color = border
		st.set_border_width_all(1)
	return st


func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 14
	for cls in ["Button", "OptionButton"]:
		th.set_stylebox("normal", cls, _flat(COL_BTN, 7))
		th.set_stylebox("hover", cls, _flat(COL_BTN.lightened(0.12), 7))
		th.set_stylebox("pressed", cls, _flat(Color(0.42, 0.31, 0.13), 7, COL_ACCENT))
		th.set_stylebox("hover_pressed", cls, _flat(Color(0.48, 0.36, 0.16), 7, COL_ACCENT))
		th.set_stylebox("disabled", cls, _flat(COL_BTN.darkened(0.25), 7))
		th.set_color("font_color", cls, COL_TEXT)
		th.set_color("font_hover_color", cls, Color.WHITE)
		th.set_color("font_pressed_color", cls, Color(1.0, 0.90, 0.66))
		th.set_color("font_hover_pressed_color", cls, Color(1.0, 0.90, 0.66))
		th.set_color("font_disabled_color", cls, Color(COL_MUTED, 0.6))
	th.set_color("font_color", "Label", COL_TEXT)
	th.set_color("font_color", "CheckBox", COL_TEXT)
	th.set_stylebox("normal", "LineEdit", _flat(COL_BG, 7, Color(0.36, 0.31, 0.25)))
	th.set_stylebox("focus", "LineEdit", _flat(Color.TRANSPARENT, 7, COL_ACCENT))
	th.set_stylebox("slider", "HSlider", _flat(Color(0.40, 0.35, 0.28), 2))
	th.set_stylebox("grabber_area", "HSlider", _flat(COL_ACCENT, 2))
	th.set_stylebox("grabber_area_highlight", "HSlider", _flat(COL_ACCENT, 2))
	th.set_stylebox("panel", "ItemList", _flat(COL_BG, 6))
	th.set_stylebox("panel", "TabContainer", _flat(COL_PANEL, 8))
	th.set_stylebox("tab_selected", "TabContainer", _flat(COL_BTN.lightened(0.06), 9))
	th.set_stylebox("tab_unselected", "TabContainer", _flat(COL_BG, 9))
	th.set_stylebox("tab_hovered", "TabContainer", _flat(COL_BTN, 9))
	th.set_color("font_selected_color", "TabContainer", Color(1.0, 0.90, 0.66))
	th.set_color("font_unselected_color", "TabContainer", COL_MUTED)
	return th


func _label(txt: String, parent: Control, sz: int = 14, col: Color = COL_TEXT) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


## Düğmeler odak almaz; böylece boşluk/yön tuşları önizlemedeki karaktere kalır.
func _button(txt: String, parent: Control, on_press: Callable = Callable()) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	if on_press.is_valid():
		b.pressed.connect(on_press)
	parent.add_child(b)
	return b


func _slider(parent: Control, lo: float, hi: float, step: float, on_change: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.focus_mode = Control.FOCUS_NONE
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(on_change)
	parent.add_child(s)
	return s


func _build_ui() -> void:
	theme = _make_theme()
	var bg := ColorRect.new()
	bg.color = COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	# --- SOL PANEL ---
	side = PanelContainer.new()
	side.custom_minimum_size = Vector2(370, 0)
	side.add_theme_stylebox_override("panel", _flat(COL_PANEL, 12))
	root.add_child(side)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	side.add_child(col)

	_label("Test Ekranı", col, 22, Color(1.0, 0.88, 0.62))
	char_option = OptionButton.new()
	char_option.focus_mode = Control.FOCUS_NONE
	char_option.clip_text = true
	for ch in characters:
		char_option.add_item(ch["name"])
	char_option.item_selected.connect(func(_i): _enter_edit_mode())
	col.add_child(char_option)

	var top_row := HBoxContainer.new()
	col.add_child(top_row)
	play_btn = _button("Oyunda Dene", top_row, _toggle_play)
	play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_btn = _button("Geri Al", top_row, _undo)
	undo_btn.tooltip_text = "Ctrl+Z"
	reload_btn = _button("Yenile", top_row, _restart_app)
	reload_btn.tooltip_text = "F5 — Kod değişikliklerini yüklemek için test ekranını yeniden açar"

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.get_tab_bar().focus_mode = Control.FOCUS_NONE
	col.add_child(tabs)
	_build_add_tab()
	_build_list_tab()

	save_lbl = _label("", col, 12, COL_MUTED)
	save_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# --- SAĞ: CANLI ÖNİZLEME ---
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 0)
	root.add_child(right)

	var bar_panel := PanelContainer.new()
	bar_panel.add_theme_stylebox_override("panel", _flat(COL_BG, 8))
	right.add_child(bar_panel)
	zone_bar = HBoxContainer.new()
	bar_panel.add_child(zone_bar)
	_label("Bölgeye git:", zone_bar, 13, COL_MUTED)
	for z in [["home", "Ev"], ["work", "Çalışma"], ["market", "Pazar"], ["social", "Meydan"], ["basin", "Sarnıç"], ["farm", "Tarla"]]:
		_button(z[1], zone_bar, _go_to_zone.bind(z[0]))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zone_bar.add_child(gap)
	_label("Kurak", zone_bar, 13, COL_MUTED)
	water_slider = _slider(zone_bar, 0.0, 1.0, 0.05, func(v: float):
		if world and not world.world_refs.is_empty():
			WorldBuilder3D.apply_irrigation_level(world.world_refs, v)
	)
	water_slider.custom_minimum_size = Vector2(130, 0)
	water_slider.size_flags_horizontal = Control.SIZE_SHRINK_END
	water_slider.tooltip_text = "Yalnızca önizleme: şehrin kurak ve sulanmış hâlini gösterir, kaydedilmez"
	_label("Sulak", zone_bar, 13, COL_MUTED)

	preview = PreviewContainer.new()
	preview.stretch = true
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.filter = _on_preview_input
	preview.resized.connect(_update_view_scale)
	preview.mouse_exited.connect(func():
		if ghost:
			ghost.visible = false
	)
	right.add_child(preview)
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.handle_input_locally = true
	preview.add_child(viewport)

	var hint_panel := PanelContainer.new()
	hint_panel.add_theme_stylebox_override("panel", _flat(COL_BG, 8))
	right.add_child(hint_panel)
	hint_lbl = _label("", hint_panel, 13, COL_MUTED)
	hint_lbl.clip_text = true


func _build_add_tab() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "Ekle"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	type_group.allow_unpress = true
	for cat in CustomContent.CATALOG:
		_label(cat["title"], box, 15, COL_ACCENT)
		var grid := GridContainer.new()
		grid.columns = 2
		box.add_child(grid)
		for it in cat["items"]:
			var b := _button(it[1], grid)
			b.toggle_mode = true
			b.button_group = type_group
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(158, 0)
			b.toggled.connect(func(on: bool):
				if on:
					_start_placing(it[0])
				elif type_group.get_pressed_button() == null:
					_stop_placing()
			)


func _build_list_tab() -> void:
	var box := VBoxContainer.new()
	box.name = "Eklediklerim"
	tabs.add_child(box)
	item_list = ItemList.new()
	item_list.focus_mode = Control.FOCUS_NONE
	item_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	item_list.item_selected.connect(func(i: int): _select(item_list.get_item_metadata(i), true))
	box.add_child(item_list)

	props_box = VBoxContainer.new()
	box.add_child(props_box)
	_label("Ad", props_box, 13, COL_MUTED)
	name_edit = LineEdit.new()
	name_edit.text_changed.connect(func(t: String): _edit_prop("name", t, true))
	name_edit.text_submitted.connect(func(_t): name_edit.release_focus())
	props_box.add_child(name_edit)

	text_row = VBoxContainer.new()
	props_box.add_child(text_row)
	_label("Oyuncuya söyleyeceği / açıklaması", text_row, 13, COL_MUTED)
	text_edit = LineEdit.new()
	text_edit.text_changed.connect(func(t: String): _edit_prop("text", t, true))
	text_edit.text_submitted.connect(func(_t): text_edit.release_focus())
	text_row.add_child(text_edit)

	walk_check = CheckBox.new()
	walk_check.text = "Etrafta yürüsün"
	walk_check.focus_mode = Control.FOCUS_NONE
	walk_check.toggled.connect(func(on: bool): _edit_prop("walk", on, true))
	props_box.add_child(walk_check)

	yaw_lbl = _label("", props_box, 13, COL_MUTED)
	yaw_slider = _slider(props_box, 0.0, 355.0, 5.0, func(v: float): _edit_prop("yaw", v, false))
	scale_lbl = _label("", props_box, 13, COL_MUTED)
	scale_slider = _slider(props_box, 0.4, 3.0, 0.05, func(v: float): _edit_prop("scale", v, false))
	pos_lbl = _label("", props_box, 12, COL_MUTED)

	var row := HBoxContainer.new()
	props_box.add_child(row)
	var dup := _button("Çoğalt", row, _duplicate_selected)
	dup.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var del := _button("Sil", row, _delete_selected)
	del.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	del.tooltip_text = "Delete"


func _refresh_list() -> void:
	var list := _entries()
	tabs.set_tab_title(1, "Eklediklerim (%d)" % list.size())
	item_list.clear()
	for e in list:
		var lbl := CustomContent.get_type_label(e["type"])
		var nm := str(e.get("name", ""))
		var i := item_list.add_item(lbl if nm == lbl or nm == "" else "%s — %s" % [nm, lbl])
		item_list.set_item_metadata(i, e["id"])
		if e["id"] == selected_id:
			item_list.select(i)
	undo_btn.disabled = undo_stack.is_empty() or play_instance != null


func _refresh_props() -> void:
	var e := _find(selected_id)
	props_box.visible = not e.is_empty()
	if e.is_empty():
		return
	updating_ui = true
	if not name_edit.has_focus():
		name_edit.text = str(e.get("name", ""))
	if not text_edit.has_focus():
		text_edit.text = str(e.get("text", ""))
	text_row.visible = CustomContent.has_text(e["type"])
	walk_check.visible = CustomContent.is_npc(e["type"])
	walk_check.button_pressed = bool(e.get("walk", false))
	yaw_slider.value = float(e.get("yaw", 0.0))
	scale_slider.value = float(e.get("scale", 1.0))
	yaw_lbl.text = "Yön: %d°" % int(e.get("yaw", 0.0))
	scale_lbl.text = "Boyut: %.2f×" % float(e.get("scale", 1.0))
	pos_lbl.text = "Konum: %.1f , %.1f" % [float(e.get("x", 0.0)), float(e.get("z", 0.0))]
	updating_ui = false


func _refresh_hint() -> void:
	if play_instance:
		hint_lbl.text = "Oyun modu: eklediklerin gerçek oyunun içinde. Düzenlemeye dönmek için “Düzenlemeye Dön”."
	elif placing_type != "":
		hint_lbl.text = "“%s” yerleştiriliyor: haritada tıkla.  Shift+Tık: art arda ekle  •  Sağ Tık / Esc: vazgeç" % CustomContent.get_type_label(placing_type)
	else:
		hint_lbl.text = "WASD: gez  •  Sağ tuşla sürükle: kamera  •  Tekerlek: yakınlaş  •  Eklediğin nesneye tıkla: seç, sürükle: taşı"


# =============================================================================
# DÜZENLEME VE OYUN MODU
# =============================================================================
func _current_char() -> Dictionary:
	return characters[maxi(char_option.selected, 0)]


func _apply_character() -> void:
	# Önceki denemede tarihten silinen karakter tekrar açılabilsin diye kampanya sıfırlanır.
	GameData.reset_campaign()
	GameData.current_era_index = _current_char()["era"]
	GameData.selected_char_index = _current_char()["char"]


func _clear_viewport() -> void:
	_stop_placing()
	dragging = false
	nodes.clear()
	select_ring = null
	world = null
	play_instance = null
	for c in viewport.get_children():
		viewport.remove_child(c)
		c.queue_free()


func _enter_edit_mode() -> void:
	_flush_save()
	_clear_viewport()
	_apply_character()
	if char_id != _current_char()["id"]:
		char_id = _current_char()["id"]
		selected_id = ""
		undo_stack.clear()
		undo_tag = ""
		var cfg := ConfigFile.new()
		cfg.set_value("test", "character", char_id)
		cfg.save(STATE_PATH)

	world = WorldController.new()
	viewport.add_child(world)
	world.load_active_era_mission()
	# Düzenlerken kuraklık sayacı ilerlemesin, görev penceresi açılmasın.
	world.mission_running = false
	for q in world.npcs_by_id.values() + world.objects_by_id.values():
		q.set_quest_highlight(false)
	world.player.set_quest_compass_target(Vector3.ZERO, false)
	for n in world.stage_container.get_children():
		if n.has_meta("custom_id"):
			nodes[n.get_meta("custom_id")] = n

	select_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.25
	torus.outer_radius = 1.40
	select_ring.mesh = torus
	select_ring.material_override = CharacterMeshBuilder.make_mat(Color(0.30, 0.85, 1.0), 0.4, 0.0, 1.6)
	world.stage_container.add_child(select_ring)

	water_slider.set_value_no_signal(0.0)
	_set_mode_ui(false)


func _toggle_play() -> void:
	if play_instance:
		_enter_edit_mode()
		return
	_flush_save()
	_clear_viewport()
	_apply_character()
	play_instance = (load(MAIN_SCENE) as PackedScene).instantiate()
	viewport.add_child(play_instance)
	play_instance.call("_start_selected_character_mission")
	_set_mode_ui(true)


func _set_mode_ui(playing: bool) -> void:
	play_btn.text = "Düzenlemeye Dön" if playing else "Oyunda Dene"
	tabs.visible = not playing
	side.custom_minimum_size.x = 240.0 if playing else 370.0
	char_option.disabled = playing
	zone_bar.get_parent().visible = not playing
	_update_view_scale()
	_refresh_list()
	_refresh_props()
	_refresh_hint()


## Oyun arayüzü 1440x860 için tasarlandı; dar önizlemeye sığması için 2D katman ölçeklenir.
func _update_view_scale() -> void:
	if viewport == null:
		return
	if play_instance == null or preview.size.x < 1.0 or preview.size.y < 1.0:
		viewport.size_2d_override = Vector2i.ZERO
		viewport.size_2d_override_stretch = false
		return
	var k := minf(preview.size.x / BASE_VIEW.x, preview.size.y / BASE_VIEW.y)
	viewport.size_2d_override = Vector2i(preview.size / k)
	viewport.size_2d_override_stretch = true


func _go_to_zone(zone_key: String) -> void:
	if world == null:
		return
	world.mission_running = true
	world.fast_travel_to_zone(zone_key)
	world.mission_running = false


# =============================================================================
# EKLEMELERİ DEĞİŞTİRME
# =============================================================================
func _entries() -> Array:
	if not data.has(char_id):
		data[char_id] = []
	return data[char_id]


func _find(id_str: String) -> Dictionary:
	for e in _entries():
		if e["id"] == id_str:
			return e
	return {}


func _new_id() -> String:
	var n := 1
	while not _find("ozel_%d" % n).is_empty():
		n += 1
	return "ozel_%d" % n


## Aynı etiketli ardışık değişiklikler (kaydırıcı, yazı yazma) tek geri alma adımı sayılır.
func _push_undo(tag: String = "") -> void:
	if tag != "" and tag == undo_tag:
		return
	undo_tag = tag
	undo_stack.append(_entries().duplicate(true))
	if undo_stack.size() > UNDO_LIMIT:
		undo_stack.pop_front()


func _undo() -> void:
	if undo_stack.is_empty() or world == null:
		return
	data[char_id] = undo_stack.pop_back()
	undo_tag = ""
	_respawn_all()
	_mark_dirty()


func _remove_node(id_str: String) -> void:
	var n: Node3D = nodes.get(id_str)
	nodes.erase(id_str)
	if n == null:
		return
	if n is NPC3D:
		world.ambient_npcs.erase(n)
	world.player.interact_candidates.erase(n)
	if world.player.current_nearest_target == n:
		world.player.current_nearest_target = null
	n.queue_free()
	n.get_parent().remove_child(n)


func _spawn_node(e: Dictionary) -> void:
	_remove_node(e["id"])
	var n := CustomContent.spawn(world.stage_container, e, world.active_theme_id, world.world_refs)
	if n:
		nodes[e["id"]] = n


func _respawn_all() -> void:
	for id_str in nodes.keys():
		_remove_node(id_str)
	for e in _entries():
		_spawn_node(e)
	if _find(selected_id).is_empty():
		selected_id = ""
	_refresh_list()
	_refresh_props()


func _add_entry(e: Dictionary) -> void:
	_push_undo()
	_entries().append(e)
	_spawn_node(e)
	_mark_dirty()
	_select(e["id"])


func _select(id_str: String, focus_camera: bool = false) -> void:
	name_edit.release_focus()
	text_edit.release_focus()
	selected_id = id_str
	undo_tag = ""
	_refresh_list()
	_refresh_props()
	if focus_camera and nodes.has(id_str) and world:
		var p: Vector3 = nodes[id_str].position + Vector3(0.0, 0.0, 5.0)
		p.y = WorldBuilder3D.sample_height(p.x, p.z, world.active_theme_id) + 0.18
		world.player.cancel_click_navigation()
		world.player.global_position = p
		world.player.velocity = Vector3.ZERO
		world.player.target_cam_yaw = 0.0


func _edit_prop(key: String, value: Variant, rebuild: bool) -> void:
	if updating_ui or world == null:
		return
	var e := _find(selected_id)
	if e.is_empty() or e.get(key) == value:
		return
	_push_undo("%s/%s" % [selected_id, key])
	e[key] = value
	if rebuild:
		_spawn_node(e)
	elif nodes.has(selected_id):
		CustomContent.apply_transform(nodes[selected_id], e, world.active_theme_id)
	_mark_dirty()
	_refresh_list()
	_refresh_props()


func _duplicate_selected() -> void:
	var e := _find(selected_id)
	if e.is_empty():
		return
	var copy := e.duplicate(true)
	copy["id"] = _new_id()
	copy["x"] = float(e["x"]) + 2.5
	_add_entry(copy)


func _delete_selected() -> void:
	var e := _find(selected_id)
	if e.is_empty():
		return
	_push_undo()
	_entries().erase(e)
	_remove_node(selected_id)
	selected_id = ""
	_mark_dirty()
	_refresh_list()
	_refresh_props()


# =============================================================================
# ÖNİZLEMEDE FARE: YERLEŞTİR, SEÇ, SÜRÜKLE
# =============================================================================
func _start_placing(type: String) -> void:
	if world == null:
		return
	_free_ghost()
	placing_type = type
	ghost = CustomContent.spawn(world.stage_container, CustomContent.make_entry("hayalet", type, 0.0, 0.0), world.active_theme_id, world.world_refs)
	ghost.remove_meta("custom_id")
	ghost.visible = false
	for n in ghost.find_children("*", "CollisionShape3D", true, false):
		n.disabled = true
	for n in ghost.find_children("*", "GeometryInstance3D", true, false):
		n.transparency = 0.45
	_refresh_hint()


func _free_ghost() -> void:
	if is_instance_valid(ghost):
		ghost.queue_free()
	ghost = null


func _stop_placing() -> void:
	_free_ghost()
	placing_type = ""
	var pressed := type_group.get_pressed_button()
	if pressed:
		pressed.set_pressed_no_signal(false)
	if hint_lbl:
		_refresh_hint()


## Fare ışınının araziyle kesişimi; binaların arkasındaki değil, imlecin altındaki zemini verir.
func _ground_point(screen_pos: Vector2) -> Variant:
	var cam := world.player.camera_3d
	var from := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	if dir.y > -0.02:
		return null
	var y := 0.0
	var p := Vector3.ZERO
	for _i in range(4):
		p = from + dir * ((y - from.y) / dir.y)
		y = WorldBuilder3D.sample_height(p.x, p.z, world.active_theme_id)
	var lim := world.player.city_bounds_limit
	if absf(p.x) > lim or absf(p.z) > lim:
		return null
	return Vector3(p.x, y, p.z)


func _custom_id_at(screen_pos: Vector2) -> String:
	var hit := world.player._raycast_screen_pos(screen_pos)
	var col = hit.get("collider")
	return str(col.get_meta("custom_id")) if col is Node and col.has_meta("custom_id") else ""


## true: olay oyuna iletilir, false: test ekranı kullandı.
func _on_preview_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.pressed:
		name_edit.release_focus()
		text_edit.release_focus()
	if play_instance:
		return true
	if world == null:
		return false
	if event is InputEventKey:
		return not _is_typing()

	if placing_type != "":
		if event is InputEventMouseMotion:
			var gp = _ground_point(event.position)
			ghost.visible = gp != null
			if gp != null:
				ghost.position = gp
			return true
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				var gp = _ground_point(event.position)
				if gp != null:
					var keep: bool = event.shift_pressed
					_add_entry(CustomContent.make_entry(_new_id(), placing_type, snappedf(gp.x, 0.01), snappedf(gp.z, 0.01)))
					if not keep:
						_stop_placing()
						tabs.current_tab = 1
			return false
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				_stop_placing()
			return false
		return true

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			var was_dragging := dragging
			dragging = false
			return not was_dragging
		var id_str := _custom_id_at(event.position)
		if id_str != "":
			_select(id_str)
			tabs.current_tab = 1
			var gp = _ground_point(event.position)
			if gp != null:
				var e := _find(id_str)
				dragging = true
				drag_offset = Vector3(float(e["x"]), 0.0, float(e["z"])) - gp
			return false
	elif event is InputEventMouseMotion and dragging:
		var gp = _ground_point(event.position)
		var e := _find(selected_id)
		if gp != null and not e.is_empty():
			_push_undo("%s/move" % selected_id)
			e["x"] = snappedf(gp.x + drag_offset.x, 0.01)
			e["z"] = snappedf(gp.z + drag_offset.z, 0.01)
			if bool(e.get("walk", false)):
				_spawn_node(e) # Yürüyüş rotası da taşınsın
			elif nodes.has(selected_id):
				CustomContent.apply_transform(nodes[selected_id], e, world.active_theme_id)
			_mark_dirty()
			_refresh_props()
		return false
	return true


func _is_typing() -> bool:
	return name_edit.has_focus() or text_edit.has_focus()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_F5:
		_restart_app()
	elif play_instance or _is_typing():
		return
	elif event.keycode == KEY_ESCAPE and placing_type != "":
		_stop_placing()
	elif event.keycode == KEY_DELETE:
		_delete_selected()
	elif event.keycode == KEY_Z and event.ctrl_pressed:
		_undo()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if world and world.player:
		# Ada/metne yazı yazarken WASD karakteri yürütmesin.
		world.player.controls_locked = _is_typing()
	if select_ring:
		var n: Node3D = nodes.get(selected_id)
		select_ring.visible = n != null
		if n:
			select_ring.position = n.position + Vector3(0.0, 0.08, 0.0)
			select_ring.scale = Vector3.ONE * n.scale.x

	if dirty:
		save_timer -= delta
		if save_timer <= 0.0:
			_flush_save()

	watch_timer -= delta
	if watch_timer <= 0.0:
		watch_timer = 1.0
		_check_files()


# =============================================================================
# KAYIT, DOSYA İZLEME VE YENİDEN BAŞLATMA
# =============================================================================
func _mark_dirty() -> void:
	dirty = true
	save_timer = 0.5


func _flush_save() -> void:
	if not dirty:
		return
	dirty = false
	if data_locked:
		return
	var out := {}
	for k in data:
		if not data[k].is_empty():
			out[k] = data[k]
	if CustomContent.save_all(out):
		save_lbl.text = "Kaydedildi: data/ozel_eklemeler.json  (%s)" % Time.get_time_string_from_system()
	else:
		save_lbl.text = "KAYDEDİLEMEDİ: data/ozel_eklemeler.json yazılamıyor."
	data_stamp = FileAccess.get_modified_time(CustomContent.DATA_PATH)


func _read_data_file() -> void:
	data_stamp = FileAccess.get_modified_time(CustomContent.DATA_PATH) if FileAccess.file_exists(CustomContent.DATA_PATH) else 0
	var loaded = CustomContent.load_all()
	data_locked = loaded == null
	if data_locked:
		save_lbl.text = "data/ozel_eklemeler.json bozuk. Dosya düzeltilene kadar değişikliklerin KAYDEDİLMEZ."
	else:
		data = loaded
		save_lbl.text = "Değişikliklerin otomatik kaydedilir ve oyunda da görünür."


func _compute_code_stamp() -> int:
	var parts := []
	for dir in WATCHED_DIRS:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd") or f.ends_with(".tscn"):
				parts.append([f, FileAccess.get_modified_time(dir + "/" + f)])
	return hash(parts)


func _check_files() -> void:
	# Eklemeler dosyası dışarıdan (elle veya başka araçla) değiştiyse canlı yükle.
	if not dirty and FileAccess.file_exists(CustomContent.DATA_PATH) and FileAccess.get_modified_time(CustomContent.DATA_PATH) != data_stamp:
		_read_data_file()
		undo_stack.clear()
		undo_tag = ""
		if world:
			_respawn_all()
	var changed := _compute_code_stamp() != code_stamp
	reload_btn.text = "Kod değişti: Yenile" if changed else "Yenile"
	reload_btn.add_theme_color_override("font_color", COL_ACCENT if changed else COL_TEXT)


func _restart_app() -> void:
	_flush_save()
	var pid := OS.create_instance(["--path", ProjectSettings.globalize_path("res://"), "res://scenes/TestEkrani.tscn"])
	if pid > 0:
		get_tree().quit()
	else:
		save_lbl.text = "Yeniden açılamadı. TEST_EKRANI.bat ile elle açabilirsin."
