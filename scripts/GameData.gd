extends Node

## Çağlar Boyunca Kuraklıklar - Küresel Kuraklık Tarihi, 12 Karaktere Özel Mekan (Konaklama, Çalışma, Toplumsal Alan), NPC ve Görev Veritabanı

signal stats_changed(water: float, food: float, order: float, time_left: float)
signal quest_updated(step_index: int, total_steps: int, quest_text: String, target_id: String)
signal inventory_changed()
signal market_changed()
signal farm_changed()

const INV_COLS := 5
const INV_ROWS := 4
const INV_SIZE := 20

const CHEST_COLS := 4
const CHEST_ROWS := 4
const CHEST_SIZE := 16

const STALL_SIZE := 3

var inventory_slots: Array = []
var home_chest_slots: Array = []
var market_stall_slots: Array = []
var items_db: Dictionary = {}
var item_icon_cache: Dictionary = {}

# Tarla İşleme ve Ürün Seçimi Durumu
var farm_crops_db: Dictionary = {}
var farm_state: Dictionary = {
	"planted": false,
	"crop_id": "",
	"progress": 0.0,
	"duration": 16.0,
	"watered": false,
	"ready": false
}

# Ekonomi, Pazar ve Kuraklık Fiyat Dinamiği
var coins: int = 120
var currency_name: String = "Gümüş Drahmi"
var active_market_weather_idx: int = 0
var market_conditions: Array[Dictionary] = []

var current_era_index: int = 0
var selected_char_index: int = 0

var lineage_history: Array[Dictionary] = []
var erased_character_ids: Array[String] = []
var legacy_water_bonus: float = 0.0
var legacy_food_bonus: float = 0.0
var legacy_order_bonus: float = 0.0

var water: float = 65.0
var food: float = 65.0
var social_order: float = 70.0
var drought_time_left: float = 180.0
var max_drought_time: float = 180.0

var texture_cache: Dictionary = {}

const HERO_BANNER_PATH := "res://assets/textures/ui/title_masterpiece.png"
const EXTINCTION_BANNER_PATH := "res://assets/textures/ui/extinction_banner.png"
const TEX_CRACKED_EARTH_PATH := "res://assets/textures/world/tex_cracked_earth.png"
const TEX_ANCIENT_STONE_PATH := "res://assets/textures/world/tex_ancient_stone.png"
const TEX_FERTILE_SOIL_PATH := "res://assets/textures/world/tex_fertile_soil.png"

var eras: Array[Dictionary] = []


func _ready() -> void:
	_setup_input_map()
	_build_items_catalog()
	_build_database()
	_reset_storage_grids("ionian_fisherman")


func _setup_input_map() -> void:
	var bindings := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE],
		"sprint": [KEY_SHIFT],
		"interact": [KEY_E, KEY_F],
		"toggle_inventory": [KEY_I, KEY_TAB],
		"toggle_market": [KEY_P, KEY_M],
		"cam_left": [KEY_Q],
		"cam_right": [KEY_R]
	}
	for action_name in bindings.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		InputMap.action_erase_events(action_name)
		for key_code in bindings[action_name]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key_code
			InputMap.action_add_event(action_name, ev)


func load_texture_safe(res_path: String, fallback_color_a: Color = Color(0.55, 0.36, 0.16), fallback_color_b: Color = Color(0.22, 0.13, 0.06)) -> Texture2D:
	if texture_cache.has(res_path):
		return texture_cache[res_path]

	if ResourceLoader.exists(res_path):
		var loaded = ResourceLoader.load(res_path)
		if loaded is Texture2D:
			texture_cache[res_path] = loaded
			return loaded

	var global_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(global_path):
		var img := Image.new()
		var err := img.load(global_path)
		if err == OK and not img.is_empty():
			var tex := ImageTexture.create_from_image(img)
			texture_cache[res_path] = tex
			return tex

	var grad := Gradient.new()
	grad.set_color(0, fallback_color_a)
	grad.set_color(1, fallback_color_b)
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 256
	gtex.height = 256
	gtex.fill = GradientTexture2D.FILL_LINEAR
	gtex.fill_from = Vector2(0.0, 0.0)
	gtex.fill_to = Vector2(1.0, 1.0)
	texture_cache[res_path] = gtex
	return gtex


func reset_campaign() -> void:
	current_era_index = 0
	selected_char_index = 0
	lineage_history.clear()
	erased_character_ids.clear()
	legacy_water_bonus = 0.0
	legacy_food_bonus = 0.0
	legacy_order_bonus = 0.0


func is_character_erased(char_id: String) -> bool:
	return erased_character_ids.has(char_id)


func mark_current_character_erased() -> void:
	var char_data := get_selected_character()
	var cid: String = char_data.get("id", "")
	if cid != "" and not erased_character_ids.has(cid):
		erased_character_ids.append(cid)


func are_all_era_characters_erased(era_idx: int) -> bool:
	if era_idx < 0 or era_idx >= eras.size():
		return false
	var chars: Array = eras[era_idx]["characters"]
	for c in chars:
		if not erased_character_ids.has(c["id"]):
			return false
	return true


func record_era_victory_and_advance() -> bool:
	var era := get_current_era()
	var ch := get_selected_character()
	lineage_history.append({
		"era_title": era["title"],
		"era_dates": era["dates"],
		"char_name": ch["name"],
		"char_role": ch["role_badge"],
		"water": int(round(water)),
		"food": int(round(food)),
		"order": int(round(social_order))
	})
	legacy_water_bonus = minf(legacy_water_bonus + 5.0, 18.0)
	legacy_food_bonus = minf(legacy_food_bonus + 5.0, 18.0)
	legacy_order_bonus = minf(legacy_order_bonus + 5.0, 18.0)

	if current_era_index + 1 < eras.size():
		current_era_index += 1
		selected_char_index = 0
		return true
	return false


func get_current_era() -> Dictionary:
	return eras[clampi(current_era_index, 0, eras.size() - 1)]


func get_selected_character() -> Dictionary:
	var era := get_current_era()
	var chars: Array = era["characters"]
	return chars[clampi(selected_char_index, 0, chars.size() - 1)]


func start_mission_stats() -> void:
	var ch := get_selected_character()
	var cid: String = ch.get("id", "ionian_fisherman")
	var start_stats: Dictionary = ch["start_stats"]
	water = clampf(float(start_stats["water"]) + legacy_water_bonus, 20.0, 100.0)
	food = clampf(float(start_stats["food"]) + legacy_food_bonus, 20.0, 100.0)
	social_order = clampf(float(start_stats["order"]) + legacy_order_bonus, 20.0, 100.0)
	max_drought_time = float(get_current_era().get("duration", 190.0))
	drought_time_left = max_drought_time
	var roster := get_civilization_roster(cid)
	currency_name = roster.get("currency", "Akçe")
	coins = 120
	active_market_weather_idx = 0
	farm_state = {"planted": false, "crop_id": "", "progress": 0.0, "duration": 16.0, "watered": false, "ready": false}
	_reset_storage_grids(cid)


func _build_items_catalog() -> void:
	farm_crops_db = {
		"siyez_wheat": {
			"name": "Siyez & Karakılçık Buğdayı",
			"tag": "Kuraklığa Çok Dayanıklı",
			"water_cost": 4,
			"duration": 14.0,
			"reward_item": "siyez_seeds",
			"reward_qty": 2,
			"bonus_food": 10,
			"bonus_coins": 0,
			"icon_path": "res://assets/textures/icons/icon_siyez_seeds.svg",
			"desc": "Az su ister, bol ata tohumu verir."
		},
		"drought_lentil": {
			"name": "Kurakçıl Mercimek & Nohut",
			"tag": "Toprak Onarıcı • En Az Su",
			"water_cost": 2,
			"duration": 12.0,
			"reward_item": "barley_ration",
			"reward_qty": 2,
			"bonus_food": 12,
			"bonus_coins": 12,
			"icon_path": "res://assets/textures/icons/icon_barley_ration.svg",
			"desc": "Neredeyse susuz büyür, toprağı besler."
		},
		"olive_fig": {
			"name": "Zeytin & Kuru İncir Fidesi",
			"tag": "Yüksek Pazar Geliri",
			"water_cost": 6,
			"duration": 17.0,
			"reward_item": "barley_ration",
			"reward_qty": 1,
			"bonus_food": 6,
			"bonus_coins": 48,
			"icon_path": "res://assets/textures/icons/icon_coin.svg",
			"desc": "Pazarda yüksek sikke kazandırır."
		},
		"irrigated_garden": {
			"name": "Sulu Bostan & Sebze",
			"tag": "Maksimum Gıda • Bol Su İster",
			"water_cost": 12,
			"duration": 15.0,
			"reward_item": "barley_ration",
			"reward_qty": 3,
			"bonus_food": 20,
			"bonus_coins": 15,
			"icon_path": "res://assets/textures/icons/icon_water_amphora.svg",
			"desc": "Çok su harcar ama yüksek gıda sağlar."
		}
	}
	market_conditions = [
		{
			"id": "severe_drought_fish",
			"title": "🔥 Kavurucu Kurak Gün — Nehir ve Tarlalar Çekildi!",
			"desc": "Tarla mahsulü azalınca halk balık ve suya yöneldi: Balık +%75, Su Amforası ve Tulumu +%80 değerlendi!",
			"mults": {"salted_fish": 1.75, "water_amphora": 1.80, "waterskin": 1.75, "siyez_seeds": 1.25}
		},
		{
			"id": "sam_wind_famine",
			"title": "🌾 Sam Yeli Dalgası — Tohum ve Tahıl Talebi Zirvede!",
			"desc": "Kavurucu rüzgâr ekinleri vurdu: Ata Tohumluk Siyez +%85, Arpa Tayını +%65, Balık +%45 zamlandı!",
			"mults": {"siyez_seeds": 1.85, "barley_ration": 1.65, "salted_fish": 1.45, "water_amphora": 1.35}
		},
		{
			"id": "canal_repair_rush",
			"title": "🧱 Sarnıç ve Su Kanalı Onarım Seferberliği",
			"desc": "Su sızıntılarına karşı Kireç Harcı +%80, Valf/Sensör/Aletler +%60 daha yüksek fiyattan alıcı buluyor!",
			"mults": {"lime_mortar": 1.80, "steam_valve": 1.65, "smart_sensor": 1.65, "bronze_chisel": 1.55, "qanat_scroll": 1.50}
		},
		{
			"id": "caravan_market_day",
			"title": "⚖ Büyük Kervan Pazarı — Ticaret Canlandı",
			"desc": "Komşu yerleşimlerden tüccarlar pazara indi: Balık +%55, Mühür & Cetvel +%60, Su Amforası +%45 yüksek!",
			"mults": {"salted_fish": 1.55, "royal_seal": 1.60, "qanat_scroll": 1.60, "water_amphora": 1.45}
		}
	]

	items_db = {
		"water_amphora": {
			"name": "Mühürlü Su Amforası",
			"category": "Su Kabı",
			"icon_path": "res://assets/textures/icons/icon_water_amphora.svg",
			"base_price": 34,
			"desc": "Buharlaşmayı önleyen balmumu mühürlü pişmiş toprak su amforası. Kullanıldığında +14 Su Rezervi sağlar.",
			"usable": true, "water": 14, "food": 0, "order": 2
		},
		"waterskin": {
			"name": "Deri Su Tulumu",
			"category": "Su Kabı",
			"icon_path": "res://assets/textures/icons/icon_waterskin.svg",
			"base_price": 26,
			"desc": "Serin kaynak suyu taşıyan geleneksel dikişli deri matara. Kullanıldığında +12 Su Rezervi sağlar.",
			"usable": true, "water": 12, "food": 0, "order": 0
		},
		"salted_fish": {
			"name": "Tuzlanmış Deniz Balığı",
			"category": "Deniz Ürünü",
			"icon_path": "res://assets/textures/icons/icon_salted_fish.svg",
			"base_price": 38,
			"desc": "Açık deniz oltası ve ağlarıyla yakalanıp tuzlanmış balık. Kurak günlerde pazarda değeri hızla artar! (+15 Gıda)",
			"usable": true, "water": -1, "food": 15, "order": 3
		},
		"barley_ration": {
			"name": "Arpa ve Kuru İncir Tayını",
			"category": "Erzak",
			"icon_path": "res://assets/textures/icons/icon_barley_ration.svg",
			"base_price": 30,
			"desc": "Kuraklık yıllarının dayanıklı tahıl ve kuru meyve çuvalı. Kullanıldığında +13 Gıda ve +3 Düzen sağlar.",
			"usable": true, "water": 0, "food": 13, "order": 3
		},
		"siyez_seeds": {
			"name": "Ata Tohumluk Siyez & Karakılçık",
			"category": "Tohum",
			"icon_path": "res://assets/textures/icons/icon_siyez_seeds.svg",
			"base_price": 44,
			"desc": "Derin köklü, kuraklığa dirençli ata buğdayı demeti. Kullanıldığında +16 Gıda ve +5 Düzen kazandırır.",
			"usable": true, "water": 2, "food": 16, "order": 5
		},
		"fishing_net": {
			"name": "Balıkçı Oltası ve Keten Ağ",
			"category": "Meslek Aleti",
			"icon_path": "res://assets/textures/icons/icon_fishing_rod.svg",
			"base_price": 52,
			"desc": "Ahşap olta kamışı, mantar şamandıra ve derin su balık ağı takımı.",
			"usable": false, "water": 0, "food": 0, "order": 0
		},
		"bronze_chisel": {
			"name": "Taşçı Tokmağı ve Bronz Keski",
			"category": "Meslek Aleti",
			"icon_path": "res://assets/textures/icons/icon_bronze_chisel.svg",
			"base_price": 54,
			"desc": "Su kanalı kayalarını ve sarnıç taşlarını yontmakta kullanılan usta takımı.",
			"usable": false, "water": 0, "food": 0, "order": 0
		},
		"lime_mortar": {
			"name": "Su Yalıtım Kireç Harcı",
			"category": "Yapı Malzemesi",
			"icon_path": "res://assets/textures/icons/icon_lime_mortar.svg",
			"base_price": 36,
			"desc": "Çatlayan sarnıç ve su kemeri derzlerini sızdırmaz yapan harç kovası ve mala. (+15 Su)",
			"usable": true, "water": 15, "food": 0, "order": 4
		},
		"royal_seal": {
			"name": "Resmî Adalet ve İaşe Mührü",
			"category": "Yönetim",
			"icon_path": "res://assets/textures/icons/icon_royal_seal.svg",
			"base_price": 48,
			"desc": "Karaborsayı önleyen ve adil su/erzak dağıtımını sağlayan mühür. (+16 Toplumsal Düzen)",
			"usable": true, "water": 0, "food": 4, "order": 16
		},
		"qanat_scroll": {
			"name": "Kehriz ve Su Saati Planı",
			"category": "Bilim & Hukuk",
			"icon_path": "res://assets/textures/icons/icon_qanat_scroll.svg",
			"base_price": 46,
			"desc": "Yeraltı su kanallarının eğimini ve adil su nöbetini gösteren parşömen cetvel. (+10 Su, +10 Düzen)",
			"usable": true, "water": 10, "food": 0, "order": 10
		},
		"steam_valve": {
			"name": "Pirinç Basınç Valfi ve Manometre",
			"category": "Mühendislik",
			"icon_path": "res://assets/textures/icons/icon_steam_valve.svg",
			"base_price": 50,
			"desc": "Derin kuyu tulumbalarının basıncını dengeleyen manometreli pirinç valf. (+16 Su)",
			"usable": true, "water": 16, "food": 0, "order": 4
		},
		"smart_sensor": {
			"name": "Dijital Toprak Nem ve Tuzluluk Sensörü",
			"category": "Modern Teknoloji",
			"icon_path": "res://assets/textures/icons/icon_smart_sensor.svg",
			"base_price": 58,
			"desc": "Damla sulama ve arıtma verimini maksimize eden elektronik sensör. (+18 Su, +8 Gıda)",
			"usable": true, "water": 18, "food": 8, "order": 4
		}
	}


func get_item_def(item_id: String) -> Dictionary:
	return items_db.get(item_id, {
		"name": item_id, "category": "Eşya",
		"icon_path": "res://assets/textures/icons/icon_barley_ration.svg",
		"base_price": 25, "desc": "Tarihsel malzeme.",
		"usable": false, "water": 0, "food": 0, "order": 0
	})


func get_item_icon(item_id: String) -> Texture2D:
	if item_icon_cache.has(item_id):
		return item_icon_cache[item_id]
	var def := get_item_def(item_id)
	var path: String = def.get("icon_path", "res://assets/textures/icons/icon_barley_ration.svg")
	var tex := load_texture_safe(path, Color(0.85, 0.68, 0.28), Color(0.22, 0.16, 0.10))
	item_icon_cache[item_id] = tex
	return tex


# =============================================================================
# PAZAR ALANI, DİNAMİK KURAKLIK FİYATLARI VE NPC PAZARLIK SİSTEMİ
# =============================================================================
func get_current_market_condition() -> Dictionary:
	if market_conditions.is_empty():
		return {"id": "normal", "title": "Normal Pazar Günü", "desc": "Fiyatlar dengeli.", "mults": {}}
	return market_conditions[clampi(active_market_weather_idx, 0, market_conditions.size() - 1)]


