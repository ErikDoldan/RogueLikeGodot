extends CharacterBody2D

@export var debe_respawnear: bool = false

var velocidad = 60 
var atacando = false
var rango_ataque = 20.0 

# Variables de combate
var vida = 7
var knockback = Vector2.ZERO
var muerto = false

### NUEVO: Variable para controlar si ya apareció
var ha_aparecido = false



var posicion_inicial: Vector2


@onready var animacion = $AnimatedSprite2D 
@onready var area_deteccion = $AreaDetection 
@onready var col_lado = $Attack/CollisionShape2D
@onready var col_norte = $"Attack_north-attack_northE/CollisionShape2D"
@onready var col_sur = $"Attack_south-attack_southE/CollisionShape2D"
@onready var area_lado = $Attack
@onready var area_norte = $"Attack_north-attack_northE"
@onready var area_sur = $"Attack_south-attack_southE"
# Referencia a su propia colisión física (el cuerpo)
@onready var colision_cuerpo = $CollisionShape2D

@onready var hit_audio = $HitAudio
@onready var death_audio = $DeathAudio



var objetivo_jugador: Node2D = null
var direccion_movimiento: Vector2 = Vector2.ZERO
var tiempo_patrulla: float = 0.0

func _ready():
	posicion_inicial = global_position
	
	add_to_group("enemies")
	col_lado.disabled = true;
	col_norte.disabled = true; col_sur.disabled = true
	
	### NUEVO: Configuración inicial (Invisible e inactivo)
	animacion.visible = false       # Ocultar visualmente
	colision_cuerpo.disabled = true # Desactivar colisión física (no chocar con fantasmas)
	set_physics_process(false)      # Dejar de procesar movimiento hasta que aparezca
	
	if area_deteccion:
		# Modificamos la conexión para llamar a una función personalizada
		area_deteccion.body_entered.connect(_on_detection_enter)
		area_deteccion.body_exited.connect(_on_detection_exit)

	# Conectar señales de ataque
	area_lado.body_entered.connect(_on_attack_hit)
	area_norte.body_entered.connect(_on_attack_hit)
	area_sur.body_entered.connect(_on_attack_hit)

### NUEVO: Lógica de detección y aparición
func _on_detection_enter(body):
	if body.is_in_group("player"):
		objetivo_jugador = body
		# Si aun no ha aparecido, iniciamos la secuencia
		if not ha_aparecido:
			spawn_enemigo()

func _on_detection_exit(body):
	if body == objetivo_jugador: 
		objetivo_jugador = null

### NUEVO: Función para manejar la animación de spawn
func spawn_enemigo():
	ha_aparecido = true
	animacion.visible = true # Hacemos visible al enemigo
	
	# Intentar reproducir animación spawn, si existe
	if animacion.sprite_frames.has_animation("spawn"):
		animacion.play("spawn")
		await animacion.animation_finished
	
	# Una vez termina la animación (o si no hay), activamos al enemigo
	colision_cuerpo.set_deferred("disabled", false) # Activamos colisión física
	set_physics_process(true) # Reactivamos el _physics_process
	animacion.play("eidle")   # Pasamos a idle para empezar

func _on_attack_hit(body):
	if body.is_in_group("player"):
		var dir_empuje = (body.global_position - global_position).normalized()
		if body.has_method("recibir_dano"):
			body.recibir_dano(1, dir_empuje, 150.0)

func _physics_process(delta):	
	if muerto: return 
	
	# La lógica de movimiento original se mantiene igual...
	# (Tu código de knockback, persecución y patrulla sigue aquí)
	
	if knockback != Vector2.ZERO:
		knockback = knockback.move_toward(Vector2.ZERO, 1000 * delta)
		velocity = knockback 
		move_and_slide()
		return 

	if atacando: return 

	if objetivo_jugador:
		perseguir_jugador()
	else:
		patrullar(delta)

	if not atacando:
		if direccion_movimiento != Vector2.ZERO:
			velocity = (direccion_movimiento * velocidad) 
			gestionar_giro_y_animacion_mov(direccion_movimiento)
		else:
			velocity = Vector2.ZERO 
			animacion.play("eidle") 
	
	move_and_slide()

