extends Area2D

# Interruptor: se activa solo cuando el jugador está cerca
var puede_interactuar: bool = false

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	pass

# --- DETECCIÓN DE ZONA ---

# Se activa cuando alguien ENTRA en el área del NPC
func _on_body_entered(body: Node2D) -> void:
	# Verificamos que sea el jugador
	if body.name == "Personaje":
		puede_interactuar = true

# Se activa cuando alguien SALE del área
func _on_body_exited(body: Node2D) -> void:
	# Si el jugador se va, apagamos el interruptor
	if body.name == "Personaje":
		puede_interactuar = false

# --- TECLA DE INTERACCIÓN ---

func _input(event: InputEvent) -> void:
	# Si pulsas la tecla "E" (interact) Y ADEMÁS estás cerca
	if event.is_action_pressed("interact") and puede_interactuar:
		abrir_tienda()

# --- ACCIÓN DE ABRIR ---

func abrir_tienda() -> void:
	# 1. Pausa el juego para que no pase nada mientras compras
	get_tree().paused = true

	# 2. Reproduce la animación de entrada de la tienda
	get_node("Tienda/Anim").play("TransicionIn")
