extends Control

## Canlı 3B sahneli etkileşim penceresi. Üç işi vardır:
##   open_work   : iş simülasyonu. Her adımda işin nasıl yapılacağına oyuncu karar verir.
##   open_use    : eşya yeme, içme ve kullanma simülasyonu.
##   open_vendor : pazar esnafıyla sohbet, pazarlık ve alışveriş.

const ExtraStories = preload("res://scripts/ExtraStories.gd")

const EraArchitecture = preload("res://scripts/EraArchitecture.gd")

const MISTAKE_LOSS := 8.0
const STAT_NAMES := {"water": "Su", "food": "Gıda", "order": "Düzen"}
const GOOD := Color(0.50, 0.98, 0.68)
const BAD := Color(1.0, 0.52, 0.42)

const EDIBLE := ["salted_fish", "barley_ration", "siyez_seeds"]
const DRINKABLE := ["water_amphora", "waterskin"]

## [düğme, etki çarpanı, ek etki, sonuç]
const USE_WAYS := {
	"ic": [
		["🥤 Yudum yudum iç", 1.0, {}, "Serin su boğazından süzüldü. Tek damla ziyan olmadı."],
		["🤝 Yarısını komşunla paylaş", 0.6, {"order": 7}, "Komşun da kana kana içti; dualarını aldın."],
		["💨 Bir dikişte kafana dik", 0.5, {}, "Aceleden yarısı üstüne döküldü!"]
	],
	"ye": [
		["🍽 Yavaş yavaş ye", 1.0, {}, "Lokmaları iyi çiğnedin, karnın doydu."],
		["🤝 Sofrayı kur, bölüş", 0.6, {"order": 7}, "Az yedin ama sofrada kimse aç kalmadı."],
		["💨 Aceleyle yut", 0.65, {"water": -4}, "Lokma boğazına durdu, üstüne su içmek zorunda kaldın."]
	],
	"kullan": [
		["🛠 Ölçerek, dikkatle uygula", 1.0, {}, "İş temiz oldu, tam verim alındı."],
		["🤝 Bir ustayla birlikte yap", 0.8, {"order": 6}, "Usta da öğrendi, sen de. Mahalle memnun."],
		["💨 Aceleye getir", 0.45, {}, "Yarım yamalak oldu, etkisi az kaldı."]
	]
}

var ui: Node
var wc: Node
var card: PanelContainer
var viewport: SubViewport
var stage_root: Node3D
var piece_root: Node3D
var rig: Node3D
var held: Node3D
var backdrop: Node3D
var backdrop_theme: String = ""
var body: VBoxContainer
var bar: ProgressBar
var stats_lbl: Label

var clock: float = 0.0
var motion: String = "" # "", "is", "ic", "ye", "kullan", "konus"
var motion_left: float = 0.0
var motion_len: float = 1.0
var motion_done: Callable
var on_close: Callable


func setup(main_ui: Node, world: Node) -> void:
	ui = main_ui
	wc = world
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.03, 0.66)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", ui._make_panel_style(Color(0.07, 0.09, 0.14, 0.98), Color(0.96, 0.80, 0.34), 24, 2, 22, 18))
	center.add_child(card)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	card.add_child(hb)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	hb.add_child(left)
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(380, 400)
	svc.stretch = true
	left.add_child(svc)
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	svc.add_child(viewport)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(380, 18)
	bar.show_percentage = false
	bar.max_value = 1.0
	ui._style_bar(bar, Color(0.95, 0.72, 0.28))
	left.add_child(bar)
	stats_lbl = ui._make_label("", 14, Color(0.80, 0.92, 1.0), 1)
	left.add_child(stats_lbl)

	body = VBoxContainer.new()
	body.custom_minimum_size = Vector2(500, 430)
	body.add_theme_constant_override("separation", 9)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(body)
	_build_stage()


