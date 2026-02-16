extends CharacterBody2D

# --- ESTADOS DEL BOSS ---
enum Estado { PATRULLA, PERSECUCION, ATACANDO, CARGANDO, MUERTO, HERIDO }
var estado_actual = Estado.PATRULLA

# --- CONFIGURACIÓN ---
var velocidad_patrulla = 50.0
var velocidad_persecucion = 80.0
var velocidad_carga = 150.0 
var rango_ataque = 30.0 

var prob_melee1 = 0.60 
var prob_melee2 = 0.30 
var prob_melee3 = 0.10 

# --- VARIABLES INTERNAS ---
var objetivo_jugador: Node2D = null
var direccion_movimiento: Vector2 = Vector2.ZERO
var tiempo_patrulla: float = 0.0
var tiempo_para_proxima_carga: float = randf_range(5.0, 10.0) 

# --- COMBATE ---
var vida = 40
var knockback = Vector2.ZERO

@onready var animacion = $AnimatedSprite2D
@onready var area_deteccion = $AreaDetection 
@onready var area_lado = $Attack
@onready var col_lado = $Attack/CollisionShape2D
@onready var area_norte = $"Attack_north-attack_northE"
@onready var col_norte = $"Attack_north-attack_northE/CollisionShape2D"
@onready var area_sur = $"Attack_south-attack_southE"
@onready var col_sur = $"Attack_south-attack_southE/CollisionShape2D"
@onready var col_cuerpo = $CollisionShape2D
@onready var col_hitbox = $Hitbox/CollisionShape2D

@onready var hit_audio = $HitAudio
@onready var death_audio = $DeathAudio

@onready var attack1_audio = $Attack1Audio
@onready var attack2_audio = $Attack2Audio
@onready var attack3_audio = $Attack3Audio

func _ready():
	add_to_group("enemies")
	col_lado.disabled = true
	col_norte.disabled = true
	col_sur.disabled = true
	
	if area_deteccion:
		if not area_deteccion.body_entered.is_connected(_on_detection_entered):
			area_deteccion.body_entered.connect(_on_detection_entered)
		if not area_deteccion.body_exited.is_connected(_on_detection_exited):
			area_deteccion.body_exited.connect(_on_detection_exited)

	if not animacion.animation_finished.is_connected(_on_animation_finished):
		animacion.animation_finished.connect(_on_animation_finished)

	area_lado.body_entered.connect(_on_attack_hit)
	area_norte.body_entered.connect(_on_attack_hit)
	area_sur.body_entered.connect(_on_attack_hit)
	
	# DEBUG: Imprimir animaciones disponibles para verificar nombres
	print("--- BOSS CARGADO ---")
	print("Animaciones detectadas en el Boss: ", animacion.sprite_frames.get_animation_names())

func _on_attack_hit(body):
	if body.is_in_group("player"):
		var dir_empuje = (body.global_position - global_position).normalized()
		if body.has_method("recibir_dano"):
			body.recibir_dano(1, dir_empuje, 150.0)

func _physics_process(delta):
	if estado_actual == Estado.MUERTO:
		return

	match estado_actual:
		Estado.HERIDO:
			if knockback != Vector2.ZERO:
				knockback = knockback.move_toward(Vector2.ZERO, 600 * delta)
				velocity = knockback
			move_and_slide()
			
		Estado.PATRULLA:
			procesar_knockback_residual(delta)
			procesar_patrulla(delta)
			mover_y_animar()
			
		Estado.PERSECUCION:
			procesar_knockback_residual(delta)
			procesar_persecucion(delta)
			mover_y_animar()
			
		Estado.ATACANDO, Estado.CARGANDO:
			# --- CORRECCIÓN IMPORTANTE ---
			# Forzamos que se quede quieto. Si se desliza, es que esto no se estaba ejecutando.
			velocity = Vector2.ZERO 
			move_and_slide()

func procesar_knockback_residual(delta):
	if knockback != Vector2.ZERO:
		knockback = knockback.move_toward(Vector2.ZERO, 600 * delta)

