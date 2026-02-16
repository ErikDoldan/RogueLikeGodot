extends CharacterBody2D

var muerto = false
var vida = 3
var fuerza = 1
var velocidad = 100
var velocidad_atacando = 20
var atacando = false
var lanzando = false
#var knockback 

# --- NUEVO: Variables de Combate ---
var knockback = Vector2.ZERO 
var duracion_inmunidad = 0.0
var ya_he_celebrado = false
@onready var http_req = $HTTPRequest

@export var moneda = Node
@onready var sumas_monedas = $Monedas
@export var pinchos_scene : PackedScene
@export var animacion = Node
@onready var col_lado = $Attack/CollisionShape2D
@onready var col_norte = $"Attack_north-attack_northE/CollisionShape2D"
@onready var col_sur = $"Attack_south-attack_southE/CollisionShape2D"
@onready var area_lado = $Attack
@onready var area_norte = $"Attack_north-attack_northE"
@onready var area_sur = $"Attack_south-attack_southE"

@onready var dmg_audio = $DmgAudio
@onready var death_audio = $DeathAudio
@onready var attack_audio = $AttackAudio
@onready var range_audio = $RangeAudio
@onready var subir_nivel = $Lvlup
@onready var mensage_nivel = $LvlUp

var puede_disparar = true
var tiempo_cooldown_rango = 1.0

func _ready():
	add_to_group("player")
	VariablesGlobales.PlayerBody = self
	#VariablesGlobales.life = vida
	VariablesGlobales.PlayerAlive = true
	mensage_nivel.visible = false
	moneda.visible = false
	sumas_monedas.visible = false
	# --- [MODIFICADO] Sincronizar vida al nacer ---
	vida = VariablesGlobales.stat_vida_base
	fuerza = VariablesGlobales.stat_fuerza_base
	# --- NUEVO: Conectar señales de ataque ---
	area_lado.body_entered.connect(_on_attack_hit)
	area_norte.body_entered.connect(_on_attack_hit)
	area_sur.body_entered.connect(_on_attack_hit)
	
	
	

# --- NUEVO: Lógica de golpeo a enemigos ---
func _on_attack_hit(body):
	if body.is_in_group("enemies"):
		var dir_empuje = (body.global_position - global_position).normalized()
		if body.has_method("recibir_dano"):
			# Daño: 1, Empuje: 150 (Controlado)
			body.recibir_dano(1, dir_empuje, 150.0)

func _physics_process(delta):	
	if muerto:
		return
	
	if !muerto:
		# --- NUEVO: Gestión del Knockback (Prioridad) ---
		if knockback != Vector2.ZERO:
			# Fricción 1000 para frenar rápido
			knockback = knockback.move_toward(Vector2.ZERO, 1000 * delta)
			velocity = knockback 
			# IMPORTANTE: Si estamos siendo empujados, movemos y salimos para respetar la animación de daño
			move_and_slide() 
			return 
			
		var direccion = Input.get_vector("izquierda","derecha","arriba","abajo")
		
		if atacando:
			velocity = direccion * velocidad_atacando
		else:
			if direccion:
				velocity= direccion * velocidad
			else:
				velocity = Vector2.ZERO
			flip_animacion(direccion.x)
			
		if !atacando:
			handle_movement_animation(direccion)
			
		if Input.is_action_just_pressed("melee") and not atacando:
			handle_attack_animation(direccion)
			
		if Input.is_action_just_pressed("range") and not atacando and puede_disparar:
			handle_range_animation(direccion)
		if VariablesGlobales.Boss_muerto:
			if ya_he_celebrado == false:
				ya_he_celebrado = true
				velocity = direccion*0
				animacion.play("victory")
				subir_nivel.play()
				mensage_nivel.visible = true
			
			
		if VariablesGlobales.premio_nivel == true:
			subir_nivel.play()
			mostrar_mensaje_temporal()
			VariablesGlobales.premio_nivel = false
			
		if VariablesGlobales.premio_moneda == true:
			mostrar_mensaje_monedas()
			VariablesGlobales.premio_moneda = false
			
			
	move_and_slide()

func mostrar_mensaje_temporal():
	mensage_nivel.visible = true
	await get_tree().create_timer(1.0).timeout
	mensage_nivel.visible = false

func mostrar_mensaje_monedas():
	sumas_monedas.visible = true
	moneda.visible = true
	sumas_monedas.text="+" + str(VariablesGlobales.cantidad_premio_moneda)
	await get_tree().create_timer(1.0).timeout
	sumas_monedas.visible = false
	moneda.visible = false
	
# --- [MODIFICADO] Recibir Daño ---
func recibir_dano(cantidad, dir_empuje, fuerza_empuje):
	if muerto: return
	
	# 1. Modificar vida en el sistema GLOBAL
	VariablesGlobales.modificar_vida(-cantidad)
	
	# 2. Actualizar variable LOCAL para que funcione el resto del script
	vida = VariablesGlobales.stat_vida_actual
	
	# 3. Avisar al HUD para que pinte el corazón vacío
	get_tree().call_group("HUD", "actualizar_todo")
	
	# Aplicar Knockback
	knockback = dir_empuje * fuerza_empuje
	
	if vida <= 0:
		morir()
	else:
		dmg_audio.play() # REPRODUCIR SONIDO DE DAÑO RECIBIDO [cite: 19, 21]
		# Animación de daño 
		var sufijo = ""
		var anim_actual = animacion.animation
		if "north" in anim_actual: sufijo = "_north"
		elif "south" in anim_actual: sufijo = "_south"
		if "E" in anim_actual and ("north" in anim_actual or "south" in anim_actual):
			sufijo += "E" 
			
		animacion.play("dmg" + sufijo)
		atacando = false 