func _build_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.72, 0.78)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.84, 0.80)
	env.ambient_light_energy = 0.62
	var we := WorldEnvironment.new()
	we.environment = env
	viewport.add_child(we)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-44, -28, 0)
	light.light_color = Color(1.0, 0.94, 0.84)
	viewport.add_child(light)
	var cam := Camera3D.new()
	viewport.add_child(cam)
	cam.position = Vector3(1.0, 1.75, 4.0)
	cam.look_at_from_position(cam.position, Vector3(0.35, 1.0, 0.2))
	cam.fov = 42.0
	var disc := CylinderMesh.new()
	disc.top_radius = 30.0
	disc.bottom_radius = 30.0
	disc.height = 0.1
	CharacterMeshBuilder._add_mesh(viewport_root(), disc, CharacterMeshBuilder.make_mat(Color(0.78, 0.66, 0.46), 0.9), Vector3(0, -0.05, 0))


func viewport_root() -> Node3D:
	if stage_root == null:
		stage_root = Node3D.new()
		viewport.add_child(stage_root)
	return stage_root


func is_open() -> bool:
	return visible


# =============================================================================
# SAHNE
# =============================================================================
func _set_scene(style: String, variety: int = 0, held_item: String = "") -> void:
	if rig:
		rig.queue_free()
	if piece_root:
		piece_root.queue_free()
	held = null
	if backdrop_theme != wc.active_theme_id:
		# Arka planda oynanan çağın kendi evi görünür
		backdrop_theme = wc.active_theme_id
		if backdrop:
			backdrop.queue_free()
		backdrop = Node3D.new()
		backdrop.position = Vector3(-1.2, 0, -8.5)
		backdrop.rotation.y = PI - 0.3
		viewport_root().add_child(backdrop)
		EraArchitecture.build_home(backdrop, backdrop_theme)
	piece_root = Node3D.new()
	viewport_root().add_child(piece_root)
	rig = CharacterMeshBuilder.build_character(style, variety)
	rig.rotation.y = 0.45
	viewport_root().add_child(rig)
	if held_item != "":
		var hand := rig.find_child("PropPivot", true, false) as Node3D
		if hand:
			for c in hand.get_children():
				(c as Node3D).visible = false
			held = item_model(held_item)
			hand.add_child(held)


static func item_model(item_id: String) -> Node3D:
	var n := Node3D.new()
	var clay := CharacterMeshBuilder.make_mat(Color(0.76, 0.42, 0.26), 0.8)
	var s := SphereMesh.new()
	s.radius = 0.11
	s.height = 0.30
	match item_id:
		"water_amphora", "waterskin":
			CharacterMeshBuilder._add_mesh(n, s, clay if item_id == "water_amphora" else CharacterMeshBuilder.make_mat(Color(0.44, 0.27, 0.16), 0.7), Vector3.ZERO)
			var neck := CylinderMesh.new()
			neck.top_radius = 0.05
			neck.bottom_radius = 0.04
			neck.height = 0.10
			CharacterMeshBuilder._add_mesh(n, neck, clay, Vector3(0, 0.17, 0))
		"salted_fish":
			var silver := CharacterMeshBuilder.make_mat(Color(0.66, 0.72, 0.78), 0.35, 0.3)
			CharacterMeshBuilder._add_mesh(n, s, silver, Vector3.ZERO, Vector3.ZERO, Vector3(0.55, 1.1, 0.9))
			var tail := PrismMesh.new()
			tail.size = Vector3(0.05, 0.10, 0.16)
			CharacterMeshBuilder._add_mesh(n, tail, silver, Vector3(0, -0.19, 0))
		"barley_ration", "siyez_seeds":
			CharacterMeshBuilder._add_mesh(n, s, CharacterMeshBuilder.make_mat(Color(0.80, 0.56, 0.28), 0.9), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.7, 0.7))
		_:
			var b := BoxMesh.new()
			b.size = Vector3(0.16, 0.16, 0.10)
			CharacterMeshBuilder._add_mesh(n, b, CharacterMeshBuilder.make_mat(Color(0.80, 0.64, 0.30), 0.4, 0.5), Vector3.ZERO)
	return n


