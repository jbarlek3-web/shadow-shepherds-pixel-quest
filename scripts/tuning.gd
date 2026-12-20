class_name Tuning
extends RefCounted
## Every gameplay tuning value lives here — no magic numbers in logic.
## Units: meters and seconds, y up (same as the level data). One block = 1 m = PX pixels.
## Gameplay code works in meters; nodes live in pixels (y down). Convert with px() / m().

# --- Player movement -------------------------------------------------------
const GRAVITY_UP := 38.0          ## gravity while rising with jump held
const GRAVITY_DOWN := 62.0        ## gravity while falling (snappier arcs)
const MAX_FALL := 28.0
const JUMP_CUT := 0.45            ## vy multiplier when jump is released early
const COYOTE := 0.10
const JUMP_BUFFER := 0.13
const ACCEL_GROUND := 62.0
const ACCEL_AIR := 38.0
const DECEL_GROUND := 55.0
const TURN_BOOST := 1.6           ## extra accel when reversing direction
const PLAYER_HALF := Vector2(0.5, 0.5)   ## collision half extents (x, y)
const PLAYER_DEPTH := 0.7

# --- Abilities ---------------------------------------------------------------
const DASH_SPEED := 24.0
const DASH_TIME := 0.22
const DASH_COOLDOWN := 0.9
const BARK_RADIUS := 5.5
const BARK_COOLDOWN := 1.3
const POUND_HANG := 0.12          ## brief hover before the slam
const POUND_SPEED := 30.0
const POUND_RADIUS := 2.4
const SWAP_COOLDOWN := 0.45

# --- Combat / damage ---------------------------------------------------------
const STOMP_BOUNCE := 12.5
const STOMP_BOUNCE_HELD := 17.0
const INVULN := 1.6
const KNOCKBACK := Vector2(7.0, 9.0)
const HURT_STUN := 0.25
const DEATH_HOP := 15.0
const DEATH_DELAY := 1.8
const STOMP_CHAIN_SCORES := [100, 200, 400, 800, 1000, 2000, 4000, 8000]

# --- Pickups / power-ups -----------------------------------------------------
const BEEF_TIME := 8.0
const BEEF_SPEED_MUL := 1.35
const BONES_PER_LIFE := 100
const MAX_HEARTS := 3
const START_LIVES := 3

# --- Props -------------------------------------------------------------------
const SPRING_VEL := 26.0
const SPRING_VEL_HELD := 30.0
const CRUMBLE_DELAY := 0.45
const CRUMBLE_RESPAWN := 3.0
const BLOCK_BUMP_TIME := 0.16
const BLOCK_BUMP_HEIGHT := 0.35

# --- Enemies -----------------------------------------------------------------
const ENEMY_GRAVITY := 40.0
const ROOMBA_DETECT := 8.0
const ROOMBA_GIVE_UP := 12.0
const ROOMBA_VERTICAL := 2.5
const ROOMBA_ALERT := 0.4
const ROOMBA_CHASE_MUL := 1.9
const BUNNY_HOP_VEL := 10.0
const BUNNY_HOP_EVERY := 1.1

# --- Boss --------------------------------------------------------------------
const BOSS_HP := 3
const BOSS_WALK := 3.2
const BOSS_CHARGE := 10.0
const BOSS_WINDUP := 0.75
const BOSS_STUN := 2.4
const BOSS_BARK_STUN := 1.4
const BOSS_THROW_EVERY := 2.2
const LETTER_GRAVITY := 18.0
const LETTER_POOL := 12

# --- Camera ------------------------------------------------------------------
const CAM_HEIGHT := 4.4           ## camera centre sits this far above the floor the dog stands on
const CAM_LOOK_AHEAD := 3.2
const CAM_FOLLOW_X := 6.0         ## exponential follow rates (1/s)
const CAM_FOLLOW_Y := 3.5

# --- Scoring -----------------------------------------------------------------
const SCORE_BONE := 10
const SCORE_BRICK := 50
const SCORE_TAG := 1000
const SCORE_POWERUP := 500
const TIME_BONUS_PAR := 240.0     ## seconds; bonus = (par - time) * 10, floored at 0

# --- World scale ---------------------------------------------------------------
const PX := 48.0                  ## pixels per meter (one block)


## meters (y up) -> pixels (y down)
static func px(m: Vector2) -> Vector2:
	return Vector2(m.x * PX, -m.y * PX)


## pixels (y down) -> meters (y up)
static func m(p: Vector2) -> Vector2:
	return Vector2(p.x / PX, -p.y / PX)
