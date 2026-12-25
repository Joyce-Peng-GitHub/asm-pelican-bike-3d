; =============================================================================
; pelican_bike.asm - Articulated 3D Pelican Riding a Beach-Cruiser Bicycle
; Features:
;   - Tubular coral-red 3D diamond bicycle frame, rear wooden fish-crate rack,
;     steerable front fork, cruiser handlebars, glinting brass bike bell
;   - Spinning 3D rubber tires, chrome rims & 8 spokes on both wheels
;   - Rotating crankset & pedals with analytical 2-Bone IK orange pelican legs
;     & webbed feet pumping the pedals in real 3D circles
;   - Wing-tips gripping handlebars on ground -> 2.8m flapping 2-segment wings
;     soaring in mid-air when wing-gliding!
;   - Expressive googly-eyed pelican head, crest feathers, opening giant beak,
;     3D inflatable & jiggling gular throat pouch + wiggling fish tails!
;   - First-Person Beak & Handlebars Cockpit Renderer (CAM_BEAK_FPV)
; =============================================================================
default rel
%define IN_PELICAN_BIKE

%include "constants.inc"
%include "state.inc"

extern sinf
extern cosf
extern glPushMatrix
extern glPopMatrix
extern glTranslatef
extern glRotatef
extern glScalef

section .data
    align 16
    pb_zero         dd 0.0
    pb_one          dd 1.0
    pb_neg_one      dd -1.0
    pb_half         dd 0.5
    pb_two          dd 2.0
    pb_rad2deg      dd 57.2957795
    pb_90           dd 90.0
    pb_neg_90       dd -90.0
    pb_45           dd 45.0
    pb_18           dd 18.0
    pb_beak_max_deg dd 42.0

    ; Wheel & Crank dimensions
    f_wheel_y       dd 0.38
    f_rear_z        dd -0.64
    f_front_z       dd 0.68
    f_tire_R        dd 0.335
    f_tire_r        dd 0.048
    f_rim_R         dd 0.292
    f_rim_r         dd 0.020
    f_spoke_len     dd 0.58
    f_spoke_r       dd 0.011
    f_bb_y          dd 0.36
    f_bb_z          dd -0.10
    f_crank_r       dd 0.165
    f_pedal_x       dd 0.135
    f_neg_pedal_x   dd -0.135

    ; Leg IK constants
    f_thigh_len     dd 0.44
    f_shin_len      dd 0.44
    f_hip_y         dd 1.02
    f_hip_z         dd -0.24
    ik_hint_L       dd 0.08, 0.45, 1.0
    ik_hint_R       dd -0.08, 0.45, 1.0

    ; Pouch & Wing animation constants
    f_pouch_base_rx dd 0.090
    f_pouch_base_ry dd 0.072
    f_pouch_base_rz dd 0.285
    f_pouch_inc_rx  dd 0.023
    f_pouch_inc_ry  dd 0.028
    f_pouch_open_ry dd 0.095
    f_jiggle_amp    dd 0.045
    f_tail_wag_freq dd 17.0
    f_tail_wag_amp  dd 22.0
    f_bob_amp       dd 0.025
    f_flap_amp1     dd 38.0
    f_flap_amp2     dd 30.0
    f_flap_lag      dd 0.65

    ; Colors (R, G, B)
    col_coral       dd 0.95, 0.25, 0.18
    col_teal        dd 0.12, 0.68, 0.72
    col_chrome      dd 0.84, 0.87, 0.91
    col_tire        dd 0.14, 0.15, 0.17
    col_leather     dd 0.38, 0.22, 0.11
    col_wood        dd 0.72, 0.48, 0.24
    col_brass       dd 0.98, 0.82, 0.18
    col_feather_w   dd 0.97, 0.97, 0.94
    col_feather_tip dd 0.16, 0.18, 0.22
    col_crown_gold  dd 0.99, 0.91, 0.58
    col_leg_orange  dd 0.98, 0.47, 0.07
    col_beak_top    dd 1.00, 0.64, 0.12
    col_beak_nail   dd 0.94, 0.22, 0.18
    col_pouch       dd 1.00, 0.53, 0.18
    col_pouch_full  dd 1.00, 0.42, 0.24
    col_silver_fish dd 0.72, 0.84, 0.95
    col_gold_fish   dd 1.00, 0.84, 0.15
    col_jet_cyan    dd 0.20, 0.95, 1.00

    ; Frame tube constants
    f_r_frame       dd 0.035
    f_r_stay        dd 0.022
    f_r_fork        dd 0.025
    f_r_bar         dd 0.026
    f_r_leg         dd 0.042
    f_r_shin        dd 0.034

section .text
    global render_pelican_and_bike
    global render_beak_fpv_overlay