## İşin sahnedeki parçası: doğru kararda sağlam, yanlışta kırık/kararmış parça eklenir.
func _add_piece(kind: String, idx: int, ok: bool) -> void:
	var n := Node3D.new()
	n.position = Vector3(1.15, 0, 0.35)
	piece_root.add_child(n)
	var tint := Color(1, 1, 1) if ok else Color(0.42, 0.24, 0.20)
	var tilt := Vector3.ZERO if ok else Vector3(0, 14, 21)
	match kind:
		"ahsap":
			var m := BoxMesh.new()
			m.size = Vector3(1.0, 0.14, 0.42)
			CharacterMeshBuilder._add_mesh(n, m, CharacterMeshBuilder.make_mat(Color(0.62, 0.42, 0.24) * tint, 0.8), Vector3(0, 0.16 + 0.24 * idx, 0), tilt)
		"kuyu":
			var m := TorusMesh.new()
			m.inner_radius = 0.34
			m.outer_radius = 0.54
			CharacterMeshBuilder._add_mesh(n, m, CharacterMeshBuilder.make_mat(Color(0.74, 0.68, 0.58) * tint, 0.9), Vector3(0, 0.12 + 0.20 * idx, 0), tilt * 0.6)
			if ok:
				var w := CylinderMesh.new()
				w.top_radius = 0.36
				w.bottom_radius = 0.36
				w.height = 0.04
				CharacterMeshBuilder._add_mesh(n, w, CharacterMeshBuilder.make_mat(Color(0.16, 0.52, 0.72), 0.1), Vector3(0, 0.08 + 0.18 * idx, 0))
		"fide":
			var stem := CylinderMesh.new()
			stem.top_radius = 0.02
			stem.bottom_radius = 0.03
			stem.height = 0.5 if ok else 0.2
			var col := Color(0.30, 0.62, 0.24) if ok else Color(0.50, 0.38, 0.18)
			var x := -0.45 + 0.42 * idx
			CharacterMeshBuilder._add_mesh(n, stem, CharacterMeshBuilder.make_mat(col, 0.8), Vector3(x, stem.height * 0.5, 0), tilt * 2.0)
			var leaf := SphereMesh.new()
			leaf.radius = 0.15 if ok else 0.07
			leaf.height = leaf.radius * 2.0
			CharacterMeshBuilder._add_mesh(n, leaf, CharacterMeshBuilder.make_mat(col, 0.7), Vector3(x, stem.height, 0))
		"boru":
			var m := CylinderMesh.new()
			m.top_radius = 0.12
			m.bottom_radius = 0.12
			m.height = 0.5
			CharacterMeshBuilder._add_mesh(n, m, CharacterMeshBuilder.make_mat(Color(0.50, 0.62, 0.70) * tint, 0.35, 0.5), Vector3(-0.45 + 0.5 * idx, 0.45, 0), Vector3(0, 0, 90) + tilt)
			if ok:
				var ring := TorusMesh.new()
				ring.inner_radius = 0.10
				ring.outer_radius = 0.17
				CharacterMeshBuilder._add_mesh(n, ring, CharacterMeshBuilder.make_mat(Color(0.86, 0.60, 0.22), 0.3, 0.6), Vector3(-0.2 + 0.5 * idx, 0.45, 0), Vector3(0, 0, 90))
		_:
			var m := BoxMesh.new()
			m.size = Vector3(0.52, 0.30, 0.44)
			CharacterMeshBuilder._add_mesh(n, m, CharacterMeshBuilder.make_mat(Color(0.76, 0.72, 0.64) * tint, 0.92), Vector3([-0.28, 0.28, 0.0][idx % 3], 0.16 + (0.31 if idx == 2 else 0.0), 0), tilt)


func _play(kind: String, seconds: float, done: Callable) -> void:
	motion = kind
	motion_len = seconds
	motion_left = seconds
	motion_done = done