func mover_y_animar():
	if direccion_movimiento != Vector2.ZERO:
		var velocidad_actual = velocidad_patrulla if estado_actual == Estado.PATRULLA else velocidad_persecucion
		velocity = (direccion_movimiento * velocidad_actual) + knockback
		
		flip_animacion(direccion_movimiento.x)
		
		# Solo reproducir animación de correr si NO estamos atacando/cargando/heridos
		# (Doble chequeo de seguridad)
		if estado_actual == Estado.PATRULLA or estado_actual == Estado.PERSECUCION:
			handle_movement_animation(direccion_movimiento)
	else:
		velocity = knockback 
		if estado_actual == Estado.PATRULLA or estado_actual == Estado.PERSECUCION:
			animacion.play("bidle")
	
	move_and_slide()

# --- RECIBIR DAÑO ---
func recibir_dano(cantidad, dir_empuje, fuerza_empuje):
	if estado_actual == Estado.MUERTO: return
	
	vida -= cantidad
	knockback = dir_empuje * (fuerza_empuje * 0.8)
	
	if vida <= 0:
		estado_actual = Estado.MUERTO
		death_audio.play() # SONIDO DE MUERTE DEL BOSS
		col_cuerpo.set_deferred("disabled", true)
		col_hitbox.set_deferred("disabled", true)
		velocity = Vector2.ZERO
		animacion.play("bdeath" + obtener_sufijo_anim())
		VariablesGlobales.Boss_muerto = true
		VariablesGlobales.nivel +=1 
	else:
		hit_audio.play() # SONIDO DE IMPACTO DEL BOSS
		if estado_actual != Estado.ATACANDO and estado_actual != Estado.CARGANDO:
			estado_actual = Estado.HERIDO 
			var anim_dano = "bdmg" + obtener_sufijo_anim()
			if not animacion.sprite_frames.has_animation(anim_dano):
				anim_dano = "bdmg" 
			
			animacion.play(anim_dano) 
			animacion.set_frame_and_progress(0, 0.0)

# --- FIN DE ANIMACIÓN ---
func _on_animation_finished():
	if estado_actual == Estado.MUERTO: return

	# Si termina cualquier animación que bloquee el movimiento, volvemos a patrullar/perseguir
	if estado_actual == Estado.HERIDO or estado_actual == Estado.ATACANDO or estado_actual == Estado.CARGANDO:
		# Imprimimos para depurar
		# print("Boss: Fin de animación/estado ", estado_actual, ". Volviendo a Persecución.")
		estado_actual = Estado.PERSECUCION
		tiempo_patrulla = 0 

# --- UTILS DIRECCION ---
func obtener_sufijo_anim() -> String:
	var sufijo = ""
	var anim_actual = animacion.animation
	if "north" in anim_actual: sufijo = "_north"
	elif "south" in anim_actual: sufijo = "_south"
	if "E" in anim_actual: sufijo += "E"
	return sufijo

func obtener_nombre_animacion_direccional(base: String, dir: Vector2) -> String:
	var sufijo = ""
	if dir.y < -0.5: 
		sufijo = "_north" if abs(dir.x) <= 0.1 else "_northE"
	elif dir.y > 0.5: 
		sufijo = "_south" if abs(dir.x) <= 0.1 else "_southE"
	return base + sufijo

# --- IAs ---
func procesar_patrulla(delta):
	if objetivo_jugador:
		estado_actual = Estado.PERSECUCION
		return
	tiempo_para_proxima_carga -= delta
	if tiempo_para_proxima_carga <= 0:
		iniciar_carga()
		return
	tiempo_patrulla -= delta
	if tiempo_patrulla <= 0:
		tiempo_patrulla = randf_range(1.5, 4.0)
		if randf() > 0.4: 
			direccion_movimiento = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
		else:
			direccion_movimiento = Vector2.ZERO

func procesar_persecucion(_delta):
	if not objetivo_jugador:
		estado_actual = Estado.PATRULLA
		direccion_movimiento = Vector2.ZERO
		return
	var vector_a_jugador = objetivo_jugador.global_position - global_position
	var distancia = vector_a_jugador.length()
	if distancia < rango_ataque:
		velocity = Vector2.ZERO
		direccion_movimiento = vector_a_jugador.normalized() 
		iniciar_ataque()
	else:
		direccion_movimiento = vector_a_jugador.normalized()