func advance_market_weather() -> Dictionary:
	active_market_weather_idx = (active_market_weather_idx + 1) % maxi(market_conditions.size(), 1)
	market_changed.emit()
	return get_current_market_condition()


func get_dynamic_market_price(item_id: String) -> int:
	var def := get_item_def(item_id)
	var base := float(def.get("base_price", 30))
	var cond := get_current_market_condition()
	var mults: Dictionary = cond.get("mults", {})
	var mult := float(mults.get(item_id, 1.0))

	# Gerçek zamanlı su ve gıda kıtlığı etkisi: su düştükçe balık ve su fiyatları ekstra artar!
	var drought_severity := clampf((75.0 - water) / 65.0, 0.0, 0.85)
	var food_scarcity := clampf((70.0 - food) / 65.0, 0.0, 0.75)

	if item_id == "salted_fish":
		mult += drought_severity * 0.65 + food_scarcity * 0.45
	elif item_id == "water_amphora" or item_id == "waterskin":
		mult += drought_severity * 0.75
	elif item_id == "siyez_seeds" or item_id == "barley_ration":
		mult += food_scarcity * 0.60

	return maxi(8, int(round(base * mult)))


func _reset_storage_grids(char_id: String) -> void:
	inventory_slots.resize(INV_SIZE)
	home_chest_slots.resize(CHEST_SIZE)
	market_stall_slots.resize(STALL_SIZE)
	for i in range(INV_SIZE):
		inventory_slots[i] = null
	for j in range(CHEST_SIZE):
		home_chest_slots[j] = null
	for k in range(STALL_SIZE):
		market_stall_slots[k] = null

	match char_id:
		"ionian_fisherman":
			inventory_slots[0] = {"id": "fishing_net", "qty": 1}
			inventory_slots[1] = {"id": "salted_fish", "qty": 3}
			inventory_slots[2] = {"id": "water_amphora", "qty": 2}
			home_chest_slots[0] = {"id": "salted_fish", "qty": 3}
			home_chest_slots[1] = {"id": "water_amphora", "qty": 2}
			home_chest_slots[2] = {"id": "barley_ration", "qty": 2}
			home_chest_slots[3] = {"id": "waterskin", "qty": 1}
			home_chest_slots[5] = {"id": "lime_mortar", "qty": 1}
		"urartian_craftsman":
			inventory_slots[0] = {"id": "bronze_chisel", "qty": 1}
			inventory_slots[1] = {"id": "lime_mortar", "qty": 3}
			inventory_slots[2] = {"id": "waterskin", "qty": 2}
			home_chest_slots[0] = {"id": "lime_mortar", "qty": 2}
			home_chest_slots[1] = {"id": "barley_ration", "qty": 2}
			home_chest_slots[2] = {"id": "water_amphora", "qty": 2}
			home_chest_slots[4] = {"id": "siyez_seeds", "qty": 1}
			home_chest_slots[6] = {"id": "salted_fish", "qty": 2}
		"hittite_ruler":
			inventory_slots[0] = {"id": "royal_seal", "qty": 1}
			inventory_slots[1] = {"id": "siyez_seeds", "qty": 2}
			inventory_slots[2] = {"id": "barley_ration", "qty": 2}
			home_chest_slots[0] = {"id": "siyez_seeds", "qty": 2}
			home_chest_slots[1] = {"id": "barley_ration", "qty": 2}
			home_chest_slots[2] = {"id": "royal_seal", "qty": 1}
			home_chest_slots[3] = {"id": "water_amphora", "qty": 2}
			home_chest_slots[4] = {"id": "salted_fish", "qty": 2}
		"seljuk_warden", "maya_astronomer", "andalusian_engineer":
			inventory_slots[0] = {"id": "qanat_scroll", "qty": 1}
			inventory_slots[1] = {"id": "water_amphora", "qty": 2}
			inventory_slots[2] = {"id": "barley_ration", "qty": 2}
			home_chest_slots[0] = {"id": "lime_mortar", "qty": 2}
			home_chest_slots[1] = {"id": "salted_fish", "qty": 2}
			home_chest_slots[2] = {"id": "qanat_scroll", "qty": 1}
			home_chest_slots[3] = {"id": "siyez_seeds", "qty": 2}
			home_chest_slots[4] = {"id": "waterskin", "qty": 2}
		"ottoman_kadi", "anatolian_seedkeeper", "hydro_rail_engineer":
			inventory_slots[0] = {"id": "siyez_seeds", "qty": 2}
			inventory_slots[1] = {"id": "steam_valve", "qty": 1}
			inventory_slots[2] = {"id": "barley_ration", "qty": 2}
			home_chest_slots[0] = {"id": "siyez_seeds", "qty": 2}
			home_chest_slots[1] = {"id": "salted_fish", "qty": 2}
			home_chest_slots[2] = {"id": "royal_seal", "qty": 2}
			home_chest_slots[3] = {"id": "barley_ration", "qty": 2}
			home_chest_slots[4] = {"id": "waterskin", "qty": 2}
		_:
			inventory_slots[0] = {"id": "smart_sensor", "qty": 2}
			inventory_slots[1] = {"id": "water_amphora", "qty": 2}
			inventory_slots[2] = {"id": "salted_fish", "qty": 2}
			home_chest_slots[0] = {"id": "smart_sensor", "qty": 2}
			home_chest_slots[1] = {"id": "steam_valve", "qty": 1}
			home_chest_slots[2] = {"id": "siyez_seeds", "qty": 2}
			home_chest_slots[3] = {"id": "salted_fish", "qty": 2}
			home_chest_slots[4] = {"id": "water_amphora", "qty": 2}

	inventory_changed.emit()
	market_changed.emit()


func list_inventory_item_on_stall(inv_idx: int, ask_price: int) -> bool:
	if inv_idx < 0 or inv_idx >= inventory_slots.size():
		return false
	var entry = inventory_slots[inv_idx]
	if entry == null:
		return false

	var free_stall := -1
	for s in range(STALL_SIZE):
		if market_stall_slots[s] == null:
			free_stall = s
			break
	if free_stall == -1:
		return false

	var item_id: String = entry["id"]
	entry["qty"] = int(entry["qty"]) - 1
	if int(entry["qty"]) <= 0:
		inventory_slots[inv_idx] = null

	market_stall_slots[free_stall] = {
		"id": item_id,
		"ask_price": clampi(ask_price, 5, 999)
	}
	inventory_changed.emit()
	market_changed.emit()
	return true


func unlist_stall_item(stall_idx: int) -> bool:
	if stall_idx < 0 or stall_idx >= market_stall_slots.size():
		return false
	var st = market_stall_slots[stall_idx]
	if st == null:
		return false
	if add_item_to_grid(inventory_slots, st["id"], 1):
		market_stall_slots[stall_idx] = null
		market_changed.emit()
		return true
	return false


func has_listed_stall_items() -> bool:
	for s in market_stall_slots:
		if s != null:
			return true
	return false


func generate_random_buyer_offer(buyer_name: String, buyer_role: String) -> Dictionary:
	var occupied: Array[int] = []
	for i in range(market_stall_slots.size()):
		if market_stall_slots[i] != null:
			occupied.append(i)
	if occupied.is_empty():
		return {}

	var stall_idx: int = occupied[randi() % occupied.size()]
	var listing: Dictionary = market_stall_slots[stall_idx]
	var item_id: String = listing["id"]
	var ask_price := int(listing["ask_price"])
	var fair_val := get_dynamic_market_price(item_id)
	var def := get_item_def(item_id)

	var traits := [
		{"label": "Acil İhtiyaç Sahibi", "patience": 1.28, "start_ratio": 0.94},
		{"label": "Cömert Kervan Tüccarı", "patience": 1.35, "start_ratio": 0.98},
		{"label": "Sıkı Pazarlıkçı Köylü", "patience": 1.12, "start_ratio": 0.80}
	]
	var tr: Dictionary = traits[randi() % traits.size()]
	var max_willing := maxi(10, int(round(float(fair_val) * float(tr["patience"]))))

	# Eğer oyuncu piyasa değerinin çok altında koyduysa NPC hemen istediği fiyata yakın verir; yüksek koyduysa kendi teklifini sunar
	var raw_offer := int(round(minf(float(ask_price), float(fair_val) * float(tr["start_ratio"]) * randf_range(0.90, 1.08))))
	raw_offer = clampi(raw_offer, 6, max_willing)

	var pitch := ""
	if ask_price <= raw_offer:
		raw_offer = ask_price
		pitch = "Tezgâhtaki %s tam aradığım fiyatta! %d %s nakit veriyorum." % [def["name"], raw_offer, currency_name]
	elif ask_price > int(float(fair_val) * 1.55):
		pitch = "%s için %d çok yüksek! Kuraklık piyasasına göre sana %d %s teklif ediyorum." % [def["name"], ask_price, raw_offer, currency_name]
	else:
		pitch = "%s almak istiyorum. %d istemişsin ama elimde %d %s var, ne dersin?" % [def["name"], ask_price, raw_offer, currency_name]

	return {
		"stall_idx": stall_idx,
		"item_id": item_id,
		"item_name": def["name"],
		"ask_price": ask_price,
		"fair_price": fair_val,
		"offered_price": raw_offer,
		"max_willing": max_willing,
		"buyer_name": buyer_name,
		"buyer_role": buyer_role,
		"trait_label": tr["label"],
		"pitch": pitch,
		"rounds": 0
	}


func accept_buyer_offer(offer: Dictionary) -> String:
	var s_idx := int(offer.get("stall_idx", -1))
	if s_idx < 0 or s_idx >= market_stall_slots.size() or market_stall_slots[s_idx] == null:
		return "Bu ürün zaten satıldı veya tezgâhtan kaldırıldı."

	var price := int(offer.get("offered_price", 0))
	var item_name: String = offer.get("item_name", "Ürün")
	market_stall_slots[s_idx] = null
	coins += price
	social_order = clampf(social_order + 2.0, 0.0, 100.0)
	stats_changed.emit(water, food, social_order, drought_time_left)
	market_changed.emit()
	return "%s, %s ürününü %d %s karşılığında satın aldı! (+2 Toplumsal Düzen)" % [offer.get("buyer_name", "Alıcı"), item_name, price, currency_name]


func negotiate_counter_offer(offer: Dictionary, counter_price: int) -> Dictionary:
	var s_idx := int(offer.get("stall_idx", -1))
	if s_idx < 0 or s_idx >= market_stall_slots.size() or market_stall_slots[s_idx] == null:
		return {"status": "gone", "msg": "Ürün artık tezgâhta değil."}

	var max_w := int(offer.get("max_willing", 40))
	var cur_off := int(offer.get("offered_price", 25))
	var rounds := int(offer.get("rounds", 0)) + 1
	offer["rounds"] = rounds

	if counter_price <= max_w:
		offer["offered_price"] = counter_price
		var sold_msg := accept_buyer_offer(offer)
		return {"status": "sold", "msg": "🤝 Pazarlık tuttu! " + sold_msg}

	if counter_price <= int(float(max_w) * 1.24) and rounds <= 2:
		var mid := clampi(int(round(float(cur_off + max_w) * 0.52)), cur_off + 2, max_w)
		offer["offered_price"] = mid
		offer["pitch"] = "O kadarına gücüm yetmez ama son teklifim %d %s! Kabul mü?" % [mid, currency_name]
		return {"status": "counter", "msg": "%s teklifini %d %s seviyesine yükseltti!" % [offer.get("buyer_name", "Alıcı"), mid, currency_name], "offer": offer}

	# Çok fahiş fiyat istendiyse alıcı vazgeçer
	social_order = clampf(social_order - 1.5, 0.0, 100.0)
	stats_changed.emit(water, food, social_order, drought_time_left)
	return {"status": "walked_away", "msg": "%s: '%d %s çok fahiş, başka tezgâha bakacağım!' diyerek ayrıldı." % [offer.get("buyer_name", "Alıcı"), counter_price, currency_name]}


func buy_market_supply(item_id: String) -> Dictionary:
	var price := get_dynamic_market_price(item_id)
	var def := get_item_def(item_id)
	if coins < price:
		return {"ok": false, "msg": "Yeterli %s yok! (Gereken: %d, Mevcut: %d)" % [currency_name, price, coins]}
	if not add_item_to_grid(inventory_slots, item_id, 1):
		return {"ok": false, "msg": "Oyuncu çantası dolu!"}
	coins -= price
	market_changed.emit()
	return {"ok": true, "msg": "Pazardan 1x %s satın alındı (-%d %s)." % [def["name"], price, currency_name]}


func produce_character_specialty_good() -> Dictionary:
	var cid: String = get_selected_character().get("id", "ionian_fisherman")
	var roster := get_civilization_roster(cid)
	var prod_id: String = roster.get("specialty_item", "salted_fish")
	var def := get_item_def(prod_id)
	if add_item_to_grid(inventory_slots, prod_id, 1):
		return {"ok": true, "msg": "⚒ Üretim Başarılı: 1x %s üretildi ve çantana eklendi! Pazar tezgâhında satabilirsin." % def["name"]}
	return {"ok": false, "msg": "Çantan tamamen dolu!"}


