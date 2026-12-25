extends Node

const CityMinimapControl = preload("res://scripts/CityMinimapControl.gd")
const RemotePlayer3D = preload("res://scripts/RemotePlayer3D.gd")

## Ana Oyun Akışı, Büyük Şehir Radarı, Online Çok Oyunculu Lobi/Sohbet, Parşömen Konuşma Balonları ve Grid Envanter Yöneticisi

const SimWindow = preload("res://scripts/SimWindow.gd")

var sim_window: SimWindow
var lbl_clock: Label
var world_controller: WorldController
var ui_layer: CanvasLayer

var menu_screen: Control
var select_screen: Control
var hud_screen: Control
var modal_backdrop: ColorRect

# Karakter Seçim Ekranı
var era_banner_rect: TextureRect
var era_badge_lbl: Label
var era_title_lbl: Label
var era_context_lbl: Label
var lineage_lbl: Label
var char_cards_box: HBoxContainer
var era_tabs_box: HBoxContainer
var allow_free_era_browse: bool = false

# 3D Karakter Önizleme
var preview_viewport: SubViewport
var preview_rig_holder: Node3D
var preview_rig: Node3D
var preview_name_lbl: Label
var preview_zones_lbl: Label
var preview_bio_lbl: Label
var preview_spec_lbl: Label
var start_mission_btn: Button

# HUD
var hud_portrait: TextureRect
var hud_char_lbl: Label
var hud_era_lbl: Label
var bar_water: ProgressBar
var lbl_water: Label
var bar_food: ProgressBar
var lbl_food: Label
var bar_order: ProgressBar
var lbl_order: Label
var lbl_timer: Label
var lbl_zone_banner: Label
var lbl_quest_step: Label
var lbl_quest_hint: Label
var btn_interact_prompt: Button
var toast_panel: PanelContainer
var toast_lbl: Label
var toast_timer: float = 0.0

# Yumuşak Konuşma Balonu & Fare Hover Etiketi (3D Dünya -> 2D Ekran Projeksiyonu)
var speech_bubble_panel: PanelContainer
var speech_speaker_lbl: Label
var speech_text_lbl: Label
var active_bubble_node: Node3D = null
var active_bubble_timer: float = 0.0

var hover_pill_panel: PanelContainer
var hover_pill_lbl: Label
var current_hover_node: Node3D = null

# Sağ Tık Bağlam Menüsü (Yumuşak Yuvarlak Pencere)
var context_popup: PanelContainer
var context_vbox: VBoxContainer

# Gridli Envanter (4x5) ve Gridli Ev Sandığı (4x4) Penceresi
var storage_backdrop: Control
var storage_card: PanelContainer
var chest_section_box: VBoxContainer
var chest_grid: GridContainer
var inv_grid: GridContainer
var item_detail_icon: TextureRect
var item_detail_title: Label
var item_detail_desc: Label
var btn_use_item: Button
var btn_transfer_item: Button
var is_chest_mode: bool = false
var selected_slot_is_chest: bool = false
var selected_slot_index: int = -1

# Diyalog / Zafer / Tarihten Silinme Modalı
var modal_card: PanelContainer
var modal_vbox: VBoxContainer

var preview_spin_time: float = 0.0

# Pazar Tezgâhı ve Pazarlık
var lbl_coins: Label
var market_backdrop: ColorRect
var market_weather_lbl: Label
var market_weather_desc: Label
var market_stall_row: HBoxContainer
var market_inv_grid: GridContainer
var market_price_list: VBoxContainer
var market_coins_lbl: Label
var market_sel_inv_idx: int = -1
var market_sel_lbl: Label
var market_price_spin: SpinBox
var market_fair_lbl: Label

var offer_backdrop: ColorRect
var offer_vbox: VBoxContainer
var current_offer: Dictionary = {}
var offer_counter_spin: SpinBox

# Ev Stoğu Göstergesi
var chest_stock_lbl: Label

# Balık Tutma Mini-Oyunu (Fare + Klavye)
var fishing_backdrop: ColorRect
var fish_track_area: Control
var fish_catch_zone: ColorRect
var fish_icon_node: TextureRect
var fish_catch_bar: ProgressBar
var fish_timer_lbl: Label
var fish_status_lbl: Label
var fishing_active: bool = false
var fish_pos_norm: float = 0.5
var fish_vel: float = 0.35
var fish_dir_timer: float = 1.2
var catch_zone_norm: float = 0.5
var fish_progress: float = 0.0
var fish_time_left: float = 18.0

# Tarla İşleme ve Ürün Seçimi Penceresi
var farm_backdrop: ColorRect
var farm_status_lbl: Label
var farm_prog_bar: ProgressBar
var farm_crops_vbox: VBoxContainer
var btn_farm_water: Button
var btn_farm_harvest: Button

# Kompleks 2 Turlu Diyalog Durumu
var active_dialogue_npc: Dictionary = {}

# Büyük Şehir Mini-Haritası ve Online Çok Oyunculu Arayüzü
var city_minimap: Control
var btn_online_hud: Button
var online_backdrop: ColorRect
var online_status_lbl: Label
var online_name_edit: LineEdit
var online_room_edit: LineEdit
var online_ip_edit: LineEdit
var online_port_spin: SpinBox
var online_ws_check: CheckButton
var online_lan_vbox: VBoxContainer
var online_roster_vbox: VBoxContainer
var hud_chat_panel: PanelContainer
var hud_chat_log: RichTextLabel
var hud_chat_input: LineEdit


## Tarayıcıda sistem yazı tipleri olmadığı için simge ve emojiler oyunla birlikte gelir.
## Koda yeni bir emoji eklenirse assets/fonts altındaki yazı tiplerine de eklenmelidir.
func _add_web_symbol_fonts() -> void:
	var fallbacks: Array[Font] = []
	for path in ["res://assets/fonts/simge_web.ttf", "res://assets/fonts/emoji_web.ttf"]:
		fallbacks.append(load(path))
	ThemeDB.fallback_font.fallbacks = fallbacks


func _ready() -> void:
	if OS.has_feature("web"):
		_add_web_symbol_fonts()
	world_controller = WorldController.new()
	world_controller.name = "WorldController"
	add_child(world_controller)
	world_controller.visible = false

	world_controller.dialogue_opened.connect(_on_dialogue_opened)
	world_controller.object_action_completed.connect(_on_object_action_completed)
	world_controller.home_chest_opened.connect(_on_home_chest_opened)
	world_controller.speech_bubble_triggered.connect(_on_speech_bubble_triggered)
	world_controller.right_click_menu_opened.connect(_on_right_click_menu_opened)
	world_controller.hover_entity_updated.connect(_on_hover_entity_updated)
	world_controller.status_toast.connect(_show_toast)
	world_controller.nearby_prompt_updated.connect(_on_nearby_prompt_updated)
	world_controller.current_zone_changed.connect(_on_current_zone_changed)
	world_controller.era_victory_achieved.connect(_on_era_victory_achieved)
	world_controller.history_erased.connect(_on_history_erased)

	GameData.stats_changed.connect(_on_stats_changed)
	GameData.quest_updated.connect(_on_quest_updated)
	GameData.inventory_changed.connect(_refresh_storage_grids_ui)
	GameData.inventory_changed.connect(_refresh_market_window)
	GameData.market_changed.connect(_refresh_market_window)
	GameData.farm_changed.connect(_refresh_farm_window)
	world_controller.market_stall_opened.connect(func(_s): _open_market_window())
	world_controller.fishing_spot_opened.connect(func(_f): _open_fishing_window())
	world_controller.farm_station_opened.connect(func(_fm): _open_farm_window())
	world_controller.market_buyer_offer_arrived.connect(_on_market_buyer_offer)

	MultiplayerManager.connection_state_changed.connect(_on_online_state_changed)
	MultiplayerManager.players_roster_changed.connect(_refresh_online_window_lists)
	MultiplayerManager.lan_rooms_updated.connect(func(_r): _refresh_online_window_lists())
	MultiplayerManager.chat_message_received.connect(_on_online_chat_received)

	ui_layer = CanvasLayer.new()
	ui_layer.name = "UILayer"
	add_child(ui_layer)

	_build_menu_screen()
	_build_character_select_screen()
	_build_hud_screen()
	_build_floating_bubbles_and_context_ui()
	_build_grid_storage_window()
	_build_market_window()
	_build_offer_window()
	_build_fishing_window()
	_build_farm_window()
	_build_online_window()
	_build_modal_layer()
	sim_window = SimWindow.new()
	ui_layer.add_child(sim_window)
	sim_window.setup(self, world_controller)
	world_controller.work_requested.connect(sim_window.open_work)
	world_controller.vendor_opened.connect(sim_window.open_vendor)
	world_controller.talk_opened.connect(_on_talk_opened)

	_show_screen("menu")


func _unhandled_input(event: InputEvent) -> void:
	if sim_window and sim_window.is_open():
		return
	if hud_screen and hud_screen.visible and not modal_backdrop.visible:
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
			if online_backdrop and online_backdrop.visible:
				_close_online_window()
				get_viewport().set_input_as_handled()
				return
			elif fishing_backdrop.visible:
				_close_fishing_window()
				get_viewport().set_input_as_handled()
				return
			elif farm_backdrop.visible:
				_close_farm_window()
				get_viewport().set_input_as_handled()
				return
		if hud_chat_input and hud_chat_input.has_focus():
			return
		if event.is_action_pressed("toggle_market") and not storage_backdrop.visible and not offer_backdrop.visible and not fishing_backdrop.visible and not farm_backdrop.visible:
			if market_backdrop.visible:
				_close_market_window()
			else:
				_open_market_window()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE and market_backdrop.visible and not offer_backdrop.visible:
			_close_market_window()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("toggle_inventory"):
			if storage_backdrop.visible:
				_close_storage_window()
			else:
				_open_storage_window(false)
			get_viewport().set_input_as_handled()
		elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
			if context_popup.visible:
				context_popup.visible = false
				get_viewport().set_input_as_handled()
			elif storage_backdrop.visible:
				_close_storage_window()
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	preview_spin_time += delta
	if select_screen and select_screen.visible and preview_rig_holder:
		preview_rig_holder.rotation.y = sin(preview_spin_time * 0.85) * 0.65
		if preview_rig:
			CharacterMeshBuilder.animate_rig(preview_rig, preview_spin_time, 0.35)

	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and toast_panel:
			toast_panel.visible = false

	if fishing_active:
		_tick_fishing_minigame(delta)

	if farm_backdrop and farm_backdrop.visible:
		_update_farm_progress_live()

	if city_minimap and hud_screen and hud_screen.visible:
		city_minimap.queue_redraw()
		lbl_clock.text = world_controller.day_night.clock_text()

	_update_projected_speech_and_hover(delta)


func _update_projected_speech_and_hover(delta: float) -> void:
	if not hud_screen or not hud_screen.visible or world_controller.player == null:
		if speech_bubble_panel:
			speech_bubble_panel.visible = false
		if hover_pill_panel:
			hover_pill_panel.visible = false
		return

	var cam := world_controller.player.camera_3d
	if cam == null:
		return

	# 1. Yumuşak Konuşma Balonu 3D->2D Ekran Takibi
	if active_bubble_timer > 0.0 and is_instance_valid(active_bubble_node):
		active_bubble_timer -= delta
		var head_pos := active_bubble_node.global_position + Vector3(0.0, 2.38, 0.0)
		if active_bubble_node is NPC3D:
			head_pos = (active_bubble_node as NPC3D).get_head_world_pos()
		elif active_bubble_node is RemotePlayer3D:
			head_pos = (active_bubble_node as RemotePlayer3D).get_head_world_pos()
		if not cam.is_position_behind(head_pos):
			var sp := cam.unproject_position(head_pos)
			speech_bubble_panel.visible = true
			var b_size := speech_bubble_panel.size
			speech_bubble_panel.position = Vector2(
				clampf(sp.x - b_size.x * 0.5, 14.0, get_viewport().get_visible_rect().size.x - b_size.x - 14.0),
				maxf(142.0, sp.y - b_size.y - 16.0)
			)
		else:
			speech_bubble_panel.visible = false
	else:
		speech_bubble_panel.visible = false

	# 2. Üst Ekran İsim Bandı (Konuşma balonlarını asla engellememesi için ekranın üst-ortasında sabitlenir)
	if is_instance_valid(current_hover_node) and not context_popup.visible and not storage_backdrop.visible and not market_backdrop.visible and not fishing_backdrop.visible and not farm_backdrop.visible and not modal_backdrop.visible:
		hover_pill_panel.visible = true
		var vp_w := get_viewport().get_visible_rect().size.x
		var p_sz := hover_pill_panel.size
		hover_pill_panel.position = Vector2((vp_w - p_sz.x) * 0.5, 96.0)
	else:
		hover_pill_panel.visible = false


# =============================================================================
# NET, SADE VE GÖZ YORMAYAN TİPOGRAFİ VE STİL YARDIMCILARI
# =============================================================================
func _make_label(txt: String, font_sz: int = 15, col: Color = Color(0.97, 0.98, 0.99), outline_sz: int = 1) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", col)
	var clean_outline := mini(outline_sz, 2) if font_sz < 28 else mini(outline_sz, 4)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	l.add_theme_constant_override("outline_size", clean_outline)
	l.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l


const UI_PARCHMENT_FRAME := "res://assets/textures/ui/ui_parchment_frame.png"
const UI_SLATE_FRAME := "res://assets/textures/ui/ui_slate_frame.png"
const UI_TITLE_MASTERPIECE := "res://assets/textures/ui/title_masterpiece.png"

func _make_ink_label(txt: String, font_sz: int = 15, col: Color = Color(0.18, 0.11, 0.05)) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_color_override("font_shadow_color", Color(1.0, 0.96, 0.86, 0.35))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l


func _make_parchment_style(pad_h: int = 18, pad_v: int = 13) -> StyleBoxTexture:
	var st := StyleBoxTexture.new()
	st.texture = GameData.load_texture_safe(UI_PARCHMENT_FRAME)
	st.texture_margin_left = 22
	st.texture_margin_right = 22
	st.texture_margin_top = 22
	st.texture_margin_bottom = 22
	st.content_margin_left = pad_h
	st.content_margin_right = pad_h
	st.content_margin_top = pad_v
	st.content_margin_bottom = pad_v
	st.modulate_color = Color(1.0, 0.99, 0.96, 0.98)
	return st


func _make_panel_style(bg: Color, border: Color, _radius: int = 18, _border_w: int = 2, pad_h: int = 16, pad_v: int = 12) -> StyleBox:
	var st := StyleBoxTexture.new()
	st.texture = GameData.load_texture_safe(UI_SLATE_FRAME)
	st.texture_margin_left = 20
	st.texture_margin_right = 20
	st.texture_margin_top = 20
	st.texture_margin_bottom = 20
	st.content_margin_left = pad_h
	st.content_margin_right = pad_h
	st.content_margin_top = pad_v
	st.content_margin_bottom = pad_v
	var lum := bg.get_luminance()
	var tint := Color(0.92, 0.90, 0.86)
	if lum >= 0.18:
		tint = Color(0.88, 0.85, 0.80).lerp(bg.lightened(0.36), 0.38)
	else:
		tint = Color(0.90, 0.88, 0.84).lerp(border.lightened(0.20), 0.14)
	tint.a = clampf(bg.a + 0.04, 0.90, 0.99)
	st.modulate_color = tint
	return st


func _style_button(btn: Button, bg: Color, border: Color, font_sz: int = 14, radius: int = 14, pad_h: int = 13, pad_v: int = 8) -> void:
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", Color(0.97, 0.93, 0.84))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.88))
	btn.add_theme_color_override("font_pressed_color", Color(0.96, 0.84, 0.56))
	btn.add_theme_color_override("font_disabled_color", Color(0.62, 0.58, 0.54))
	btn.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.85))
	btn.add_theme_constant_override("outline_size", 1)
	btn.add_theme_stylebox_override("normal", _make_panel_style(bg, border, radius, 2, pad_h, pad_v))
	btn.add_theme_stylebox_override("hover", _make_panel_style(bg.lightened(0.20), border.lightened(0.25), radius, 2, pad_h, pad_v))
	btn.add_theme_stylebox_override("pressed", _make_panel_style(bg.darkened(0.16), border, radius, 2, pad_h, pad_v))
	btn.add_theme_stylebox_override("disabled", _make_panel_style(Color(0.12, 0.11, 0.10, 0.88), Color(0.42, 0.38, 0.32), radius, 1, pad_h, pad_v))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _style_bar(bar: ProgressBar, fill_col: Color) -> void:
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(96, 12)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.09, 0.08, 0.07, 0.96)
	bg.border_color = Color(0.58, 0.46, 0.28)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(6)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)


func _show_screen(mode: String) -> void:
	menu_screen.visible = (mode == "menu")
	select_screen.visible = (mode == "select")
	hud_screen.visible = (mode == "hud")
	world_controller.visible = (mode == "hud")
	# Performans: Karakter seçim ekranı kapalıyken 3D önizleme SubViewport render'ını durdur!
	if preview_viewport:
		preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if (mode == "select") else SubViewport.UPDATE_DISABLED
	modal_backdrop.visible = false
	if storage_backdrop:
		storage_backdrop.visible = false
	if market_backdrop:
		market_backdrop.visible = false
	if offer_backdrop:
		offer_backdrop.visible = false
	if fishing_backdrop:
		fishing_backdrop.visible = false
		fishing_active = false
	if farm_backdrop:
		farm_backdrop.visible = false
	if online_backdrop:
		online_backdrop.visible = false
	if context_popup:
		context_popup.visible = false


# =============================================================================
# 1. YUMUŞAK KONUŞMA BALONU, HOVER ETİKETİ VE SAĞ TIK BAĞLAM MENÜSÜ
# =============================================================================
func _build_floating_bubbles_and_context_ui() -> void:
	# Fotogerçekçi Nano Banana 3 Pro Parşömen Konuşma Balonu
	speech_bubble_panel = PanelContainer.new()
	speech_bubble_panel.visible = false
	speech_bubble_panel.custom_minimum_size = Vector2(240, 0)
	speech_bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speech_bubble_panel.add_theme_stylebox_override("panel", _make_parchment_style(18, 12))
	ui_layer.add_child(speech_bubble_panel)

	var b_vb := VBoxContainer.new()
	b_vb.add_theme_constant_override("separation", 3)
	speech_bubble_panel.add_child(b_vb)

	speech_speaker_lbl = _make_ink_label("Köylü", 13, Color(0.46, 0.24, 0.08))
	b_vb.add_child(speech_speaker_lbl)

	speech_text_lbl = _make_ink_label("", 14, Color(0.16, 0.10, 0.05))
	speech_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech_text_lbl.custom_minimum_size = Vector2(245, 0)
	b_vb.add_child(speech_text_lbl)

	# Ekran Üstü Oyma Taş & Bronz İsim Şeridi
	hover_pill_panel = PanelContainer.new()
	hover_pill_panel.visible = false
	hover_pill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_pill_panel.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.10, 0.09, 0.08, 0.94), Color(0.76, 0.60, 0.34), 16, 2, 16, 7)
	)
	ui_layer.add_child(hover_pill_panel)

	hover_pill_lbl = _make_label("", 13, Color(0.96, 0.91, 0.78), 1)
	hover_pill_panel.add_child(hover_pill_lbl)

	# Sağ Tık Tarihsel Taş & Bronz Bağlam Menüsü
	context_popup = PanelContainer.new()
	context_popup.visible = false
	context_popup.custom_minimum_size = Vector2(270, 0)
	context_popup.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.10, 0.09, 0.08, 0.97), Color(0.78, 0.62, 0.34), 18, 2, 16, 14)
	)
	ui_layer.add_child(context_popup)

	context_vbox = VBoxContainer.new()
	context_vbox.add_theme_constant_override("separation", 8)
	context_popup.add_child(context_vbox)


