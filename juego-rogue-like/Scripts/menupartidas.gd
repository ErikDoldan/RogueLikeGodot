extends Control

var cambiando = false
# --- REFERENCIAS A LOS NODOS (ACTUALIZADAS SEGÚN TU FOTO) ---
# En tu foto los botones están dentro del nodo "Games"
@onready var btn_game_1 = $Games/game1
@onready var btn_game_2 = $Games/game2
@onready var btn_game_3 = $Games/game3

# Nodo HTTP (está suelto abajo según tu foto)
@onready var http_games = $HTTP_GetGames 

var fuente = preload("res://Sprites/Fonts/PixelOperator8-Bold.ttf")

# Variables de lógica
var botones = []
var partidas_cargadas = [] # Guardaremos los datos del servidor aquí

func _ready():
	# 1. Metemos los botones en una lista
	GestorSonidos.conectar_botones_de(self)
	botones = [btn_game_1, btn_game_2, btn_game_3]
	
	# 2. Conexión de señal HTTP (por seguridad)
	if not http_games.request_completed.is_connected(_on_games_request_completed):
		http_games.request_completed.connect(_on_games_request_completed)
	
	# 3. Pedimos los datos al servidor
	cargar_partidas()

func cargar_partidas():
	print("Descargando partidas...")
	# Necesitamos el token de la sesión actual
	var headers = ["Content-Type: application/json", "Session: " + VariablesGlobales.session_token]
	
	# Hacemos GET a /games (la url nueva que creaste)
	http_games.request("http://127.0.0.1:8000/game", headers, HTTPClient.METHOD_GET)


func _on_games_request_completed(_result, response_code, _headers, body):
	if response_code == 200:
		var json = JSON.parse_string(body.get_string_from_utf8())
		print("Datos recibidos: ", json)
		
		# Guardamos los datos y actualizamos los textos
		partidas_cargadas = json
		actualizar_interfaz(json)
	elif response_code == 201:
		var json = JSON.parse_string(body.get_string_from_utf8())
		print("¡Partida creada! ID Nuevo: ", json["id"])
		
		VariablesGlobales.game_id_seleccionado = json["id"]
		
		VariablesGlobales.stat_vida_base = 3
		VariablesGlobales.stat_fuerza_base = 1
		print("Error al cargar partidas. Código: ", response_code)
	
	else:
		print("Error del servidor:",response_code)

func solicitar_nueva_partida():
	var headers=["Content-Type: application/json","Session: "+ VariablesGlobales.session_token,]
	http_games.request("http://127.0.0.1:8000/game",headers,HTTPClient.METHOD_POST,"{}")
func actualizar_interfaz(lista_datos):
	# Recorremos los 3 botones
	for i in range(botones.size()):
		var boton = botones[i]
		
		# Buscamos las etiquetas que creamos dentro del botón
		# Asegúrate de que los nombres coincidan con los de tu escena
		var label_titulo = boton.get_node("VBoxContainer/Titulo")
		var label_stats = boton.get_node("VBoxContainer/Stats")
		
		# ¿Existe partida?
		if i < lista_datos.size():
			var datos_juego = lista_datos[i]
			var vida = datos_juego["stats"]["vida"]
			var fuerza = datos_juego["stats"]["fuerza"]
			
			# TÍTULO GRANDE
			label_titulo.text = "PARTIDA " + str(i + 1)
			
			# STATS PEQUEÑOS Y CON COLOR
			label_stats.text = "Vida: " + str(vida) + "   Fuerza: " + str(fuerza)
			
			# Opcional: Poner el texto en blanco brillante si existe partida
			label_titulo.modulate = Color(1, 1, 1, 1) 
			
		else:
			# Si está vacía
			label_titulo.text = "NUEVA PARTIDA"
			label_titulo.add_theme_font_size_override("font_size",40)
			label_titulo.add_theme_font_override("font", fuente)

			label_stats.text = "- Vacío -"
			label_stats.add_theme_font_override("font", fuente)
			label_stats.add_theme_font_size_override("font_size",40)

			# Opcional: Poner el texto un poco gris si está vacía
			label_titulo.modulate = Color(0.7, 0.7, 0.7, 1)

func _on_game_1_pressed():
	gestionar_click_partida(0)

func _on_game_2_pressed():
	gestionar_click_partida(1)

func _on_game_3_pressed():
	gestionar_click_partida(2)

func gestionar_click_partida(indice):
	# Si el índice existe en los datos cargados, es una partida existente
	if indice < partidas_cargadas.size():
		print("Cargando partida existente...")
		var datos = partidas_cargadas[indice]
		VariablesGlobales.game_id_seleccionado = datos["id"]
		VariablesGlobales.stat_vida_base = datos["stats"]["vida"]
		VariablesGlobales.stat_fuerza_base = datos["stats"]["fuerza"]
		# Aquí podrías guardar el ID real del juego en globales si lo necesitas
		# VariablesGlobales.game_id_actual = datos["id"]
		cambiando = true
		print("cambio pantalla")
		var tween = create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.5)
		await tween.finished
		
		get_tree().change_scene_to_file("res://Escenas/menustats.tscn")
		
	else:
		print("Click en hueco vacío ", indice, ". Crear nueva partida.") 
		solicitar_nueva_partida()
		cambiando = true
		print("cambio pantalla")
		var tween = create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.5)
		await tween.finished
		
		get_tree().change_scene_to_file("res://Escenas/menustats.tscn")
		
func _on_volver_pressed():
	cambiando = true
	print("cambio pantalla")
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	
	get_tree().change_scene_to_file("res://Escenas/mainmenu.tscn")
