extends Area2D

# --- CONFIGURACIÓN DE LA ONDA ---
var daño = 1 
var separacion = 20.0       
var delay_entre_olas = 0.08 
var max_pinchos = 5         

# --- NUEVO: CONFIGURACIÓN DE COLISIÓN ---
# Elige aquí la capa de colisión de tus Muros (TileMap) en el Inspector
@export_flags_2d_physics var mascara_paredes = 1 

# --- VARIABLES INTERNAS ---
var direccion = Vector2.ZERO
var contador_actual = 0     
var scene_ref: PackedScene  



@onready var animacion_pinchos = $AnimatedSprite2D

func _ready() -> void:
	animacion_pinchos.play("pinchos")
	animacion_pinchos.animation_finished.connect(queue_free)
	
	if contador_actual < max_pinchos:
		crear_siguiente_pincho()

func crear_siguiente_pincho():
	await get_tree().create_timer(delay_entre_olas).timeout
	
	if not is_instance_valid(self): return

	# Calculamos dónde debería ir el siguiente pincho
	var pos_objetivo = global_position + (direccion * separacion)

	# --- LÓGICA ANTI-MUROS ---
	# Accedemos al estado físico del mundo
	var space_state = get_world_2d().direct_space_state
	
	# Creamos una consulta de rayo (RayCast) desde el centro actual hasta el objetivo
	var query = PhysicsRayQueryParameters2D.create(global_position, pos_objetivo)
	query.collision_mask = mascara_paredes # Solo detectamos lo que definas como muro
	
	# Lanzamos el rayo
	var resultado = space_state.intersect_ray(query)

	# Si el rayo choca con algo (el muro), detenemos la creación
	if resultado:
		return 
	# -------------------------

	if scene_ref:
		var siguiente = scene_ref.instantiate()
		
		siguiente.global_position = pos_objetivo # Usamos la pos calculada antes
		siguiente.direccion = direccion
		siguiente.scene_ref = scene_ref
		siguiente.contador_actual = contador_actual + 1
		siguiente.scale.x = scale.x 
		
		# IMPORTANTE: Pasar la máscara al siguiente para que él también sepa qué es un muro
		siguiente.mascara_paredes = mascara_paredes 
		
		get_parent().add_child(siguiente)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		if body.has_method("recibir_dano"):
			var fuerza_empuje = 200.0
			body.recibir_dano(daño, direccion, fuerza_empuje)
