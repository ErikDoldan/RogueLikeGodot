extends CanvasLayer

@onready var contenedor = $ContenedorBotones
@onready var advertencia = $PanelAdvertencia

var settings_scene = load("res://Escenas/settings_menu.tscn") 

func _ready():
	visible = false
	advertencia.visible = false
	GestorSonidos.conectar_botones_de(self)
func _input(event):
	if event.is_action_pressed("ui_cancel"): # ESC
		if advertencia.visible:
			_on_btn_no_pressed()
			return
		
		var ajustes = get_node_or_null("AjustesAbiertos")
		if ajustes:
			ajustes.queue_free()
			contenedor.visible = true
			return
		alternar()

func alternar():
	var pausa = !get_tree().paused
	get_tree().paused = pausa
	visible = pausa
	
	if visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		contenedor.visible = true
	else:
		# Input.mouse_mode = Input.MOUSE_MODE_CAPTURED # Descomenta si es un FPS
		pass

# --- BOTONES PRINCIPALES ---
func _on_btn_continuar_pressed():
	alternar()

var volumen_original_db
var modo_pantalla_original
var controles_originales
var se_han_guardado_cambios = false

func _on_btn_ajustes_pressed():
	contenedor.visible = false
	
	# 1. TOMAR LA FOTO (SNAPSHOT) ANTES DE ABRIR NADA
	# Guardamos cómo está el juego AHORA MISMO
	var bus_index = AudioServer.get_bus_index("Master")
	volumen_original_db = AudioServer.get_bus_volume_db(bus_index)
	modo_pantalla_original = DisplayServer.window_get_mode()
	controles_originales = VariablesGlobales.tipo_controles_guardado # O la variable que uses
	
	# Reseteamos la bandera de guardado
	se_han_guardado_cambios = false
	
	# 2. INSTANCIAR LOS AJUSTES
	var s = settings_scene.instantiate()
	s.name = "AjustesAbiertos"
	if "es_menu_pausa" in s:
		s.es_menu_pausa = true
	add_child(s)
	
	# 3. ESPIAR EL PROCESO DE GUARDADO (Truco Pro)
	# Buscamos el nodo HTTP dentro de la escena instanciada para saber si guardó con éxito
	var nodo_http = s.find_child("HTTP_SaveSettings", true, false)
	if nodo_http:
		# Conectamos su señal para saber si el guardado fue exitoso (código 200)
		nodo_http.request_completed.connect(func(_res, code, _h, _b): 
			if code == 200:
				se_han_guardado_cambios = true
				print("Menú Pausa detectó: ¡Se han guardado cambios!")
		)
	
	# 4. RESTAURAR AL CERRAR (Si no se guardó)
	# Usamos tree_exiting en lugar de tree_exited para tener acceso a los datos antes de morir del todo
	s.tree_exiting.connect(func():
		# Volvemos a mostrar los botones del menú pausa
		if visible: 
			contenedor.visible = true
			
		# LA LOGICA DE REVERTIR:
		if not se_han_guardado_cambios:
			print("Cerrando sin guardar: Restaurando valores originales...")
			
			# A) Restaurar Volumen
			AudioServer.set_bus_volume_db(bus_index, volumen_original_db)
			
			# B) Restaurar Pantalla
			DisplayServer.window_set_mode(modo_pantalla_original)
			# Si estabas en windowed, quizás quieras forzar el tamaño/centrado aquí también
			if modo_pantalla_original == DisplayServer.WINDOW_MODE_WINDOWED:
				DisplayServer.window_set_size(Vector2i(1280, 720)) 
			
			# C) Restaurar Controles
			if controles_originales != VariablesGlobales.tipo_controles_guardado:
				VariablesGlobales.actualizar_input_map(controles_originales)
	)
func _on_btn_salir_pressed():
	contenedor.visible = false
	advertencia.visible = true

func _on_btn_si_pressed():
	get_tree().paused = false
	GestorMúsica.poner_musica_menu()
	get_tree().change_scene_to_file("res://Escenas/menupartidas.tscn")

func _on_btn_no_pressed():
	advertencia.visible = false
	contenedor.visible = true
