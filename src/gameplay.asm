; =============================================================================
; gameplay.asm - Pelican Bicycle Physics, Wing-Gliding, Beak Scooping,
;                Inflatable Pouch Jiggle/Mass, Puffer-Jet Hydroplaning,
;                Hungry Seal Deliveries, Crabs, Pirate Seagulls & AI Autopilot
; Pure Intel-syntax x86-64 NASM Assembly
; =============================================================================
default rel
%define IN_GAMEPLAY

%include "constants.inc"
%include "state.inc"

extern sinf
extern cosf
extern atan2f

section .bss
    alignb 16
    ; --- Global Game & Player State ---
    global tutorial_stage, tutorial_progress, context_hint_id
    global game_over, zen_mode, cam_mode
    global score, high_score, deliveries_made, seals_completed
    global combo_count, combo_timer, shift_timer
    global banner_id, banner_timer, screen_shake

    global bike_x, bike_y, bike_z, bike_vy
    global bike_yaw, bike_speed, bike_pitch, bike_lean
    global steer_angle, wheel_angle, crank_angle
    global bike_grounded, air_time, trick_spin, trick_active
    global wing_flap_phase, wing_spread, wing_stamina
    global beak_open, pouch_fish, pouch_golden, pouch_scale
    global pouch_jiggle, pouch_jiggle_vel
    global puffer_ready, turbo_timer
    global bell_wave_timer, bell_wave_x, bell_wave_y, bell_wave_z
    global cam_x, cam_y, cam_z, cam_look_x, cam_look_y, cam_look_z
    global lighthouse_angle

    global ramps_data, rings_data, fish_data, seals_data
    global proj_data, foes_data, particles_data, props_data

    tutorial_stage      resd 1
    tutorial_progress   resd 1
    context_hint_id     resd 1
    game_over           resd 1
    zen_mode            resd 1
    cam_mode            resd 1
    score               resd 1
    high_score          resd 1
    deliveries_made     resd 1
    seals_completed     resd 1
    combo_count         resd 1
    combo_timer         resd 1
    shift_timer         resd 1
    banner_id           resd 1
    banner_timer        resd 1
    screen_shake        resd 1

    bike_x              resd 1
    bike_y              resd 1
    bike_z              resd 1
    bike_vy             resd 1
    bike_yaw            resd 1
    bike_speed          resd 1
    bike_pitch          resd 1
    bike_lean           resd 1
    steer_angle         resd 1
    wheel_angle         resd 1
    crank_angle         resd 1
    bike_grounded       resd 1
    air_time            resd 1
    trick_spin          resd 1
    trick_active        resd 1

    wing_flap_phase     resd 1
    wing_spread         resd 1
    wing_stamina        resd 1

    beak_open           resd 1
    pouch_fish          resd 1
    pouch_golden        resd 1
    pouch_scale         resd 1
    pouch_jiggle        resd 1
    pouch_jiggle_vel    resd 1

    puffer_ready        resd 1
    turbo_timer         resd 1
    bell_wave_timer     resd 1
    bell_wave_x         resd 1
    bell_wave_y         resd 1
    bell_wave_z         resd 1

    cam_x               resd 1
    cam_y               resd 1
    cam_z               resd 1
    cam_look_x          resd 1
    cam_look_y          resd 1
    cam_look_z          resd 1
    lighthouse_angle    resd 1
    next_seal_idx       resd 1
    cam_initialized     resd 1

    alignb 16
    ramps_data          resb (MAX_RAMPS * RAMP_STRIDE)
    rings_data          resb (MAX_RINGS * RING_STRIDE)
    fish_data           resb (MAX_FISH * FISH_STRIDE)
    seals_data          resb (MAX_SEALS * SEAL_STRIDE)
    proj_data           resb (MAX_PROJ * PROJ_STRIDE)
    foes_data           resb (MAX_FOES * FOE_STRIDE)
    particles_data      resb (MAX_PARTICLES * PART_STRIDE)
    props_data          resb (MAX_PROPS * PROP_STRIDE)

section .data
    align 16
    g_zero              dd 0.0
    g_one               dd 1.0
    g_neg_one           dd -1.0
    g_half              dd 0.5
    g_two               dd 2.0
    g_pi                dd 3.14159265
    g_two_pi            dd 6.28318531
    g_rad2deg           dd 57.2957795

    ; 6 Hungry Seal Delivery Stations: (x, z, yaw_deg) facing the track/pier!
    seal_presets:
        dd  62.5,  32.0, -115.0     ; 0: NE Lighthouse Cove Dock (right after Ramp 0!)
        dd  -8.0,  62.0,  175.0     ; 1: North Harbor Pier
        dd -62.5,  14.0,   80.0     ; 2: West Sunset Beach
        dd -42.0, -46.0,   42.0     ; 3: SW Palm Point
        dd  20.0, -60.0,  -20.0     ; 4: South Sandy Bay
        dd   5.5,   0.0,  -90.0     ; 5: Central Lagoon Pier Bridge VIP Seal!

section .text
    global reset_game_session
    global update_gameplay
    global spawn_burst_particles

; -----------------------------------------------------------------------------
; Helper: trigger_banner(int id [edi], float duration [xmm0])
; -----------------------------------------------------------------------------
trigger_banner:
    mov   [banner_id], edi
    movss [banner_timer], xmm0
    ret

; -----------------------------------------------------------------------------
; Helper: add_score_combo(int base_pts [edi])
; Multiplies base_pts by max(1, combo_count), updates high_score, refreshes combo!
; -----------------------------------------------------------------------------
add_score_combo:
    mov  eax, [combo_count]
    cmp  eax, 1
    jge  .mult_ok
    mov  eax, 1
.mult_ok:
    cmp  eax, 8
    jle  .cap_ok
    mov  eax, 8
.cap_ok:
    imul eax, edi
    add  [score], eax
    mov  ecx, [score]
    cmp  ecx, [high_score]
    jle  .hs_ok
    mov  [high_score], ecx
.hs_ok:
    mov  eax, __float32__(4.5)
    mov  [combo_timer], eax
    ret

; -----------------------------------------------------------------------------
; void spawn_burst_particles(float x [xmm0], float y [xmm1], float z [xmm2],
;                            float r [xmm3], float g [xmm4], float b [xmm5],
;                            int count [edi])
; -----------------------------------------------------------------------------
spawn_burst_particles:
    push rbp
    mov  rbp, rsp
    sub  rsp, 64
    mov  [rbp - 40], rbx
    mov  [rbp - 48], r12
    mov  [rbp - 56], r13

    movss [rbp - 4],  xmm0      ; x
    movss [rbp - 8],  xmm1      ; y
    movss [rbp - 12], xmm2      ; z
    movss [rbp - 16], xmm3      ; r
    movss [rbp - 20], xmm4      ; g
    movss [rbp - 24], xmm5      ; b
    mov   r12d, edi             ; count remaining

    lea  rbx, [particles_data]
    xor  r13d, r13d
.find_slot:
    cmp  r12d, 0
    jle  .burst_done
    cmp  r13d, MAX_PARTICLES
    jge  .burst_done

    movss xmm0, [rbx + 40]      ; life <= 0?
    ucomiss xmm0, [g_zero]
    ja    .next_slot

    ; Activate particle!
    movss xmm0, [rbp - 4]
    movss [rbx + 0], xmm0
    movss xmm0, [rbp - 8]
    movss [rbx + 4], xmm0
    movss xmm0, [rbp - 12]
    movss [rbx + 8], xmm0

    call rand_signed_f
    mov  eax, __float32__(5.5)
    movd xmm1, eax
    mulss xmm0, xmm1
    movss [rbx + 12], xmm0      ; vx

    call rand_unit_f
    mov  eax, __float32__(6.5)
    movd xmm1, eax
    mulss xmm0, xmm1
    mov  eax, __float32__(2.0)
    movd xmm1, eax
    addss xmm0, xmm1
    movss [rbx + 16], xmm0      ; vy

    call rand_signed_f
    mov  eax, __float32__(5.5)
    movd xmm1, eax
    mulss xmm0, xmm1
    movss [rbx + 20], xmm0      ; vz

    movss xmm0, [rbp - 16]
    movss [rbx + 24], xmm0
    movss xmm0, [rbp - 20]
    movss [rbx + 28], xmm0
    movss xmm0, [rbp - 24]
    movss [rbx + 32], xmm0

    mov  eax, __float32__(0.22)
    mov  [rbx + 36], eax        ; size
    mov  eax, __float32__(0.75)
    mov  [rbx + 40], eax        ; life
    mov  [rbx + 44], eax        ; max_life

    dec  r12d
.next_slot:
    add  rbx, PART_STRIDE
    inc  r13d
    jmp  .find_slot

.burst_done:
    mov  rbx, [rbp - 40]
    mov  r12, [rbp - 48]
    mov  r13, [rbp - 56]
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void reset_game_session(void)
; Resets player pelican, score, 90s express shift, fish schools, seals & rivals!
; -----------------------------------------------------------------------------
reset_game_session:
    push rbp
    mov  rbp, rsp
    sub  rsp, 48
    mov  [rbp - 32], rbx
    mov  [rbp - 40], r12

    mov  dword [game_over], 0
    mov  dword [score], 0
    mov  dword [deliveries_made], 0
    mov  dword [seals_completed], 0
    mov  dword [combo_count], 1
    mov  dword [combo_timer], 0
    mov  eax, __float32__(90.0)
    mov  [shift_timer], eax
    mov  dword [banner_id], BANNER_NONE
    mov  dword [banner_timer], 0
    mov  dword [screen_shake], 0
    mov  dword [tutorial_progress], 0
    mov  dword [context_hint_id], CTX_HINT_DEFAULT

    ; Place Pelican + Bike on East Coastal Road facing North (+Z)!
    mov  eax, __float32__(56.0)
    mov  [bike_x], eax
    mov  eax, __float32__(-20.0)
    mov  [bike_z], eax
    movss xmm0, [bike_x]
    movss xmm1, [bike_z]
    call get_surface_height
    movss [bike_y], xmm0

    mov  dword [bike_vy], 0
    mov  dword [bike_yaw], 0
    mov  dword [bike_speed], 0
    mov  dword [bike_pitch], 0
    mov  dword [bike_lean], 0
    mov  dword [steer_angle], 0
    mov  dword [wheel_angle], 0
    mov  dword [crank_angle], 0
    mov  dword [bike_grounded], 1
    mov  dword [air_time], 0
    mov  dword [trick_spin], 0
    mov  dword [trick_active], 0

    mov  dword [wing_flap_phase], 0
    mov  dword [wing_spread], 0
    mov  eax, __float32__(1.0)
    mov  [wing_stamina], eax

    mov  dword [beak_open], 0
    mov  dword [pouch_fish], 0
    mov  dword [pouch_golden], 0
    mov  dword [pouch_scale], 0
    mov  dword [pouch_jiggle], 0
    mov  dword [pouch_jiggle_vel], 0

    mov  dword [puffer_ready], 0
    mov  dword [turbo_timer], 0
    mov  dword [bell_wave_timer], 0
    mov  dword [cam_initialized], 0

    ; Clear projectiles & particles
    lea  rbx, [proj_data]
    xor  ecx, ecx
.clr_proj:
    cmp  ecx, MAX_PROJ
    jge  .clr_part_start
    mov  dword [rbx + 24], 0
    add  rbx, PROJ_STRIDE
    inc  ecx
    jmp  .clr_proj

.clr_part_start:
    lea  rbx, [particles_data]
    xor  ecx, ecx
.clr_part:
    cmp  ecx, MAX_PARTICLES
    jge  .init_seals
    mov  dword [rbx + 40], 0
    add  rbx, PART_STRIDE
    inc  ecx
    jmp  .clr_part

