extends Node
# Autoload: Projeto > Configurações do Projeto > Autoload
# Caminho: res://save_manager.gd | Nome: SaveManager

const SLOT_COUNT = 3
const SAVE_DIR = "user://saves/"

# Slot em uso na partida atual (-1 = nenhum)
var current_slot: int = -1


func _ready():

	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func slot_path(slot: int) -> String:

	return SAVE_DIR + "slot_%d.save" % slot


# Retorna os dados do slot, ou {} se estiver vazio/corrompido
func get_slot_info(slot: int) -> Dictionary:

	if not FileAccess.file_exists(slot_path(slot)):
		return {}

	var file = FileAccess.open(slot_path(slot), FileAccess.READ)

	if file == null:
		return {}

	var parsed = JSON.parse_string(file.get_as_text())
	file.close()

	if parsed is Dictionary:
		return parsed

	return {}


func slot_exists(slot: int) -> bool:

	return not get_slot_info(slot).is_empty()


func has_any_save() -> bool:

	for i in range(SLOT_COUNT):
		if slot_exists(i):
			return true

	return false


func create_new_game(slot: int):

	var data = {
		"version": 1,
		"saved_at": current_time_text(),
		"playtime": 0
	}

	write_slot(slot, data)
	current_slot = slot


func load_slot(slot: int) -> Dictionary:

	var data = get_slot_info(slot)

	if not data.is_empty():
		current_slot = slot

	return data


func write_slot(slot: int, data: Dictionary):

	var file = FileAccess.open(slot_path(slot), FileAccess.WRITE)

	if file == null:
		push_error("Erro ao salvar o slot %d" % slot)
		return

	file.store_string(JSON.stringify(data))
	file.close()


func delete_slot(slot: int):

	if FileAccess.file_exists(slot_path(slot)):
		DirAccess.remove_absolute(slot_path(slot))


func current_time_text() -> String:

	var t = Time.get_datetime_dict_from_system()

	return "%02d/%02d/%d %02d:%02d" % [
		t.day, t.month, t.year, t.hour, t.minute
	]
