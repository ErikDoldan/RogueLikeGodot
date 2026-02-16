extends Control

# --- REFERENCIAS ---
@onready var input_user = $CenterContainer/PanelContainer/VBoxContainer/LineEdit
@onready var input_pass = $CenterContainer/PanelContainer/VBoxContainer/LineEdit2
@onready var boton_login = $CenterContainer/PanelContainer/VBoxContainer/Button
@onready var link_registro = $CenterContainer/PanelContainer/VBoxContainer/LinkButton
@onready var http_request = $HTTPRequest

# REFERENCIA AL NUEVO LABEL
# Ajusta el nombre si en tu editor es distinto (ej: "LabelError" o "lbl_error")
@onready var label_mensaje = $CenterContainer/PanelContainer/VBoxContainer/Label_error

var cambiando = false
# Asegúrate de que esta URL coincide con tu urls.py en Django
var url_login = "http://127.0.0.1:8000/session" 

func _ready():
	# Conexiones de seguridad
	GestorSonidos.conectar_botones_de(self)
	if not boton_login.pressed.is_connected(_on_boton_iniciar_pressed):
		boton_login.pressed.connect(_on_boton_iniciar_pressed)
	
	if not link_registro.pressed.is_connected(_on_link_registro_pressed):
		link_registro.pressed.connect(_on_link_registro_pressed)
		
	if not http_request.request_completed.is_connected(_on_request_completed):
		http_request.request_completed.connect(_on_request_completed)

	# Limpiamos el texto de error al arrancar la pantalla
	label_mensaje.text = ""

func _on_boton_iniciar_pressed():
	if cambiando: return
	
	var username = input_user.text
	var password = input_pass.text
	
	# Validación rápida
	if username == "" or password == "":
		mostrar_mensaje("Falta usuario o contraseña", Color.RED)
		return

	# Preparar paquete JSON
	var datos = {
		"username": username,
		"password": password
	}
	
	var json_body = JSON.stringify(datos)
	var headers = ["Content-Type: application/json"]
	
	# Enviar a Django
	mostrar_mensaje("Conectando...", Color.YELLOW)
	var error = http_request.request(url_login, headers, HTTPClient.METHOD_POST, json_body)
	
	if error != OK:
		mostrar_mensaje("Error de conexión con el servidor", Color.RED)

func _on_request_completed(_result, response_code, _headers, body):
	var json = JSON.new()
	var parse_result = json.parse(body.get_string_from_utf8())
	var respuesta = {}
	
	if parse_result == OK:
		respuesta = json.data
	
	match response_code:
		201: 
			# --- ÉXITO ---
			# Recibimos el token que creaste en Python (uuid)
			var token = respuesta.get("session")
			print("Login correcto. Token: ", token)
			
			# ¡GUARDAMOS EL TOKEN PARA TODA LA PARTIDA!
			VariablesGlobales.session_token = token
			
			mostrar_mensaje("¡Bienvenido!", Color.GREEN)
			cambiar_pantalla()
			
		401: 
			# Python devolvió 401 (Credenciales malas)
			mostrar_mensaje("Usuario o contraseña incorrectos", Color.RED)
			
		400:
			mostrar_mensaje("Faltan datos", Color.RED)
			
		500, 404:
			mostrar_mensaje("Error del servidor (Django)", Color.RED)
			
		_:
			mostrar_mensaje("Error desconocido: " + str(response_code), Color.RED)

func _on_link_registro_pressed():
	if cambiando: return
	# Volver a crear cuenta
	cambiando = true
	print("cambio pantalla")
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	
	get_tree().change_scene_to_file("res://Escenas/RegisterScreen.tscn")

# --- UTILIDADES ---
func mostrar_mensaje(texto, color):
	label_mensaje.text = texto
	label_mensaje.modulate = color

func cambiar_pantalla():
	cambiando = true
	boton_login.disabled = true
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	
	# CAMBIA ESTO POR TU ESCENA DE JUEGO O MENÚ PRINCIPAL
	get_tree().change_scene_to_file("res://Escenas/mainmenu.tscn") 
