; =============================================================================
; PELICAN PEDAL EXPRESS 3D - Shared Global State & Function Prototypes
; =============================================================================

%ifndef STATE_INC
%define STATE_INC

%ifndef IN_MAIN
; --- Window & Timing ---
extern win_width
extern win_height
extern world_time
extern frame_dt
extern game_running

; --- Input Flags (dword 0/1) ---
extern key_up
extern key_down
extern key_left
extern key_right
extern key_jump
extern key_scoop
extern jump_pressed
extern spit_pressed
extern turbo_pressed
extern bell_pressed
extern trick_pressed
extern cam_pressed
extern mode_pressed
extern reset_pressed
extern tut_pressed
extern help_visible
extern autopilot_on
%endif

%ifndef IN_GAMEPLAY
; --- Game Mode, Tutorial & Score State ---
extern tutorial_stage
extern tutorial_progress
extern context_hint_id
extern game_over
extern zen_mode
extern cam_mode
extern score
extern high_score
extern deliveries_made
extern seals_completed
extern combo_count
extern combo_timer
extern shift_timer
extern banner_id
extern banner_timer
extern screen_shake

; --- Pelican & Bicycle State ---
extern bike_x
extern bike_y
extern bike_z
extern bike_vy
extern bike_yaw
extern bike_speed
extern bike_pitch
extern bike_lean
extern steer_angle
extern wheel_angle
extern crank_angle
extern bike_grounded
extern air_time
extern trick_spin
extern trick_active

extern wing_flap_phase
extern wing_spread
extern wing_stamina

extern beak_open
extern pouch_fish
extern pouch_golden
extern pouch_scale
extern pouch_jiggle
extern pouch_jiggle_vel

extern puffer_ready
extern turbo_timer
extern bell_wave_timer
extern bell_wave_x
extern bell_wave_y
extern bell_wave_z

; --- Camera Computed Pose ---
extern cam_x
extern cam_y
extern cam_z
extern cam_look_x
extern cam_look_y
extern cam_look_z

; --- Entity Arrays ---
extern ramps_data
extern rings_data
extern fish_data
extern seals_data
extern proj_data
extern foes_data
extern particles_data
extern props_data
extern lighthouse_angle

; --- gameplay.asm Exports ---
extern reset_game_session
extern update_gameplay
extern spawn_burst_particles
%endif

%ifndef IN_MATH3D
; --- math3d.asm Exports ---
extern sin_f
extern cos_f
extern sincos_f
extern atan2_f
extern clamp_f
extern lerp_f
extern dist2d_f
extern rand_unit_f
extern rand_signed_f
extern setup_perspective
extern setup_lookat
extern get_terrain_height
extern get_surface_height
extern solve_2bone_ik
%endif

%ifndef IN_PRIMITIVES
; --- primitives.asm Exports ---
extern set_color_rgb
extern set_color_rgba
extern draw_box
extern draw_sphere
extern draw_ellipsoid
extern draw_cylinder_y
extern draw_cone_y
extern draw_limb_segment
extern draw_torus_wheel
extern draw_ring_3d
extern draw_shadow_disc
%endif

%ifndef IN_PELICAN_BIKE
; --- pelican_bike.asm Exports ---
extern render_pelican_and_bike
extern render_beak_fpv_overlay
%endif

%ifndef IN_WORLD
; --- world.asm Exports ---
extern init_world_layout
extern render_world_3d
extern render_entities_3d
%endif

%ifndef IN_HUD
; --- hud.asm Exports ---
extern render_hud_2d
%endif

%endif
