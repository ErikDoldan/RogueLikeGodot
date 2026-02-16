extends AnimatedSprite2D

# --- REFERENCIAS ---
@export var puerta_destino: Node2D 
@onready var sonido_puerta = $AudioStreamPlayer2D 
@onready var area_interaccion = $Area2D

# --- CONFIGURACIÓN ---
@export var radio_deteccion_sala: float = 800.0
@export var offset_aparicion: Vector2 = Vector2(0, -50)
var esta_abierta: bool = true 

func _ready():
	play("default") 
	esta_abierta = false
	
	if not area_interaccion.body_entered.is_connected(_on_body_entered):
		area_interaccion.body_entered.connect(_on_body_entered)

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
	
	# Lógica de apertura/cierre
	if enemigos_en_esta_sala > 0 and esta_abierta:
		cerrar_puerta()
	elif enemigos_en_esta_sala == 0 and not esta_abierta:
		abrir_puerta()

func abrir_puerta():
	if esta_abierta: return 
	
	esta_abierta = true
	print("--- INTENTO DE APERTURA ---")
	
	# Animación
	play("default")
	
	# Lógica de sonido con Debug
	if sonido_puerta:
		if sonido_puerta.stream == null:
			print("ERROR: El nodo AudioStreamPlayer2D no tiene ningún archivo de audio (Stream) asignado.")
		else:
			sonido_puerta.play()
			print("DEBUG: Sonido ejecutado correctamente. Archivo: ", sonido_puerta.stream.resource_path)
	else:
		print("ERROR: El nodo 'AudioStreamPlayer2D' no fue encontrado. Revisa que el nombre en la escena coincida con $AudioStreamPlayer2D")

func cerrar_puerta():
	if not esta_abierta: return 
	
	esta_abierta = false
	play_backwards("default") 
	print("DEBUG: Puerta cerrada (Enemigos detectados).")
	
	
	
func _on_body_entered(body):
	if body.is_in_group("player") and esta_abierta:
		teletransportar(body)

func teletransportar(jugador):
	if puerta_destino:
		jugador.global_position = puerta_destino.global_position + offset_aparicion