# =============================================================================
# MEDENİYETE VE DÖNEME ÖZGÜ TARİHSEL İSİMLER KADROSU (12 KARAKTER / MEDENİYET)
# =============================================================================
func get_civilization_roster(char_id: String) -> Dictionary:
	match char_id:
		"ionian_fisherman":
			return {
				"civ_title": "Antik İyonya (Miletos)",
				"currency": "Gümüş Drahmi",
				"specialty_item": "salted_fish",
				"farmer": {"name": "Çiftçi Hesiodos", "role": "İyon Zeytin ve Arpa Çiftçisi"},
				"priest": {"name": "Rahip Khryses", "role": "Apollon Tapınağı Başrahibi"},
				"warrior": {"name": "Hoplites Leonidas", "role": "Miletos Kıyı Muhafızı"},
				"villagers": [
					{"name": "Su Taşıyıcı Khloe", "role": "Miletoslu Su Taşıyıcı"},
					{"name": "Tüccar Thales", "role": "Agora Deniz Tüccarı"},
					{"name": "İskele Kalfası Damon", "role": "Kayıkhane Ustası"},
					{"name": "Bağcı Nikias", "role": "İyon Bağ Emekçisi"},
					{"name": "Muhafız Kleon", "role": "Agora Devriyesi"},
					{"name": "Bilge Kassandra", "role": "Kıyı Mahallesi Büyüğü"},
					{"name": "Çırak Philon", "role": "Liman Habercisi"}
				]
			}
		"urartian_craftsman":
			return {
				"civ_title": "Urartu Krallığı (Tuşpa)",
				"currency": "Bronz Şekel",
				"specialty_item": "lime_mortar",
				"farmer": {"name": "Çiftçi Lutipri", "role": "Tuşpa Ovası Çiftçisi"},
				"priest": {"name": "Başrahip İşpuini", "role": "Haldi Tapınağı Başrahibi"},
				"warrior": {"name": "Komutan Sarduri", "role": "Tuşpa Kale Muhafızı"},
				"villagers": [
					{"name": "Su Taşıyıcı Tariria", "role": "Menua Kanalı Sakası"},
					{"name": "Tüccar Rusa", "role": "Tuşpa Bakır ve Tahıl Taciri"},
					{"name": "Taşçı Kalfası Erimena", "role": "Bazalt Ocağı Kalfası"},
					{"name": "Bağcı İnuşpua", "role": "Van Ovası Çiftçisi"},
					{"name": "Gözcü Ursama", "role": "Kale Devriyesi"},
					{"name": "Bilge Ana Bagbartu", "role": "Tuşpa Mahallesi Büyüğü"},
					{"name": "Çırak Diauehi", "role": "Şantiye Habercisi"}
				]
			}
		"hittite_ruler":
			return {
				"civ_title": "Hitit İmparatorluğu (Hattuşa)",
				"currency": "Gümüş Şekel",
				"specialty_item": "barley_ration",
				"farmer": {"name": "Çiftçi Piyama-Kurunta", "role": "Hattuşa Arpa Çiftçisi"},
				"priest": {"name": "Başrahip Kantuzzili", "role": "Fırtına Tanrısı Rahibi"},
				"warrior": {"name": "Komutan Şuppiluliuma", "role": "Altın Mızraklı Hitit Muhafızı"},
				"villagers": [
					{"name": "Su Taşıyıcı Puduhepa", "role": "Hattuşa Sarnıç Görevlisi"},
					{"name": "Kervancı Arinna", "role": "Ugarit Tahıl Taciri"},
					{"name": "Silo Kalfası Hantili", "role": "Büyükkaya Ambar Kalfası"},
					{"name": "Ekinci Telipinu", "role": "Yukarı Şehir Rençberi"},
					{"name": "Muhafız Muvatalli", "role": "Aslanlı Kapı Devriyesi"},
					{"name": "Bilge Tavananna", "role": "Saray Mahallesi Büyüğü"},
					{"name": "Haberci Zida", "role": "Tablet Kâtibi Çırağı"}
				]
			}
		"seljuk_warden":
			return {
				"civ_title": "Anadolu Selçuklu (Konya)",
				"currency": "Selçuklu Dirhemi",
				"specialty_item": "water_amphora",
				"farmer": {"name": "Rençber Korkut Ata", "role": "Bozkır Vaha Çiftçisi"},
				"priest": {"name": "Müderris Sadreddin", "role": "Karatay Su Vakfı Alimi"},
				"warrior": {"name": "Sipahi Beyi Tuğrul", "role": "Kervansaray Muhafızı"},
				"villagers": [
					{"name": "Saka Gevher Bacı", "role": "Şadırvan Su Dağıtıcısı"},
					{"name": "Ahî Taciri Mengücek", "role": "İpek Yolu Kervan Esnafı"},
					{"name": "Kehriz Kalfası Saltuk", "role": "Yeraltı Tünel Ustası"},
					{"name": "Çiftçi Artuk", "role": "Konya Ovası Ekinci"},
					{"name": "Subaşı Çaka", "role": "Menzil Devriyesi"},
					{"name": "Fatma Bacı", "role": "Bacıyân-ı Rûm Büyüğü"},
					{"name": "Çırak Danişmend", "role": "Kervansaray Habercisi"}
				]
			}
		"maya_astronomer":
			return {
				"civ_title": "Klasik Maya (Tikal & Yucatán)",
				"currency": "Kakao Sikkesi",
				"specialty_item": "qanat_scroll",
				"farmer": {"name": "Çiftçi Chan-Bahlum", "role": "Mısır Terası Çiftçisi"},
				"priest": {"name": "Başrahip Ah-Kin", "role": "Güneş ve Yağmur Rahibi"},
				"warrior": {"name": "Savaşçı Kukulkan-Ek", "role": "Jaguar Tapınak Muhafızı"},
				"villagers": [
					{"name": "Su Taşıyıcı Ixchel", "role": "Cenote Sarnıç Görevlisi"},
					{"name": "Tüccar Pacal", "role": "Yeşim ve Kakao Taciri"},
					{"name": "Sarnıç Kalfası Chac-Mool", "role": "Kireç Sıva Ustası"},
					{"name": "Ekinci Hunahpu", "role": "Milpa Mısır Çiftçisi"},
					{"name": "Gözcü Balam", "role": "Plaza Muhafızı"},
					{"name": "Bilge Ana Ixquic", "role": "Tikal Mahallesi Büyüğü"},
					{"name": "Çırak Yaxkin", "role": "Gözlemevi Çırağı"}
				]
			}
		"andalusian_engineer":
			return {
				"civ_title": "Endülüs (Kurtuba)",
				"currency": "Endülüs Dinarı",
				"specialty_item": "lime_mortar",
				"farmer": {"name": "Bahçıvan Ebu'l-Hayr", "role": "Kurtuba Narenciye Çiftçisi"},
				"priest": {"name": "Kadı İbn Rüşd", "role": "Kurtuba Su Mahkemesi Alimi"},
				"warrior": {"name": "Komutan Tarık", "role": "Vadil-Kebir Nehir Muhafızı"},
				"villagers": [
					{"name": "Su Taşıyıcı Zübeyde", "role": "Riad Çeşme Görevlisi"},
					{"name": "Tüccar Ziryab", "role": "Kurtuba Çarşı Taciri"},
					{"name": "Çark Kalfası Abbas", "role": "Noria Ahşap Ustası"},
					{"name": "Çiftçi İbn Avvam", "role": "Zeytin ve İncir Yetiştiricisi"},
					{"name": "Muhafız Musa", "role": "Kemer Devriyesi"},
					{"name": "Bilge Meryem", "role": "Kurtuba Mahallesi Büyüğü"},
					{"name": "Çırak Cabir", "role": "Su Saati Çırağı"}
				]
			}
		"ottoman_kadi":
			return {
				"civ_title": "Osmanlı Klasik Dönem (Anadolu)",
				"currency": "Osmanlı Akçesi",
				"specialty_item": "royal_seal",
				"farmer": {"name": "Çiftçi Hüseyin Ağa", "role": "Tımarlı Bozkır Çiftçisi"},
				"priest": {"name": "Mütevelli Şeyh Edebali", "role": "İmaret Vakfı Alimi"},
				"warrior": {"name": "Subaşı Malkoç Çavuş", "role": "Kaza Asayiş Muhafızı"},
				"villagers": [
					{"name": "Saka Hatice Bacı", "role": "Vakıf Sebili Sakası"},
					{"name": "Bezirgân Sinan Ağa", "role": "Bedesten Un ve Yağ Taciri"},
					{"name": "Künk Kalfası Kasım", "role": "Su Yolu Tamircisi"},
					{"name": "Bostancı Murat", "role": "Kasaba Bostan Ekincisi"},
					{"name": "Kullukçu Ferhat", "role": "Çarşı Devriyesi"},
					{"name": "Hafsa Hatun", "role": "Konak Mahallesi Büyüğü"},
					{"name": "Kâtip Çırağı Evliya", "role": "Mahkeme Habercisi"}
				]
			}
		"anatolian_seedkeeper":
			return {
				"civ_title": "Anadolu Bozkır Köyü (Bozok)",
				"currency": "Gümüş Akçe",
				"specialty_item": "siyez_seeds",
				"farmer": {"name": "Çiftçi Durmuş Ağa", "role": "Bozoklu Harman Çiftçisi"},
				"priest": {"name": "Hacı Bektaş Efendi", "role": "Köy İmece Önderi"},
				"warrior": {"name": "Kır Serdarı Hasan", "role": "Yayla ve Kuyu Muhafızı"},
				"villagers": [
					{"name": "Elif Bacı", "role": "Pınar Su Taşıyıcısı"},
					{"name": "Çerçi Yakup Efendi", "role": "Köy Meydanı Taciri"},
					{"name": "Harman Kalfası Satılmış", "role": "Tohum Kuyusu Ustası"},
					{"name": "Ekinci Veysel", "role": "Karakılçık Rençberi"},
					{"name": "Bekçi Seyit", "role": "Köy Gözcüsü"},
					{"name": "Sultan Nine", "role": "Köy Büyüğü"},
					{"name": "Çırak Yunus", "role": "Harman Habercisi"}
				]
			}
		"hydro_rail_engineer":
			return {
				"civ_title": "1877 Yakın Çağ Demiryolu Menzili",
				"currency": "Mecidiye Kuruşu",
				"specialty_item": "steam_valve",
				"farmer": {"name": "Çiftçi İbrahim Ağa", "role": "1877 Ova Çiftçisi"},
				"priest": {"name": "Telgraf Müdürü Agâh Bey", "role": "İmdat Komisyonu Reisi"},
				"warrior": {"name": "Zaptiye Mülazımı Osman", "role": "İstasyon Hat Muhafızı"},
				"villagers": [
					{"name": "Emine Hanım", "role": "İstasyon Su Dağıtıcısı"},
					{"name": "Zahireci Kirkor Efendi", "role": "İstasyon Pazar Tüccarı"},
					{"name": "Ateşçi Kalfa Tevfik", "role": "Buhar Kazanı Teknisyeni"},
					{"name": "Rençber Halil", "role": "Kurak Ova Çiftçisi"},
					{"name": "Çavuş Süleyman", "role": "Demiryolu Devriyesi"},
					{"name": "Şerife Nine", "role": "Lojman Mahallesi Büyüğü"},
					{"name": "Telgraf Çırağı Refik", "role": "Menzil Habercisi"}
				]
			}
		_:
			return {
				"civ_title": "Günümüz Sürdürülebilir Havza Kenti",
				"currency": "Su & Tarım Kredisi",
				"specialty_item": "smart_sensor",
				"farmer": {"name": "Kooperatif Başkanı İsmail", "role": "Modern Tarım Üreticisi"},
				"priest": {"name": "Prof. Dr. Leyla Erdem", "role": "İklim ve Su Etiği Konseyi"},
				"warrior": {"name": "Afet Koordinatörü Bora", "role": "Sivil Savunma ve Su Güvenliği"},
				"villagers": [
					{"name": "Hidrolog Selin", "role": "Su Kalite Uzmanı"},
					{"name": "Kooperatif Satıcısı Mert", "role": "Ekoloji Pazarı Esnafı"},
					{"name": "Teknisyen Emre", "role": "Güneş ve Sensör Teknisyeni"},
					{"name": "Üretici Ayşe Hanım", "role": "Damla Sulama Çiftçisi"},
					{"name": "Güvenlik Uzmanı Kaan", "role": "Havza Devriyesi"},
					{"name": "Ekolojist Derya", "role": "Mahalle Meclisi Temsilcisi"},
					{"name": "Stajyer Mühendis Arda", "role": "Saha Koordinasyon"}
				]
			}


func localize_text_for_civilization(raw_txt: String, char_id: String) -> String:
	var r := get_civilization_roster(char_id)
	var out := raw_txt
	var f_name: String = r["farmer"]["name"]
	var p_name: String = r["priest"]["name"]
	var w_name: String = r["warrior"]["name"]

	for old_f in ["Çiftçi Tarhunza", "Rençber Korkmaz", "Çiftçi Korkmaz", "Çiftçi Mehmet Ağa", "Mehmet Ağa", "Çiftçi İsmail Dayı", "Çiftçi İsmail"]:
		out = out.replace(old_f, f_name)
	for old_p in ["Başrahip Lugal-Ziti", "Müderris Celâlî", "Alim Celâlî", "Tapınak Alimi", "İmam Hacı Mustafa", "Hacı Mustafa", "Prof. Dr. Leyla Erdem", "Prof. Leyla Erdem"]:
		out = out.replace(old_p, p_name)
	for old_w in ["Komutan Hattuşili", "Sipahi Beyi Alparslan", "Muhafız Beyi Alparslan", "Muhafız Komutanı", "Zaptiye Çavuşu Hasan", "Afet Şefi Bora"]:
		out = out.replace(old_w, w_name)
	return out


func add_item_to_grid(grid: Array, item_id: String, qty: int = 1) -> bool:
	for i in range(grid.size()):
		if grid[i] != null and grid[i]["id"] == item_id:
			grid[i]["qty"] = int(grid[i]["qty"]) + qty
			inventory_changed.emit()
			return true
	for i in range(grid.size()):
		if grid[i] == null:
			grid[i] = {"id": item_id, "qty": qty}
			inventory_changed.emit()
			return true
	return false


func transfer_chest_to_inventory(chest_idx: int) -> bool:
	if chest_idx < 0 or chest_idx >= home_chest_slots.size():
		return false
	var entry = home_chest_slots[chest_idx]
	if entry == null:
		return false
	if add_item_to_grid(inventory_slots, entry["id"], int(entry["qty"])):
		home_chest_slots[chest_idx] = null
		inventory_changed.emit()
		return true
	return false


func transfer_inventory_to_chest(inv_idx: int) -> bool:
	if inv_idx < 0 or inv_idx >= inventory_slots.size():
		return false
	var entry = inventory_slots[inv_idx]
	if entry == null:
		return false
	if add_item_to_grid(home_chest_slots, entry["id"], int(entry["qty"])):
		inventory_slots[inv_idx] = null
		inventory_changed.emit()
		return true
	return false


func swap_grid_slots(is_chest_a: bool, idx_a: int, is_chest_b: bool, idx_b: int) -> void:
	var arr_a: Array = home_chest_slots if is_chest_a else inventory_slots
	var arr_b: Array = home_chest_slots if is_chest_b else inventory_slots
	if idx_a < 0 or idx_a >= arr_a.size() or idx_b < 0 or idx_b >= arr_b.size():
		return
	var item_a = arr_a[idx_a]
	var item_b = arr_b[idx_b]
	if item_a != null and item_b != null and item_a["id"] == item_b["id"] and not (is_chest_a == is_chest_b and idx_a == idx_b):
		item_b["qty"] = int(item_b["qty"]) + int(item_a["qty"])
		arr_a[idx_a] = null
	else:
		arr_a[idx_a] = item_b
		arr_b[idx_b] = item_a
	inventory_changed.emit()


func use_inventory_item(inv_idx: int) -> String:
	if inv_idx < 0 or inv_idx >= inventory_slots.size():
		return ""
	var entry = inventory_slots[inv_idx]
	if entry == null:
		return ""
	var def := get_item_def(entry["id"])
	if not bool(def.get("usable", false)):
		return "%s bir meslek aletidir; görevlerde yanında taşıman uzmanlık sağlar." % def["name"]

	water = clampf(water + float(def.get("water", 0)), 0.0, 100.0)
	food = clampf(food + float(def.get("food", 0)), 0.0, 100.0)
	social_order = clampf(social_order + float(def.get("order", 0)), 0.0, 100.0)

	entry["qty"] = int(entry["qty"]) - 1
	if int(entry["qty"]) <= 0:
		inventory_slots[inv_idx] = null

	stats_changed.emit(water, food, social_order, drought_time_left)
	inventory_changed.emit()
	return "%s kullanıldı!" % def["name"]


# =============================================================================
# EVDE EŞYA STOĞU, TARLA İŞLEME VE KOMPLEKS 2 TURLU DİYALOG MOTORU
# =============================================================================
func get_home_stockpile_summary() -> Dictionary:
	var w_count := 0
	var f_count := 0
	var m_count := 0
	for slot in home_chest_slots:
		if slot == null:
			continue
		var iid: String = slot["id"]
		var q := int(slot["qty"])
		if iid == "water_amphora" or iid == "waterskin":
			w_count += q
		elif iid == "salted_fish" or iid == "barley_ration" or iid == "siyez_seeds":
			f_count += q
		else:
			m_count += q
	var total_prov := w_count + f_count
	var drain_reduction := clampf(float(total_prov / 3) * 0.08, 0.0, 0.32)
	return {
		"water_items": w_count,
		"food_items": f_count,
		"material_items": m_count,
		"drain_reduction": drain_reduction,
		"protection_pct": int(round(drain_reduction * 100.0))
	}


func store_all_consumables_to_chest() -> int:
	var moved := 0
	for i in range(inventory_slots.size()):
		var e = inventory_slots[i]
		if e != null:
			var def := get_item_def(e["id"])
			if bool(def.get("usable", false)):
				if transfer_inventory_to_chest(i):
					moved += 1
	return moved


func distribute_home_stockpile_emergency() -> Dictionary:
	var w_slot := -1
	var f_slot := -1
	for i in range(home_chest_slots.size()):
		var s = home_chest_slots[i]
		if s == null:
			continue
		if w_slot == -1 and (s["id"] == "water_amphora" or s["id"] == "waterskin"):
			w_slot = i
		if f_slot == -1 and (s["id"] == "salted_fish" or s["id"] == "barley_ration" or s["id"] == "siyez_seeds"):
			f_slot = i
	if w_slot == -1 and f_slot == -1:
		return {"ok": false, "msg": "Ev stoğunda dağıtılacak su veya erzak kalmadı!"}

	var dw := 0.0
	var df := 0.0
	if w_slot != -1:
		home_chest_slots[w_slot]["qty"] = int(home_chest_slots[w_slot]["qty"]) - 1
		if int(home_chest_slots[w_slot]["qty"]) <= 0:
			home_chest_slots[w_slot] = null
		dw = 18.0
	if f_slot != -1:
		home_chest_slots[f_slot]["qty"] = int(home_chest_slots[f_slot]["qty"]) - 1
		if int(home_chest_slots[f_slot]["qty"]) <= 0:
			home_chest_slots[f_slot] = null
		df = 18.0

	water = clampf(water + dw, 0.0, 100.0)
	food = clampf(food + df, 0.0, 100.0)
	social_order = clampf(social_order + 8.0, 0.0, 100.0)
	stats_changed.emit(water, food, social_order, drought_time_left)
	inventory_changed.emit()
	return {"ok": true, "msg": "Ev stoğundan acil destek dağıtıldı! (+%.0f Su, +%.0f Gıda, +8 Düzen)" % [dw, df]}


func plant_farm_crop(crop_id: String) -> Dictionary:
	if bool(farm_state.get("planted", false)):
		return {"ok": false, "msg": "Tarlada zaten yetişen bir ürün var!"}
	if not farm_crops_db.has(crop_id):
		return {"ok": false, "msg": "Geçersiz ürün."}
	var crop: Dictionary = farm_crops_db[crop_id]
	var w_cost := float(crop.get("water_cost", 4))
	if water <= w_cost + 2.0:
		return {"ok": false, "msg": "Bu ürünü ekmek için yeterli su yok!"}

	water = clampf(water - w_cost, 0.0, 100.0)
	farm_state = {
		"planted": true,
		"crop_id": crop_id,
		"progress": 0.0,
		"duration": float(crop.get("duration", 14.0)),
		"watered": false,
		"ready": false
	}
	stats_changed.emit(water, food, social_order, drought_time_left)
	farm_changed.emit()
	return {"ok": true, "msg": "%s ekildi! Sularsanız 2 kat hızlı büyür." % crop["name"]}