func _on_speech_bubble_triggered(speaker_node: Node3D, speaker_name: String, text: String, duration: float) -> void:
	active_bubble_node = speaker_node
	active_bubble_timer = duration
	speech_speaker_lbl.text = "📜 " + speaker_name
	speech_text_lbl.text = "“%s”" % text
	speech_bubble_panel.reset_size()


func _on_hover_entity_updated(entity: Node3D) -> void:
	current_hover_node = entity
	if not is_instance_valid(entity):
		hover_pill_panel.visible = false
		return

	if entity is NPC3D:
		var n := entity as NPC3D
		var badge := "★ " if n.is_quest_target else ""
		hover_pill_lbl.text = "%s%s  •  %s" % [badge, n.npc_name, n.role_title]
	elif entity is Interactable3D:
		var o := entity as Interactable3D
		if o.action_id == "home_chest":
			hover_pill_lbl.text = "🧰 %s  •  Ev Stoğu & 4x4 Sandık" % o.display_label
		elif o.action_id == "player_market_stall":
			hover_pill_lbl.text = "⚖ %s  •  Satış & Pazarlık" % o.display_label
		elif o.action_id == "fishing_spot":
			hover_pill_lbl.text = "🎣 %s  •  Fare & Klavye ile Balık Tut" % o.display_label
		elif o.action_id == "farm_plot_station":
			hover_pill_lbl.text = "🌾 %s  •  Ürün Seç, Sula & Hasat Et" % o.display_label
		elif o.action_id == "production_bench":
			hover_pill_lbl.text = "⚒ %s  •  Ürün Üret" % o.display_label
		else:
			var q_tag := "★ " if o.is_quest_target else ""
			hover_pill_lbl.text = "%s%s" % [q_tag, o.display_label]
	hover_pill_panel.reset_size()


func _on_right_click_menu_opened(target_node: Node3D, screen_pos: Vector2, world_pos: Vector3) -> void:
	if sim_window.is_open() or modal_backdrop.visible or storage_backdrop.visible or market_backdrop.visible or offer_backdrop.visible or fishing_backdrop.visible or farm_backdrop.visible:
		return

	for c in context_vbox.get_children():
		c.queue_free()

	if target_node is NPC3D:
		var npc := target_node as NPC3D
		var title := _make_label(npc.npc_name, 17, Color(1.0, 0.90, 0.45), 3)
		context_vbox.add_child(title)
		var sub := _make_label(npc.role_title, 12, Color(0.68, 0.88, 1.0), 2)
		context_vbox.add_child(sub)

		var btn_talk := Button.new()
		btn_talk.text = "💬 Yanına Yürü ve Konuş"
		_style_button(btn_talk, Color(0.16, 0.44, 0.28), Color(0.45, 0.94, 0.64), 14, 12)
		btn_talk.pressed.connect(func():
			context_popup.visible = false
			world_controller.command_player_walk_to(npc.global_position, npc)
		)
		context_vbox.add_child(btn_talk)

		var btn_inspect := Button.new()
		btn_inspect.text = "🔍 Kimdir? (Bilgi Balonu)"
		_style_button(btn_inspect, Color(0.14, 0.28, 0.42), Color(0.42, 0.82, 1.0), 14, 12)
		btn_inspect.pressed.connect(func():
			context_popup.visible = false
			_on_speech_bubble_triggered(npc, npc.npc_name, npc.bio_note + " — " + npc.get_random_ambient_line(), 5.5)
		)
		context_vbox.add_child(btn_inspect)

	elif target_node is Interactable3D:
		var obj := target_node as Interactable3D
		var o_title := _make_label(obj.display_label, 16, Color(0.48, 0.92, 1.0), 3)
		o_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		o_title.custom_minimum_size = Vector2(240, 0)
		context_vbox.add_child(o_title)

		var btn_act := Button.new()
		if obj.action_id == "home_chest":
			btn_act.text = "🧰 Ev Sandığı & Stoğu Aç"
		elif obj.action_id == "player_market_stall":
			btn_act.text = "⚖ Pazar Tezgâhını Aç"
		elif obj.action_id == "fishing_spot":
			btn_act.text = "🎣 Olta At (Balık Tut)"
		elif obj.action_id == "farm_plot_station":
			btn_act.text = "🌾 Tarla İşle ve Ürün Seç"
		elif obj.action_id == "production_bench":
			btn_act.text = "⚒ Yanına Yürü ve Ürün Üret"
		else:
			btn_act.text = "⚒ Yanına Yürü ve Müdahale Et"
		_style_button(btn_act, Color(0.56, 0.32, 0.08), Color(1.0, 0.82, 0.30), 14, 12)
		btn_act.pressed.connect(func():
			context_popup.visible = false
			world_controller.command_player_walk_to(obj.global_position, obj)
		)
		context_vbox.add_child(btn_act)

		var btn_info := Button.new()
		btn_info.text = "🔍 Yapıyı İncele"
		_style_button(btn_info, Color(0.14, 0.26, 0.38), Color(0.42, 0.80, 0.98), 14, 12)
		btn_info.pressed.connect(func():
			context_popup.visible = false
			_show_toast("🔍 %s: %s" % [obj.display_label, obj.inspect_desc])
		)
		context_vbox.add_child(btn_info)

	else:
		# Zemine sağ tıklandığında hızlı aksiyon menüsü
		var g_title := _make_label("📍 Köy Konum İşlemleri", 15, Color(0.95, 0.88, 0.55), 3)
		context_vbox.add_child(g_title)

		var btn_walk := Button.new()
		btn_walk.text = "🚶 Bu Noktaya Yürü"
		_style_button(btn_walk, Color(0.14, 0.42, 0.28), Color(0.42, 0.92, 0.62), 14, 12)
		btn_walk.pressed.connect(func():
			context_popup.visible = false
			world_controller.command_player_walk_to(world_pos, null)
		)
		context_vbox.add_child(btn_walk)

		var btn_bag := Button.new()
		btn_bag.text = "🎒 Çantayı Aç [I]"
		_style_button(btn_bag, Color(0.18, 0.26, 0.42), Color(0.46, 0.78, 1.0), 14, 12)
		btn_bag.pressed.connect(func():
			context_popup.visible = false
			_open_storage_window(false)
		)
		context_vbox.add_child(btn_bag)

		var btn_mkt := Button.new()
		btn_mkt.text = "⚖ Pazar Tezgâhını Aç [P]"
		_style_button(btn_mkt, Color(0.50, 0.30, 0.08), Color(1.0, 0.80, 0.30), 14, 12)
		btn_mkt.pressed.connect(func():
			context_popup.visible = false
			_open_market_window()
		)
		context_vbox.add_child(btn_mkt)

	var btn_cancel := Button.new()
	btn_cancel.text = "✖ Kapat"
	_style_button(btn_cancel, Color(0.18, 0.16, 0.20), Color(0.50, 0.48, 0.56), 13, 12)
	btn_cancel.pressed.connect(func(): context_popup.visible = false)
	context_vbox.add_child(btn_cancel)

	context_popup.visible = true
	context_popup.reset_size()
	var vp_sz := get_viewport().get_visible_rect().size
	context_popup.position = Vector2(
		clampf(screen_pos.x + 8.0, 12.0, vp_sz.x - 295.0),
		clampf(screen_pos.y + 8.0, 12.0, vp_sz.y - 240.0)
	)


# =============================================================================
# 2. GRİDLİ ENVANTER (4x5 = 20 BÖLME) VE GRİDLİ EV SANDIĞI (4x4 = 16 BÖLME)
# =============================================================================
func _build_grid_storage_window() -> void:
	storage_backdrop = ColorRect.new()
	storage_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	storage_backdrop.color = Color(0.03, 0.04, 0.07, 0.76)
	storage_backdrop.visible = false
	ui_layer.add_child(storage_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	storage_backdrop.add_child(center)

	storage_card = PanelContainer.new()
	storage_card.custom_minimum_size = Vector2(860, 520)
	storage_card.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.07, 0.09, 0.14, 0.98), Color(0.94, 0.78, 0.34), 22, 2, 24, 20)
	)
	center.add_child(storage_card)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 14)
	storage_card.add_child(root_vb)

	# Başlık Şeridi
	var hdr_hb := HBoxContainer.new()
	root_vb.add_child(hdr_hb)

	var hdr_lbl := _make_label("🎒 DÖNEM İKMAL ÇANTASI VE EV SANDIĞI (GRİD ENVANTER)", 21, Color(1.0, 0.92, 0.56), 4)
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_hb.add_child(hdr_lbl)

	var close_btn := Button.new()
	close_btn.text = "✖ Kapat [I / ESC]"
	_style_button(close_btn, Color(0.36, 0.14, 0.16), Color(0.90, 0.42, 0.42), 14, 12)
	close_btn.pressed.connect(_close_storage_window)
	hdr_hb.add_child(close_btn)

	var sub_hint := _make_label("Sol Tık: Seç / Taşı   •   Sağ Tık: Hızlı Aktar / Kullan", 13, Color(0.76, 0.88, 0.98), 1)
	root_vb.add_child(sub_hint)

	# Evde Eşya Stoğu & Pasif Kuraklık Koruması Çubuğu
	var stock_bar := PanelContainer.new()
	stock_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.12, 0.10, 0.96), Color(0.32, 0.86, 0.56), 12, 1, 12, 8))
	root_vb.add_child(stock_bar)
	var st_hb := HBoxContainer.new()
	st_hb.add_theme_constant_override("separation", 10)
	stock_bar.add_child(st_hb)

	chest_stock_lbl = _make_label("🛡 Ev Stoğu: 0 Su • 0 Gıda", 13, Color(0.62, 0.98, 0.76), 1)
	chest_stock_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_hb.add_child(chest_stock_lbl)

	var btn_store_all := Button.new()
	btn_store_all.text = "⬇ Erzakı Eve Depola"
	_style_button(btn_store_all, Color(0.14, 0.34, 0.48), Color(0.42, 0.82, 1.0), 12, 10)
	btn_store_all.pressed.connect(func():
		var cnt := GameData.store_all_consumables_to_chest()
		_show_toast("🧰 %d kalem erzak ev stoğuna aktarıldı!" % cnt if cnt > 0 else "Çantada depolanacak erzak yok.")
		_refresh_storage_grids_ui()
	)
	st_hb.add_child(btn_store_all)

	var btn_emerg := Button.new()
	btn_emerg.text = "🚨 Acil Stok Dağıt"
	_style_button(btn_emerg, Color(0.50, 0.28, 0.06), Color(1.0, 0.78, 0.30), 12, 10)
	btn_emerg.pressed.connect(func():
		var res := GameData.distribute_home_stockpile_emergency()
		_show_toast(str(res.get("msg", "")))
		_refresh_storage_grids_ui()
	)
	st_hb.add_child(btn_emerg)

	# Yan Yana İki Grid: Solda 4x4 Ev Sandığı, Sağda 4x5 Oyuncu Çantası
	var grids_hb := HBoxContainer.new()
	grids_hb.add_theme_constant_override("separation", 26)
	grids_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	grids_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(grids_hb)

	# Sol: Ev Sandığı (4x4 Grid)
	chest_section_box = VBoxContainer.new()
	chest_section_box.add_theme_constant_override("separation", 10)
	grids_hb.add_child(chest_section_box)

	var chest_hdr_hb := HBoxContainer.new()
	chest_section_box.add_child(chest_hdr_hb)
	var chest_title := _make_label("🧰 EV SANDIĞI (4x4 Grid)", 17, Color(1.0, 0.84, 0.36), 3)
	chest_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chest_hdr_hb.add_child(chest_title)

	var btn_loot_all := Button.new()
	btn_loot_all.text = "Tümünü Al ➡"
	_style_button(btn_loot_all, Color(0.14, 0.42, 0.28), Color(0.42, 0.92, 0.62), 12, 10)
	btn_loot_all.pressed.connect(func():
		for ci in range(GameData.CHEST_SIZE):
			if GameData.home_chest_slots[ci] != null:
				GameData.transfer_chest_to_inventory(ci)
		_refresh_storage_grids_ui()
	)
	chest_hdr_hb.add_child(btn_loot_all)

	var chest_frame := PanelContainer.new()
	chest_frame.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.08, 0.06, 0.96), Color(0.76, 0.56, 0.26), 16, 2, 12, 12))
	chest_section_box.add_child(chest_frame)

	chest_grid = GridContainer.new()
	chest_grid.columns = GameData.CHEST_COLS
	chest_grid.add_theme_constant_override("h_separation", 8)
	chest_grid.add_theme_constant_override("v_separation", 8)
	chest_frame.add_child(chest_grid)

	# Sağ: Oyuncu Çantası (4x5 Grid)
	var inv_section_box := VBoxContainer.new()
	inv_section_box.add_theme_constant_override("separation", 10)
	grids_hb.add_child(inv_section_box)

	var inv_title := _make_label("🎒 OYUNCU ÇANTASI (4x5 Grid — 20 Bölme)", 17, Color(0.48, 0.92, 1.0), 3)
	inv_section_box.add_child(inv_title)

	var inv_frame := PanelContainer.new()
	inv_frame.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.08, 0.13, 0.96), Color(0.32, 0.78, 0.98), 16, 2, 12, 12))
	inv_section_box.add_child(inv_frame)

	inv_grid = GridContainer.new()
	inv_grid.columns = GameData.INV_COLS
	inv_grid.add_theme_constant_override("h_separation", 8)
	inv_grid.add_theme_constant_override("v_separation", 8)
	inv_frame.add_child(inv_grid)

	# Alt Seçili Eşya Ayrıntı ve Kullanım Çubuğu
	var detail_bar := PanelContainer.new()
	detail_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.06, 0.10, 0.98), Color(0.42, 0.56, 0.74), 16, 1, 16, 12))
	root_vb.add_child(detail_bar)

	var det_hb := HBoxContainer.new()
	det_hb.add_theme_constant_override("separation", 14)
	detail_bar.add_child(det_hb)

	item_detail_icon = TextureRect.new()
	item_detail_icon.custom_minimum_size = Vector2(56, 56)
	item_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	det_hb.add_child(item_detail_icon)

	var det_vb := VBoxContainer.new()
	det_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	det_vb.add_theme_constant_override("separation", 4)
	det_hb.add_child(det_vb)

	item_detail_title = _make_label("Bir eşya bölmesine tıklayın", 16, Color(1.0, 0.92, 0.58), 3)
	det_vb.add_child(item_detail_title)

	item_detail_desc = _make_label("Eşyaları çantanız ile evinizdeki sandık arasında taşıyabilir veya erzak/su kaplarını kullanabilirsiniz.", 13, Color(0.92, 0.94, 0.98), 2)
	item_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	det_vb.add_child(item_detail_desc)

	btn_transfer_item = Button.new()
	btn_transfer_item.text = "⇄ Aktar"
	btn_transfer_item.visible = false
	_style_button(btn_transfer_item, Color(0.16, 0.34, 0.52), Color(0.45, 0.84, 1.0), 14, 12)
	btn_transfer_item.pressed.connect(_on_transfer_selected_item_pressed)
	det_hb.add_child(btn_transfer_item)

	btn_use_item = Button.new()
	btn_use_item.text = "✨ Kullan"
	btn_use_item.visible = false
	_style_button(btn_use_item, Color(0.14, 0.48, 0.26), Color(0.45, 0.96, 0.64), 14, 12)
	btn_use_item.pressed.connect(_on_use_selected_item_pressed)
	det_hb.add_child(btn_use_item)


func _on_home_chest_opened(_chest_node: Interactable3D) -> void:
	_open_storage_window(true)


func _open_storage_window(with_chest: bool) -> void:
	context_popup.visible = false
	is_chest_mode = with_chest
	selected_slot_index = -1
	chest_section_box.visible = with_chest
	world_controller.set_chest_lid_visual(with_chest)
	world_controller.set_dialogue_pause(true)
	storage_backdrop.visible = true
	_refresh_storage_grids_ui()


func _close_storage_window() -> void:
	storage_backdrop.visible = false
	selected_slot_index = -1
	world_controller.set_chest_lid_visual(false)
	world_controller.set_dialogue_pause(false)


func _refresh_storage_grids_ui() -> void:
	if chest_grid == null or inv_grid == null:
		return

	for c in chest_grid.get_children():
		c.queue_free()
	for c in inv_grid.get_children():
		c.queue_free()

	for ci in range(GameData.CHEST_SIZE):
		chest_grid.add_child(_create_grid_slot_cell(true, ci, GameData.home_chest_slots[ci]))

	for ii in range(GameData.INV_SIZE):
		inv_grid.add_child(_create_grid_slot_cell(false, ii, GameData.inventory_slots[ii]))

	if chest_stock_lbl:
		var st := GameData.get_home_stockpile_summary()
		chest_stock_lbl.text = "🛡 Ev Kiler Stoğu: 💧 %d Su  •  🌾 %d Gıda  •  Kuraklık Koruması: -%%%d" % [
			int(st["water_items"]), int(st["food_items"]), int(st["protection_pct"])
		]

	_refresh_item_inspector_bar()


