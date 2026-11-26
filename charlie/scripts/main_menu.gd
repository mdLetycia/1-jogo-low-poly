
extends Control

const GAME_TITLE = "GAME_TITLE"

var menu_container: VBoxContainer
var options_container: VBoxContainer
var options_content: VBoxContainer

var current_category = "TELA"


# ==========================================
# INICIALIZAÇÃO
# ==========================================

func _ready():

	SettingsManager.apply_settings()

	set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	create_background()
	create_main_menu()


# ==========================================
# FUNDO
# ==========================================

func create_background():

	var background = ColorRect.new()

	background.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	var shader = Shader.new()

	shader.code = """
    shader_type canvas_item;

    float hash(vec2 p) {
        return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
    }

    void fragment() {

        vec2 uv = UV;

        vec3 base = vec3(0.035, 0.029, 0.025);

        float distance_light = distance(uv, vec2(0.76, 0.35));

        float glow = 1.0 - smoothstep(0.05, 0.75, distance_light);

        float flicker = 0.88 + sin(TIME * 3.0) * 0.04;

        float interval = floor(TIME * 8.0);

        float random_value = hash(vec2(interval, 1.0));

        if (random_value > 0.91) {
            flicker *= 0.30;
        }

        if (random_value < 0.08) {
            flicker *= 0.65;
        }

        vec3 light_color = vec3(0.75, 0.48, 0.20);

        base += light_color * glow * flicker * 0.38;

        float vignette = distance(uv, vec2(0.5, 0.5));

        base += vec3(0.12, 0.015, 0.01) * vignette * 0.18;

        float darkness = smoothstep(0.35, 0.85, vignette);

        base *= 1.0 - darkness * 0.85;

        COLOR = vec4(base, 1.0);
    }
    """

	var material = ShaderMaterial.new()
	material.shader = shader

	background.material = material

	add_child(background)


# ==========================================
# MENU PRINCIPAL
# ==========================================

func create_main_menu():

	menu_container = VBoxContainer.new()

	menu_container.set_anchors_preset(
		Control.PRESET_CENTER_LEFT
	)

	menu_container.position = Vector2(65, -220)
	menu_container.size = Vector2(350, 440)

	menu_container.add_theme_constant_override(
		"separation", 17
	)

	add_child(menu_container)

	var subtitle = Label.new()
	subtitle.text = tr("GAME_SUBTITLE")

	subtitle.add_theme_font_size_override(
		"font_size", 13
	)

	subtitle.add_theme_color_override(
		"font_color", Color("#a18b72")
	)

	menu_container.add_child(subtitle)

	var title = Label.new()
	title.text = tr(GAME_TITLE)

	title.add_theme_font_size_override(
		"font_size", 39
	)

	title.add_theme_color_override(
		"font_color", Color("#d5c5ad")
	)

	menu_container.add_child(title)

	var line = ColorRect.new()
	line.color = Color("#70533e")
	line.custom_minimum_size = Vector2(280, 2)

	menu_container.add_child(line)

	add_space(menu_container, 20)

	create_button("NEW_GAME", _on_new_game)
	create_button("CONTINUE", _on_continue)
	create_button("OPTIONS", _on_options)
	create_button("QUIT", _on_quit)

	add_space(menu_container, 25)

	var footer = Label.new()
	footer.text = tr("FOOTER")

	footer.add_theme_font_size_override(
		"font_size", 10
	)

	footer.add_theme_color_override(
		"font_color", Color("#665b4e")
	)

	menu_container.add_child(footer)


# ==========================================
# BOTÕES
# ==========================================

