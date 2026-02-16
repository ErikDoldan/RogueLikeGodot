extends Node

@onready var audio_click = $AudioStreamPlayer2D

# 1. Función para reproducir el sonido (con variación de tono)
func reproducir_click():
	if audio_click.playing:
		audio_click.stop() # Lo cortamos para que suene el nuevo click inmediatamente
	
	audio_click.pitch_scale = randf_range(0.95, 1.05)
	audio_click.play()

# 2. LA FUNCIÓN MÁGICA
# Esta función recibe un nodo (tu escena del menú) y busca TODOS los botones dentro
func conectar_botones_de(escena_padre: Node):
	# Buscamos todos los nodos recursivamente que sean de tipo "Button"
	# (O "TextureButton" si usas esos)
	var todos_los_botones = _buscar_botones_recursivo(escena_padre)
	
	for boton in todos_los_botones:
		# Verificamos si ya está conectado para no repetir
		if not boton.pressed.is_connected(reproducir_click):
			boton.pressed.connect(reproducir_click)

# Función auxiliar para buscar en profundidad
func _buscar_botones_recursivo(nodo: Node) -> Array:
	var lista = []
	
	if nodo is Button or nodo is TextureButton:
		lista.append(nodo)
	
	for hijo in nodo.get_children():
		lista.append_array(_buscar_botones_recursivo(hijo))
		
	return lista