; -----------------------------------------------------------------------------
; Helper: load RGB from [rdi] and call set_color_rgb
; -----------------------------------------------------------------------------
set_col_ptr:
    push rbp
    mov  rbp, rsp
    movss xmm0, [rdi + 0]
    movss xmm1, [rdi + 4]
    movss xmm2, [rdi + 8]
    call set_color_rgb
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; Helper: draw_bike_wheel(float spin_deg [xmm0])
; Centered at current origin, wheel lies in YZ plane, rolls forward along +Z
; -----------------------------------------------------------------------------
draw_bike_wheel:
    push rbp
    mov  rbp, rsp
    sub  rsp, 32
    mov  [rbp - 24], rbx
    movss [rbp - 4], xmm0       ; spin_deg

    call glPushMatrix wrt ..plt

    ; Rotate XY torus into YZ bicycle wheel plane
    movss xmm0, [pb_90]
    xorps xmm1, xmm1
    movss xmm2, [pb_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    ; Spin wheel around axle
    movss xmm0, [rbp - 4]
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    movss xmm3, [pb_one]
    call glRotatef wrt ..plt

    ; 1. Rubber tire
    lea  rdi, [col_tire]
    call set_col_ptr
    movss xmm0, [f_tire_R]
    movss xmm1, [f_tire_r]
    mov   edi, 22
    mov   esi, 10
    call draw_torus_wheel

    ; 2. Chrome inner rim
    lea  rdi, [col_chrome]
    call set_col_ptr
    movss xmm0, [f_rim_R]
    movss xmm1, [f_rim_r]
    mov   edi, 20
    mov   esi, 8
    call draw_torus_wheel

    ; 3. 4 Diametric spoke bars (= 8 radial spokes!)
    xor  ebx, ebx
.spoke_loop:
    cmp  ebx, 4
    jge  .spokes_done

    call glPushMatrix wrt ..plt
    cvtsi2ss xmm0, ebx
    mulss xmm0, [pb_45]
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    movss xmm3, [pb_one]
    call glRotatef wrt ..plt

    movss xmm0, [f_spoke_r]
    movss xmm1, [f_spoke_len]
    movss xmm2, [f_spoke_r]
    call draw_box
    call glPopMatrix wrt ..plt

    inc  ebx
    jmp  .spoke_loop

.spokes_done:
    ; 4. Coral hub cap
    lea  rdi, [col_coral]
    call set_col_ptr
    mov   eax, 0x3D8F5C29       ; 0.07f
    movd  xmm0, eax
    movd  xmm1, eax
    mov   eax, 0x3DF5C28F       ; 0.12f
    movd  xmm2, eax
    call draw_box

    call glPopMatrix wrt ..plt

    mov  rbx, [rbp - 24]
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; Helper: draw_pelican_wing(int side_sign [edi]: +1 = Left (+X), -1 = Right (-X),
;                           float grip_x [xmm0], float grip_y [xmm1], float grip_z [xmm2])
; Blends smoothly between holding bicycle handlebars on ground and flapping
; a massive 2.8-meter black-tipped pelican wingspan in mid-air!
; -----------------------------------------------------------------------------
draw_pelican_wing:
    push rbp
    mov  rbp, rsp
    sub  rsp, 64

    cvtsi2ss xmm3, edi
    movss [rbp - 4],  xmm3      ; side (+1.0 or -1.0)
    movss [rbp - 8],  xmm0      ; grip_x
    movss [rbp - 12], xmm1      ; grip_y
    movss [rbp - 16], xmm2      ; grip_z

    ; Shoulder joint in bike space: (side * 0.22, 1.25 + bob, -0.14)
    mov   eax, 0x3E6147AE       ; 0.22f
    movd  xmm0, eax
    mulss xmm0, xmm3
    movss [rbp - 20], xmm0      ; sh_x
    mov   eax, 0x3FA00000       ; 1.25f
    movd  xmm1, eax
    movss [rbp - 24], xmm1      ; sh_y
    mov   eax, 0xBE0F5C29       ; -0.14f
    movd  xmm2, eax
    movss [rbp - 28], xmm2      ; sh_z

    ; Check wing_spread: < 0.22 -> handlebar-holding mode; >= 0.22 -> soaring wing-flap!
    movss xmm4, [wing_spread]
    mov   eax, 0x3E6147AE       ; 0.22f
    movd  xmm5, eax
    ucomiss xmm4, xmm5
    jae   .soaring_wing

    ; --- Ground Handlebar-Holding Wing Pose ---
    ; Elbow at (side * 0.39, 1.19, +0.10)
    mov   eax, 0x3EC7AE14       ; 0.39f
    movd  xmm3, eax
    mulss xmm3, [rbp - 4]
    movss [rbp - 32], xmm3      ; el_x
    mov   eax, 0x3F9851EC       ; 1.19f
    movd  xmm4, eax
    movss [rbp - 36], xmm4      ; el_y
    mov   eax, 0x3DCCCCCD       ; 0.10f
    movd  xmm5, eax
    movss [rbp - 40], xmm5      ; el_z

    ; White upper wing segment (shoulder -> elbow)
    lea  rdi, [col_feather_w]
    call set_col_ptr
    movss xmm0, [rbp - 20]
    movss xmm1, [rbp - 24]
    movss xmm2, [rbp - 28]
    movss xmm3, [rbp - 32]
    movss xmm4, [rbp - 36]
    movss xmm5, [rbp - 40]
    mov   eax, 0x3DC28F5C       ; 0.095f
    movd  xmm6, eax
    mov   eax, 0x3D99999A       ; 0.075f
    movd  xmm7, eax
    call draw_limb_segment

    ; White forearm feather cuff (elbow -> handlebar grip!)
    movss xmm0, [rbp - 32]
    movss xmm1, [rbp - 36]
    movss xmm2, [rbp - 40]
    movss xmm3, [rbp - 8]
    movss xmm4, [rbp - 12]
    movss xmm5, [rbp - 16]
    mov   eax, 0x3D99999A       ; 0.075f
    movd  xmm6, eax
    mov   eax, 0x3D6147AE       ; 0.055f
    movd  xmm7, eax
    call draw_limb_segment

    ; Dark primary wingtip tucked neatly back from elbow
    lea  rdi, [col_feather_tip]
    call set_col_ptr
    movss xmm0, [rbp - 32]
    movss xmm1, [rbp - 36]
    movss xmm2, [rbp - 40]
    mov   eax, 0x3E99999A       ; 0.30f
    movd  xmm3, eax
    mulss xmm3, [rbp - 4]
    mov   eax, 0x3F8A3D71       ; 1.08f
    movd  xmm4, eax
    mov   eax, 0xBEAE147B       ; -0.34f
    movd  xmm5, eax
    mov   eax, 0x3D75C28F       ; 0.06f
    movd  xmm6, eax
    mov   eax, 0x3CCCCCCd       ; 0.025f
    movd  xmm7, eax
    call draw_limb_segment
    jmp  .wing_done

.soaring_wing:
    ; --- Mid-Air Soaring 2-Segment Flapping Wing! ---
    call glPushMatrix wrt ..plt
    movss xmm0, [rbp - 20]
    movss xmm1, [rbp - 24]
    movss xmm2, [rbp - 28]
    call glTranslatef wrt ..plt

    ; Flap angle 1 = sin(wing_flap_phase) * 38 deg * wing_spread
    movss xmm0, [wing_flap_phase]
    call sinf wrt ..plt
    mulss xmm0, [f_flap_amp1]
    mulss xmm0, [wing_spread]
    mulss xmm0, [rbp - 4]       ; mirror rotation around Z for left (+X) vs right (-X)
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    movss xmm3, [pb_one]
    call glRotatef wrt ..plt

    ; Scale span by wing_spread
    movss xmm0, [wing_spread]
    movss xmm1, [pb_one]
    movss xmm2, [pb_one]
    call glScalef wrt ..plt

    ; Inner white wing panel: extends outward side * 0.72m
    lea  rdi, [col_feather_w]
    call set_col_ptr
    call glPushMatrix wrt ..plt
    mov   eax, 0x3EB851EC       ; 0.36f
    movd  xmm0, eax
    mulss xmm0, [rbp - 4]
    xorps xmm1, xmm1
    mov   eax, 0xBD4CCCCD       ; -0.05f
    movd  xmm2, eax
    call glTranslatef wrt ..plt

    mov   eax, 0x3F3851EC       ; 0.72f
    movd  xmm0, eax
    mov   eax, 0x3D8F5C29       ; 0.07f
    movd  xmm1, eax
    mov   eax, 0x3ED70A3D       ; 0.42f
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

    ; Move to outer wrist joint (side * 0.70, 0, -0.04)
    mov   eax, 0x3F333333       ; 0.70f
    movd  xmm0, eax
    mulss xmm0, [rbp - 4]
    xorps xmm1, xmm1
    mov   eax, 0xBD23D70A       ; -0.04f
    movd  xmm2, eax
    call glTranslatef wrt ..plt

    ; Secondary lagged wingtip flap
    movss xmm0, [wing_flap_phase]
    subss xmm0, [f_flap_lag]
    call sinf wrt ..plt
    mulss xmm0, [f_flap_amp2]
    mulss xmm0, [rbp - 4]
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    movss xmm3, [pb_one]
    call glRotatef wrt ..plt

    ; White leading edge + Charcoal-Black primary flight feathers!
    lea  rdi, [col_feather_tip]
    call set_col_ptr
    call glPushMatrix wrt ..plt
    mov   eax, 0x3EB33333       ; 0.35f
    movd  xmm0, eax
    mulss xmm0, [rbp - 4]
    xorps xmm1, xmm1
    mov   eax, 0xBD75C28F       ; -0.06f
    movd  xmm2, eax
    call glTranslatef wrt ..plt

    mov   eax, 0x3F333333       ; 0.70f
    movd  xmm0, eax
    mov   eax, 0x3D4CCCCD       ; 0.05f
    movd  xmm1, eax
    mov   eax, 0x3EB851EC       ; 0.36f
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

    call glPopMatrix wrt ..plt

.wing_done:
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void render_pelican_and_bike(void)
; Main 3rd-person articulated Pelican + Bicycle renderer
; -----------------------------------------------------------------------------
render_pelican_and_bike:
    push rbp
    mov  rbp, rsp
    sub  rsp, 160

    ; In First-Person Beak mode, skip full body so camera doesn't clip inside head
    mov  eax, [cam_mode]
    cmp  eax, CAM_BEAK_FPV
    je   .fpv_skip_body

    ; 1. Draw soft ground shadow directly below bike on terrain/ramp surface
    movss xmm0, [bike_x]
    movss xmm1, [bike_z]
    call get_surface_height
    movss [rbp - 4], xmm0       ; ground_y

    ; Shadow shrinks/fades slightly with height above ground
    movss xmm1, [bike_y]
    subss xmm1, xmm0
    maxss xmm1, [pb_zero]       ; alt
    mov   eax, 0x3D4CCCCD       ; 0.05f
    movd  xmm2, eax
    mulss xmm1, xmm2
    addss xmm1, [pb_one]        ; scale_div = 1 + 0.05*alt
    mov   eax, 0x3EE66666       ; 0.45f
    movd  xmm5, eax
    divss xmm5, xmm1            ; alpha

    movss xmm0, [bike_x]
    movss xmm1, [rbp - 4]
    movss xmm2, [bike_z]
    movss xmm3, [ wing_spread ]
    mov   eax, 0x3F4CCCCD       ; 0.80f
    movd  xmm4, eax
    mulss xmm3, xmm4
    mov   eax, 0x3F266666       ; 0.65f
    movd  xmm4, eax
    addss xmm3, xmm4            ; rx widens when wings spread!
    mov   eax, 0x3F8CCCCD       ; 1.10f
    movd  xmm4, eax
    call draw_shadow_disc

    ; 2. Transform to Bike World Pose: translate(x,y,z) -> yaw -> pitch -> lean -> stunt spin
    call glPushMatrix wrt ..plt

    movss xmm0, [bike_x]
    movss xmm1, [bike_y]
    movss xmm2, [bike_z]
    call glTranslatef wrt ..plt

    ; Yaw around +Y
    movss xmm0, [bike_yaw]
    mulss xmm0, [pb_rad2deg]
    addss xmm0, [trick_spin]    ; 360 Tailwhip / Barspin air stunt!
    xorps xmm1, xmm1
    movss xmm2, [pb_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    ; Pitch around -X (positive pitch lifts front +Z up: rot around (-1,0,0) lifts +Z -> +Y!)
    ; Wait: let's verify right-hand rule around +X: Y -> Z, Z -> -Y!
    ; So rotating around (-1, 0, 0) by +pitch_deg rotates +Z -> +Y (nose UP)!
    movss xmm0, [bike_pitch]
    mulss xmm0, [pb_rad2deg]
    movss xmm1, [pb_neg_one]
    xorps xmm2, xmm2
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    ; Lean (bank) into turns around +Z
    movss xmm0, [bike_lean]
    mulss xmm0, [pb_rad2deg]
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    movss xmm3, [pb_neg_one]
    call glRotatef wrt ..plt

    ; Precompute wheel_deg = wheel_angle * RAD2DEG
    movss xmm0, [wheel_angle]
    mulss xmm0, [pb_rad2deg]
    movss [rbp - 8], xmm0       ; wheel_deg

    ; =========================================================================
    ; A. REAR WHEEL & TUBULAR DIAMOND BICYCLE FRAME
    ; =========================================================================
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    movss xmm1, [f_wheel_y]
    movss xmm2, [f_rear_z]
    call glTranslatef wrt ..plt
    movss xmm0, [rbp - 8]
    call draw_bike_wheel
    call glPopMatrix wrt ..plt

    ; Coral-Red Frame Tubes
    lea  rdi, [col_coral]
    call set_col_ptr

    ; Seat tube: (0, 0.36, -0.10) -> (0, 0.86, -0.32)
    xorps xmm0, xmm0
    mov   eax, 0x3EB851EC       ; 0.36
    movd  xmm1, eax
    mov   eax, 0xBDCCCCCD       ; -0.10
    movd  xmm2, eax
    xorps xmm3, xmm3
    mov   eax, 0x3F5C28F6       ; 0.86
    movd  xmm4, eax
    mov   eax, 0xBEA3D70A       ; -0.32
    movd  xmm5, eax
    movss xmm6, [f_r_frame]
    movaps xmm7, xmm6
    call draw_limb_segment

    ; Down tube: (0, 0.36, -0.10) -> (0, 0.74, +0.50)
    xorps xmm0, xmm0
    mov   eax, 0x3EB851EC       ; 0.36
    movd  xmm1, eax
    mov   eax, 0xBDCCCCCD       ; -0.10
    movd  xmm2, eax
    xorps xmm3, xmm3
    mov   eax, 0x3F3D70A4       ; 0.74
    movd  xmm4, eax
    movss xmm5, [pb_half]       ; 0.50
    movss xmm6, [f_r_frame]
    movaps xmm7, xmm6
    call draw_limb_segment

    ; Top tube (curved cruiser feel): (0, 0.82, -0.30) -> (0, 0.92, +0.45)
    xorps xmm0, xmm0
    mov   eax, 0x3F51EB85       ; 0.82
    movd  xmm1, eax
    mov   eax, 0xBE99999A       ; -0.30
    movd  xmm2, eax
    xorps xmm3, xmm3
    mov   eax, 0x3F6B851F       ; 0.92
    movd  xmm4, eax
    mov   eax, 0x3EE66666       ; 0.45
    movd  xmm5, eax
    movss xmm6, [f_r_frame]
    movaps xmm7, xmm6
    call draw_limb_segment

    ; Head tube: (0, 0.70, +0.51) -> (0, 0.98, +0.44)
    xorps xmm0, xmm0
    mov   eax, 0x3F333333       ; 0.70
    movd  xmm1, eax
    mov   eax, 0x3F028F5C       ; 0.51
    movd  xmm2, eax
    xorps xmm3, xmm3
    mov   eax, 0x3F7AE148       ; 0.98
    movd  xmm4, eax
    mov   eax, 0x3EE147AE       ; 0.44
    movd  xmm5, eax
    mov   eax, 0x3D3851EC       ; 0.045
    movd  xmm6, eax
    movaps xmm7, xmm6
    call draw_limb_segment

    ; Left & Right Chainstays + Seatstays
    mov   eax, 0x3D8F5C29       ; +0.07
    movd  xmm0, eax
    movss xmm1, [f_wheel_y]
    movss xmm2, [f_rear_z]
    xorps xmm3, xmm3
    movss xmm4, [f_bb_y]
    movss xmm5, [f_bb_z]
    movss xmm6, [f_r_stay]
    movaps xmm7, xmm6
    call draw_limb_segment

    mov   eax, 0xBD8F5C29       ; -0.07
    movd  xmm0, eax
    movss xmm1, [f_wheel_y]
    movss xmm2, [f_rear_z]
    xorps xmm3, xmm3
    movss xmm4, [f_bb_y]
    movss xmm5, [f_bb_z]
    movss xmm6, [f_r_stay]
    movaps xmm7, xmm6
    call draw_limb_segment

    mov   eax, 0x3D8F5C29       ; +0.07
    movd  xmm0, eax
    movss xmm1, [f_wheel_y]
    movss xmm2, [f_rear_z]
    xorps xmm3, xmm3
    mov   eax, 0x3F51EB85       ; 0.82
    movd  xmm4, eax
    mov   eax, 0xBE99999A       ; -0.30
    movd  xmm5, eax
    movss xmm6, [f_r_stay]
    movaps xmm7, xmm6
    call draw_limb_segment

    mov   eax, 0xBD8F5C29       ; -0.07
    movd  xmm0, eax
    movss xmm1, [f_wheel_y]
    movss xmm2, [f_rear_z]
    xorps xmm3, xmm3
    mov   eax, 0x3F51EB85       ; 0.82
    movd  xmm4, eax
    mov   eax, 0xBE99999A       ; -0.30
    movd  xmm5, eax
    movss xmm6, [f_r_stay]
    movaps xmm7, xmm6
    call draw_limb_segment

    ; Leather Saddle at (0, 0.90, -0.33)
    lea  rdi, [col_leather]
    call set_col_ptr
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov   eax, 0x3F666666       ; 0.90
    movd  xmm1, eax
    mov   eax, 0xBEA8F5C3       ; -0.33
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, 0x3E4CCCCD       ; 0.20
    movd  xmm0, eax
    mov   eax, 0x3D8F5C29       ; 0.07
    movd  xmm1, eax
    mov   eax, 0x3E99999A       ; 0.30
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

    ; Cute Wooden Rear Express Crate above rear fender (0, 0.84, -0.64)
    lea  rdi, [col_wood]
    call set_col_ptr
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov   eax, 0x3F570A3D       ; 0.84
    movd  xmm1, eax
    movss xmm2, [f_rear_z]
    call glTranslatef wrt ..plt
    mov   eax, 0x3EA3D70A       ; 0.32
    movd  xmm0, eax
    mov   eax, 0x3E23D70A       ; 0.16
    movd  xmm1, eax
    mov   eax, 0x3EA3D70A       ; 0.32
    movd  xmm2, eax
    call draw_box

    ; Puffer-Jet Turbo Exhaust Flame behind crate when turbo_timer > 0!
    movss xmm0, [turbo_timer]
    ucomiss xmm0, [pb_zero]
    jbe   .no_jet_cone
    lea  rdi, [col_jet_cyan]
    call set_col_ptr
    xorps xmm0, xmm0
    xorps xmm1, xmm1
    mov   eax, 0xBE4CCCCD       ; -0.20
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    movss xmm0, [pb_neg_90]
    movss xmm1, [pb_one]
    xorps xmm2, xmm2
    xorps xmm3, xmm3
    call glRotatef wrt ..plt
    mov   eax, 0x3E19999A       ; 0.15
    movd  xmm0, eax
    mov   eax, 0x3F400000       ; 0.75
    movd  xmm1, eax
    mov   edi, 10
    call draw_cone_y
.no_jet_cone:
    call glPopMatrix wrt ..plt

    ; =========================================================================
    ; B. STEERING FRONT FORK, FRONT WHEEL, HANDLEBARS & BRASS BELL
    ; =========================================================================
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov   eax, 0x3F570A3D       ; 0.84
    movd  xmm1, eax
    mov   eax, 0x3EF5C28F       ; 0.48
    movd  xmm2, eax
    call glTranslatef wrt ..plt

    movss xmm0, [steer_angle]
    mulss xmm0, [pb_rad2deg]
    xorps xmm1, xmm1
    movss xmm2, [pb_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    ; Front Wheel at (0, -0.46, +0.20) relative to steering pivot -> (0, 0.38, +0.68)
    call glPushMatrix wrt ..plt
    mov   eax, 0x3EEB851F       ; +0.46f
    movd  xmm2, eax
    movss xmm1, [pb_zero]
    subss xmm1, xmm2            ; -0.46f
    mov   eax, 0x3E4CCCCD       ; +0.20f
    movd  xmm2, eax
    xorps xmm0, xmm0
    call glTranslatef wrt ..plt
    movss xmm0, [rbp - 8]
    call draw_bike_wheel
    call glPopMatrix wrt ..plt

    ; Chrome Fork Blades & Handlebar Stem
    lea  rdi, [col_chrome]
    call set_col_ptr

    ; Left fork blade: (+0.07, -0.46, +0.20) -> (0, +0.10, -0.02)
    mov   eax, 0x3D8F5C29       ; +0.07
    movd  xmm0, eax
    mov   eax, 0x3EEB851F       ; 0.46
    movd  xmm2, eax
    movss xmm1, [pb_zero]
    subss xmm1, xmm2            ; -0.46
    mov   eax, 0x3E4CCCCD       ; +0.20
    movd  xmm2, eax
    xorps xmm3, xmm3
    mov   eax, 0x3DCCCCCD       ; +0.10
    movd  xmm4, eax
    mov   eax, 0xBCA3D70A       ; -0.02
    movd  xmm5, eax
    movss xmm6, [f_r_fork]
    movaps xmm7, xmm6
    call draw_limb_segment

    ; Right fork blade: (-0.07, -0.46, +0.20) -> (0, +0.10, -0.02)
    mov   eax, 0xBD8F5C29       ; -0.07
    movd  xmm0, eax
    mov   eax, 0x3EEB851F
    movd  xmm2, eax
    movss xmm1, [pb_zero]
    subss xmm1, xmm2
    mov   eax, 0x3E4CCCCD
    movd  xmm2, eax
    xorps xmm3, xmm3
    mov   eax, 0x3DCCCCCD
    movd  xmm4, eax
    mov   eax, 0xBCA3D70A
    movd  xmm5, eax
    movss xmm6, [f_r_fork]
    movaps xmm7, xmm6
    call draw_limb_segment

    ; Stem: (0, 0.12, -0.03) -> (0, 0.30, -0.08)
    xorps xmm0, xmm0
    mov   eax, 0x3DF5C28F       ; 0.12
    movd  xmm1, eax
    mov   eax, 0xBCF5C28F       ; -0.03
    movd  xmm2, eax
    xorps xmm3, xmm3
    mov   eax, 0x3E99999A       ; 0.30
    movd  xmm4, eax
    mov   eax, 0xBDA3D70A       ; -0.08
    movd  xmm5, eax
    movss xmm6, [f_r_bar]
    movaps xmm7, xmm6
    call draw_limb_segment

    ; Handlebar Crossbar: (-0.34, 0.30, -0.08) -> (+0.34, 0.30, -0.08)
    mov   eax, 0xBEAE147B       ; -0.34
    movd  xmm0, eax
    mov   eax, 0x3E99999A       ; 0.30
    movd  xmm1, eax
    mov   eax, 0xBDA3D70A       ; -0.08
    movd  xmm2, eax
    mov   eax, 0x3EAE147B       ; +0.34
    movd  xmm3, eax
    movaps xmm4, xmm1
    movaps xmm5, xmm2
    movss xmm6, [f_r_bar]
    movaps xmm7, xmm6
    call draw_limb_segment

    ; Teal Rubber Swept Grips
    lea  rdi, [col_teal]
    call set_col_ptr
    mov   eax, 0x3EAE147B       ; +0.34
    movd  xmm0, eax
    mov   eax, 0x3E99999A       ; 0.30
    movd  xmm1, eax
    mov   eax, 0xBDA3D70A       ; -0.08
    movd  xmm2, eax
    mov   eax, 0x3EC7AE14       ; +0.39
    movd  xmm3, eax
    mov   eax, 0x3E8F5C29       ; 0.28
    movd  xmm4, eax
    mov   eax, 0xBE6147AE       ; -0.22
    movd  xmm5, eax
    mov   eax, 0x3D0F5C29       ; 0.035
    movd  xmm6, eax
    movaps xmm7, xmm6
    call draw_limb_segment

    mov   eax, 0xBEAE147B       ; -0.34
    movd  xmm0, eax
    mov   eax, 0x3E99999A
    movd  xmm1, eax
    mov   eax, 0xBDA3D70A
    movd  xmm2, eax
    mov   eax, 0xBEC7AE14       ; -0.39
    movd  xmm3, eax
    mov   eax, 0x3E8F5C29
    movd  xmm4, eax
    mov   eax, 0xBE6147AE
    movd  xmm5, eax
    mov   eax, 0x3D0F5C29
    movd  xmm6, eax
    movaps xmm7, xmm6
    call draw_limb_segment

    ; Brass Handlebar Bell at (-0.22, 0.34, -0.08)
    lea  rdi, [col_brass]
    call set_col_ptr
    call glPushMatrix wrt ..plt
    mov   eax, 0xBE6147AE       ; -0.22
    movd  xmm0, eax
    mov   eax, 0x3EAE147B       ; 0.34
    movd  xmm1, eax
    mov   eax, 0xBDA3D70A       ; -0.08
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, 0x3D4CCCCD       ; 0.05f bell dome
    movd  xmm0, eax
    mov   edi, 10
    mov   esi, 6
    call draw_sphere
    call glPopMatrix wrt ..plt

    call glPopMatrix wrt ..plt  ; end steering fork assembly

    ; =========================================================================
    ; C. SPINNING CRANKSET, PEDALS & 2-BONE IK ORANGE PELICAN LEGS!
    ; =========================================================================
    movss xmm0, [crank_angle]
    call sinf wrt ..plt
    mulss xmm0, [f_crank_r]
    movss [rbp - 12], xmm0      ; dy_crank = R * sin(crank)

    movss xmm0, [crank_angle]
    call cosf wrt ..plt
    mulss xmm0, [f_crank_r]
    movss [rbp - 16], xmm0      ; dz_crank = R * cos(crank)

    ; Left Pedal 3D pos at [rbp - 32] (12 bytes): (+0.135, bb_y + dy, bb_z + dz)
    movss xmm0, [f_pedal_x]
    movss [rbp - 32], xmm0
    movss xmm1, [f_bb_y]
    addss xmm1, [rbp - 12]
    movss [rbp - 28], xmm1
    movss xmm2, [f_bb_z]
    addss xmm2, [rbp - 16]
    movss [rbp - 24], xmm2

    ; Right Pedal 3D pos at [rbp - 44] (12 bytes): (-0.135, bb_y - dy, bb_z - dz)
    movss xmm0, [f_neg_pedal_x]
    movss [rbp - 44], xmm0
    movss xmm1, [f_bb_y]
    subss xmm1, [rbp - 12]
    movss [rbp - 40], xmm1
    movss xmm2, [f_bb_z]
    subss xmm2, [rbp - 16]
    movss [rbp - 36], xmm2

    ; Draw Crank Arms & Pedals
    lea  rdi, [col_chrome]
    call set_col_ptr

    mov   eax, 0x3D4CCCCD       ; +0.05
    movd  xmm0, eax
    movss xmm1, [f_bb_y]
    movss xmm2, [f_bb_z]
    movss xmm3, [rbp - 32]
    movss xmm4, [rbp - 28]
    movss xmm5, [rbp - 24]
    mov   eax, 0x3CA3D70A       ; 0.02
    movd  xmm6, eax
    movaps xmm7, xmm6
    call draw_limb_segment

    mov   eax, 0xBD4CCCCD       ; -0.05
    movd  xmm0, eax
    movss xmm1, [f_bb_y]
    movss xmm2, [f_bb_z]
    movss xmm3, [rbp - 44]
    movss xmm4, [rbp - 40]
    movss xmm5, [rbp - 36]
    mov   eax, 0x3CA3D70A
    movd  xmm6, eax
    movaps xmm7, xmm6
    call draw_limb_segment

    ; Pedal blocks
    lea  rdi, [col_tire]
    call set_col_ptr
    call glPushMatrix wrt ..plt
    movss xmm0, [rbp - 32]
    movss xmm1, [rbp - 28]
    movss xmm2, [rbp - 24]
    call glTranslatef wrt ..plt
    mov   eax, 0x3DF5C28F       ; 0.12
    movd  xmm0, eax
    mov   eax, 0x3CF5C28F       ; 0.03
    movd  xmm1, eax
    mov   eax, 0x3DCD013A       ; 0.10
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

    call glPushMatrix wrt ..plt
    movss xmm0, [rbp - 44]
    movss xmm1, [rbp - 40]
    movss xmm2, [rbp - 36]
    call glTranslatef wrt ..plt
    mov   eax, 0x3DF5C28F
    movd  xmm0, eax
    mov   eax, 0x3CF5C28F
    movd  xmm1, eax
    mov   eax, 0x3DCD013A
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

    ; --- Solve & Render 2-Bone IK Orange Pelican Legs + Webbed Feet! ---
    lea  rdi, [col_leg_orange]
    call set_col_ptr

    ; Left Hip [rbp - 56]: (+0.135, 1.02, -0.24)
    movss xmm0, [f_pedal_x]
    movss [rbp - 56], xmm0
    movss xmm0, [f_hip_y]
    movss [rbp - 52], xmm0
    movss xmm0, [f_hip_z]
    movss [rbp - 48], xmm0

    lea  rdi, [rbp - 56]        ; hip_L
    lea  rsi, [rbp - 32]        ; pedal_L
    lea  rdx, [ik_hint_L]
    movss xmm0, [f_thigh_len]
    movss xmm1, [f_shin_len]
    lea  rcx, [rbp - 68]        ; knee_L out
    call solve_2bone_ik

    ; Left Thigh (hip_L -> knee_L) & Shin (knee_L -> pedal_L)
    movss xmm0, [rbp - 56]
    movss xmm1, [rbp - 52]
    movss xmm2, [rbp - 48]
    movss xmm3, [rbp - 68]
    movss xmm4, [rbp - 64]
    movss xmm5, [rbp - 60]
    movss xmm6, [f_r_leg]
    movss xmm7, [f_r_shin]
    call draw_limb_segment

    movss xmm0, [rbp - 68]
    movss xmm1, [rbp - 64]
    movss xmm2, [rbp - 60]
    movss xmm3, [rbp - 32]
    movss xmm4, [rbp - 28]
    movss xmm5, [rbp - 24]
    movss xmm6, [f_r_shin]
    movaps xmm7, xmm6
    call draw_limb_segment

    ; Left Webbed Orange Pelican Foot on Left Pedal!
    call glPushMatrix wrt ..plt
    movss xmm0, [rbp - 32]
    movss xmm1, [rbp - 28]
    mov   eax, 0x3CF5C28F       ; +0.03 lift above pedal
    movd  xmm3, eax
    addss xmm1, xmm3
    movss xmm2, [rbp - 24]
    addss xmm2, xmm3
    call glTranslatef wrt ..plt
    mov   eax, 0x3E19999A       ; 0.15 wide webbed foot
    movd  xmm0, eax
    mov   eax, 0x3D0F5C29       ; 0.035 thick
    movd  xmm1, eax
    mov   eax, 0x3E6147AE       ; 0.22 long
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

    ; Right Hip [rbp - 56]: (-0.135, 1.02, -0.24)
    movss xmm0, [f_neg_pedal_x]
    movss [rbp - 56], xmm0

    lea  rdi, [rbp - 56]        ; hip_R
    lea  rsi, [rbp - 44]        ; pedal_R
    lea  rdx, [ik_hint_R]
    movss xmm0, [f_thigh_len]
    movss xmm1, [f_shin_len]
    lea  rcx, [rbp - 68]        ; knee_R out
    call solve_2bone_ik

    movss xmm0, [rbp - 56]
    movss xmm1, [rbp - 52]
    movss xmm2, [rbp - 48]
    movss xmm3, [rbp - 68]
    movss xmm4, [rbp - 64]
    movss xmm5, [rbp - 60]
    movss xmm6, [f_r_leg]
    movss xmm7, [f_r_shin]
    call draw_limb_segment

    movss xmm0, [rbp - 68]
    movss xmm1, [rbp - 64]
    movss xmm2, [rbp - 60]
    movss xmm3, [rbp - 44]
    movss xmm4, [rbp - 40]
    movss xmm5, [rbp - 36]
    movss xmm6, [f_r_shin]
    movaps xmm7, xmm6
    call draw_limb_segment

    ; Right Webbed Orange Pelican Foot
    call glPushMatrix wrt ..plt
    movss xmm0, [rbp - 44]
    movss xmm1, [rbp - 40]
    mov   eax, 0x3CF5C28F
    movd  xmm3, eax
    addss xmm1, xmm3
    movss xmm2, [rbp - 36]
    addss xmm2, xmm3
    call glTranslatef wrt ..plt
    mov   eax, 0x3E19999A
    movd  xmm0, eax
    mov   eax, 0x3D0F5C29
    movd  xmm1, eax
    mov   eax, 0x3E6147AE
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

    ; =========================================================================
    ; D. PELICAN TORSO, TAIL, HANDLEBAR-HOLDING / FLAPPING WINGS
    ; =========================================================================
    ; Subtle cadence bob = sin(crank_angle * 2.0) * 0.025
    movss xmm0, [crank_angle]
    mulss xmm0, [pb_two]
    call sinf wrt ..plt
    mulss xmm0, [f_bob_amp]
    movss [rbp - 72], xmm0      ; bob

    ; Plump White Pelican Body at (0, 1.16 + bob, -0.20)
    lea  rdi, [col_feather_w]
    call set_col_ptr
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov   eax, 0x3F947AE1       ; 1.16
    movd  xmm1, eax
    addss xmm1, [rbp - 72]
    mov   eax, 0xBE4CCCCD       ; -0.20
    movd  xmm2, eax
    call glTranslatef wrt ..plt

    ; Lean torso 18 deg forward over bike top tube
    movss xmm0, [pb_18]
    movss xmm1, [pb_one]
    xorps xmm2, xmm2
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    mov   eax, 0x3E851EB8       ; rx = 0.26
    movd  xmm0, eax
    mov   eax, 0x3E8F5C29       ; ry = 0.28
    movd  xmm1, eax
    mov   eax, 0x3ED1EB85       ; rz = 0.41
    movd  xmm2, eax
    mov   edi, 14
    mov   esi, 10
    call draw_ellipsoid
    call glPopMatrix wrt ..plt

    ; Cute Tail Feathers at (0, 1.16 + bob, -0.60)
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov   eax, 0x3F947AE1       ; 1.16
    movd  xmm1, eax
    addss xmm1, [rbp - 72]
    mov   eax, 0xBF19999A       ; -0.60
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, 0x3E23D70A       ; 0.16
    movd  xmm0, eax
    mov   eax, 0x3D8F5C29       ; 0.07
    movd  xmm1, eax
    mov   eax, 0x3E6147AE       ; 0.22
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

    ; Compute steered Left/Right Handlebar Grip positions in bike space for wings!
    ; Pivot (0, 1.13, +0.48), handlebar offset (±0.37, 0, -0.14) rotated by steer_angle
    movss xmm0, [steer_angle]
    call sinf wrt ..plt
    movss [rbp - 76], xmm0      ; s_st
    movss xmm0, [steer_angle]
    call cosf wrt ..plt
    movss [rbp - 80], xmm0      ; c_st

    ; Left grip (+0.37): x = 0.37*c_st, z = 0.34 - 0.37*s_st
    mov   edi, 1
    mov   eax, 0x3EBD70A4       ; 0.37
    movd  xmm0, eax
    mulss xmm0, [rbp - 80]
    mov   eax, 0x3F90A3D7       ; 1.13
    movd  xmm1, eax
    mov   eax, 0x3EBD70A4       ; 0.37
    movd  xmm3, eax
    mulss xmm3, [rbp - 76]
    mov   eax, 0x3EAE147B       ; 0.34
    movd  xmm2, eax
    subss xmm2, xmm3
    call draw_pelican_wing

    ; Right grip (-0.37): x = -0.37*c_st, z = 0.34 + 0.37*s_st
    mov   edi, -1
    mov   eax, 0xBEBD70A4       ; -0.37
    movd  xmm0, eax
    mulss xmm0, [rbp - 80]
    mov   eax, 0x3F90A3D7       ; 1.13
    movd  xmm1, eax
    mov   eax, 0x3EBD70A4       ; 0.37
    movd  xmm3, eax
    mulss xmm3, [rbp - 76]
    mov   eax, 0x3EAE147B       ; 0.34
    movd  xmm2, eax
    addss xmm2, xmm3
    call draw_pelican_wing

    ; =========================================================================
    ; E. S-CURVED NECK, HEAD, GOOGLY EYES, GIANT BEAK & INFLATABLE THROAT POUCH
    ; =========================================================================
    lea  rdi, [col_feather_w]
    call set_col_ptr

    ; Lower neck: (0, 1.30 + bob, +0.04) -> (0, 1.52 + bob, -0.02)
    xorps xmm0, xmm0
    mov   eax, 0x3FA66666       ; 1.30
    movd  xmm1, eax
    addss xmm1, [rbp - 72]
    mov   eax, 0x3D23D70A       ; 0.04
    movd  xmm2, eax
    xorps xmm3, xmm3
    mov   eax, 0x3FC28F5C       ; 1.52
    movd  xmm4, eax
    addss xmm4, [rbp - 72]
    mov   eax, 0xBCA3D70A       ; -0.02
    movd  xmm5, eax
    mov   eax, 0x3DF5C28F       ; 0.12
    movd  xmm6, eax
    mov   eax, 0x3DC28F5C       ; 0.095
    movd  xmm7, eax
    call draw_limb_segment

    ; Upper neck: (0, 1.50 + bob, -0.02) -> (0, 1.72 + bob, +0.12)
    xorps xmm0, xmm0
    mov   eax, 0x3FC00000       ; 1.50
    movd  xmm1, eax
    addss xmm1, [rbp - 72]
    mov   eax, 0xBCA3D70A       ; -0.02
    movd  xmm2, eax
    xorps xmm3, xmm3
    mov   eax, 0x3FDB851F       ; 1.72
    movd  xmm4, eax
    addss xmm4, [rbp - 72]
    mov   eax, 0x3DF5C28F       ; 0.12
    movd  xmm5, eax
    mov   eax, 0x3DC28F5C       ; 0.095
    movd  xmm6, eax
    mov   eax, 0x3DC28F5C
    movd  xmm7, eax
    call draw_limb_segment

    ; Head Pivot at (0, 1.74 + bob, +0.14), looks slightly into turn!
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov   eax, 0x3FDEB852       ; 1.74
    movd  xmm1, eax
    addss xmm1, [rbp - 72]
    mov   eax, 0x3E0F5C29       ; 0.14
    movd  xmm2, eax
    call glTranslatef wrt ..plt

    movss xmm0, [steer_angle]
    mulss xmm0, [pb_rad2deg]
    mulss xmm0, [pb_half]
    xorps xmm1, xmm1
    movss xmm2, [pb_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    ; White Head Sphere + Golden Crown Cap + Crest Plumes
    lea  rdi, [col_feather_w]
    call set_col_ptr
    mov   eax, 0x3E333333       ; 0.175
    movd  xmm0, eax
    mov   edi, 12
    mov   esi, 10
    call draw_sphere

    ; Jaunty Head Crest Feathers sticking back
    lea  rdi, [col_crown_gold]
    call set_col_ptr
    xorps xmm0, xmm0
    mov   eax, 0x3DF5C28F       ; 0.12
    movd  xmm1, eax
    mov   eax, 0xBDCCCCCD       ; -0.10
    movd  xmm2, eax
    xorps xmm3, xmm3
    mov   eax, 0x3E6147AE       ; 0.22
    movd  xmm4, eax
    mov   eax, 0xBE99999A       ; -0.30
    movd  xmm5, eax
    mov   eax, 0x3D4CCCCD       ; 0.05
    movd  xmm6, eax
    mov   eax, 0x3C23D70A       ; 0.01
    movd  xmm7, eax
    call draw_limb_segment

    ; Big Googly Eyes (Left +0.135, Right -0.135)
    lea  rdi, [col_feather_w]
    call set_col_ptr
    call glPushMatrix wrt ..plt
    mov   eax, 0x3E0A3D71       ; +0.135
    movd  xmm0, eax
    mov   eax, 0x3D4CCCCD       ; +0.05
    movd  xmm1, eax
    mov   eax, 0x3DA3D70A       ; +0.08
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, 0x3D6978D5       ; 0.057
    movd  xmm0, eax
    mov   edi, 10
    mov   esi, 8
    call draw_sphere
    lea  rdi, [col_feather_tip]
    call set_col_ptr
    mov   eax, 0x3CE56042       ; +0.028
    movd  xmm0, eax
    xorps xmm1, xmm1
    mov   eax, 0x3D0F5C29       ; +0.035
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, 0x3CF5C28F       ; 0.030 pupil
    movd  xmm0, eax
    mov   edi, 8
    mov   esi, 6
    call draw_sphere
    call glPopMatrix wrt ..plt

    lea  rdi, [col_feather_w]
    call set_col_ptr
    call glPushMatrix wrt ..plt
    mov   eax, 0xBE0A3D71       ; -0.135
    movd  xmm0, eax
    mov   eax, 0x3D4CCCCD       ; +0.05
    movd  xmm1, eax
    mov   eax, 0x3DA3D70A       ; +0.08
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, 0x3D6978D5       ; 0.057
    movd  xmm0, eax
    mov   edi, 10
    mov   esi, 8
    call draw_sphere
    lea  rdi, [col_feather_tip]
    call set_col_ptr
    mov   eax, 0xBCE56042       ; -0.028
    movd  xmm0, eax
    xorps xmm1, xmm1
    mov   eax, 0x3D0F5C29       ; +0.035
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, 0x3CF5C28F       ; 0.030 pupil
    movd  xmm0, eax
    mov   edi, 8
    mov   esi, 6
    call draw_sphere
    call glPopMatrix wrt ..plt

    ; Render Beak + Inflatable Throat Pouch + Wagging Fish Tails relative to head!
    call draw_beak_and_pouch

    call glPopMatrix wrt ..plt  ; end Head
    call glPopMatrix wrt ..plt  ; end Bike World Pose

.fpv_skip_body:
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; Internal Helper: draw_beak_and_pouch(void)
; Draws upper beak, hinged lower beak, inflatable jiggling throat pouch,
; and wagging fish tails poking out when pouch holds >= 2 fish!
; Shared between 3rd-person head and First-Person Beak Cockpit View!
; -----------------------------------------------------------------------------
draw_beak_and_pouch:
    push rbp
    mov  rbp, rsp
    sub  rsp, 32

    ; --- Upper Golden-Orange Beak: (0, 0.00, 0.12) -> (0, -0.03, 0.78) ---
    lea  rdi, [col_beak_top]
    call set_col_ptr
    xorps xmm0, xmm0
    xorps xmm1, xmm1
    mov   eax, 0x3DF5C28F       ; 0.12
    movd  xmm2, eax
    xorps xmm3, xmm3
    mov   eax, 0xBCF5C28F       ; -0.03
    movd  xmm4, eax
    mov   eax, 0x3F47AE14       ; 0.78
    movd  xmm5, eax
    mov   eax, 0x3DC28F5C       ; 0.095
    movd  xmm6, eax
    mov   eax, 0x3D23D70A       ; 0.040
    movd  xmm7, eax
    call draw_limb_segment

    ; Coral Hooked Nail Tip at (0, -0.05, 0.79)
    lea  rdi, [col_beak_nail]
    call set_col_ptr
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov   eax, 0xBD4CCCCD       ; -0.05
    movd  xmm1, eax
    mov   eax, 0x3F4A3D71       ; 0.79
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, 0x3D3851EC       ; 0.045
    movd  xmm0, eax
    mov   edi, 8
    mov   esi, 6
    call draw_sphere
    call glPopMatrix wrt ..plt

    ; --- Wagging Fish Tails Sticking Out of Beak when pouch_fish >= 2! ---
    mov  eax, [pouch_fish]
    cmp  eax, 2
    jl   .no_fish_tails

    movss xmm0, [world_time]
    mulss xmm0, [f_tail_wag_freq]
    call sinf wrt ..plt
    mulss xmm0, [f_tail_wag_amp]
    movss [rbp - 4], xmm0       ; wag_deg

    mov  eax, [pouch_golden]
    test eax, eax
    jz   .silver_tail
    lea  rdi, [col_gold_fish]
    jmp  .set_tail_col
.silver_tail:
    lea  rdi, [col_silver_fish]
.set_tail_col:
    call set_col_ptr

    ; Left poking fish tail
    call glPushMatrix wrt ..plt
    mov   eax, 0x3DF5C28F       ; +0.12
    movd  xmm0, eax
    mov   eax, 0xBD23D70A       ; -0.04
    movd  xmm1, eax
    mov   eax, 0x3EE66666       ; +0.45
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    movss xmm0, [rbp - 4]
    xorps xmm1, xmm1
    movss xmm2, [pb_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt
    mov   eax, 0x3E3851EC       ; 0.18
    movd  xmm0, eax
    mov   eax, 0x3CA3D70A       ; 0.02
    movd  xmm1, eax
    mov   eax, 0x3DF5C28F       ; 0.12
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

    ; Right poking fish tail (if pouch_fish >= 4)
    mov  eax, [pouch_fish]
    cmp  eax, 4
    jl   .no_fish_tails
    call glPushMatrix wrt ..plt
    mov   eax, 0xBDF5C28F       ; -0.12
    movd  xmm0, eax
    mov   eax, 0xBD23D70A       ; -0.04
    movd  xmm1, eax
    mov   eax, 0x3F000000       ; +0.50
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    movss xmm0, [pb_zero]
    subss xmm0, [rbp - 4]
    xorps xmm1, xmm1
    movss xmm2, [pb_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt
    mov   eax, 0x3E3851EC
    movd  xmm0, eax
    mov   eax, 0x3CA3D70A
    movd  xmm1, eax
    mov   eax, 0x3DF5C28F
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

.no_fish_tails:
    ; --- Hinged Lower Mandible & Dynamic Inflatable 3D Gular Throat Pouch! ---
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov   eax, 0xBD4CCCCD       ; -0.05
    movd  xmm1, eax
    mov   eax, 0x3DF5C28F       ; +0.12
    movd  xmm2, eax
    call glTranslatef wrt ..plt

    ; Rotate lower jaw DOWN (+angle around +X rotates +Z toward -Y!)
    movss xmm0, [beak_open]
    mulss xmm0, [pb_beak_max_deg]
    movss xmm1, [pb_one]
    xorps xmm2, xmm2
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    ; Lower mandible rim
    lea  rdi, [col_beak_top]
    call set_col_ptr
    xorps xmm0, xmm0
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    xorps xmm3, xmm3
    xorps xmm4, xmm4
    mov   eax, 0x3F2147AE       ; 0.63 length
    movd  xmm5, eax
    mov   eax, 0x3DAE147B       ; 0.085
    movd  xmm6, eax
    mov   eax, 0x3D0F5C29       ; 0.035
    movd  xmm7, eax
    call draw_limb_segment

    ; Inflatable Gular Throat Pouch Color & Dynamic Scale
    mov  eax, [pouch_fish]
    cmp  eax, 5
    jl   .normal_pouch_col
    lea  rdi, [col_pouch_full]
    jmp  .apply_pouch_col
.normal_pouch_col:
    lea  rdi, [col_pouch]
.apply_pouch_col:
    call set_col_ptr

    ; Compute rx, ry, rz of throat pouch from pouch_scale (0..8), beak_open, pouch_jiggle
    movss xmm0, [pouch_scale]
    mulss xmm0, [f_pouch_inc_rx]
    addss xmm0, [f_pouch_base_rx]
    movss xmm3, [pouch_jiggle]
    mulss xmm3, [f_jiggle_amp]
    addss xmm0, xmm3            ; rx
    movss [rbp - 8], xmm0

    movss xmm1, [pouch_scale]
    mulss xmm1, [f_pouch_inc_ry]
    addss xmm1, [f_pouch_base_ry]
    movss xmm2, [beak_open]
    mulss xmm2, [f_pouch_open_ry]
    addss xmm1, xmm2
    subss xmm1, xmm3            ; volume-preserving inverse vertical squash/stretch!
    movss [rbp - 12], xmm1      ; ry

    call glPushMatrix wrt ..plt
    movss xmm0, [pouch_jiggle]
    mulss xmm0, [f_jiggle_amp]  ; sideways wobble!
    movss xmm1, [pb_zero]
    subss xmm1, [rbp - 12]
    mulss xmm1, [pb_half]       ; sag below jaw proportional to ry
    mov   eax, 0x3E99999A       ; +0.30 along jaw
    movd  xmm2, eax
    call glTranslatef wrt ..plt

    movss xmm0, [rbp - 8]       ; rx
    movss xmm1, [rbp - 12]      ; ry
    movss xmm2, [f_pouch_base_rz]
    mov   edi, 14
    mov   esi, 10
    call draw_ellipsoid
    call glPopMatrix wrt ..plt

    call glPopMatrix wrt ..plt  ; end Lower Jaw & Pouch

    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void render_beak_fpv_overlay(void)
; When cam_mode == CAM_BEAK_FPV, renders the pelican's giant beak, inflated
; throat pouch, and steering bicycle handlebars right in 3D cockpit space!
; -----------------------------------------------------------------------------
render_beak_fpv_overlay:
    push rbp
    mov  rbp, rsp
    sub  rsp, 16

    mov  eax, [cam_mode]
    cmp  eax, CAM_BEAK_FPV
    jne  .done

    call glPushMatrix wrt ..plt
    movss xmm0, [bike_x]
    movss xmm1, [bike_y]
    movss xmm2, [bike_z]
    call glTranslatef wrt ..plt

    movss xmm0, [bike_yaw]
    mulss xmm0, [pb_rad2deg]
    xorps xmm1, xmm1
    movss xmm2, [pb_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    movss xmm0, [bike_pitch]
    mulss xmm0, [pb_rad2deg]
    movss xmm1, [pb_neg_one]
    xorps xmm2, xmm2
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    movss xmm0, [bike_lean]
    mulss xmm0, [pb_rad2deg]
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    movss xmm3, [pb_neg_one]
    call glRotatef wrt ..plt

    ; Draw steering handlebars + teal grips + brass bell visible below FPV beak!
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov   eax, 0x3FB851EC       ; 1.44
    movd  xmm1, eax
    mov   eax, 0x3F266666       ; 0.65
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    movss xmm0, [steer_angle]
    mulss xmm0, [pb_rad2deg]
    xorps xmm1, xmm1
    movss xmm2, [pb_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    lea  rdi, [col_chrome]
    call set_col_ptr
    mov   eax, 0xBEB851EC       ; -0.36
    movd  xmm0, eax
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    mov   eax, 0x3EB851EC       ; +0.36
    movd  xmm3, eax
    xorps xmm4, xmm4
    xorps xmm5, xmm5
    movss xmm6, [f_r_bar]
    movaps xmm7, xmm6
    call draw_limb_segment

    ; Teal left & right handlebar grips in FPV
    lea  rdi, [col_teal]
    call set_col_ptr
    mov   eax, 0x3EB851EC       ; +0.36
    movd  xmm0, eax
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    mov   eax, 0x3EE147AE       ; +0.44
    movd  xmm3, eax
    mov   eax, 0xBD23D70A       ; -0.04
    movd  xmm4, eax
    mov   eax, 0xBE19999A       ; -0.15
    movd  xmm5, eax
    mov   eax, 0x3D23D70A       ; 0.04
    movd  xmm6, eax
    movaps xmm7, xmm6
    call draw_limb_segment

    mov   eax, 0xBEB851EC       ; -0.36
    movd  xmm0, eax
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    mov   eax, 0xBEE147AE       ; -0.44
    movd  xmm3, eax
    mov   eax, 0xBD23D70A       ; -0.04
    movd  xmm4, eax
    mov   eax, 0xBE19999A       ; -0.15
    movd  xmm5, eax
    mov   eax, 0x3D23D70A       ; 0.04
    movd  xmm6, eax
    movaps xmm7, xmm6
    call draw_limb_segment

    ; Brass bell on right handlebar in FPV
    lea  rdi, [col_brass]
    call set_col_ptr
    mov   eax, 0xBE75C28F       ; -0.24
    movd  xmm0, eax
    mov   eax, 0x3D4CCCCD       ; +0.05
    movd  xmm1, eax
    xorps xmm2, xmm2
    call glTranslatef wrt ..plt
    mov   eax, 0x3D4CCCCD       ; 0.05
    movd  xmm0, eax
    mov   edi, 10
    mov   esi, 6
    call draw_sphere
    call glPopMatrix wrt ..plt

    ; Draw pelican's giant beak + throat pouch right in front of FPV camera!
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov   eax, 0x3FDA3D71       ; 1.705
    movd  xmm1, eax
    mov   eax, 0x3E3851EC       ; 0.18
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    call draw_beak_and_pouch
    call glPopMatrix wrt ..plt

    call glPopMatrix wrt ..plt
.done:
    mov  rsp, rbp
    pop  rbp
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