func create_button(key: String, callback: Callable) -> Button:

	var button = Button.new()

	button.text = tr(key)
	button.custom_minimum_size = Vector2(290, 48)

	button.alignment = HORIZONTAL_ALIGNMENT_LEFT

	button.add_theme_font_size_override("font_size", 18)

	button.add_theme_color_override("font_color", Color("#b6a68e"))
	button.add_theme_color_override("font_hover_color", Color("#f0d9b5"))
	button.add_theme_color_override("font_pressed_color", Color("#a54c39"))

	button.add_theme_stylebox_override(
		"normal", create_button_style("#161511", false)
	)

	button.add_theme_stylebox_override(
		"hover", create_button_style("#30261d", true)
	)

	button.add_theme_stylebox_override(
		"pressed", create_button_style("#0c0b09", true)
	)

	button.pressed.connect(callback)

	menu_container.add_child(button)

	return button


func create_button_style(color: String, highlighted: bool) -> StyleBoxFlat:

	var style = StyleBoxFlat.new()

	style.bg_color = Color(color)
	style.border_width_left = 3

	style.border_color = (
		Color("#a15b3d")
		if highlighted
		else Color("#393027")
	)

	style.content_margin_left = 18
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8

	return style


func add_space(container: VBoxContainer, amount: float):

	var spacer = Control.new()
	spacer.custom_minimum_size.y = amount

	container.add_child(spacer)


# ==========================================
# AÇÕES
# ==========================================

func _on_new_game():

	print("Iniciando novo jogo...")


func _on_continue():

	print("Carregando jogo salvo...")


func _on_options():

	menu_container.hide()
	show_options()


func _on_quit():

	SettingsManager.save_settings()
	get_tree().quit()


# ==========================================
# TELA DE OPÇÕES
# ==========================================

func show_options():

	options_container = VBoxContainer.new()

	options_container.set_anchors_preset(
		Control.PRESET_CENTER_LEFT
	)

	options_container.position = Vector2(65, -230)
	options_container.size = Vector2(700, 460)

	options_container.add_theme_constant_override(
		"separation", 18
	)

	add_child(options_container)

	var title = Label.new()
	title.text = tr("SETTINGS")

	title.add_theme_font_size_override(
		"font_size", 32
	)

	title.add_theme_color_override(
		"font_color", Color("#d5c5ad")
	)

	options_container.add_child(title)

	var line = ColorRect.new()
	line.color = Color("#70533e")
	line.custom_minimum_size = Vector2(650, 2)

	options_container.add_child(line)

	var categories = HBoxContainer.new()

	options_container.add_child(categories)

	var category_data = [
		["TELA", "SCREEN"],
		["ÁUDIO", "AUDIO"],
		["IDIOMA", "LANGUAGE"]
	]

	for data in category_data:

		var category_id = data[0]

		var button = create_options_button(data[1])

		button.custom_minimum_size = Vector2(200, 45)

		button.pressed.connect(
			func():
				current_category = category_id
				update_options_content()
		)

		categories.add_child(button)

	options_content = VBoxContainer.new()

	options_content.custom_minimum_size = Vector2(650, 260)

	options_content.add_theme_constant_override(
		"separation", 14
	)

	options_container.add_child(options_content)

	var back_button = create_options_button("BACK")

	back_button.custom_minimum_size = Vector2(200, 45)

	back_button.pressed.connect(
		func():
			options_container.queue_free()
			options_container = null
			menu_container.show()
	)

	options_container.add_child(back_button)

	update_options_content()


# ==========================================
# ATUALIZAR OPÇÕES
# ==========================================

func update_options_content():

	for child in options_content.get_children():
		child.queue_free()

	match current_category:

		"TELA":
			create_display_options()

		"ÁUDIO":
			create_audio_options()

		"IDIOMA":
			create_language_options()


# ==========================================
# TELA
# ==========================================

