extends Node
## Prueba del guardado del motor (la corre herramientas/probar_todo.sh con --guardado). Usa un guardado
## aparte («prueba»), nunca los del jugador: escribe, corta el archivo a la mitad, lo dana, y revisa que
## el motor recupere la copia anterior o caiga a los valores por defecto sin romperse.

func _ready() -> void:
	var ruta := SaveData.get_saves_path(&"prueba")
	var real := ProjectSettings.globalize_path(ruta)
	for cola: String in ["", ".bak", ".tmp", ".broken"]:
		if FileAccess.file_exists(ruta + cola):
			DirAccess.remove_absolute(real + cola)
	var bien := true
	SaveData.set_default_save(&"prueba", {"numero": 5.0, "texto": "hola", "si": true})
	SaveData.load_save(&"prueba")
	SaveData.set_save_value(&"prueba", "numero", 7.0)
	SaveData.set_save_value(&"prueba", "numero", 9.0)
	bien = _revisa("guarda y deja copia anterior", FileAccess.file_exists(ruta) and FileAccess.file_exists(ruta + ".bak")) and bien
	# El juego muere a media escritura: el archivo queda cortado.
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	f.store_string("{\n    \"numero\": 9")
	f.close()
	SaveData.load_save(&"prueba")
	bien = _revisa("archivo cortado: recupera la copia anterior", SaveData.get_save_value(&"prueba", "numero") == 7.0) and bien
	# Un valor del tipo equivocado no entra.
	f = FileAccess.open(ruta, FileAccess.WRITE)
	f.store_string("{\"numero\": \"roto\", \"texto\": \"adios\", \"si\": true}")
	f.close()
	SaveData.load_save(&"prueba")
	bien = _revisa("tipo equivocado: se queda el valor por defecto", SaveData.get_save_value(&"prueba", "numero") == 5.0 and SaveData.get_save_value(&"prueba", "texto") == "adios") and bien
	# Sin nada legible: valores por defecto, sin romperse.
	for cola: String in ["", ".bak"]:
		f = FileAccess.open(ruta + cola, FileAccess.WRITE)
		f.store_string("basura")
		f.close()
	SaveData.load_save(&"prueba")
	bien = _revisa("todo danado: valores por defecto", SaveData.get_save_value(&"prueba", "numero") == 5.0) and bien
	for cola: String in ["", ".bak", ".tmp", ".broken"]:
		if FileAccess.file_exists(ruta + cola):
			DirAccess.remove_absolute(real + cola)
	# La gama: algunos equipos conocidos.
	bien = _revisa("gama: Redmi con Helio G99 (Mali-G57, 8 GB) es media", SilverGama.clasificar(7.4, 8, "Mali-G57 MC2", true) == SilverGama.MEDIA) and bien
	bien = _revisa("gama: telefono de 4 GB es baja", SilverGama.clasificar(3.7, 8, "Mali-G57 MC2", true) == SilverGama.BAJA) and bien
	bien = _revisa("gama: Adreno 610 es baja", SilverGama.clasificar(5.6, 8, "Adreno (TM) 610", true) == SilverGama.BAJA) and bien
	bien = _revisa("gama: Adreno 740 con 12 GB es alta", SilverGama.clasificar(11.2, 8, "Adreno (TM) 740", true) == SilverGama.ALTA) and bien
	bien = _revisa("gama: Mac M1 es alta", SilverGama.clasificar(8.0, 8, "Apple M1", false) == SilverGama.ALTA) and bien
	bien = _revisa("gama: PC con Intel HD es baja", SilverGama.clasificar(8.0, 4, "Intel(R) HD Graphics 4000", false) == SilverGama.BAJA) and bien
	print("GUARDADO " + ("BIEN" if bien else "FALLA"))
	get_tree().quit()


func _revisa(que: String, pasa: bool) -> bool:
	print(("  bien   " if pasa else "  FALLA  ") + que)
	return pasa
