extends Node
## Pipes: the engine's central signal channel.
##
## Every gameplay system announces what happens here, and whoever cares connects here, instead of each
## system looking the others up (Game.instance, groups, node paths). A system can then be moved, replaced
## or missing without breaking the rest: the camera can live in another viewport, a mod can swap the HUD,
## a script can listen to notes without knowing which node owns them.
##
## The signals are forwarded synchronously from their owners, in the same order as before, so timing and
## feel do not change. Connections to methods of freed nodes are dropped by Godot; connections left by a
## previous song are pruned when the next one attaches.

# --- Song lifecycle (from Game) ---
signal chart_loaded(chart: Chart)
signal hud_setup
signal ready_post
signal song_start
signal song_finished
signal back_to_menus
signal scroll_speed_changed(value: float)
signal botplay_changed(botplay: bool)

# --- Notes (from every StrumlineManager, with its key: &"player", &"opponent", ...) ---
signal note_prepare(note: NoteData, strumline: StringName)
signal note_hit(note: NoteData, strumline: StringName)
signal note_missed(note: NoteData, strumline: StringName)

# --- Chart events (from EventManager) ---
signal event_prepare(event: EventData)
signal event_hit(event: EventData)

# --- Score (from RatingManager) ---
signal rating_applied(rating: Rating, note: NoteData, health_mult: float)
signal score_changed
signal died

# --- Camera and screens ---
## The gameplay camera exists (or was moved and re-entered the tree).
signal camera_ready(camera: Camera2D)
## The current scene changed (menu, loading screen, song, game over...).
signal scene_changed(scene: Node)

const _GAMEPLAY: Array[StringName] = [
	&"chart_loaded", &"hud_setup", &"ready_post", &"song_start", &"song_finished", &"back_to_menus",
	&"scroll_speed_changed", &"botplay_changed", &"note_prepare", &"note_hit", &"note_missed",
	&"event_prepare", &"event_hit", &"rating_applied", &"score_changed", &"died", &"camera_ready",
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SceneManager.scene_changed.connect(func() -> void:
		scene_changed.emit(SceneManager.current_scene))


## Called by Game when a song scene starts: forwards its signals and those of its strumlines.
func attach_game(game: Game) -> void:
	_prune()
	game.chart_loaded.connect(chart_loaded.emit)
	game.hud_setup.connect(hud_setup.emit)
	game.ready_post.connect(ready_post.emit)
	game.song_start.connect(song_start.emit)
	game.song_finished.connect(song_finished.emit)
	game.back_to_menus.connect(back_to_menus.emit)
	game.scroll_speed_changed.connect(scroll_speed_changed.emit)
	game.botplay_changed.connect(botplay_changed.emit)


## Called by Game once the characters are wired to their strumlines, so listeners on the channel hear each
## note after the character that sings it (the order scripts always had).
func attach_notes(game: Game) -> void:
	for key: StringName in game.strumlines:
		var manager: StrumlineManager = game.strumlines[key]
		if not is_instance_valid(manager):
			continue
		manager.note_prepare.connect(note_prepare.emit.bind(key))
		manager.note_hit.connect(note_hit.emit.bind(key))
		manager.note_missed.connect(note_missed.emit.bind(key))


func attach_events(manager: EventManager) -> void:
	manager.event_prepare.connect(event_prepare.emit)
	manager.event_hit.connect(event_hit.emit)


func attach_ratings(manager: RatingManager) -> void:
	manager.applied_rating.connect(rating_applied.emit)
	manager.changed.connect(score_changed.emit)
	manager.died.connect(died.emit)


## Drops what a previous song left connected: nodes already out of the tree (waiting to be freed).
func _prune() -> void:
	for nombre: StringName in _GAMEPLAY:
		for conexion: Dictionary in get_signal_connection_list(nombre):
			var destino: Callable = conexion["callable"]
			var objeto := destino.get_object()
			if not is_instance_valid(objeto) or (objeto is Node and not (objeto as Node).is_inside_tree()):
				disconnect(nombre, destino)