func create_display_options():

	add_section_title("SCREEN_SETTINGS")

	add_option_label("RESOLUTION")

	var resolution = OptionButton.new()

	resolution.add_item("1280 x 720")
	resolution.add_item("1600 x 900")
	resolution.add_item("1920 x 1080")

	resolution.select(SettingsManager.resolution)

	resolution.item_selected.connect(
		func(index):
			SettingsManager.update_resolution(index)
	)

	options_content.add_child(resolution)

	add_option_label("DISPLAY_MODE")

	var fullscreen = OptionButton.new()

	fullscreen.add_item(tr("WINDOW"))
	fullscreen.add_item(tr("FULLSCREEN"))
	fullscreen.add_item(tr("BORDERLESS"))

	fullscreen.select(SettingsManager.display_mode)

	fullscreen.item_selected.connect(
		func(index):
			SettingsManager.update_display_mode(index)
	)

	options_content.add_child(fullscreen)

	add_option_label("VSYNC")

	var vsync = CheckButton.new()

	vsync.text = tr("ENABLE_VSYNC")
	vsync.button_pressed = SettingsManager.vsync_enabled

	vsync.toggled.connect(
		func(enabled):
			SettingsManager.update_vsync(enabled)
	)

	options_content.add_child(vsync)


# ==========================================
# ÁUDIO
# ==========================================

func create_audio_options():

	add_section_title("AUDIO_SETTINGS")

	create_volume_slider("MASTER_VOLUME", "master")
	create_volume_slider("MUSIC", "music")
	create_volume_slider("SFX", "sfx")


func create_volume_slider(key: String, bus_name: String):

	add_option_label(key)

	var slider = HSlider.new()

	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1

	match bus_name:

		"master":
			slider.value = SettingsManager.master_volume

		"music":
			slider.value = SettingsManager.music_volume

		"sfx":
			slider.value = SettingsManager.sfx_volume

	slider.custom_minimum_size = Vector2(400, 25)

	slider.value_changed.connect(
		func(value):

			match bus_name:

				"master":
					SettingsManager.update_master_volume(value)

				"music":
					SettingsManager.update_music_volume(value)

				"sfx":
					SettingsManager.update_sfx_volume(value)
	)

	options_content.add_child(slider)


# ==========================================
# IDIOMA
# ==========================================

func create_language_options():

	add_section_title("GAME_LANGUAGE")
	add_option_label("SELECT_LANGUAGE")

	var language = OptionButton.new()

	language.add_item(tr("PORTUGUESE"))
	language.add_item(tr("ENGLISH"))
	language.add_item(tr("SPANISH"))

	var locales = ["pt_BR", "en", "es"]

	var selected_index = locales.find(
		SettingsManager.language
	)

	language.select(
		selected_index if selected_index >= 0 else 0
	)

	language.item_selected.connect(
		func(index):
			change_language(locales[index])
	)

	options_content.add_child(language)


# ==========================================
# TROCAR IDIOMA
# ==========================================

func change_language(new_language: String):

	SettingsManager.update_language(new_language)

	# Atualiza os textos do menu
	menu_container.queue_free()
	options_container.queue_free()

	create_main_menu()

	menu_container.hide()

	show_options()


# ==========================================
# ELEMENTOS VISUAIS
# ==========================================

func add_section_title(key: String):

	var label = Label.new()

	label.text = tr(key)

	label.add_theme_font_size_override(
		"font_size", 21
	)

	label.add_theme_color_override(
		"font_color", Color("#b68b68")
	)

	options_content.add_child(label)


func add_option_label(key: String):

	var label = Label.new()

	label.text = tr(key)

	label.add_theme_font_size_override(
		"font_size", 14
	)

	label.add_theme_color_override(
		"font_color", Color("#b6a68e")
	)

	options_content.add_child(label)


func create_options_button(key: String) -> Button:

	var button = Button.new()

	button.text = tr(key)

	button.add_theme_font_size_override(
		"font_size", 16
	)

	button.add_theme_color_override(
		"font_color", Color("#b6a68e")
	)

	button.add_theme_color_override(
		"font_hover_color", Color("#f0d9b5")
	)

	button.add_theme_stylebox_override(
		"normal", create_button_style("#161511", false)
	)

	button.add_theme_stylebox_override(
		"hover", create_button_style("#30261d", true)
	)

	return button
