extends Control
var cambiando = false

func _ready():
	GestorSonidos.conectar_botones_de(self)
func _on_boton_inicio_pressed():
	# Cambia a la pantalla de Login
	cambiando = true
	print("cambio pantalla")
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	
	get_tree().change_scene_to_file("res://Escenas/LoginScreen.tscn")

func _on_boton_registro_pressed():
	cambiando = true
	print("cambio pantalla")
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	# Cambia a la pantalla de Registro
	get_tree().change_scene_to_file("res://Escenas/RegisterScreen.tscn")
