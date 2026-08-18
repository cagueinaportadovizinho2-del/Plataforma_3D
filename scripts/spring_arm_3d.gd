# Nome do arquivo: camera_follow.gd
extends SpringArm3D

@export var mouse_sensitivity = 0.2  # Sensibilidade do mouse
@export var follow_speed = 5.0      # Velocidade de transição da câmera

var camera_rotation_x = 0.0
var camera_rotation_y = 0.0

func _ready():
	# Captura o mouse para a janela do jogo
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _input(event):
	# Movimento da câmera com o mouse
	if event is InputEventMouseMotion:
		camera_rotation_y += event.relative.x * mouse_sensitivity
		camera_rotation_x -= event.relative.y * mouse_sensitivity
		
		# Limita a rotação vertical para evitar que a câmera vire de ponta-cabeça
		camera_rotation_x = clamp(camera_rotation_x, -90, 90)

func _process(delta):
	# Aplica a rotação da câmera
	rotation_degrees.x = camera_rotation_x
	rotation_degrees.y = camera_rotation_y
	
	# Faz o player rotacionar no eixo Y para onde a câmera está olhando
	# Para isso, o SpringArm3D deve ser filho do player, como na estrutura acima
	owner.rotation.y = lerp_angle(owner.rotation.y, rotation.y, delta * follow_speed)
