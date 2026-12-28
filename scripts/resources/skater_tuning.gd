extends Resource
class_name SkaterTuning

## Ground movement
@export var max_speed: float = 14.0
@export var acceleration: float = 18.0
@export var launch_accel_mult: float = 2.4 # extra acceleration multiplier applied near a standstill
@export var launch_speed_threshold: float = 5.0 # speed at which the launch-burst fully fades to base acceleration
@export var friction: float = 10.0
@export var brake_deceleration: float = 22.0
@export var turn_rate_base: float = 10.0 # rad/s at a standstill -- near-instant snap toward the input direction
@export var turn_rate_min_factor: float = 0.22 # turning authority retained at max speed (carving)
@export var reverse_brake_dot: float = -0.55 # input this far against current motion brakes instead of steering
@export var velocity_catchup_rate: float = 8.0 # how fast velocity reconciles to facing
@export var turn_ease: float = 10.0 # rad/s^2, smooths raw turn input before it drives yaw
@export var turn_lean_max_deg: float = 20.0 # max visual bank angle while turning on the ground

## Handbrake (dedicated instant-stop button, distinct from the reverse-input brake)
@export var handbrake_deceleration: float = 46.0 # much stronger than brake_deceleration -- a deliberate emergency stop
@export var handbrake_punch_min_speed: float = 3.0 # minimum speed at press-time to trigger the skid dust/trauma punch

## Drifting (powerslide)
@export var drift_min_speed: float = 5.0 # minimum speed required to start a drift
@export var drift_turn_rate_mult: float = 1.7 # turn authority multiplier while drifting
@export var drift_velocity_catchup_rate: float = 1.2 # much slower than velocity_catchup_rate, so the body can point away from the travel direction
@export var drift_friction: float = 4.0 # extra speed scrub while drifting, on top of normal friction
@export var drift_lean_max_deg: float = 32.0 # max visual bank angle while drifting
@export var drift_release_boost: float = 4.0 # speed added on release, scaled by how much slide angle was built up

## Air / gravity
@export var gravity: float = 26.0
@export var max_fall_speed: float = 40.0
@export var jump_velocity: float = 10.0
@export var jump_forward_boost: float = 2.0
@export var air_control: float = 20.0
@export var air_max_speed: float = 16.0
@export var air_turn_factor: float = 0.4 # fraction of turn_rate_base applied while airborne
@export var air_jumps_max: int = 1 # extra jumps available while airborne (double jump)
@export var air_jump_velocity: float = 8.5 # upward speed of the mid-air jump
@export var coyote_time: float = 0.15
@export var jump_buffer_time: float = 0.15
@export var landing_dust_min_fall_speed: float = 12.0
@export var jump_cut_multiplier: float = 0.45 # velocity.y is multiplied by this if jump is released while still rising
@export var gravity_fall_mult: float = 1.6 # extra gravity while falling, for a snappier arc
@export var apex_gravity_mult: float = 0.6 # reduced gravity near the top of the arc, for a brief hang
@export var apex_threshold: float = 2.0 # |velocity.y| below this counts as "near the apex"

## Impact
@export var ram_impact_threshold: float = 5.0 # horizontal speed that must be lost in one frame to count as ramming a wall
@export var ram_bounce_factor: float = 0.6 # fraction of lost speed returned as bounce-back
@export var hitstop_duration: float = 0.05 # seconds of near-frozen time.time_scale on a hard impact
@export var hitstop_scale: float = 0.05 # time.time_scale during hitstop

## Grinding
@export var grind_min_speed: float = 4.0
@export var grind_catch_dot: float = 0.4 # min alignment of velocity with rail tangent to catch
@export var grind_hover_height: float = 0.55
@export var grind_accel: float = 6.0
@export var grind_friction: float = 3.0 # deceleration toward grind_min_speed when not pumping
@export var grind_snap_time: float = 0.12 # seconds to blend into the rail-locked position on catch
@export var grind_pop_velocity: float = 7.0

## Wall-riding (held on the drift button, so catch thresholds can be generous)
@export var wallride_max_time: float = 3.0
@export var wallride_gravity_factor: float = 0.35
@export var wallride_min_speed: float = 4.5 # minimum speed to CATCH a wall
@export var wallride_exit_speed: float = 2.5 # riding ends only below this -- lower than catch (hysteresis, no flicker)
@export var wallride_kick_push: float = 8.0
@export var wallride_kick_up: float = 9.0
@export var wallride_max_approach_dot: float = 0.8 # how head-on the wall can be hit and still catch (1 = any angle)
@export var wallride_reentry_cooldown: float = 0.35 # seconds after leaving a wall before another can be caught
@export var wallride_ground_pop: float = 2.5 # upward hop applied when catching a wall from the ground

## Camera
@export var camera_mouse_sensitivity: float = 0.0035
@export var camera_base_fov: float = 72.0
@export var camera_max_fov: float = 88.0