func water_farm_crop() -> Dictionary:
	if not bool(farm_state.get("planted", false)) or bool(farm_state.get("ready", false)):
		return {"ok": false, "msg": "Sulanacak aktif bir ekin yok."}
	if bool(farm_state.get("watered", false)):
		return {"ok": false, "msg": "Tarla zaten sulandı!"}
	if water < 6.0:
		return {"ok": false, "msg": "Sulama için yeterli su rezervi yok."}
	water = clampf(water - 4.0, 0.0, 100.0)
	farm_state["watered"] = true
	stats_changed.emit(water, food, social_order, drought_time_left)
	farm_changed.emit()
	return {"ok": true, "msg": "Tarla sulandı! Ekinler hızla büyüyor."}


func tick_farm(delta: float) -> bool:
	if not bool(farm_state.get("planted", false)) or bool(farm_state.get("ready", false)):
		return false
	var speed := 1.85 if bool(farm_state.get("watered", false)) else 1.0
	farm_state["progress"] = minf(float(farm_state["progress"]) + delta * speed, float(farm_state["duration"]))
	if float(farm_state["progress"]) >= float(farm_state["duration"]):
		farm_state["ready"] = true
		farm_changed.emit()
		return true
	return false


func harvest_farm_crop() -> Dictionary:
	if not bool(farm_state.get("ready", false)):
		return {"ok": false, "msg": "Ekin henüz hasada hazır değil."}
	var crop: Dictionary = farm_crops_db.get(farm_state["crop_id"], {})
	var r_item: String = crop.get("reward_item", "barley_ration")
	var r_qty := int(crop.get("reward_qty", 2))
	var b_food := float(crop.get("bonus_food", 10))
	var b_coins := int(crop.get("bonus_coins", 0))

	add_item_to_grid(inventory_slots, r_item, r_qty)
	food = clampf(food + b_food, 0.0, 100.0)
	coins += b_coins
	farm_state = {"planted": false, "crop_id": "", "progress": 0.0, "duration": 14.0, "watered": false, "ready": false}
	stats_changed.emit(water, food, social_order, drought_time_left)
	market_changed.emit()
	farm_changed.emit()
	return {
		"ok": true,
		"msg": "🌾 Hasat Tamam: +%dx %s, +%.0f Gıda%s!" % [
			r_qty, get_item_def(r_item)["name"], b_food,
			(" ve +%d %s" % [b_coins, currency_name]) if b_coins > 0 else ""
		]
	}


func count_inventory_item(item_id: String) -> int:
	var total := 0
	for s in inventory_slots:
		if s != null and s["id"] == item_id:
			total += int(s["qty"])
	return total


func consume_inventory_item_by_id(item_id: String) -> bool:
	for i in range(inventory_slots.size()):
		if inventory_slots[i] != null and inventory_slots[i]["id"] == item_id:
			inventory_slots[i]["qty"] = int(inventory_slots[i]["qty"]) - 1
			if int(inventory_slots[i]["qty"]) <= 0:
				inventory_slots[i] = null
			inventory_changed.emit()
			return true
	return false


func build_complex_dialogue_turn1(step: Dictionary, npc_id: String) -> Array:
	var base_choices: Array = step.get("choices", [])
	var expanded: Array = []

	# 1. Orijinal adil / bilge seçenek
	if base_choices.size() >= 1:
		var c0: Dictionary = (base_choices[0] as Dictionary).duplicate(true)
		c0["tag"] = "Adil Çözüm"
		expanded.append(c0)

	# 2. Pazar Hazinesinden Sikke Destekli Seçenek (Kompleks Ekonomi Entegrasyonu!)
	var coin_cost := 35
	expanded.append({
		"tag": "Hazine / Ticaret (-%d %s)" % [coin_cost, currency_name],
		"text": "Pazar gelirimizden %d %s kaynak aktarıp ek su ve erzak temin edelim." % [coin_cost, currency_name],
		"requires_coins": coin_cost,
		"water": 14, "food": 14, "order": 16,
		"reply": "Cömert finansman desteği sorunu hızla çözdü; halk ticaretin gücüne güvendi!"
	})

	# 3. Çantadaki Ürünü Paylaşma Seçeneği (Balık / Tohum / Su Amforası Kontrolü!)
	var needed_item := "salted_fish" if npc_id == "npc_farmer" else ("water_amphora" if npc_id == "npc_priest" else "barley_ration")
	var item_def := get_item_def(needed_item)
	expanded.append({
		"tag": "Çantadan Paylaş (1x %s)" % item_def["name"],
		"text": "Çantamdaki %s stoğumu doğrudan paylaşıyorum; hemen uygulamaya geçelim." % item_def["name"],
		"requires_item": needed_item,
		"water": 16, "food": 16, "order": 14,
		"reply": "Kendi emeğinle ürettiğin %s anında yaraya merhem oldu! Büyük takdir topladın." % item_def["name"]
	})

	# 4. Orijinal sert / riskli seçenek
	if base_choices.size() >= 2:
		var c1: Dictionary = (base_choices[1] as Dictionary).duplicate(true)
		c1["tag"] = "Sert / Riskli Karar"
		expanded.append(c1)

	return expanded


func build_complex_dialogue_turn2(npc_id: String, npc_name: String) -> Dictionary:
	match npc_id:
		"npc_farmer":
			return {
				"question": "%s: 'İlk adımı attık ama kuraklık mevsimi uzun sürecek. Tarla ve gıda için ikinci hamlemiz ne olsun?'" % npc_name,
				"choices": [
					{"tag": "Kurakçıl Ekim", "text": "Tarlada siyez ve nohut ekimine ağırlık verip ev kilerini dolduralım.", "water": 4, "food": 8, "order": 4, "coins": 0, "reward_item": "siyez_seeds", "reply": "Harika plan! Sana ekim için fazladan Ata Tohumu verdim."},
					{"tag": "Balık & Pazar", "text": "İskeleden balık tutup pazarda yüksek değerden satarak gelir yaratalım.", "water": 2, "food": 4, "order": 4, "coins": 30, "reward_item": "salted_fish", "reply": "Akıllıca! Pazar desteği için 30 %s ve 1x Tuzlanmış Balık ayrıldı." % currency_name},
					{"tag": "Sıkı Tasarruf", "text": "Gece sulamasına geçip su tüketimini yarıya indirelim.", "water": 10, "food": 2, "order": 5, "coins": 0, "reward_item": "waterskin", "reply": "Gece sulaması buharlaşmayı durdurdu; +10 Su kazandık!"}
				]
			}
		"npc_priest":
			return {
				"question": "%s: 'Halkın morali kritik eşikte. Toplumsal dayanışmayı nasıl kalıcı kılalım?'" % npc_name,
				"choices": [
					{"tag": "Ortak Kiler", "text": "Her hanenin ev stoğu yapmasını teşvik edip paylaşım ağı kuralım.", "water": 6, "food": 6, "order": 10, "coins": 0, "reward_item": "water_amphora", "reply": "Dayanışma ağı kuruldu! Ev stoğun için 1x Su Amforası hediye edildi."},
					{"tag": "Adil Pazar Yasası", "text": "Pazarda aşırı karaborsayı yasaklayıp dürüst esnafı destekleyelim.", "water": 2, "food": 4, "order": 12, "coins": 25, "reward_item": "royal_seal", "reply": "Adil pazar beratı ilan edildi; halkın güveni yükseldi!"},
					{"tag": "Su Nöbeti", "text": "Tapınak/Vakıf gözetiminde saatli su dağıtım defteri tutalım.", "water": 10, "food": 2, "order": 8, "coins": 0, "reward_item": "waterskin", "reply": "Tek damla su bile israf edilmeyecek!"}
				]
			}
		_:
			return {
				"question": "%s: 'Su kaynaklarını ve kervan yollarını koruduk. Güvenlik ve ikmal düzenimiz nasıl sürsün?'" % npc_name,
				"choices": [
					{"tag": "Ortak Devriye", "text": "Pazar alanı, iskele ve tarla hattında ortak devriye kuralım.", "water": 6, "food": 6, "order": 10, "coins": 20, "reward_item": "waterskin", "reply": "Tüm bölgeler güvende; ticaret rahatça işleyebilir!"},
					{"tag": "Su Diplomasisi", "text": "Komşu köylerle taşkın suyunu paylaşarak barış anlaşması yapalım.", "water": 8, "food": 8, "order": 8, "coins": 0, "reward_item": "barley_ration", "reply": "Su diplomasisi çatışmayı bitirdi, komşulardan erzak geldi!"},
					{"tag": "Sarnıç Takviyesi", "text": "Muhafızları kireç harcıyla sarnıç duvarlarını güçlendirmeye verelim.", "water": 12, "food": 0, "order": 6, "coins": 0, "reward_item": "lime_mortar", "reply": "Sarnıç duvarları sapasağlam oldu!"}
				]
			}


