extends AnimatedSprite2D

# --- ARRASTRA AQUÍ LA PUERTA DE DESTINO EN EL INSPECTOR ---
@export var puerta_destino: Node2D 

# Radio para detectar si quedan enemigos vivos
@export var radio_deteccion_sala: float = 1000.0

# Dónde aparece el jugador al salir (ajusta X e Y si aparece en la pared)
@export var offset_aparicion: Vector2 = Vector2(35, 0) 

var esta_activa: bool = false
@onready var area_interaccion = $Area2D
@onready var audio_tienda = $AudioStreamPlayer2D
func _ready():
	# 1. INICIO: Oculto y desactivado
	visible = false 
	esta_activa = false
	stop() # Detenemos la animación
	
	# Conectar señal si no existe
	if not area_interaccion.body_entered.is_connected(_on_body_entered):
		area_interaccion.body_entered.connect(_on_body_entered)

	# Chequeo inicial (por si es una tienda sin enemigos, que se abra ya)
	verificar_enemigos_cercanos()

func _process(_delta):
	# Si no está activa, seguimos buscando si mueren los enemigos
	if not esta_activa:
		verificar_enemigos_cercanos()

func verificar_enemigos_cercanos():
	var todos_los_enemigos = get_tree().get_nodes_in_group("enemies")
	var enemigos_en_esta_sala = 0
	
	for enemigo in todos_los_enemigos:
		# Calculamos distancia
		var distancia = global_position.distance_to(enemigo.global_position)
		if distancia < radio_deteccion_sala:
			enemigos_en_esta_sala += 1
	
	# Si ya no quedan enemigos cerca, ACTIVAMOS el portal
	if enemigos_en_esta_sala == 0:
		activar_portal()

func activar_portal():
	if esta_activa: return
	
	# 2. ACTIVACIÓN: Se vuelve visible y empieza la animación
	esta_activa = true
	audio_tienda.play()
	visible = true 
	play("default") # Asegúrate de que tu SpriteFrames tenga una animación llamada "default"
	
	# Si el jugador ya estaba parado encima cuando apareció
	if area_interaccion.has_overlapping_bodies():
		for body in area_interaccion.get_overlapping_bodies():
			if body.is_in_group("player"):
				teletransportar(body)

func _on_body_entered(body):
	# 3. INTERACCIÓN: Solo teleporta si está activa y visible
	if body.is_in_group("player") and esta_activa:
		teletransportar(body)

func teletransportar(jugador):
	if puerta_destino:
		# Teletransporte: Posición destino + el pequeño margen
		jugador.global_position = puerta_destino.global_position + offset_aparicion
	else:
		print("ERROR CRÍTICO: No has asignado la 'Puerta Destino' en el Inspector del nodo: ", name)
