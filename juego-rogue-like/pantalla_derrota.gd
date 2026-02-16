extends Control

@onready var musica_derrota = $AudioStreamPlayer2D

func _ready():
	GestorMúsica.parar_musica_juego()
	GestorSonidos.conectar_botones_de(self)
	musica_derrota.play()
func _on_button_pressed() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	GestorMúsica.poner_musica_menu()
	get_tree().change_scene_to_file("res://Escenas/menustats.tscn")
