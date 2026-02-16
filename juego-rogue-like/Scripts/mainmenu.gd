extends Control

var cambiando = false
# Asegúrate de añadir este nodo en tu escena MainMenu
@onready var http_settings = $HTTP_LoadSettings 
@onready var http_leaderboard = $HTTP_LeaderBoard
@onready var ranking_container = $VBoxContainer
var fuente = preload("res://Sprites/Fonts/PixelOperator8-Bold.ttf")

func _ready():
	# Si tenemos un token (el usuario se logueó), pedimos sus ajustes
	GestorSonidos.conectar_botones_de(self)
	if VariablesGlobales.session_token != "":
		cargar_configuracion_usuario()
	cargar_leaderboard()

func _on_button_pressed() -> void:
	cambiando = true
	print("cambio pantalla")
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	
	get_tree().change_scene_to_file("res://Escenas/menupartidas.tscn")

func _on_button_2_pressed() -> void:
	cambiando = true
	print("cambio pantalla")
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	
	get_tree().change_scene_to_file("res://Escenas/Settings_menu.tscn")

func _on_button_3_pressed() -> void:
	# Opcional: Aquí podrías llamar al logout antes de salir
	get_tree().quit()

func _on_volver_pressed() -> void:
	# Al volver al login, limpiamos el token por seguridad
	VariablesGlobales.session_token = ""
	cambiando = true
	print("cambio pantalla")
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	
	get_tree().change_scene_to_file("res://Escenas/LoginScreen.tscn")

# --- LÓGICA DE CARGA DE SETTINGS ---

func cargar_configuracion_usuario():
	print("Descargando configuración del usuario...")
	var headers = [
		"Content-Type: application/json",
		"Session: " + VariablesGlobales.session_token
	]
	# Petición GET al endpoint
	http_settings.request("http://127.0.0.1:8000/settings", headers, HTTPClient.METHOD_GET)

# Conecta la señal request_completed del nodo HTTP_LoadSettings a esta función:
func _on_http_load_settings_request_completed(_result, response_code, _headers, body):
	if response_code == 200:
		var json = JSON.parse_string(body.get_string_from_utf8())
		if json:
			print("Configuración recibida: ", json)
			aplicar_configuracion(json)
	else:
		print("Error al cargar configuración o usuario nuevo: ", response_code)

func aplicar_configuracion(datos):
	# 1. APLICAR VOLUMEN
	if datos.has("volume"):
		var vol_linear = float(datos["volume"]) / 100.0
		var bus_idx = AudioServer.get_bus_index("Master")
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(vol_linear))
		AudioServer.set_bus_mute(bus_idx, vol_linear < 0.05)

	# 2. APLICAR RESOLUCIÓN
	if datos.has("resolution"):
		if datos["resolution"] == "fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(Vector2i(1280, 720))
			# Centrar ventana
			var screen_id = DisplayServer.window_get_current_screen()
			var screen_size = DisplayServer.screen_get_size(screen_id)
			var window_size = Vector2i(1280, 720)
			DisplayServer.window_set_position((screen_size / 2) - (window_size / 2))

	# 3. APLICAR CONTROLES (Usando la función global)
	if datos.has("controls"):
		VariablesGlobales.actualizar_input_map(datos["controls"])

func cargar_leaderboard():
	limpiar_ranking()
	var label = Label.new()
	label.text = "Cargando..."
	label.add_theme_font_size_override("font_size", 60)
	label.add_theme_font_override("font",fuente)
	ranking_container.add_child(label)
	http_leaderboard.request("http://127.0.0.1:8000/run",[],HTTPClient.METHOD_GET)
func actualizar_vista_ranking(lista):
	limpiar_ranking()
	
	# --- TUS ESTILOS PARA CUANDO NO HAY REGISTROS ---
	if not lista or lista.size() == 0:
		var label = Label.new()
		label.text = "Sin registros"
		# Tus estilos originales:
		label.add_theme_font_size_override("font_size", 30)
		label.add_theme_font_override("font", fuente)
		ranking_container.add_child(label)
		return

	var pos = 1
	for run in lista:
		# 1. Creamos la "Caja Horizontal" (La fila entera)
		var fila_hbox = HBoxContainer.new()
		ranking_container.add_child(fila_hbox)
		
		# --- COLUMNA 1: POSICIÓN ("1.") ---
		var label_pos = Label.new()
		label_pos.text = str(pos) + "."
		# Tus estilos (Tamaño 30 y Fuente):
		label_pos.add_theme_font_size_override("font_size", 30)
		label_pos.add_theme_font_override("font", fuente)
		# Le damos un ancho mínimo fijo (ej. 50px) para que el "10." no mueva el texto
		label_pos.custom_minimum_size.x = 50 
		fila_hbox.add_child(label_pos)

		# --- COLUMNA 2: NOMBRE ("Castelo") ---
		var label_name = Label.new()
		label_name.text = str(run["username"])
		# Tus estilos:
		label_name.add_theme_font_size_override("font_size", 30)
		label_name.add_theme_font_override("font", fuente)
		
		# MAGIA DE ALINEACIÓN: Esto hace que el nombre ocupe todo el espacio libre
		# y empuje el tiempo hacia la derecha del todo.
		label_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila_hbox.add_child(label_name)
		
		# --- COLUMNA 3: TIEMPO ("9000") ---
		var label_time = Label.new()
		label_time.text = str(run["time"])
		# Tus estilos:
		label_time.add_theme_font_size_override("font_size", 30)
		label_time.add_theme_font_override("font", fuente)
		# Alineamos el número a la derecha
		label_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		fila_hbox.add_child(label_time)
		
		pos += 1
func limpiar_ranking():
	for child in ranking_container.get_children():
		child.queue_free()
func _on_http_leader_board_request_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		var lista_json = JSON.parse_string(body.get_string_from_utf8())
		if lista_json !=null:
			actualizar_vista_ranking(lista_json)
		else:
			actualizar_vista_ranking([])
	else:
		limpiar_ranking()
		var label = Label.new()
		label.text="Error de conexión"
		label.add_theme_font_size_override("font_size", 60)
		label.add_theme_font_override("font",fuente)
		print(response_code)
		ranking_container.add_child(label)
