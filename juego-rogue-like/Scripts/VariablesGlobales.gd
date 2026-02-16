extends Node

# --- VARIABLES DE JUGADOR ---
var PlayerBody: CharacterBody2D
var PlayerDmgZone: Area2D
var PlayerDmgAmount: int
var PlayerAlive = true
var PlayerRange = false
var PlayerIceballDmg: int 

# --- VARIABLES DE SISTEMA Y RED ---
var server_pid = -1
var session_token = ""  
var tipo_controles_guardado = "WASD" # Por defecto

var Boss_muerto = false
var tiempo = 0
var game_id_seleccionado = null
var stat_vida_base = 3
var stat_fuerza_base = 1
var stat_vida_actual = 3
var stat_fuerza_actual = 1
var monedas = 0
var llaves = 0
var nivel = 0
var premio_nivel = false
var premio_moneda = false
var cantidad_premio_moneda = 0
# --- DICCIONARIOS DE TECLAS (Movidos aquí para acceso global) ---
var keys_set_1 = {
	"move_up": KEY_W,
	"move_down": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"attack_melee": KEY_J,
	"attack_ranged": KEY_K,
	"interact": KEY_L
}

var keys_set_2 = {
	"move_up": KEY_UP,
	"move_down": KEY_DOWN,
	"move_left": KEY_LEFT,
	"move_right": KEY_RIGHT,
	"attack_melee": KEY_C,
	"attack_ranged": KEY_X,
	"interact": KEY_Z
}

# --- FUNCIÓN GLOBAL PARA CAMBIAR CONTROLES ---
func actualizar_input_map(tipo: String):
	tipo_controles_guardado = tipo # Guardamos el estado actual
	var map_to_use = {}
	
	if tipo == "WASD":
		map_to_use = keys_set_1
	elif tipo == "arrows":
		map_to_use = keys_set_2
	
	# Aplicamos los cambios al InputMap de Godot
	for action_name in map_to_use.keys():
		InputMap.action_erase_events(action_name)
		var new_event = InputEventKey.new()
		new_event.physical_keycode = map_to_use[action_name]
		InputMap.action_add_event(action_name, new_event)
		
	print("Controles actualizados globalmente a: ", tipo)

var items = {
	0:{
		"Name": "Corazón de cristal",
		"Des": "+1 Corazón extra",
		"Cost": 100,
		"Limit": 1,
		"Icon": "res://Sprites/Objetos/16x16 Health Heart Blue.png"
	},
	1:{
		"Name": "Espejo de cristal",
		"Des": "Refleja el daño",
		"Cost": 69,
		"Limit": 0,
		"Icon":"res://Sprites/Objetos/part.png"
	},
	2:{
		"Name": "Espada de fuego",
		"Des": "Fuerza +1",
		"Cost": 10000,
		"Limit": 0,
		"Icon":"res://Sprites/Objetos/Swords_Unbacked.png"
	},
	3:{
		"Name": "Arco de fuego",
		"Des": "Fuerza +1",
		"Cost": 1000,
		"Limit": 0,
		"Icon":"res://Sprites/Objetos/Bows_Unbacked.png"
	},
	4:{
		"Name": "Llave",
		"Des": "Sirve para abir cofres o puertas",
		"Cost": 40,
		"Limit": 1,
		"Icon":"res://Sprites/Objetos/SILVER-key/Key 12 - SILVER - frame0000.png"
	},
	5:{
		"Name": "Corazon2",
		"Des": "+2 vidas",
		"Cost": 200,
		"Limit": 1,
		"Icon":"res://Sprites/Objetos/textura_corazon_lleno.png"
	},
}

var inventory = {
	0:{
		"Name": "Corazón de cristal",
		"Des": "+1 Corazón extra",
		"Cost": 100,
		"Count": 0
	},
	1:{
		"Name": "Corazon2",
		"Des": "+2 vidas",
		"Cost": 200,
		"Count": 0
	},
}
func obtener_vida_maxima_total():
	var extra = 0
	for slot in inventory:
		if inventory[slot]["Name"] == "Corazón de cristal":
			extra += inventory[slot]["Count"]
		if inventory[slot]["Name"] == "Corazon2":
			extra += (inventory[slot]["Count"]+1)
	return stat_vida_base + extra

func modificar_vida(cantidad):
	stat_vida_actual += cantidad
	var maximo = obtener_vida_maxima_total()
	
	if stat_vida_actual > maximo: stat_vida_actual = maximo
	if stat_vida_actual < 0: stat_vida_actual = 0