# --- NUEVO: Recibir Daño ---
func recibir_dano(cantidad, dir_empuje, fuerza_empuje):
	if muerto: return
	cantidad = VariablesGlobales.stat_fuerza_base
	vida -= cantidad
	knockback = dir_empuje * fuerza_empuje
	atacando = false 
	
	if vida <= 0:
		var monedas_ganadas = randi_range(5, 10)
		VariablesGlobales.cantidad_premio_moneda = monedas_ganadas
		VariablesGlobales.premio_moneda = true
		VariablesGlobales.monedas += monedas_ganadas
		muerto = true
		death_audio.play() # REPRODUCIR SONIDO MUERTE
		$CollisionShape2D.set_deferred("disabled", true)
		
		var sufijo = ""
		var anim_actual = animacion.animation
		if "north" in anim_actual: sufijo = "_north"
		elif "south" in anim_actual: sufijo = "_south"
		if "E" in anim_actual: sufijo += "E"
		
		animacion.play("edeath" + sufijo)
		await animacion.animation_finished
		if debe_respawnear:
			iniciar_respawn()  # Solo si la casilla está marcada
		else:
			queue_free()
		
	else:
		hit_audio.play() # REPRODUCIR SONIDO HIT
		var sufijo = ""
		var anim_actual = animacion.animation
		if "north" in anim_actual: sufijo = "_north"
		elif "south" in anim_actual: sufijo = "_south"
		if "E" in anim_actual: sufijo += "E"
		
		animacion.play("edmg" + sufijo)


func perseguir_jugador():
	if not is_instance_valid(objetivo_jugador): return

	var vector = objetivo_jugador.global_position - global_position
	var distancia = vector.length()
	
	var distancia_para_atacar = 40.0 
	if vector.y < 0 or abs(vector.x) > abs(vector.y):
		distancia_para_atacar = 15.0 
	else:
		distancia_para_atacar = 35.0 
	
	if distancia < distancia_para_atacar:
		velocity = Vector2.ZERO
		direccion_movimiento = vector.normalized()
		atacar()
	else:
		direccion_movimiento = vector.normalized()

func patrullar(delta):
	tiempo_patrulla -= delta
	if tiempo_patrulla <= 0:
		tiempo_patrulla = randf_range(2.0, 4.0)
		direccion_movimiento = Vector2.ZERO if randf() > 0.5 else Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()

func atacar():
	atacando = true
	velocity = Vector2.ZERO
	
	if is_instance_valid(objetivo_jugador):
		var objetivo_pecho = objetivo_jugador.global_position - Vector2(0, 15)
		direccion_movimiento = (objetivo_pecho - global_position).normalized()
	
	var dir = direccion_movimiento
	var x = abs(dir.x)
	var y = abs(dir.y)
	var anim_name = "emelee"

	if x > y * 1.5:
		anim_name = "emelee"
	elif y > x * 1.5:
		if dir.y < 0: anim_name = "emelee_north"
		else:         anim_name = "emelee_south"
	else:
		if dir.y < 0: anim_name = "emelee_northE"
		else:         anim_name = "emelee_southE"

	gestionar_giro_y_animacion_mov(dir, true)
	animacion.play(anim_name)
	activar_colision_arma(anim_name)
	
	await animacion.animation_finished
	await get_tree().create_timer(0.8).timeout
	atacando = false

func gestionar_giro_y_animacion_mov(dir, solo_girar = false):
	if abs(dir.x) > 0.1:
		var debe_mirar_izquierda = (dir.x < 0)
		animacion.flip_h = debe_mirar_izquierda
		
		var escala = -1 if debe_mirar_izquierda else 1
		$Attack.scale.x = escala
		$"Attack_north-attack_northE".scale.x = escala
		$"Attack_south-attack_southE".scale.x = escala

	if not solo_girar:
		if dir.y < -0.5: 
			if abs(dir.x) > 0.5: animacion.play("erun_northE")
			else: animacion.play("erun_north")
		elif dir.y > 0.5: 
			if abs(dir.x) > 0.5: animacion.play("erun_southE")
			else: animacion.play("erun_south")
		else:
			animacion.play("erun")

func activar_colision_arma(anim_name):
	var col = col_lado
	if "north" in anim_name: col = col_norte
	elif "south" in anim_name: col = col_sur
	
	await get_tree().create_timer(0.1).timeout
	col.disabled = false
	await get_tree().create_timer(0.1).timeout
	col.disabled = true
	
func iniciar_respawn():
  
	animacion.visible = false
	set_physics_process(false) # Dejar de procesar lógica
	muerto = true # Asegurar que esté marcado como muerto
	
	# 2. Esperar el tiempo de respawn (ej: 5 segundos)
	await get_tree().create_timer(5.0).timeout
	
	# 3. Reiniciar estadísticas
	vida = 7 # O la vida máxima que quieras
	muerto = false
	atacando = false
	knockback = Vector2.ZERO
	
	# 4. Volver a la posición de origen (SPAWN)
	global_position = posicion_inicial
	
	# 5. Reactivar usando tu propia lógica de spawn
	# Reutilizamos tu función spawn_enemigo que ya tienes programada
	spawn_enemigo()
	
	# Nota: Si quieres que respawnee PERO espere a que el jugador se acerque de nuevo:
	# Comenta la línea 'spawn_enemigo()' de arriba y descomenta esta:
	# ha_aparecido = false 
	# (Así volverá a usar el _on_detection_enter para aparecer)
