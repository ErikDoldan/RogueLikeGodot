extends Control

# --- REFERENCIAS ---
@onready var input_user = $CenterContainer/PanelContainer/VBoxContainer/LineEdit
@onready var input_pass = $CenterContainer/PanelContainer/VBoxContainer/LineEdit2
@onready var input_cpass = $CenterContainer/PanelContainer/VBoxContainer/LineEdit3
@onready var boton_registro = $CenterContainer/PanelContainer/VBoxContainer/Button
@onready var http_request = $HTTPRequest
@onready var label_mensaje = $CenterContainer/PanelContainer/VBoxContainer/Label_error

# Referencia al botón de "Ya tengo cuenta" (Opcional por código, pero útil)
@onready var link_login = $CenterContainer/PanelContainer/VBoxContainer/LinkButton

var cambiando = false
var url_registro = "http://127.0.0.1:8000/user" 

func _ready():
	GestorSonidos.conectar_botones_de(self)
	# Conexiones de señales
	# Si ya tienes las señales conectadas en el editor (iconos verdes), 
	# estas líneas son redundantes pero no hacen daño.
	if not boton_registro.pressed.is_connected(_on_button_pressed):
		boton_registro.pressed.connect(_on_button_pressed)
		
	if not http_request.request_completed.is_connected(_on_request_completed):
		http_request.request_completed.connect(_on_request_completed)
	
	# Limpiamos mensaje al iniciar
	label_mensaje.text = ""

# --- LÓGICA DE REGISTRO ---
func _on_button_pressed():
	if cambiando: return
	
	var username = input_user.text
	var password = input_pass.text
	var cpassword = input_cpass.text
	
	# Validaciones
	if username == "" or password == "" or cpassword == "":
		mostrar_mensaje("Rellena todos los campos", Color.RED)
		return
		
	if password != cpassword:
		mostrar_mensaje("Las contraseñas no coinciden", Color.RED)
		return

	# Preparar datos
	var datos = {
		"username": username,
		"password": password,
		"cpassword": cpassword
	}
	
	var json_body = JSON.stringify(datos)
	var headers = ["Content-Type: application/json"]
	
	mostrar_mensaje("Conectando...", Color.YELLOW)
	var error = http_request.request(url_registro, headers, HTTPClient.METHOD_POST, json_body)
	
	if error != OK:
		mostrar_mensaje("Error de conexión local", Color.RED)

# --- RESPUESTA DEL SERVIDOR ---
# CORRECCIÓN AVISOS: He puesto guion bajo a _result y _headers
func _on_request_completed(_result, response_code, _headers, body):
	var json = JSON.new()
	var parse_result = json.parse(body.get_string_from_utf8())
	var respuesta = {}
	
	if parse_result == OK:
		respuesta = json.data
	
	match response_code:
		201:
			mostrar_mensaje("¡Usuario creado!", Color.GREEN)
			cambiar_pantalla()
		400:
			var error_msg = respuesta.get("error", "Datos inválidos")
			mostrar_mensaje(error_msg, Color.RED)
		409:
			mostrar_mensaje("Ese usuario ya existe", Color.RED)
		500, 404:
			mostrar_mensaje("Error del servidor", Color.RED)
		_:
			mostrar_mensaje("Error: " + str(response_code), Color.RED)

# --- CORRECCIÓN ERROR ROJO (LINK BUTTON) ---
# Esta es la función que te faltaba. 
# Sirve para ir a la pantalla de Login si ya tienes cuenta.
func _on_link_login_pressed():
	if cambiando: return
	print("Yendo al Login...")
	# Asegúrate de que esta ruta lleva a tu pantalla de Login/Welcome
	cambiando = true
	print("cambio pantalla")
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	
	get_tree().change_scene_to_file("res://Escenas/LoginScreen.tscn")

# --- UTILIDADES ---
func mostrar_mensaje(texto, color):
	label_mensaje.text = texto
	label_mensaje.modulate = color

func cambiar_pantalla():
	cambiando = true
	boton_registro.disabled = true
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	await tween.finished
	
	get_tree().change_scene_to_file("res://Escenas/LoginScreen.tscn")
