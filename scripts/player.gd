class_name Player extends CharacterBody2D

signal laser_shot(laser)
signal died

@export var acceleration := 10.0
@export var max_speed := 350.0
@export var rotation_speed := 250.0

@onready var muzzle = $Muzzle
@onready var sprite = $Sprite2D
@onready var cshape = $CollisionShape2D
@onready var muzzle_flash = $Muzzle/MuzzleFlash
@onready var hit_effect = $HitEffect
@onready var laser_beam_glow = $LaserBeamGlow
@onready var laser_beam_outer = $LaserBeamOuter
@onready var laser_beam_core = $LaserBeamCore
@onready var laser_beam_center = $LaserBeamCenter

var laser_scene = preload("res://scenes/laser.tscn")

var shoot_cd = false
var rate_of_fire = 0.20

var alive := true

func _process(delta):
	if !alive: return
	
	if Input.is_action_pressed("shoot"):
		if !shoot_cd:
			shoot_cd = true
			shoot_laser()
			await get_tree().create_timer(rate_of_fire).timeout
			shoot_cd = false

func _physics_process(delta):
	if !alive: return
	
	var input_vector := Vector2(0, Input.get_axis("move_forward", "move_backward"))
	
	velocity += input_vector.rotated(rotation) * acceleration
	velocity = velocity.limit_length(max_speed)
	
	if Input.is_action_pressed("rotate_right"):
		rotate(deg_to_rad(rotation_speed*delta))
	if Input.is_action_pressed("rotate_left"):
		rotate(deg_to_rad(-rotation_speed*delta))
	
	if input_vector.y == 0:
		velocity = velocity.move_toward(Vector2.ZERO, 3)
	
	move_and_slide()
	
	var screen_size = get_viewport_rect().size
	if global_position.y < 0:
		global_position.y = screen_size.y
	elif global_position.y > screen_size.y:
		global_position.y = 0
	if global_position.x < 0:
		global_position.x = screen_size.x
	elif global_position.x > screen_size.x:
		global_position.x = 0

func shoot_laser():
	var space_state = get_world_2d().direct_space_state

	var start_pos = muzzle.global_position
	var end_pos = start_pos + Vector2(0, -2000).rotated(rotation)

	var query = PhysicsRayQueryParameters2D.create(start_pos, end_pos)
	query.exclude = [self]
	query.collision_mask = 4
	query.collide_with_areas = true

	var result = space_state.intersect_ray(query)

	var start_local = muzzle.position
	var end_local = start_local + Vector2(0, -2000)

	muzzle_flash.emitting = true

	if result:
		end_local = to_local(result.position)

		hit_effect.global_position = result.position
		hit_effect.emitting = true

		var collider = result.collider
		if collider is Asteroid:
			collider.explode()

	laser_beam_glow.points = [start_local, end_local]
	laser_beam_outer.points = [start_local, end_local]
	laser_beam_core.points = [start_local, end_local]
	laser_beam_center.points = [start_local, end_local]

	laser_beam_glow.visible = true
	laser_beam_outer.visible = true
	laser_beam_core.visible = true
	laser_beam_center.visible = true

	emit_signal("laser_shot", null)

	await get_tree().create_timer(0.08).timeout

	laser_beam_glow.visible = false
	laser_beam_outer.visible = false
	laser_beam_core.visible = false
	laser_beam_center.visible = false

func die():
	if alive==true:
		alive = false
		sprite.visible = false
		cshape.set_deferred("disabled", true)
		emit_signal("died")
		

func respawn(pos):
	if alive==false:
		alive = true
		global_position = pos
		velocity = Vector2.ZERO
		sprite.visible = true
		cshape.set_deferred("disabled", false)
