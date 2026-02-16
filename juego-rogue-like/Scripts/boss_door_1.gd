extends AnimatedSprite2D

# --- REFERENCIAS ---
@export var puerta_destino: Node2D 
@export var offset_aparicion: Vector2 = Vector2(0, -40)
@export var palancas_necesarias: int = 2

# --- VARIABLES DE CONTROL ---
var palancas_actuales: int = 0
var esta_abierta: bool = false
@onready var area_interaccion = $Area2D
@onready var audio_pjefe = $AudioStreamPlayer2D
func _ready():
	# Estado inicial
	play("default")
	stop()
	frame = 0
	esta_abierta = false
	
	# BUSCAR PALANCAS Y CONECTARLAS (Tu lógica de la versión anterior)
	for i in range(1, 3):
		var nombre_palanca = "Palanca " + str(i)
		var palanca = get_tree().current_scene.find_child(nombre_palanca, true, false)
		if palanca:
			if not palanca.palanca_accionada.is_connected(registrar_activacion):
				palanca.palanca_accionada.connect(registrar_activacion)
				print("DEBUG: [PORTÓN] Conectado a ", nombre_palanca)
		else:
			print("DEBUG: [PORTÓN] No encontré ", nombre_palanca)

	# Conectar el área para cuando el jugador entre
	if not area_interaccion.body_entered.is_connected(_on_body_entered):
		area_interaccion.body_entered.connect(_on_body_entered)

func registrar_activacion():
	palancas_actuales += 1
	print("DEBUG: [PORTÓN] Palancas activadas: ", palancas_actuales, "/", palancas_necesarias)
	
	if palancas_actuales >= palancas_necesarias:
		abrir_puerta()

func abrir_puerta():
	if esta_abierta: return
	esta_abierta = true
	
	# Si tienes una animación de abrirse, cámbiala aquí (ej: play("open"))
	audio_pjefe.play()
	play("default") 
	print("DEBUG: [PORTÓN] ¡ABIERTO!")
	
	# REVISIÓN: Si el jugador ya estaba esperando encima de la puerta
	if area_interaccion.has_overlapping_bodies():
		for body in area_interaccion.get_overlapping_bodies():
			if body.is_in_group("player"):
				# Esperamos un frame para que la animación se note antes de saltar
				await get_tree().create_timer(0.1).timeout
				teletransportar(body)

func _on_body_entered(body):
	# Solo teletransportamos si es el jugador Y la puerta ya se abrió
	if body.is_in_group("player"):
		print("DEBUG: [PORTÓN] Jugador tocó la puerta. ¿Abierta?: ", esta_abierta)
		if esta_abierta:
			teletransportar(body)

func teletransportar(jugador):
	if puerta_destino:
		print("DEBUG: [PORTÓN] Teletransportando a ", puerta_destino.name)
		# Aplicamos la posición de la puerta destino + el offset
		jugador.global_position = puerta_destino.global_position + offset_aparicion
	else:
		print("DEBUG: [PORTÓN] ERROR: No hay puerta_destino asignada en el Inspector")