func _create_grid_slot_cell(is_chest: bool, slot_idx: int, entry) -> PanelContainer:
	var is_selected := (selected_slot_index == slot_idx and selected_slot_is_chest == is_chest)
	var cell := PanelContainer.new()
	cell.custom_minimum_size = Vector2(72, 72)
	cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var bg_col := Color(0.14, 0.11, 0.08, 0.95) if is_chest else Color(0.09, 0.13, 0.19, 0.95)
	var brd_col := Color(0.45, 0.36, 0.24) if is_chest else Color(0.28, 0.44, 0.62)
	if entry != null:
		brd_col = Color(0.86, 0.68, 0.32) if is_chest else Color(0.38, 0.78, 0.96)
	if is_selected:
		bg_col = Color(0.24, 0.32, 0.22, 0.98)
		brd_col = Color(0.48, 1.0, 0.68)

	cell.add_theme_stylebox_override("panel", _make_panel_style(bg_col, brd_col, 12, 2 if is_selected else 1, 6, 6))

	if entry != null:
		var item_id: String = entry["id"]
		var qty := int(entry["qty"])
		var def := GameData.get_item_def(item_id)

		var icon_rect := TextureRect.new()
		icon_rect.texture = GameData.get_item_icon(item_id)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon_rect)

		cell.tooltip_text = "%s (x%d)\n%s" % [def["name"], qty, def["desc"]]

		var qty_lbl := _make_label("x%d" % qty, 12, Color(1.0, 0.95, 0.72), 3)
		qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		qty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		qty_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cell.add_child(qty_lbl)

	cell.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_handle_grid_slot_left_click(is_chest, slot_idx)
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				_handle_grid_slot_right_click(is_chest, slot_idx)
	)
	return cell


func _handle_grid_slot_left_click(is_chest: bool, slot_idx: int) -> void:
	var target_arr: Array = GameData.home_chest_slots if is_chest else GameData.inventory_slots
	if selected_slot_index == -1:
		if target_arr[slot_idx] != null:
			selected_slot_is_chest = is_chest
			selected_slot_index = slot_idx
			_refresh_storage_grids_ui()
	else:
		if selected_slot_is_chest == is_chest and selected_slot_index == slot_idx:
			selected_slot_index = -1
			_refresh_storage_grids_ui()
		else:
			GameData.swap_grid_slots(selected_slot_is_chest, selected_slot_index, is_chest, slot_idx)
			selected_slot_is_chest = is_chest
			selected_slot_index = slot_idx
			_refresh_storage_grids_ui()


func _handle_grid_slot_right_click(is_chest: bool, slot_idx: int) -> void:
	if is_chest:
		if GameData.transfer_chest_to_inventory(slot_idx):
			selected_slot_index = -1
	else:
		if is_chest_mode:
			if GameData.transfer_inventory_to_chest(slot_idx):
				selected_slot_index = -1
		else:
			_use_item_in_simulation(slot_idx)


func _refresh_item_inspector_bar() -> void:
	if selected_slot_index < 0:
		item_detail_icon.texture = null
		item_detail_title.text = "Bir eşya bölmesine tıklayın"
		item_detail_desc.text = "Sol Tık: Seç / Başka bölmeye taşı   •   Sağ Tık: Sandık<->Çanta hızlı aktar veya Eşyayı Kullan."
		btn_use_item.visible = false
		btn_transfer_item.visible = false
		return

	var arr: Array = GameData.home_chest_slots if selected_slot_is_chest else GameData.inventory_slots
	if selected_slot_index >= arr.size() or arr[selected_slot_index] == null:
		selected_slot_index = -1
		_refresh_item_inspector_bar()
		return

	var entry: Dictionary = arr[selected_slot_index]
	var def := GameData.get_item_def(entry["id"])
	item_detail_icon.texture = GameData.get_item_icon(entry["id"])
	item_detail_title.text = "%s  [%s]  (Adet: %d)" % [def["name"], def["category"], int(entry["qty"])]
	item_detail_desc.text = def["desc"]

	btn_use_item.visible = (not selected_slot_is_chest) and bool(def.get("usable", false))
	btn_transfer_item.visible = is_chest_mode
	if is_chest_mode:
		btn_transfer_item.text = "➡ Çantaya Al" if selected_slot_is_chest else "⬅ Sandığa Koy"


func _on_transfer_selected_item_pressed() -> void:
	if selected_slot_index < 0:
		return
	if selected_slot_is_chest:
		GameData.transfer_chest_to_inventory(selected_slot_index)
	else:
		GameData.transfer_inventory_to_chest(selected_slot_index)
	selected_slot_index = -1
	_refresh_storage_grids_ui()


func _on_use_selected_item_pressed() -> void:
	if selected_slot_index < 0 or selected_slot_is_chest:
		return
	_use_item_in_simulation(selected_slot_index)


## Eşya artık anında tükenmez: yeme, içme veya kullanma sahnesi açılır.
func _use_item_in_simulation(slot_idx: int) -> void:
	selected_slot_index = -1
	var entry = GameData.inventory_slots[slot_idx]
	if entry == null:
		return
	if not bool(GameData.get_item_def(entry["id"]).get("usable", false)):
		_show_toast("🎒 " + GameData.use_inventory_item(slot_idx))
		return
	sim_window.open_use(slot_idx, _refresh_storage_grids_ui)


# =============================================================================
# 3. ESTETİK, SADE VE FERAH GİRİŞ EKRANI + KARAKTER SEÇİMİ
# =============================================================================
func _build_menu_screen() -> void:
	menu_screen = Control.new()
	menu_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(menu_screen)

	# Tam ekran Nano Banana panoramik sanat eseri
	var bg_tex := TextureRect.new()
	bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_tex.texture = GameData.load_texture_safe(GameData.HERO_BANNER_PATH)
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	menu_screen.add_child(bg_tex)

	# Sol tarafa sinematik yumuşak koyu geçiş (sağdaki su kemerleri ve gün batımı cam gibi net görünür)
	var grad := Gradient.new()
	grad.set_color(0, Color(0.04, 0.04, 0.05, 0.88))
	grad.set_color(1, Color(0.04, 0.04, 0.05, 0.0))
	grad.add_point(0.44, Color(0.05, 0.05, 0.06, 0.62))
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 512
	gtex.height = 64
	gtex.fill = GradientTexture2D.FILL_LINEAR
	gtex.fill_from = Vector2(0.0, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)

	var vignette := TextureRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.texture = gtex
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	menu_screen.add_child(vignette)

	# Sol yaslı zarif cam-obsidyen başlık alanı
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	margin.offset_right = 620
	margin.add_theme_constant_override("margin_left", 68)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 44)
	margin.add_theme_constant_override("margin_bottom", 44)
	menu_screen.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vb)

	# Altın Güneş & Su Damlası Arma
	var crest_hb := HBoxContainer.new()
	crest_hb.add_theme_constant_override("separation", 14)
	vb.add_child(crest_hb)

	var crest := TextureRect.new()
	crest.texture = GameData.load_texture_safe("res://assets/textures/icons/icon_emblem_crest.svg")
	crest.custom_minimum_size = Vector2(72, 72)
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest_hb.add_child(crest)

	var overline := _make_label("TARİHSEL 3D İKLİM YOLCULUĞU\nMÖ 1200  —  GÜNÜMÜZ", 13, Color(1.0, 0.84, 0.36), 3)
	overline.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crest_hb.add_child(overline)

	# Ferah, etkileyici iki satırlık ana başlık
	var title := _make_label("ÇAĞLAR BOYUNCA\nKURAKLIKLAR", 48, Color(1.0, 1.0, 1.0), 6)
	vb.add_child(title)

	# İnce altın ayırıcı çizgi
	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(240, 3)
	divider.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	divider.color = Color(0.96, 0.76, 0.28, 0.92)
	vb.add_child(divider)

	# Tek cümlelik sade, şiirsel alt başlık (yazı yoğunluğu yok)
	var sub := _make_label("Suyun, toprağın ve medeniyetlerin hayatta kalma mücadelesi.", 18, Color(0.94, 0.96, 0.98), 4)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(sub)

	# 4 sade antik bronz çağ rozeti
	var pills := HBoxContainer.new()
	pills.add_theme_constant_override("separation", 8)
	vb.add_child(pills)
	for era_lbl in ["İlk Çağ", "Orta Çağ", "Yeni Çağ", "Günümüz"]:
		var pill := PanelContainer.new()
		pill.custom_minimum_size = Vector2(88, 34)
		pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.10, 0.08, 0.92), Color(0.76, 0.60, 0.34), 12, 1, 12, 6))
		pills.add_child(pill)
		var pl := _make_label(era_lbl, 12, Color(0.94, 0.86, 0.68), 1)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pill.add_child(pl)

	# 3 zarif oyma taş & bronz buton
	var btn_box := VBoxContainer.new()
	btn_box.add_theme_constant_override("separation", 12)
	btn_box.custom_minimum_size = Vector2(360, 0)
	btn_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(btn_box)

	var btn_start := Button.new()
	btn_start.text = "▶   Yolculuğa Başla"
	btn_start.custom_minimum_size = Vector2(360, 54)
	_style_button(btn_start, Color(0.46, 0.28, 0.10, 0.96), Color(0.92, 0.74, 0.36), 18, 16)
	btn_start.pressed.connect(func():
		GameData.reset_campaign()
		allow_free_era_browse = false
		_open_character_select()
	)
	btn_box.add_child(btn_start)

	var btn_browse := Button.new()
	btn_browse.text = "🏛   Çağları Keşfet"
	btn_browse.custom_minimum_size = Vector2(360, 48)
	_style_button(btn_browse, Color(0.18, 0.16, 0.14, 0.94), Color(0.76, 0.60, 0.34), 16, 16)
	btn_browse.pressed.connect(func():
		GameData.reset_campaign()
		allow_free_era_browse = true
		_open_character_select()
	)
	btn_box.add_child(btn_browse)

	var btn_free := Button.new()
	btn_free.text = "🕊   Serbest Alan (Süresiz, Görevsiz Gezinti)"
	btn_free.custom_minimum_size = Vector2(360, 48)
	_style_button(btn_free, Color(0.14, 0.26, 0.34, 0.95), Color(0.46, 0.78, 0.94), 15, 16)
	btn_free.pressed.connect(func():
		GameData.reset_campaign()
		GameData.free_mode = true
		allow_free_era_browse = true
		_open_character_select()
	)
	btn_box.add_child(btn_free)

	var btn_online_menu := Button.new()
	btn_online_menu.text = "🌐   Online Çok Oyunculu (Oda Kur / Katıl)"
	btn_online_menu.custom_minimum_size = Vector2(360, 48)
	_style_button(btn_online_menu, Color(0.14, 0.28, 0.22, 0.95), Color(0.46, 0.84, 0.66), 15, 16)
	btn_online_menu.pressed.connect(_open_online_window)
	btn_box.add_child(btn_online_menu)
	btn_online_menu.visible = not OS.has_feature("web") # Tarayıcı oda kuramaz

	var btn_help := Button.new()
	btn_help.text = "📜   Oynanış Rehberi"
	btn_help.custom_minimum_size = Vector2(360, 42)
	_style_button(btn_help, Color(0.14, 0.13, 0.12, 0.90), Color(0.62, 0.52, 0.36), 14, 16)
	btn_help.pressed.connect(_show_how_to_play_modal)
	btn_box.add_child(btn_help)


func _build_character_select_screen() -> void:
	select_screen = Control.new()
	select_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(select_screen)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.05, 0.08, 1.0)
	select_screen.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	select_screen.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	margin.add_child(root_vb)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	root_vb.add_child(top_bar)

	var btn_back := Button.new()
	btn_back.text = "⬅ Ana Menü"
	_style_button(btn_back, Color(0.16, 0.17, 0.22), Color(0.60, 0.64, 0.72), 14, 12)
	btn_back.pressed.connect(func(): _show_screen("menu"))
	top_bar.add_child(btn_back)

	era_tabs_box = HBoxContainer.new()
	era_tabs_box.add_theme_constant_override("separation", 8)
	era_tabs_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(era_tabs_box)

	lineage_lbl = _make_label("Medeniyet Soy Kütüğü: 1. Kuşak", 14, Color(0.42, 0.98, 0.68), 3)
	top_bar.add_child(lineage_lbl)

	var era_header := PanelContainer.new()
	era_header.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.08, 0.12, 0.98), Color(0.92, 0.72, 0.26), 18, 2, 16, 12))
	root_vb.add_child(era_header)

	var era_hb := HBoxContainer.new()
	era_hb.add_theme_constant_override("separation", 18)
	era_header.add_child(era_hb)

	var banner_frame := PanelContainer.new()
	banner_frame.add_theme_stylebox_override("panel", _make_panel_style(Color(0.03, 0.03, 0.05), Color(0.76, 0.60, 0.26), 12, 1, 2, 2))
	era_hb.add_child(banner_frame)

	era_banner_rect = TextureRect.new()
	era_banner_rect.custom_minimum_size = Vector2(270, 125)
	era_banner_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	era_banner_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	banner_frame.add_child(era_banner_rect)

	var era_info_vb := VBoxContainer.new()
	era_info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	era_info_vb.add_theme_constant_override("separation", 5)
	era_hb.add_child(era_info_vb)

	era_badge_lbl = _make_label("", 13, Color(1.0, 0.84, 0.30), 3)
	era_info_vb.add_child(era_badge_lbl)

	era_title_lbl = _make_label("", 23, Color(1.0, 1.0, 1.0), 4)
	era_info_vb.add_child(era_title_lbl)

	era_context_lbl = _make_label("", 14, Color(0.94, 0.95, 0.97), 3)
	era_context_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	era_info_vb.add_child(era_context_lbl)

	var body_hb := HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 14)
	root_vb.add_child(body_hb)

	char_cards_box = HBoxContainer.new()
	char_cards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	char_cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	char_cards_box.add_theme_constant_override("separation", 12)
	body_hb.add_child(char_cards_box)

	var preview_panel := PanelContainer.new()
	preview_panel.custom_minimum_size = Vector2(375, 0)
	preview_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.12, 0.99), Color(0.32, 0.86, 1.0), 18, 2, 14, 12))
	body_hb.add_child(preview_panel)

	var prev_vb := VBoxContainer.new()
	prev_vb.add_theme_constant_override("separation", 6)
	preview_panel.add_child(prev_vb)

	var prev_tag := _make_label("AYRINTILI 3D KARAKTER VE KÖY ÖNİZLEME", 13, Color(0.38, 0.90, 1.0), 3)
	prev_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prev_vb.add_child(prev_tag)

	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(330, 195)
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prev_vb.add_child(svc)

	preview_viewport = SubViewport.new()
	preview_viewport.own_world_3d = true
	preview_viewport.transparent_bg = false
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(preview_viewport)

	_setup_preview_3d_stage()

	preview_name_lbl = _make_label("", 19, Color(1.0, 1.0, 1.0), 4)
	preview_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prev_vb.add_child(preview_name_lbl)

	preview_spec_lbl = _make_label("", 13, Color(0.45, 0.98, 0.68), 3)
	preview_spec_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_spec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prev_vb.add_child(preview_spec_lbl)

	var zone_box := PanelContainer.new()
	zone_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.05, 0.08, 0.98), Color(0.45, 0.62, 0.82), 12, 1, 10, 8))
	prev_vb.add_child(zone_box)

	preview_zones_lbl = _make_label("", 12, Color(0.95, 0.97, 1.0), 3)
	preview_zones_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	zone_box.add_child(preview_zones_lbl)

	preview_bio_lbl = _make_label("", 12, Color(0.90, 0.92, 0.96), 3)
	preview_bio_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prev_vb.add_child(preview_bio_lbl)

	start_mission_btn = Button.new()
	start_mission_btn.text = "▶ BU KARAKTERİN 3D MEKANINA GİR"
	start_mission_btn.custom_minimum_size = Vector2(0, 48)
	_style_button(start_mission_btn, Color(0.12, 0.48, 0.25), Color(0.40, 0.96, 0.60), 15, 14)
	start_mission_btn.pressed.connect(_start_selected_character_mission)
	prev_vb.add_child(start_mission_btn)


func _setup_preview_3d_stage() -> void:
	var p_root := Node3D.new()
	preview_viewport.add_child(p_root)

	var p_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.09, 0.11, 0.16)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.92, 0.86)
	env.ambient_light_energy = 0.90
	p_env.environment = env
	p_root.add_child(p_env)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-30.0, 35.0, 0.0)
	key_light.light_energy = 1.32
	p_root.add_child(key_light)

	var pedestal := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.85
	cyl.bottom_radius = 0.98
	cyl.height = 0.16
	pedestal.mesh = cyl
	pedestal.material_override = CharacterMeshBuilder.make_mat(Color(0.36, 0.34, 0.32), 0.7)
	pedestal.position = Vector3(0.0, -0.08, 0.0)
	p_root.add_child(pedestal)

	preview_rig_holder = Node3D.new()
	p_root.add_child(preview_rig_holder)

	var cam := Camera3D.new()
	cam.fov = 42.0
	cam.current = true
	p_root.add_child(cam)
	cam.position = Vector3(0.0, 1.25, 3.35)
	cam.rotation_degrees = Vector3(-4.0, 0.0, 0.0)


func _open_character_select() -> void:
	_show_screen("select")
	_refresh_character_select_ui()