func _process(delta: float) -> void:
	if not visible:
		return
	clock += delta
	var f: Array = ["water", "food", "social_order"].map(func(k): return int(GameData.get(k)))
	stats_lbl.text = "💧 Su %d%%    🌾 Gıda %d%%    ⚖ Düzen %d%%    💰 %d" % [f[0], f[1], f[2], GameData.coins]
	if rig == null:
		return
	CharacterMeshBuilder.animate_rig(rig, clock, 0.0)
	var arm := rig.get_node_or_null("TorsoNode/RightArmPivot") as Node3D
	var head := rig.get_node_or_null("TorsoNode/HeadNode") as Node3D
	if motion == "":
		return
	motion_left -= delta
	var t := clampf(1.0 - motion_left / motion_len, 0.0, 1.0)
	bar.value = t
	if arm:
		match motion:
			"is", "kullan":
				arm.rotation.x = -1.15 - 0.85 * sin(clock * 11.0)
			"ic", "ye":
				var lift := absf(sin(t * PI * 3.0)) # üç yudum / üç lokma
				arm.rotation.x = lerpf(-0.3, -2.25, lift)
				arm.rotation.z = lerpf(0.0, -0.42, lift)
				if head and motion == "ic":
					head.rotation.x = -0.32 * lift
				if held:
					held.rotation.x = lift * (2.1 if motion == "ic" else 0.4)
					if motion == "ye":
						held.scale = Vector3.ONE * maxf(1.0 - 0.33 * floorf(t * 3.0 + 0.5), 0.05)
			"konus":
				arm.rotation.x = -0.9 + 0.35 * sin(clock * 5.0)
	if motion_left <= 0.0:
		motion = ""
		if arm:
			arm.rotation.z = 0.0
		if head:
			head.rotation.x = 0.0
		var cb := motion_done
		motion_done = Callable()
		if cb.is_valid():
			cb.call()


# =============================================================================
# ARAYÜZ PARÇALARI
# =============================================================================
func _open(border: Color) -> void:
	visible = true
	motion = ""
	bar.value = 0.0
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	wc.set_dialogue_pause(true)
	card.add_theme_stylebox_override("panel", ui._make_panel_style(Color(0.07, 0.09, 0.14, 0.98), border, 24, 2, 22, 18))


func _close() -> void:
	visible = false
	motion = ""
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var cb := on_close
	on_close = Callable()
	if cb.is_valid():
		cb.call()


func _clear() -> void:
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()


func _text(txt: String, size_px: int = 16, col: Color = Color(0.97, 0.97, 1.0)) -> Label:
	var l: Label = ui._make_label(txt, size_px, col, 1)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(500, 0)
	body.add_child(l)
	return l


func _paper(txt: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui._make_parchment_style(18, 12))
	var l: Label = ui._make_ink_label(txt, 16, Color(0.16, 0.10, 0.05))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(460, 0)
	p.add_child(l)
	body.add_child(p)


func _button(txt: String, pressed: Callable, bg: Color = Color(0.12, 0.18, 0.28), enabled: bool = true) -> Button:
	var b := Button.new()
	b.text = txt
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(500, 44)
	b.disabled = not enabled
	ui._style_button(b, bg, Color(0.76, 0.64, 0.34), 15, 14)
	b.pressed.connect(pressed)
	body.add_child(b)
	return b


# =============================================================================
# 1. İŞ SİMÜLASYONU
# =============================================================================
## steps: [[soru, [doğru, sonuç], [yanlış, sonuç, kayıp], [yanlış, sonuç, kayıp]], ...]
func open_work(title: String, kind: String, steps: Array, done: Callable) -> void:
	_open(Color(0.95, 0.72, 0.28))
	_set_scene(_player_style())
	_work_step(title, kind, steps, 0, 0, done)


func _player_style() -> String:
	return str(GameData.get_selected_character().get("costume_style", "antiquity_farmer"))


func _work_step(title: String, kind: String, steps: Array, idx: int, right: int, done: Callable) -> void:
	_clear()
	bar.value = 0.0
	var step: Array = steps[idx]
	_text("⚒ %s  •  Adım %d / %d" % [title, idx + 1, steps.size()], 14, Color(1.0, 0.84, 0.36))
	_paper(step[0])
	_text("Nasıl yapacaksın? Yanlış karar su, gıda ya da düzen kaybettirir.", 13, Color(0.78, 0.84, 0.92))
	var order := [1, 2, 3]
	order.shuffle()
	for o in order:
		var opt: Array = step[o]
		var btn := _button(opt[0], func(): _work_choose(title, kind, steps, idx, right, opt, done))
		btn.set_meta("dogru", opt.size() == 2)


