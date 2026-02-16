extends AnimatedSprite2D

var jugador_cerca: bool = false
var esta_abierto: bool = false

@onready var area = $Area2D
@export var probabilidad_nivel = 0.2
@onready var sprite_moneda = $Moneda

func _ready():
	# Estado inicial: Cerrado (frame 0) y quieto
	# Asegúrate de tener una animación llamada "default" o "idle" para cuando está cerrado
	play("default") 
	stop() 
	frame = 0 
	sprite_moneda.visible = false
	# Conexiones de seguridad
	if not area.body_entered.is_connected(_on_body_entered):
		area.body_entered.connect(_on_body_entered)
	if not area.body_exited.is_connected(_on_body_exited):
		area.body_exited.connect(_on_body_exited)

func _process(_delta):
	# Si el jugador está cerca, pulsa interactuar y el cofre NO está abierto aún
	if jugador_cerca and Input.is_action_just_pressed("interact") and not esta_abierto and VariablesGlobales.llaves > 0:
		VariablesGlobales.llaves -=1
		abrir_cofre()
		

func abrir_cofre():
	esta_abierto = true
	var suerte = randf()
		
	if suerte <= probabilidad_nivel:
		dar_premio_nivel()
	else:
		dar_premio_monedas()
	# Reemplaza "open" por el nombre real de tu animación de abrirse
	play("default") 
	print("¡Cofre abierto! Conseguiste el tesoro.")
	
	# Aquí podrías instanciar una moneda, una poción, o sumar puntos
	# Ejemplo: GameState.sumar_dinero(100)

func dar_premio_nivel():
	print("¡PREMIO GORDO! Subes de nivel")
	VariablesGlobales.nivel += 1
	VariablesGlobales.premio_nivel = true
	await get_tree().create_timer(1.0).timeout
	VariablesGlobales.premio_nivel = false
	
	
func dar_premio_monedas():
	print("Premio común: Monedas")
	VariablesGlobales.premio_moneda = true
	await get_tree().create_timer(1.0).timeout
	sprite_moneda.visible = true
	sprite_moneda.play("default")
	var monedas_ganadas = randi_range(30, 50)
	VariablesGlobales.monedas += monedas_ganadas 
	VariablesGlobales.premio_moneda = false
	await get_tree().create_timer(1.0).timeout
	sprite_moneda.visible = false
# --- DETECCIÓN DE JUGADOR ---
func _on_body_entered(body):
	if body.is_in_group("player"):
		jugador_cerca = true

func _on_body_exited(body):
	if body.is_in_group("player"):
		jugador_cerca = false
