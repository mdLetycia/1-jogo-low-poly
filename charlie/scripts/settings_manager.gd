
extends Node

const CONFIG_PATH = "user://settings.cfg"
const TRANSLATION_PATH = "res://translations/game_translations.csv"

var config = ConfigFile.new()

var resolution: int = 2
var display_mode: int = 0
var vsync_enabled: bool = true

var master_volume: float = 80.0
var music_volume: float = 80.0
var sfx_volume: float = 80.0

var language: String = "pt_BR"


# ==========================================
# INICIALIZAÇÃO
# ==========================================

func _ready():

	load_translations()
	load_settings()
	apply_settings()


# ==========================================
# CARREGAR TRADUÇÕES
# ==========================================

func load_translations():

	if not FileAccess.file_exists(TRANSLATION_PATH):
		push_error("CSV de tradução não encontrado: " + TRANSLATION_PATH)
		return

	var file = FileAccess.open(
		TRANSLATION_PATH,
		FileAccess.READ
	)

	if file == null:
		push_error("Erro ao abrir arquivo CSV.")
		return

	var headers = file.get_csv_line()

	if headers.size() < 4:
		push_error("Cabeçalho CSV inválido.")
		file.close()
		return

	var translations = {}

	for i in range(1, headers.size()):

		var locale_code = headers[i].strip_edges()

		var translation = Translation.new()
		translation.locale = locale_code

		translations[locale_code] = translation

	while not file.eof_reached():

		var row = file.get_csv_line()

		if row.size() < headers.size():
			continue

		var key = row[0].strip_edges()

		if key.is_empty():
			continue

		for i in range(1, headers.size()):

			var locale_code = headers[i].strip_edges()

			if translations.has(locale_code):

				translations[locale_code].add_message(
					key,
					row[i]
				)

	file.close()

	for locale_code in translations:

		TranslationServer.add_translation(
			translations[locale_code]
		)

	print("Traduções carregadas com sucesso!")


# ==========================================
# CARREGAR CONFIGURAÇÕES
# ==========================================

func load_settings():

	var error = config.load(CONFIG_PATH)

	if error != OK:

		print("Usando configurações padrão.")

		save_settings()
		return

	resolution = int(
		config.get_value("screen", "resolution", 2)
	)

	display_mode = int(
		config.get_value("screen", "display_mode", 0)
	)

	vsync_enabled = bool(
		config.get_value("screen", "vsync", true)
	)

	master_volume = float(
		config.get_value("audio", "master", 80.0)
	)

	music_volume = float(
		config.get_value("audio", "music", 80.0)
	)

	sfx_volume = float(
		config.get_value("audio", "sfx", 80.0)
	)

	language = str(
		config.get_value("general", "language", "pt_BR")
	)

	resolution = clampi(resolution, 0, 2)
	display_mode = clampi(display_mode, 0, 2)

	master_volume = clampf(master_volume, 0.0, 100.0)
	music_volume = clampf(music_volume, 0.0, 100.0)
	sfx_volume = clampf(sfx_volume, 0.0, 100.0)

	if language not in ["pt_BR", "en", "es"]:
		language = "pt_BR"


# ==========================================
# SALVAR CONFIGURAÇÕES
# ==========================================

func save_settings():

	config.set_value("screen", "resolution", resolution)
	config.set_value("screen", "display_mode", display_mode)
	config.set_value("screen", "vsync", vsync_enabled)

	config.set_value("audio", "master", master_volume)
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sfx", sfx_volume)

	config.set_value("general", "language", language)

	var error = config.save(CONFIG_PATH)

	if error != OK:
		push_error("Erro ao salvar configurações: " + str(error))


# ==========================================
# APLICAR CONFIGURAÇÕES
# ==========================================

func apply_settings():

	# Idioma
	TranslationServer.set_locale(language)

	# Resolução
	var sizes = [
		Vector2i(1280, 720),
		Vector2i(1600, 900),
		Vector2i(1920, 1080)
	]

	DisplayServer.window_set_flag(
		DisplayServer.WINDOW_FLAG_BORDERLESS,
		display_mode == 2
	)

	match display_mode:

		0:
			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_WINDOWED
			)

			DisplayServer.window_set_size(
				sizes[resolution]
			)

		1:
			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_FULLSCREEN
			)

		2:
			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_WINDOWED
			)

			DisplayServer.window_set_size(
				sizes[resolution]
			)

	# V-Sync
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED
		if vsync_enabled
		else DisplayServer.VSYNC_DISABLED
	)

	# Áudio
	set_bus_volume("Master", master_volume)
	set_bus_volume("Music", music_volume)
	set_bus_volume("SFX", sfx_volume)


# ==========================================
# ÁUDIO
# ==========================================

func set_bus_volume(bus_name: String, value: float):

	var bus_index = AudioServer.get_bus_index(bus_name)

	if bus_index == -1:
		return

	var db = (
		linear_to_db(value / 100.0)
		if value > 0
		else -80.0
	)

	AudioServer.set_bus_volume_db(bus_index, db)


# ==========================================
# RESOLUÇÃO
# ==========================================

func update_resolution(value: int):

	resolution = clampi(value, 0, 2)

	apply_settings()
	save_settings()


# ==========================================
# MODO DE EXIBIÇÃO
# ==========================================

func update_display_mode(value: int):

	display_mode = clampi(value, 0, 2)

	apply_settings()
	save_settings()


# ==========================================
# VSYNC
# ==========================================

func update_vsync(value: bool):

	vsync_enabled = value

	apply_settings()
	save_settings()


# ==========================================
# VOLUME
# ==========================================

func update_master_volume(value: float):

	master_volume = clampf(value, 0.0, 100.0)

	set_bus_volume("Master", master_volume)
	save_settings()


func update_music_volume(value: float):

	music_volume = clampf(value, 0.0, 100.0)

	set_bus_volume("Music", music_volume)
	save_settings()


func update_sfx_volume(value: float):

	sfx_volume = clampf(value, 0.0, 100.0)

	set_bus_volume("SFX", sfx_volume)
	save_settings()


# ==========================================
# IDIOMA
# ==========================================

func update_language(value: String):

	if value not in ["pt_BR", "en", "es"]:
		return

	language = value

	TranslationServer.set_locale(language)

	save_settings()

	print("Idioma alterado: ", language)
