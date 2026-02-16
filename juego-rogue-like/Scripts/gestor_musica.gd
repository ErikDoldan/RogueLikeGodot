extends Node2D

@onready var reproductor = $AudioStreamPlayer2D
@onready var musica_mapa = $MusicaMapa

func poner_musica_menu():
	if reproductor.playing:
		return
	reproductor.play()
	
func parar_musica_menu():
	reproductor.stop()

func poner_musica_juego():
	if musica_mapa.playing:
		return
	musica_mapa.play()
	
func parar_musica_juego():
	musica_mapa.stop()