func _refresh_character_select_ui() -> void:
	var era := GameData.get_current_era()
	era_banner_rect.texture = GameData.load_texture_safe(era.get("banner", GameData.HERO_BANNER_PATH))
	era_badge_lbl.text = "%s  •  %s  •  CANLI KÖY, TIKLAMAYLA YÜRÜME VE GRİDLİ EV SANDIĞI" % [era["number"], era["dates"]]
	era_title_lbl.text = era["title"]
	era_context_lbl.text = era["historical_context"]

	if GameData.lineage_history.is_empty():
		lineage_lbl.text = "Medeniyet Soy Kütüğü: 1. Kuşak Başlangıcı"
	else:
		lineage_lbl.text = "Miras Bonusu: +%.0f Su / +%.0f Gıda / +%.0f Düzen (%d Çağ Aşıldı)" % [
			GameData.legacy_water_bonus, GameData.legacy_food_bonus, GameData.legacy_order_bonus, GameData.lineage_history.size()
		]

	for c in era_tabs_box.get_children():
		c.queue_free()

	for idx in range(GameData.eras.size()):
		var e_item: Dictionary = GameData.eras[idx]
		var tab := Button.new()
		var unlocked := allow_free_era_browse or (idx == GameData.current_era_index)
		var completed := idx < GameData.current_era_index and not allow_free_era_browse
		if completed:
			tab.text = "✔ " + e_item["number"]
		elif idx == GameData.current_era_index:
			tab.text = "★ " + e_item["number"]
		else:
			tab.text = ("🔓 " if allow_free_era_browse else "🔒 ") + e_item["number"]
		tab.disabled = not unlocked
		var is_cur := (idx == GameData.current_era_index)
		_style_button(
			tab,
			Color(0.55, 0.30, 0.06) if is_cur else Color(0.14, 0.16, 0.22),
			Color(1.0, 0.82, 0.28) if is_cur else Color(0.42, 0.46, 0.56),
			13, 12
		)
		var captured_idx := idx
		tab.pressed.connect(func():
			GameData.current_era_index = captured_idx
			GameData.selected_char_index = 0
			_refresh_character_select_ui()
		)
		era_tabs_box.add_child(tab)

	var chars: Array = era["characters"]
	if GameData.is_character_erased(chars[GameData.selected_char_index]["id"]):
		for i in range(chars.size()):
			if not GameData.is_character_erased(chars[i]["id"]):
				GameData.selected_char_index = i
				break

	for c in char_cards_box.get_children():
		c.queue_free()

	for i in range(chars.size()):
		var ch: Dictionary = chars[i]
		var wp: Dictionary = ch.get("world_profile", {})
		var is_sel := (i == GameData.selected_char_index)
		var is_erased := GameData.is_character_erased(ch["id"])

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL

		var border_col := Color(1.0, 0.84, 0.26) if is_sel else Color(0.36, 0.40, 0.50)
		var bg_col := Color(0.10, 0.12, 0.18, 0.99) if is_sel else Color(0.06, 0.07, 0.11, 0.98)
		if is_erased:
			border_col = Color(0.84, 0.20, 0.22)
			bg_col = Color(0.13, 0.06, 0.07, 0.98)
		card.add_theme_stylebox_override("panel", _make_panel_style(bg_col, border_col, 18, 3 if is_sel else 1, 12, 10))
		char_cards_box.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 6)
		card.add_child(cvb)

		var badge := _make_label(ch["role_badge"], 12, Color(1.0, 0.84, 0.30) if not is_erased else Color(1.0, 0.45, 0.45), 3)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cvb.add_child(badge)

		var port_wrap := PanelContainer.new()
		port_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		port_wrap.add_theme_stylebox_override("panel", _make_panel_style(Color(0.03, 0.03, 0.05), border_col, 12, 1, 2, 2))
		cvb.add_child(port_wrap)

		var port := TextureRect.new()
		port.texture = GameData.load_texture_safe(ch["portrait"])
		port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		port.custom_minimum_size = Vector2(0, 165)
		if is_erased:
			port.modulate = Color(0.35, 0.24, 0.24, 0.9)
		port_wrap.add_child(port)

		if is_erased:
			var stamp_plate := PanelContainer.new()
			stamp_plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			stamp_plate.add_theme_stylebox_override("panel", _make_panel_style(Color(0.18, 0.03, 0.04, 0.96), Color(1.0, 0.30, 0.30), 10, 2, 10, 8))
			port_wrap.add_child(stamp_plate)
			var stamp := _make_label("✖ TARİHTEN SİLİNDİ", 18, Color(1.0, 0.36, 0.36), 4)
			stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			stamp_plate.add_child(stamp)

		var cname := _make_label(ch["name"], 18, Color(1.0, 1.0, 1.0), 4)
		cname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cvb.add_child(cname)

		var work_chip := PanelContainer.new()
		work_chip.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.06, 0.09, 0.98), Color(0.24, 0.56, 0.74), 10, 1, 8, 5))
		cvb.add_child(work_chip)
		var work_lbl := _make_label("⚒ %s\n🏠 %s (+Sandık)" % [wp.get("work_title", ""), wp.get("home_title", "")], 11, Color(0.56, 0.92, 1.0), 3)
		work_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		work_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		work_chip.add_child(work_lbl)

		var st: Dictionary = ch["start_stats"]
		var stats_lbl := _make_label("💧 Su: %d   🌾 Gıda: %d   ⚖ Düzen: %d" % [int(st["water"]), int(st["food"]), int(st["order"])], 13, Color(0.95, 0.97, 1.0), 3)
		stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cvb.add_child(stats_lbl)

		var sel_btn := Button.new()
		if is_erased:
			sel_btn.text = "✖ TARİHTEN SİLİNDİ"
			sel_btn.disabled = true
			_style_button(sel_btn, Color(0.24, 0.08, 0.08), Color(0.72, 0.22, 0.22), 14, 12)
		elif is_sel:
			sel_btn.text = "✔ SEÇİLİ KARAKTER"
			_style_button(sel_btn, Color(0.58, 0.32, 0.06), Color(1.0, 0.84, 0.28), 14, 12)
		else:
			sel_btn.text = "KARAKTERİ VE MEKANI SEÇ"
			_style_button(sel_btn, Color(0.16, 0.19, 0.26), Color(0.52, 0.58, 0.70), 14, 12)

		var idx_capture := i
		sel_btn.pressed.connect(func():
			GameData.selected_char_index = idx_capture
			_refresh_character_select_ui()
		)
		cvb.add_child(sel_btn)

	_update_3d_character_preview()


func _update_3d_character_preview() -> void:
	var ch := GameData.get_selected_character()
	var wp: Dictionary = ch.get("world_profile", {})
	var erased := GameData.is_character_erased(ch["id"])

	if preview_rig:
		preview_rig.queue_free()
	preview_rig = CharacterMeshBuilder.build_character(ch["costume_style"])
	preview_rig_holder.add_child(preview_rig)

	preview_name_lbl.text = ch["name"]
	preview_spec_lbl.text = "Uzmanlık: " + ch["specialty"]
	preview_zones_lbl.text = "🏠 Konaklama & Ev Sandığı: %s\n⚒ Çalışma Alanı: %s\n🏛 Toplumsal Meydan (NPC'ler): %s" % [
		wp.get("home_title", ""), wp.get("work_title", ""), wp.get("social_title", "")
	]
	preview_bio_lbl.text = ch["bio"]

	start_mission_btn.disabled = erased
	if erased:
		start_mission_btn.text = "✖ BU KARAKTER TARİHTEN SİLİNDİ"
	else:
		start_mission_btn.text = "▶ %s MEKANINA GİR" % ch["name"].to_upper()


func _start_selected_character_mission() -> void:
	var ch := GameData.get_selected_character()
	if GameData.is_character_erased(ch["id"]):
		return

	_show_screen("hud")
	hud_portrait.texture = GameData.load_texture_safe(ch["portrait"])
	hud_char_lbl.text = ch["name"]
	var era := GameData.get_current_era()
	hud_era_lbl.text = "%s (%s)" % [era["title"], era["dates"]]
	world_controller.load_active_era_mission()
	if GameData.free_mode:
		lbl_quest_step.text = "🕊 SERBEST ALAN"
		lbl_quest_hint.text = "Süre ve görev yok. Şehri gez, balık tut, tarla ek, üret, sat; istediğin zaman Menü'den çık."
		_show_toast("Serbest Alan: kuraklık sayacı durdu, tarihten silinme yok. Keyfini çıkar!")
		return
	_show_toast("Evinin önünde başladın! Sol Tık ile yürü ve konuş, Sağ Tık ile menü aç, yanındaki Ev Sandığından erzaklarını yönet.")


# =============================================================================
# 4. 3D OYNANIŞ HUD EKRANI (ÇANTA BUTONU + YUMUŞAK TASARIM)
# =============================================================================
func _build_hud_screen() -> void:
	hud_screen = Control.new()
	hud_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(hud_screen)

	var top_panel := PanelContainer.new()
	top_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_panel.offset_left = 10
	top_panel.offset_right = -10
	top_panel.offset_top = 8
	top_panel.offset_bottom = 80
	top_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.07, 0.06, 0.96), Color(0.76, 0.60, 0.34), 16, 2, 12, 7))
	hud_screen.add_child(top_panel)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 9)
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_panel.add_child(top_hb)

	hud_portrait = TextureRect.new()
	hud_portrait.custom_minimum_size = Vector2(46, 46)
	hud_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hud_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	top_hb.add_child(hud_portrait)

	var id_vb := VBoxContainer.new()
	id_vb.custom_minimum_size = Vector2(185, 0)
	id_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_child(id_vb)

	hud_char_lbl = _make_label("", 14, Color(0.97, 0.94, 0.86), 1)
	hud_char_lbl.clip_text = true
	id_vb.add_child(hud_char_lbl)

	hud_era_lbl = _make_label("", 10, Color(0.86, 0.72, 0.44), 1)
	hud_era_lbl.clip_text = true
	id_vb.add_child(hud_era_lbl)

	bar_water = ProgressBar.new()
	_style_bar(bar_water, Color(0.24, 0.58, 0.78))
	lbl_water = _make_label("65%", 11, Color(0.95, 0.93, 0.88), 1)
	top_hb.add_child(_wrap_stat_widget("💧 SU", bar_water, lbl_water, Color(0.64, 0.84, 0.96)))

	bar_food = ProgressBar.new()
	_style_bar(bar_food, Color(0.80, 0.60, 0.24))
	lbl_food = _make_label("65%", 11, Color(0.95, 0.93, 0.88), 1)
	top_hb.add_child(_wrap_stat_widget("🌾 GIDA", bar_food, lbl_food, Color(0.92, 0.78, 0.46)))

	bar_order = ProgressBar.new()
	_style_bar(bar_order, Color(0.36, 0.66, 0.44))
	lbl_order = _make_label("70%", 11, Color(0.95, 0.93, 0.88), 1)
	top_hb.add_child(_wrap_stat_widget("⚖ DÜZEN", bar_order, lbl_order, Color(0.68, 0.88, 0.72)))

	var timer_box := PanelContainer.new()
	timer_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.11, 0.08, 0.95), Color(0.76, 0.56, 0.30), 12, 1, 9, 5))
	top_hb.add_child(timer_box)
	lbl_timer = _make_label("⏳ 03:00", 13, Color(0.96, 0.88, 0.72), 1)
	var time_vb := VBoxContainer.new()
	time_vb.add_theme_constant_override("separation", 0)
	timer_box.add_child(time_vb)
	time_vb.add_child(lbl_timer)
	lbl_clock = _make_label("", 11, Color(0.80, 0.86, 0.98), 1)
	time_vb.add_child(lbl_clock)

	var coin_box := PanelContainer.new()
	coin_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.12, 0.08, 0.95), Color(0.82, 0.66, 0.34), 12, 1, 9, 5))
	top_hb.add_child(coin_box)
	var coin_hb := HBoxContainer.new()
	coin_hb.add_theme_constant_override("separation", 5)
	coin_box.add_child(coin_hb)
	var coin_ic := TextureRect.new()
	coin_ic.texture = GameData.load_texture_safe("res://assets/textures/icons/icon_coin.svg")
	coin_ic.custom_minimum_size = Vector2(18, 18)
	coin_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_hb.add_child(coin_ic)
	lbl_coins = _make_label("120", 13, Color(0.96, 0.86, 0.54), 1)
	coin_hb.add_child(lbl_coins)

	# Tüm HUD butonları uyumlu antik taş & bronz estetiğinde (gökkuşağı renk karmaşası yok, taşma yok!)
	var hud_btn_bg := Color(0.18, 0.15, 0.12)
	var hud_btn_border := Color(0.76, 0.60, 0.34)

	var btn_fish_hud := Button.new()
	btn_fish_hud.text = "◈ Balık"
	_style_button(btn_fish_hud, hud_btn_bg, hud_btn_border, 12, 10, 10, 6)
	btn_fish_hud.pressed.connect(_open_fishing_window)
	top_hb.add_child(btn_fish_hud)

	var btn_farm_hud := Button.new()
	btn_farm_hud.text = "❖ Tarla"
	_style_button(btn_farm_hud, hud_btn_bg, hud_btn_border, 12, 10, 10, 6)
	btn_farm_hud.pressed.connect(_open_farm_window)
	top_hb.add_child(btn_farm_hud)

	var btn_mkt_hud := Button.new()
	btn_mkt_hud.text = "⚖ Pazar"
	_style_button(btn_mkt_hud, Color(0.28, 0.20, 0.11), Color(0.86, 0.68, 0.36), 12, 10, 10, 6)
	btn_mkt_hud.pressed.connect(_open_market_window)
	top_hb.add_child(btn_mkt_hud)

	var btn_bag_hud := Button.new()
	btn_bag_hud.text = "⛁ Çanta"
	_style_button(btn_bag_hud, hud_btn_bg, hud_btn_border, 12, 10, 8, 6)
	btn_bag_hud.pressed.connect(func(): _open_storage_window(false))
	top_hb.add_child(btn_bag_hud)

	btn_online_hud = Button.new()
	btn_online_hud.text = "🌐 Online"
	_style_button(btn_online_hud, Color(0.14, 0.28, 0.22), Color(0.46, 0.84, 0.66), 12, 10, 8, 6)
	btn_online_hud.pressed.connect(_open_online_window)
	top_hb.add_child(btn_online_hud)
	btn_online_hud.visible = not OS.has_feature("web")

	var btn_retreat := Button.new()
	btn_retreat.text = "🏛 Menü"
	_style_button(btn_retreat, Color(0.14, 0.13, 0.12), Color(0.62, 0.52, 0.36), 12, 10, 8, 6)
	btn_retreat.pressed.connect(func():
		world_controller.mission_running = false
		_open_character_select()
	)
	top_hb.add_child(btn_retreat)

	# Sağ Üst Bölge Levhası (Oyma Taş & Bronz)
	var zone_panel := PanelContainer.new()
	zone_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	zone_panel.offset_left = -360
	zone_panel.offset_right = -12
	zone_panel.offset_top = 86
	zone_panel.offset_bottom = 124
	zone_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.08, 0.07, 0.92), Color(0.74, 0.58, 0.32), 14, 1, 12, 5))
	hud_screen.add_child(zone_panel)

	lbl_zone_banner = _make_label("🏠 KONAKLAMA MAHALLESİ", 11, Color(0.94, 0.86, 0.66), 1)
	lbl_zone_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_zone_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	zone_panel.add_child(lbl_zone_banner)

	# Sağ Üst Canlı Büyük Şehir Mini-Haritası (Radar) + Hızlı Seyahat Butonları
	var map_card := PanelContainer.new()
	map_card.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	map_card.offset_left = -226
	map_card.offset_right = -12
	map_card.offset_top = 130
	map_card.offset_bottom = 356
	map_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.07, 0.06, 0.94), Color(0.76, 0.60, 0.34), 14, 1, 10, 8))
	hud_screen.add_child(map_card)

	var map_vb := VBoxContainer.new()
	map_vb.add_theme_constant_override("separation", 5)
	map_card.add_child(map_vb)

	var map_hdr := _make_label("🧭 ŞEHİR RADARI & HIZLI GEÇİŞ", 10, Color(0.94, 0.84, 0.58), 1)
	map_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_vb.add_child(map_hdr)

	var map_center := CenterContainer.new()
	map_vb.add_child(map_center)
	var mm := CityMinimapControl.new()
	mm.world_controller = world_controller
	city_minimap = mm
	map_center.add_child(mm)

	var ft_grid := GridContainer.new()
	ft_grid.columns = 3
	ft_grid.add_theme_constant_override("h_separation", 4)
	ft_grid.add_theme_constant_override("v_separation", 4)
	map_vb.add_child(ft_grid)

	for ft_item in [
		["Ev", "home"], ["İş", "work"], ["Pazar", "market"],
		["Meydan", "social"], ["Sarnıç", "basin"], ["Tarla", "farm"]
	]:
		var fb := Button.new()
		fb.text = str(ft_item[0])
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_button(fb, Color(0.16, 0.14, 0.12), Color(0.72, 0.58, 0.34), 10, 8, 5, 3)
		var z_key: String = str(ft_item[1])
		fb.pressed.connect(func(): world_controller.fast_travel_to_zone(z_key))
		ft_grid.add_child(fb)

	# Sol Alt Canlı Online İttifak Sohbet Kutusu (Yazılan mesaj 3D karakterin üzerinde parşömen balonu da açar!)
	hud_chat_panel = PanelContainer.new()
	hud_chat_panel.visible = not OS.has_feature("web")
	hud_chat_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hud_chat_panel.offset_left = 12
	hud_chat_panel.offset_right = 338
	hud_chat_panel.offset_top = -178
	hud_chat_panel.offset_bottom = -50
	hud_chat_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.07, 0.06, 0.90), Color(0.68, 0.54, 0.32), 14, 1, 10, 8))
	hud_screen.add_child(hud_chat_panel)

	var chat_vb := VBoxContainer.new()
	chat_vb.add_theme_constant_override("separation", 4)
	hud_chat_panel.add_child(chat_vb)

	hud_chat_log = RichTextLabel.new()
	hud_chat_log.bbcode_enabled = true
	hud_chat_log.scroll_following = true
	hud_chat_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hud_chat_log.custom_minimum_size = Vector2(0, 66)
	hud_chat_log.add_theme_font_size_override("normal_font_size", 11)
	hud_chat_log.append_text("[color=#d8c394]🌐 Online İttifak Sohbeti — Oda kurup arkadaşlarınla aynı şehirde oynayabilirsin.[/color]\n")
	chat_vb.add_child(hud_chat_log)

	var chat_hb := HBoxContainer.new()
	chat_hb.add_theme_constant_override("separation", 5)
	chat_vb.add_child(chat_hb)

	hud_chat_input = LineEdit.new()
	hud_chat_input.placeholder_text = "Şehre mesaj yaz [Enter]..."
	hud_chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_chat_input.add_theme_font_size_override("font_size", 11)
	hud_chat_input.text_submitted.connect(func(txt: String):
		if txt.strip_edges() != "":
			MultiplayerManager.send_chat_message(txt)
			hud_chat_input.clear()
		hud_chat_input.release_focus()
	)
	chat_hb.add_child(hud_chat_input)

	var btn_send_chat := Button.new()
	btn_send_chat.text = "Gönder"
	_style_button(btn_send_chat, Color(0.24, 0.18, 0.10), Color(0.80, 0.64, 0.34), 11, 8, 8, 4)
	btn_send_chat.pressed.connect(func():
		if hud_chat_input.text.strip_edges() != "":
			MultiplayerManager.send_chat_message(hud_chat_input.text)
			hud_chat_input.clear()
		hud_chat_input.release_focus()
	)
	chat_hb.add_child(btn_send_chat)

	# Sol Üst Parşömen Görev Levhası (Gerçekçi Tarihsel Parşömen!)
	var quest_panel := PanelContainer.new()
	quest_panel.position = Vector2(12, 88)
	quest_panel.custom_minimum_size = Vector2(395, 84)
	quest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_panel.add_theme_stylebox_override("panel", _make_parchment_style(16, 11))
	hud_screen.add_child(quest_panel)

	var qvb := VBoxContainer.new()
	qvb.add_theme_constant_override("separation", 4)
	quest_panel.add_child(qvb)

	lbl_quest_step = _make_ink_label("📜 AKTİF GÖREV (1 / 5)", 12, Color(0.48, 0.25, 0.08))
	qvb.add_child(lbl_quest_step)

	lbl_quest_hint = _make_ink_label("", 13, Color(0.16, 0.10, 0.05))
	lbl_quest_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_quest_hint.custom_minimum_size = Vector2(365, 0)
	qvb.add_child(lbl_quest_hint)

	# Alt Merkez Etkileşim Kapsülü
	btn_interact_prompt = Button.new()
	btn_interact_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	btn_interact_prompt.offset_left = -230
	btn_interact_prompt.offset_right = 230
	btn_interact_prompt.offset_top = -108
	btn_interact_prompt.offset_bottom = -58
	btn_interact_prompt.visible = false
	_style_button(btn_interact_prompt, Color(0.56, 0.32, 0.06, 0.96), Color(1.0, 0.86, 0.30), 16, 18)
	btn_interact_prompt.pressed.connect(func(): world_controller.trigger_player_interact_from_ui())
	hud_screen.add_child(btn_interact_prompt)

	# Toast Kutusu
	toast_panel = PanelContainer.new()
	toast_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast_panel.offset_left = -350
	toast_panel.offset_right = 350
	toast_panel.offset_top = -168
	toast_panel.offset_bottom = -118
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.12, 0.95), Color(1.0, 0.82, 0.32), 18, 2, 16, 10))
	hud_screen.add_child(toast_panel)

	toast_lbl = _make_label("", 14, Color(1.0, 0.96, 0.84), 3)
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_panel.add_child(toast_lbl)

	# Alt Kontrol İpucu Şeridi
	var ctrl_bar := PanelContainer.new()
	ctrl_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ctrl_bar.offset_left = 14
	ctrl_bar.offset_right = -14
	ctrl_bar.offset_top = -44
	ctrl_bar.offset_bottom = -8
	ctrl_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.05, 0.09, 0.90), Color(0.38, 0.44, 0.54), 14, 1, 12, 5))
	hud_screen.add_child(ctrl_bar)

	var ctrl_lbl := _make_label(
		"Sol Tık / WASD: Yürü   •   Sağ Tık: Menü   •   Q/R: Kamera   •   I: Çanta   •   P: Pazar   •   ESC: Kapat",
		12, Color(0.92, 0.95, 1.0), 1
	)
	ctrl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctrl_bar.add_child(ctrl_lbl)