func iniciar_carga(): 
	estado_actual = Estado.CARGANDO
	if direccion_movimiento == Vector2.ZERO:
		direccion_movimiento = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
	velocity = direccion_movimiento * velocidad_carga
	
	var anim_base = "bcharge" 
	var anim_final = obtener_nombre_animacion_direccional(anim_base, direccion_movimiento)
	
	# Usar sistema inteligente para encontrar animación
	play_smart_animation(anim_final, anim_base)
	
	tiempo_para_proxima_carga = randf_range(5.0, 10.0)

func iniciar_ataque(): 
	estado_actual = Estado.ATACANDO
	var rand = randf()
	var ataque_base = ""
	
	if rand < prob_melee1: 
		ataque_base = "bmelee1"
		attack1_audio.play() # Reproducir Ataque 1
	elif rand < prob_melee1 + prob_melee2: 
		ataque_base = "bmelee2"
		attack2_audio.play() # Reproducir Ataque 2
	else: 
		ataque_base = "bmelee3"
		attack3_audio.play() # Reproducir Ataque 3
	
	# 1. Calculamos el nombre ideal
	var anim_ideal = obtener_nombre_animacion_direccional(ataque_base, direccion_movimiento)
	print("Boss: Intentando ataque -> ", anim_ideal)

	# 2. Giramos el sprite
	flip_animacion(direccion_movimiento.x)
	
	# 3. Activamos colisiones
	manejar_colisiones_ataque(anim_ideal)
	
	# 4. Reproducimos animación
	var exito = play_smart_animation(anim_ideal, ataque_base)
	
	if not exito:
		print("ERROR CRÍTICO: No se encontró ni '", anim_ideal, "' ni '", ataque_base, "'. El boss volverá a persecución.")
		estado_actual = Estado.PERSECUCION

# --- NUEVA FUNCIÓN: REPRODUCCIÓN INTELIGENTE ---
func play_smart_animation(nombre_ideal: String, nombre_fallback: String) -> bool:
	# 1. Intentar la animación perfecta (con dirección)
	if animacion.sprite_frames.has_animation(nombre_ideal):
		animacion.play(nombre_ideal)
		return true
	
	# 2. Si falla, intentar la animación base (sin dirección)
	print("AVISO: No existe '", nombre_ideal, "'. Usando fallback: '", nombre_fallback, "'")
	if animacion.sprite_frames.has_animation(nombre_fallback):
		animacion.play(nombre_fallback)
		return true
		
	# 3. Si falla todo, devuelve falso
	return false

func handle_movement_animation(dir):
	var anim = obtener_nombre_animacion_direccional("brun", dir) 
	# Aquí no usamos fallback porque 'brun' debería existir sí o sí
	if animacion.sprite_frames.has_animation(anim):
		animacion.play(anim)
	else:
		# Si no hay run direccional, usa run normal
		animacion.play("brun")

func flip_animacion(dir_x):
	var ataques = [area_lado, area_norte, area_sur]
	var otros_nodos = [col_cuerpo, col_hitbox, area_deteccion]
	if dir_x > 0: 
		animacion.flip_h = false
		for area in ataques: area.scale.x = 1      
		for nodo in otros_nodos: nodo.position.x = 0   
	elif dir_x < 0: 
		animacion.flip_h = true
		for area in ataques: area.scale.x = -1     
		for nodo in otros_nodos: nodo.position.x = 15 

func manejar_colisiones_ataque(anim_name):
	# Esta función decide qué hitbox activar basándose en el nombre
	var colision_a_activar: CollisionShape2D = null
	
	if "north" in anim_name: colision_a_activar = col_norte
	elif "south" in anim_name: colision_a_activar = col_sur
	else: colision_a_activar = col_lado # Fallback al lateral si usamos la animación base
	
	# Reiniciar flips de hitboxes
	var mirar = -1 if animacion.flip_h else 1
	area_lado.scale.x = mirar
	area_norte.scale.x = mirar
	area_sur.scale.x = mirar
	
	col_lado.disabled = true; col_norte.disabled = true; col_sur.disabled = true
	
	if colision_a_activar:
		var tiempo_antes_hit = 0.3
		var duracion_hit = 0.2
		await get_tree().create_timer(tiempo_antes_hit).timeout
		colision_a_activar.disabled = false
		await get_tree().create_timer(duracion_hit).timeout
		colision_a_activar.disabled = true

func _on_detection_entered(body):
	if body.is_in_group("player"): objetivo_jugador = body
func _on_detection_exited(body):
	if body == objetivo_jugador: objetivo_jugador = null
