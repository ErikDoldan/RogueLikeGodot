extends AnimatedSprite2D

# --- REFERENCIAS ---
@export var puerta_destino: Node2D 

# --- CONFIGURACIÓN ---
@export var radio_deteccion_sala: float = 800.0
@export var offset_aparicion: Vector2 = Vector2(-35, 0)

var esta_activo: bool = false 
@onready var area_interaccion = $Area2D
@onready var puerta_tesoro = $AudioStreamPlayer2D

func _ready():
	# 1. Empieza oculto y sin reproducir nada
	visible = false
	esta_activo = false
	stop()
	
	if not area_interaccion.body_entered.is_connected(_on_body_entered):
		area_interaccion.body_entered.connect(_on_body_entered)

func _process(_delta):
	# Solo chequeamos enemigos si el portal aún no ha aparecido
	if not esta_activo:
		verificar_enemigos_cercanos()

func verificar_enemigos_cercanos():
	var todos_los_enemigos = get_tree().get_nodes_in_group("enemies")
	var enemigos_en_esta_sala = 0
	
	for enemigo in todos_los_enemigos:
		if is_instance_valid(enemigo): # Verificamos que el enemigo no sea nulo
			var distancia = global_position.distance_to(enemigo.global_position)
			if distancia < radio_deteccion_sala:
				enemigos_en_esta_sala += 1
	
	# Si la sala está limpia, activamos el portal para siempre
	if enemigos_en_esta_sala == 0:
		activar_portal()

func activar_portal():
	esta_activo = true
	puerta_tesoro.play()
	visible = true
	play("default") # Se pone en bucle (asegúrate que 'loop' esté activo en SpriteFrames)
	print("DEBUG: Portal activado. Sala limpia.")
	
	# REVISIÓN: Si el jugador ya está encima del portal cuando aparece
	if area_interaccion.has_overlapping_bodies():
		for body in area_interaccion.get_overlapping_bodies():
			if body.is_in_group("player"):
				teletransportar(body)

func _on_body_entered(body):
	# Solo funciona si el portal ya es visible/activo
	if body.is_in_group("player") and esta_activo:
		teletransportar(body)

func teletransportar(jugador):
	if puerta_destino:
		print("DEBUG: Teletransportando a través del portal...")
		jugador.global_position = puerta_destino.global_position + offset_aparicion
	else:
		print("ERROR: El portal ", name, " no tiene puerta_destino asignada.")