func _wrap_stat_widget(caption: String, bar: ProgressBar, val_lbl: Label, col: Color) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	var hb := HBoxContainer.new()
	var cap_l := _make_label(caption, 11, col, 3)
	cap_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(cap_l)
	hb.add_child(val_lbl)
	vb.add_child(hb)
	vb.add_child(bar)
	return vb


func _on_stats_changed(w: float, f: float, o: float, t_left: float) -> void:
	if bar_water:
		bar_water.value = w
		lbl_water.text = "%d%%" % int(round(w))
	if bar_food:
		bar_food.value = f
		lbl_food.text = "%d%%" % int(round(f))
	if bar_order:
		bar_order.value = o
		lbl_order.text = "%d%%" % int(round(o))
	if lbl_timer:
		var secs := int(ceil(t_left))
		lbl_timer.text = "⏳ Süresiz" if GameData.free_mode else "⏳ %02d:%02d" % [secs / 60, secs % 60]


func _on_current_zone_changed(zone_text: String) -> void:
	if lbl_zone_banner:
		lbl_zone_banner.text = zone_text


func _on_quest_updated(step_idx: int, total_steps: int, hint: String, _target_id: String) -> void:
	if lbl_quest_step:
		lbl_quest_step.text = "📜 AKTİF GÖREV (%d / %d)" % [step_idx, total_steps]
	if lbl_quest_hint:
		lbl_quest_hint.text = hint


func _on_nearby_prompt_updated(txt: String, vis: bool) -> void:
	if btn_interact_prompt:
		btn_interact_prompt.text = "⚡ " + txt
		btn_interact_prompt.visible = vis


func _show_toast(msg: String) -> void:
	if toast_panel and toast_lbl:
		toast_lbl.text = msg
		toast_panel.visible = true
		toast_timer = 4.2
	if hud_screen and hud_screen.visible and (msg.contains("+") or msg.contains("🐟") or msg.contains("🌾") or msg.contains("💰")):
		_spawn_floating_feedback(msg, Color(0.54, 1.0, 0.72) if msg.contains("+") else Color(1.0, 0.90, 0.44))


func _spawn_floating_feedback(msg: String, col: Color) -> void:
	if ui_layer == null:
		return
	var lbl := _make_label(msg, 17, col, 2)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := get_viewport().get_visible_rect().size
	lbl.position = Vector2(vp.x * 0.5 - 190.0, vp.y * 0.36)
	lbl.custom_minimum_size = Vector2(380.0, 0.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_layer.add_child(lbl)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 64.0, 1.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 1.55).set_delay(0.35)
	tw.chain().tween_callback(lbl.queue_free)


# =============================================================================
# 5. YUMUŞAK KONUŞMA BALONU TARZI DİYALOG, MÜDAHALE VE SONUÇ MODALLARI
# =============================================================================
func _build_modal_layer() -> void:
	modal_backdrop = ColorRect.new()
	modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_backdrop.color = Color(0.02, 0.03, 0.06, 0.78)
	modal_backdrop.visible = false
	ui_layer.add_child(modal_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_backdrop.add_child(center)

	modal_card = PanelContainer.new()
	modal_card.custom_minimum_size = Vector2(760, 320)
	modal_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.09, 0.14, 0.98), Color(0.96, 0.80, 0.34), 24, 2, 24, 20))
	center.add_child(modal_card)

	modal_vbox = VBoxContainer.new()
	modal_vbox.add_theme_constant_override("separation", 14)
	modal_card.add_child(modal_vbox)


func _clear_modal(border_col: Color = Color(0.96, 0.80, 0.34)) -> void:
	context_popup.visible = false
	for c in modal_vbox.get_children():
		c.queue_free()
	modal_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.09, 0.14, 0.98), border_col, 24, 2, 24, 20))
	modal_backdrop.visible = true


func _format_deltas(d: Dictionary) -> String:
	var parts: Array[String] = []
	for k in [["water", "💧 Su"], ["food", "🌾 Gıda"], ["order", "⚖ Düzen"]]:
		var val := int(d.get(k[0], 0))
		if val > 0:
			parts.append("%s +%d" % [k[1], val])
		elif val < 0:
			parts.append("%s %d" % [k[1], val])
	return "  |  ".join(parts) if not parts.is_empty() else "Denge Korundu"


func _on_dialogue_opened(npc_data: Dictionary, quest_step: Dictionary) -> void:
	active_dialogue_npc = npc_data
	_clear_modal(Color(1.0, 0.82, 0.34))

	var tag := _make_label("💬 İKİLİ DİYALOG (1. TUR)  •  %s" % npc_data.get("role_title", ""), 13, Color(1.0, 0.84, 0.36), 1)
	modal_vbox.add_child(tag)

	var speaker := _make_label(npc_data.get("name", "NPC"), 22, Color(1.0, 1.0, 1.0), 2)
	modal_vbox.add_child(speaker)

	var bubble_box := PanelContainer.new()
	bubble_box.add_theme_stylebox_override("panel", _make_parchment_style(20, 14))
	modal_vbox.add_child(bubble_box)

	var prompt_lbl := _make_ink_label(quest_step.get("prompt", ""), 15, Color(0.16, 0.10, 0.05))
	prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_lbl.custom_minimum_size = Vector2(700, 0)
	bubble_box.add_child(prompt_lbl)

	# 4 Seçenekli Genişletilmiş Stratejik Kararlar (Adil + Pazar Hazinesi + Çanta Paylaşımı + Sert)
	var choices := GameData.build_complex_dialogue_turn1(quest_step, str(npc_data.get("id", "npc_farmer")))
	var choices_box := VBoxContainer.new()
	choices_box.add_theme_constant_override("separation", 8)
	modal_vbox.add_child(choices_box)

	for idx in range(choices.size()):
		var opt: Dictionary = choices[idx]
		var req_c := int(opt.get("requires_coins", 0))
		var req_i: String = str(opt.get("requires_item", ""))
		var can_afford := true
		var lock_hint := ""
		if req_c > 0 and GameData.coins < req_c:
			can_afford = false
			lock_hint = " (Yetersiz Sikke)"
		if req_i != "" and GameData.count_inventory_item(req_i) <= 0:
			can_afford = false
			lock_hint = " (Çantada Yok)"

		var btn := Button.new()
		var risk_note := " • Risk %d/%d" % [world_controller.risky_decisions + 1, world_controller.MAX_RISKY_DECISIONS] if opt.get("risky", false) else ""
		btn.text = "[%s]  %s%s" % [str(opt.get("tag", "Seçenek")) + risk_note, str(opt.get("text", "")), lock_hint]
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(710, 48)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.disabled = not can_afford
		_style_button(btn, Color(0.12, 0.18, 0.28) if can_afford else Color(0.15, 0.13, 0.16), Color(0.76, 0.64, 0.34), 14, 14)
		var cap_opt: Dictionary = opt
		btn.pressed.connect(func(): _show_dialogue_turn2(cap_opt))
		choices_box.add_child(btn)


## Riskli karardan sonra muhatap ikinci tura oturmaz; sonuç doğrudan yaşanır.
## Tüccar, usta ve mahalle büyüğüyle tek turluk konuşma (seçeneklerin sırası her seferinde değişir)
func _on_talk_opened(npc: NPC3D, step: Dictionary) -> void:
	_clear_modal(Color(1.0, 0.82, 0.34))
	modal_vbox.add_child(_make_label("💬 SOHBET  •  %s" % npc.role_title, 13, Color(1.0, 0.84, 0.36), 1))
	modal_vbox.add_child(_make_label(npc.npc_name, 22, Color(1.0, 1.0, 1.0), 2))
	var bubble_box := PanelContainer.new()
	bubble_box.add_theme_stylebox_override("panel", _make_parchment_style(20, 14))
	modal_vbox.add_child(bubble_box)
	var ask := _make_ink_label(step["talk"][0], 16, Color(0.16, 0.10, 0.05))
	ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ask.custom_minimum_size = Vector2(700, 0)
	bubble_box.add_child(ask)
	var order := [0, 1, 2]
	order.shuffle()
	for rank in order:
		var btn := Button.new()
		btn.text = step["talk"][rank + 1][0]
		btn.set_meta("sira", rank)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(710, 48)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_button(btn, Color(0.12, 0.18, 0.28), Color(0.76, 0.64, 0.34), 15, 14)
		btn.pressed.connect(func(): _show_talk_outcome(npc, step, rank))
		modal_vbox.add_child(btn)


func _show_talk_outcome(npc: NPC3D, step: Dictionary, rank: int) -> void:
	var d := world_controller.apply_talk_choice(step, rank)
	var col: Color = [Color(0.45, 0.98, 0.70), Color(1.0, 0.86, 0.48), Color(1.0, 0.50, 0.40)][rank]
	_clear_modal(col)
	modal_vbox.add_child(_make_label(["✔ İYİ KARAR", "◈ İDARE EDER", "✖ KÖTÜ KARAR"][rank], 14, col, 1))
	modal_vbox.add_child(_make_label(npc.npc_name, 22, Color(1.0, 1.0, 1.0), 2))
	var body := _make_label(step["talk"][rank + 1][1], 17, Color(0.96, 0.97, 1.0), 1)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(700, 0)
	modal_vbox.add_child(body)
	modal_vbox.add_child(_make_label("Sonuç:  " + _format_deltas(d), 15, col, 1))
	var btn := Button.new()
	btn.text = "GÖREVE DEVAM ET  ➔"
	btn.custom_minimum_size = Vector2(260, 46)
	_style_button(btn, Color(0.12, 0.42, 0.56), Color(0.38, 0.88, 1.0), 15, 14)
	btn.pressed.connect(func():
		modal_backdrop.visible = false
		world_controller.advance_quest_step_after_popup()
	)
	modal_vbox.add_child(btn)


func _show_risky_outcome(opt: Dictionary) -> void:
	var result := world_controller.apply_risky_choice(opt)
	var speaker_name: String = str(active_dialogue_npc.get("name", "NPC"))
	var doomed := world_controller.is_doomed_by_risk()
	_clear_modal(Color(0.92, 0.24, 0.24))

	modal_vbox.add_child(_make_label("✖ %s SENDEN YÜZ ÇEVİRDİ" % speaker_name.to_upper(), 19, Color(1.0, 0.45, 0.40), 2))
	var rep := _make_label(str(result.get("reply", "")), 16, Color(1.0, 1.0, 1.0), 1)
	rep.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rep.custom_minimum_size = Vector2(700, 0)
	modal_vbox.add_child(rep)
	modal_vbox.add_child(_make_label("Etki:  " + _format_deltas(result), 15, Color(1.0, 0.62, 0.52), 1))

	var left := world_controller.MAX_RISKY_DECISIONS - world_controller.risky_decisions
	var warn_txt := "⚠ Halkın sabrı tükendi. Tarih senin hakkında kararını verdi." if doomed else "⚠ Riskli karar %d / %d — %d riskli karar daha alırsan TARİHTEN SİLİNİRSİN." % [world_controller.risky_decisions, world_controller.MAX_RISKY_DECISIONS, left]
	modal_vbox.add_child(_make_label(warn_txt, 15, Color(1.0, 0.82, 0.40), 1))

	var btn := Button.new()
	btn.text = "TARİHİN HÜKMÜ  ➔" if doomed else "SONUCUNA KATLAN  ➔"
	btn.custom_minimum_size = Vector2(240, 46)
	_style_button(btn, Color(0.46, 0.14, 0.12), Color(0.94, 0.40, 0.36), 15, 14)
	btn.pressed.connect(func():
		modal_backdrop.visible = false
		if doomed:
			world_controller.erase_by_risk()
		else:
			world_controller.advance_quest_step_after_popup()
	)
	modal_vbox.add_child(btn)


func _show_dialogue_turn2(turn1_opt: Dictionary) -> void:
	if turn1_opt.get("risky", false):
		_show_risky_outcome(turn1_opt)
		return
	var res1 := world_controller.apply_complex_dialogue_choice(turn1_opt)
	var npc_name: String = str(active_dialogue_npc.get("name", "NPC"))
	var npc_id: String = str(active_dialogue_npc.get("id", "npc_farmer"))
	var turn2_data := GameData.build_complex_dialogue_turn2(npc_id, npc_name)

	_clear_modal(Color(0.36, 0.88, 1.0))

	modal_vbox.add_child(_make_label("💬 İKİLİ DİYALOG (2. TUR — İLERİ PLANLAMA)", 13, Color(0.48, 0.92, 1.0), 1))

	var rep_lbl := _make_label("%s: “%s”  (%s)" % [npc_name, str(res1.get("reply", "")), _format_deltas(res1)], 14, Color(0.64, 0.98, 0.76), 1)
	rep_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rep_lbl.custom_minimum_size = Vector2(700, 0)
	modal_vbox.add_child(rep_lbl)

	var q2_box := PanelContainer.new()
	q2_box.add_theme_stylebox_override("panel", _make_parchment_style(18, 13))
	modal_vbox.add_child(q2_box)
	var q2_lbl := _make_ink_label(str(turn2_data.get("question", "")), 15, Color(0.16, 0.10, 0.05))
	q2_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q2_lbl.custom_minimum_size = Vector2(700, 0)
	q2_box.add_child(q2_lbl)

	var c2_box := VBoxContainer.new()
	c2_box.add_theme_constant_override("separation", 8)
	modal_vbox.add_child(c2_box)

	for opt2 in turn2_data.get("choices", []):
		var d_opt: Dictionary = opt2
		var btn2 := Button.new()
		btn2.text = "[%s]  %s" % [str(d_opt.get("tag", "Strateji")), str(d_opt.get("text", ""))]
		btn2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn2.custom_minimum_size = Vector2(710, 48)
		btn2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_button(btn2, Color(0.13, 0.22, 0.30), Color(0.42, 0.84, 1.0), 14, 14)
		btn2.pressed.connect(func(): _show_dialogue_final_outcome(npc_name, d_opt))
		c2_box.add_child(btn2)


func _show_dialogue_final_outcome(speaker_name: String, turn2_opt: Dictionary) -> void:
	var result := world_controller.apply_complex_dialogue_choice(turn2_opt)
	_clear_modal(Color(0.36, 0.96, 0.62))

	modal_vbox.add_child(_make_label("✔ %s İLE ANLAŞMA TAMAMLANDI" % speaker_name.to_upper(), 19, Color(0.48, 0.98, 0.70), 2))
	var rep := _make_label(str(result.get("reply", "")), 16, Color(1.0, 1.0, 1.0), 1)
	rep.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rep.custom_minimum_size = Vector2(700, 0)
	modal_vbox.add_child(rep)

	modal_vbox.add_child(_make_label("Toplam Etki:  " + _format_deltas(result), 15, Color(0.52, 0.98, 0.72), 1))

	var cont_btn := Button.new()
	cont_btn.text = "GÖREVE DEVAM ET  ➔"
	cont_btn.custom_minimum_size = Vector2(240, 46)
	_style_button(cont_btn, Color(0.12, 0.46, 0.26), Color(0.42, 0.94, 0.60), 15, 14)
	cont_btn.pressed.connect(func():
		modal_backdrop.visible = false
		world_controller.advance_quest_step_after_popup()
	)
	modal_vbox.add_child(cont_btn)


func _show_dialogue_outcome(speaker_name: String, choice_idx: int) -> void:
	var result := world_controller.apply_dialogue_choice(choice_idx)
	_clear_modal(Color(0.36, 0.88, 1.0))

	var hdr := _make_label("💬 %s — YANIT" % speaker_name, 20, Color(0.48, 0.92, 1.0), 2)
	modal_vbox.add_child(hdr)

	var rep := _make_label(result.get("reply", ""), 16, Color(1.0, 1.0, 1.0), 1)
	rep.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rep.custom_minimum_size = Vector2(700, 0)
	modal_vbox.add_child(rep)

	var net := int(result.get("water", 0)) + int(result.get("food", 0)) + int(result.get("order", 0))
	var delta_lbl := _make_label("Etki:  " + _format_deltas(result), 15, Color(0.45, 0.98, 0.66) if net >= 0 else Color(1.0, 0.44, 0.42), 1)
	modal_vbox.add_child(delta_lbl)

	var cont_btn := Button.new()
	cont_btn.text = "DEVAM ET  ➔"
	cont_btn.custom_minimum_size = Vector2(240, 46)
	_style_button(cont_btn, Color(0.12, 0.46, 0.26), Color(0.42, 0.94, 0.60), 15, 14)
	cont_btn.pressed.connect(func():
		modal_backdrop.visible = false
		world_controller.advance_quest_step_after_popup()
	)
	modal_vbox.add_child(cont_btn)


