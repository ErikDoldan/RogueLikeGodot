extends CanvasLayer

@onready var sfx_compra = $SfxCompra
@onready var sfx_error = $SfxError

var currItem = 0
var select = 0
var tween: Tween # Variable para controlar la animación del corazón

func _ready() -> void:
	# Al abrir la tienda, cargamos el primer objeto de la lista
	switchItem(0)

func _on_salir_pressed() -> void:
	# Cierra la tienda con animación y REANUDA el juego
	get_node("Anim").play("TransicionOut")
	get_tree().paused = false

# --- FUNCIÓN PRINCIPAL: MOSTRAR OBJETOS ---
func switchItem(select):
	# 1. Si te pasas del último, vuelves al primero (y al revés)
	if select < 0:
		select = VariablesGlobales.items.size() - 1
	elif select >= VariablesGlobales.items.size():
		select = 0

	# Limpiamos animaciones anteriores
	if tween:
		tween.kill()

	# 2. Actualizamos la imagen y textos del objeto
	for i in range(VariablesGlobales.items.size()):
		if select == i:
			currItem = select
			
			# Ponemos la animación correcta
			var sprite = get_node("Control/AnimatedSprite2D")
			sprite.play(VariablesGlobales.items[currItem]["Name"])
			
			# Ponemos un tamaño base a las imagenes
			var final_scale = Vector2(6, 6)
			sprite.scale = final_scale

			# Si la imagen es gigante, la reducimos automáticamente para que quepa en el recuadro
			var tex = sprite.sprite_frames.get_frame_texture(VariablesGlobales.items[currItem]["Name"], 0)
			if tex.get_width() > 100 or tex.get_height() > 100:
				var s = 100.0 / max(tex.get_width(), tex.get_height())
				final_scale = Vector2(s, s)
				sprite.scale = final_scale

			# Actualizamos Nombre, Descripción y Precio
			get_node("Control/Name").text = VariablesGlobales.items[currItem]["Name"]
			get_node("Control/Desc").text = VariablesGlobales.items[currItem]["Des"]
			get_node("Control/Desc").text += "\n\nValor: "+str(VariablesGlobales.items[currItem]["Cost"])

			# Si es el "Corazón", hacemos que lata usando código (Tween)
			if VariablesGlobales.items[currItem]["Name"] == "Corazón de cristal":
				tween = create_tween().set_loops()
				tween.tween_property(sprite, "scale", final_scale * 1.2, 0.15).set_trans(Tween.TRANS_BACK)
				tween.tween_property(sprite, "scale", final_scale, 0.15)
				tween.tween_interval(0.4)
			
	# 3. Comprobamos estado del botón (¿Podemos comprar?)
	var limite = VariablesGlobales.items[currItem]["Limit"]
	var cantidad_actual = 0
	
	# Miramos en el inventario cuántos tenemos ya
	for i in VariablesGlobales.inventory:
		if VariablesGlobales.inventory[i]["Name"] == VariablesGlobales.items[currItem]["Name"]:
			cantidad_actual = VariablesGlobales.inventory[i]["Count"]
	
	var btn = get_node("Control/Buy") 
	
	# CASO A: Inventario lleno -> Bloqueamos botón
	if cantidad_actual >= limite:
		btn.disabled = true
		btn.text = "Agotado"
		btn.modulate = Color(1, 1, 1) # Color normal
	# CASO B: Hay hueco -> Habilitamos botón
	else:
		btn.disabled = false
		btn.text = "Comprar"
		
		# Si no tienes dinero, pintamos el botón de ROJO
		if VariablesGlobales.monedas >= VariablesGlobales.items[currItem]["Cost"]:
			btn.modulate = Color(1, 1, 1)
		else:
			btn.modulate = Color(1, 0.3, 0.3)

# Botones flecha izquierda/derecha
func _on_prev_pressed() -> void:
	switchItem(currItem-1)

func _on_next_pressed() -> void:
	switchItem(currItem+1)


# --- LÓGICA DE COMPRA ---
func _on_buy_pressed() -> void:
	# 1. Comprobar Límites
	var item_data = VariablesGlobales.items[currItem]
	var limite = item_data["Limit"]
	var nombre = item_data["Name"]
	var precio = item_data["Cost"]
	
	var cantidad_actual_check = 0
	for i in VariablesGlobales.inventory:
		if VariablesGlobales.inventory[i]["Name"] == nombre:
			cantidad_actual_check = VariablesGlobales.inventory[i]["Count"]
	
	# Si ya tienes el máximo, pitido de error y salimos
	if cantidad_actual_check >= limite:
		if sfx_error: sfx_error.play()
		return 

	# 2. Comprobar Dinero
	if VariablesGlobales.monedas >= precio:
		# --- ÉXITO: COBRAR Y SONIDO ---
		if sfx_compra: sfx_compra.play()
		VariablesGlobales.monedas -= precio
		# ------------------------------
		
		var hasItem = false
		for i in VariablesGlobales.inventory:
			if VariablesGlobales.inventory[i]["Name"] == nombre:
				VariablesGlobales.inventory[i]["Count"] += 1
				hasItem = true
				break
		
		if not hasItem:
			var tempDic = item_data.duplicate()
			tempDic["Count"] = 1
			VariablesGlobales.inventory[VariablesGlobales.inventory.size()] = tempDic

		if nombre == "Llave":
			VariablesGlobales.llaves += 1
		
		elif nombre == "Corazón de cristal":
			VariablesGlobales.modificar_vida(1)
		elif nombre == "Corazon2":
			VariablesGlobales.modificar_vida(2)

		
		# Actualizar
		switchItem(currItem)
		get_tree().call_group("HUD", "actualizar_todo")
		
	else:
		# --- ERROR: NO HAY DINERO ---
		if sfx_error: sfx_error.play()
		print("No tienes suficiente dinero")
