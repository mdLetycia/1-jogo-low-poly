extends Node
# Autoload: Projeto > Configurações do Projeto > Autoload
# Caminho: res://settings_manager.gd | Nome: SettingsManager

signal language_changed

const CONFIG_PATH = "user://settings.cfg"

# Ordem das traduções em TRANSLATIONS: [pt_BR, en, es]
const SUPPORTED_LANGUAGES = ["pt_BR", "en", "es"]

const TRANSLATIONS = {
	"GAME_SUBTITLE": ["SURVIVAL HORROR", "SURVIVAL HORROR", "SURVIVAL HORROR"],
	"GAME_TITLE": ["THE LAST NIGHT", "THE LAST NIGHT", "THE LAST NIGHT"],
	"NEW_GAME": ["NOVO JOGO", "NEW GAME", "NUEVA PARTIDA"],
	"CONTINUE": ["CONTINUAR", "CONTINUE", "CONTINUAR"],
	"OPTIONS": ["OPÇÕES", "OPTIONS", "OPCIONES"],
	"QUIT": ["SAIR", "QUIT", "SALIR"],
	"FOOTER": [
		"© 2026 - TODOS OS DIREITOS RESERVADOS",
		"© 2026 - ALL RIGHTS RESERVED",
		"© 2026 - TODOS LOS DERECHOS RESERVADOS"
	],
	"SETTINGS": ["CONFIGURAÇÕES", "SETTINGS", "CONFIGURACIÓN"],
	"SCREEN": ["TELA", "DISPLAY", "PANTALLA"],
	"AUDIO": ["ÁUDIO", "AUDIO", "AUDIO"],
	"LANGUAGE": ["IDIOMA", "LANGUAGE", "IDIOMA"],
	"BACK": ["VOLTAR", "BACK", "VOLVER"],
	"SCREEN_SETTINGS": ["CONFIGURAÇÕES DE TELA", "DISPLAY SETTINGS", "CONFIGURACIÓN DE PANTALLA"],
	"RESOLUTION": ["RESOLUÇÃO", "RESOLUTION", "RESOLUCIÓN"],
	"DISPLAY_MODE": ["MODO DE EXIBIÇÃO", "DISPLAY MODE", "MODO DE PANTALLA"],
	"WINDOW": ["JANELA", "WINDOW", "VENTANA"],
	"FULLSCREEN": ["TELA CHEIA", "FULLSCREEN", "PANTALLA COMPLETA"],
	"BORDERLESS": ["JANELA SEM BORDAS", "BORDERLESS WINDOW", "VENTANA SIN BORDES"],
	"VSYNC": ["SINCRONIZAÇÃO VERTICAL", "VERTICAL SYNC", "SINCRONIZACIÓN VERTICAL"],
	"ENABLE_VSYNC": ["Ativar V-Sync", "Enable V-Sync", "Activar V-Sync"],
	"AUDIO_SETTINGS": ["CONFIGURAÇÕES DE ÁUDIO", "AUDIO SETTINGS", "CONFIGURACIÓN DE AUDIO"],
	"MASTER_VOLUME": ["VOLUME GERAL", "MASTER VOLUME", "VOLUMEN GENERAL"],
	"MUSIC": ["MÚSICA", "MUSIC", "MÚSICA"],
	"SFX": ["EFEITOS SONOROS", "SOUND EFFECTS", "EFECTOS DE SONIDO"],
	"GAME_LANGUAGE": ["IDIOMA DO JOGO", "GAME LANGUAGE", "IDIOMA DEL JUEGO"],
	"SELECT_LANGUAGE": ["SELECIONE SEU IDIOMA", "SELECT YOUR LANGUAGE", "SELECCIONE SU IDIOMA"],
	"SELECT_SLOT": ["SELECIONE UM SLOT", "SELECT A SLOT", "SELECCIONE UNA RANURA"],
	"SLOT": ["SLOT", "SLOT", "RANURA"],
	"EMPTY_SLOT": ["VAZIO", "EMPTY", "VACÍO"],
	"OVERWRITE_CONFIRM": [
		"Este slot já tem um jogo salvo.\nDeseja sobrescrever?",
		"This slot already has a saved game.\nOverwrite it?",
		"Esta ranura ya tiene una partida guardada.\n¿Desea sobrescribirla?"
	],
	"YES": ["SIM", "YES", "SÍ"],
	"NO": ["NÃO", "NO", "NO"]
}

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
# TRADUÇÕES (dentro do script, sem CSV)
# ==========================================

func load_translations():

	for i in range(SUPPORTED_LANGUAGES.size()):

		var translation = Translation.new()
		translation.locale = SUPPORTED_LANGUAGES[i]

		for key in TRANSLATIONS:
			translation.add_message(key, TRANSLATIONS[key][i])

		TranslationServer.add_translation(translation)


# ==========================================
# CARREGAR CONFIGURAÇÕES
# ==========================================

func load_settings():

	var error = config.load(CONFIG_PATH)

	if error != OK:
		save_settings()
		return

	resolution = clampi(int(config.get_value("screen", "resolution", 2)), 0, 2)
	display_mode = clampi(int(config.get_value("screen", "display_mode", 0)), 0, 2)
	vsync_enabled = bool(config.get_value("screen", "vsync", true))

	master_volume = clampf(float(config.get_value("audio", "master", 80.0)), 0.0, 100.0)
	music_volume = clampf(float(config.get_value("audio", "music", 80.0)), 0.0, 100.0)
	sfx_volume = clampf(float(config.get_value("audio", "sfx", 80.0)), 0.0, 100.0)

	language = str(config.get_value("general", "language", "pt_BR"))

	if not SUPPORTED_LANGUAGES.has(language):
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

	TranslationServer.set_locale(language)

	apply_display()
	apply_vsync()

	set_bus_volume("Master", master_volume)
	set_bus_volume("Music", music_volume)
	set_bus_volume("SFX", sfx_volume)


func apply_display():

	var sizes = [
		Vector2i(1280, 720),
		Vector2i(1600, 900),
		Vector2i(1920, 1080)
	]

	var target_size: Vector2i = sizes[resolution]

	match display_mode:

		0: # Janela
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(target_size)
			center_window(target_size)

		1: # Tela cheia
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

		2: # Janela sem bordas
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			DisplayServer.window_set_size(target_size)
			center_window(target_size)


func center_window(window_size: Vector2i):

	var screen = DisplayServer.window_get_current_screen()
	var origin = DisplayServer.screen_get_position(screen)
	var screen_size = DisplayServer.screen_get_size(screen)

	DisplayServer.window_set_position(
		origin + (screen_size - window_size) / 2
	)


func apply_vsync():

	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED
		if vsync_enabled
		else DisplayServer.VSYNC_DISABLED
	)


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
# ATUALIZAÇÕES
# ==========================================

func update_resolution(value: int):

	resolution = clampi(value, 0, 2)

	apply_display()
	save_settings()


func update_display_mode(value: int):

	display_mode = clampi(value, 0, 2)

	apply_display()
	save_settings()


func update_vsync(value: bool):

	vsync_enabled = value

	apply_vsync()
	save_settings()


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


func update_language(value: String):

	if not SUPPORTED_LANGUAGES.has(value):
		return

	if value == language:
		return

	language = value

	TranslationServer.set_locale(language)
	save_settings()

	language_changed.emit()
