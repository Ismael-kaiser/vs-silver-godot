extends "res://engine/menus/freeplay_menu.gd"
## Lista de canciones provisional: solo se asegura de que suene la musica de menu del mod.


func _ready() -> void:
	super()
	if not MenuSounds.music.playing:
		MenuSounds.music.play()