func _on_object_action_completed(title: String, desc: String, deltas: Dictionary) -> void:
	_clear_modal(Color(0.30, 0.94, 0.64))

	var tag := _make_label("⚒ ÇALIŞMA VE SU MÜHENDİSLİĞİ TAMAMLANDI", 13, Color(0.45, 0.98, 0.70), 3)
	modal_vbox.add_child(tag)

	var hdr := _make_label(title, 23, Color(1.0, 1.0, 1.0), 4)
	modal_vbox.add_child(hdr)

	var body := _make_label(desc, 16, Color(0.96, 0.97, 1.0), 3)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(700, 0)
	modal_vbox.add_child(body)

	var dl := _make_label("Kazanım:  " + _format_deltas(deltas), 15, Color(0.45, 0.98, 0.66), 3)
	modal_vbox.add_child(dl)

	var btn := Button.new()
	btn.text = "GÖREVE DEVAM ET  ➔"
	btn.custom_minimum_size = Vector2(260, 46)
	_style_button(btn, Color(0.12, 0.42, 0.56), Color(0.38, 0.88, 1.0), 15, 14)
	btn.pressed.connect(func():
		modal_backdrop.visible = false
		world_controller.advance_quest_step_after_popup()
	)
	modal_vbox.add_child(btn)


func _on_era_victory_achieved() -> void:
	var finished_era := GameData.get_current_era()
	var finished_char := GameData.get_selected_character()
	var has_next_era := GameData.record_era_victory_and_advance()

	_clear_modal(Color(0.36, 0.96, 0.58))

	var banner := TextureRect.new()
	banner.texture = GameData.load_texture_safe(finished_era.get("banner", GameData.HERO_BANNER_PATH))
	banner.custom_minimum_size = Vector2(710, 180)
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	modal_vbox.add_child(banner)

	var hdr_txt := "✔ KURAKLIK AŞILDI! MEDENİYETİNİZ BİR SONRAKİ ÇAĞA TAŞINDI!" if has_next_era else "🏆 İLK ÇAĞ'DAN GÜNÜMÜZE TÜM KÜRESEL KURAKLIKLARI AŞTINIZ!"
	var hdr := _make_label(hdr_txt, 22, Color(0.45, 1.0, 0.68), 4)
	modal_vbox.add_child(hdr)

	var chron := _make_label("%s (%s)\n%s" % [finished_char["name"], finished_era["dates"], finished_era["victory_chronicle"]], 15, Color(1.0, 1.0, 1.0), 3)
	chron.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chron.custom_minimum_size = Vector2(700, 0)
	modal_vbox.add_child(chron)

	var lin_text := "TARİHSEL SOY ZİNCİRİ:\n"
	for item in GameData.lineage_history:
		lin_text += "• %s (%s) — %s [Su:%d%% Gıda:%d%% Düzen:%d%%]\n" % [
			item["era_title"], item["era_dates"], item["char_name"], item["water"], item["food"], item["order"]
		]
	var lin_lbl := _make_label(lin_text.strip_edges(), 13, Color(1.0, 0.86, 0.38), 3)
	modal_vbox.add_child(lin_lbl)

	var btn := Button.new()
	if has_next_era:
		var next_era := GameData.get_current_era()
		btn.text = "▶ SONRAKİ ÇAĞA GEÇ: %s (%s)" % [next_era["number"], next_era["dates"]]
		_style_button(btn, Color(0.12, 0.50, 0.28), Color(0.45, 0.98, 0.64), 16, 16)
		btn.pressed.connect(func():
			modal_backdrop.visible = false
			_open_character_select()
		)
	else:
		btn.text = "🏛 ANA MENÜYE DÖN (ZAFER TAMAMLANDI)"
		_style_button(btn, Color(0.56, 0.32, 0.06), Color(1.0, 0.84, 0.30), 16, 16)
		btn.pressed.connect(func():
			modal_backdrop.visible = false
			_show_screen("menu")
		)
	btn.custom_minimum_size = Vector2(440, 50)
	modal_vbox.add_child(btn)


func _on_history_erased(failure_reason: String) -> void:
	var era := GameData.get_current_era()
	var ch := GameData.get_selected_character()
	var all_gone := GameData.are_all_era_characters_erased(GameData.current_era_index)

	_clear_modal(Color(0.92, 0.24, 0.24))

	var ext_img := TextureRect.new()
	ext_img.texture = GameData.load_texture_safe(GameData.EXTINCTION_BANNER_PATH)
	ext_img.custom_minimum_size = Vector2(710, 190)
	ext_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ext_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	modal_vbox.add_child(ext_img)

	var hdr := _make_label("✖ TARİHTEN SİLİNDİNİZ! — %s" % ch["name"].to_upper(), 24, Color(1.0, 0.38, 0.36), 5)
	modal_vbox.add_child(hdr)

	var reason_lbl := _make_label(failure_reason, 15, Color(1.0, 0.84, 0.80), 3)
	reason_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reason_lbl.custom_minimum_size = Vector2(700, 0)
	modal_vbox.add_child(reason_lbl)

	var hist_lbl := _make_label("TARİHSEL ÇÖKÜŞ KRONİĞİ:\n" + era.get("collapse_chronicle", ""), 14, Color(0.95, 0.95, 0.96), 3)
	hist_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hist_lbl.custom_minimum_size = Vector2(700, 0)
	modal_vbox.add_child(hist_lbl)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	modal_vbox.add_child(hb)

	if not all_gone:
		var btn_other := Button.new()
		btn_other.text = "BU ÇAĞDA HAYATTA KALAN DİĞER KARAKTERİ SEÇ"
		btn_other.custom_minimum_size = Vector2(350, 46)
		_style_button(btn_other, Color(0.55, 0.28, 0.06), Color(1.0, 0.76, 0.28), 14, 14)
		btn_other.pressed.connect(func():
			modal_backdrop.visible = false
			_open_character_select()
		)
		hb.add_child(btn_other)

	var btn_reset := Button.new()
	btn_reset.text = "YENİ TARİHSEL ZAMAN ÇİZGİSİ BAŞLAT (İLK ÇAĞ)"
	btn_reset.custom_minimum_size = Vector2(340, 46)
	_style_button(btn_reset, Color(0.36, 0.12, 0.12), Color(0.92, 0.36, 0.36), 14, 14)
	btn_reset.pressed.connect(func():
		modal_backdrop.visible = false
		GameData.reset_campaign()
		_open_character_select()
	)
	hb.add_child(btn_reset)


func _show_how_to_play_modal() -> void:
	_clear_modal(Color(0.38, 0.88, 1.0))

	var hdr := _make_label("REHBER: NASIL OYNANIR?", 21, Color(0.45, 0.92, 1.0), 4)
	modal_vbox.add_child(hdr)

	var txt := _make_label(
		"• YÜRÜME VE ETKİLEŞİM: Yere, bir kişiye ya da yapıya Sol Tıkla; karakterin yürür ve yanına varınca etkileşir. WASD ve [E] de çalışır. Sağ Tık seçenekleri gösterir.\n\n• GÖREVLER: Pusulayı izle. Her görevde şehrin başka bir yerindeki başka biri seni bekler; arada keşif, üretim ve alışveriş görevleri de vardır.\n\n• İŞ SİMÜLASYONU: Çalışırken işin nasıl yapılacağına sen karar verirsin. Yanlış karar su, gıda ya da düzen kaybettirir.\n\n• PAZAR: Tezgâhların başındaki satıcılarla sohbet et, pazarlık yap, satın al. Aldığını orada ya da çantandan ([I]) yiyip içebilirsin.\n\n• GECE VE GÜNDÜZ: Gündüz su hızlı, gece yavaş tükenir. Gece köylülerin bir kısmı evine çekilir.\n\n• RİSKLİ KARARLAR: Üç riskli karar alırsan tarihten silinirsin.",
		15, Color(0.98, 0.98, 1.0), 3
	)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.custom_minimum_size = Vector2(710, 0)
	modal_vbox.add_child(txt)

	var close_btn := Button.new()
	close_btn.text = "ANLAŞILDI, KAPAT"
	close_btn.custom_minimum_size = Vector2(240, 46)
	_style_button(close_btn, Color(0.14, 0.42, 0.56), Color(0.42, 0.88, 1.0), 15, 14)
	close_btn.pressed.connect(func(): modal_backdrop.visible = false)
	modal_vbox.add_child(close_btn)


# =============================================================================
# 6. PAZAR TEZGÂHI (İSTEDİĞİN FİYATTAN ÜRÜN KOYMA + DİNAMİK KURAKLIK FİYATLARI)
# =============================================================================
func _build_market_window() -> void:
	market_backdrop = ColorRect.new()
	market_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	market_backdrop.color = Color(0.03, 0.04, 0.07, 0.78)
	market_backdrop.visible = false
	ui_layer.add_child(market_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	market_backdrop.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(980, 600)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.09, 0.14, 0.98), Color(0.96, 0.78, 0.30), 22, 2, 22, 18))
	center.add_child(card)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	card.add_child(root_vb)

	# Üst Başlık + Sikke + Kapat
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 12)
	root_vb.add_child(top_hb)

	var m_title := _make_label("⚖ PAZAR ALANI VE KİŞİSEL SATIŞ TEZGÂHIN", 21, Color(1.0, 0.90, 0.46), 4)
	m_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(m_title)

	market_coins_lbl = _make_label("120 Gümüş Drahmi", 16, Color(1.0, 0.88, 0.36), 3)
	top_hb.add_child(market_coins_lbl)

	var close_btn := Button.new()
	close_btn.text = "✖ Kapat [P]"
	_style_button(close_btn, Color(0.36, 0.14, 0.16), Color(0.90, 0.42, 0.42), 14, 12)
	close_btn.pressed.connect(_close_market_window)
	top_hb.add_child(close_btn)

	# Canlı Kuraklık & Piyasa İklim Bandı
	var weather_bar := PanelContainer.new()
	weather_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.16, 0.09, 0.05, 0.96), Color(1.0, 0.56, 0.24), 14, 1, 14, 9))
	root_vb.add_child(weather_bar)
	var w_vb := VBoxContainer.new()
	w_vb.add_theme_constant_override("separation", 3)
	weather_bar.add_child(w_vb)
	market_weather_lbl = _make_label("", 15, Color(1.0, 0.82, 0.36), 3)
	w_vb.add_child(market_weather_lbl)
	market_weather_desc = _make_label("", 13, Color(0.96, 0.94, 0.90), 2)
	market_weather_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w_vb.add_child(market_weather_desc)

	# Orta Gövde: Solda Kendi Tezgâhın + Çantadan Fiyat Belirleme | Sağda Canlı Kuraklık Fiyatları ve İkmal Alımı
	var body_hb := HBoxContainer.new()
	body_hb.add_theme_constant_override("separation", 18)
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(body_hb)

	# SOL SÜTUN
	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 10)
	body_hb.add_child(left_vb)

	var st_hdr_hb := HBoxContainer.new()
	left_vb.add_child(st_hdr_hb)
	var st_lbl := _make_label("TEZGÂHINDAKİ ÜRÜNLER (3 YUVA)", 14, Color(1.0, 0.86, 0.42), 3)
	st_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_hdr_hb.add_child(st_lbl)

	var btn_call_buyer := Button.new()
	btn_call_buyer.text = "📣 Müşteri Çağır (Teklif Al)"
	_style_button(btn_call_buyer, Color(0.14, 0.46, 0.28), Color(0.45, 0.96, 0.64), 13, 12)
	btn_call_buyer.pressed.connect(func():
		if not GameData.has_listed_stall_items():
			_show_toast("Önce çantandan bir ürünü fiyat belirleyip tezgâha koy!")
		else:
			world_controller.request_instant_buyer_for_stall()
	)
	st_hdr_hb.add_child(btn_call_buyer)

	market_stall_row = HBoxContainer.new()
	market_stall_row.add_theme_constant_override("separation", 10)
	left_vb.add_child(market_stall_row)

	# Çantadan Ürün Seç & Özel Fiyat Belirle Kutusu
	var list_panel := PanelContainer.new()
	list_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.08, 0.13, 0.96), Color(0.34, 0.72, 0.94), 14, 1, 12, 10))
	left_vb.add_child(list_panel)

	var lp_vb := VBoxContainer.new()
	lp_vb.add_theme_constant_override("separation", 8)
	list_panel.add_child(lp_vb)

	market_sel_lbl = _make_label("Satmak için aşağıdaki çantandan bir ürüne tıkla:", 13, Color(0.74, 0.92, 1.0), 3)
	lp_vb.add_child(market_sel_lbl)

	var price_hb := HBoxContainer.new()
	price_hb.add_theme_constant_override("separation", 8)
	lp_vb.add_child(price_hb)

	price_hb.add_child(_make_label("Satış Fiyatın:", 13, Color(1.0, 1.0, 1.0), 2))
	market_price_spin = SpinBox.new()
	market_price_spin.min_value = 5
	market_price_spin.max_value = 500
	market_price_spin.step = 2
	market_price_spin.value = 40
	market_price_spin.custom_minimum_size = Vector2(105, 36)
	price_hb.add_child(market_price_spin)

	market_fair_lbl = _make_label("Piyasa Değeri: —", 13, Color(1.0, 0.84, 0.38), 2)
	market_fair_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price_hb.add_child(market_fair_lbl)

	var btn_put_stall := Button.new()
	btn_put_stall.text = "⚖ Tezgâha Koy"
	_style_button(btn_put_stall, Color(0.56, 0.32, 0.06), Color(1.0, 0.82, 0.30), 14, 12)
	btn_put_stall.pressed.connect(func():
		if market_sel_inv_idx < 0:
			_show_toast("Önce çantandan satmak istediğin bir ürüne tıkla!")
			return
		var ok := GameData.list_inventory_item_on_stall(market_sel_inv_idx, int(market_price_spin.value))
		if ok:
			market_sel_inv_idx = -1
			_show_toast("Ürün tezgâha konuldu! Köylüler ve tüccarlar gelip teklif sunacak.")
			_refresh_market_window()
		else:
			_show_toast("Tezgâh dolu (3/3)! Önce bir ürünü sat veya geri al.")
	)
	price_hb.add_child(btn_put_stall)

	market_inv_grid = GridContainer.new()
	market_inv_grid.columns = 5
	market_inv_grid.add_theme_constant_override("h_separation", 6)
	market_inv_grid.add_theme_constant_override("v_separation", 6)
	lp_vb.add_child(market_inv_grid)

	# SAĞ SÜTUN: Canlı Kuraklık Fiyat Listesi ve İkmal Satın Alma
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(360, 0)
	right_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.11, 0.96), Color(0.45, 0.72, 0.56), 16, 1, 14, 12))
	body_hb.add_child(right_panel)

	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override("separation", 8)
	right_panel.add_child(r_vb)

	r_vb.add_child(_make_label("📈 CANLI KURAKLIK FİYATLARI & İKMAL AL", 14, Color(0.48, 0.98, 0.72), 3))
	market_price_list = VBoxContainer.new()
	market_price_list.add_theme_constant_override("separation", 7)
	r_vb.add_child(market_price_list)


func _open_market_window() -> void:
	context_popup.visible = false
	market_sel_inv_idx = -1
	world_controller.set_dialogue_pause(true)
	market_backdrop.visible = true
	_refresh_market_window()


func _close_market_window() -> void:
	market_backdrop.visible = false
	if not offer_backdrop.visible and not storage_backdrop.visible and not modal_backdrop.visible:
		world_controller.set_dialogue_pause(false)


func _refresh_market_window() -> void:
	if lbl_coins:
		lbl_coins.text = "%d" % GameData.coins
	if market_coins_lbl == null:
		return

	market_coins_lbl.text = "💰 %d %s" % [GameData.coins, GameData.currency_name]
	var cond := GameData.get_current_market_condition()
	market_weather_lbl.text = cond.get("title", "Pazar Günü")
	market_weather_desc.text = cond.get("desc", "")

	# 1. Tezgâhtaki 3 Satış Yuvası
	for c in market_stall_row.get_children():
		c.queue_free()

	for s_idx in range(GameData.STALL_SIZE):
		var st = GameData.market_stall_slots[s_idx]
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.custom_minimum_size = Vector2(0, 122)
		box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.09, 0.07, 0.96), Color(0.88, 0.68, 0.28) if st != null else Color(0.32, 0.34, 0.40), 14, 2 if st != null else 1, 10, 8))
		market_stall_row.add_child(box)

		var bvb := VBoxContainer.new()
		bvb.alignment = BoxContainer.ALIGNMENT_CENTER
		bvb.add_theme_constant_override("separation", 4)
		box.add_child(bvb)

		if st == null:
			var empty_l := _make_label("Boş Satış Yuvası\n(Ürün Koy)", 12, Color(0.62, 0.66, 0.74), 2)
			empty_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			bvb.add_child(empty_l)
		else:
			var def := GameData.get_item_def(st["id"])
			var ic := TextureRect.new()
			ic.texture = GameData.get_item_icon(st["id"])
			ic.custom_minimum_size = Vector2(44, 44)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bvb.add_child(ic)

			var nm := _make_label(def["name"], 11, Color(1.0, 1.0, 1.0), 2)
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			bvb.add_child(nm)

			var pr := _make_label("Fiyatın: %d %s" % [int(st["ask_price"]), GameData.currency_name], 12, Color(1.0, 0.86, 0.34), 2)
			pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			bvb.add_child(pr)

			var rem_btn := Button.new()
			rem_btn.text = "Geri Al"
			_style_button(rem_btn, Color(0.28, 0.14, 0.14), Color(0.75, 0.36, 0.36), 11, 8)
			var cap_s := s_idx
			rem_btn.pressed.connect(func(): GameData.unlist_stall_item(cap_s))
			bvb.add_child(rem_btn)

	# 2. Çantadaki Ürünler (Hızlı Seçim Grid'i - İlk 10 yuva)
	for c in market_inv_grid.get_children():
		c.queue_free()

	for i in range(10):
		var entry = GameData.inventory_slots[i]
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(58, 58)
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var is_sel := (i == market_sel_inv_idx)
		slot.add_theme_stylebox_override("panel", _make_panel_style(Color(0.18, 0.28, 0.20) if is_sel else Color(0.08, 0.11, 0.16), Color(0.45, 1.0, 0.66) if is_sel else Color(0.32, 0.46, 0.64), 10, 2 if is_sel else 1, 4, 4))
		if entry != null:
			var ic2 := TextureRect.new()
			ic2.texture = GameData.get_item_icon(entry["id"])
			ic2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic2.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic2.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(ic2)
			var q2 := _make_label("x%d" % int(entry["qty"]), 11, Color(1.0, 0.94, 0.68), 2)
			q2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			q2.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			q2.size_flags_vertical = Control.SIZE_EXPAND_FILL
			slot.add_child(q2)
			var cap_i := i
			slot.gui_input.connect(func(ev: InputEvent):
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					market_sel_inv_idx = cap_i
					var sel_e = GameData.inventory_slots[cap_i]
					if sel_e != null:
						var dyn_p := GameData.get_dynamic_market_price(sel_e["id"])
						market_price_spin.value = dyn_p
						market_sel_lbl.text = "Seçili Ürün: %s" % GameData.get_item_def(sel_e["id"])["name"]
						market_fair_lbl.text = "Kuraklık Değeri: %d %s" % [dyn_p, GameData.currency_name]
					_refresh_market_window()
			)
		market_inv_grid.add_child(slot)

	# 3. Sağ Sütun: Canlı Kuraklık Fiyat Endeksi ve Acil İkmal Satın Alma
	for c in market_price_list.get_children():
		c.queue_free()

	for item_id in ["salted_fish", "water_amphora", "waterskin", "siyez_seeds", "barley_ration", "lime_mortar"]:
		var def := GameData.get_item_def(item_id)
		var base_p := int(def.get("base_price", 30))
		var cur_p := GameData.get_dynamic_market_price(item_id)
		var is_hot := cur_p >= int(float(base_p) * 1.30)

		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.11, 0.16, 0.96), Color(1.0, 0.56, 0.24) if is_hot else Color(0.28, 0.38, 0.50), 12, 1, 10, 6))
		market_price_list.add_child(row)

		var rhb := HBoxContainer.new()
		rhb.add_theme_constant_override("separation", 8)
		row.add_child(rhb)

		var ric := TextureRect.new()
		ric.texture = GameData.get_item_icon(item_id)
		ric.custom_minimum_size = Vector2(36, 36)
		ric.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ric.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rhb.add_child(ric)

		var rvb := VBoxContainer.new()
		rvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rhb.add_child(rvb)
		rvb.add_child(_make_label(def["name"], 12, Color(1.0, 1.0, 1.0), 2))
		var tag_txt := "%d %s  %s" % [cur_p, GameData.currency_name, "🔥 KURAKLIK ZAMMI!" if is_hot else "(Normal)"]
		rvb.add_child(_make_label(tag_txt, 11, Color(1.0, 0.68, 0.32) if is_hot else Color(0.72, 0.86, 0.96), 2))

		var buy_b := Button.new()
		buy_b.text = "Al"
		_style_button(buy_b, Color(0.14, 0.40, 0.26), Color(0.42, 0.92, 0.62), 12, 10)
		var cap_id: String = str(item_id)
		buy_b.pressed.connect(func():
			var res := GameData.buy_market_supply(cap_id)
			_show_toast(str(res.get("msg", "")))
		)
		rhb.add_child(buy_b)


