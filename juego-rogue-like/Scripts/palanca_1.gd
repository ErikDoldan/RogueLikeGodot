extends AnimatedSprite2D

signal palanca_accionada 

var jugador_cerca: bool = false
var esta_activada: bool = false

@onready var area = $Area2D
@onready var sonido_palanca = $AudioStreamPlayer2D
func _ready():
	play("default") 
	stop() 
	frame = 0 
	esta_activada = false
	
	# Conexión limpia de señales de área
	if not area.body_entered.is_connected(_on_body_entered):
		area.body_entered.connect(_on_body_entered)
	if not area.body_exited.is_connected(_on_body_exited):
		area.body_exited.connect(_on_body_exited)

func _process(_delta):
	# Si pulsas E y estás cerca, se activa SÍ O SÍ
	if jugador_cerca and Input.is_action_just_pressed("interact") and not esta_activada:
		activar_palanca()

func activar_palanca():
	esta_activada = true
	sonido_palanca.play()
	play("default") 
	print("DEBUG: [", name, "] ¡Pulsada con éxito!")
	palanca_accionada.emit() 

func _on_body_entered(body):
	if body.is_in_group("player"):
		jugador_cerca = true
		print("DEBUG: [", name, "] Jugador cerca (Pulsa E)")

func _on_body_exited(body):
	if body.is_in_group("player"):
		jugador_cerca = false