func _work_choose(title: String, kind: String, steps: Array, idx: int, right: int, opt: Array, done: Callable) -> void:
	_clear()
	_text("⚒ Çalışıyorsun...", 20, Color(1.0, 0.90, 0.60))
	_text(opt[0], 16)
	_play("is", 1.7, func(): _work_result(title, kind, steps, idx, right, opt, done))


func _work_result(title: String, kind: String, steps: Array, idx: int, right: int, opt: Array, done: Callable) -> void:
	_clear()
	var ok := opt.size() == 2
	_add_piece(kind, idx, ok)
	if ok:
		right += 1
		_text("✔ Doğru karar!", 22, GOOD)
		_text(opt[1], 17)
	else:
		wc.lose_stat(opt[2], MISTAKE_LOSS)
		_text("✖ Yanlış karar!   -%d %s" % [int(MISTAKE_LOSS), STAT_NAMES[opt[2]]], 22, BAD)
		_text(opt[1], 17)
		_text("Doğrusu: %s. %s" % [steps[idx][1][0], steps[idx][1][1]], 15, Color(0.80, 0.92, 1.0))
	if idx + 1 < steps.size():
		_button("SONRAKİ ADIM  ➔", func(): _work_step(title, kind, steps, idx + 1, right, done), Color(0.12, 0.42, 0.56))
	else:
		_button("İŞİ BİTİR  (%d / %d doğru)  ➔" % [right, steps.size()], func():
			on_close = func(): done.call(right, steps.size())
			_close()
		, Color(0.12, 0.42, 0.56))


# =============================================================================
# 2. YEME, İÇME, KULLANMA
# =============================================================================
static func use_kind(item_id: String) -> String:
	return "ye" if item_id in EDIBLE else ("ic" if item_id in DRINKABLE else "kullan")


func open_use(slot_idx: int, done: Callable) -> void:
	var entry = GameData.inventory_slots[slot_idx]
	if entry == null:
		return
	var item_id: String = entry["id"]
	var def := GameData.get_item_def(item_id)
	var kind := use_kind(item_id)
	_open(Color(0.42, 0.82, 1.0))
	_set_scene(_player_style(), 0, item_id)
	_clear()
	_text({"ye": "🍽 YEMEK ZAMANI", "ic": "💧 SU İÇME", "kullan": "🛠 EŞYA KULLANMA"}[kind], 14, Color(1.0, 0.84, 0.36))
	_text(def["name"], 22)
	_paper(def["desc"])
	for way in USE_WAYS[kind]:
		_button(way[0], func(): _use_play(slot_idx, item_id, kind, way, done))
	_button("Vazgeç", func():
		on_close = done
		_close()
	, Color(0.30, 0.14, 0.12))


func _use_play(slot_idx: int, item_id: String, kind: String, way: Array, done: Callable) -> void:
	_clear()
	_text({"ye": "Yiyorsun...", "ic": "İçiyorsun...", "kullan": "Uyguluyorsun..."}[kind], 22, Color(1.0, 0.90, 0.60))
	_play(kind, 3.0 if way[1] >= 0.8 else 1.8, func():
		var entry = GameData.inventory_slots[slot_idx]
		if entry == null or entry["id"] != item_id:
			_close()
			return
		var gain := GameData.use_inventory_item_scaled(slot_idx, way[1], way[2])
		_clear()
		if held:
			held.visible = false
		_text(way[3], 18)
		_text("Etki:  " + ui._format_deltas(gain), 16, GOOD)
		_button("TAMAM  ➔", func():
			on_close = done
			_close()
		, Color(0.12, 0.42, 0.56))
	)


