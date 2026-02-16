extends AnimatedSprite2D

@export var puerta_destino: Node2D 
@export var radio_deteccion_sala: float = 1000.0
@export var offset_aparicion: Vector2 = Vector2(0, -40)

var esta_abierta: bool = false
@onready var area_interaccion = $Area2D

func _ready():
	stop()
	frame = 0
	esta_abierta = false
	
	if not area_interaccion.body_entered.is_connected(_on_body_entered):
		area_interaccion.body_entered.connect(_on_body_entered)

func _process(_delta):
	if not esta_abierta:
		verificar_enemigos_cercanos()

func verificar_enemigos_cercanos():
	var todos_los_enemigos = get_tree().get_nodes_in_group("enemies")
	var enemigos_en_esta_sala = 0
	
	for enemigo in todos_los_enemigos:
		if is_instance_valid(enemigo):
			var distancia = global_position.distance_to(enemigo.global_position)
			if distancia < radio_deteccion_sala:
				enemigos_en_esta_sala += 1
	
	if enemigos_en_esta_sala == 0:
		abrir_puerta()

func abrir_puerta():
	if esta_abierta: return
	esta_abierta = true
	play("default") # Animación única según tu configuración
	
	# Si el jugador ya está encima, esperamos a que termine de abrirse y TPeamos
	if area_interaccion.has_overlapping_bodies():
		for body in area_interaccion.get_overlapping_bodies():
			if body.is_in_group("player"):
				await animation_finished
				teletransportar(body)

func _on_body_entered(body):
	if body.is_in_group("player") and esta_abierta:
		teletransportar(body)

func teletransportar(jugador):
	if puerta_destino:
		jugador.global_position = puerta_destino.global_position + offset_aparicion
	else:
		print("ERROR: Falta asignar 'Puerta Destino' en el Inspector de: ", name)