.init_seals:
    ; Initialize 6 Hungry Seal Delivery Stations (Seals #0 and #5 active initially!)
    lea  rbx, [seals_data]
    lea  r12, [seal_presets]
    xor  ecx, ecx
    mov  [rbp - 4], ecx
.seal_init_loop:
    mov  ecx, [rbp - 4]
    cmp  ecx, MAX_SEALS
    jge  .init_fish

    movss xmm0, [r12 + 0]
    movss [rbx + 0], xmm0       ; x
    movss xmm1, [r12 + 4]
    movss [rbx + 8], xmm1       ; z
    call get_surface_height
    movss [rbx + 4], xmm0       ; y

    movss xmm0, [r12 + 8]
    movss [rbx + 12], xmm0      ; yaw_deg
    mov   dword [rbx + 16], 0   ; active
    mov   dword [rbx + 20], 3   ; fish_needed = 3
    mov   dword [rbx + 24], 0   ; cheer_timer = 0
    mov   eax, [rbp - 4]
    and   eax, 1
    mov   [rbx + 28], eax       ; color_id

    add  rbx, SEAL_STRIDE
    add  r12, 12
    inc  dword [rbp - 4]
    jmp  .seal_init_loop

.init_fish:
    ; Activate Seal #0 (NE Lighthouse Cove) and Seal #5 (Central Pier Bridge)
    lea  rbx, [seals_data]
    mov  dword [rbx + 0 * SEAL_STRIDE + 16], 1
    mov  dword [rbx + 0 * SEAL_STRIDE + 28], 0
    mov  dword [rbx + 5 * SEAL_STRIDE + 16], 1
    mov  dword [rbx + 5 * SEAL_STRIDE + 28], 1
    mov  dword [next_seal_idx], 1

    ; Initialize 44 Collectible Fish!
    lea  rbx, [fish_data]
    xor  r12d, r12d
.fish_init_loop:
    cmp  r12d, MAX_FISH
    jge  .init_foes

    cvtsi2ss xmm0, r12d
    mov   eax, __float32__(0.75)
    movd  xmm1, eax
    mulss xmm0, xmm1
    movss [rbx + 20], xmm0      ; phase
    mov   dword [rbx + 28], 0   ; respawn_timer = 0

    cmp  r12d, 24
    jl   .ring_sardine
    cmp  r12d, 30
    jl   .bridge_sardine
    cmp  r12d, 38
    jl   .golden_flying
    jmp  .puffer_place

.ring_sardine:
    ; 24 Silver Sardines distributed around r=56 coastal road (starting right ahead of spawn!)
    mov  dword [rbx + 24], FISH_TYPE_SARDINE
    cvtsi2ss xmm0, r12d
    mov  eax, __float32__(0.261799) ; 2*PI / 24
    movd xmm1, eax
    mulss xmm0, xmm1
    mov  eax, __float32__(-0.18)    ; start right ahead of East road spawn!
    movd xmm1, eax
    addss xmm0, xmm1
    movss [rbp - 8], xmm0

    ; Slight radial weave (54..58m)
    mov  eax, r12d
    and  eax, 1
    cvtsi2ss xmm2, eax
    mov  eax, __float32__(3.0)
    movd xmm1, eax
    mulss xmm2, xmm1
    mov  eax, __float32__(54.5)
    movd xmm1, eax
    addss xmm2, xmm1
    movss [rbp - 12], xmm2

    movss xmm0, [rbp - 8]
    call cosf wrt ..plt
    mulss xmm0, [rbp - 12]
    movss [rbx + 12], xmm0      ; base_x
    movss [rbx + 0],  xmm0

    movss xmm0, [rbp - 8]
    call sinf wrt ..plt
    mulss xmm0, [rbp - 12]
    movss [rbx + 16], xmm0      ; base_z
    movss [rbx + 8],  xmm0
    jmp  .fish_set_y

.bridge_sardine:
    ; 6 Sardines leaping across the central wooden pier bridge (x = ±1.4, z = -20..+20)
    mov  dword [rbx + 24], FISH_TYPE_SARDINE
    mov  eax, r12d
    sub  eax, 24
    cvtsi2ss xmm0, eax
    mov  eax, __float32__(8.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    mov  eax, __float32__(-20.0)
    movd xmm1, eax
    addss xmm0, xmm1
    movss [rbx + 16], xmm0
    movss [rbx + 8],  xmm0
    xorps xmm0, xmm0
    movss [rbx + 12], xmm0
    movss [rbx + 0],  xmm0
    jmp  .fish_set_y

.golden_flying:
    ; 8 Golden Flying Fish high above ramps & across the lagoon sky-rings!
    mov  dword [rbx + 24], FISH_TYPE_GOLDEN
    mov  eax, r12d
    sub  eax, 30
    cmp  eax, 2
    jl   .lagoon_golden
    ; Above the 6 coastal wind-rings!
    sub  eax, 2
    imul eax, RING_STRIDE
    lea  rcx, [rings_data]
    add  rcx, rax
    movss xmm0, [rcx + 0]
    movss [rbx + 12], xmm0
    movss [rbx + 0],  xmm0
    movss xmm0, [rcx + 8]
    movss [rbx + 16], xmm0
    movss [rbx + 8],  xmm0
    movss xmm0, [rcx + 4]
    movss [rbx + 4],  xmm0
    jmp  .fish_next

.lagoon_golden:
    ; Over central lagoon (-8, 0) and (+8, 0) at y = 7.2
    cvtsi2ss xmm0, eax
    mov  eax, __float32__(16.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    mov  eax, __float32__(-8.0)
    movd xmm1, eax
    addss xmm0, xmm1
    movss [rbx + 12], xmm0
    movss [rbx + 0],  xmm0
    xorps xmm0, xmm0
    movss [rbx + 16], xmm0
    movss [rbx + 8],  xmm0
    mov  eax, __float32__(7.2)
    mov  [rbx + 4], eax
    jmp  .fish_next

.puffer_place:
    ; 6 Jet Pufferfish placed right before major ramps (starting at (56, -7) right ahead of player!)
    mov  dword [rbx + 24], FISH_TYPE_PUFFER
    mov  eax, r12d
    sub  eax, 38
    cvtsi2ss xmm0, eax
    mov  eax, __float32__(1.0471975) ; 2*PI / 6
    movd xmm1, eax
    mulss xmm0, xmm1
    mov  eax, __float32__(-0.12)
    movd xmm1, eax
    addss xmm0, xmm1
    movss [rbp - 8], xmm0

    call cosf wrt ..plt
    mov  eax, __float32__(56.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    movss [rbx + 12], xmm0
    movss [rbx + 0],  xmm0

    movss xmm0, [rbp - 8]
    call sinf wrt ..plt
    mov  eax, __float32__(56.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    movss [rbx + 16], xmm0
    movss [rbx + 8],  xmm0

.fish_set_y:
    movss xmm0, [rbx + 0]
    movss xmm1, [rbx + 8]
    call get_surface_height
    mov   eax, __float32__(1.1)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss [rbx + 4], xmm0

.fish_next:
    add  rbx, FISH_STRIDE
    inc  r12d
    jmp  .fish_init_loop

.init_foes:
    ; Initialize 7 Giant Red Crabs (0..6) & 5 Pirate Seagulls (7..11)
    lea  rbx, [foes_data]
    xor  r12d, r12d
.foe_init_loop:
    cmp  r12d, MAX_FOES
    jge  .reset_done

    mov  dword [rbx + 28], 0    ; stun_timer
    mov  dword [rbx + 40], 0    ; hit_cooldown
    cvtsi2ss xmm0, r12d
    movss [rbx + 24], xmm0      ; phase

    cmp  r12d, 7
    jge  .init_gull

    ; Giant Crab patrolling across coastal road (offset away from initial spawn!)
    mov  dword [rbx + 32], FOE_TYPE_CRAB
    cvtsi2ss xmm0, r12d
    mov  eax, __float32__(0.82)
    movd xmm1, eax
    mulss xmm0, xmm1
    mov  eax, __float32__(0.55)
    movd xmm1, eax
    addss xmm0, xmm1
    movss [rbp - 8], xmm0
    movss [rbx + 20], xmm0      ; dir_angle

    call cosf wrt ..plt
    mov  eax, __float32__(56.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    movss [rbx + 12], xmm0      ; home_x
    movss [rbx + 0],  xmm0

    movss xmm0, [rbp - 8]
    call sinf wrt ..plt
    mov  eax, __float32__(56.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    movss [rbx + 16], xmm0      ; home_z
    movss [rbx + 8],  xmm0

    movss xmm0, [rbx + 0]
    movss xmm1, [rbx + 8]
    call get_surface_height
    movss [rbx + 4], xmm0
    mov  eax, __float32__(4.4)
    mov  [rbx + 36], eax        ; patrol span
    jmp  .foe_next_init

.init_gull:
    ; Pirate Seagull orbiting overhead
    mov  dword [rbx + 32], FOE_TYPE_SEAGULL
    mov  eax, r12d
    sub  eax, 7
    cvtsi2ss xmm0, eax
    mov  eax, __float32__(1.256637) ; 2*PI / 5
    movd xmm1, eax
    mulss xmm0, xmm1
    mov  eax, __float32__(0.40)
    movd xmm1, eax
    addss xmm0, xmm1
    movss [rbp - 8], xmm0

    call cosf wrt ..plt
    mov  eax, __float32__(54.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    movss [rbx + 12], xmm0
    movss [rbx + 0],  xmm0

    movss xmm0, [rbp - 8]
    call sinf wrt ..plt
    mov  eax, __float32__(54.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    movss [rbx + 16], xmm0
    movss [rbx + 8],  xmm0

    mov  eax, __float32__(5.2)
    mov  [rbx + 4], eax
    mov  eax, __float32__(8.5)
    mov  [rbx + 36], eax        ; orbit radius

.foe_next_init:
    add  rbx, FOE_STRIDE
    inc  r12d
    jmp  .foe_init_loop

.reset_done:
    mov  rbx, [rbp - 32]
    mov  r12, [rbp - 40]
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; Helper: activate_next_hungry_seal(void)
; Picks the next inactive seal and lights up its VIP hungry order!
; -----------------------------------------------------------------------------
activate_next_hungry_seal:
    push rbp
    mov  rbp, rsp
    mov  ecx, [next_seal_idx]
    xor  edx, edx
.try_seal:
    cmp  edx, MAX_SEALS
    jge  .done_act
    mov  eax, ecx
    add  eax, edx
    xor  r8d, r8d
    push rdx
    xor  edx, edx
    mov  r9d, MAX_SEALS
    div  r9d                    ; edx = (next_seal_idx + k) % MAX_SEALS
    mov  r8d, edx
    pop  rdx

    imul eax, r8d, SEAL_STRIDE
    lea  rdi, [seals_data]
    add  rdi, rax
    cmp  dword [rdi + 16], 0
    jne  .try_next

    mov  dword [rdi + 16], 1    ; active = 1
    mov  dword [rdi + 20], 3    ; fish_needed = 3
    inc  r8d
    mov  [next_seal_idx], r8d
    jmp  .done_act

.try_next:
    inc  edx
    jmp  .try_seal
.done_act:
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void update_gameplay(float dt [xmm0])
; Full per-frame gameplay simulation
; -----------------------------------------------------------------------------
update_gameplay:
    push rbp
    mov  rbp, rsp
    sub  rsp, 128
    mov  [rbp - 96],  rbx
    mov  [rbp - 104], r12
    mov  [rbp - 112], r13

    ; Clamp dt to [0.001, 0.05] for rock-solid physics stability
    mov  eax, __float32__(0.001)
    movd xmm1, eax
    mov  eax, __float32__(0.05)
    movd xmm2, eax
    maxss xmm0, xmm1
    minss xmm0, xmm2
    movss [rbp - 4], xmm0       ; dt

    ; Rotate lighthouse beam continuously
    movss xmm1, [lighthouse_angle]
    mov   eax, __float32__(48.0)
    movd  xmm2, eax
    mulss xmm2, xmm0
    addss xmm1, xmm2
    movss [lighthouse_angle], xmm1

    ; --- Global Edge-Triggered Controls (Camera, Mode, Reset) ---
    cmp  dword [cam_pressed], 0
    je   .no_cam_sw
    mov  dword [cam_pressed], 0
    mov  eax, [cam_mode]
    inc  eax
    cmp  eax, 3
    jl   .store_cam
    xor  eax, eax
.store_cam:
    mov  [cam_mode], eax
.no_cam_sw:

    cmp  dword [mode_pressed], 0
    je   .no_mode_sw
    mov  dword [mode_pressed], 0
    xor  dword [zen_mode], 1
    mov  dword [game_over], 0
.no_mode_sw:

    ; Toggle / Skip Interactive Tutorial (`T` key)!
    cmp  dword [tut_pressed], 0
    je   .no_tut_sw
    mov  dword [tut_pressed], 0
    cmp  dword [tutorial_stage], TUT_DONE
    jge  .restart_tut
    ; Currently in tutorial -> skip to active 90s Express Shift!
    mov  dword [tutorial_stage], TUT_DONE
    mov  dword [tutorial_progress], 0
    mov  eax, __float32__(90.0)
    mov  [shift_timer], eax
    mov  edi, BANNER_TUT_GRADUATE
    mov  eax, __float32__(3.2)
    movd xmm0, eax
    call trigger_banner
    jmp  .no_tut_sw
.restart_tut:
    mov  dword [tutorial_stage], TUT_STEP_RIDE
    mov  dword [tutorial_progress], 0
    mov  dword [game_over], 0
.no_tut_sw:

    ; If on initial Welcome Briefing screen (TUT_WELCOME = 0), pause bike until [SPACE] or [ENTER]!
    cmp  dword [tutorial_stage], TUT_WELCOME
    jne  .not_welcome_screen
    mov  eax, [jump_pressed]
    or   eax, [spit_pressed]
    jz   .update_cam_only
    mov  dword [jump_pressed], 0
    mov  dword [spit_pressed], 0
    mov  dword [tutorial_stage], TUT_STEP_RIDE
    mov  dword [tutorial_progress], 0
.not_welcome_screen:

    cmp  dword [reset_pressed], 0
    je   .chk_gameover_restart
    mov  dword [reset_pressed], 0
    call reset_game_session
    jmp  .update_cam_only

.chk_gameover_restart:
    cmp  dword [game_over], 0
    je   .sim_active
    ; Allow Space or Enter when game_over to start a new Express Shift!
    mov  eax, [jump_pressed]
    or   eax, [spit_pressed]
    jz   .update_cam_only
    mov  dword [jump_pressed], 0
    mov  dword [spit_pressed], 0
    call reset_game_session

.sim_active:
    ; --- Shift Timer (frozen during tutorial!), Banner Timer, Combo Timer, Screen Shake ---
    movss xmm0, [rbp - 4]       ; dt
    cmp  dword [zen_mode], 0
    jne  .timers_tick
    cmp  dword [tutorial_stage], TUT_DONE
    jl   .timers_tick
    movss xmm1, [shift_timer]
    subss xmm1, xmm0
    ucomiss xmm1, [g_zero]
    ja   .save_shift
    xorps xmm1, xmm1
    mov  dword [game_over], 1
.save_shift:
    movss [shift_timer], xmm1

.timers_tick:
    movss xmm1, [banner_timer]
    subss xmm1, xmm0
    maxss xmm1, [g_zero]
    movss [banner_timer], xmm1

    movss xmm1, [screen_shake]
    subss xmm1, xmm0
    maxss xmm1, [g_zero]
    movss [screen_shake], xmm1

    movss xmm1, [bell_wave_timer]
    subss xmm1, xmm0
    maxss xmm1, [g_zero]
    movss [bell_wave_timer], xmm1

    movss xmm1, [turbo_timer]
    subss xmm1, xmm0
    maxss xmm1, [g_zero]
    movss [turbo_timer], xmm1

    movss xmm1, [combo_timer]
    ucomiss xmm1, [g_zero]
    jbe  .combo_reset
    subss xmm1, xmm0
    movss [combo_timer], xmm1
    ucomiss xmm1, [g_zero]
    ja   .check_autopilot
.combo_reset:
    mov  dword [combo_count], 1

    ; =========================================================================
    ; 1. PLAYER OR AI AUTOPILOT INPUTS
    ; =========================================================================
.check_autopilot:
    mov  eax, [key_up]
    mov  [rbp - 8], eax         ; eff_up
    mov  eax, [key_down]
    mov  [rbp - 12], eax        ; eff_down
    mov  eax, [key_scoop]
    mov  [rbp - 16], eax        ; eff_scoop

    ; steer_in = float(key_left - key_right)
    mov  eax, [key_left]
    sub  eax, [key_right]
    cvtsi2ss xmm0, eax
    movss [rbp - 20], xmm0      ; eff_steer (-1..+1)

    cmp  dword [autopilot_on], 0
    je   .controls_ready

    ; --- Smart AI Pelican Showoff Autopilot (Tab or --demo) ---
    mov  dword [rbp - 8], 1     ; always pedal!
    mov  dword [rbp - 12], 0
    mov  dword [rbp - 16], 1    ; hold giant beak wide open to scoop fish!

    ; Follow counter-clockwise tangent around r = 56 coastal ring road:
    ; Radial angle phi = atan2(z, x), CCW tangent dir = (-sin(phi), +cos(phi))
    ; with radial pull back toward r = 56!
    movss xmm0, [bike_x]
    mulss xmm0, xmm0
    movss xmm1, [bike_z]
    mulss xmm1, xmm1
    addss xmm0, xmm1
    sqrtss xmm0, xmm0
    mov   eax, __float32__(0.1)
    movd  xmm1, eax
    maxss xmm0, xmm1            ; r
    movss xmm2, [bike_x]
    divss xmm2, xmm0            ; ux = x / r
    movss xmm3, [bike_z]
    divss xmm3, xmm0            ; uz = z / r

    ; Tangent CCW in (X,Z): tx = -uz, tz = +ux, plus radial correction (56 - r)*0.06*(ux, uz)
    mov   eax, __float32__(56.0)
    movd  xmm4, eax
    subss xmm4, xmm0
    mov   eax, __float32__(0.055)
    movd  xmm5, eax
    mulss xmm4, xmm5            ; corr

    movaps xmm0, xmm2
    mulss  xmm0, xmm4
    subss  xmm0, xmm3           ; target_dx = corr*ux - uz

    movaps xmm1, xmm3
    mulss  xmm1, xmm4
    addss  xmm1, xmm2           ; target_dz = corr*uz + ux

    ; target_yaw = atan2(target_dx, target_dz)
    call atan2f wrt ..plt
    subss xmm0, [bike_yaw]
    ; Wrap angle diff into [-PI, +PI]
.wrap_hi:
    ucomiss xmm0, [g_pi]
    jbe  .wrap_lo
    subss xmm0, [g_two_pi]
    jmp  .wrap_hi
.wrap_lo:
    movss xmm1, [g_zero]
    subss xmm1, [g_pi]
    ucomiss xmm0, xmm1
    jae  .wrap_done
    addss xmm0, [g_two_pi]
    jmp  .wrap_lo
.wrap_done:
    mov  eax, __float32__(1.8)
    movd xmm1, eax
    mulss xmm0, xmm1
    movss xmm1, [g_neg_one]
    movss xmm2, [g_one]
    maxss xmm0, xmm1
    minss xmm0, xmm2
    movss [rbp - 20], xmm0      ; eff_steer

    ; Autopilot triggers Puffer Turbo whenever ready, flaps wings in air, spits near seals!
    cmp  dword [puffer_ready], 0
    je   .ap_chk_air
    mov  dword [turbo_pressed], 1
.ap_chk_air:
    cmp  dword [bike_grounded], 0
    jne  .ap_chk_seal
    mov  dword [key_jump], 1
.ap_chk_seal:
    cmp  dword [pouch_fish], 0
    jle  .controls_ready
    ; Check if any active seal is within 21m -> auto spit!
    lea  rbx, [seals_data]
    xor  ecx, ecx
.ap_seal_scan:
    cmp  ecx, MAX_SEALS
    jge  .controls_ready
    cmp  dword [rbx + 16], 0
    je   .ap_seal_nxt
    movss xmm0, [rbx + 0]
    subss xmm0, [bike_x]
    mulss xmm0, xmm0
    movss xmm1, [rbx + 8]
    subss xmm1, [bike_z]
    mulss xmm1, xmm1
    addss xmm0, xmm1
    mov   eax, __float32__(420.0) ; 20.5^2
    movd  xmm1, eax
    ucomiss xmm0, xmm1
    ja    .ap_seal_nxt
    mov   dword [spit_pressed], 1
    jmp   .controls_ready
.ap_seal_nxt:
    add  rbx, SEAL_STRIDE
    inc  ecx
    jmp  .ap_seal_scan

.controls_ready:
    ; =========================================================================
    ; 2. PUFFER-JET TURBO, BICYCLE BELL HONK & BEAK / POUCH DYNAMICS
    ; =========================================================================
    cmp  dword [turbo_pressed], 0
    je   .no_turbo_trig
    mov  dword [turbo_pressed], 0
    cmp  dword [puffer_ready], 0
    je   .no_turbo_trig
    mov  dword [puffer_ready], 0
    mov  eax, __float32__(4.8)
    mov  [turbo_timer], eax
    mov  edi, BANNER_PUFFER_JET
    mov  eax, __float32__(2.0)
    movd xmm0, eax
    call trigger_banner
.no_turbo_trig:

    ; Bicycle Bell + Pelican HONK (`B` / `H`)!
    cmp  dword [bell_pressed], 0
    je   .no_bell_trig
    mov  dword [bell_pressed], 0
    mov  eax, __float32__(0.70)
    mov  [bell_wave_timer], eax
    movss xmm0, [bike_x]
    movss [bell_wave_x], xmm0
    movss xmm0, [bike_y]
    addss xmm0, [g_one]
    movss [bell_wave_y], xmm0
    movss xmm0, [bike_z]
    movss [bell_wave_z], xmm0
    ; Snap beak open briefly for HONK & jiggle pouch!
    mov  eax, __float32__(0.85)
    mov  [beak_open], eax
    mov  eax, __float32__(1.2)
    mov  [pouch_jiggle_vel], eax

    ; Startle any Pirate Seagulls within 15m -> stun & make them drop a Golden Fish!
    lea  rbx, [foes_data]
    xor  r12d, r12d
.bell_foe_loop:
    cmp  r12d, MAX_FOES
    jge  .no_bell_trig
    movss xmm0, [rbx + 0]
    subss xmm0, [bike_x]
    mulss xmm0, xmm0
    movss xmm1, [rbx + 8]
    subss xmm1, [bike_z]
    mulss xmm1, xmm1
    addss xmm0, xmm1
    mov   eax, __float32__(225.0) ; 15m^2
    movd  xmm1, eax
    ucomiss xmm0, xmm1
    ja    .bell_foe_nxt
    movss xmm0, [rbx + 28]
    ucomiss xmm0, [g_zero]
    ja    .bell_foe_nxt

    mov  eax, __float32__(3.5)
    mov  [rbx + 28], eax        ; stun seagull/crab!
    cmp  dword [rbx + 32], FOE_TYPE_SEAGULL
    jne  .bell_foe_nxt

    ; Bonus points + instant golden fish added to pouch if room!
    inc  dword [combo_count]
    mov  edi, 150
    call add_score_combo
    mov  edi, BANNER_HONK_DEFLECT
    mov  eax, __float32__(1.8)
    movd xmm0, eax
    call trigger_banner
    mov  eax, [pouch_fish]
    cmp  eax, MAX_POUCH_FISH
    jge  .bell_foe_nxt
    inc  dword [pouch_fish]
    inc  dword [pouch_golden]

.bell_foe_nxt:
    add  rbx, FOE_STRIDE
    inc  r12d
    jmp  .bell_foe_loop

.no_bell_trig:
    ; Smooth Beak Opening (Scoop Mode!)
    mov  eax, [rbp - 16]        ; eff_scoop
    cvtsi2ss xmm1, eax          ; target 0.0 or 1.0
    movss xmm0, [beak_open]
    subss xmm1, xmm0
    mov   eax, __float32__(11.0)
    movd  xmm2, eax
    mulss xmm2, [rbp - 4]
    minss xmm2, [g_one]
    mulss xmm1, xmm2
    addss xmm0, xmm1
    movss [beak_open], xmm0

    ; Smooth Pouch Inflation Scale + Hooke's Law Spring-Damper Pouch Jiggle!
    cvtsi2ss xmm1, [pouch_fish]
    movss xmm0, [pouch_scale]
    subss xmm1, xmm0
    mov   eax, __float32__(9.0)
    movd  xmm2, eax
    mulss xmm2, [rbp - 4]
    minss xmm2, [g_one]
    mulss xmm1, xmm2
    addss xmm0, xmm1
    movss [pouch_scale], xmm0

    ; accel = -42.0 * jiggle - 5.2 * jiggle_vel
    movss xmm0, [pouch_jiggle]
    mov   eax, __float32__(-42.0)
    movd  xmm1, eax
    mulss xmm1, xmm0
    movss xmm2, [pouch_jiggle_vel]
    mov   eax, __float32__(-5.2)
    movd  xmm3, eax
    mulss xmm3, xmm2
    addss xmm1, xmm3            ; accel
    mulss xmm1, [rbp - 4]
    addss xmm2, xmm1
    movss [pouch_jiggle_vel], xmm2
    mulss xmm2, [rbp - 4]
    addss xmm0, xmm2
    movss [pouch_jiggle], xmm0

    ; =========================================================================
    ; 3. BICYCLE STEERING, LEANING, PEDALING & WING-GLIDING AERODYNAMICS
    ; =========================================================================
    movss xmm0, [rbp - 20]      ; eff_steer (-1..+1)
    mov   eax, __float32__(0.70)
    movd  xmm1, eax
    mulss xmm0, xmm1            ; target steer rad

    ; Funny overstuffed throat-pouch handlebar wobble when pouch_fish >= 6!
    cmp  dword [pouch_fish], 6
    jl   .steer_smooth
    movss xmm0, [rbp - 20]
    movss [rbp - 24], xmm0
    movss xmm0, [world_time]
    mov   eax, __float32__(9.5)
    movd  xmm1, eax
    mulss xmm0, xmm1
    call sinf wrt ..plt
    mov   eax, __float32__(0.085)
    movd  xmm1, eax
    mulss xmm0, xmm1
    movss xmm1, [rbp - 24]
    mov   eax, __float32__(0.70)
    movd  xmm2, eax
    mulss xmm1, xmm2
    addss xmm0, xmm1

.steer_smooth:
    movss xmm1, [steer_angle]
    subss xmm0, xmm1
    mov   eax, __float32__(10.0)
    movd  xmm2, eax
    mulss xmm2, [rbp - 4]
    minss xmm2, [g_one]
    mulss xmm0, xmm2
    addss xmm1, xmm0
    movss [steer_angle], xmm1

    ; Yaw turn rate proportional to steer_angle and forward speed
    movss xmm2, [bike_speed]
    ucomiss xmm2, [g_zero]
    jae  .spd_abs_ok
    movss xmm3, [g_zero]
    subss xmm3, xmm2
    movaps xmm2, xmm3
.spd_abs_ok:
    mov  eax, __float32__(18.0)
    movd xmm3, eax
    minss xmm2, xmm3
    mov  eax, __float32__(0.085)
    movd xmm3, eax
    mulss xmm2, xmm3
    mov  eax, __float32__(0.40)
    movd xmm3, eax
    addss xmm2, xmm3
    mulss xmm2, xmm1            ; turn_rate
    movaps xmm3, xmm2
    mulss xmm3, [rbp - 4]
    addss xmm3, [bike_yaw]
    movss [bike_yaw], xmm3

    ; Bank/lean bicycle naturally into turns
    movss xmm0, [steer_angle]
    mulss xmm0, [bike_speed]
    mov   eax, __float32__(0.036)
    movd  xmm1, eax
    mulss xmm0, xmm1
    mov   eax, __float32__(-0.50)
    movd  xmm1, eax
    mov   eax, __float32__(0.50)
    movd  xmm2, eax
    maxss xmm0, xmm1
    minss xmm0, xmm2
    movss xmm1, [bike_lean]
    subss xmm0, xmm1
    mov   eax, __float32__(8.5)
    movd  xmm2, eax
    mulss xmm2, [rbp - 4]
    minss xmm2, [g_one]
    mulss xmm0, xmm2
    addss xmm1, xmm0
    movss [bike_lean], xmm1

    ; Acceleration, Braking, Slope Gravity & Puffer-Jet Turbo!
    movss xmm0, [bike_speed]
    movss xmm4, [rbp - 4]       ; dt

    movss xmm5, [turbo_timer]
    ucomiss xmm5, [g_zero]
    jbe  .normal_pedal

    ; Puffer-Jet Turbo: surge toward 33.5 m/s + spawn cyan/gold bubble jet trail!
    mov  eax, __float32__(33.5)
    movd xmm1, eax
    subss xmm1, xmm0
    mov  eax, __float32__(5.0)
    movd xmm2, eax
    mulss xmm2, xmm4
    mulss xmm1, xmm2
    addss xmm0, xmm1
    movss [bike_speed], xmm0

    ; Emit turbo bubble particle
    movss xmm0, [bike_x]
    movss xmm1, [bike_y]
    addss xmm1, [g_half]
    movss xmm2, [bike_z]
    mov   eax, __float32__(0.20)
    movd  xmm3, eax
    mov   eax, __float32__(0.95)
    movd  xmm4, eax
    mov   eax, __float32__(1.00)
    movd  xmm5, eax
    mov   edi, 1
    call spawn_burst_particles
    jmp  .apply_slope_drag

.normal_pedal:
    cmp  dword [rbp - 8], 0     ; eff_up (pedaling!)
    je   .chk_brake
    mov  eax, __float32__(16.5)
    movd xmm1, eax
    mulss xmm1, [rbp - 4]
    addss xmm0, xmm1
.chk_brake:
    cmp  dword [rbp - 12], 0    ; eff_down (brake / reverse)
    je   .cap_normal_spd
    mov  eax, __float32__(22.0)
    movd xmm1, eax
    mulss xmm1, [rbp - 4]
    subss xmm0, xmm1
.cap_normal_spd:
    mov  eax, __float32__(-7.5)
    movd xmm1, eax
    mov  eax, __float32__(22.5)
    movd xmm2, eax
    maxss xmm0, xmm1
    minss xmm0, xmm2
    movss [bike_speed], xmm0

.apply_slope_drag:
    ; Pouch weight amplifies slope acceleration (heavy fish pouch rockets downhill!)
    cvtsi2ss xmm1, [pouch_fish]
    mov   eax, __float32__(0.04)
    movd  xmm2, eax
    mulss xmm1, xmm2
    addss xmm1, [g_one]         ; mass_factor = 1 + 0.04 * fish

    movss xmm0, [bike_pitch]
    mulss xmm0, xmm1
    mov   eax, __float32__(9.5)
    movd  xmm2, eax
    mulss xmm0, xmm2
    mulss xmm0, [rbp - 4]
    movss xmm1, [bike_speed]
    subss xmm1, xmm0            ; uphill slows slightly, downhill speeds up!

    ; Gentle rolling drag when neither pedaling nor boosting
    cmp  dword [rbp - 8], 0
    jne  .save_spd
    movss xmm2, [turbo_timer]
    ucomiss xmm2, [g_zero]
    ja   .save_spd
    mov  eax, __float32__(1.4)
    movd xmm2, eax
    mulss xmm2, [rbp - 4]
    movss xmm3, [g_one]
    subss xmm3, xmm2
    mulss xmm1, xmm3
.save_spd:
    movss [bike_speed], xmm1

    ; Spin Wheels & Pedals!
    mov   eax, __float32__(2.63158) ; 1 / 0.38 wheel radius
    movd  xmm2, eax
    mulss xmm2, xmm1
    mulss xmm2, [rbp - 4]
    addss xmm2, [wheel_angle]
    movss [wheel_angle], xmm2

    movaps xmm2, xmm1
    ucomiss xmm2, [g_zero]
    jae  .cr_pos
    movss xmm3, [g_zero]
    subss xmm3, xmm2
    movaps xmm2, xmm3
.cr_pos:
    mov   eax, __float32__(0.44)
    movd  xmm3, eax
    mulss xmm2, xmm3
    mulss xmm2, [rbp - 4]
    addss xmm2, [crank_angle]
    movss [crank_angle], xmm2

    ; Move horizontally along forward = (sin(bike_yaw), 0, cos(bike_yaw))
    movss xmm0, [bike_yaw]
    call sinf wrt ..plt
    movss [rbp - 28], xmm0      ; fwd_x
    movss xmm0, [bike_yaw]
    call cosf wrt ..plt
    movss [rbp - 32], xmm0      ; fwd_z

    movss xmm1, [bike_speed]
    mulss xmm1, [rbp - 4]       ; ds
    movaps xmm2, xmm1
    mulss xmm2, [rbp - 28]
    addss xmm2, [bike_x]
    movss [bike_x], xmm2

    mulss xmm1, [rbp - 32]
    addss xmm1, [bike_z]
    movss [bike_z], xmm1

    ; Keep inside outer ocean boundary (r <= 104m)
    movss xmm0, [bike_x]
    mulss xmm0, xmm0
    movss xmm1, [bike_z]
    mulss xmm1, xmm1
    addss xmm0, xmm1
    sqrtss xmm0, xmm0
    mov   eax, __float32__(104.0)
    movd  xmm1, eax
    ucomiss xmm0, xmm1
    jbe   .bounds_ok
    divss xmm1, xmm0
    movss xmm2, [bike_x]
    mulss xmm2, xmm1
    movss [bike_x], xmm2
    movss xmm2, [bike_z]
    mulss xmm2, xmm1
    movss [bike_z], xmm2
.bounds_ok:

    ; =========================================================================
    ; 4. VERTICAL PHYSICS, BUNNY-HOP, RAMP LAUNCH, WING-GLIDING & STUNTS!
    ; =========================================================================
    movss xmm0, [bike_x]
    movss xmm1, [bike_z]
    call get_surface_height
    movss [rbp - 36], xmm0      ; ground_y

    ; Sample front (+0.65m) and rear (-0.65m) surface heights for slope pitch
    mov   eax, __float32__(0.65)
    movd  xmm2, eax
    movaps xmm0, xmm2
    mulss xmm0, [rbp - 28]
    addss xmm0, [bike_x]
    movaps xmm1, xmm2
    mulss xmm1, [rbp - 32]
    addss xmm1, [bike_z]
    call get_surface_height
    movss [rbp - 40], xmm0      ; h_front

    mov   eax, __float32__(-0.65)
    movd  xmm2, eax
    movaps xmm0, xmm2
    mulss xmm0, [rbp - 28]
    addss xmm0, [bike_x]
    movaps xmm1, xmm2
    mulss xmm1, [rbp - 32]
    addss xmm1, [bike_z]
    call get_surface_height
    movss xmm2, [rbp - 40]
    subss xmm2, xmm0            ; h_front - h_rear
    movaps xmm0, xmm2
    mov   eax, __float32__(1.30)
    movd  xmm1, eax
    call atan2f wrt ..plt
    movss [rbp - 44], xmm0      ; surface_pitch

    ; Check Bunny-Hop OR Mid-Air Wing Flap Impulse (`jump_pressed`)!
    cmp  dword [jump_pressed], 0
    je   .no_jump_edge
    mov  dword [jump_pressed], 0

    ; Grounded or coyote time (air_time < 0.16s)? -> Bunny-Hop!
    cmp  dword [bike_grounded], 1
    je   .do_bunny_hop
    movss xmm0, [air_time]
    mov   eax, __float32__(0.16)
    movd  xmm1, eax
    ucomiss xmm0, xmm1
    jb    .do_bunny_hop

    ; Mid-Air Power Wing-Flap!
    movss xmm0, [wing_stamina]
    mov   eax, __float32__(0.10)
    movd  xmm1, eax
    ucomiss xmm0, xmm1
    jb    .no_jump_edge
    mov   eax, __float32__(0.14)
    movd  xmm1, eax
    subss xmm0, xmm1
    maxss xmm0, [g_zero]
    movss [wing_stamina], xmm0

    movss xmm0, [bike_vy]
    mov   eax, __float32__(4.8)
    movd  xmm1, eax
    addss xmm0, xmm1
    mov   eax, __float32__(5.8)
    movd  xmm1, eax
    maxss xmm0, xmm1
    movss [bike_vy], xmm0
    mov   eax, __float32__(1.0)
    mov   [wing_spread], eax
    jmp   .no_jump_edge

.do_bunny_hop:
    mov  dword [bike_grounded], 0
    movss xmm0, [bike_pitch]
    maxss xmm0, [g_zero]
    mulss xmm0, [bike_speed]
    mov   eax, __float32__(0.55)
    movd  xmm1, eax
    mulss xmm0, xmm1
    mov   eax, __float32__(9.2)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss [bike_vy], xmm0
    mov   eax, __float32__(-1.3)
    mov   [pouch_jiggle_vel], eax

.no_jump_edge:
    ; Auto Ramp Lip Launch: if grounded on upward ramp and surface drops steeply!
    cmp  dword [bike_grounded], 1
    jne  .air_physics
    movss xmm0, [bike_y]
    subss xmm0, [rbp - 36]      ; bike_y - ground_y
    mov   eax, __float32__(0.32)
    movd  xmm1, eax
    ucomiss xmm0, xmm1
    jbe   .stay_grounded

    ; Launched off ramp or ledge!
    mov  dword [bike_grounded], 0
    movss xmm0, [bike_pitch]
    maxss xmm0, [g_zero]
    mulss xmm0, [bike_speed]
    mov   eax, __float32__(0.82)
    movd  xmm1, eax
    mulss xmm0, xmm1
    movss [bike_vy], xmm0
    jmp   .air_physics

.stay_grounded:
    movss xmm0, [rbp - 36]
    movss [bike_y], xmm0
    mov   dword [bike_vy], 0
    mov   dword [air_time], 0
    mov   dword [trick_spin], 0
    mov   dword [trick_active], 0

    ; Smooth pitch to surface slope & rapidly recharge wing stamina
    movss xmm0, [rbp - 44]
    movss [bike_pitch], xmm0

    movss xmm0, [wing_stamina]
    mov   eax, __float32__(0.85)
    movd  xmm1, eax
    mulss xmm1, [rbp - 4]
    addss xmm0, xmm1
    minss xmm0, [g_one]
    movss [wing_stamina], xmm0

    ; Fold wings smoothly back onto handlebars!
    movss xmm0, [wing_spread]
    mov   eax, __float32__(7.5)
    movd  xmm1, eax
    mulss xmm1, [rbp - 4]
    subss xmm0, xmm1
    maxss xmm0, [g_zero]
    movss [wing_spread], xmm0
    jmp   .check_water

.air_physics:
    movss xmm0, [air_time]
    addss xmm0, [rbp - 4]
    movss [air_time], xmm0

    ; Mid-air 360 Tailwhip / Barrel-Roll Trick (`Q` / `E`)!
    cmp  dword [trick_pressed], 0
    je   .upd_trick_spin
    mov  dword [trick_pressed], 0
    cmp  dword [trick_active], 0
    jne  .upd_trick_spin
    mov  dword [trick_active], 1
    mov  dword [trick_spin], 0
.upd_trick_spin:
    cmp  dword [trick_active], 0
    je   .check_gliding
    movss xmm0, [trick_spin]
    mov   eax, __float32__(620.0)
    movd  xmm1, eax
    mulss xmm1, [rbp - 4]
    addss xmm0, xmm1
    mov   eax, __float32__(360.0)
    movd  xmm1, eax
    ucomiss xmm0, xmm1
    jb    .save_spin
    ; Completed 360 Air Stunt!
    xorps xmm0, xmm0
    mov   dword [trick_active], 0
    inc   dword [combo_count]
    mov   edi, 200
    call  add_score_combo
    mov   edi, BANNER_TAILWHIP
    mov   eax, __float32__(1.7)
    movd  xmm1, eax
    movaps xmm0, xmm1
    call  trigger_banner
    xorps xmm0, xmm0
.save_spin:
    movss [trick_spin], xmm0

.check_gliding:
    ; Wing-Gliding when holding Space in mid-air with stamina!
    cmp  dword [key_jump], 0
    je   .freefall_grav
    movss xmm0, [wing_stamina]
    ucomiss xmm0, [g_zero]
    jbe  .freefall_grav

    ; Drain stamina slowly (0.20/s -> 5 full seconds of soaring!)
    mov   eax, __float32__(0.20)
    movd  xmm1, eax
    mulss xmm1, [rbp - 4]
    subss xmm0, xmm1
    maxss xmm0, [g_zero]
    movss [wing_stamina], xmm0

    ; Unfold 2.8m wings & animate flapping!
    movss xmm0, [wing_spread]
    mov   eax, __float32__(8.5)
    movd  xmm1, eax
    mulss xmm1, [rbp - 4]
    addss xmm0, xmm1
    minss xmm0, [g_one]
    movss [wing_spread], xmm0

    movss xmm0, [wing_flap_phase]
    mov   eax, __float32__(11.5)
    movd  xmm1, eax
    mulss xmm1, [rbp - 4]
    addss xmm0, xmm1
    movss [wing_flap_phase], xmm0

    ; Aerodynamic glide lift: low gravity (-8.0), terminal sink capped at -2.2 m/s,
    ; forward glide airspeed sustained >= 17.5 m/s!
    movss xmm0, [bike_vy]
    mov   eax, __float32__(8.0)
    movd  xmm1, eax
    mulss xmm1, [rbp - 4]
    subss xmm0, xmm1
    mov   eax, __float32__(-2.2)
    movd  xmm1, eax
    maxss xmm0, xmm1
    movss [bike_vy], xmm0

    movss xmm0, [bike_speed]
    mov   eax, __float32__(17.5)
    movd  xmm1, eax
    maxss xmm0, xmm1
    movss [bike_speed], xmm0
    jmp   .integrate_y

.freefall_grav:
    movss xmm0, [bike_vy]
    mov   eax, __float32__(22.0)
    movd  xmm1, eax
    mulss xmm1, [rbp - 4]
    subss xmm0, xmm1
    movss [bike_vy], xmm0

    ; Slightly spread wings in air for balance (0.45)
    movss xmm0, [wing_spread]
    mov   eax, __float32__(0.45)
    movd  xmm1, eax
    maxss xmm0, xmm1
    movss [wing_spread], xmm0

.integrate_y:
    movss xmm0, [bike_vy]
    mulss xmm0, [rbp - 4]
    addss xmm0, [bike_y]
    movss [bike_y], xmm0

    ; Pitch gently follows flight path angle in mid-air
    movss xmm1, [bike_vy]
    mov   eax, __float32__(0.035)
    movd  xmm2, eax
    mulss xmm1, xmm2
    mov   eax, __float32__(-0.45)
    movd  xmm2, eax
    mov   eax, __float32__(0.55)
    movd  xmm3, eax
    maxss xmm1, xmm2
    minss xmm1, xmm3
    movss [bike_pitch], xmm1

    ; Check Landing on Surface!
    ucomiss xmm0, [rbp - 36]
    ja    .check_water
    movss xmm0, [rbp - 36]
    movss [bike_y], xmm0
    mov   dword [bike_grounded], 1
    mov   dword [bike_vy], 0
    mov   dword [trick_spin], 0
    mov   dword [trick_active], 0
    ; Satisfying throat pouch bounce on landing!
    mov   eax, __float32__(1.6)
    mov   [pouch_jiggle_vel], eax

.check_water:
    ; =========================================================================
    ; 5. OCEAN & LAGOON WATER HYDROPLANING / SPLASH BOUNCE
    ; =========================================================================
    movss xmm0, [rbp - 36]      ; ground_y < -0.25 -> over open water!
    mov   eax, __float32__(-0.25)
    movd  xmm1, eax
    ucomiss xmm0, xmm1
    jae   .check_rings

    movss xmm0, [bike_y]
    mov   eax, __float32__(0.15)
    movd  xmm1, eax
    ucomiss xmm0, xmm1
    ja    .check_rings

    ; Over water at surface! Check if Puffer-Jet Turbo or high speed (>= 23 m/s) -> HYDROPLANE!
    movss xmm0, [turbo_timer]
    ucomiss xmm0, [g_zero]
    ja    .do_hydroplane
    movss xmm0, [bike_speed]
    mov   eax, __float32__(23.0)
    movd  xmm1, eax
    ucomiss xmm0, xmm1
    jae   .do_hydroplane

    ; Friendly Lifebuoy Splash-Bounce back up into the air & nudge toward island ring!
    mov  eax, __float32__(0.20)
    mov  [bike_y], eax
    mov  eax, __float32__(11.5)
    mov  [bike_vy], eax
    mov  dword [bike_grounded], 0
    mov  eax, __float32__(1.0)
    mov  [wing_stamina], eax

    movss xmm0, [bike_x]
    xorps xmm1, xmm1
    movss xmm2, [bike_z]
    mov   eax, __float32__(0.75)
    movd  xmm3, eax
    mov   eax, __float32__(0.95)
    movd  xmm4, eax
    mov   eax, __float32__(1.00)
    movd  xmm5, eax
    mov   edi, 16
    call spawn_burst_particles
    jmp  .check_rings

.do_hydroplane:
    mov  eax, __float32__(0.08)
    mov  [bike_y], eax
    mov  dword [bike_vy], 0
    mov  dword [bike_grounded], 1
    cmp  dword [banner_id], BANNER_NONE
    jne  .hydro_spray
    mov  edi, BANNER_HYDROPLANE
    mov  eax, __float32__(1.2)
    movd xmm0, eax
    call trigger_banner
.hydro_spray:
    movss xmm0, [bike_x]
    xorps xmm1, xmm1
    movss xmm2, [bike_z]
    mov   eax, __float32__(0.40)
    movd  xmm3, eax
    mov   eax, __float32__(0.95)
    movd  xmm4, eax
    mov   eax, __float32__(1.00)
    movd  xmm5, eax
    mov   edi, 2
    call spawn_burst_particles

    ; =========================================================================
    ; 6. SKY WIND-RINGS, FISH SCOOPING & SPIT PROJECTILES!
    ; =========================================================================
.check_rings:
    lea  rbx, [rings_data]
    xor  r12d, r12d
.ring_upd:
    cmp  r12d, MAX_RINGS
    jge  .update_fish

    movss xmm0, [rbx + 20]      ; cooldown
    ucomiss xmm0, [g_zero]
    jbe  .ring_ready
    subss xmm0, [rbp - 4]
    maxss xmm0, [g_zero]
    movss [rbx + 20], xmm0
    jmp  .ring_nxt

.ring_ready:
    movss xmm0, [rbx + 0]
    subss xmm0, [bike_x]
    mulss xmm0, xmm0
    movss xmm1, [rbx + 4]
    subss xmm1, [bike_y]
    mov   eax, __float32__(1.0)
    movd  xmm2, eax
    subss xmm1, xmm2            ; center at pelican torso height
    mulss xmm1, xmm1
    addss xmm0, xmm1
    movss xmm1, [rbx + 8]
    subss xmm1, [bike_z]
    mulss xmm1, xmm1
    addss xmm0, xmm1

    mov   eax, __float32__(12.5) ; ~3.5m generous ring capture radius!
    movd  xmm1, eax
    ucomiss xmm0, xmm1
    ja    .ring_nxt

    ; Flew through Sky Wind-Ring! Updraft + Air Boost + Stamina Refill + Score!
    mov  eax, __float32__(3.0)
    mov  [rbx + 20], eax
    mov  eax, __float32__(1.0)
    mov  [wing_stamina], eax
    movss xmm0, [bike_vy]
    mov  eax, __float32__(5.5)
    movd xmm1, eax
    maxss xmm0, xmm1
    movss [bike_vy], xmm0
    movss xmm0, [bike_speed]
    mov  eax, __float32__(25.0)
    movd xmm1, eax
    maxss xmm0, xmm1
    movss [bike_speed], xmm0

    inc  dword [combo_count]
    mov  edi, 180
    call add_score_combo
    mov  edi, BANNER_WIND_RING
    mov  eax, __float32__(1.6)
    movd xmm0, eax
    call trigger_banner

    movss xmm0, [rbx + 0]
    movss xmm1, [rbx + 4]
    movss xmm2, [rbx + 8]
    mov   eax, __float32__(0.2)
    movd  xmm3, eax
    mov   eax, __float32__(1.0)
    movd  xmm4, eax
    mov   eax, __float32__(0.9)
    movd  xmm5, eax
    mov   edi, 14
    call spawn_burst_particles

.ring_nxt:
    add  rbx, RING_STRIDE
    inc  r12d
    jmp  .ring_upd

    ; --- Animate & Scoop Collectible Fish! ---
.update_fish:
    ; Scoop radius: 1.9m normally, expands to 3.8m vacuum net when Beak Open (`J`/`Shift`)!
    movss xmm0, [beak_open]
    mov   eax, __float32__(1.9)
    movd  xmm1, eax
    mulss xmm0, xmm1
    addss xmm0, xmm1            ; r_scoop = 1.9 + 1.9 * beak_open
    mulss xmm0, xmm0
    movss [rbp - 48], xmm0      ; r_scoop^2

    lea  rbx, [fish_data]
    xor  r12d, r12d
.fish_upd_loop:
    cmp  r12d, MAX_FISH
    jge  .handle_spit

    movss xmm0, [rbx + 28]      ; respawn_timer
    ucomiss xmm0, [g_zero]
    jbe  .fish_live
    subss xmm0, [rbp - 4]
    maxss xmm0, [g_zero]
    movss [rbx + 28], xmm0
    jmp  .fish_upd_nxt

.fish_live:
    ; Animate jumping arcs for sardines (golden & puffer bob gently)
    mov  eax, [rbx + 24]
    cmp  eax, FISH_TYPE_GOLDEN
    je   .bob_golden
    movss xmm0, [rbx + 12]
    movss xmm1, [rbx + 16]
    call get_surface_height
    movss [rbp - 52], xmm0

    movss xmm0, [world_time]
    mov   eax, __float32__(3.2)
    movd  xmm1, eax
    mulss xmm0, xmm1
    addss xmm0, [rbx + 20]
    call sinf wrt ..plt
    maxss xmm0, [g_zero]
    mov   eax, __float32__(1.35)
    movd  xmm1, eax
    mulss xmm0, xmm1
    mov   eax, __float32__(0.65)
    movd  xmm1, eax
    addss xmm0, xmm1
    addss xmm0, [rbp - 52]
    movss [rbx + 4], xmm0
    jmp  .chk_fish_scoop

.bob_golden:
    movss xmm0, [world_time]
    mulss xmm0, [g_two]
    addss xmm0, [rbx + 20]
    call sinf wrt ..plt
    mov   eax, __float32__(0.35)
    movd  xmm1, eax
    mulss xmm0, xmm1
    mulss xmm0, [rbp - 4]
    addss xmm0, [rbx + 4]
    movss [rbx + 4], xmm0

.chk_fish_scoop:
    ; Distance from pelican beak/chest (bike_x + fwd_x*0.6, bike_y + 1.35, bike_z + fwd_z*0.6)
    movss xmm0, [rbp - 28]
    mov   eax, __float32__(0.60)
    movd  xmm1, eax
    mulss xmm0, xmm1
    addss xmm0, [bike_x]
    subss xmm0, [rbx + 0]       ; dx

    movss xmm1, [bike_y]
    mov   eax, __float32__(1.35)
    movd  xmm2, eax
    addss xmm1, xmm2
    subss xmm1, [rbx + 4]       ; dy

    movss xmm2, [rbp - 32]
    mov   eax, __float32__(0.60)
    movd  xmm3, eax
    mulss xmm2, xmm3
    addss xmm2, [bike_z]
    subss xmm2, [rbx + 8]       ; dz

    movaps xmm3, xmm0
    mulss  xmm3, xmm3
    movaps xmm4, xmm1
    mulss  xmm4, xmm4
    addss  xmm3, xmm4
    movaps xmm4, xmm2
    mulss  xmm4, xmm4
    addss  xmm3, xmm4           ; dist^2

    ; Magnet pull toward open beak when within 2.5x scoop radius^2!
    movss xmm4, [beak_open]
    mov   eax, __float32__(0.3)
    movd  xmm5, eax
    ucomiss xmm4, xmm5
    jb    .test_catch
    movss xmm5, [rbp - 48]
    mulss xmm5, [g_two]
    ucomiss xmm3, xmm5
    ja    .test_catch
    mov   eax, __float32__(9.0)
    movd  xmm4, eax
    mulss xmm4, [rbp - 4]
    mulss xmm0, xmm4
    addss xmm0, [rbx + 0]
    movss [rbx + 0], xmm0
    mulss xmm2, xmm4
    addss xmm2, [rbx + 8]
    movss [rbx + 8], xmm2

.test_catch:
    ucomiss xmm3, [rbp - 48]
    ja    .fish_upd_nxt

    ; Caught! Check if Jet Pufferfish vs Pouch Fish
    mov  eax, [rbx + 24]
    cmp  eax, FISH_TYPE_PUFFER
    jne  .catch_edible

    ; Caught Jet Pufferfish! Charges Puffer-Jet (or auto-activates if already charged!)
    mov  eax, __float32__(10.0)
    mov  [rbx + 28], eax        ; respawn in 10s
    movss xmm0, [rbx + 12]
    movss [rbx + 0], xmm0
    movss xmm0, [rbx + 16]
    movss [rbx + 8], xmm0

    cmp  dword [puffer_ready], 0
    je   .arm_puffer
    mov  eax, __float32__(4.8)
    mov  [turbo_timer], eax
    jmp  .puffer_fx
.arm_puffer:
    mov  dword [puffer_ready], 1
.puffer_fx:
    mov  eax, __float32__(1.0)
    mov  [beak_open], eax
    mov  eax, __float32__(1.8)
    mov  [pouch_jiggle_vel], eax
    mov  edi, 80
    call add_score_combo
    mov  edi, BANNER_PUFFER_JET
    mov  eax, __float32__(1.6)
    movd xmm0, eax
    call trigger_banner
    jmp  .scoop_particles

.catch_edible:
    mov  ecx, [pouch_fish]
    cmp  ecx, MAX_POUCH_FISH
    jl   .room_in_pouch
    mov  edi, BANNER_POUCH_FULL
    mov  eax, __float32__(1.2)
    movd xmm0, eax
    call trigger_banner
    jmp  .fish_upd_nxt

.room_in_pouch:
    inc  ecx
    mov  [pouch_fish], ecx
    mov  eax, __float32__(9.0)
    mov  [rbx + 28], eax        ; respawn in 9s
    movss xmm0, [rbx + 12]
    movss [rbx + 0], xmm0
    movss xmm0, [rbx + 16]
    movss [rbx + 8], xmm0

    mov  eax, __float32__(0.95)
    mov  [beak_open], eax
    mov  eax, __float32__(1.7)
    mov  [pouch_jiggle_vel], eax

    cmp  dword [rbx + 24], FISH_TYPE_GOLDEN
    jne  .sardine_pts
    inc  dword [pouch_golden]
    inc  dword [combo_count]
    mov  edi, 120
    call add_score_combo
    mov  edi, BANNER_GOLDEN_SCOOP
    mov  eax, __float32__(1.5)
    movd xmm0, eax
    call trigger_banner
    jmp  .scoop_particles

.sardine_pts:
    mov  edi, 40
    call add_score_combo
    mov  edi, BANNER_SCOOP
    mov  eax, __float32__(1.1)
    movd xmm0, eax
    call trigger_banner

.scoop_particles:
    movss xmm0, [bike_x]
    movss xmm1, [bike_y]
    addss xmm1, [g_one]
    movss xmm2, [bike_z]
    mov   eax, __float32__(1.0)
    movd  xmm3, eax
    mov   eax, __float32__(0.85)
    movd  xmm4, eax
    mov   eax, __float32__(0.25)
    movd  xmm5, eax
    mov   edi, 10
    call spawn_burst_particles

.fish_upd_nxt:
    add  rbx, FISH_STRIDE
    inc  r12d
    jmp  .fish_upd_loop

    ; =========================================================================
    ; 7. SPIT-LAUNCH FISH DELIVERY PROJECTILES (`K` / `F` / `Enter`)
    ; =========================================================================
.handle_spit:
    cmp  dword [spit_pressed], 0
    je   .update_projectiles
    mov  dword [spit_pressed], 0
    cmp  dword [pouch_fish], 0
    jle  .update_projectiles

    ; Find free projectile slot
    lea  rbx, [proj_data]
    xor  ecx, ecx
.find_proj:
    cmp  ecx, MAX_PROJ
    jge  .update_projectiles
    movss xmm0, [rbx + 24]
    ucomiss xmm0, [g_zero]
    jbe  .fire_proj
    add  rbx, PROJ_STRIDE
    inc  ecx
    jmp  .find_proj

.fire_proj:
    dec  dword [pouch_fish]
    mov  dword [rbx + 28], 0
    cmp  dword [pouch_golden], 0
    jle  .not_gold_shot
    dec  dword [pouch_golden]
    mov  dword [rbx + 28], 1
.not_gold_shot:

    mov  eax, __float32__(1.0)
    mov  [beak_open], eax
    mov  eax, __float32__(-1.8)
    mov  [pouch_jiggle_vel], eax

    ; Start at Pelican Beak tip!
    movss xmm0, [rbp - 28]      ; fwd_x
    addss xmm0, [bike_x]
    movss [rbx + 0], xmm0
    movss xmm1, [bike_y]
    mov   eax, __float32__(1.68)
    movd  xmm2, eax
    addss xmm1, xmm2
    movss [rbx + 4], xmm1
    movss xmm2, [rbp - 32]      ; fwd_z
    addss xmm2, [bike_z]
    movss [rbx + 8], xmm2

    ; Default launch velocity: forward * 30.0 + upward 5.5
    mov   eax, __float32__(30.0)
    movd  xmm3, eax
    movss xmm0, [rbp - 28]
    mulss xmm0, xmm3
    movss [rbx + 12], xmm0
    mov   eax, __float32__(5.5)
    mov   [rbx + 16], eax
    movss xmm2, [rbp - 32]
    mulss xmm2, xmm3
    movss [rbx + 20], xmm2

    ; Smart Arcade Aim Assist: if an active Hungry Seal is within 25m, aim parabolic arc at its basket!
    lea  r12, [seals_data]
    xor  r13d, r13d
.aim_seal_loop:
    cmp  r13d, MAX_SEALS
    jge  .proj_armed
    cmp  dword [r12 + 16], 0
    je   .aim_seal_nxt

    movss xmm0, [r12 + 0]
    subss xmm0, [rbx + 0]       ; dx
    movss xmm1, [r12 + 4]
    addss xmm1, [g_one]
    subss xmm1, [rbx + 4]       ; dy
    movss xmm2, [r12 + 8]
    subss xmm2, [rbx + 8]       ; dz

    movaps xmm3, xmm0
    mulss  xmm3, xmm3
    movaps xmm4, xmm2
    mulss  xmm4, xmm4
    addss  xmm3, xmm4
    sqrtss xmm3, xmm3           ; horiz dist
    mov   eax, __float32__(25.0)
    movd  xmm4, eax
    ucomiss xmm3, xmm4
    ja    .aim_seal_nxt
    mov   eax, __float32__(0.5)
    movd  xmm4, eax
    maxss xmm3, xmm4

    ; Flight time T = dist / 28.0 -> vx = dx/T, vz = dz/T, vy = dy/T + 0.5*16.0*T!
    mov   eax, __float32__(28.0)
    movd  xmm4, eax
    divss xmm3, xmm4            ; T
    divss xmm0, xmm3
    movss [rbx + 12], xmm0
    divss xmm2, xmm3
    movss [rbx + 20], xmm2
    divss xmm1, xmm3
    mov   eax, __float32__(8.0) ; 0.5 * g_proj (16.0)
    movd  xmm4, eax
    mulss xmm4, xmm3
    addss xmm1, xmm4
    movss [rbx + 16], xmm1
    jmp   .proj_armed

.aim_seal_nxt:
    add  r12, SEAL_STRIDE
    inc  r13d
    jmp  .aim_seal_loop

.proj_armed:
    mov  eax, __float32__(1.8)
    mov  [rbx + 24], eax        ; life = 1.8s

    ; --- Step Spit Projectiles & Check Hits on Hungry Seals / Crabs! ---
.update_projectiles:
    lea  rbx, [proj_data]
    xor  r12d, r12d
.proj_sim_loop:
    cmp  r12d, MAX_PROJ
    jge  .update_seals_and_foes

    movss xmm0, [rbx + 24]
    ucomiss xmm0, [g_zero]
    jbe  .proj_sim_nxt
    subss xmm0, [rbp - 4]
    movss [rbx + 24], xmm0

    ; Integrate projectile pos & gravity (g = 16.0)
    movss xmm0, [rbx + 12]
    mulss xmm0, [rbp - 4]
    addss xmm0, [rbx + 0]
    movss [rbx + 0], xmm0

    movss xmm0, [rbx + 16]
    mov   eax, __float32__(16.0)
    movd  xmm1, eax
    mulss xmm1, [rbp - 4]
    subss xmm0, xmm1
    movss [rbx + 16], xmm0
    mulss xmm0, [rbp - 4]
    addss xmm0, [rbx + 4]
    movss [rbx + 4], xmm0

    movss xmm0, [rbx + 20]
    mulss xmm0, [rbp - 4]
    addss xmm0, [rbx + 8]
    movss [rbx + 8], xmm0

    ; 1) Check hit against Active Hungry Seals (< 3.2m radius!)
    lea  r13, [seals_data]
    xor  ecx, ecx
    mov  [rbp - 56], ecx
.proj_seal_chk:
    mov  ecx, [rbp - 56]
    cmp  ecx, MAX_SEALS
    jge  .proj_foe_chk
    cmp  dword [r13 + 16], 0
    je   .proj_seal_nxt

    movss xmm0, [r13 + 0]
    subss xmm0, [rbx + 0]
    mulss xmm0, xmm0
    movss xmm1, [r13 + 8]
    subss xmm1, [rbx + 8]
    mulss xmm1, xmm1
    addss xmm0, xmm1
    mov   eax, __float32__(11.0) ; 3.3m hit radius
    movd  xmm1, eax
    ucomiss xmm0, xmm1
    ja    .proj_seal_nxt

    ; BULLSEYE DELIVERY TO HUNGRY SEAL!
    mov  dword [rbx + 24], 0    ; consume projectile
    inc  dword [deliveries_made]
    inc  dword [combo_count]

    ; Points: 150 base (x2 if Golden Fish, x2 if Airborne Sky Delivery!)
    mov  edi, 150
    cmp  dword [rbx + 28], 0
    je   .chk_air_deliv
    add  edi, 150
.chk_air_deliv:
    cmp  dword [bike_grounded], 0
    jne  .ground_deliv_banner
    add  edi, 180
    mov  [rbp - 60], edi
    mov  edi, BANNER_SKY_DELIVERY
    jmp  .fire_deliv_score
.ground_deliv_banner:
    mov  [rbp - 60], edi
    mov  edi, BANNER_DELIVERY
.fire_deliv_score:
    mov  eax, __float32__(1.7)
    movd xmm0, eax
    call trigger_banner
    mov  edi, [rbp - 60]
    call add_score_combo

    ; Add +3.5s Express Shift Bonus Time!
    movss xmm0, [shift_timer]
    mov   eax, __float32__(3.5)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss [shift_timer], xmm0

    ; Fireworks burst at seal basket!
    movss xmm0, [r13 + 0]
    movss xmm1, [r13 + 4]
    addss xmm1, [g_two]
    movss xmm2, [r13 + 8]
    mov   eax, __float32__(1.0)
    movd  xmm3, eax
    mov   eax, __float32__(0.65)
    movd  xmm4, eax
    mov   eax, __float32__(0.15)
    movd  xmm5, eax
    mov   edi, 18
    call spawn_burst_particles

    ; Decrement seal's fish_needed; if 0 -> SEAL ORDER COMPLETED!
    dec  dword [r13 + 20]
    cmp  dword [r13 + 20], 0
    jg   .proj_sim_nxt

    mov  dword [r13 + 16], 0    ; order satisfied!
    mov  eax, __float32__(2.8)
    mov  [r13 + 24], eax        ; seal backflip cheer!
    inc  dword [seals_completed]
    mov  edi, 500
    call add_score_combo
    movss xmm0, [shift_timer]
    mov   eax, __float32__(9.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss [shift_timer], xmm0
    mov  edi, BANNER_ORDER_DONE
    mov  eax, __float32__(2.2)
    movd xmm0, eax
    call trigger_banner
    call activate_next_hungry_seal
    jmp  .proj_sim_nxt

.proj_seal_nxt:
    add  r13, SEAL_STRIDE
    inc  dword [rbp - 56]
    jmp  .proj_seal_chk

    ; 2) Check projectile bonking Giant Crabs or Pirate Seagulls!
.proj_foe_chk:
    lea  r13, [foes_data]
    xor  ecx, ecx
.pfoe_loop:
    cmp  ecx, MAX_FOES
    jge  .proj_sim_nxt
    movss xmm0, [r13 + 28]
    ucomiss xmm0, [g_zero]
    ja   .pfoe_nxt

    movss xmm0, [r13 + 0]
    subss xmm0, [rbx + 0]
    mulss xmm0, xmm0
    movss xmm1, [r13 + 8]
    subss xmm1, [rbx + 8]
    mulss xmm1, xmm1
    addss xmm0, xmm1
    mov   eax, __float32__(6.25) ; 2.5m bonk radius
    movd  xmm1, eax
    ucomiss xmm0, xmm1
    ja    .pfoe_nxt

    ; BONKED CRAB / SEAGULL!
    mov  dword [rbx + 24], 0
    mov  eax, __float32__(4.0)
    mov  [r13 + 28], eax
    inc  dword [combo_count]
    mov  edi, 200
    call add_score_combo
    mov  edi, BANNER_CRAB_BONK
    mov  eax, __float32__(1.6)
    movd xmm0, eax
    call trigger_banner
    jmp  .proj_sim_nxt

.pfoe_nxt:
    add  r13, FOE_STRIDE
    inc  ecx
    jmp  .pfoe_loop

.proj_sim_nxt:
    add  rbx, PROJ_STRIDE
    inc  r12d
    jmp  .proj_sim_loop

    ; =========================================================================
    ; 8. UPDATE SEALS, CRABS, PIRATE SEAGULLS & PARTICLES
    ; =========================================================================
.update_seals_and_foes:
    lea  rbx, [seals_data]
    xor  ecx, ecx
.seal_cheer_upd:
    cmp  ecx, MAX_SEALS
    jge  .upd_foes_start
    movss xmm0, [rbx + 24]
    subss xmm0, [rbp - 4]
    maxss xmm0, [g_zero]
    movss [rbx + 24], xmm0
    add  rbx, SEAL_STRIDE
    inc  ecx
    jmp  .seal_cheer_upd

.upd_foes_start:
    lea  rbx, [foes_data]
    xor  r12d, r12d
.foe_upd_loop:
    cmp  r12d, MAX_FOES
    jge  .upd_parts_start

    movss xmm0, [rbx + 40]      ; hit_cooldown
    subss xmm0, [rbp - 4]
    maxss xmm0, [g_zero]
    movss [rbx + 40], xmm0

    movss xmm0, [rbx + 28]      ; stun_timer
    ucomiss xmm0, [g_zero]
    jbe  .foe_active_ai
    subss xmm0, [rbp - 4]
    maxss xmm0, [g_zero]
    movss [rbx + 28], xmm0
    jmp  .foe_upd_nxt

.foe_active_ai:
    cmp  dword [rbx + 32], FOE_TYPE_CRAB
    jne  .gull_ai

    ; Giant Crab scuttles back & forth radially across the road!
    movss xmm0, [world_time]
    mov   eax, __float32__(1.8)
    movd  xmm1, eax
    mulss xmm0, xmm1
    addss xmm0, [rbx + 24]
    call sinf wrt ..plt
    mulss xmm0, [rbx + 36]      ; offset (-4.4 .. +4.4)
    movss [rbp - 52], xmm0

    movss xmm0, [rbx + 20]      ; radial angle
    call cosf wrt ..plt
    mulss xmm0, [rbp - 52]
    addss xmm0, [rbx + 12]
    movss [rbx + 0], xmm0

    movss xmm0, [rbx + 20]
    call sinf wrt ..plt
    mulss xmm0, [rbp - 52]
    addss xmm0, [rbx + 16]
    movss [rbx + 8], xmm0

    movss xmm0, [rbx + 0]
    movss xmm1, [rbx + 8]
    call get_surface_height
    movss [rbx + 4], xmm0
    jmp  .chk_foe_player_hit

.gull_ai:
    ; Pirate Seagull circles overhead (dips lower to y=2.1m when player has fish!)
    movss xmm0, [world_time]
    mov   eax, __float32__(1.1)
    movd  xmm1, eax
    mulss xmm0, xmm1
    addss xmm0, [rbx + 24]
    movss [rbp - 52], xmm0
    addss xmm0, [g_pi]
    mulss xmm0, [g_half]
    movss [rbx + 20], xmm0      ; facing tangent

    movss xmm0, [rbp - 52]
    call cosf wrt ..plt
    mulss xmm0, [rbx + 36]
    addss xmm0, [rbx + 12]
    movss [rbx + 0], xmm0

    movss xmm0, [rbp - 52]
    call sinf wrt ..plt
    mulss xmm0, [rbx + 36]
    addss xmm0, [rbx + 16]
    movss [rbx + 8], xmm0

    mov  eax, __float32__(4.8)
    cmp  dword [pouch_fish], 3
    jl   .set_gull_y
    mov  eax, __float32__(2.4)
.set_gull_y:
    mov  [rbx + 4], eax

.chk_foe_player_hit:
    movss xmm0, [rbx + 40]      ; hit_cooldown > 0?
    ucomiss xmm0, [g_zero]
    ja   .foe_upd_nxt

    movss xmm0, [rbx + 0]
    subss xmm0, [bike_x]
    mulss xmm0, xmm0
    movss xmm1, [rbx + 4]
    subss xmm1, [bike_y]
    subss xmm1, [g_half]
    mulss xmm1, xmm1
    addss xmm0, xmm1
    movss xmm1, [rbx + 8]
    subss xmm1, [bike_z]
    mulss xmm1, xmm1
    addss xmm0, xmm1

    mov   eax, __float32__(2.6) ; ~1.6m collision radius
    movd  xmm1, eax
    ucomiss xmm0, xmm1
    ja    .foe_upd_nxt

    ; If Puffer-Jet Turbo active -> bowl the crab/seagull flying!
    movss xmm0, [turbo_timer]
    ucomiss xmm0, [g_zero]
    jbe  .foe_bumps_pelican

    mov  eax, __float32__(4.0)
    mov  [rbx + 28], eax
    mov  edi, 200
    call add_score_combo
    mov  edi, BANNER_CRAB_BONK
    mov  eax, __float32__(1.5)
    movd xmm0, eax
    call trigger_banner
    jmp  .foe_upd_nxt

.foe_bumps_pelican:
    mov  eax, __float32__(2.0)
    mov  [rbx + 40], eax        ; 2s invulnerability
    mov  eax, __float32__(0.35)
    mov  [screen_shake], eax
    mov  eax, __float32__(7.2)
    mov  [bike_vy], eax
    mov  dword [bike_grounded], 0
    movss xmm0, [bike_speed]
    mulss xmm0, [g_half]
    movss [bike_speed], xmm0
    mov  eax, __float32__(2.2)
    mov  [pouch_jiggle_vel], eax

    cmp  dword [pouch_fish], 0
    jle  .foe_upd_nxt
    dec  dword [pouch_fish]
    cmp  dword [pouch_golden], 0
    jle  .foe_upd_nxt
    mov  eax, [pouch_golden]
    cmp  eax, [pouch_fish]
    jle  .foe_upd_nxt
    mov  eax, [pouch_fish]
    mov  [pouch_golden], eax

.foe_upd_nxt:
    add  rbx, FOE_STRIDE
    inc  r12d
    jmp  .foe_upd_loop

    ; --- Step 3D Particles ---
.upd_parts_start:
    lea  rbx, [particles_data]
    xor  r12d, r12d
.part_upd_loop:
    cmp  r12d, MAX_PARTICLES
    jge  .update_tutorial_and_hints

    movss xmm0, [rbx + 40]
    ucomiss xmm0, [g_zero]
    jbe  .part_upd_nxt
    subss xmm0, [rbp - 4]
    movss [rbx + 40], xmm0

    movss xmm0, [rbx + 12]
    mulss xmm0, [rbp - 4]
    addss xmm0, [rbx + 0]
    movss [rbx + 0], xmm0

    movss xmm0, [rbx + 16]
    mov   eax, __float32__(12.0)
    movd  xmm1, eax
    mulss xmm1, [rbp - 4]
    subss xmm0, xmm1
    movss [rbx + 16], xmm0
    mulss xmm0, [rbp - 4]
    addss xmm0, [rbx + 4]
    movss [rbx + 4], xmm0

    movss xmm0, [rbx + 20]
    mulss xmm0, [rbp - 4]
    addss xmm0, [rbx + 8]
    movss [rbx + 8], xmm0

.part_upd_nxt:
    add  rbx, PART_STRIDE
    inc  r12d
    jmp  .part_upd_loop

    ; =========================================================================
    ; 8B. INTERACTIVE 6-STEP TUTORIAL PROGRESSION & SMART CONTEXTUAL HINTS!
    ; =========================================================================
.update_tutorial_and_hints:
    mov  eax, [tutorial_stage]
    cmp  eax, TUT_STEP_RIDE
    je   .tut_s1_ride
    cmp  eax, TUT_STEP_SCOOP
    je   .tut_s2_scoop
    cmp  eax, TUT_STEP_GLIDE
    je   .tut_s3_glide
    cmp  eax, TUT_STEP_BELL
    je   .tut_s4_bell
    cmp  eax, TUT_STEP_DELIVER
    je   .tut_s5_deliver
    cmp  eax, TUT_STEP_TURBO
    je   .tut_s6_turbo
    jmp  .compute_ctx_hint

.tut_s1_ride:
    ; Step 1/6: Ride at least 14 meters using W/S + A/D!
    movss xmm0, [bike_speed]
    ucomiss xmm0, [g_zero]
    jae  .t1_abs
    movss xmm1, [g_zero]
    subss xmm1, xmm0
    movaps xmm0, xmm1
.t1_abs:
    mulss xmm0, [rbp - 4]
    mov   eax, __float32__(0.0714286) ; 1 / 14.0m
    movd  xmm1, eax
    mulss xmm0, xmm1
    addss xmm0, [tutorial_progress]
    movss [tutorial_progress], xmm0
    ucomiss xmm0, [g_one]
    jb    .compute_ctx_hint
    mov   dword [tutorial_stage], TUT_STEP_SCOOP
    mov   dword [tutorial_progress], 0
    jmp   .compute_ctx_hint

.tut_s2_scoop:
    ; Step 2/6: Hold [J]/[SHIFT] to open giant beak and scoop at least 1 fish!
    cmp  dword [pouch_fish], 1
    jge  .t2_done
    movss xmm0, [beak_open]
    mulss xmm0, [g_half]
    maxss xmm0, [tutorial_progress]
    movss [tutorial_progress], xmm0
    jmp   .compute_ctx_hint
.t2_done:
    mov   dword [tutorial_stage], TUT_STEP_GLIDE
    mov   dword [tutorial_progress], 0
    jmp   .compute_ctx_hint

.tut_s3_glide:
    ; Step 3/6: Jump or hit a ramp and hold [SPACE] in mid-air to Wing-Glide!
    cmp  dword [bike_grounded], 0
    jne  .compute_ctx_hint
    movss xmm0, [wing_spread]
    mov   eax, __float32__(0.55)
    movd  xmm1, eax
    ucomiss xmm0, xmm1
    jb    .compute_ctx_hint
    movss xmm0, [rbp - 4]
    mov   eax, __float32__(2.5) ; 0.40s of wing-gliding!
    movd  xmm1, eax
    mulss xmm0, xmm1
    addss xmm0, [tutorial_progress]
    movss [tutorial_progress], xmm0
    ucomiss xmm0, [g_one]
    jb    .compute_ctx_hint
    mov   dword [tutorial_stage], TUT_STEP_BELL
    mov   dword [tutorial_progress], 0
    jmp   .compute_ctx_hint

.tut_s4_bell:
    ; Step 4/6: Press [B] to ring your bicycle bell + pelican honk shockwave!
    movss xmm0, [bell_wave_timer]
    ucomiss xmm0, [g_zero]
    jbe   .compute_ctx_hint
    mov   dword [tutorial_stage], TUT_STEP_DELIVER
    mov   dword [tutorial_progress], 0
    ; Ensure player has at least 1 fish ready if they want to test spitting right away,
    ; or let them scoop if 0 (shown in Step 5 prompt!)
    jmp   .compute_ctx_hint

.tut_s5_deliver:
    ; Step 5/6: Follow top compass arrow to a Hungry Seal and press [K]/[F]/[ENTER]!
    cmp  dword [deliveries_made], 1
    jge  .t5_done
    xorps xmm0, xmm0
    cmp  dword [pouch_fish], 0
    jle  .t5_prog
    mov  eax, __float32__(0.45)
    movd xmm0, eax
.t5_prog:
    movss [tutorial_progress], xmm0
    jmp   .compute_ctx_hint
.t5_done:
    mov   dword [tutorial_stage], TUT_STEP_TURBO
    mov   dword [tutorial_progress], 0
    mov   dword [puffer_ready], 1   ; Grant complimentary Puffer charge to practice Step 6!
    jmp   .compute_ctx_hint

.tut_s6_turbo:
    ; Step 6/6: Press [L] or [CTRL] to unleash Pufferfish Turbo Jet!
    movss xmm0, [turbo_timer]
    ucomiss xmm0, [g_zero]
    jbe   .t6_waiting
    movss xmm0, [rbp - 4]
    addss xmm0, [tutorial_progress]
    movss [tutorial_progress], xmm0
    ucomiss xmm0, [g_one]
    jb    .compute_ctx_hint
    ; GRADUATED TUTORIAL! Reset fresh 90s Express Shift timer!
    mov   dword [tutorial_stage], TUT_DONE
    mov   dword [tutorial_progress], 0
    mov   eax, __float32__(90.0)
    mov   [shift_timer], eax
    mov   edi, BANNER_TUT_GRADUATE
    mov   eax, __float32__(3.6)
    movd  xmm0, eax
    call  trigger_banner
    jmp   .compute_ctx_hint
.t6_waiting:
    cmp   dword [puffer_ready], 0
    je    .compute_ctx_hint
    mov   eax, __float32__(0.45)
    movd  xmm0, eax
    maxss xmm0, [tutorial_progress]
    movss [tutorial_progress], xmm0

    ; --- Smart Contextual Coach Detector (Live Situation-Aware Tactical Hints!) ---
.compute_ctx_hint:
    ; 1. Puffer-Jet Active -> highlight lagoon water hydroplaning!
    movss xmm0, [turbo_timer]
    ucomiss xmm0, [g_zero]
    jbe   .ctx_chk_foes
    mov   dword [context_hint_id], CTX_HINT_TURBO_WATER
    jmp   .update_cam_only

.ctx_chk_foes:
    ; 2. Scan nearby Pirate Seagulls (<16m while holding fish) & Giant Red Crabs (<14m)
    lea  rbx, [foes_data]
    xor  ecx, ecx
.ctx_foe_loop:
    cmp  ecx, MAX_FOES
    jge  .ctx_chk_air
    movss xmm0, [rbx + 28]      ; stunned?
    ucomiss xmm0, [g_zero]
    ja   .ctx_foe_nxt

    movss xmm0, [rbx + 0]
    subss xmm0, [bike_x]
    mulss xmm0, xmm0
    movss xmm1, [rbx + 8]
    subss xmm1, [bike_z]
    mulss xmm1, xmm1
    addss xmm0, xmm1

    cmp  dword [rbx + 32], FOE_TYPE_SEAGULL
    jne  .ctx_is_crab
    cmp  dword [pouch_fish], 1
    jl   .ctx_foe_nxt
    mov  eax, __float32__(256.0) ; 16m^2
    movd xmm1, eax
    ucomiss xmm0, xmm1
    ja   .ctx_foe_nxt
    mov  dword [context_hint_id], CTX_HINT_SEAGULL_NEAR
    jmp  .update_cam_only

.ctx_is_crab:
    mov  eax, __float32__(196.0) ; 14m^2
    movd xmm1, eax
    ucomiss xmm0, xmm1
    ja   .ctx_foe_nxt
    mov  dword [context_hint_id], CTX_HINT_CRAB_NEAR
    jmp  .update_cam_only

.ctx_foe_nxt:
    add  rbx, FOE_STRIDE
    inc  ecx
    jmp  .ctx_foe_loop

.ctx_chk_air:
    ; 3. Currently airborne?
    cmp  dword [bike_grounded], 0
    jne  .ctx_chk_seals
    mov  dword [context_hint_id], CTX_HINT_AIRBORNE
    jmp  .update_cam_only

.ctx_chk_seals:
    ; 4. Active Hungry Seal within 25m delivery range?
    lea  rbx, [seals_data]
    xor  ecx, ecx
.ctx_seal_loop:
    cmp  ecx, MAX_SEALS
    jge  .ctx_chk_puffer
    cmp  dword [rbx + 16], 0
    je   .ctx_seal_nxt
    movss xmm0, [rbx + 0]
    subss xmm0, [bike_x]
    mulss xmm0, xmm0
    movss xmm1, [rbx + 8]
    subss xmm1, [bike_z]
    mulss xmm1, xmm1
    addss xmm0, xmm1
    mov  eax, __float32__(625.0) ; 25m^2
    movd xmm1, eax
    ucomiss xmm0, xmm1
    ja   .ctx_seal_nxt

    cmp  dword [pouch_fish], 0
    jle  .ctx_seal_empty
    mov  dword [context_hint_id], CTX_HINT_SEAL_READY
    jmp  .update_cam_only
.ctx_seal_empty:
    mov  dword [context_hint_id], CTX_HINT_SEAL_NEED_FISH
    jmp  .update_cam_only

.ctx_seal_nxt:
    add  rbx, SEAL_STRIDE
    inc  ecx
    jmp  .ctx_seal_loop

.ctx_chk_puffer:
    ; 5. Puffer-Jet Charged & Ready?
    cmp  dword [puffer_ready], 0
    je   .ctx_chk_heavy
    mov  dword [context_hint_id], CTX_HINT_PUFFER_READY
    jmp  .update_cam_only

.ctx_chk_heavy:
    ; 6. Heavy Throat Pouch (6+/8)?
    cmp  dword [pouch_fish], 6
    jl   .ctx_chk_ramp
    mov  dword [context_hint_id], CTX_HINT_POUCH_HEAVY
    jmp  .update_cam_only

.ctx_chk_ramp:
    ; 7. Stunt Ramp nearby (< 16m)?
    lea  rbx, [ramps_data]
    xor  ecx, ecx
.ctx_ramp_loop:
    cmp  ecx, MAX_RAMPS
    jge  .ctx_default
    movss xmm0, [rbx + 0]
    subss xmm0, [bike_x]
    mulss xmm0, xmm0
    movss xmm1, [rbx + 4]
    subss xmm1, [bike_z]
    mulss xmm1, xmm1
    addss xmm0, xmm1
    mov  eax, __float32__(240.0)
    movd xmm1, eax
    ucomiss xmm0, xmm1
    ja   .ctx_ramp_nxt
    mov  dword [context_hint_id], CTX_HINT_RAMP_AHEAD
    jmp  .update_cam_only
.ctx_ramp_nxt:
    add  rbx, RAMP_STRIDE
    inc  ecx
    jmp  .ctx_ramp_loop

.ctx_default:
    mov  dword [context_hint_id], CTX_HINT_DEFAULT

    ; =========================================================================
    ; 9. 3-MODE DYNAMIC CAMERA (Chase Cam / Side Action Cam / First-Person Beak!)
    ; =========================================================================
.update_cam_only:
    movss xmm0, [bike_yaw]
    call sinf wrt ..plt
    movss [rbp - 28], xmm0      ; fwd_x
    movss xmm0, [bike_yaw]
    call cosf wrt ..plt
    movss [rbp - 32], xmm0      ; fwd_z

    mov  eax, [cam_mode]
    cmp  eax, CAM_BEAK_FPV
    je   .cam_fpv
    cmp  eax, CAM_SIDE_ACTION
    je   .cam_side

    ; --- Default Mode 0: Dynamic Spring-Damped 3rd-Person Chase Cam ---
    ; Pulls back slightly at higher speed / turbo!
    mov   eax, __float32__(6.8)
    movd  xmm2, eax
    movss xmm0, [turbo_timer]
    ucomiss xmm0, [g_zero]
    jbe   .chase_dist_ok
    mov   eax, __float32__(8.2)
    movd  xmm2, eax
.chase_dist_ok:
    ; target_cam = bike - fwd * dist + (0, 3.15, 0)
    movss xmm0, [rbp - 28]
    mulss xmm0, xmm2
    movss xmm3, [bike_x]
    subss xmm3, xmm0            ; tx

    movss xmm4, [bike_y]
    mov   eax, __float32__(3.15)
    movd  xmm0, eax
    addss xmm4, xmm0            ; ty

    movss xmm0, [rbp - 32]
    mulss xmm0, xmm2
    movss xmm5, [bike_z]
    subss xmm5, xmm0            ; tz

    cmp  dword [cam_initialized], 0
    jne  .smooth_chase
    mov  dword [cam_initialized], 1
    movss [cam_x], xmm3
    movss [cam_y], xmm4
    movss [cam_z], xmm5
    jmp  .chase_look

.smooth_chase:
    mov   eax, __float32__(8.5)
    movd  xmm6, eax
    mulss xmm6, [rbp - 4]
    minss xmm6, [g_one]

    movss xmm0, [cam_x]
    subss xmm3, xmm0
    mulss xmm3, xmm6
    addss xmm0, xmm3
    movss [cam_x], xmm0

    movss xmm0, [cam_y]
    subss xmm4, xmm0
    mulss xmm4, xmm6
    addss xmm0, xmm4
    movss [cam_y], xmm0

    movss xmm0, [cam_z]
    subss xmm5, xmm0
    mulss xmm5, xmm6
    addss xmm0, xmm5
    movss [cam_z], xmm0

.chase_look:
    ; Prevent camera from ever dipping below terrain + 1.0m
    movss xmm0, [cam_x]
    movss xmm1, [cam_z]
    call get_surface_height
    addss xmm0, [g_one]
    maxss xmm0, [cam_y]
    movss [cam_y], xmm0

    mov   eax, __float32__(3.2)
    movd  xmm2, eax
    movss xmm0, [rbp - 28]
    mulss xmm0, xmm2
    addss xmm0, [bike_x]
    movss [cam_look_x], xmm0

    movss xmm0, [bike_y]
    mov   eax, __float32__(1.45)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss [cam_look_y], xmm0

    movss xmm0, [rbp - 32]
    mulss xmm0, xmm2
    addss xmm0, [bike_z]
    movss [cam_look_z], xmm0
    jmp   .cam_done

.cam_side:
    ; --- Mode 1: Heroic 3/4 Diagonal Action Cam (showcases IK legs & giant pouch!) ---
    ; right_vec = (-fwd_z, 0, +fwd_x)
    mov   eax, __float32__(4.8)
    movd  xmm2, eax
    mov   eax, __float32__(3.6)
    movd  xmm3, eax

    movss xmm0, [bike_x]
    movss xmm1, [rbp - 32]
    mulss xmm1, xmm2
    subss xmm0, xmm1
    movss xmm1, [rbp - 28]
    mulss xmm1, xmm3
    subss xmm0, xmm1
    movss [cam_x], xmm0

    movss xmm0, [bike_y]
    mov   eax, __float32__(2.35)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss [cam_y], xmm0

    movss xmm0, [bike_z]
    movss xmm1, [rbp - 28]
    mulss xmm1, xmm2
    addss xmm0, xmm1
    movss xmm1, [rbp - 32]
    mulss xmm1, xmm3
    subss xmm0, xmm1
    movss [cam_z], xmm0

    movss xmm0, [bike_x]
    addss xmm0, [rbp - 28]
    movss [cam_look_x], xmm0
    movss xmm0, [bike_y]
    mov   eax, __float32__(1.25)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss [cam_look_y], xmm0
    movss xmm0, [bike_z]
    addss xmm0, [rbp - 32]
    movss [cam_look_z], xmm0
    jmp   .cam_done

.cam_fpv:
    ; --- Mode 2: First-Person Pelican Beak & Handlebars Cockpit Cam! ---
    mov   eax, __float32__(0.08)
    movd  xmm2, eax
    movss xmm0, [rbp - 28]
    mulss xmm0, xmm2
    addss xmm0, [bike_x]
    movss [cam_x], xmm0

    movss xmm0, [bike_y]
    mov   eax, __float32__(1.88)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss [cam_y], xmm0

    movss xmm0, [rbp - 32]
    mulss xmm0, xmm2
    addss xmm0, [bike_z]
    movss [cam_z], xmm0

    mov   eax, __float32__(12.0)
    movd  xmm2, eax
    movss xmm0, [rbp - 28]
    mulss xmm0, xmm2
    addss xmm0, [bike_x]
    movss [cam_look_x], xmm0

    movss xmm0, [bike_y]
    mov   eax, __float32__(1.45)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss [cam_look_y], xmm0

    movss xmm0, [rbp - 32]
    mulss xmm0, xmm2
    addss xmm0, [bike_z]
    movss [cam_look_z], xmm0

.cam_done:
    mov  rbx, [rbp - 96]
    mov  r12, [rbp - 104]
    mov  r13, [rbp - 112]
    mov  rsp, rbp
    pop  rbp
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