func _build_database() -> void:
	# Tüm NPC'ler doğudaki TOPLUMSAL ALAN (Meydan / Agora / Külliye / Plaza) içinde konumlanır:
	# - Çiftçi: Toplumsal Alan Takas & Ürün Pazarı Girişi (6.8, 0, -2.2)
	# - Din Adamı / Alim: Toplumsal Alan Tapınak / Medrese / Konsey Kürsüsü (13.4, 0, -4.8)
	# - Savaşçı / Muhafız: Toplumsal Alan Meydan Girişi & Su Karakolu (9.6, 0, 4.4)
	eras = [
		# =====================================================================
		# 1. ÇAĞ: İLK ÇAĞ (MÖ 1200 - MÖ 700)
		# =====================================================================
		{
			"id": "era_1_antiquity",
			"number": "I. ÇAĞ",
			"title": "İLK ÇAĞ: GEÇ TUNÇ ÇAĞI MEGA KURAKLIĞI",
			"dates": "MÖ 1200 – MÖ 700",
			"banner": "res://assets/textures/ui/era_1_antiquity.png",
			"duration": 210.0,
			"drain_rates": {"water": 0.42, "food": 0.36, "order": 0.25},
			"sky_top": Color(0.54, 0.34, 0.15),
			"sky_horizon": Color(0.84, 0.66, 0.42),
			"sun_color": Color(1.0, 0.88, 0.68),
			"historical_context": "MÖ 1200 civarında Doğu Akdeniz, Anadolu ve Ege'yi vuran 300 yıllık '3.2ka Mega Kuraklığı' nehirleri kuruttu, imparatorlukları sarstı. İyonya kıyılarında balıkçı limanları, Urartu kayalıklarında 51 km'lik Menua taş su kanalı şantiyeleri ve Hitit başkenti Hattuşa'nın kraliyet saray siloları kendi özgün yaşam alanlarında hayatta kalma savaşı verdi.",
			"collapse_chronicle": "MÖ 1200 Büyük Kuraklığı karşısında su kanalları onarılamadı ve tohumluk arpa stokları tükendi. Tunç Çağı yerleşiminiz açlık ve göç dalgasıyla dağılarak tarihten silindi.",
			"victory_chronicle": "Tunç Çağı'nın kavurucu kuraklığını su mühendisliği, adil tahıl yönetimi ve toplumsal dayanışmayla aştınız! Kurduğunuz su ve tohum geleneği medeniyetinizi Orta Çağ'a taşıdı.",
			"npcs": {
				"npc_farmer": {
					"name": "Çiftçi Tarhunza",
					"role_title": "Toplumsal Meydan • Anadolu Çiftçisi",
					"costume_style": "antiquity_farmer",
					"pos": Vector3(6.8, 0.0, -2.2)
				},
				"npc_priest": {
					"name": "Başrahip Lugal-Ziti",
					"role_title": "Toplumsal Meydan • Tapınak Başrahibi",
					"costume_style": "antiquity_priest",
					"pos": Vector3(13.4, 0.0, -4.8)
				},
				"npc_warrior": {
					"name": "Komutan Hattuşili",
					"role_title": "Toplumsal Meydan • Tunç Muhafız",
					"costume_style": "antiquity_warrior",
					"pos": Vector3(9.6, 0.0, 4.4)
				}
			},
			"characters": [
				{
					"id": "ionian_fisherman",
					"name": "İyonyalı Balıkçı Glaukos",
					"role_badge": "İLK ÇAĞ • İYONYA KIYI DENİZCİSİ",
					"portrait": "res://assets/textures/portraits/char_1_ionian_fisherman.png",
					"costume_style": "ionian_fisherman",
					"speed": 7.6,
					"bio": "Miletos kıyı köyündeki beyaz taş balıkçı evinde yaşar; çekilen Ege koyundaki ahşap iskele ve amfora atölyesinde çalışır, mermer sütunlu İyon Agorası'nda halkla buluşur.",
					"specialty": "Açık Deniz Avı & Amfora Su Takası (+Hız, Dengeli Gıda)",
					"start_stats": {"water": 64, "food": 72, "order": 66},
					"world_profile": {
						"theme_id": "ionian_coast",
						"home_title": "İyon Kıyı Balıkçı Evi",
						"work_title": "Miletos Balıkçı Limanı ve Amfora İskelesi",
						"social_title": "Miletos Mermer Agorası (Toplumsal Alan)",
						"basin_title": "Agora Tatlı Su Sarnıcı ve Kanal Savağı",
						"work_struct_type": "ionian_harbor_work",
						"ground_tint": Color(0.74, 0.66, 0.52),
						"sky_top": Color(0.18, 0.44, 0.68),
						"sky_horizon": Color(0.76, 0.72, 0.58)
					},
					"quests": [
						{
							"type": "npc",
							"target": "npc_farmer",
							"hud_hint": "Doğudaki Toplumsal Alan'a (Miletos Agorası) git; Çiftçi Tarhunza ile balık-tohumluk takası planla.",
							"prompt": "Çiftçi Tarhunza: 'Balıkçı Glaukos! Nehir çekildi, kıyı tarlalarımızı deniz tuzu bastı. Agora pazarına son tohumluk arpayla geldim; kurutulmuş balık vermezseniz tohumluğu yemek zorunda kalacağız!'",
							"choices": [
								{
									"text": "Tohumluk arpayı sakın yemeyin! Limandaki iş yerimden tuzlanmış balık getireceğim, siz boş su amforalarınızı verin.",
									"water": 8, "food": 14, "order": 10,
									"reply": "Bilgece bir takas! Çiftçiler tohumluğu korudu ve sana su taşıman için pişmiş toprak amforalar verdi."
								},
								{
									"text": "Balıklarımız değerlidir; tohumluk arpanızın yarısını hemen limana teslim edin.",
									"water": 0, "food": -12, "order": -18,
									"reply": "Çiftçiler tohumluklarını kaybettiği için öfkeli! Gelecek hasat tehlikeye girdi."
								}
							]
						},
						{
							"type": "object",
							"target": "work_site",
							"hud_hint": "Batıdaki Çalışma Alanı'na (Miletos Balıkçı Limanı & İskele) git; derin su ağlarını ve amforaları kur [E].",
							"action_title": "Balıkçı İskelesinde Ağlar ve Amforalar Hazırlandı!",
							"action_desc": "Kıyı lagünleri kuruduğu için iskelenin ucundaki teknelerle derin su ağlarını kurdun ve kaynak suyunu mühürlü İyon amforalarına doldurdun.",
							"water": 14, "food": 16, "order": 6
						},
						{
							"type": "npc",
							"target": "npc_priest",
							"hud_hint": "Toplumsal Alan'daki (Agora Tapınağı) Başrahip Lugal-Ziti ile görüşüp sarnıç dağıtım izni al.",
							"prompt": "Başrahip Lugal-Ziti: 'Güneş mermer agorayı kavuruyor denizci. Halk tapınak basamaklarında su bekliyor ama kutsal sarnıçtaki suyumuz azalıyor. Ne önerirsin?'",
							"choices": [
								{
									"text": "Tapınak sarnıcını günlük karneyle yaşlı ve çocuklara açın; limandan getireceğimiz balıklarla meydanda aşevi kuralım.",
									"water": 10, "food": 8, "order": 16,
									"reply": "Tapınak ve denizciler Toplumsal Alan'da ortak aşevi kurdu! Panik yerini dayanışmaya bıraktı."
								},
								{
									"text": "Sarnıcı halka kapatın, sadece denizcilere ayırın.",
									"water": 6, "food": 0, "order": -24,
									"reply": "Agora meydanında büyük kargaşa çıktı! Toplumsal düzen ciddi yara aldı."
								}
							]
						},
						{
							"type": "npc",
							"target": "npc_warrior",
							"hud_hint": "Toplumsal Alan girişindeki Komutan Hattuşili ile konuşarak amfora konvoyunu korsanlara karşı koru.",
							"prompt": "Komutan Hattuşili: 'Kuraklık yüzünden deniz yağmacıları liman ile agora arasındaki su konvoyuna saldırmak üzere. Muhafızlarım yorgun.'",
							"choices": [
								{
									"text": "Muhafızlara taze balık ve su tayını ayır; hem liman iş yerini hem Agora sarnıcını nöbetleşe koruyalım.",
									"water": 8, "food": 6, "order": 15,
									"reply": "Muhafızlar kıyı ve meydan hattını güvenceye aldı!"
								},
								{
									"text": "Nöbete gerek yok, tüm askerleri kürek çekmeye gönder!",
									"water": -10, "food": 8, "order": -20,
									"reply": "Korumasız kalan su amforaları yağmalandı!"
								}
							]
						},
						{
							"type": "object",
							"target": "water_basin",
							"hud_hint": "Kuzeydeki Agora Tatlı Su Sarnıcı'na git; amfora suyunu ve savak kapağını açarak kenti kurtar [E]!",
							"action_title": "Miletos Kıyı Kenti Kuraklığı Aştı!",
							"action_desc": "Limandan taşınan tatlı su amforaları Agora sarnıcını doldurdu ve üst seki tarlaları yeniden yeşerdi!",
							"water": 20, "food": 20, "order": 18
						}
					]
				},
				{
					"id": "urartian_craftsman",
					"name": "Urartulu Usta Argişti",
					"role_badge": "İLK ÇAĞ • URARTU SU KANALI BAŞUSTASI",
					"portrait": "res://assets/textures/portraits/char_1_urartian_craftsman.png",
					"costume_style": "urartian_craftsman",
					"speed": 7.0,
					"bio": "Tuşpa bazalt taş ustası evinde konaklar; sarp kayalık taş ocağı ve Menua Su Kanalı şantiyesinde çalışır, Haldi Tapınak Meydanı'nda toplum ileri gelenleriyle su yasasını kurar.",
					"specialty": "Menua Taş Ocağı & Kanal Mühendisliği (+Yüksek Su Kazanımı)",
					"start_stats": {"water": 74, "food": 62, "order": 66},
					"world_profile": {
						"theme_id": "urartian_quarry",
						"home_title": "Tuşpa Bazalt Başusta Evi",
						"work_title": "Urartu Taş Ocağı ve Menua Kanal Şantiyesi",
						"social_title": "Tuşpa Haldi Tapınak Meydanı (Toplumsal Alan)",
						"basin_title": "Menua Ana Baraj Savağı ve Meydan Sarnıcı",
						"work_struct_type": "urartu_quarry_canal",
						"ground_tint": Color(0.60, 0.44, 0.34),
						"sky_top": Color(0.52, 0.30, 0.16),
						"sky_horizon": Color(0.84, 0.60, 0.36)
					},
					"quests": [
						{
							"type": "npc",
							"target": "npc_farmer",
							"hud_hint": "Doğudaki Toplumsal Alan'da (Tuşpa Meydanı) Çiftçi Tarhunza ile görüşüp taş ocağı için imece işgücü topla.",
							"prompt": "Çiftçi Tarhunza: 'Başusta Argişti! Van Ovası çatladı. Batıdaki taş ocağı şantiyende yontulmuş bloklar bekliyor ama köylünün taş taşıyacak mecali kalmadı.'",
							"choices": [
								{
									"text": "Çiftçilere şantiye ambarından arpa lapası dağıt; imeceyle kireçtaşı blokları kanala taşıyalım, ilk suyu tarlalarınıza vereceğim.",
									"water": 12, "food": 8, "order": 12,
									"reply": "Köylüler keski ve kaldıraçları kuşandı! Taş ocağı şantiyesinde bloklar hazır."
								},
								{
									"text": "Aç olmaları umurumda değil, zorla taş ocağında çalıştırın!",
									"water": 4, "food": -10, "order": -22,
									"reply": "Zorla çalıştırılan köylüler tepki gösterdi, taş blokların yarısı kırıldı."
								}
							]
						},
						{
							"type": "object",
							"target": "work_site",
							"hud_hint": "Batıdaki Çalışma Alanı'na (Taş Ocağı & Menua Kanal Şantiyesi) git ve çatlak taş kemerleri onar [E].",
							"action_title": "Taş Ocağı Bloklarıyla Menua Kanalı Onarıldı!",
							"action_desc": "Şantiyedeki vinçle bazalt ve kireçtaşı blokları yerine oturttun, kil harcıyla su sızıntısını tamamen kestin!",
							"water": 22, "food": 8, "order": 10
						},
						{
							"type": "npc",
							"target": "npc_priest",
							"hud_hint": "Toplumsal Alan'daki Haldi Tapınağı önünde Başrahip Lugal-Ziti ile su dağıtım kitabesini belirle.",
							"prompt": "Başrahip Lugal-Ziti: 'Usta Argişti! Tapınak meydanına çivi yazılı su yasası dikilecek. Soylular suyun önce kendi bağlarına akmasını istiyor!'",
							"choices": [
								{
									"text": "Kitabeye kazınsın: Önce halkın içme sarnıçları ve ortak buğday tarlaları, en son soylu bahçeleri sulanacak!",
									"water": 12, "food": 12, "order": 15,
									"reply": "Adil Urartu su yasası taş kitabeye işlendi! Meydanda halk sevince boğuldu."
								},
								{
									"text": "Soylular altın veriyor; suyu önce onların bağlarına çevirelim.",
									"water": -14, "food": -12, "order": -20,
									"reply": "Halkın tarlaları kurudu, meydanda huzursuzluk büyüdü!"
								}
							]
						},
						{
							"type": "npc",
							"target": "npc_warrior",
							"hud_hint": "Toplumsal Alan'daki Komutan Hattuşili ile konuşup taş ocağı ve su bendine gözcü dik.",
							"prompt": "Komutan Hattuşili: 'Başusta, kuzey kabileleri kuraklık yüzünden yukarı su bendimizi yıkmak istiyor.'",
							"choices": [
								{
									"text": "Yukarı bende bazalt gözcü kulesi dikelim; komşu kabileye de barış karşılığı taşkın savaklarından içme suyu payı verelim.",
									"water": 10, "food": 10, "order": 14,
									"reply": "Hem askeri güvenlik hem su diplomasisi sağlandı!"
								},
								{
									"text": "Bendi korumasız bırak, bütün askerler meydanda beklesin.",
									"water": -22, "food": -8, "order": -12,
									"reply": "Yukarı bent tahrip edildi, su akışı düştü!"
								}
							]
						},
						{
							"type": "object",
							"target": "water_basin",
							"hud_hint": "Kuzeydeki Menua Ana Baraj Savağı'nı açarak dağ suyunu kuruyan ovaya akıt [E]!",
							"action_title": "Menua Kanalı Hayat Suyu Tuşpa Ovasıyla Buluştu!",
							"action_desc": "2800 yıl ayakta kalacak mühendislik şaheseri kanal tarlaları yemyeşil yaptı!",
							"water": 25, "food": 18, "order": 18
						}
					]
				},
				{
					"id": "hittite_ruler",
					"name": "Hititli Yönetici Tudhaliya",
					"role_badge": "İLK ÇAĞ • HATTUŞA SARAY VE SİLO BEYİ",
					"portrait": "res://assets/textures/portraits/char_1_hittite_ruler.png",
					"costume_style": "hittite_ruler",
					"speed": 6.8,
					"bio": "Büyükkale Kraliyet Konutu'nda ikamet eder; sütunlu Hitit Sarayı Divanı ve Büyükkaya Yeraltı Tahıl Siloları'nı yönetir, Aslanlı Kapı Tapınak Meydanı'nda halkın ve rahiplerin taleplerini karara bağlar.",
					"specialty": "Saray Divanı & Kraliyet Silo Yönetimi (+Toplumsal Düzen)",
					"start_stats": {"water": 62, "food": 68, "order": 76},
					"world_profile": {
						"theme_id": "hittite_palace",
						"home_title": "Büyükkale Hitit Kraliyet Konutu",
						"work_title": "Hattuşa Saray Divanı ve Yeraltı Tahıl Siloları",
						"social_title": "Aslanlı Kapı ve Fırtına Tapınağı Meydanı",
						"basin_title": "Hattuşa Kraliyet Baraj Göleti ve Savak Kapısı",
						"work_struct_type": "hittite_palace_silo",
						"ground_tint": Color(0.64, 0.56, 0.42),
						"sky_top": Color(0.48, 0.34, 0.18),
						"sky_horizon": Color(0.82, 0.66, 0.40)
					},
					"quests": [
						{
							"type": "npc",
							"target": "npc_farmer",
							"hud_hint": "Doğudaki Toplumsal Alan'a (Aslanlı Kapı Meydanı) git; Çiftçi Tarhunza'dan ürün durumunu dinle.",
							"prompt": "Çiftçi Tarhunza: 'Ulu Beyim Tudhaliya! İki yıldır yağmur yağmadı. Saray vergi memurları her zamanki öşürü alırsa köylüye seneye ekecek tek avuç tohum kalmaz!'",
							"choices": [
								{
									"text": "Saray fermanımdır: Vergiyi yarıya indiriyorum! Dayanıklı arpayı kraliyet silosuna alalım, çiftçiye tohumluk siyez dağıtalım.",
									"water": 6, "food": 16, "order": 14,
									"reply": "Hitit köylüsü fermanına minnettar! Arpa çuvalları Saray Silolarına taşındı."
								},
								{
									"text": "Saray ambarı her şeyden önemlidir! Köylünün tohumluk dahil tüm tahılına el koyun!",
									"water": 0, "food": 6, "order": -28,
									"reply": "Köyler boşalmaya ve isyan etmeye başladı!"
								}
							]
						},
						{
							"type": "object",
							"target": "work_site",
							"hud_hint": "Batıdaki Çalışma Alanı'na (Hattuşa Saray Divanı & Yeraltı Siloları) git ve kil mühürlemeyi başlat [E].",
							"action_title": "Saray Yeraltı Tahıl Siloları Mühürlendi!",
							"action_desc": "Saray avlusundaki dev Büyükkaya tahıl kuyularını hava geçirmez kil tabakasıyla kapattırıp tonlarca erzakı güvenceye aldın.",
							"water": 15, "food": 18, "order": 8
						},
						{
							"type": "npc",
							"target": "npc_priest",
							"hud_hint": "Toplumsal Alan'daki Fırtına Tapınağı önünde Başrahip Lugal-Ziti ile tapınak erzakını halka aç.",
							"prompt": "Başrahip Lugal-Ziti: 'Hükümdarım! Halk kuraklığı Fırtına Tanrısı'nın gazabı sanıp meydanda toplandı. Tapınak mahzenlerinde törenlik büyük arpa stoku var.'",
							"choices": [
								{
									"text": "En büyük ibadet halkı yaşatmaktır Başrahip! Tapınak mahzenlerinin yarısını meydanda karneyle halka dağıtın.",
									"water": 8, "food": 15, "order": 18,
									"reply": "Tapınak meydanı adaletli dağıtım merkezine dönüştü; Hattuşa'da düzen korundu!"
								},
								{
									"text": "Halka tek taneli arpa vermeyin; hepsini saray ziyafetlerine taşıyın.",
									"water": -5, "food": -8, "order": -26,
									"reply": "Aç halk saray kapılarına dayandı!"
								}
							]
						},
						{
							"type": "npc",
							"target": "npc_warrior",
							"hud_hint": "Toplumsal Alan kapısındaki Komutan Hattuşili'ye Mısır'dan gelen tahıl kervanını koruma emri ver.",
							"prompt": "Komutan Hattuşili: 'Beyim! Mısır'dan gemilerle Ugarit'e gelen acil tahıl kervanı Toros geçitlerine ulaştı, fakat yağmacılar pusuda bekliyor!'",
							"choices": [
								{
									"text": "Hitit savaş arabalarını geçide gönderin; kervan muhafızlarına su tulumu takviyesi yapıp güvenli koridor açın!",
									"water": 10, "food": 18, "order": 14,
									"reply": "Tahıl ve su kervanı Aslanlı Kapı'dan Hattuşa'ya girdi!"
								},
								{
									"text": "Askerleri sarayımdan ayırmam; kervan kendi başının çaresine baksın.",
									"water": -12, "food": -22, "order": -16,
									"reply": "Yardım kervanı geçitte yağmalandı!"
								}
							]
						},
						{
							"type": "object",
							"target": "water_basin",
							"hud_hint": "Kuzeydeki Hattuşa Kraliyet Baraj Göleti'ne giderek su savaklarını tarlalara aç [E]!",
							"action_title": "Hattuşa Sarayı ve Barajları Kıtlığı Durdurdu!",
							"action_desc": "Kraliyet siloları, su barajları ve adil devlet yönetimi Anadolu'yu çöküşten kurtardı!",
							"water": 20, "food": 20, "order": 20
						}
					]
				}
			]
		},

		# =====================================================================
		# 2. ÇAĞ: ORTA ÇAĞ (MS 800 - 1300)
		# =====================================================================
		{
			"id": "era_2_medieval",
			"number": "II. ÇAĞ",
			"title": "ORTA ÇAĞ: İKLİM ANOMALİSİ VE KEHRİZ KRİZİ",
			"dates": "MS 800 – 1300",
			"banner": "res://assets/textures/ui/era_2_medieval.png",
			"duration": 195.0,
			"drain_rates": {"water": 0.48, "food": 0.40, "order": 0.30},
			"sky_top": Color(0.46, 0.30, 0.16),
			"sky_horizon": Color(0.80, 0.62, 0.38),
			"sun_color": Color(1.0, 0.84, 0.58),
			"historical_context": "Orta Çağ İklim Anomalisi küresel yağış kuşaklarını kaydırdı. İpek Yolu'nda çini kubbeli Selçuklu kervansarayları ve yeraltı kehrizleri, Yucatán'da basamaklı Maya gözlem piramitleri ve sarnıçları, Endülüs'te ise nehir kıyısı dev Noria su dolapları kuraklığa karşı farklı coğrafyalarda mücadele verdi.",
			"collapse_chronicle": "Orta Çağ'ın on yıllar süren mega kuraklığında su şebekeleri çöktü ve sarnıçlar kurudu. Yerleşiminiz terk edilerek tarihten silindi.",
			"victory_chronicle": "Yeraltı kehriz mühendisliği, yağmur hasadı, su dolapları ve adil su hukuku sayesinde Orta Çağ mega kuraklığını yendiniz! Bilginiz Yeni Çağ'a aktarıldı.",
			"npcs": {
				"npc_farmer": {
					"name": "Rençber Korkmaz",
					"role_title": "Toplumsal Meydan • Vaha ve Bozkır Çiftçisi",
					"costume_style": "medieval_farmer",
					"pos": Vector3(6.8, 0.0, -2.2)
				},
				"npc_priest": {
					"name": "Müderris Celâlî",
					"role_title": "Toplumsal Meydan • Su Vakfı Alimi",
					"costume_style": "medieval_priest",
					"pos": Vector3(13.4, 0.0, -4.8)
				},
				"npc_warrior": {
					"name": "Sipahi Beyi Alparslan",
					"role_title": "Toplumsal Meydan • Kervan Muhafızı",
					"costume_style": "medieval_warrior",
					"pos": Vector3(9.6, 0.0, 4.4)
				}
			},
			"characters": [
				{
					"id": "seljuk_warden",
					"name": "Selçuklu Kehriz Nazırı Sungur",
					"role_badge": "ORTA ÇAĞ • İPEK YOLU SU VAKFI YÖNETİCİSİ",
					"portrait": "res://assets/textures/portraits/char_2_seljuk_warden.png",
					"costume_style": "seljuk_warden",
					"speed": 7.2,
					"bio": "Turkuaz çinili Selçuklu Nazır Konağı'nda yaşar; bozkırdaki Yeraltı Kehriz Kuyuları Şantiyesi'ni yönetir ve Taçkapılı Kervansaray Külliye Meydanı'nda su vakfını denetler.",
					"specialty": "Kehriz Buharlaşma Koruması & Vakıf İaşesi",
					"start_stats": {"water": 70, "food": 64, "order": 72},
					"world_profile": {
						"theme_id": "seljuk_caravanserai",
						"home_title": "Çinili Selçuklu Nazır Konağı",
						"work_title": "Yeraltı Kehriz Kuyuları ve Tünel Şantiyesi",
						"social_title": "Sultan Hanı Kervansaray Meydanı",
						"basin_title": "Kervansaray Kubbeli Taş Şadırvan Sarnıcı",
						"work_struct_type": "seljuk_qanat_work",
						"ground_tint": Color(0.68, 0.56, 0.38),
						"sky_top": Color(0.24, 0.42, 0.58),
						"sky_horizon": Color(0.80, 0.64, 0.40)
					},
					"quests": [
						{
							"type": "npc",
							"target": "npc_farmer",
							"hud_hint": "Doğudaki Kervansaray Meydanı'nda Rençber Korkmaz ile açık arklardaki buharlaşma kaybını görüş.",
							"prompt": "Rençber Korkmaz: 'Nazır Sungur Bey! Açık arklarla tarlaya saldığımız suyun yarısı kavurucu güneşte buharlaşıyor!'",
							"choices": [
								{
									"text": "Açık arkları kapatıp suyu batıdaki yeraltı kehriz tüneline alalım; çiftçiye de gece serinliğinde sulama nöbeti kuralım.",
									"water": 16, "food": 12, "order": 10,
									"reply": "Gece sulaması ve kehriz planı buharlaşma kaybını %70 azalttı!"
								},
								{
									"text": "Tarlaları sulamayı yasaklıyorum; su yalnızca konak hamamlarına akacak!",
									"water": 4, "food": -20, "order": -22,
									"reply": "Ekinler kavruldu, köylüler kervansaray meydanında toplandı!"
								}
							]
						},
						{
							"type": "object",
							"target": "work_site",
							"hud_hint": "Batıdaki Çalışma Alanı'na (Yeraltı Kehriz Kuyuları Şantiyesi) git ve çöken tünel bacalarını temizle [E].",
							"action_title": "Yeraltı Kehriz Tünelleri Açıldı!",
							"action_desc": "Kehriz çıkrıklarıyla tüneldeki kum birikintisini çıkardın; serin kaynak suyu güneş görmeden akmaya başladı!",
							"water": 20, "food": 10, "order": 8
						},
						{
							"type": "npc",
							"target": "npc_priest",
							"hud_hint": "Kervansaray Meydanı Medresesi önünde Müderris Celâlî ile ücretsiz içme suyu vakfiyesini ilan et.",
							"prompt": "Müderris Celâlî: 'Evladım Sungur, fırsatçılar kuyuları kapatıp suyu akçeyle satmaya kalkışıyor.'",
							"choices": [
								{
									"text": "Su vakıf malıdır, satılamaz! Meydan çeşmelerinden herkes ücretsiz içecek, imaretten de bulgur dağıtılacak.",
									"water": 10, "food": 12, "order": 18,
									"reply": "Vakıf beratı meydanda okundu, karaborsa bitti!"
								},
								{
									"text": "Serbest ticarete karışmayalım, parası olan suyu alsın.",
									"water": -8, "food": -10, "order": -26,
									"reply": "Su fiyatları fırladı, meydanda kargaşa çıktı!"
								}
							]
						},
						{
							"type": "npc",
							"target": "npc_warrior",
							"hud_hint": "Meydan girişindeki Sipahi Beyi Alparslan ile kehriz bacalarını koruma altına al.",
							"prompt": "Sipahi Beyi Alparslan: 'Nazır Bey! Yağmacılar bozkırdaki kehriz bacalarını taşla kapatmak istiyor.'",
							"choices": [
								{
									"text": "Sipahileri kehriz hattında devriyeye çıkar; barışçıl göçebelere dış yalaklardan hayvan sulama izni ver.",
									"water": 10, "food": 10, "order": 15,
									"reply": "Akıllı stratejiyle çatışma önlendi, kehriz hattı korundu!"
								},
								{
									"text": "Kehrizleri bırakıp kaleye kapanalım.",
									"water": -24, "food": -8, "order": -14,
									"reply": "Kehriz bacaları taşla tıkandı!"
								}
							]
						},
						{
							"type": "object",
							"target": "water_basin",
							"hud_hint": "Kuzeydeki Kubbeli Kervansaray Şadırvan Sarnıcı'nı açarak vaha tarlalarını canlandır [E]!",
							"action_title": "İpek Yolu Kehriz ve Şadırvan Şebekesi Tamamlandı!",
							"action_desc": "Serin yeraltı suları şadırvan sarnıcını doldurdu ve vaha yeniden yeşerdi!",
							"water": 22, "food": 20, "order": 18
						}
					]
				},
				{
					"id": "maya_astronomer",
					"name": "Maya Su Alimi Itzamna-Kan",
					"role_badge": "ORTA ÇAĞ • TAKVİM PİRAMİDİ VE SARNIÇ BİLGİNİ",
					"portrait": "res://assets/textures/portraits/char_2_maya_astronomer.png",
					"costume_style": "maya_astronomer",
					"speed": 7.3,
					"bio": "Kemerli Kireçtaşı Maya Alim Konutu'nda yaşar; Basamaklı Gözlem Piramidi ve Chultun Yağmur Sarnıçları'nda çalışır, Tören Plazası'nda halkı yönlendirir.",
					"specialty": "Gözlem Piramidi & Chultun Yağmur Hasadı",
					"start_stats": {"water": 66, "food": 68, "order": 70},
					"world_profile": {
						"theme_id": "maya_pyramid",
						"home_title": "Kireçtaşı Maya Alim Konutu",
						"work_title": "Gözlem Piramidi ve Chultun Yağmur Sarnıçları",
						"social_title": "Tikal Tören Plazası ve Kutsal Cenote Meydanı",
						"basin_title": "Kutsal Cenote Sarnıcı ve Teras Savakları",
						"work_struct_type": "maya_pyramid_chultun",
						"ground_tint": Color(0.58, 0.58, 0.44),
						"sky_top": Color(0.16, 0.44, 0.46),
						"sky_horizon": Color(0.74, 0.72, 0.48)
					},
					"quests": [
						{
							"type": "npc",
							"target": "npc_farmer",
							"hud_hint": "Doğudaki Tören Plazası'nda Çiftçi ile görüşüp orman kesimini durdur ve karma ekime geç.",
							"prompt": "Çiftçi Korkmaz: 'Bilgin Itzamna! Kireç sıvalar için ormanı yakmaya devam edersek toprağın nemi tamamen uçacak, mısırlarımız kuruyor!'",
							"choices": [
								{
									"text": "Orman kesimini derhal durdurun! Toprağı gölgeleyen mısır-fasulye-kabak karma ekimine geçip nemi kökte tutalım.",
									"water": 12, "food": 18, "order": 10,
									"reply": "Toprak nemi korundu, mahsul verimi arttı!"
								},
								{
									"text": "Tapınak sıvası için kalan tüm ağaçları da kesin!",
									"water": -16, "food": -16, "order": -14,
									"reply": "Mikro-iklim bozuldu, toprak tamamen çoraklaştı!"
								}
							]
						},
						{
							"type": "object",
							"target": "work_site",
							"hud_hint": "Batıdaki Çalışma Alanı'na (Gözlem Piramidi & Chultun Sarnıcı) git ve yağmur haznesini doğal reçineyle yalıt [E].",
							"action_title": "Piramit Avlusu Chultun Sarnıçları Yalıtıldı!",
							"action_desc": "Piramit eğimlerini yeraltı Chultun sarnıçlarına yönlendirdin ve gözenekli taşı ağaç reçinesiyle sızdırmaz yaptın.",
							"water": 20, "food": 10, "order": 10
						},
						{
							"type": "npc",
							"target": "npc_priest",
							"hud_hint": "Tören Plazası'ndaki Tapınak Alimi ile 5 yıllık kuraklık döngüsü erzak karnesini başlat.",
							"prompt": "Tapınak Alimi: 'Venüs döngüleri kuraklığın uzayacağını söylüyor. Halk tüm mısır stokunu tek törende harcamak istiyor.'",
							"choices": [
								{
									"text": "Gözlem piramidi hesabım kesindir: İsrafı durdurun, mısır stoklarını 3 yıllık karne düzenine bağlayın.",
									"water": 10, "food": 16, "order": 14,
									"reply": "Astronomik takvim planlaması kıtlığı önledi!"
								},
								{
									"text": "Bütün erzakı tek gecede tüketin.",
									"water": -6, "food": -26, "order": -16,
									"reply": "Ambarlar boşaldı, açlık başladı!"
								}
							]
						},
						{
							"type": "npc",
							"target": "npc_warrior",
							"hud_hint": "Tören Plazası Muhafızı ile Kutsal Cenote kuyusu çevresinde kirlenmeyi ve çatışmayı önle.",
							"prompt": "Muhafız Komutanı: 'Susuz kalan komşu göçmenler Cenote kuyumuza yaklaşıyor. Savaşalım mı?'",
							"choices": [
								{
									"text": "Savaş suyu kirletir! Muhafızlar düzen içinde nöbet tutsun; göçmenleri yeni sarnıç kazımında çalıştırıp su payı verelim.",
									"water": 12, "food": 8, "order": 16,
									"reply": "İki yeni sarnıç daha açıldı ve barış korundu!"
								},
								{
									"text": "Kuyu başında savaş çıkarın!",
									"water": -14, "food": -10, "order": -22,
									"reply": "Çatışmada kuyu duvarları zarar gördü!"
								}
							]
						},
						{
							"type": "object",
							"target": "water_basin",
							"hud_hint": "Kuzeydeki Kutsal Cenote ve Teras Savaklarını açarak mısır teraslarına can suyu ver [E]!",
							"action_title": "Maya Sarnıçları ve Mısır Terasları Hayat Buldu!",
							"action_desc": "Ormanı koruyan ve yağmuru sarnıçta biriktiren bilgelik kenti çöküşten kurtardı!",
							"water": 22, "food": 20, "order": 18
						}
					]
				},
				{
					"id": "andalusian_engineer",
					"name": "Endülüslü Mühendis İbn Bassal",
					"role_badge": "ORTA ÇAĞ • NORİA SU DOLABI VE BAHÇE MÜHENDİSİ",
					"portrait": "res://assets/textures/portraits/char_2_andalusian_engineer.png",
					"costume_style": "andalusian_engineer",
					"speed": 7.4,
					"bio": "Kiremit çatılı beyaz Avlulu Endülüs Riad Evi'nde konaklar; Nehir Kıyısı Dev Noria Su Dolapları Atölyesi'nde çalışır, Kurtuba Kemerli Su Mahkemesi Meydanı'nda adil dağıtım kurar.",
					"specialty": "Noria Su Dolabı & Su Saati Mühendisliği",
					"start_stats": {"water": 72, "food": 68, "order": 66},
					"world_profile": {
						"theme_id": "andalusian_noria",
						"home_title": "Avlulu Beyaz Endülüs Riad Evi",
						"work_title": "Nehir Kıyısı Dev Noria Su Dolapları Atölyesi",
						"social_title": "Kurtuba Su Mahkemesi Meydanı (Toplumsal Alan)",
						"basin_title": "Kemerli Meydan Dağıtım Havuzu",
						"work_struct_type": "qanat_noria",
						"ground_tint": Color(0.66, 0.52, 0.36),
						"sky_top": Color(0.22, 0.46, 0.66),
						"sky_horizon": Color(0.84, 0.68, 0.44)
					},
					"quests": [
						{
							"type": "npc",
							"target": "npc_farmer",
							"hud_hint": "Doğudaki Kurtuba Meydanı'nda Çiftçi Korkmaz ile malçlama ve su çarkı planı yap.",
							"prompt": "Çiftçi Korkmaz: 'Mühendis İbn Bassal! Nehir yatağı iki arşın aşağı çekildi, su artık narenciye bahçesi arklarımıza çıkmıyor!'",
							"choices": [
								{
									"text": "Ağaç diplerini samanla örterek nemi koruyun; nehir kıyısındaki atölyemde dev Noria su çarkını kurup suyu üst kemere çıkaracağım.",
									"water": 14, "food": 15, "order": 10,
									"reply": "Malçlama toprağı serin tuttu, çiftçiler çark inşasına destek verdi!"
								},
								{
									"text": "Meyve ağaçlarını söküp odun yapın.",
									"water": 0, "food": -24, "order": -18,
									"reply": "Bahçeler yok oldu, gıda krizi büyüdü!"
								}
							]
						},
						{
							"type": "object",
							"target": "work_site",
							"hud_hint": "Batıdaki Çalışma Alanı'na (Nehir Kıyısı Dev Noria Su Dolabı Atölyesi) git ve dişli çarkı çalıştır [E].",
							"action_title": "Dev Noria Su Dolabı Dönmeye Başladı!",
							"action_desc": "Nehir yatağındaki ahşap çark, çömlek kovalarla derin suyu kemer oluğuna çıkardı!",
							"water": 24, "food": 12, "order": 8
						},
						{
							"type": "npc",
							"target": "npc_priest",
							"hud_hint": "Su Mahkemesi Meydanı'ndaki Alim Celâlî ile su saatli (klepsidra) dağıtım cetvelini kur.",
							"prompt": "Alim Celâlî: 'Yukarı bahçe sahipleri arkın önünü kesip aşağı tarlalara su bırakmıyor.'",
							"choices": [
								{
									"text": "Meydana su saati (klepsidra) kuralım! Her çiftçiye dakikası ölçülü su hakkı tanıyan Su Mahkemesi işlesin.",
									"water": 12, "food": 12, "order": 20,
									"reply": "Tarihi Su Mahkemesi adaleti sağladı!"
								},
								{
									"text": "Güçlü olan suyu kullansın.",
									"water": -14, "food": -12, "order": -22,
									"reply": "Çiftçiler su bentlerini yıktı!"
								}
							]
						},
						{
							"type": "npc",
							"target": "npc_warrior",
							"hud_hint": "Meydan Muhafızı Alparslan ile ahşap Noria çarklarını yangın ve sabotaja karşı koru.",
							"prompt": "Muhafız Beyi Alparslan: 'Mühendis, kuruyan çalılıklar yüzünden ahşap su çarkları yangın tehlikesinde.'",
							"choices": [
								{
									"text": "Çark çevresindeki kuru otları temizletin ve nehir boyuna gece-gündüz muhafız nöbeti koyun!",
									"water": 10, "food": 8, "order": 15,
									"reply": "Noria su dolapları tam koruma altına alındı!"
								},
								{
									"text": "Önleme gerek yok.",
									"water": -20, "food": -10, "order": -14,
									"reply": "Üst dişliler kıvılcımla zarar gördü!"
								}
							]
						},
						{
							"type": "object",
							"target": "water_basin",
							"hud_hint": "Kuzeydeki Kemerli Dağıtım Havuzu'nu açarak tüm bahçe arklarına su ver [E]!",
							"action_title": "Endülüs Su Çarkları Bereket Getirdi!",
							"action_desc": "Hidrolik mekanik ve Su Mahkemesi adaletiyle vadi yemyeşil bahçelere dönüştü!",
							"water": 22, "food": 22, "order": 18
						}
					]
				}
			]
		},

		# =====================================================================
		# 3. ÇAĞ: YENİ VE YAKIN ÇAĞ (1590 - 1878)
		# =====================================================================
		{
			"id": "era_3_early_modern",
			"number": "III. ÇAĞ",
			"title": "YENİ VE YAKIN ÇAĞ: BÜYÜK KITLIK VE EL NİÑO KURAKLIĞI",
			"dates": "1590 – 1878",
			"banner": "res://assets/textures/ui/era_3_early_modern.png",
			"duration": 185.0,
			"drain_rates": {"water": 0.52, "food": 0.46, "order": 0.34},
			"sky_top": Color(0.44, 0.30, 0.18),
			"sky_horizon": Color(0.78, 0.60, 0.38),
			"sun_color": Color(1.0, 0.85, 0.62),
			"historical_context": "1591-1596 Anadolu 'Kara Kuraklığı' ve 1873-1878 Küresel El Niño Büyük Kuraklığı milyonları sarstı. Osmanlı kadı konakları ve avarız ambarları, Anadolu köylerinin harman yerleri ve ata tohum kuyuları ile 1877 buharlı demiryolu su istasyonları kendi mekanlarında kıtlığa karşı koydu.",
			"collapse_chronicle": "Küresel El Niño kuraklığı ekinleri kavurdu; tohumluk buğdaylar tükendi ve su kuyuları çöktü. Kasabanız kıtlık göçüyle tamamen boşalarak tarihten silindi.",
			"victory_chronicle": "Ata tohumlarını koruyarak, vakıf çeşmelerini ve buharlı derin kuyu tulumbalarını devreye sokarak Büyük Küresel Kuraklığı aştınız! Medeniyetiniz Günümüz Çağı'na ulaştı.",
			"npcs": {
				"npc_farmer": {
					"name": "Çiftçi Mehmet Ağa",
					"role_title": "Toplumsal Meydan • Anadolu Çiftçisi",
					"costume_style": "early_modern_farmer",
					"pos": Vector3(6.8, 0.0, -2.2)
				},
				"npc_priest": {
					"name": "İmam Hacı Mustafa",
					"role_title": "Toplumsal Meydan • İmaret Vakfı Mütevellisi",
					"costume_style": "early_modern_priest",
					"pos": Vector3(13.4, 0.0, -4.8)
				},
				"npc_warrior": {
					"name": "Zaptiye Çavuşu Hasan",
					"role_title": "Toplumsal Meydan • Menzil Muhafızı",
					"costume_style": "early_modern_warrior",
					"pos": Vector3(9.6, 0.0, 4.4)
				}
			},
			"characters": [
				{
					"id": "ottoman_kadi",
					"name": "İaşe Kadısı Hızır Efendi",
					"role_badge": "YENİ/YAKIN ÇAĞ • MENZİL VE AVARIZ KADISI",
					"portrait": "res://assets/textures/portraits/char_3_ottoman_kadi.png",
					"costume_style": "ottoman_kadi",
					"speed": 7.0,
					"bio": "İki katlı Cumbalı Osmanlı Konağı'nda yaşar; Mahkeme Sicil Divanı ve Taş Avarız Ambarları'nda çalışır, Kubbeli Külliye ve İmaret Meydanı'nda halkın iaşesini sağlar.",
					"specialty": "Kadı Divanı Narh Adaleti & Avarız Ambarı",
					"start_stats": {"water": 66, "food": 68, "order": 76},
					"world_profile": {
						"theme_id": "ottoman_divan",
						"home_title": "Cumbalı Osmanlı Kadı Konağı",
						"work_title": "Kadı Divanı ve Taş Avarız Tahıl Ambarları",
						"social_title": "Külliye ve İmaret Çeşmesi Meydanı",
						"basin_title": "Meydan Kubbeli Vakıf Sebili ve Sarnıcı",
						"work_struct_type": "ottoman_granary_divan",
						"ground_tint": Color(0.62, 0.54, 0.42),
						"sky_top": Color(0.32, 0.42, 0.56),
						"sky_horizon": Color(0.80, 0.66, 0.46)
					},
					"quests": [
						{
							"type": "npc",
							"target": "npc_farmer",
							"hud_hint": "Doğudaki Külliye Meydanı'nda Çiftçi Mehmet Ağa ile görüşüp borç ertelemesi ve tohumluk fermanı çıkar.",
							"prompt": "Mehmet Ağa: 'Kadı Efendi! Sam yeli başakları kavurdu. Murabahacılar (tefeciler) borca karşılık tohumluk çuvallarımıza el koymak istiyor!'",
							"choices": [
								{
									"text": "Sicil hükmümdür: Kuraklık süresince çiftçi borçları ertelendi! Avarız ambarından ücretsiz tohumluk dağıtılacak.",
									"water": 8, "food": 18, "order": 16,
									"reply": "Köylüler toprağını terk etmedi; tohumluk buğday korundu!"
								},
								{
									"text": "Tefeciler tohumluklara el koyabilir.",
									"water": 0, "food": -22, "order": -24,
									"reply": "Köyler boşaldı, çiftçiler göç etti!"
								}
							]
						},
						{
							"type": "object",
							"target": "work_site",
							"hud_hint": "Batıdaki Çalışma Alanı'na (Kadı Divanı ve Taş Avarız Ambarları) git; stokları mühürleyip kuyu tulumbasını aç [E].",
							"action_title": "Avarız Ambarları ve Menzil Kuyusu Devrede!",
							"action_desc": "Divan defterine tüm buğday stokunu kaydettin ve ambar yanındaki derin taş kuyudan temiz su çektin.",
							"water": 20, "food": 14, "order": 8
						},
						{
							"type": "npc",
							"target": "npc_priest",
							"hud_hint": "Külliye Meydanı'ndaki İmam Hacı Mustafa ile çatlak su künklerini ve imaret aşevini onar.",
							"prompt": "Hacı Mustafa: 'Kadı Efendi, meydan çeşmelerinin pişmiş toprak künkleri çatlamış, imaret aşevine su yetişmiyor.'",
							"choices": [
								{
									"text": "Su vakfı akçesini derhal künk tamirine harcayın; imaret aşevinde her gün sıcak mercimek çorbası kaynasın.",
									"water": 16, "food": 12, "order": 16,
									"reply": "Su künkleri yenilendi, imaret çeşmeleri yeniden akıyor!"
								},
								{
									"text": "İmaret aşevini kapatın.",
									"water": 4, "food": -12, "order": -26,
									"reply": "Yoksul halk aç kaldı, düzen sarsıldı!"
								}
							]
						},
						{
							"type": "npc",
							"target": "npc_warrior",
							"hud_hint": "Meydandaki Zaptiye Çavuşu Hasan'a karaborsacı mahzenlerini denetleme emri ver.",
							"prompt": "Zaptiye Çavuşu Hasan: 'Efendim, istifçilerin gizli mahzenlerde tonlarca un saklayıp on katı fiyata sattığını tespit ettik!'",
							"choices": [
								{
									"text": "Zaptiyelerle mahzenleri açın! İstiflenen unları narh fiyatından meydandaki fırınlara adilce dağıtın!",
									"water": 6, "food": 20, "order": 16,
									"reply": "Karaborsa çökertildi, fırınlarda sıcak ekmek çıktı!"
								},
								{
									"text": "Görmezden gelin.",
									"water": -6, "food": -20, "order": -28,
									"reply": "Meydanda ekmek isyanı patlak verdi!"
								}
							]
						},
						{
							"type": "object",
							"target": "water_basin",
							"hud_hint": "Kuzeydeki Kubbeli Vakıf Sebili ve Sarnıcı'nı açarak bostanlara can suyu ver [E]!",
							"action_title": "Külliye Vakıf Suları ve Avarız Sistemi Kıtlığı Yendi!",
							"action_desc": "Adil hukuk ve su vakıflarıyla kasaba Büyük Kuraklıktan kurtuldu!",
							"water": 22, "food": 20, "order": 20
						}
					]
				},
				{
					"id": "anatolian_seedkeeper",
					"name": "Ata Tohum Ustası Bozoklu Ali",
					"role_badge": "YENİ/YAKIN ÇAĞ • HARMAN VE ATA TOHUM USTASI",
					"portrait": "res://assets/textures/portraits/char_3_anatolian_seedkeeper.png",
					"costume_style": "anatolian_seedkeeper",
					"speed": 7.5,
					"bio": "Ahşap sundurmalı Kerpiç Anadolu Köy Evi'nde yaşar; Geniş Karakılçık Tarlası, Harman Yeri ve Samanlı Tohum Kuyuları'nda çalışır, Köy Meydanı'nda imeceyi örgütler.",
					"specialty": "Harman Yeri & Kurakçıl Karakılçık Tohumu (+Yüksek Gıda)",
					"start_stats": {"water": 64, "food": 76, "order": 66},
					"world_profile": {
						"theme_id": "anatolian_farm",
						"home_title": "Sundurmalı Kerpiç Anadolu Köy Evi",
						"work_title": "Karakılçık Tarlası, Harman Yeri ve Tohum Kuyusu",
						"social_title": "Çınarlı Anadolu Köy Meydanı (Toplumsal Alan)",
						"basin_title": "Köy Meydanı İmece Pınarı ve Sulama Yalağı",
						"work_struct_type": "anatolian_seed_well",
						"ground_tint": Color(0.68, 0.55, 0.34),
						"sky_top": Color(0.46, 0.34, 0.18),
						"sky_horizon": Color(0.84, 0.68, 0.42)
					},
					"quests": [
						{
							"type": "npc",
							"target": "npc_farmer",
							"hud_hint": "Doğudaki Köy Meydanı'nda Mehmet Ağa ile görüşüp Karakılçık ata buğdayı ve nohut tohumlarını paylaş.",
							"prompt": "Mehmet Ağa: 'Ali Usta! Yumuşak buğday susuzluğa dayanamayıp kurudu. Senin harman yerindeki Karakılçık ata tohumlarından bize de verir misin?'",
							"choices": [
								{
									"text": "Derin köklü Karakılçık buğdayı ve kurakçıl nohut tohumlarımı tüm köyle paylaşıyorum; nöbetleşe ekelim!",
									"water": 10, "food": 22, "order": 14,
									"reply": "Derin köklü ata tohumları çatlamış toprakta bile filizlendi!"
								},
								{
									"text": "Tohumlarımı kimseye vermem, sadece kendi tarlama ekerim.",
									"water": 0, "food": -14, "order": -22,
									"reply": "Komşu tarlalar çorak kaldı, köyde husumet başladı!"
								}
							]
						},
						{
							"type": "object",
							"target": "work_site",
							"hud_hint": "Batıdaki Çalışma Alanı'na (Harman Yeri ve Toprak Altı Tohum Kuyusu) git; kuyuyu samanla yalıtıp çıkrığı onar [E].",
							"action_title": "Harman Yeri Tohum Kuyusu ve Su Çıkrığı Hazır!",
							"action_desc": "Ata tohumlarını sıcaktan koruyan saman kaplı yeraltı kuyusunu mühürledin ve bostan çıkrığından su çektin.",
							"water": 18, "food": 18, "order": 8
						},
						{
							"type": "npc",
							"target": "npc_priest",
							"hud_hint": "Köy Meydanı'ndaki İmam Hacı Mustafa ile imece sulama ve ortak harman nöbeti kur.",
							"prompt": "Hacı Mustafa: 'Ali Usta, yaşlı ve kimsesiz hanelerin tarlasını sürecek kimse yok, köy pınarı da cılız akıyor.'",
							"choices": [
								{
									"text": "Meydandan 'İmece' ilan edelim Hocam: Önce kimsesizlerin tarlası sürülsün, pınar suyu gece sarnıçta biriktirilip sabah sırayla verilsin.",
									"water": 14, "food": 14, "order": 18,
									"reply": "Anadolu imece kültürü tüm köyü kenetledi!"
								},
								{
									"text": "Herkes kendi tarlasına baksın.",
									"water": -6, "food": -12, "order": -20,
									"reply": "Köyün yarısı göç yollarına düştü!"
								}
							]
						},
						{
							"type": "npc",
							"target": "npc_warrior",
							"hud_hint": "Meydandaki Zaptiye Çavuşu Hasan ile yayla su gözelerini ve tohum ambarını eşkıyaya karşı koru.",
							"prompt": "Zaptiye Çavuşu Hasan: 'Usta! Eşkıyalar yayladan gelen su arkını kesip haraç olarak tohumluk buğday istiyor!'",
							"choices": [
								{
									"text": "Tohum geleceğimizdir! Köy gençleriyle zaptiyeye destek verip su gözelerine taş nöbet kulesi kuralım.",
									"water": 14, "food": 10, "order": 16,
									"reply": "Su gözeleri kurtarıldı, eşkıya püskürtüldü!"
								},
								{
									"text": "Tohumluk çuvallarını haraç olarak verelim.",
									"water": -8, "food": -24, "order": -16,
									"reply": "Tohumlar gitti, su arkı yine de yıkıldı!"
								}
							]
						},
						{
							"type": "object",
							"target": "water_basin",
							"hud_hint": "Kuzeydeki Köy Meydanı İmece Sarnıcı'nı açarak ata tohumu tarlalarına su ver [E]!",
							"action_title": "Karakılçık Tarlaları Altın Başak Verdi!",
							"action_desc": "Yerel tohum bilgeliği ve imece sulamayla kuraklık yılı bereketle aşıldı!",
							"water": 20, "food": 24, "order": 18
						}
					]
				},
				{
					"id": "hydro_rail_engineer",
					"name": "Demiryolu Su Teknisyeni Mithat",
					"role_badge": "YAKIN ÇAĞ • 1877 TREN İSTASYONU VE TULUMBA MÜHENDİSİ",
					"portrait": "res://assets/textures/portraits/char_3_hydro_rail_engineer.png",
					"costume_style": "hydro_rail_engineer",
					"speed": 7.4,
					"bio": "Kırmızı tuğlalı 1877 İstasyon Mühendis Lojmanı'nda kalır; Demiryolu Ray Hattı, Buharlı Lokomotif ve Artezyen Sondaj Kulesi'nde çalışır, İstasyon Meydanı'nda halka su ve tahıl ulaştırır.",
					"specialty": "Demiryolu Su Tankeri & Buharlı Artezyen Sondajı",
					"start_stats": {"water": 74, "food": 64, "order": 66},
					"world_profile": {
						"theme_id": "rail_station_1877",
						"home_title": "1877 Tuğla İstasyon Mühendis Lojmanı",
						"work_title": "Demiryolu Su Kulesi, Lokomotif ve Buharlı Sondaj",
						"social_title": "İstasyon Telgraf ve İmdat Dağıtım Meydanı",
						"basin_title": "İstasyon Ana Su Tankı ve Tarla İsale Vanası",
						"work_struct_type": "granary_pump",
						"ground_tint": Color(0.56, 0.48, 0.38),
						"sky_top": Color(0.36, 0.40, 0.48),
						"sky_horizon": Color(0.76, 0.64, 0.46)
					},
					"quests": [
						{
							"type": "npc",
							"target": "npc_farmer",
							"hud_hint": "Doğudaki İstasyon Meydanı'nda Çiftçi Mehmet Ağa ile derin artezyen sondaj noktasını belirle.",
							"prompt": "Mehmet Ağa: 'Mühendis Bey! Sığ kuyuların hepsi kurudu. Senin istasyondaki buharlı sondaj makinen kırk metre altındaki suyu çıkarabilir mi?'",
							"choices": [
								{
									"text": "Kireçtaşının kırk metre altında basınçlı akifer var! Köylüyle el ele verip demiryolu sondaj borularını indirelim.",
									"water": 18, "food": 10, "order": 12,
									"reply": "Artezyen hazırlığı tamamlandı, istasyon meydanında umut doğdu!"
								},
								{
									"text": "Çıkaracağım tüm suyu yalnızca lokomotif kazanlarına vereceğim.",
									"water": 6, "food": -16, "order": -22,
									"reply": "Köylüler büyük hayal kırıklığına uğradı!"
								}
							]
						},
						{
							"type": "object",
							"target": "work_site",
							"hud_hint": "Batıdaki Çalışma Alanı'na (Demiryolu Hattı & Buharlı Sondaj Tulumbası) git ve basınç valfini çalıştır [E].",
							"action_title": "Buharlı Derin Artezyen Tulumbası ve Su Kulesi Çalıştı!",
							"action_desc": "Pistonlar devreye girdi; 45 metre derinlikteki temiz su istasyon kulesine ve sarnıca pompalanıyor!",
							"water": 24, "food": 10, "order": 10
						},
						{
							"type": "npc",
							"target": "npc_priest",
							"hud_hint": "İstasyon Meydanı'ndaki Vakıf Mütevellisi Hacı Mustafa ile telgraf çekip acil tahıl vagonu getir.",
							"prompt": "Hacı Mustafa: 'Mühendis oğlum, su çıktı şükür ama un kalmadı. İstasyon telgrafıyla limandan imdat vagonu isteyebilir miyiz?'",
							"choices": [
								{
									"text": "Telgrafla acil kıtlık kodu geçiyorum! Gelen tahıl vagonlarını meydanda hane sayısına göre eşit dağıtalım.",
									"water": 8, "food": 22, "order": 16,
									"reply": "Buharlı trenle gelen tahıl çuvalları kıtlığı durdurdu!"
								},
								{
									"text": "Tahıl vagonlarını yüksek fiyattan tüccara satalım.",
									"water": 0, "food": -16, "order": -26,
									"reply": "İstasyon meydanında arbede çıktı!"
								}
							]
						},
						{
							"type": "npc",
							"target": "npc_warrior",
							"hud_hint": "Zaptiye Çavuşu Hasan ile demiryolu su hattını ve sarnıç vagonlarını güvene al.",
							"prompt": "Zaptiye Çavuşu Hasan: 'Mühendis Bey, susuz kalan civar gruplar rayları ve su borularını sökmek istiyor.'",
							"choices": [
								{
									"text": "Ray hattında zaptiye devriyesi çıkarın; civar köylere de su vagonuyla günlük içme suyu gönderelim.",
									"water": 10, "food": 12, "order": 16,
									"reply": "Civar köyler de suya kavuşunca hat tamamen güvende kaldı!"
								},
								{
									"text": "Kazan basıncını sonuna kadar açıp nöbetçileri çekin!",
									"water": -22, "food": -10, "order": -16,
									"reply": "Aşırı basınçtan ana su borusu patladı!"
								}
							]
						},
						{
							"type": "object",
							"target": "water_basin",
							"hud_hint": "Kuzeydeki İstasyon Ana İsale Vanası'nı açarak suyu tarım arazilerine bağla [E]!",
							"action_title": "1877 Demiryolu ve Buharlı Su Hattı Bölgeyi Kurtardı!",
							"action_desc": "Derin kuyu teknolojisi ve telgraf-demiryolu iaşe ağı küresel felaketi yendi!",
							"water": 22, "food": 20, "order": 18
						}
					]
				}
			]
		},

		# =====================================================================
		# 4. ÇAĞ: GÜNÜMÜZ VE YAKIN GELECEK (1930 - 2026+)
		# =====================================================================
		{
			"id": "era_4_modern",
			"number": "IV. ÇAĞ",
			"title": "GÜNÜMÜZ: ANTROPOSEN İKLİM KRİZİ VE SIFIR GÜNÜ",
			"dates": "1930 – GÜNÜMÜZ (2026+)",
			"banner": "res://assets/textures/ui/era_4_modern.png",
			"duration": 175.0,
			"drain_rates": {"water": 0.58, "food": 0.50, "order": 0.38},
			"sky_top": Color(0.36, 0.34, 0.28),
			"sky_horizon": Color(0.76, 0.60, 0.42),
			"sun_color": Color(1.0, 0.88, 0.72),
			"historical_context": "Cape Town 'Sıfır Günü' (Day Zero) krizinden Anadolu'daki obruklara uzanan küresel ısınma çağı. Baraj kontrol merkezleri, jeodezik biyo-seralı onarıcı tarım çiftlikleri ve kıyı güneş enerjili deniz suyu arıtma (desalinasyon) tesisleri insanlığın son savunma hatlarıdır.",
			"collapse_chronicle": "Barajlar 'Sıfır Günü' eşiğinin altına indi, obruklar büyüdü ve su şebekesi tamamen kesildi. Modern yerleşiminiz iklim göçüyle terk edilerek tarihten silindi.",
			"victory_chronicle": "TEBRİKLER! İlk Çağ'dan Günümüze tüm küresel kuraklıkları bilim, adalet, toplumsal dayanışma ve sürdürülebilir su yönetimiyle aşarak medeniyeti geleceğe taşıdınız!",
			"npcs": {
				"npc_farmer": {
					"name": "Çiftçi İsmail Dayı",
					"role_title": "Toplumsal Meydan • Tarım Kooperatifi Temsilcisi",
					"costume_style": "modern_farmer",
					"pos": Vector3(6.8, 0.0, -2.2)
				},
				"npc_priest": {
					"name": "Prof. Dr. Leyla Erdem",
					"role_title": "Toplumsal Meydan • Su Etiği ve STK Başkanı",
					"costume_style": "modern_priest",
					"pos": Vector3(13.4, 0.0, -4.8)
				},
				"npc_warrior": {
					"name": "Afet Şefi Bora",
					"role_title": "Toplumsal Meydan • Su Güvenliği Uzmanı",
					"costume_style": "modern_warrior",
					"pos": Vector3(9.6, 0.0, 4.4)
				}
			},
			"characters": [
				{
					"id": "climate_director",
					"name": "Havza Yöneticisi Dr. Deniz",
					"role_badge": "GÜNÜMÜZ • BARAJ VE SIFIR GÜNÜ KOORDİNATÖRÜ",
					"portrait": "res://assets/textures/portraits/char_4_climate_director.png",
					"costume_style": "climate_director",
					"speed": 7.6,
					"bio": "Güneş çatılı Havza Eko-Konutu'nda kalır; Dev Baraj Kontrol Merkezi ve Gri Su Arıtma İstasyonu'nda çalışır, Kent İklim Konseyi Meydanı'nda toplumu koordine eder.",
					"specialty": "Baraj Kontrol Merkezi & Kentsel Gri Su Geri Kazanımı",
					"start_stats": {"water": 68, "food": 68, "order": 72},
					"world_profile": {
						"theme_id": "modern_dam",
						"home_title": "Yağmur Hasatlı Havza Eko-Konutu",
						"work_title": "Baraj Kontrol Merkezi ve Gri Su İstasyonu",
						"social_title": "Kent İklim ve Su Konseyi Meydanı",
						"basin_title": "Merkez Baraj İsale Rezervuarı",
						"work_struct_type": "modern_dam_control",
						"ground_tint": Color(0.56, 0.56, 0.54),
						"sky_top": Color(0.20, 0.42, 0.64),
						"sky_horizon": Color(0.72, 0.72, 0.68)
					},
					"quests": [
						{
							"type": "npc",
							"target": "npc_farmer",
							"hud_hint": "Doğudaki Kent Su Konseyi Meydanı'nda Çiftçi İsmail ile vahşi sulamayı bırakıp akıllı damla sulamaya geç.",
							"prompt": "Çiftçi İsmail: 'Dr. Deniz! Yeraltı suyu çekildi, ovada yeni obruk oluştu ama damla sulama kuracak bütçemiz yok.'",
							"choices": [
								{
									"text": "Havza bütçesinden %100 hibe damla sulama ve nem sensörü veriyoruz; vahşi salma sulama tamamen son bulacak!",
									"water": 18, "food": 16, "order": 12,
									"reply": "Tarımsal su tüketimi %50 düştü, obruk oluşumu frenlendi!"
								},
								{
									"text": "Daha derin kaçak kuyular açmaya devam edin.",
									"water": -22, "food": 4, "order": -16,
									"reply": "Akifer çöktü, tarım alanı zarar gördü!"
								}
							]
						},
						{
							"type": "object",
							"target": "work_site",
							"hud_hint": "Batıdaki Çalışma Alanı'na (Baraj Kontrol Merkezi & Gri Su İstasyonu) git ve akıllı valfleri devreye al [E].",
							"action_title": "Baraj Akıllı Şebeke ve Gri Su Sistemi Aktif!",
							"action_desc": "Şehir borularındaki %35 kayıp-kaçağı sensörlü valflerle durdurdun ve arıtılmış gri suyu tarıma bağladın.",
							"water": 24, "food": 10, "order": 10
						},
						{
							"type": "npc",
							"target": "npc_priest",
							"hud_hint": "Kent Konseyi Meydanı'nda Prof. Dr. Leyla Erdem ile adil su tarifesi ve çatı yağmur hasadı başlat.",
							"prompt": "Prof. Leyla Erdem: 'Dr. Deniz, mahallelerde sular kesilirken lüks sitelerin çim ve havuz sulaması büyük tepki çekiyor!'",
							"choices": [
								{
									"text": "Temel insani su hakkı korunacak; lüks havuz/çim sulaması yasaklanıp tüm binalarda yağmur hasadı zorunlu olacak!",
									"water": 16, "food": 8, "order": 20,
									"reply": "Halk Sıfır Günü tasarruf seferberliğini gönülden sahiplendi!"
								},
								{
									"text": "Suyu en yüksek fiyata çıkaralım, parası olan kullansın.",
									"water": 6, "food": -10, "order": -28,
									"reply": "Meydanda büyük protestolar başladı!"
								}
							]
						},
						{
							"type": "npc",
							"target": "npc_warrior",
							"hud_hint": "Afet Şefi Bora ile kaçak sanayi atıklarını mühürleyip temiz baraj kolunu koru.",
							"prompt": "Afet Şefi Bora: 'Başkanım, iki fabrika arıtmasız atık suyu son temiz baraj kolumuza bırakıyor!'",
							"choices": [
								{
									"text": "Derhal mühürleyin ve kapalı devre sıfır-atık su arıtma zorunluluğu getirin!",
									"water": 16, "food": 10, "order": 16,
									"reply": "Baraj havzası kirlilikten tamamen kurtarıldı!"
								},
								{
									"text": "Göz yumalım.",
									"water": -26, "food": -14, "order": -18,
									"reply": "İçme suyu rezervi kirlendi!"
								}
							]
						},
						{
							"type": "object",
							"target": "water_basin",
							"hud_hint": "Kuzeydeki Merkez Baraj Rezervuarı'nda Sıfır Günü kalkanını tamamla ve vanaları aç [E]!",
							"action_title": "SIFIR GÜNÜ ÖNLENDİ! Sürdürülebilir Su Kenti Kuruldu!",
							"action_desc": "Baraj güvenli kota yükseldi, yeşil kuşak yeniden canlandı!",
							"water": 25, "food": 22, "order": 20
						}
					]
				},
				{
					"id": "agro_engineer",
					"name": "Onarıcı Tarım Mühendisi Toprak",
					"role_badge": "GÜNÜMÜZ • BİYO-SERA VE OBRUK ÖNLEME UZMANI",
					"portrait": "res://assets/textures/portraits/char_4_agro_engineer.png",
					"costume_style": "agro_engineer",
					"speed": 7.7,
					"bio": "Ahşap-Güneş Enerjili Çiftlik Evi'nde yaşar; Jeodezik Biyo-Seralar, Damla Sulama Tarlaları ve Obruk Gözlem Sahası'nda çalışır, Kooperatif Meydanı'nda üreticilerle buluşur.",
					"specialty": "Biyo-Sera & Toprak Altı Damla Sulama",
					"start_stats": {"water": 66, "food": 76, "order": 66},
					"world_profile": {
						"theme_id": "regenerative_biofarm",
						"home_title": "Ahşap-Solar Onarıcı Çiftlik Konutu",
						"work_title": "Jeodezik Biyo-Sera ve Damla Sulama Çiftliği",
						"social_title": "Üretici Kooperatifi ve Tohum Takas Meydanı",
						"basin_title": "Kooperatif Yağmur Göleti ve Damla Sulama Vanası",
						"work_struct_type": "biofarm_greenhouse",
						"ground_tint": Color(0.60, 0.54, 0.38),
						"sky_top": Color(0.24, 0.48, 0.44),
						"sky_horizon": Color(0.78, 0.74, 0.54)
					},
					"quests": [
						{
							"type": "npc",
							"target": "npc_farmer",
							"hud_hint": "Doğudaki Kooperatif Meydanı'nda Çiftçi İsmail ile su yutan ürünler yerine mercimek ve nohut dönüşümü başlat.",
							"prompt": "Çiftçi İsmail: 'Mühendis Toprak! Yarı-çöl ovada aşırı su isteyen mısır ektik, toprak tuzlandı ve obruklar oluştu!'",
							"choices": [
								{
									"text": "Alım garantili kurakçıl ürün desteğini başlatıyoruz: Az su isteyen mercimek, nohut ve ata buğdayına geçip anız yakmayı bırakalım!",
									"water": 16, "food": 22, "order": 12,
									"reply": "Toprağın organik örtüsü korundu, su ihtiyacı %60 düştü!"
								},
								{
									"text": "Kimyasal gübreyle yeraltı suyunu sonuna kadar çekin!",
									"water": -24, "food": -10, "order": -16,
									"reply": "Toprak tamamen çoraklaştı!"
								}
							]
						},
						{
							"type": "object",
							"target": "work_site",
							"hud_hint": "Batıdaki Çalışma Alanı'na (Jeodezik Biyo-Sera & Damla Sulama İstasyonu) git ve sensörlü otomasyonu kur [E].",
							"action_title": "Jeodezik Biyo-Sera ve Toprak Altı Damla Sulama Aktif!",
							"action_desc": "Suyu doğrudan bitki köküne buharlaşmasız veren kapalı devre biyo-sera ve damla hatları çalışıyor!",
							"water": 22, "food": 18, "order": 8
						},
						{
							"type": "npc",
							"target": "npc_priest",
							"hud_hint": "Kooperatif Meydanı'nda Prof. Dr. Leyla Erdem ile tohum kütüphanesi ve kompost seferberliği kur.",
							"prompt": "Prof. Leyla Erdem: 'Gıda fiyatları kuraklık nedeniyle artıyor. Kent halkı ve üreticiyi meydanda nasıl birleştirelim?'",
							"choices": [
								{
									"text": "Aracısız üretici kooperatifi ve kurakçıl tohum kütüphanesi kuralım; organik kompostla toprağın su tutma gücünü artıralım.",
									"water": 12, "food": 18, "order": 18,
									"reply": "Uygun fiyatlı ve dirençli gıda ağı tüm kente yayıldı!"
								},
								{
									"text": "Yerel üretimi bırakıp her şeyi ithal edelim.",
									"water": 0, "food": -20, "order": -18,
									"reply": "Küresel kuraklıkta tedarik zinciri koptu!"
								}
							]
						},
						{
							"type": "npc",
							"target": "npc_warrior",
							"hud_hint": "Afet Şefi Bora ile obruk risk kuşağını güvenlik altına alıp kaçak sondajları kapat.",
							"prompt": "Afet Şefi Bora: 'Ovada binlerce ruhsatsız kuyu var ve yeni yeraltı çöküntü boşlukları tespit ettik!'",
							"choices": [
								{
									"text": "Yer radarıyla obruk kuşağını güvenlik çemberine alın; kaçak kuyuları kapatıp çiftçiyi ortak damla şebekesine bağlayın!",
									"water": 16, "food": 10, "order": 16,
									"reply": "Yeraltı akifer seviyesi ilk kez yükselmeye başladı!"
								},
								{
									"text": "Denetimi iptal edin.",
									"water": -22, "food": -14, "order": -20,
									"reply": "Obruk çökmesi yolları tahrip etti!"
								}
							]
						},
						{
							"type": "object",
							"target": "water_basin",
							"hud_hint": "Kuzeydeki Kooperatif Yağmur Göleti Vanası'nı açarak tüm onarıcı tarım kuşağını yeşert [E]!",
							"action_title": "Onarıcı Tarım Devrimi Çölleşmeyi Durdurdu!",
							"action_desc": "Çatlamış topraklar yeniden su tutan yemyeşil bir ekosisteme dönüştü!",
							"water": 22, "food": 25, "order": 18
						}
					]
				},
				{
					"id": "desalination_specialist",
					"name": "Arıtma Uzmanı Müh. Suat",
					"role_badge": "GÜNÜMÜZ • KIYI GÜNEŞ ENERJİLİ DESALİNASYON UZMANI",
					"portrait": "res://assets/textures/portraits/char_4_desalination_specialist.png",
					"costume_style": "desalination_specialist",
					"speed": 7.5,
					"bio": "Kıyı Modüler Mühendis Lojmanı'nda kalır; Deniz Kıyısı Güneş Enerjili Ters Ozmoz Desalinasyon Tesisi'nde çalışır, Bilim ve Sivil Savunma Meydanı'nda su dağıtımını yönetir.",
					"specialty": "Kıyı Desalinasyon Tesisi & Sıfır-Atık Tuz Geri Kazanımı",
					"start_stats": {"water": 76, "food": 64, "order": 68},
					"world_profile": {
						"theme_id": "coastal_desalination",
						"home_title": "Kıyı Modüler Mühendis Eko-Lojmanı",
						"work_title": "Güneş Enerjili Deniz Suyu Desalinasyon Tesisi",
						"social_title": "Temiz Su Bilim ve Sivil Savunma Meydanı",
						"basin_title": "Kıyı Tatlı Su İsale Rezervuarı",
						"work_struct_type": "modern_desal_plant",
						"ground_tint": Color(0.62, 0.64, 0.62),
						"sky_top": Color(0.14, 0.44, 0.72),
						"sky_horizon": Color(0.68, 0.78, 0.84)
					},
					"quests": [
						{
							"type": "npc",
							"target": "npc_farmer",
							"hud_hint": "Doğudaki Bilim Meydanı'nda Çiftçi İsmail ile arıtılmış deniz suyunun tarımsal mineral dengesini ayarla.",
							"prompt": "Çiftçi İsmail: 'Mühendis Suat! Denizden arıttığınız suyun bor oranı yüksek kalırsa narenciye bahçelerimiz kurur!'",
							"choices": [
								{
									"text": "Tesisimize ikinci kademe bor filtresi ve kalsiyum-magnezyum mineral ünitesi ekleyip tam tarım kalitesinde su vereceğiz!",
									"water": 18, "food": 16, "order": 10,
									"reply": "Arıtılmış suyun mineral dengesi mükemmel ayarlandı!"
								},
								{
									"text": "Yarı tuzlu suyu olduğu gibi tarlalara basın.",
									"water": 4, "food": -24, "order": -16,
									"reply": "Tuzlu su toprakları çoraklaştırdı!"
								}
							]
						},
						{
							"type": "object",
							"target": "work_site",
							"hud_hint": "Batıdaki Çalışma Alanı'na (Kıyı Güneş Enerjili Desalinasyon Tesisi) git ve ters ozmoz membranlarını çalıştır [E].",
							"action_title": "Kıyı Güneş Enerjili Desalinasyon Tesisi Tam Kapasitede!",
							"action_desc": "Deniz almaç borularından çekilen tuzlu su, güneş panelleriyle çalışan membranlardan geçerek tatlı suya dönüştü!",
							"water": 28, "food": 8, "order": 10
						},
						{
							"type": "npc",
							"target": "npc_priest",
							"hud_hint": "Meydandaki Prof. Dr. Leyla Erdem ile yoğun tuzlu salamura atığının deniz çayırlarına zarar vermesini önle.",
							"prompt": "Prof. Leyla Erdem: 'Suat Bey, tesisten çıkan yoğun tuzlu salamura kıyıya dökülürse deniz ekosistemi yok olur!'",
							"choices": [
								{
									"text": "Sıfır sıvı deşarj sistemine geçiyoruz Hocam! Yoğun tuzdan sanayi tuzu ve magnezyum üretip denizi %100 koruyacağız.",
									"water": 14, "food": 14, "order": 20,
									"reply": "Hem temiz su üretildi hem kıyı ekosistemi korundu!"
								},
								{
									"text": "Tuzlu atığı doğrudan sığ koya boşaltın.",
									"water": 6, "food": -18, "order": -22,
									"reply": "Kıyı balıkçılığı çöktü!"
								}
							]
						},
						{
							"type": "npc",
							"target": "npc_warrior",
							"hud_hint": "Afet Şefi Bora ile aşırı sıcak dalgasında güneş panellerini ve hastane su hattını koru.",
							"prompt": "Afet Şefi Bora: '48 derecelik sıcak dalgası ve toz fırtınası geliyor! Paneller tozlanabilir ve pompa merkezi ısınabilir.'",
							"choices": [
								{
									"text": "Otomatik kuru fırça temizleyicileri ve deniz suyu soğutmalı eşanjörü devreye alın; acil hastane su hattını yedekleyin!",
									"water": 16, "food": 10, "order": 16,
									"reply": "Fırtınada bile tesis kesintisiz temiz su üretti!"
								},
								{
									"text": "Bakım ekiplerini geri çekin.",
									"water": -24, "food": -8, "order": -18,
									"reply": "Pompa merkezi aşırı ısınmadan durdu!"
								}
							]
						},
						{
							"type": "object",
							"target": "water_basin",
							"hud_hint": "Kuzeydeki Kıyı Tatlı Su Rezervuarı'nı açarak temiz suyu tüm kente ve bahçelere ulaştır [E]!",
							"action_title": "Güneş ve Deniz Suyu Teknolojisi Geleceği Kurtardı!",
							"action_desc": "Sıfır karbonlu tatlı su üretimi sayesinde kuraklık tarihe karıştı!",
							"water": 26, "food": 20, "order": 20
						}
					]
				}
			]
		}
	]