func morir():
	muerto = true
	death_audio.play() # REPRODUCIR SONIDO DE MUERTE [cite: 19, 22]
	VariablesGlobales.PlayerAlive = false
	$CollisionShape2D.set_deferred("disabled", true)
	
	var sufijo = ""
	var anim_actual = animacion.animation
	if "north" in anim_actual: sufijo = "_north"
	elif "south" in anim_actual: sufijo = "_south"
	if "E" in anim_actual: sufijo += "E"
	
	animacion.play("death" + sufijo)

	
	
func handle_movement_animation(dir):
	if dir==Vector2.ZERO:
		animacion.play("idle")
		return
	if dir.y < 0:
		if dir.x != 0:
			animacion.play("run_northE") 
		else:
			animacion.play("run_north")  

	elif dir.y > 0:
		if dir.x != 0:
			animacion.play("run_southE") 
		else:
			animacion.play("run_south")  

	else:
		animacion.play("run") 
		
func flip_animacion(dir_x):
	if dir_x>0:
		animacion.flip_h = false
	elif dir_x<0:
		animacion.flip_h = true
		
func handle_death_animation(dir):
	if dir==Vector2.ZERO:
		animacion.play("death")
		return
	if dir.y < 0:
		if dir.x != 0:
			animacion.play("death_northE") 
		else:
			animacion.play("death_north")  

	elif dir.y > 0:
		if dir.x != 0:
			animacion.play("death_southE") 
		else:
			animacion.play("death_south")  

	else:
		animacion.play("death") 

func handle_attack_animation(dir):
	atacando = true
	attack_audio.play() # REPRODUCIR SONIDO AL ATACAR (MELEE) [cite: 19, 23]
	var anim_nombre = "melee" 
	
	# ... (Lógica de dirección de animación original)
	if dir != Vector2.ZERO:
		if dir.y < 0: 
			if dir.x != 0: anim_nombre = "melee_northE"
			else:          anim_nombre = "melee_north"
		elif dir.y > 0: 
			if dir.x != 0: anim_nombre = "melee_southE"
			else:          anim_nombre = "melee_south"
		else: 
			anim_nombre = "melee"
	else:
		var current_anim = animacion.animation
		if "north" in current_anim: anim_nombre = "melee_north"
		elif "south" in current_anim: anim_nombre = "melee_south"
		else: anim_nombre = "melee"
			
	altenar_colisiones_ataque(anim_nombre)
	animacion.play(anim_nombre)
	await animacion.animation_finished
	
	atacando = false
	if dir == Vector2.ZERO:
		animacion.play("idle")
		
func altenar_colisiones_ataque(anim_name):
	var mirar = 1
	var tiempo = 0.1
	if animacion.flip_h:
		mirar = -1
	area_lado.scale.x = mirar
	area_norte.scale.x = mirar
	area_sur.scale.x = mirar
	
	match anim_name:
		"melee":
			col_lado.disabled = false 
			await get_tree().create_timer(tiempo).timeout
			col_lado.disabled = true
			
		"melee_north", "melee_northE":
			col_norte.disabled = false 
			await get_tree().create_timer(tiempo).timeout
			col_norte.disabled = true
			
		"melee_south", "melee_southE":
			col_sur.disabled = false 
			await get_tree().create_timer(tiempo).timeout
			col_sur.disabled = true

func handle_range_animation(dir):
	atacando = true
	puede_disparar = false
	range_audio.play()
	var vector_disparo = Vector2.ZERO
	
	if dir != Vector2.ZERO:
		vector_disparo = dir
	else:
		var current_anim = animacion.animation
		if "north" in current_anim:
			vector_disparo.y = -1
		elif "south" in current_anim:
			vector_disparo.y = 1
			
		if animacion.flip_h:
			vector_disparo.x = -1 
		elif "E" in current_anim:
			vector_disparo.x = 1  
		elif vector_disparo.y == 0:
			vector_disparo.x = 1  

	var anim_nombre = "range"
	
	if vector_disparo.y < 0: 
		if vector_disparo.x != 0: 
			anim_nombre = "range_northE" 
		else:
			anim_nombre = "range_north"
			
	elif vector_disparo.y > 0: 
		if vector_disparo.x != 0:
			anim_nombre = "range_southE" 
		else:
			anim_nombre = "range_south"
	
	else: 
		anim_nombre = "range"

	if vector_disparo.x < 0:
		animacion.flip_h = true
	elif vector_disparo.x > 0:
		animacion.flip_h = false

	if pinchos_scene:
		var pinchos = pinchos_scene.instantiate() 
		var distancia_inicial = 40 
		pinchos.global_position = global_position + (vector_disparo.normalized() * distancia_inicial)
		pinchos.direccion = vector_disparo.normalized()
		pinchos.scene_ref = pinchos_scene 
		pinchos.contador_actual = 0 
		if vector_disparo.x < 0:
			pinchos.scale.x = -1
		else:
			pinchos.scale.x = 1
		get_parent().add_child(pinchos)

	animacion.play(anim_nombre)
	await animacion.animation_finished
	
	atacando = false
	if dir == Vector2.ZERO:
		animacion.play("idle")
		
	await get_tree().create_timer(tiempo_cooldown_rango).timeout
	puede_disparar = true
