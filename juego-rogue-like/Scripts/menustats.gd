extends Control

@onready var label_vida = $VBoxContainer/Vida
@onready var label_fuerza = $VBoxContainer/Fuerza
var cambiando = false
@onready var http_delete = $HTTP_Delete
@onready var musica_iniciar = $AudioStreamPlayer2D
var vida = 0
var fuerza = 0
func _ready():
	GestorMúsica.parar_musica_juego()
	mostrar_stats()
	VariablesGlobales.tiempo = 0
	VariablesGlobales.monedas = 0
	VariablesGlobales.llaves = 0
	
	if VariablesGlobales.inventory != null:
		VariablesGlobales.inventory.clear()
	else:
		VariablesGlobales.inventory = {}
	
	GestorSonidos.conectar_botones_de(self)
	
func mostrar_stats():
	vida = VariablesGlobales.stat_vida_base
	fuerza = VariablesGlobales.stat_fuerza_base
	
	label_vida.text = "Vida: " +        str(vida)
	label_fuerza.text = "Fuerza: " +    str(fuerza)
	
func _on_iniciar_pressed():
	print("Iniciando partida")
	
	VariablesGlobales.stat_vida_actual = vida
	VariablesGlobales.stat_fuerza_actual = fuerza
	GestorMúsica.parar_musica_menu()
	musica_iniciar.play()
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file("res://Escenas/mapa_mvp.tscn")
func _on_borrar_pressed():
	borrar_partida_servidor()
func borrar_partida_servidor():
	var game_id = VariablesGlobales.game_id_seleccionado
	if game_id == null:
		return
	var url = "http://127.0.0.1:8000/game/" + str(int(game_id))
	var headers=["Session:" + VariablesGlobales.session_token]
	http_delete.request(url,headers,HTTPClient.METHOD_DELETE)
	
func on_delete_completed(_result,response_code,_headers,_body):
	print("Cuerpo del error: ", _body.get_string_from_utf8())
	if response_code == 200:
		print("	Partida borrada")
		cambiando = true
		print("cambio pantalla")
		var tween = create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.5)
		await tween.finished
		get_tree().change_scene_to_file("res://Escenas/menupartidas.tscn")
	else: 
		print("Error al borrar: ", response_code)
		
func _on_volver_pressed() -> void:
	cambiando = true
	print("cambio pantalla")
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	
	get_tree().change_scene_to_file("res://Escenas/menupartidas.tscn")