# =============================================================================
# 7. CANLI NPC MÜŞTERİ TEKLİFİ VE PAZARLIK (HAGGLING) PENCERESİ
# =============================================================================
func _build_offer_window() -> void:
	offer_backdrop = ColorRect.new()
	offer_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	offer_backdrop.color = Color(0.02, 0.03, 0.06, 0.72)
	offer_backdrop.visible = false
	ui_layer.add_child(offer_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	offer_backdrop.add_child(center)

	var o_card := PanelContainer.new()
	o_card.custom_minimum_size = Vector2(580, 340)
	o_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.09, 0.15, 0.99), Color(1.0, 0.80, 0.28), 22, 2, 24, 20))
	center.add_child(o_card)

	offer_vbox = VBoxContainer.new()
	offer_vbox.add_theme_constant_override("separation", 12)
	o_card.add_child(offer_vbox)


func _on_market_buyer_offer(offer_data: Dictionary) -> void:
	if modal_backdrop.visible or storage_backdrop.visible or offer_backdrop.visible:
		return
	current_offer = offer_data
	world_controller.set_dialogue_pause(true)
	offer_backdrop.visible = true
	_refresh_offer_ui()


func _refresh_offer_ui() -> void:
	for c in offer_vbox.get_children():
		c.queue_free()

	if current_offer.is_empty():
		offer_backdrop.visible = false
		return

	var hdr := _make_label("🤝 TEZGÂHINA MÜŞTERİ GELDİ — PAZARLIK", 13, Color(1.0, 0.84, 0.34), 3)
	offer_vbox.add_child(hdr)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 14)
	offer_vbox.add_child(top_hb)

	var ic := TextureRect.new()
	ic.texture = GameData.get_item_icon(current_offer["item_id"])
	ic.custom_minimum_size = Vector2(64, 64)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top_hb.add_child(ic)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(info_vb)
	info_vb.add_child(_make_label("%s  (%s)" % [current_offer["buyer_name"], current_offer["trait_label"]], 18, Color(1.0, 1.0, 1.0), 4))
	info_vb.add_child(_make_label(
		"Ürün: %s  |  İstediğin: %d  |  Kuraklık Değeri: %d %s" % [
			current_offer["item_name"], int(current_offer["ask_price"]), int(current_offer["fair_price"]), GameData.currency_name
		], 13, Color(0.56, 0.90, 1.0), 2
	))

	# Parşömen Konuşma Balonu içinde Müşterinin Teklifi
	var pitch_box := PanelContainer.new()
	pitch_box.add_theme_stylebox_override("panel", _make_parchment_style(18, 13))
	offer_vbox.add_child(pitch_box)
	var pitch_lbl := _make_ink_label("“%s”" % current_offer["pitch"], 16, Color(0.16, 0.10, 0.05))
	pitch_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pitch_box.add_child(pitch_lbl)

	# Pazarlık / Karşı Teklif Satırı
	var neg_hb := HBoxContainer.new()
	neg_hb.add_theme_constant_override("separation", 10)
	offer_vbox.add_child(neg_hb)
	neg_hb.add_child(_make_label("Karşı Teklifin:", 14, Color(1.0, 0.92, 0.62), 3))

	offer_counter_spin = SpinBox.new()
	offer_counter_spin.min_value = int(current_offer["offered_price"]) + 1
	offer_counter_spin.max_value = 600
	offer_counter_spin.step = 2
	offer_counter_spin.value = maxi(int(current_offer["offered_price"]) + 6, int(current_offer["ask_price"]))
	offer_counter_spin.custom_minimum_size = Vector2(115, 38)
	neg_hb.add_child(offer_counter_spin)

	var btn_haggle := Button.new()
	btn_haggle.text = "🤝 Pazarlık Yap"
	_style_button(btn_haggle, Color(0.54, 0.30, 0.06), Color(1.0, 0.82, 0.30), 14, 12)
	btn_haggle.pressed.connect(func():
		var res := GameData.negotiate_counter_offer(current_offer, int(offer_counter_spin.value))
		var st: String = res.get("status", "")
		_show_toast(str(res.get("msg", "")))
		if st == "counter":
			current_offer = res["offer"]
			_refresh_offer_ui()
		else:
			offer_backdrop.visible = false
			if not market_backdrop.visible:
				world_controller.set_dialogue_pause(false)
			_refresh_market_window()
	)
	neg_hb.add_child(btn_haggle)

	# Kabul / Reddet Butonları
	var act_hb := HBoxContainer.new()
	act_hb.add_theme_constant_override("separation", 12)
	offer_vbox.add_child(act_hb)

	var btn_accept := Button.new()
	btn_accept.text = "✔ Kabul Et (+%d %s)" % [int(current_offer["offered_price"]), GameData.currency_name]
	btn_accept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn_accept, Color(0.12, 0.48, 0.26), Color(0.45, 0.98, 0.64), 15, 14)
	btn_accept.pressed.connect(func():
		var msg := GameData.accept_buyer_offer(current_offer)
		_show_toast("💰 " + msg)
		offer_backdrop.visible = false
		if not market_backdrop.visible:
			world_controller.set_dialogue_pause(false)
		_refresh_market_window()
	)
	act_hb.add_child(btn_accept)

	var btn_reject := Button.new()
	btn_reject.text = "✖ Reddet"
	_style_button(btn_reject, Color(0.32, 0.14, 0.14), Color(0.84, 0.38, 0.38), 14, 14)
	btn_reject.pressed.connect(func():
		offer_backdrop.visible = false
		if not market_backdrop.visible:
			world_controller.set_dialogue_pause(false)
	)
	act_hb.add_child(btn_reject)


# =============================================================================
# 8. BALIK TUTMA MİNİ-OYUNU (FARE + KLAVYE DESTEKLİ)
# =============================================================================
func _build_fishing_window() -> void:
	fishing_backdrop = ColorRect.new()
	fishing_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	fishing_backdrop.color = Color(0.02, 0.04, 0.08, 0.78)
	fishing_backdrop.visible = false
	ui_layer.add_child(fishing_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	fishing_backdrop.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 380)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.09, 0.15, 0.98), Color(0.34, 0.84, 1.0), 22, 2, 24, 20))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	var title := _make_label("🎣 BALIK TUTMA — OLTA MİNİ-OYUNU", 20, Color(0.56, 0.94, 1.0), 2)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(title)

	fish_timer_lbl = _make_label("⏱ 18.0 sn", 15, Color(1.0, 0.88, 0.44), 1)
	top_hb.add_child(fish_timer_lbl)

	var close_btn := Button.new()
	close_btn.text = "✖ Kapat [ESC]"
	_style_button(close_btn, Color(0.34, 0.14, 0.16), Color(0.88, 0.42, 0.42), 13, 12)
	close_btn.pressed.connect(_close_fishing_window)
	top_hb.add_child(close_btn)

	var help_lbl := _make_label(
		"Fareyi su şeridinde gezdir veya A/D (Ok Tuşları) ile yeşil ağı hizala.\nBalık ağın içindeyken SOL TIK veya BOŞLUK basılı tutarak çek!",
		13, Color(0.86, 0.94, 1.0), 1
	)
	help_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(help_lbl)

	# Su Şeridi (580x78)
	var track_frame := PanelContainer.new()
	track_frame.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.18, 0.28, 0.98), Color(0.34, 0.78, 0.96), 14, 2, 6, 6))
	vb.add_child(track_frame)

	fish_track_area = Control.new()
	fish_track_area.custom_minimum_size = Vector2(580, 74)
	fish_track_area.clip_contents = true
	track_frame.add_child(fish_track_area)

	var water_bg := ColorRect.new()
	water_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	water_bg.color = Color(0.08, 0.28, 0.42, 0.95)
	water_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fish_track_area.add_child(water_bg)

	fish_catch_zone = ColorRect.new()
	fish_catch_zone.size = Vector2(126, 74)
	fish_catch_zone.color = Color(0.24, 0.86, 0.56, 0.48)
	fish_catch_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fish_track_area.add_child(fish_catch_zone)

	fish_icon_node = TextureRect.new()
	fish_icon_node.texture = GameData.load_texture_safe("res://assets/textures/icons/icon_salted_fish.svg")
	fish_icon_node.size = Vector2(48, 48)
	fish_icon_node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fish_icon_node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fish_icon_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fish_track_area.add_child(fish_icon_node)

	# Yakalama İlerleme Çubuğu
	var prog_hb := HBoxContainer.new()
	prog_hb.add_theme_constant_override("separation", 10)
	vb.add_child(prog_hb)
	prog_hb.add_child(_make_label("Yakalama:", 13, Color(0.68, 0.96, 0.80), 1))
	fish_catch_bar = ProgressBar.new()
	fish_catch_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fish_catch_bar.custom_minimum_size = Vector2(0, 22)
	_style_bar(fish_catch_bar, Color(0.22, 0.88, 0.54))
	prog_hb.add_child(fish_catch_bar)

	fish_status_lbl = _make_label("Olta suda! Balığı yeşil ağın içinde tut.", 14, Color(1.0, 0.92, 0.62), 1)
	fish_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(fish_status_lbl)

	var act_hb := HBoxContainer.new()
	act_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	act_hb.add_theme_constant_override("separation", 12)
	vb.add_child(act_hb)

	var btn_recast := Button.new()
	btn_recast.text = "🎣 Tekrar Olta At"
	_style_button(btn_recast, Color(0.12, 0.42, 0.56), Color(0.42, 0.88, 1.0), 14, 12)
	btn_recast.pressed.connect(_start_fishing_round)
	act_hb.add_child(btn_recast)


func _open_fishing_window() -> void:
	context_popup.visible = false
	if storage_backdrop.visible:
		storage_backdrop.visible = false
	if market_backdrop.visible:
		market_backdrop.visible = false
	if farm_backdrop.visible:
		farm_backdrop.visible = false
	world_controller.set_dialogue_pause(true)
	fishing_backdrop.visible = true
	_start_fishing_round()


func _start_fishing_round() -> void:
	fishing_active = true
	fish_pos_norm = randf_range(0.22, 0.78)
	fish_vel = 0.34 if randf() > 0.5 else -0.34
	fish_dir_timer = randf_range(0.8, 1.6)
	catch_zone_norm = 0.5
	fish_progress = 18.0
	fish_time_left = 18.0
	fish_catch_bar.value = fish_progress
	fish_timer_lbl.text = "⏱ 18.0 sn"
	fish_status_lbl.text = "Balık yaklaştı! Fare / A-D ile takip et, Sol Tık / Boşluk ile çek."


func _close_fishing_window() -> void:
	fishing_active = false
	fishing_backdrop.visible = false
	if not modal_backdrop.visible and not storage_backdrop.visible and not market_backdrop.visible and not offer_backdrop.visible and not farm_backdrop.visible:
		world_controller.set_dialogue_pause(false)


func _tick_fishing_minigame(delta: float) -> void:
	if not fishing_backdrop.visible or not fishing_active:
		return

	fish_time_left = maxf(0.0, fish_time_left - delta)
	fish_timer_lbl.text = "⏱ %.1f sn" % fish_time_left

	# 1. Balık Hareketi
	fish_dir_timer -= delta
	if fish_dir_timer <= 0.0:
		fish_dir_timer = randf_range(0.65, 1.45)
		var speed := randf_range(0.24, 0.52)
		fish_vel = speed if randf() > 0.5 else -speed

	fish_pos_norm += fish_vel * delta
	if fish_pos_norm < 0.06:
		fish_pos_norm = 0.06
		fish_vel = absf(fish_vel)
	elif fish_pos_norm > 0.94:
		fish_pos_norm = 0.94
		fish_vel = -absf(fish_vel)

	# 2. Oyuncu Ağı Kontrolü (Klavye A/D veya Ok Tuşları + Fare Takibi)
	var key_dir := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		key_dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		key_dir += 1.0

	var track_w := maxf(200.0, fish_track_area.size.x)
	var zone_w := fish_catch_zone.size.x
	var half_zone_norm := (zone_w * 0.5) / track_w

	if absf(key_dir) > 0.01:
		catch_zone_norm += key_dir * 0.95 * delta
	else:
		var local_mouse := fish_track_area.get_local_mouse_position()
		if local_mouse.x >= 0.0 and local_mouse.x <= track_w and local_mouse.y >= -18.0 and local_mouse.y <= fish_track_area.size.y + 18.0:
			var target_norm := clampf(local_mouse.x / track_w, half_zone_norm, 1.0 - half_zone_norm)
			catch_zone_norm = lerpf(catch_zone_norm, target_norm, clampf(delta * 10.0, 0.0, 1.0))

	catch_zone_norm = clampf(catch_zone_norm, half_zone_norm, 1.0 - half_zone_norm)

	# 3. Görsel Konumlandırma
	fish_catch_zone.position.x = catch_zone_norm * track_w - zone_w * 0.5
	fish_icon_node.position = Vector2(
		fish_pos_norm * track_w - fish_icon_node.size.x * 0.5,
		(fish_track_area.size.y - fish_icon_node.size.y) * 0.5 + sin(preview_spin_time * 7.0) * 5.0
	)

	# 4. Çekme (Sol Tık veya Boşluk) ve Yakalama Hesabı
	var in_zone := absf(fish_pos_norm - catch_zone_norm) <= (half_zone_norm + 0.02)
	var reeling := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_SPACE)

	if in_zone:
		fish_catch_zone.color = Color(0.26, 0.96, 0.58, 0.72) if reeling else Color(0.24, 0.84, 0.56, 0.48)
		fish_progress += delta * (48.0 if reeling else 15.0)
		fish_status_lbl.text = "🔥 Harika! Çekmeye devam et!" if reeling else "Balık ağda! Sol Tık veya Boşluk ile çek!"
	else:
		fish_catch_zone.color = Color(0.92, 0.36, 0.28, 0.42)
		fish_progress = maxf(0.0, fish_progress - delta * 11.0)
		fish_status_lbl.text = "Balık kaçıyor! Ağını balığın üzerine getir."

	fish_catch_bar.value = clampf(fish_progress, 0.0, 100.0)

	# 5. Kazanma / Süre Dolumu
	if fish_progress >= 100.0:
		fishing_active = false
		var bonus_qty := 2 if fish_time_left >= 8.0 else 1
		GameData.add_item_to_grid(GameData.inventory_slots, "salted_fish", bonus_qty)
		GameData.apply_resource_delta(0.0, 4.0 * float(bonus_qty), 1.0)
		if bonus_qty > 1:
			GameData.coins += 12
		GameData.inventory_changed.emit()
		GameData.activity_done.emit("balik")
		var msg := "🐟 %dx Tuzlu Balık yakalandı! (+%d Gıda)" % [bonus_qty, bonus_qty * 4]
		fish_status_lbl.text = msg + " — Tekrar olta atabilirsin."
		_show_toast(msg)
	elif fish_time_left <= 0.0:
		fishing_active = false
		fish_status_lbl.text = "Balık oltadan kurtuldu! 'Tekrar Olta At' ile yeniden dene."


