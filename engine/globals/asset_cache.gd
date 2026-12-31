extends Node
## AssetCache: keeps what a song loaded alive between scenes, so the next load does not read it from disk
## again. Godot only keeps a resource in memory while something references it; when a song scene is freed,
## its stage, characters, textures and shaders are freed too, and loading the next song (or the same one)
## starts from zero. Holding the last bundles here makes shared assets come back instantly.
##
## Bundles are kept by key (usually the song) in least-recently-used order. On phones only one is kept,
## and everything but the newest is dropped if the system warns that memory is low.

## How many bundles stay in memory.
var capacity: int = 2

var _bundles: Dictionary = {}
var _order: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Global.is_mobile:
		capacity = 1


## Keeps these resources alive under this key and drops the oldest bundles beyond the capacity.
## Call it when the new bundle is fully loaded: until then the previous ones are still held, so anything
## both share is found in memory.
func hold(key: String, resources: Array) -> void:
	_bundles[key] = resources.duplicate()
	_order.erase(key)
	_order.push_back(key)
	while _order.size() > maxi(1, capacity):
		_bundles.erase(_order.pop_front())


func has(key: String) -> bool:
	return _bundles.has(key)


func clear() -> void:
	_bundles.clear()
	_order.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_OS_MEMORY_WARNING:
		while _order.size() > 1:
			_bundles.erase(_order.pop_front())
