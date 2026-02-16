extends CanvasLayer

@onready var contenedor_vida = $ControlTotal/ContenedorVida # ESTE ES EL GRID CONTAINER
@onready var label_tiempo = $ControlTotal/LabelTiempo
@onready var label_llaves = $ControlTotal/PanelDerecha/BoxLlaves/label_llaves
@onready var label_monedas = $ControlTotal/PanelDerecha/BoxMonedas/label_monedas
@onready var lista_objetos = $ControlTotal/ListaObjetos

# --- RUTAS DE PNGs ---
var ruta_corazon_lleno = "res://Sprites/Objetos/textura_corazon_lleno.png"
var ruta_corazon_vacio = "res://Sprites/Objetos/textura_corazon_vacio.png"
var ruta_corazon_azul = "res://Sprites/Objetos/16x16 Health Heart Blue.png"

func _ready():
	# Esperamos un frame para que la UI cargue sus tamaños
	await get_tree().process_frame
	actualizar_todo()

func _process(delta):
	VariablesGlobales.tiempo += delta
	var t = VariablesGlobales.tiempo
	label_tiempo.text = "%02d:%02d" % [int(t / 60), int(t) % 60]
	actualizar_todo()
func actualizar_todo():
	label_monedas.text = str(VariablesGlobales.monedas)
	label_llaves.text = str(VariablesGlobales.llaves)
	
	# -----------------------------------------------------------
	# 1. ACTUALIZAR CORAZONES (GRID CONTAINER)
	# -----------------------------------------------------------
	for h in contenedor_vida.get_children(): h.queue_free()
	
	var max_vida = VariablesGlobales.obtener_vida_maxima_total()
	var vida_actual = VariablesGlobales.stat_vida_actual
	var vida_base = VariablesGlobales.stat_vida_base 
	
	for i in range(max_vida):
		var corazon = TextureRect.new()
		
		# --- LÓGICA DE TEXTURAS (ROJO / AZUL / VACÍO) ---
		if i < vida_actual:
			if i >= vida_base:
				corazon.texture = load(ruta_corazon_azul)
			else:
				corazon.texture = load(ruta_corazon_lleno)
		else:
			corazon.texture = load(ruta_corazon_vacio)
		
		# --- CONFIGURACIÓN CRÍTICA PARA EL GRID CONTAINER ---
		
		# 1. Tamaño Mínimo: Obligatorio para que el Grid no lo aplaste.
		# Ajusta (32, 32) al tamaño real que quieres que tengan los corazones en pantalla.
		corazon.custom_minimum_size = Vector2(90, 90) 
		
		# 2. Modo de Expansión: IGNORAR TAMAÑO para obedecer al custom_minimum_size
		corazon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		
		# 3. Stretch Mode: Mantener aspecto para que no se deforme
		corazon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		
		contenedor_vida.add_child(corazon)

	# -----------------------------------------------------------
	# 2. ACTUALIZAR LISTA OBJETOS
	# -----------------------------------------------------------
	for h in lista_objetos.get_children(): h.queue_free()
	
	for slot in VariablesGlobales.inventory:
		var item = VariablesGlobales.inventory[slot]
		if item["Name"] != "Llave" and item["Name"] != "Corazón de cristal" and item["Name"] != "Corazon2":
			var icono = TextureRect.new()
			if item.has("Icon"):
				icono.texture = load(item["Icon"])
			icono.custom_minimum_size = Vector2(32, 32)
			icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			lista_objetos.add_child(icono)
