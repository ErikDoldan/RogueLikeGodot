extends Control

var es_menu_pausa = false 

# --- REFERENCIAS ---
@onready var control_of_volume = $ContentContainer/ControlOfVolume
@onready var control_of_Graphics = $ContentContainer/ControlOfGraphics
@onready var control_of_controls = $ContentContainer/ControlOfControls

@onready var check_set_1 = $ContentContainer/ControlOfControls/Set1Box/HBoxContainer/Select1
@onready var check_set_2 = $ContentContainer/ControlOfControls/Set2Box/HBoxContainer/Select2

@onready var fullscreen_btn = $ContentContainer/ControlOfGraphics/VBoxContainer/Fullscreen
# OJO: Asegúrate que el nodo se llame "Pestaña" o cámbialo aquí
@onready var windowed_btn = $"ContentContainer/ControlOfGraphics/VBoxContainer/Pestaña"

@onready var volume_slider = $ContentContainer/ControlOfVolume/HSlider
@onready var master_bus_index = AudioServer.get_bus_index("Master")

@onready var http_save = $HTTP_SaveSettings 

# --- CORRECCIÓN 1: Rutas arregladas (Añadido VBoxContainer) ---
@onready var panel_confirmacion = get_node_or_null("PanelConfirmacion")
@onready var btn_descartar = get_node_or_null("PanelConfirmacion/VBoxContainer/BtnDescartar")
@onready var btn_cancelar = get_node_or_null("PanelConfirmacion/VBoxContainer/BtnCancelar")

var settings_iniciales = {}
var cambiando = false

func _ready():
	# 1. Visibilidad inicial
	GestorSonidos.conectar_botones_de(self)
	control_of_volume.visible = true
	control_of_Graphics.visible = false
	control_of_controls.visible = false
	
	# 2. SINCRONIZAR VISUALMENTE LOS CONTROLES
	if VariablesGlobales.tipo_controles_guardado == "WASD":
		check_set_1.button_pressed = true
		check_set_2.button_pressed = false
	else:
		check_set_1.button_pressed = false
		check_set_2.button_pressed = true
	
	# 3. SINCRONIZAR VISUALMENTE EL VOLUMEN
	volume_slider.value = db_to_linear(AudioServer.get_bus_volume_db(master_bus_index))
	
	# --- CORRECCIÓN 2: Conexiones con los nombres correctos ---
	if panel_confirmacion:
		panel_confirmacion.visible = false
		
	if btn_descartar:
		# Antes llamabas a _on_salir_sin_guardar_pressed, que no existía
		btn_descartar.pressed.connect(_on_btn_descartar_pressed)
		
	if btn_cancelar:
		# Antes llamabas a _on_cancelar_alerta_pressed, que no existía
		btn_cancelar.pressed.connect(_on_btn_cancelar_pressed)

	await get_tree().process_frame
	settings_iniciales = get_settings_dictionary().duplicate()

# --- LÓGICA DE PESTAÑAS ---
func _on_volume_pressed():
	control_of_Graphics.visible = false
	control_of_controls.visible = false
	control_of_volume.visible = true
	
func _on_graphics_pressed():
	control_of_volume.visible = false
	control_of_controls.visible = false
	control_of_Graphics.visible = true	

func _on_controls_pressed():
	control_of_volume.visible = false
	control_of_Graphics.visible = false
	control_of_controls.visible = true

# --- LÓGICA DE CONTROLES (Delega a Globales) ---
func _on_select_1_toggled(toggled_on: bool) -> void:
	if toggled_on:
		check_set_2.button_pressed = false
		VariablesGlobales.actualizar_input_map("WASD")
	else:
		if not check_set_2.button_pressed:
			check_set_1.button_pressed = true

func _on_select_2_toggled(toggled_on: bool) -> void:
	if toggled_on:
		check_set_1.button_pressed = false
		VariablesGlobales.actualizar_input_map("arrows")
	else:
		if not check_set_1.button_pressed:
			check_set_2.button_pressed = true

# --- AUDIO ---
func _on_h_slider_value_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(master_bus_index, linear_to_db(value))
	AudioServer.set_bus_mute(master_bus_index, value < 0.05)

# --- PANTALLA ---
func _on_fullscreen_pressed() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)

func _on_pestaña_pressed() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	
	# Centrado manual seguro
	var screen_id = DisplayServer.window_get_current_screen()
	var screen_size = DisplayServer.screen_get_size(screen_id)
	var window_size = Vector2i(1280, 720)
	DisplayServer.window_set_position((screen_size / 2) - (window_size / 2))

# --- GUARDADO EN DJANGO ---
func get_settings_dictionary() -> Dictionary:
	var volumen_backend = int(volume_slider.value * 100)
	
	var resolution_backend = "windowed"
	var current_mode = DisplayServer.window_get_mode()
	if current_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN or current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		resolution_backend = "fullscreen"
		
	var controls_backend = "WASD"
	if check_set_2.button_pressed:
		controls_backend = "arrows"
		
	return {
		"volume": volumen_backend,
		"resolution": resolution_backend,
		"controls": controls_backend
	}

func _on_save_changes_pressed():
	if VariablesGlobales.session_token == "":
		print("No hay sesión, no se puede guardar en nube.")
		return

	var datos = get_settings_dictionary()
	var json_body = JSON.stringify(datos)
	var headers = [
		"Content-Type: application/json",
		"Session: " + VariablesGlobales.session_token
	]
	
	print("Guardando cambios en servidor...")
	# Enviamos petición PUT
	http_save.request("http://127.0.0.1:8000/settings", headers, HTTPClient.METHOD_PUT, json_body)

# Conecta la señal request_completed de HTTP_SaveSettings a esta función
func _on_http_save_settings_request_completed(_result, response_code, _headers, _body):
	if response_code == 200:
		print("¡Ajustes guardados correctamente!")
		# Aquí podrías poner un Label verde que diga "Guardado"
		settings_iniciales = get_settings_dictionary().duplicate()
	else:
		print("Error al guardar: ", response_code)

func _on_return_pressed() -> void:
	var ajustes_actuales = get_settings_dictionary()
	
	# Solo mostramos alerta si el panel existe y hay cambios
	if panel_confirmacion and ajustes_actuales.hash() != settings_iniciales.hash():
		panel_confirmacion.visible = true
	else:
		salir_del_menu()

func salir_del_menu():
	cambiando = true
	print("Saliendo de ajustes...")
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	
	if es_menu_pausa:
		# Si venimos de la pausa, NO cambiamos de escena. Solo nos borramos.
		queue_free()
	else:
		# Si venimos del menú principal, cambiamos de escena.
		get_tree().change_scene_to_file("res://Escenas/mainmenu.tscn")

func _on_btn_descartar_pressed():
	if panel_confirmacion:
		panel_confirmacion.visible = false
	salir_del_menu()

func _on_btn_cancelar_pressed():
	if panel_confirmacion:
		panel_confirmacion.visible = false
