extends Node2D



var vivo = true
func _ready():
	# 1. Buscamos las puertas dentro de cada sala.
	# IMPORTANTE: Asegúrate de que los nombres "Sala_1_MVP", "Door", etc.
	# coinciden exactamente con lo que tienes en tu árbol de nodos a la izquierda.
	GestorMúsica.poner_musica_juego()
	# La ruta es: $NombreDeLaSala / NombreDelNodoPuerta
	var puerta_sala_1 = $Sala_1_MVP/Door
	var puerta_sala_2 = $Sala_2_MVP/Door2
	
	# 2. Las conectamos entre sí
	if puerta_sala_1 and puerta_sala_2:
		puerta_sala_1.puerta_destino = puerta_sala_2
		puerta_sala_2.puerta_destino = puerta_sala_1
		print("¡Puertas conectadas con éxito por código!")
	else:
		print("ERROR: No se encuentran las puertas. Revisa los nombres de los nodos en el script.")
	
func _process(delta):
	if VariablesGlobales.PlayerAlive ==false:
		pantallamuerte()
	if VariablesGlobales.Boss_muerto == true:
		pantallaniveles()
func pantallamuerte():
	
	await get_tree().create_timer(2.0).timeout
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	
	get_tree().change_scene_to_file("res://Escenas/PantallaDerrota.tscn")
	
func pantallaniveles():
	await get_tree().create_timer(2.0).timeout
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	
	get_tree().change_scene_to_file("res://Escenas/SubirNivel.tscn")
	
