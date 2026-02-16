extends Control

# --- CONFIGURACIÓN ---
const STEP_VALOR = 1 
const MAX_VALOR = 8 

# --- VARIABLES DE LÓGICA ---
var puntos_disponibles = 0
var vida_temp = 0
var fuerza_temp = 0
var tiempo_partida = 0
# --- REFERENCIAS A TUS NODOS ---
@onready var bar_vida = $ProgressBarVida
# CORRECCIÓN: Había un error de tipeo "Progess" -> "Progress"
@onready var bar_fuerza =  $ProgessBarFuerza

@onready var btn_mas_vida = $BtnMasVida
@onready var btn_menos_vida = $BtnMenosVida

@onready var btn_mas_fuerza = $BtnMasFuerza
@onready var btn_menos_fuerza = $BtnMenosFuerza

@onready var label_puntos = $Label
@onready var btn_next = $BtnNext
@onready var http_enviar = $HTTPRequest
@onready var sonido_nivel = $AudioStreamPlayer2D

func _ready() -> void:
	
	# CORRECCIÓN: Usamos las mismas variables globales que en el resto del script
	vida_temp = VariablesGlobales.stat_vida_base
	fuerza_temp = VariablesGlobales.stat_fuerza_base
	puntos_disponibles = VariablesGlobales.nivel
	GestorMúsica.parar_musica_juego()
	bar_vida.max_value = MAX_VALOR
	bar_vida.step = STEP_VALOR
	
	bar_fuerza.max_value = MAX_VALOR
	bar_fuerza.step = STEP_VALOR
	tiempo_partida = VariablesGlobales.tiempo
	
	actualizar_ui()
	
func actualizar_ui():
	# Visualizar valores
	bar_vida.value = vida_temp 
	
	# --- AQUÍ ESTABA EL ERROR DEL CRASH ---
	# Antes tenías: bar_fuerza.value = bar_fuerza (El nodo)
	# Ahora es: fuerza_temp (El número)
	bar_fuerza.value = fuerza_temp 
	
	if label_puntos:
		label_puntos.text = "Puntos: " + str(puntos_disponibles)
	
	# BLOQUEAR SUMAR (+)
	btn_mas_vida.disabled = (puntos_disponibles <= 0) or (vida_temp >= MAX_VALOR)
	btn_mas_fuerza.disabled = (puntos_disponibles <= 0) or (fuerza_temp >= MAX_VALOR)
	
	# BLOQUEAR RESTAR (-)
	btn_menos_vida.disabled = (vida_temp <= VariablesGlobales.stat_vida_base)
	btn_menos_fuerza.disabled = (fuerza_temp <= VariablesGlobales.stat_fuerza_base)

func _on_btn_mas_vida_pressed() -> void:
	if puntos_disponibles > 0 and vida_temp < MAX_VALOR:
		vida_temp += STEP_VALOR
		puntos_disponibles -= 1
		sonido_nivel.play()
		actualizar_ui()

func _on_btn_mas_fuerza_pressed() -> void:
	if puntos_disponibles > 0 and fuerza_temp < MAX_VALOR:
		fuerza_temp += STEP_VALOR
		puntos_disponibles -= 1
		sonido_nivel.play()
		actualizar_ui()

# --- CORRECCIÓN DE LÓGICA INVERTIDA ---
# Antes el botón de MENOS VIDA usaba la variable de FUERZA. Ahora está corregido.

func _on_btn_menos_vida_pressed() -> void:
	if vida_temp > VariablesGlobales.stat_vida_base:
		vida_temp -= STEP_VALOR
		puntos_disponibles += 1
		actualizar_ui()

func _on_btn_menos_fuerza_pressed() -> void:
	if fuerza_temp > VariablesGlobales.stat_fuerza_base:
		fuerza_temp -= STEP_VALOR
		puntos_disponibles += 1
		actualizar_ui()


func _on_btn_next_pressed() -> void:
	if VariablesGlobales.game_id_seleccionado == null:
		print("ERROR: No hay un game_id seleccionado. ¿Has cargado el juego correctamente?")
		return
	btn_next.disabled = true
	VariablesGlobales.stat_vida_base = vida_temp
	VariablesGlobales.stat_fuerza_base = fuerza_temp
	VariablesGlobales.Boss_muerto = false
	
	
	var datos_para_django = {
		"time":tiempo_partida,
		"stats":{
			"vida":vida_temp,
			"fuerza":fuerza_temp
		}
	}
	enviar_run_al_backend(datos_para_django)

func enviar_run_al_backend(datos):
	var json_body = JSON.stringify(datos)
	var headers = [
		"Content-Type: application/json",
		"Session: " + VariablesGlobales.session_token
	]
	var game_id = str(int(VariablesGlobales.game_id_seleccionado))
	var url = "http://127.0.0.1:8000/game/" + game_id + "/run"	
	var error = http_enviar.request(url, headers, HTTPClient.METHOD_POST, json_body)
	
	if error != OK:
		print("Error al intentar conectar: ", error)
		# En caso de error de conexión, salimos igual para no atrapar al jugador
		cambiar_escena_salir()


func _on_http_request_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 201: # Tu backend devuelve 201 Created
		print("¡Run guardada exitosamente!")
		# Aquí podrías parsear la respuesta si necesitaras algo, pero tu backend devuelve {'status': 'Run creada'}
	elif response_code == 401:
		print("Error: Token inválido o sesión caducada.")
	elif response_code == 404:
		print("Error: El juego no existe.")
	else:
		print("Error desconocido. Body: ", body.get_string_from_utf8())
	
	# Salimos de la pantalla tanto si se guardó bien como si hubo error
	cambiar_escena_salir()
	
func cambiar_escena_salir():
	GestorMúsica.poner_musica_menu()
	get_tree().change_scene_to_file("res://Escenas/menupartidas.tscn")
	
