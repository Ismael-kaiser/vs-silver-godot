extends Node
## Corre una funcion al final de cada cuadro, despues de que los personajes ya cambiaron de pose
## (prioridad de proceso alta), pero antes de que el cuadro se dibuje.

var hace: Callable


func _process(_delta: float) -> void:
	if hace.is_valid():
		hace.call()
	# Tuberia: los demas sistemas que siguen al dibujo exacto se alinean al oir esta senal.
	if is_instance_valid(Conductor.instance):
		SilverCanal.uno().pose_lista.emit(Conductor.instance.time * 1000.0)