# =============================================================================
# 3. PAZAR ESNAFI
# =============================================================================
func open_vendor(v: Dictionary) -> void:
	_open(Color(1.0, 0.82, 0.34))
	_set_scene(v["style"], v["variety"])
	for i in range(v["goods"].size()):
		var m := item_model(v["goods"][i])
		m.position = Vector3(0.75 + 0.45 * i, 0.98, 0.75)
		m.scale = Vector3.ONE * 1.5
		piece_root.add_child(m)
	var table := BoxMesh.new()
	table.size = Vector3(1.5, 0.75, 0.55)
	CharacterMeshBuilder._add_mesh(piece_root, table, CharacterMeshBuilder.make_mat(Color(0.52, 0.36, 0.22), 0.8), Vector3(1.0, 0.38, 0.75))
	if not v.has("ratio"):
		v["ratio"] = 1.0
		v["talk"] = 0
	_play("konus", 1.6, Callable())
	_vendor_home(v, "Hoş geldin! " + str(v["lines"][0]))


func vendor_price(v: Dictionary, item_id: String) -> int:
	return maxi(1, int(roundf(GameData.get_dynamic_market_price(item_id) * float(v["ratio"]))))


func _vendor_home(v: Dictionary, says: String) -> void:
	_clear()
	_text("%s  •  %s" % [v["title"], v["job"]], 14, Color(1.0, 0.84, 0.36))
	_text(v["name"], 22)
	_paper("“%s”" % says)
	_button("💬 Sohbet et", func():
		v["talk"] += 1
		_play("konus", 2.0, Callable())
		_vendor_home(v, v["lines"][v["talk"] % v["lines"].size()])
	)
	for item_id in v["goods"]:
		var price := vendor_price(v, item_id)
		var def := GameData.get_item_def(item_id)
		_button("🧺 %s al  •  %d %s  (çantanda %d)" % [def["name"], price, GameData.currency_name, GameData.count_inventory_item(item_id)],
			func(): _vendor_buy(v, item_id), Color(0.14, 0.34, 0.24), GameData.coins >= price)
	if not v.get("haggled", false):
		_button("⚖ Pazarlık yap", func(): _vendor_haggle(v))
	_button("Hoşça kal", func():
		on_close = func(): wc.set_dialogue_pause(false)
		_close()
	, Color(0.30, 0.14, 0.12))


func _vendor_buy(v: Dictionary, item_id: String) -> void:
	var res := GameData.buy_market_supply(item_id, vendor_price(v, item_id))
	if not res["ok"]:
		_vendor_home(v, res["msg"])
		return
	_clear()
	_text("✔ Alışveriş tamam!", 22, GOOD)
	_text(res["msg"], 16)
	var def := GameData.get_item_def(item_id)
	if def.get("usable", false):
		var verb: String = {"ye": "🍽 Hemen burada ye", "ic": "💧 Hemen burada iç", "kullan": "🛠 Hemen kullan"}[use_kind(item_id)]
		_button(verb, func():
			for i in range(GameData.inventory_slots.size()):
				var e = GameData.inventory_slots[i]
				if e != null and e["id"] == item_id:
					open_use(i, func(): open_vendor(v))
					return
		, Color(0.14, 0.34, 0.24))
	_button("🎒 Çantaya koy, alışverişe devam et", func(): _vendor_home(v, "Bereketini gör! Başka ne lazım?"))


## Her satıcının huyu farklıdır: üç yoldan yalnız biri fiyatı düşürür.
func _vendor_haggle(v: Dictionary) -> void:
	_clear()
	_text("⚖ PAZARLIK  •  %s" % v["name"], 14, Color(1.0, 0.84, 0.36))
	_paper("“Söyle bakalım, neden sana indirim yapayım?”")
	var ways := ["Malını övüp hatırını sor", "Komşu tezgâhta daha ucuz olduğunu söyle", "Her gün senden alacağına söz ver"]
	for i in range(3):
		_button(ways[i], func():
			v["haggled"] = true
			_play("konus", 1.6, Callable())
			if i == int(v["mood"]):
				v["ratio"] = 0.78
				_vendor_home(v, "Ağzın bal yiyor! Peki, sana özel ucuz olsun.")
			else:
				v["ratio"] = 1.08
				_vendor_home(v, "Olmadı şimdi... Bu lafın üstüne fiyatı biraz artırdım.")
		)
	_button("Vazgeç", func(): _vendor_home(v, "Olsun, fiyat etiketi ortada."), Color(0.30, 0.14, 0.12))
