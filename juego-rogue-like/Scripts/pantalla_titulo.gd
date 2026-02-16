extends Control

@onready var boton_avance = $AudioStreamPlayer2D
var cambiando = false
func _ready() -> void:
	get_window().mode = Window.MODE_FULLSCREEN
	GestorMúsica.poner_musica_menu()
func _input(event):
	if not cambiando and (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		
		cambiar_pantalla()
		
		
func cambiar_pantalla():
	cambiando = true
	boton_avance.play()
	print("cambio pantalla")
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	get_tree().change_scene_to_file("res://Escenas/WelcomeScreen.tscn")
