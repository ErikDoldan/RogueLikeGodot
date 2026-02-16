extends AnimatedSprite2D

# --- REFERENCIAS ---
@export var puerta_destino: Node2D 

# --- CONFIGURACIÓN ---
@export var radio_deteccion_sala: float = 800.0
@export var offset_aparicion: Vector2 = Vector2(0, 50)
var esta_abierta: bool = true 
@onready var area_interaccion = $Area2D
@onready var sonido_puerta = $AudioStreamPlayer2D

func _ready():
	play("default") 
	esta_abierta = true
	
	if area_interaccion:
		if not area_interaccion.body_entered.is_connected(_on_body_entered):
			area_interaccion.body_entered.connect(_on_body_entered)
		print("DEBUG READY: Area2D encontrada y conectada correctamente.")
	else:
		printerr("ERROR CRÍTICO: No se encuentra el nodo Area2D como hijo de la puerta.")

func _process(_delta):
	verificar_estado_sala()

func verificar_estado_sala():
	var todos_los_enemigos = get_tree().get_nodes_in_group("enemies")
	var enemigos_en_esta_sala = 0
	
	for enemigo in todos_los_enemigos:
		if is_instance_valid(enemigo):
			var distancia = global_position.distance_to(enemigo.global_position)
			if distancia < radio_deteccion_sala:
				enemigos_en_esta_sala += 1
	
	if enemigos_en_esta_sala > 0 and esta_abierta:
		cerrar_puerta()
	elif enemigos_en_esta_sala == 0 and not esta_abierta:
		abrir_puerta()

func cerrar_puerta():
	esta_abierta = false
	play_backwards("default")
	print("LOGIC: Puerta CERRADA (Enemigos detectados).")

func abrir_puerta():
	esta_abierta = true
	play("default")
	print("LOGIC: Puerta ABIERTA (Sala limpia).")
	sonido_puerta.play()

func _on_body_entered(body):
	# Este print te dirá qué es lo que la puerta está tocando realmente
	print("COLISIÓN: La puerta ha detectado a: ", body.name)
	
	var es_jugador = body.is_in_group("player")
	print("CHECK: ¿Está en grupo 'player'?: ", es_jugador, " | ¿Puerta abierta?: ", esta_abierta)

	if es_jugador and esta_abierta:
		teletransportar(body)

func teletransportar(jugador):
	if puerta_destino:
		print("ACCION: Teletransportando a ", jugador.name, " hacia ", puerta_destino.name)
		jugador.global_position = puerta_destino.global_position + offset_aparicion
	else:
		printerr("FALLO DE CONFIGURACIÓN: No has arrastrado la puerta de destino al Inspector de esta puerta.")