# =============================================================================
# 9. TARLA İŞLEME VE KURAKLIK ÜRÜN SEÇİMİ PENCERESİ
# =============================================================================
func _build_farm_window() -> void:
	farm_backdrop = ColorRect.new()
	farm_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	farm_backdrop.color = Color(0.02, 0.04, 0.06, 0.78)
	farm_backdrop.visible = false
	ui_layer.add_child(farm_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	farm_backdrop.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 510)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.10, 0.09, 0.98), Color(0.46, 0.90, 0.54), 22, 2, 24, 20))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	var title := _make_label("🌾 TARLA İŞLEME VE ÜRÜN SEÇİMİ", 20, Color(0.62, 0.98, 0.68), 2)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✖ Kapat [ESC]"
	_style_button(close_btn, Color(0.34, 0.14, 0.16), Color(0.88, 0.42, 0.42), 13, 12)
	close_btn.pressed.connect(_close_farm_window)
	top_hb.add_child(close_btn)

	# Aktif Tarla Durum Kartı
	var st_card := PanelContainer.new()
	st_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.14, 0.11, 0.96), Color(0.36, 0.76, 0.48), 14, 1, 14, 12))
	vb.add_child(st_card)

	var st_vb := VBoxContainer.new()
	st_vb.add_theme_constant_override("separation", 8)
	st_card.add_child(st_vb)

	farm_status_lbl = _make_label("Tarla boş — Aşağıdan kuraklığa uygun bir ürün seçip ek.", 14, Color(1.0, 0.96, 0.84), 1)
	st_vb.add_child(farm_status_lbl)

	farm_prog_bar = ProgressBar.new()
	farm_prog_bar.custom_minimum_size = Vector2(0, 20)
	_style_bar(farm_prog_bar, Color(0.30, 0.88, 0.44))
	st_vb.add_child(farm_prog_bar)

	var act_hb := HBoxContainer.new()
	act_hb.add_theme_constant_override("separation", 10)
	st_vb.add_child(act_hb)

	btn_farm_water = Button.new()
	btn_farm_water.text = "💧 Sula (-4 Su, 2x Büyüme)"
	_style_button(btn_farm_water, Color(0.10, 0.36, 0.52), Color(0.40, 0.86, 1.0), 13, 12)
	btn_farm_water.pressed.connect(func():
		var res := GameData.water_farm_crop()
		_show_toast(str(res.get("msg", "")))
		_refresh_farm_window()
	)
	act_hb.add_child(btn_farm_water)

	btn_farm_harvest = Button.new()
	btn_farm_harvest.text = "🌾 Hasat Et (Çantaya Al)"
	_style_button(btn_farm_harvest, Color(0.54, 0.34, 0.06), Color(1.0, 0.84, 0.32), 13, 12)
	btn_farm_harvest.pressed.connect(func():
		var res := GameData.harvest_farm_crop()
		_show_toast(str(res.get("msg", "")))
		_refresh_farm_window()
	)
	act_hb.add_child(btn_farm_harvest)

	vb.add_child(_make_label("EKİLEBİLİR KURAKLIK ÜRÜNLERİ:", 13, Color(0.76, 0.96, 0.80), 1))

	farm_crops_vbox = VBoxContainer.new()
	farm_crops_vbox.add_theme_constant_override("separation", 8)
	vb.add_child(farm_crops_vbox)


func _open_farm_window() -> void:
	context_popup.visible = false
	if storage_backdrop.visible:
		storage_backdrop.visible = false
	if market_backdrop.visible:
		market_backdrop.visible = false
	if fishing_backdrop.visible:
		fishing_active = false
		fishing_backdrop.visible = false
	world_controller.set_dialogue_pause(true)
	farm_backdrop.visible = true
	_refresh_farm_window()


func _close_farm_window() -> void:
	farm_backdrop.visible = false
	if not modal_backdrop.visible and not storage_backdrop.visible and not market_backdrop.visible and not offer_backdrop.visible and not fishing_backdrop.visible:
		world_controller.set_dialogue_pause(false)


func _refresh_farm_window() -> void:
	if farm_crops_vbox == null:
		return

	_update_farm_progress_live()

	for c in farm_crops_vbox.get_children():
		c.queue_free()

	var is_busy: bool = str(GameData.farm_state.get("crop_id", "")) != ""

	for crop_key in GameData.farm_crops_db.keys():
		var cid: String = str(crop_key)
		var crop: Dictionary = GameData.farm_crops_db[cid]
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.12, 0.14, 0.96), Color(0.32, 0.56, 0.44), 12, 1, 12, 8))
		farm_crops_vbox.add_child(row)

		var rhb := HBoxContainer.new()
		rhb.add_theme_constant_override("separation", 12)
		row.add_child(rhb)

		var ic := TextureRect.new()
		ic.texture = GameData.load_texture_safe(str(crop.get("icon_path", "res://assets/textures/icons/icon_barley_ration.svg")))
		ic.custom_minimum_size = Vector2(40, 40)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rhb.add_child(ic)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rhb.add_child(info)
		info.add_child(_make_label(str(crop.get("name", "Ürün")), 14, Color(1.0, 1.0, 1.0), 1))
		var coin_bonus := int(crop.get("bonus_coins", 0))
		var coin_txt := (" + %d Sikke" % coin_bonus) if coin_bonus > 0 else ""
		info.add_child(_make_label(
			"%s  •  Su: -%d  •  Süre: %d sn  •  Hasat: +%d Gıda, %dx Ürün%s" % [
				str(crop.get("desc", "")),
				int(crop.get("water_cost", 4)),
				int(crop.get("duration", 14)),
				int(crop.get("bonus_food", 12)),
				int(crop.get("reward_qty", 1)),
				coin_txt
			],
			12, Color(0.84, 0.90, 0.82), 1
		))

		var plant_btn := Button.new()
		plant_btn.text = "🌱 Ek"
		plant_btn.disabled = is_busy
		_style_button(plant_btn, Color(0.16, 0.46, 0.24) if not is_busy else Color(0.18, 0.20, 0.22), Color(0.48, 0.96, 0.62), 13, 12)
		var cap_cid: String = cid
		plant_btn.pressed.connect(func():
			var res := GameData.plant_farm_crop(cap_cid)
			_show_toast(str(res.get("msg", "")))
			_refresh_farm_window()
		)
		rhb.add_child(plant_btn)


func _update_farm_progress_live() -> void:
	if farm_status_lbl == null or farm_prog_bar == null:
		return
	var cid: String = str(GameData.farm_state.get("crop_id", ""))
	if cid == "":
		farm_status_lbl.text = "Tarla boş — Aşağıdan kuraklığa uygun bir ürün seçip ek."
		farm_prog_bar.value = 0.0
		btn_farm_water.disabled = true
		btn_farm_harvest.disabled = true
		return

	var crop: Dictionary = GameData.farm_crops_db.get(cid, {})
	var dur: float = maxf(1.0, float(GameData.farm_state.get("duration", 14.0)))
	var prog: float = clampf(float(GameData.farm_state.get("progress", 0.0)) / dur, 0.0, 1.0)
	var watered: bool = bool(GameData.farm_state.get("watered", false))
	var ready: bool = bool(GameData.farm_state.get("ready", false))
	farm_prog_bar.value = prog * 100.0

	if ready:
		farm_status_lbl.text = "✔ %s HASADA HAZIR! 'Hasat Et' butonuna tıkla." % str(crop.get("name", "Ürün"))
		btn_farm_water.disabled = true
		btn_farm_harvest.disabled = false
	else:
		var w_tag := "💧 Sulandı (2x Hız)" if watered else "☀ Kuru Toprak"
		farm_status_lbl.text = "🌱 Yetişiyor: %s  (%d%%)  •  %s" % [str(crop.get("name", "Ürün")), int(round(prog * 100.0)), w_tag]
		btn_farm_water.disabled = watered
		btn_farm_harvest.disabled = true


# =============================================================================
# 10. ONLINE ÇOK OYUNCULU (ODA KUR / KATIL / LAN ODA TARAYICISI / YARDIMLAŞMA)
# =============================================================================
func _build_online_window() -> void:
	online_backdrop = ColorRect.new()
	online_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	online_backdrop.color = Color(0.02, 0.03, 0.05, 0.80)
	online_backdrop.visible = false
	ui_layer.add_child(online_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	online_backdrop.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(880, 540)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.09, 0.10, 0.98), Color(0.46, 0.84, 0.66), 20, 2, 22, 18))
	center.add_child(card)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	card.add_child(root_vb)

	var top_hb := HBoxContainer.new()
	root_vb.add_child(top_hb)
	var title := _make_label("🌐 ONLINE ÇOK OYUNCULU — ŞEHİR İTTİFAKI VE LOBİ", 20, Color(0.68, 0.96, 0.82), 2)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✖ Kapat [ESC]"
	_style_button(close_btn, Color(0.32, 0.14, 0.15), Color(0.84, 0.42, 0.42), 13, 12)
	close_btn.pressed.connect(_close_online_window)
	top_hb.add_child(close_btn)

	var st_box := PanelContainer.new()
	st_box.add_theme_stylebox_override("panel", _make_parchment_style(16, 10))
	root_vb.add_child(st_box)
	online_status_lbl = _make_ink_label("Durum: Çevrimdışı (Tek Oyunculu Mod)  •  Yerel Ağ IP: " + MultiplayerManager.get_local_lan_ips(), 14, Color(0.16, 0.10, 0.05))
	st_box.add_child(online_status_lbl)

	# Üst Form: Oyuncu Adı + Oda Adı + IP + Port + WebSocket
	var form_hb := HBoxContainer.new()
	form_hb.add_theme_constant_override("separation", 10)
	root_vb.add_child(form_hb)

	form_hb.add_child(_make_label("Adın:", 13, Color(0.94, 0.88, 0.74), 1))
	online_name_edit = LineEdit.new()
	online_name_edit.text = MultiplayerManager.local_player_name
	online_name_edit.custom_minimum_size = Vector2(135, 34)
	form_hb.add_child(online_name_edit)

	form_hb.add_child(_make_label("Oda:", 13, Color(0.94, 0.88, 0.74), 1))
	online_room_edit = LineEdit.new()
	online_room_edit.text = MultiplayerManager.active_room_name
	online_room_edit.custom_minimum_size = Vector2(165, 34)
	form_hb.add_child(online_room_edit)

	form_hb.add_child(_make_label("Sunucu IP:", 13, Color(0.94, 0.88, 0.74), 1))
	online_ip_edit = LineEdit.new()
	online_ip_edit.text = "127.0.0.1"
	online_ip_edit.custom_minimum_size = Vector2(125, 34)
	form_hb.add_child(online_ip_edit)

	form_hb.add_child(_make_label("Port:", 13, Color(0.94, 0.88, 0.74), 1))
	online_port_spin = SpinBox.new()
	online_port_spin.min_value = 1024
	online_port_spin.max_value = 65530
	online_port_spin.value = MultiplayerManager.DEFAULT_PORT
	online_port_spin.custom_minimum_size = Vector2(92, 34)
	form_hb.add_child(online_port_spin)

	online_ws_check = CheckButton.new()
	online_ws_check.text = "WebSocket"
	form_hb.add_child(online_ws_check)

	# Oda Kur / Katıl / Ayrıl Aksiyon Şeridi
	var act_hb := HBoxContainer.new()
	act_hb.add_theme_constant_override("separation", 12)
	root_vb.add_child(act_hb)

	var btn_host := Button.new()
	btn_host.text = "🏛 Yeni Oda Kur (Host Başlat)"
	btn_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn_host, Color(0.14, 0.34, 0.24), Color(0.46, 0.88, 0.66), 14, 12)
	btn_host.pressed.connect(func():
		MultiplayerManager.local_player_name = online_name_edit.text.strip_edges() if online_name_edit.text.strip_edges() != "" else "Oyuncu"
		var res := MultiplayerManager.host_room(int(online_port_spin.value), online_room_edit.text, online_ws_check.button_pressed)
		_show_toast("🌐 " + str(res.get("msg", "")))
		_refresh_online_window_lists()
	)
	act_hb.add_child(btn_host)

	var btn_join := Button.new()
	btn_join.text = "🔌 IP Adresiyle Odaya Katıl"
	btn_join.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn_join, Color(0.28, 0.20, 0.10), Color(0.88, 0.70, 0.36), 14, 12)
	btn_join.pressed.connect(func():
		MultiplayerManager.local_player_name = online_name_edit.text.strip_edges() if online_name_edit.text.strip_edges() != "" else "Oyuncu"
		var res := MultiplayerManager.join_room(online_ip_edit.text, int(online_port_spin.value), online_ws_check.button_pressed)
		_show_toast("🌐 " + str(res.get("msg", "")))
		_refresh_online_window_lists()
	)
	act_hb.add_child(btn_join)

	var btn_leave := Button.new()
	btn_leave.text = "✖ Bağlantıyı Kes"
	_style_button(btn_leave, Color(0.32, 0.14, 0.14), Color(0.82, 0.40, 0.40), 13, 12)
	btn_leave.pressed.connect(func():
		MultiplayerManager.leave_room(false)
		_refresh_online_window_lists()
	)
	act_hb.add_child(btn_leave)

	# İki Sütunlu Gövde: Solda LAN Açık Odalar Tarayıcısı | Sağda Odadaki Oyuncular ve Yardımlaşma
	var body_hb := HBoxContainer.new()
	body_hb.add_theme_constant_override("separation", 14)
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(body_hb)

	var lan_panel := PanelContainer.new()
	lan_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lan_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.08, 0.09, 0.96), Color(0.66, 0.54, 0.34), 14, 1, 12, 10))
	body_hb.add_child(lan_panel)
	var lan_vb := VBoxContainer.new()
	lan_vb.add_theme_constant_override("separation", 6)
	lan_panel.add_child(lan_vb)
	lan_vb.add_child(_make_label("📡 YEREL AĞDAKİ (LAN) AÇIK ODALAR (Otomatik Bulunur)", 13, Color(0.94, 0.84, 0.58), 1))
	online_lan_vbox = VBoxContainer.new()
	online_lan_vbox.add_theme_constant_override("separation", 6)
	lan_vb.add_child(online_lan_vbox)

	var ros_panel := PanelContainer.new()
	ros_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ros_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.08, 0.09, 0.96), Color(0.46, 0.84, 0.66), 14, 1, 12, 10))
	body_hb.add_child(ros_panel)
	var ros_vb := VBoxContainer.new()
	ros_vb.add_theme_constant_override("separation", 6)
	ros_panel.add_child(ros_vb)
	ros_vb.add_child(_make_label("🤝 ODADAKİ OYUNCULAR VE KAYNAK YARDIMLAŞMASI", 13, Color(0.66, 0.96, 0.80), 1))
	online_roster_vbox = VBoxContainer.new()
	online_roster_vbox.add_theme_constant_override("separation", 6)
	ros_vb.add_child(online_roster_vbox)


func _open_online_window() -> void:
	if context_popup:
		context_popup.visible = false
	if hud_screen and hud_screen.visible:
		world_controller.set_dialogue_pause(true)
	online_backdrop.visible = true
	_refresh_online_window_lists()


func _close_online_window() -> void:
	online_backdrop.visible = false
	if hud_screen and hud_screen.visible:
		if not modal_backdrop.visible and not storage_backdrop.visible and not market_backdrop.visible and not offer_backdrop.visible and not fishing_backdrop.visible and not farm_backdrop.visible:
			world_controller.set_dialogue_pause(false)


func _on_online_state_changed(online_flag: bool, status_txt: String) -> void:
	if online_status_lbl:
		online_status_lbl.text = "Durum: %s  •  Yerel Ağ IP: %s" % [status_txt, MultiplayerManager.get_local_lan_ips()]
	if btn_online_hud:
		btn_online_hud.text = ("🌐 %d Oyuncu" % maxi(1, MultiplayerManager.players.size())) if online_flag else "🌐 Online"
	_refresh_online_window_lists()


func _on_online_chat_received(_peer_id: int, sender_name: String, message: String) -> void:
	if hud_chat_log:
		var col := "#88f0c0" if sender_name != "Sistem" else "#f0c868"
		hud_chat_log.append_text("[color=%s][b]%s:[/b][/color] %s\n" % [col, sender_name, message])


func _refresh_online_window_lists() -> void:
	if btn_online_hud:
		btn_online_hud.text = ("🌐 %d Oyuncu" % maxi(1, MultiplayerManager.players.size())) if MultiplayerManager.is_online else "🌐 Online"
	if online_lan_vbox == null or online_roster_vbox == null:
		return

	for c in online_lan_vbox.get_children():
		c.queue_free()
	if MultiplayerManager.discovered_lan_rooms.is_empty():
		online_lan_vbox.add_child(_make_label("Aynı ağda açık başka oda aranıyor...\n(Arkadaşın 'Oda Kur' dediğinde burada otomatik görünür veya yukarıdan IP girerek bağlanabilirsin.)", 12, Color(0.75, 0.74, 0.70), 1))
	else:
		for rk in MultiplayerManager.discovered_lan_rooms.keys():
			var rm: Dictionary = MultiplayerManager.discovered_lan_rooms[rk]
			var row := HBoxContainer.new()
			online_lan_vbox.add_child(row)
			var rl := _make_label("%s (%s) • %d Oyuncu • %s:%d" % [
				str(rm.get("room_name", "Oda")), str(rm.get("host_name", "")),
				int(rm.get("players_count", 1)), str(rm.get("ip", "")), int(rm.get("port", 7777))
			], 12, Color(0.95, 0.92, 0.84), 1)
			rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(rl)
			var jb := Button.new()
			jb.text = "Katıl"
			_style_button(jb, Color(0.14, 0.34, 0.24), Color(0.48, 0.90, 0.68), 12, 10, 10, 5)
			var cap_ip: String = str(rm.get("ip", "127.0.0.1"))
			var cap_port: int = int(rm.get("port", 7777))
			var cap_ws: bool = bool(rm.get("ws", false))
			jb.pressed.connect(func():
				MultiplayerManager.local_player_name = online_name_edit.text.strip_edges() if online_name_edit.text.strip_edges() != "" else "Oyuncu"
				MultiplayerManager.join_room(cap_ip, cap_port, cap_ws)
			)
			row.add_child(jb)

	for c in online_roster_vbox.get_children():
		c.queue_free()
	if not MultiplayerManager.is_online:
		online_roster_vbox.add_child(_make_label("Henüz bir online odaya bağlı değilsin.\nOda kurduğunda veya katıldığında tüm oyuncular 3D şehirde canlı görünür ve birbirine su/sikke desteği gönderebilir.", 12, Color(0.75, 0.74, 0.70), 1))
	else:
		var my_id := multiplayer.get_unique_id() if multiplayer.multiplayer_peer != null else 1
		for pid in MultiplayerManager.players.keys():
			var peer_id := int(pid)
			var p_info: Dictionary = MultiplayerManager.players[peer_id]
			var prow := HBoxContainer.new()
			online_roster_vbox.add_child(prow)
			var tag_me := " (Sen)" if peer_id == my_id else ""
			var pl := _make_label("🌐 %s%s — %s" % [
				str(p_info.get("player_name", "Oyuncu")), tag_me, str(p_info.get("char_name", "Gezgin"))
			], 12, Color(0.88, 0.98, 0.90) if peer_id == my_id else Color(0.96, 0.92, 0.82), 1)
			pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			prow.add_child(pl)

			if peer_id != my_id:
				var aid_btn := Button.new()
				aid_btn.text = "🤝 +10 Su & +20 Sikke Gönder"
				_style_button(aid_btn, Color(0.24, 0.20, 0.12), Color(0.86, 0.70, 0.36), 11, 8, 8, 4)
				var cap_pid := peer_id
				aid_btn.pressed.connect(func():
					var res := MultiplayerManager.send_aid_package(cap_pid, 10.0, 5.0, 20)
					_show_toast(str(res.get("msg", "")))
				)
				prow.add_child(aid_btn)


