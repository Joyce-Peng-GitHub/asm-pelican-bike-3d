; =============================================================================
; world.asm - 3D Coastal Atoll Island, Animated Ocean & Lagoon, Pier Bridge,
;             Stunt Ramps, Lighthouse, Palm Trees & Gameplay Entity Renderers
; Pure Intel-syntax x86-64 NASM Assembly
; =============================================================================
default rel
%define IN_WORLD

%include "constants.inc"
%include "state.inc"

extern sinf
extern cosf
extern atan2f
extern glBegin
extern glEnd
extern glVertex3f
extern glNormal3f
extern glColor3f
extern glColor4f
extern glPushMatrix
extern glPopMatrix
extern glTranslatef
extern glRotatef
extern glScalef
extern glEnable
extern glDisable
extern glDepthMask

section .data
    align 16
    w_zero          dd 0.0
    w_one           dd 1.0
    w_neg_one       dd -1.0
    w_half          dd 0.5
    w_two           dd 2.0
    w_pi            dd 3.14159265
    w_two_pi        dd 6.28318531
    w_deg2rad       dd 0.0174532925
    w_rad2deg       dd 57.2957795
    w_90            dd 90.0
    w_neg_90        dd -90.0

    ; Terrain mesh grid: -108 .. +108, step 4.0 (54 x 54 quads)
    f_grid_min      dd -108.0
    f_grid_step     dd 4.0
    f_norm_eps      dd 1.5
    f_norm_2eps     dd 3.0

    ; Water mesh grid: -136 .. +136, step 8.0 (34 x 34 quads)
    f_wat_min       dd -136.0
    f_wat_step      dd 8.0

    ; Biome thresholds
    f_road_r        dd 56.0
    f_road_inner    dd 4.6
    f_road_curb     dd 5.35
    f_sand_y        dd 0.52
    f_rock_y        dd 3.05

    ; Preset 10 Ramps: (x, z, yaw_deg, length, half_width, height)
    ; 6 around the r=56 coastal ring track + 4 inner-lagoon sky-jump ramps!
    ramp_presets:
        dd  56.0,   4.0,    0.0,  10.0, 2.8, 3.2   ; 0: East road heading North (+Z)
        dd  24.0,  49.0,  -60.0,  10.0, 2.8, 3.2   ; 1: NE road heading NW
        dd -31.0,  45.0, -120.0,  10.0, 2.8, 3.2   ; 2: NW road heading SW
        dd -56.0,  -4.0,  180.0,  10.0, 2.8, 3.2   ; 3: West road heading South (-Z)
        dd -24.0, -49.0,  120.0,  10.0, 2.8, 3.2   ; 4: SW road heading SE
        dd  31.0, -45.0,   60.0,  10.0, 2.8, 3.2   ; 5: SE road heading NE
        dd -32.0,   0.0,   90.0,  11.0, 3.2, 4.0   ; 6: West Lagoon Mega-Jump -> East (+X)!
        dd  32.0,   0.0,  -90.0,  11.0, 3.2, 4.0   ; 7: East Lagoon Mega-Jump -> West (-X)!
        dd   0.0, -34.0,    0.0,   9.5, 3.0, 2.8   ; 8: South Pier Launch -> North (+Z)
        dd   0.0,  34.0,  180.0,   9.5, 3.0, 2.8   ; 9: North Pier Launch -> South (-Z)

    ; Preset 10 Floating Sky Wind-Rings: (x, y, z, yaw_deg, radius)
    ring_presets:
        dd  56.0,  6.4,  16.0,   0.0, 2.7
        dd  13.0,  6.4,  54.5, -60.0, 2.7
        dd -41.0,  6.4,  38.0,-120.0, 2.7
        dd -56.0,  6.4, -16.0, 180.0, 2.7
        dd -13.0,  6.4, -54.5, 120.0, 2.7
        dd  41.0,  6.4, -38.0,  60.0, 2.7
        ; Triple Lagoon-Crossing Sky-Ring Chain!
        dd -15.0,  6.8,   0.0,  90.0, 2.9
        dd   0.0,  7.8,   0.0,  90.0, 3.0
        dd  15.0,  6.8,   0.0,  90.0, 2.9
        ; High Pier Bridge Crown Ring
        dd   0.0,  6.2, -16.0,   0.0, 2.7

    ; Colors
    c_road          dd 0.34, 0.35, 0.41
    c_curb          dd 0.98, 0.82, 0.18
    c_sand          dd 0.95, 0.86, 0.56
    c_grass         dd 0.25, 0.74, 0.32
    c_rock          dd 0.60, 0.57, 0.54
    c_pier_wood     dd 0.66, 0.44, 0.23
    c_pier_post     dd 0.48, 0.30, 0.14
    c_ramp_wood     dd 0.82, 0.52, 0.20
    c_ramp_stripe   dd 1.00, 0.86, 0.14
    c_lh_white      dd 0.96, 0.96, 0.95
    c_lh_red        dd 0.90, 0.20, 0.16
    c_lh_dark       dd 0.20, 0.22, 0.26
    c_trunk         dd 0.58, 0.39, 0.20
    c_frond         dd 0.16, 0.68, 0.24
    c_umb_1         dd 0.96, 0.28, 0.26
    c_umb_2         dd 0.18, 0.72, 0.88
    c_umb_3         dd 0.98, 0.78, 0.16
    c_cloud         dd 0.98, 0.99, 1.00

    c_fish_silver   dd 0.70, 0.86, 0.98
    c_fish_gold     dd 1.00, 0.84, 0.12
    c_puffer_cyan   dd 0.18, 0.92, 0.95
    c_puffer_yel    dd 1.00, 0.90, 0.20
    c_seal_body     dd 0.36, 0.43, 0.52
    c_seal_belly    dd 0.76, 0.81, 0.86
    c_crab_red      dd 0.94, 0.22, 0.14
    c_gull_white    dd 0.95, 0.96, 0.98
    c_gull_wing     dd 0.55, 0.60, 0.68

section .text
    global init_world_layout
    global render_world_3d
    global render_entities_3d

; -----------------------------------------------------------------------------
; Helper: set RGB from pointer [rdi]
; -----------------------------------------------------------------------------
w_col_ptr:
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
; void init_world_layout(void)
; Populates 10 stunt ramps, 10 sky wind-rings, and 40 palm/umbrella props!
; -----------------------------------------------------------------------------
init_world_layout:
    push rbp
    mov  rbp, rsp
    sub  rsp, 48
    mov  [rbp - 32], rbx
    mov  [rbp - 40], r12
    mov  [rbp - 48], r13

    ; 1. Initialize Ramps (compute dir_x = sin(yaw), dir_z = cos(yaw))
    lea  rbx, [ramps_data]
    lea  r12, [ramp_presets]
    xor  r13d, r13d
.init_ramp_loop:
    cmp  r13d, MAX_RAMPS
    jge  .init_rings

    movss xmm0, [r12 + 0]
    movss [rbx + 0], xmm0       ; x
    movss xmm0, [r12 + 4]
    movss [rbx + 4], xmm0       ; z
    movss xmm0, [r12 + 12]
    movss [rbx + 16], xmm0      ; length
    movss xmm0, [r12 + 16]
    movss [rbx + 20], xmm0      ; half_width
    movss xmm0, [r12 + 20]
    movss [rbx + 24], xmm0      ; height
    movss xmm0, [r12 + 8]
    movss [rbx + 28], xmm0      ; yaw_deg

    mulss xmm0, [w_deg2rad]
    movss [rbp - 4], xmm0
    call sinf wrt ..plt
    movss [rbx + 8], xmm0       ; dir_x = sin(yaw)
    movss xmm0, [rbp - 4]
    call cosf wrt ..plt
    movss [rbx + 12], xmm0      ; dir_z = cos(yaw)

    add  rbx, RAMP_STRIDE
    add  r12, 24
    inc  r13d
    jmp  .init_ramp_loop

.init_rings:
    ; 2. Initialize Sky Wind-Rings
    lea  rbx, [rings_data]
    lea  r12, [ring_presets]
    xor  r13d, r13d
.init_ring_loop:
    cmp  r13d, MAX_RINGS
    jge  .init_props

    movss xmm0, [r12 + 0]
    movss [rbx + 0], xmm0       ; x
    movss xmm0, [r12 + 4]
    movss [rbx + 4], xmm0       ; y
    movss xmm0, [r12 + 8]
    movss [rbx + 8], xmm0       ; z
    movss xmm0, [r12 + 12]
    movss [rbx + 12], xmm0      ; yaw_deg
    movss xmm0, [r12 + 16]
    movss [rbx + 16], xmm0      ; radius
    mov   dword [rbx + 20], 0   ; cooldown = 0.0
    cvtsi2ss xmm0, r13d
    movss [rbx + 24], xmm0      ; spin_phase
    mov   dword [rbx + 28], 1   ; active = 1

    add  rbx, RING_STRIDE
    add  r12, 20
    inc  r13d
    jmp  .init_ring_loop

.init_props:
    ; 3. Initialize 40 Palm Trees & Beach Umbrellas around outer & inner shores
    lea  rbx, [props_data]
    xor  r13d, r13d
.prop_loop:
    cmp  r13d, MAX_PROPS
    jge  .layout_done

    ; Angle around island: theta = i * (2*PI / MAX_PROPS)
    cvtsi2ss xmm0, r13d
    mov   eax, MAX_PROPS
    cvtsi2ss xmm1, eax
    divss xmm0, xmm1
    mulss xmm0, [w_two_pi]
    movss [rbp - 4], xmm0       ; theta

    ; Alternate radius: even -> outer palm ridge (r=71), odd -> inner beach/umbrella (r=39 or 77)
    mov  eax, r13d
    and  eax, 3
    cmp  eax, 0
    je   .r_outer_palm
    cmp  eax, 1
    je   .r_beach_umb
    cmp  eax, 2
    je   .r_inner_palm
    ; eax == 3: outer beach umbrella (r = 81)
    mov  eax, __float32__(81.0)
    movd xmm2, eax
    mov  dword [rbx + 20], PROP_TYPE_UMBRELLA
    jmp  .place_prop

.r_outer_palm:
    mov  eax, __float32__(70.0)
    movd xmm2, eax
    mov  dword [rbx + 20], PROP_TYPE_PALM
    jmp  .place_prop

.r_beach_umb:
    mov  eax, __float32__(36.5)
    movd xmm2, eax
    mov  dword [rbx + 20], PROP_TYPE_UMBRELLA
    jmp  .place_prop

.r_inner_palm:
    mov  eax, __float32__(43.0)
    movd xmm2, eax
    mov  dword [rbx + 20], PROP_TYPE_PALM

.place_prop:
    movss [rbp - 8], xmm2       ; rad
    movss xmm0, [rbp - 4]
    call cosf wrt ..plt
    mulss xmm0, [rbp - 8]
    movss [rbx + 0], xmm0       ; x

    movss xmm0, [rbp - 4]
    call sinf wrt ..plt
    mulss xmm0, [rbp - 8]
    movss [rbx + 8], xmm0       ; z

    ; Avoid blocking the cross-lagoon bridge approach near x=0, |z| ~ 36
    movss xmm0, [rbx + 0]
    ucomiss xmm0, [w_zero]
    jae  .px_abs
    movss xmm1, [w_zero]
    subss xmm1, xmm0
    movaps xmm0, xmm1
.px_abs:
    mov  eax, __float32__(6.5)
    movd xmm1, eax
    ucomiss xmm0, xmm1
    jae  .calc_prop_y
    mov  eax, __float32__(8.5)
    movd xmm0, eax
    movss [rbx + 0], xmm0

.calc_prop_y:
    movss xmm0, [rbx + 0]
    movss xmm1, [rbx + 8]
    call get_terrain_height
    movss [rbx + 4], xmm0       ; y

    mov  eax, __float32__(1.0)
    movd xmm0, eax
    movss [rbx + 12], xmm0      ; scale
    cvtsi2ss xmm0, r13d
    mov  eax, __float32__(37.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    movss [rbx + 16], xmm0      ; rot_deg

    add  rbx, PROP_STRIDE
    inc  r13d
    jmp  .prop_loop

.layout_done:
    mov  rbx, [rbp - 32]
    mov  r12, [rbp - 40]
    mov  r13, [rbp - 48]
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; Internal Helper: emit_terrain_vertex(float x [xmm0], float z [xmm1])
; Computes height, smooth surface normal, and biome color (track/curb/sand/grass/rock)
; -----------------------------------------------------------------------------
emit_terrain_vertex:
    push rbp
    mov  rbp, rsp
    sub  rsp, 32

    movss [rbp - 4], xmm0       ; x
    movss [rbp - 8], xmm1       ; z

    call get_terrain_height
    movss [rbp - 12], xmm0      ; y

    ; Finite difference normal
    movss xmm0, [rbp - 4]
    subss xmm0, [f_norm_eps]
    movss xmm1, [rbp - 8]
    call get_terrain_height
    movss [rbp - 16], xmm0      ; hL

    movss xmm0, [rbp - 4]
    addss xmm0, [f_norm_eps]
    movss xmm1, [rbp - 8]
    call get_terrain_height
    movss xmm2, [rbp - 16]
    subss xmm2, xmm0
    movss [rbp - 16], xmm2      ; nx = hL - hR

    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 8]
    subss xmm1, [f_norm_eps]
    call get_terrain_height
    movss [rbp - 20], xmm0      ; hD

    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 8]
    addss xmm1, [f_norm_eps]
    call get_terrain_height
    movss xmm2, [rbp - 20]
    subss xmm2, xmm0
    movss [rbp - 20], xmm2      ; nz = hD - hU

    ; Biome color selection
    movss xmm0, [rbp - 4]
    mulss xmm0, xmm0
    movss xmm1, [rbp - 8]
    mulss xmm1, xmm1
    addss xmm0, xmm1
    sqrtss xmm0, xmm0           ; r
    subss xmm0, [f_road_r]
    ucomiss xmm0, [w_zero]
    jae   .dr_ok
    movss xmm1, [w_zero]
    subss xmm1, xmm0
    movaps xmm0, xmm1
.dr_ok:
    ; Road asphalt or bright yellow road edge curb!
    ucomiss xmm0, [f_road_inner]
    ja    .chk_curb
    lea   rdi, [c_road]
    jmp   .apply_vcol
.chk_curb:
    ucomiss xmm0, [f_road_curb]
    ja    .chk_sand
    lea   rdi, [c_curb]
    jmp   .apply_vcol
.chk_sand:
    movss xmm1, [rbp - 12]
    ucomiss xmm1, [f_sand_y]
    ja    .chk_rock
    lea   rdi, [c_sand]
    jmp   .apply_vcol
.chk_rock:
    ucomiss xmm1, [f_rock_y]
    jb    .use_grass
    lea   rdi, [c_rock]
    jmp   .apply_vcol
.use_grass:
    lea   rdi, [c_grass]

.apply_vcol:
    call w_col_ptr

    movss xmm0, [rbp - 16]
    movss xmm1, [f_norm_2eps]
    movss xmm2, [rbp - 20]
    call glNormal3f wrt ..plt

    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 12]
    movss xmm2, [rbp - 8]
    call glVertex3f wrt ..plt

    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; Internal Helper: draw_palm_tree(void)
; Curved 3-segment tropical palm trunk + 6 drooping green palm fronds!
; -----------------------------------------------------------------------------
draw_palm_tree:
    push rbp
    mov  rbp, rsp
    sub  rsp, 32
    mov  [rbp - 24], rbx

    lea  rdi, [c_trunk]
    call w_col_ptr

    ; Seg 1: (0,0,0) -> (0.25, 1.8, 0.1)
    xorps xmm0, xmm0
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    mov   eax, __float32__(0.25)
    movd  xmm3, eax
    mov   eax, __float32__(1.80)
    movd  xmm4, eax
    mov   eax, __float32__(0.10)
    movd  xmm5, eax
    mov   eax, __float32__(0.24)
    movd  xmm6, eax
    mov   eax, __float32__(0.19)
    movd  xmm7, eax
    call draw_limb_segment

    ; Seg 2: (0.25, 1.75, 0.10) -> (0.60, 3.60, 0.18)
    mov   eax, __float32__(0.25)
    movd  xmm0, eax
    mov   eax, __float32__(1.75)
    movd  xmm1, eax
    mov   eax, __float32__(0.10)
    movd  xmm2, eax
    mov   eax, __float32__(0.60)
    movd  xmm3, eax
    mov   eax, __float32__(3.60)
    movd  xmm4, eax
    mov   eax, __float32__(0.18)
    movd  xmm5, eax
    mov   eax, __float32__(0.19)
    movd  xmm6, eax
    mov   eax, __float32__(0.15)
    movd  xmm7, eax
    call draw_limb_segment

    ; Seg 3: (0.60, 3.55, 0.18) -> (1.05, 5.20, 0.25)
    mov   eax, __float32__(0.60)
    movd  xmm0, eax
    mov   eax, __float32__(3.55)
    movd  xmm1, eax
    mov   eax, __float32__(0.18)
    movd  xmm2, eax
    mov   eax, __float32__(1.05)
    movd  xmm3, eax
    mov   eax, __float32__(5.20)
    movd  xmm4, eax
    mov   eax, __float32__(0.25)
    movd  xmm5, eax
    mov   eax, __float32__(0.15)
    movd  xmm6, eax
    mov   eax, __float32__(0.11)
    movd  xmm7, eax
    call draw_limb_segment

    ; Crown of 6 Green Fronds at (1.05, 5.20, 0.25)
    lea  rdi, [c_frond]
    call w_col_ptr
    call glPushMatrix wrt ..plt
    mov   eax, __float32__(1.05)
    movd  xmm0, eax
    mov   eax, __float32__(5.20)
    movd  xmm1, eax
    mov   eax, __float32__(0.25)
    movd  xmm2, eax
    call glTranslatef wrt ..plt

    xor  ebx, ebx
.frond_loop:
    cmp  ebx, 6
    jge  .frond_done
    call glPushMatrix wrt ..plt
    cvtsi2ss xmm0, ebx
    mov  eax, __float32__(60.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    xorps xmm1, xmm1
    movss xmm2, [w_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    mov  eax, __float32__(24.0)
    movd xmm0, eax
    movss xmm1, [w_one]
    xorps xmm2, xmm2
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    xorps xmm0, xmm0
    xorps xmm1, xmm1
    mov   eax, __float32__(1.15)
    movd  xmm2, eax
    call glTranslatef wrt ..plt

    mov   eax, __float32__(0.55)
    movd  xmm0, eax
    mov   eax, __float32__(0.08)
    movd  xmm1, eax
    mov   eax, __float32__(2.30)
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt
    inc  ebx
    jmp  .frond_loop

.frond_done:
    call glPopMatrix wrt ..plt

    mov  rbx, [rbp - 24]
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; Internal Helper: draw_beach_umbrella(int idx [edi])
; -----------------------------------------------------------------------------
draw_beach_umbrella:
    push rbp
    mov  rbp, rsp
    sub  rsp, 16
    mov  [rbp - 4], edi

    lea  rdi, [c_lh_white]
    call w_col_ptr
    mov  eax, __float32__(0.05)
    movd xmm0, eax
    movaps xmm1, xmm0
    mov  eax, __float32__(2.35)
    movd xmm2, eax
    mov  edi, 8
    call draw_cylinder_y

    mov  eax, [rbp - 4]
    xor  edx, edx
    mov  ecx, 3
    div  ecx
    cmp  edx, 0
    je   .u1
    cmp  edx, 1
    je   .u2
    lea  rdi, [c_umb_3]
    jmp  .u_col
.u1:
    lea  rdi, [c_umb_1]
    jmp  .u_col
.u2:
    lea  rdi, [c_umb_2]
.u_col:
    call w_col_ptr

    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov  eax, __float32__(2.10)
    movd xmm1, eax
    xorps xmm2, xmm2
    call glTranslatef wrt ..plt
    mov  eax, __float32__(1.55)
    movd xmm0, eax
    mov  eax, __float32__(0.65)
    movd xmm1, eax
    mov  edi, 10
    call draw_cone_y
    call glPopMatrix wrt ..plt

    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void render_world_3d(void)
; Renders Island Terrain, Cross-Lagoon Pier Bridge, 10 Stunt Ramps,
; Coastal Lighthouse + Rotating Beam, Palm Trees, Umbrellas, Clouds, and Ocean!
; -----------------------------------------------------------------------------
render_world_3d:
    push rbp
    mov  rbp, rsp
    sub  rsp, 64
    mov  [rbp - 40], rbx
    mov  [rbp - 48], r12
    mov  [rbp - 56], r13

    ; =========================================================================
    ; 1. ISLAND TERRAIN MESH (54 strips of 55 vertex pairs)
    ; =========================================================================
    xor  ebx, ebx               ; iz = 0 .. 53
.tz_loop:
    cmp  ebx, 54
    jge  .terrain_done

    cvtsi2ss xmm0, ebx
    mulss xmm0, [f_grid_step]
    addss xmm0, [f_grid_min]
    movss [rbp - 4], xmm0       ; z0
    addss xmm0, [f_grid_step]
    movss [rbp - 8], xmm0       ; z1

    mov  edi, GL_TRIANGLE_STRIP
    call glBegin wrt ..plt

    xor  r12d, r12d             ; ix = 0 .. 54
.tx_loop:
    cmp  r12d, 54
    jg   .tx_done

    cvtsi2ss xmm0, r12d
    mulss xmm0, [f_grid_step]
    addss xmm0, [f_grid_min]
    movss [rbp - 12], xmm0      ; x

    movss xmm1, [rbp - 4]       ; z0
    call emit_terrain_vertex

    movss xmm0, [rbp - 12]      ; x
    movss xmm1, [rbp - 8]       ; z1
    call emit_terrain_vertex

    inc  r12d
    jmp  .tx_loop

.tx_done:
    call glEnd wrt ..plt
    inc  ebx
    jmp  .tz_loop

.terrain_done:

    ; =========================================================================
    ; 2. CROSS-LAGOON WOODEN PIER BRIDGE (|x| <= 3.7, |z| <= 38.0)
    ; =========================================================================
    lea  rdi, [c_pier_wood]
    call w_col_ptr

    ; Flat central timber deck (z = -27..+27, y = 1.65)
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov   eax, __float32__(1.55)
    movd  xmm1, eax
    xorps xmm2, xmm2
    call glTranslatef wrt ..plt
    mov   eax, __float32__(7.4)
    movd  xmm0, eax
    mov   eax, __float32__(0.22)
    movd  xmm1, eax
    mov   eax, __float32__(54.0)
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

    ; North & South Bridge Entry Ramps + Wooden Piling Posts
    mov  edi, GL_QUADS
    call glBegin wrt ..plt
    xorps xmm0, xmm0
    movss xmm1, [w_one]
    xorps xmm2, xmm2
    call glNormal3f wrt ..plt

    ; South entry (-38 -> -27)
    mov  eax, __float32__(-3.7)
    movd xmm0, eax
    mov  eax, __float32__(0.40)
    movd xmm1, eax
    mov  eax, __float32__(-38.0)
    movd xmm2, eax
    call glVertex3f wrt ..plt

    mov  eax, __float32__(3.7)
    movd xmm0, eax
    mov  eax, __float32__(0.40)
    movd xmm1, eax
    mov  eax, __float32__(-38.0)
    movd xmm2, eax
    call glVertex3f wrt ..plt

    mov  eax, __float32__(3.7)
    movd xmm0, eax
    mov  eax, __float32__(1.65)
    movd xmm1, eax
    mov  eax, __float32__(-27.0)
    movd xmm2, eax
    call glVertex3f wrt ..plt

    mov  eax, __float32__(-3.7)
    movd xmm0, eax
    mov  eax, __float32__(1.65)
    movd xmm1, eax
    mov  eax, __float32__(-27.0)
    movd xmm2, eax
    call glVertex3f wrt ..plt

    ; North entry (+27 -> +38)
    mov  eax, __float32__(-3.7)
    movd xmm0, eax
    mov  eax, __float32__(1.65)
    movd xmm1, eax
    mov  eax, __float32__(27.0)
    movd xmm2, eax
    call glVertex3f wrt ..plt

    mov  eax, __float32__(3.7)
    movd xmm0, eax
    mov  eax, __float32__(1.65)
    movd xmm1, eax
    mov  eax, __float32__(27.0)
    movd xmm2, eax
    call glVertex3f wrt ..plt

    mov  eax, __float32__(3.7)
    movd xmm0, eax
    mov  eax, __float32__(0.40)
    movd xmm1, eax
    mov  eax, __float32__(38.0)
    movd xmm2, eax
    call glVertex3f wrt ..plt

    mov  eax, __float32__(-3.7)
    movd xmm0, eax
    mov  eax, __float32__(0.40)
    movd xmm1, eax
    mov  eax, __float32__(38.0)
    movd xmm2, eax
    call glVertex3f wrt ..plt
    call glEnd wrt ..plt

    ; Pier piling posts along z = -24, -16, -8, 0, +8, +16, +24
    lea  rdi, [c_pier_post]
    call w_col_ptr
    mov  ebx, -24
.post_loop:
    cmp  ebx, 24
    jg   .posts_done

    call glPushMatrix wrt ..plt
    mov  eax, __float32__(3.55)
    movd xmm0, eax
    mov  eax, __float32__(-1.2)
    movd xmm1, eax
    cvtsi2ss xmm2, ebx
    call glTranslatef wrt ..plt
    mov  eax, __float32__(0.20)
    movd xmm0, eax
    movaps xmm1, xmm0
    mov  eax, __float32__(3.55)
    movd xmm2, eax
    mov  edi, 8
    call draw_cylinder_y
    call glPopMatrix wrt ..plt

    call glPushMatrix wrt ..plt
    mov  eax, __float32__(-3.55)
    movd xmm0, eax
    mov  eax, __float32__(-1.2)
    movd xmm1, eax
    cvtsi2ss xmm2, ebx
    call glTranslatef wrt ..plt
    mov  eax, __float32__(0.20)
    movd xmm0, eax
    movaps xmm1, xmm0
    mov  eax, __float32__(3.55)
    movd xmm2, eax
    mov  edi, 8
    call draw_cylinder_y
    call glPopMatrix wrt ..plt

    add  ebx, 8
    jmp  .post_loop
.posts_done:

    ; =========================================================================
    ; 3. 10 WOODEN STUNT RAMPS WITH YELLOW BOOST STRIPES
    ; =========================================================================
    lea  rbx, [ramps_data]
    xor  r12d, r12d
.draw_ramp_loop:
    cmp  r12d, MAX_RAMPS
    jge  .ramps_done

    movss xmm0, [rbx + 0]
    movss xmm1, [rbx + 4]
    call get_terrain_height
    maxss xmm0, [w_zero]
    movss [rbp - 4], xmm0       ; base_y

    call glPushMatrix wrt ..plt
    movss xmm0, [rbx + 0]
    movss xmm1, [rbp - 4]
    movss xmm2, [rbx + 4]
    call glTranslatef wrt ..plt

    movss xmm0, [rbx + 28]      ; yaw_deg
    xorps xmm1, xmm1
    movss xmm2, [w_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    ; Local wedge: Z from -len/2 (y=0) to +len/2 (y=height), X from -hw to +hw
    movss xmm0, [rbx + 16]
    mulss xmm0, [w_half]
    movss [rbp - 8], xmm0       ; hl = len/2
    movss xmm1, [w_zero]
    subss xmm1, xmm0
    movss [rbp - 12], xmm1      ; -hl
    movss xmm0, [rbx + 20]
    movss [rbp - 16], xmm0      ; hw
    movss xmm1, [w_zero]
    subss xmm1, xmm0
    movss [rbp - 20], xmm1      ; -hw
    movss xmm0, [rbx + 24]
    movss [rbp - 24], xmm0      ; h

    lea  rdi, [c_ramp_wood]
    call w_col_ptr

    mov  edi, GL_QUADS
    call glBegin wrt ..plt
    ; Top slope deck
    xorps xmm0, xmm0
    mov   eax, __float32__(0.92)
    movd  xmm1, eax
    mov   eax, __float32__(-0.38)
    movd  xmm2, eax
    call glNormal3f wrt ..plt

    movss xmm0, [rbp - 20]
    xorps xmm1, xmm1
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 16]
    xorps xmm1, xmm1
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 16]
    movss xmm1, [rbp - 24]
    movss xmm2, [rbp - 8]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 20]
    movss xmm1, [rbp - 24]
    movss xmm2, [rbp - 8]
    call glVertex3f wrt ..plt

    ; Front vertical wall at +hl
    xorps xmm0, xmm0
    xorps xmm1, xmm1
    movss xmm2, [w_one]
    call glNormal3f wrt ..plt
    movss xmm0, [rbp - 20]
    mov   eax, __float32__(-0.6)
    movd  xmm1, eax
    movss xmm2, [rbp - 8]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 16]
    mov   eax, __float32__(-0.6)
    movd  xmm1, eax
    movss xmm2, [rbp - 8]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 16]
    movss xmm1, [rbp - 24]
    movss xmm2, [rbp - 8]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 20]
    movss xmm1, [rbp - 24]
    movss xmm2, [rbp - 8]
    call glVertex3f wrt ..plt
    call glEnd wrt ..plt

    ; Two side triangular walls
    mov  edi, GL_TRIANGLES
    call glBegin wrt ..plt
    movss xmm0, [w_one]
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    call glNormal3f wrt ..plt
    movss xmm0, [rbp - 16]
    xorps xmm1, xmm1
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 16]
    xorps xmm1, xmm1
    movss xmm2, [rbp - 8]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 16]
    movss xmm1, [rbp - 24]
    movss xmm2, [rbp - 8]
    call glVertex3f wrt ..plt

    movss xmm0, [w_neg_one]
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    call glNormal3f wrt ..plt
    movss xmm0, [rbp - 20]
    xorps xmm1, xmm1
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 20]
    movss xmm1, [rbp - 24]
    movss xmm2, [rbp - 8]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 20]
    xorps xmm1, xmm1
    movss xmm2, [rbp - 8]
    call glVertex3f wrt ..plt
    call glEnd wrt ..plt

    ; Bright Yellow Center Boost Stripe slightly raised (+0.04) on ramp slope!
    lea  rdi, [c_ramp_stripe]
    call w_col_ptr
    mov  edi, GL_QUADS
    call glBegin wrt ..plt
    xorps xmm0, xmm0
    movss xmm1, [w_one]
    xorps xmm2, xmm2
    call glNormal3f wrt ..plt
    mov   eax, __float32__(-0.7)
    movd  xmm0, eax
    mov   eax, __float32__(0.05)
    movd  xmm1, eax
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt
    mov   eax, __float32__(0.7)
    movd  xmm0, eax
    mov   eax, __float32__(0.05)
    movd  xmm1, eax
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt
    mov   eax, __float32__(0.7)
    movd  xmm0, eax
    movss xmm1, [rbp - 24]
    mov   eax, __float32__(0.05)
    movd  xmm3, eax
    addss xmm1, xmm3
    movss xmm2, [rbp - 8]
    call glVertex3f wrt ..plt
    mov   eax, __float32__(-0.7)
    movd  xmm0, eax
    movss xmm1, [rbp - 24]
    mov   eax, __float32__(0.05)
    movd  xmm3, eax
    addss xmm1, xmm3
    movss xmm2, [rbp - 8]
    call glVertex3f wrt ..plt
    call glEnd wrt ..plt

    call glPopMatrix wrt ..plt

    add  rbx, RAMP_STRIDE
    inc  r12d
    jmp  .draw_ramp_loop
.ramps_done:

    ; =========================================================================
    ; 4. COASTAL RED & WHITE LIGHTHOUSE AT (+58, +58) WITH ROTATING LIGHT BEAM
    ; =========================================================================
    mov  eax, __float32__(58.0)
    movd xmm0, eax
    movaps xmm1, xmm0
    call get_terrain_height
    movss [rbp - 4], xmm0

    call glPushMatrix wrt ..plt
    mov  eax, __float32__(58.0)
    movd xmm0, eax
    movss xmm1, [rbp - 4]
    mov  eax, __float32__(58.0)
    movd xmm2, eax
    call glTranslatef wrt ..plt

    ; 4 stacked red/white tower bands (each 3.4m tall -> 13.6m tower)
    xor  ebx, ebx
.lh_band:
    cmp  ebx, 4
    jge  .lh_top

    test ebx, 1
    jz   .lh_w
    lea  rdi, [c_lh_red]
    jmp  .lh_c
.lh_w:
    lea  rdi, [c_lh_white]
.lh_c:
    call w_col_ptr

    ; Taper radius from 2.4 down to 1.4
    cvtsi2ss xmm3, ebx
    mov  eax, __float32__(0.24)
    movd xmm4, eax
    mulss xmm3, xmm4
    mov  eax, __float32__(2.40)
    movd xmm0, eax
    subss xmm0, xmm3            ; r_bot
    movaps xmm1, xmm0
    subss xmm1, xmm4            ; r_top
    mov  eax, __float32__(3.40)
    movd xmm2, eax
    mov  edi, 14
    call draw_cylinder_y

    xorps xmm0, xmm0
    mov  eax, __float32__(3.40)
    movd xmm1, eax
    xorps xmm2, xmm2
    call glTranslatef wrt ..plt

    inc  ebx
    jmp  .lh_band

.lh_top:
    ; Dark observation gallery + glowing lantern + red roof cone
    lea  rdi, [c_lh_dark]
    call w_col_ptr
    mov  eax, __float32__(1.85)
    movd xmm0, eax
    movaps xmm1, xmm0
    mov  eax, __float32__(0.40)
    movd xmm2, eax
    mov  edi, 14
    call draw_cylinder_y

    xorps xmm0, xmm0
    mov  eax, __float32__(0.40)
    movd xmm1, eax
    xorps xmm2, xmm2
    call glTranslatef wrt ..plt

    lea  rdi, [c_curb]
    call w_col_ptr
    mov  eax, __float32__(1.20)
    movd xmm0, eax
    movaps xmm1, xmm0
    mov  eax, __float32__(1.80)
    movd xmm2, eax
    mov  edi, 12
    call draw_cylinder_y

    ; Rotating Golden Beacon Beam!
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov  eax, __float32__(0.90)
    movd xmm1, eax
    xorps xmm2, xmm2
    call glTranslatef wrt ..plt
    movss xmm0, [lighthouse_angle]
    xorps xmm1, xmm1
    movss xmm2, [w_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    mov  edi, GL_LIGHTING
    call glDisable wrt ..plt
    mov  edi, GL_BLEND
    call glEnable wrt ..plt
    mov  eax, __float32__(1.0)
    movd xmm0, eax
    mov  eax, __float32__(0.94)
    movd xmm1, eax
    mov  eax, __float32__(0.45)
    movd xmm2, eax
    mov  eax, __float32__(0.22)
    movd xmm3, eax
    call set_color_rgba

    movss xmm0, [w_90]
    movss xmm1, [w_one]
    xorps xmm2, xmm2
    xorps xmm3, xmm3
    call glRotatef wrt ..plt
    mov  eax, __float32__(0.45)
    movd xmm0, eax
    mov  eax, __float32__(3.20)
    movd xmm1, eax
    mov  eax, __float32__(26.0)
    movd xmm2, eax
    mov  edi, 10
    call draw_cylinder_y

    mov  edi, GL_BLEND
    call glDisable wrt ..plt
    mov  edi, GL_LIGHTING
    call glEnable wrt ..plt
    call glPopMatrix wrt ..plt

    ; Conical Red Roof
    xorps xmm0, xmm0
    mov  eax, __float32__(1.80)
    movd xmm1, eax
    xorps xmm2, xmm2
    call glTranslatef wrt ..plt
    lea  rdi, [c_lh_red]
    call w_col_ptr
    mov  eax, __float32__(1.65)
    movd xmm0, eax
    mov  eax, __float32__(1.60)
    movd xmm1, eax
    mov  edi, 14
    call draw_cone_y

    call glPopMatrix wrt ..plt

    ; =========================================================================
    ; 5. PALM TREES, BEACH UMBRELLAS & PUFFY SKY CLOUDS
    ; =========================================================================
    lea  rbx, [props_data]
    xor  r12d, r12d
.draw_prop_loop:
    cmp  r12d, MAX_PROPS
    jge  .props_done

    call glPushMatrix wrt ..plt
    movss xmm0, [rbx + 0]
    movss xmm1, [rbx + 4]
    movss xmm2, [rbx + 8]
    call glTranslatef wrt ..plt
    movss xmm0, [rbx + 16]
    xorps xmm1, xmm1
    movss xmm2, [w_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    mov  eax, [rbx + 20]
    cmp  eax, PROP_TYPE_PALM
    jne  .is_umb
    call draw_palm_tree
    jmp  .prop_next
.is_umb:
    mov  edi, r12d
    call draw_beach_umbrella
.prop_next:
    call glPopMatrix wrt ..plt
    add  rbx, PROP_STRIDE
    inc  r12d
    jmp  .draw_prop_loop
.props_done:

    ; Puffy White Sky Clouds slowly orbiting high overhead (y = 34m)
    lea  rdi, [c_cloud]
    call w_col_ptr
    xor  ebx, ebx
.cloud_loop:
    cmp  ebx, 8
    jge  .clouds_done

    cvtsi2ss xmm0, ebx
    mov  eax, __float32__(0.785398)
    movd xmm1, eax
    mulss xmm0, xmm1
    movss xmm2, [world_time]
    mov  eax, __float32__(0.015)
    movd xmm3, eax
    mulss xmm2, xmm3
    addss xmm0, xmm2
    movss [rbp - 4], xmm0
    call cosf wrt ..plt
    mov  eax, __float32__(86.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    movss [rbp - 8], xmm0       ; cx

    movss xmm0, [rbp - 4]
    call sinf wrt ..plt
    mov  eax, __float32__(86.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    movss [rbp - 12], xmm0      ; cz

    call glPushMatrix wrt ..plt
    movss xmm0, [rbp - 8]
    mov  eax, __float32__(34.0)
    movd xmm1, eax
    movss xmm2, [rbp - 12]
    call glTranslatef wrt ..plt

    mov  eax, __float32__(8.5)
    movd xmm0, eax
    mov  eax, __float32__(2.6)
    movd xmm1, eax
    mov  eax, __float32__(5.2)
    movd xmm2, eax
    mov  edi, 10
    mov  esi, 8
    call draw_ellipsoid
    call glPopMatrix wrt ..plt

    inc  ebx
    jmp  .cloud_loop
.clouds_done:

    ; =========================================================================
    ; 6. ANIMATED SPARKLING TURQUOISE OCEAN & CENTRAL LAGOON (Translucent)
    ; =========================================================================
    mov  edi, GL_BLEND
    call glEnable wrt ..plt

    xor  ebx, ebx               ; iz = 0 .. 33
.wz_loop:
    cmp  ebx, 34
    jge  .water_done

    cvtsi2ss xmm0, ebx
    mulss xmm0, [f_wat_step]
    addss xmm0, [f_wat_min]
    movss [rbp - 4], xmm0       ; z0
    addss xmm0, [f_wat_step]
    movss [rbp - 8], xmm0       ; z1

    mov  edi, GL_TRIANGLE_STRIP
    call glBegin wrt ..plt
    xorps xmm0, xmm0
    movss xmm1, [w_one]
    xorps xmm2, xmm2
    call glNormal3f wrt ..plt

    xor  r12d, r12d             ; ix = 0 .. 34
.wx_loop:
    cmp  r12d, 34
    jg   .wx_done

    cvtsi2ss xmm0, r12d
    mulss xmm0, [f_wat_step]
    addss xmm0, [f_wat_min]
    movss [rbp - 12], xmm0      ; x

    ; Wave height 0: 0.14 * sin(x*0.18 + z0*0.14 + t*2.5)
    mov  eax, __float32__(0.18)
    movd xmm1, eax
    mulss xmm0, xmm1
    movss xmm2, [rbp - 4]
    mov  eax, __float32__(0.14)
    movd xmm3, eax
    mulss xmm2, xmm3
    addss xmm0, xmm2
    movss xmm2, [world_time]
    mov  eax, __float32__(2.5)
    movd xmm3, eax
    mulss xmm2, xmm3
    addss xmm0, xmm2
    call sinf wrt ..plt
    movss [rbp - 16], xmm0      ; s0 (-1..1)

    ; Shimmering turquoise color modulated by wave crest!
    mov  eax, __float32__(0.10)
    movd xmm1, eax
    mulss xmm0, xmm1
    mov  eax, __float32__(0.10)
    movd xmm1, eax
    addss xmm0, xmm1            ; R
    movss xmm1, [rbp - 16]
    mov  eax, __float32__(0.08)
    movd xmm2, eax
    mulss xmm1, xmm2
    mov  eax, __float32__(0.72)
    movd xmm2, eax
    addss xmm1, xmm2            ; G
    mov  eax, __float32__(0.90)
    movd xmm2, eax              ; B
    mov  eax, __float32__(0.80)
    movd xmm3, eax              ; Alpha
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 12]
    movss xmm1, [rbp - 16]
    mov  eax, __float32__(0.15)
    movd xmm3, eax
    mulss xmm1, xmm3
    movss xmm2, [rbp - 4]
    call glVertex3f wrt ..plt

    ; Wave height 1 at z1
    movss xmm0, [rbp - 12]
    mov  eax, __float32__(0.18)
    movd xmm1, eax
    mulss xmm0, xmm1
    movss xmm2, [rbp - 8]
    mov  eax, __float32__(0.14)
    movd xmm3, eax
    mulss xmm2, xmm3
    addss xmm0, xmm2
    movss xmm2, [world_time]
    mov  eax, __float32__(2.5)
    movd xmm3, eax
    mulss xmm2, xmm3
    addss xmm0, xmm2
    call sinf wrt ..plt
    mov  eax, __float32__(0.15)
    movd xmm3, eax
    mulss xmm0, xmm3
    movaps xmm1, xmm0
    movss xmm0, [rbp - 12]
    movss xmm2, [rbp - 8]
    call glVertex3f wrt ..plt

    inc  r12d
    jmp  .wx_loop
.wx_done:
    call glEnd wrt ..plt
    inc  ebx
    jmp  .wz_loop
.water_done:

    mov  edi, GL_BLEND
    call glDisable wrt ..plt

    mov  rbx, [rbp - 40]
    mov  r12, [rbp - 48]
    mov  r13, [rbp - 56]
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; Internal Helper: draw_fish_mesh(int type [edi], float anim_phase [xmm0])
; 0/3 = Silver Sardine, 1 = Golden Flying Fish (with wings!), 2 = Spiky Pufferfish!
; -----------------------------------------------------------------------------
draw_fish_mesh:
    push rbp
    mov  rbp, rsp
    sub  rsp, 32
    mov  [rbp - 4], edi
    movss [rbp - 8], xmm0

    cmp  edi, FISH_TYPE_PUFFER
    je   .puffer

    cmp  edi, FISH_TYPE_GOLDEN
    je   .golden_col
    lea  rdi, [c_fish_silver]
    jmp  .body_go
.golden_col:
    lea  rdi, [c_fish_gold]
.body_go:
    call w_col_ptr

    ; Streamlined fish body
    mov  eax, __float32__(0.16)
    movd xmm0, eax
    mov  eax, __float32__(0.22)
    movd xmm1, eax
    mov  eax, __float32__(0.44)
    movd xmm2, eax
    mov  edi, 10
    mov  esi, 8
    call draw_ellipsoid

    ; Wagging V-tail fin
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    xorps xmm1, xmm1
    mov  eax, __float32__(-0.44)
    movd xmm2, eax
    call glTranslatef wrt ..plt
    movss xmm0, [rbp - 8]
    mov  eax, __float32__(10.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    call sinf wrt ..plt
    mov  eax, __float32__(25.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    xorps xmm1, xmm1
    movss xmm2, [w_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt
    mov  eax, __float32__(0.05)
    movd xmm0, eax
    mov  eax, __float32__(0.34)
    movd xmm1, eax
    mov  eax, __float32__(0.24)
    movd xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

    ; Golden Flying Fish gets outstretched shimmering pectoral fins!
    mov  eax, [rbp - 4]
    cmp  eax, FISH_TYPE_GOLDEN
    jne  .fish_done
    lea  rdi, [c_puffer_cyan]
    call w_col_ptr
    mov  eax, __float32__(1.05)
    movd xmm0, eax
    mov  eax, __float32__(0.03)
    movd xmm1, eax
    mov  eax, __float32__(0.24)
    movd xmm2, eax
    call draw_box
    jmp  .fish_done

.puffer:
    ; Pulsing Spiky Cyan/Yellow Jet Pufferfish!
    movss xmm0, [rbp - 8]
    mov  eax, __float32__(6.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    call sinf wrt ..plt
    mov  eax, __float32__(0.12)
    movd xmm1, eax
    mulss xmm0, xmm1
    addss xmm0, [w_one]         ; pulse scale
    movss [rbp - 12], xmm0

    call glPushMatrix wrt ..plt
    movss xmm0, [rbp - 12]
    movaps xmm1, xmm0
    movaps xmm2, xmm0
    call glScalef wrt ..plt

    lea  rdi, [c_puffer_cyan]
    call w_col_ptr
    mov  eax, __float32__(0.42)
    movd xmm0, eax
    mov  edi, 12
    mov  esi, 10
    call draw_sphere

    ; Cute yellow cross-spikes!
    lea  rdi, [c_puffer_yel]
    call w_col_ptr
    mov  eax, __float32__(1.15)
    movd xmm0, eax
    mov  eax, __float32__(0.10)
    movd xmm1, eax
    movaps xmm2, xmm1
    call draw_box

    mov  eax, __float32__(0.10)
    movd xmm0, eax
    mov  eax, __float32__(1.15)
    movd xmm1, eax
    movaps xmm2, xmm0
    call draw_box

    mov  eax, __float32__(0.10)
    movd xmm0, eax
    movaps xmm1, xmm0
    mov  eax, __float32__(1.15)
    movd xmm2, eax
    call draw_box

    call glPopMatrix wrt ..plt

.fish_done:
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void render_entities_3d(void)
; Renders Sky Wind-Rings, Collectible Fish, Hungry Seals + Beacons,
; Spit Fish Projectiles, Crabs & Pirate Seagulls, Bell Soundwave, and Particles!
; -----------------------------------------------------------------------------
render_entities_3d:
    push rbp
    mov  rbp, rsp
    sub  rsp, 64
    mov  [rbp - 40], rbx
    mov  [rbp - 48], r12
    mov  [rbp - 56], r13

    ; =========================================================================
    ; 1. SKY WIND-RINGS (rings_data)
    ; =========================================================================
    lea  rbx, [rings_data]
    xor  r12d, r12d
.ring_loop:
    cmp  r12d, MAX_RINGS
    jge  .rings_done

    call glPushMatrix wrt ..plt
    movss xmm0, [rbx + 0]
    movss xmm1, [rbx + 4]
    movss xmm2, [rbx + 8]
    call glTranslatef wrt ..plt

    movss xmm0, [rbx + 12]      ; yaw_deg
    xorps xmm1, xmm1
    movss xmm2, [w_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    movss xmm0, [rbx + 20]      ; cooldown > 0 -> golden flash, else bright cyan-gold!
    ucomiss xmm0, [w_zero]
    ja   .ring_gold
    lea  rdi, [c_puffer_cyan]
    jmp  .ring_col
.ring_gold:
    lea  rdi, [c_curb]
.ring_col:
    call w_col_ptr

    movss xmm0, [rbx + 16]      ; radius
    mov   eax, __float32__(0.20)
    movd  xmm1, eax
    call draw_ring_3d

    call glPopMatrix wrt ..plt
    add  rbx, RING_STRIDE
    inc  r12d
    jmp  .ring_loop
.rings_done:

    ; =========================================================================
    ; 2. COLLECTIBLE JUMPING FISH, FLYING FISH & PUFFERFISH (fish_data)
    ; =========================================================================
    lea  rbx, [fish_data]
    xor  r12d, r12d
.fish_loop:
    cmp  r12d, MAX_FISH
    jge  .fish_all_done

    movss xmm0, [rbx + 28]      ; respawn_timer > 0 -> hidden
    ucomiss xmm0, [w_zero]
    ja    .next_fish

    call glPushMatrix wrt ..plt
    movss xmm0, [rbx + 0]
    movss xmm1, [rbx + 4]
    movss xmm2, [rbx + 8]
    call glTranslatef wrt ..plt

    movss xmm0, [world_time]
    addss xmm0, [rbx + 20]
    mov   eax, __float32__(55.0)
    movd  xmm1, eax
    mulss xmm0, xmm1
    xorps xmm1, xmm1
    movss xmm2, [w_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    mov   edi, [rbx + 24]       ; type
    movss xmm0, [world_time]
    addss xmm0, [rbx + 20]
    call draw_fish_mesh

    call glPopMatrix wrt ..plt
.next_fish:
    add  rbx, FISH_STRIDE
    inc  r12d
    jmp  .fish_loop
.fish_all_done:

    ; =========================================================================
    ; 3. HUNGRY SEAL DELIVERY STATIONS & GLOWING SKY BEACONS (seals_data)
    ; =========================================================================
    lea  rbx, [seals_data]
    xor  r12d, r12d
.seal_loop:
    cmp  r12d, MAX_SEALS
    jge  .seals_done

    call glPushMatrix wrt ..plt
    movss xmm0, [rbx + 0]
    movss xmm1, [rbx + 4]
    movss xmm2, [rbx + 8]
    call glTranslatef wrt ..plt

    movss xmm0, [rbx + 12]      ; yaw_deg
    xorps xmm1, xmm1
    movss xmm2, [w_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    ; Red & White Delivery Target Basket in front of seal (+0, 0, +1.3)
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    xorps xmm1, xmm1
    mov   eax, __float32__(1.35)
    movd  xmm2, eax
    call glTranslatef wrt ..plt

    lea  rdi, [c_lh_red]
    call w_col_ptr
    mov  eax, __float32__(0.85)
    movd xmm0, eax
    mov  eax, __float32__(1.15)
    movd xmm1, eax
    mov  eax, __float32__(0.95)
    movd xmm2, eax
    mov  edi, 12
    call draw_cylinder_y

    lea  rdi, [c_lh_white]
    call w_col_ptr
    mov  eax, __float32__(1.18)
    movd xmm0, eax
    mov  eax, __float32__(0.10)
    movd xmm1, eax
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov   eax, __float32__(0.95)
    movd  xmm1, eax
    xorps xmm2, xmm2
    call glTranslatef wrt ..plt
    movss xmm0, [w_90]
    movss xmm1, [w_one]
    xorps xmm2, xmm2
    xorps xmm3, xmm3
    call glRotatef wrt ..plt
    mov   eax, __float32__(1.16)
    movd  xmm0, eax
    mov   eax, __float32__(0.10)
    movd  xmm1, eax
    call draw_ring_3d
    call glPopMatrix wrt ..plt
    call glPopMatrix wrt ..plt  ; end basket

    ; Plump Clapping 3D Seal (jumps & spins when cheer_timer > 0!)
    call glPushMatrix wrt ..plt
    movss xmm0, [rbx + 24]      ; cheer_timer
    ucomiss xmm0, [w_zero]
    jbe   .seal_idle_hop

    ; Happy victory jump & 360 spin!
    mov  eax, __float32__(6.0)
    movd xmm1, eax
    mulss xmm0, xmm1
    call sinf wrt ..plt
    ucomiss xmm0, [w_zero]
    jae  .ch_pos
    movss xmm1, [w_zero]
    subss xmm1, xmm0
    movaps xmm0, xmm1
.ch_pos:
    mov  eax, __float32__(1.4)
    movd xmm1, eax
    mulss xmm0, xmm1
    movaps xmm1, xmm0
    xorps xmm0, xmm0
    xorps xmm2, xmm2
    call glTranslatef wrt ..plt

    movss xmm0, [rbx + 24]
    mov   eax, __float32__(360.0)
    movd  xmm1, eax
    mulss xmm0, xmm1
    xorps xmm1, xmm1
    movss xmm2, [w_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt
    jmp  .draw_seal_body

.seal_idle_hop:
    ; Eager bounce when hungry!
    mov  eax, [rbx + 16]
    test eax, eax
    jz   .draw_seal_body
    movss xmm0, [world_time]
    mov   eax, __float32__(6.5)
    movd  xmm1, eax
    mulss xmm0, xmm1
    call sinf wrt ..plt
    maxss xmm0, [w_zero]
    mov   eax, __float32__(0.35)
    movd  xmm1, eax
    mulss xmm0, xmm1
    movaps xmm1, xmm0
    xorps xmm0, xmm0
    xorps xmm2, xmm2
    call glTranslatef wrt ..plt

.draw_seal_body:
    lea  rdi, [c_seal_body]
    call w_col_ptr
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov   eax, __float32__(0.65)
    movd  xmm1, eax
    xorps xmm2, xmm2
    call glTranslatef wrt ..plt
    mov   eax, __float32__(0.52)
    movd  xmm0, eax
    mov   eax, __float32__(0.72)
    movd  xmm1, eax
    mov   eax, __float32__(0.58)
    movd  xmm2, eax
    mov   edi, 12
    mov   esi, 10
    call draw_ellipsoid

    ; Seal Head + Cute Black Nose
    xorps xmm0, xmm0
    mov   eax, __float32__(0.80)
    movd  xmm1, eax
    mov   eax, __float32__(0.20)
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, __float32__(0.38)
    movd  xmm0, eax
    mov   edi, 10
    mov   esi, 8
    call draw_sphere

    lea  rdi, [c_lh_dark]
    call w_col_ptr
    xorps xmm0, xmm0
    mov   eax, __float32__(0.06)
    movd  xmm1, eax
    mov   eax, __float32__(0.37)
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, __float32__(0.09)
    movd  xmm0, eax
    mov   edi, 8
    mov   esi, 6
    call draw_sphere
    call glPopMatrix wrt ..plt

    ; Clapping Flippers!
    lea  rdi, [c_seal_body]
    call w_col_ptr
    movss xmm0, [world_time]
    mov   eax, __float32__(12.0)
    movd  xmm1, eax
    mulss xmm0, xmm1
    call sinf wrt ..plt
    mov   eax, __float32__(0.15)
    movd  xmm1, eax
    mulss xmm0, xmm1
    mov   eax, __float32__(0.52)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss [rbp - 4], xmm0       ; flipper x

    call glPushMatrix wrt ..plt
    movss xmm0, [rbp - 4]
    mov   eax, __float32__(0.75)
    movd  xmm1, eax
    mov   eax, __float32__(0.35)
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, __float32__(0.36)
    movd  xmm0, eax
    mov   eax, __float32__(0.10)
    movd  xmm1, eax
    mov   eax, __float32__(0.24)
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

    call glPushMatrix wrt ..plt
    movss xmm0, [w_zero]
    subss xmm0, [rbp - 4]
    mov   eax, __float32__(0.75)
    movd  xmm1, eax
    mov   eax, __float32__(0.35)
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, __float32__(0.36)
    movd  xmm0, eax
    mov   eax, __float32__(0.10)
    movd  xmm1, eax
    mov   eax, __float32__(0.24)
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

    call glPopMatrix wrt ..plt  ; end seal body

    ; If seal is ACTIVE (hungry!), draw orbiting fish-order icons + tall glowing sky beacon!
    mov  eax, [rbx + 16]
    test eax, eax
    jz   .seal_pop

    ; Orbiting mini golden fish icons showing fish_needed (1..3)
    mov  r13d, [rbx + 20]       ; fish_needed
    xor  ecx, ecx
    mov  [rbp - 8], ecx
.need_loop:
    mov  ecx, [rbp - 8]
    cmp  ecx, r13d
    jge  .draw_seal_beacon

    cvtsi2ss xmm0, ecx
    mov   eax, __float32__(2.094395) ; 2*PI / 3
    movd  xmm1, eax
    mulss xmm0, xmm1
    movss xmm2, [world_time]
    mulss xmm2, [w_two]
    addss xmm0, xmm2
    movss [rbp - 12], xmm0
    call cosf wrt ..plt
    movss [rbp - 16], xmm0
    movss xmm0, [rbp - 12]
    call sinf wrt ..plt
    movss [rbp - 20], xmm0

    call glPushMatrix wrt ..plt
    movss xmm0, [rbp - 16]
    mov   eax, __float32__(2.65)
    movd  xmm1, eax
    movss xmm2, [rbp - 20]
    mov   eax, __float32__(1.35)
    movd  xmm3, eax
    addss xmm2, xmm3
    call glTranslatef wrt ..plt
    mov   edi, FISH_TYPE_GOLDEN
    movss xmm0, [world_time]
    call draw_fish_mesh
    call glPopMatrix wrt ..plt

    inc  dword [rbp - 8]
    jmp  .need_loop

.draw_seal_beacon:
    ; Tall translucent sky beacon above basket (+0, 0, +1.35)
    mov  edi, GL_LIGHTING
    call glDisable wrt ..plt
    mov  edi, GL_BLEND
    call glEnable wrt ..plt
    xor  edi, edi
    call glDepthMask wrt ..plt

    mov  eax, [rbx + 28]        ; color_id: 0 = Coral-Gold, 1 = Cyan-Aqua
    test eax, eax
    jnz  .beacon_cyan
    mov  eax, __float32__(1.0)
    movd xmm0, eax
    mov  eax, __float32__(0.42)
    movd xmm1, eax
    mov  eax, __float32__(0.18)
    movd xmm2, eax
    mov  eax, __float32__(0.26)
    movd xmm3, eax
    jmp  .set_bcol
.beacon_cyan:
    mov  eax, __float32__(0.15)
    movd xmm0, eax
    mov  eax, __float32__(0.95)
    movd xmm1, eax
    mov  eax, __float32__(0.85)
    movd xmm2, eax
    mov  eax, __float32__(0.26)
    movd xmm3, eax
.set_bcol:
    call set_color_rgba

    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    xorps xmm1, xmm1
    mov   eax, __float32__(1.35)
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, __float32__(1.20)
    movd  xmm0, eax
    mov   eax, __float32__(0.55)
    movd  xmm1, eax
    mov   eax, __float32__(28.0)
    movd  xmm2, eax
    mov   edi, 12
    call draw_cylinder_y
    call glPopMatrix wrt ..plt

    mov  edi, 1
    call glDepthMask wrt ..plt
    mov  edi, GL_BLEND
    call glDisable wrt ..plt
    mov  edi, GL_LIGHTING
    call glEnable wrt ..plt

.seal_pop:
    call glPopMatrix wrt ..plt
    add  rbx, SEAL_STRIDE
    inc  r12d
    jmp  .seal_loop
.seals_done:

    ; =========================================================================
    ; 4. SPIT FISH PROJECTILES (proj_data)
    ; =========================================================================
    lea  rbx, [proj_data]
    xor  r12d, r12d
.proj_loop:
    cmp  r12d, MAX_PROJ
    jge  .proj_done

    movss xmm0, [rbx + 24]      ; life > 0?
    ucomiss xmm0, [w_zero]
    jbe   .next_proj

    call glPushMatrix wrt ..plt
    movss xmm0, [rbx + 0]
    movss xmm1, [rbx + 4]
    movss xmm2, [rbx + 8]
    call glTranslatef wrt ..plt

    movss xmm0, [world_time]
    mov   eax, __float32__(540.0)
    movd  xmm1, eax
    mulss xmm0, xmm1
    xorps xmm1, xmm1
    movss xmm2, [w_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    mov   edi, [rbx + 28]       ; 1 -> FISH_TYPE_GOLDEN, 0 -> SARDINE
    movss xmm0, [world_time]
    call draw_fish_mesh
    call glPopMatrix wrt ..plt

.next_proj:
    add  rbx, PROJ_STRIDE
    inc  r12d
    jmp  .proj_loop
.proj_done:

    ; =========================================================================
    ; 5. GIANT RED CRABS & SWOOPING PIRATE SEAGULLS (foes_data)
    ; =========================================================================
    lea  rbx, [foes_data]
    xor  r12d, r12d
.foe_loop:
    cmp  r12d, MAX_FOES
    jge  .foes_done

    call glPushMatrix wrt ..plt
    movss xmm0, [rbx + 0]
    movss xmm1, [rbx + 4]
    movss xmm2, [rbx + 8]
    call glTranslatef wrt ..plt

    movss xmm0, [rbx + 20]      ; dir_angle (rad)
    mulss xmm0, [w_rad2deg]
    xorps xmm1, xmm1
    movss xmm2, [w_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    ; If stun_timer > 0, flip upside-down and spin wildly!
    movss xmm0, [rbx + 28]
    ucomiss xmm0, [w_zero]
    jbe   .foe_not_stunned
    mov   eax, __float32__(720.0)
    movd  xmm1, eax
    mulss xmm0, xmm1
    movss xmm1, [w_one]
    movss xmm2, [w_one]
    xorps xmm3, xmm3
    call glRotatef wrt ..plt
.foe_not_stunned:

    mov  eax, [rbx + 32]        ; type
    cmp  eax, FOE_TYPE_CRAB
    jne  .draw_seagull

    ; --- Giant Red Crab ---
    lea  rdi, [c_crab_red]
    call w_col_ptr
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    mov   eax, __float32__(0.38)
    movd  xmm1, eax
    xorps xmm2, xmm2
    call glTranslatef wrt ..plt
    mov   eax, __float32__(0.78)
    movd  xmm0, eax
    mov   eax, __float32__(0.32)
    movd  xmm1, eax
    mov   eax, __float32__(0.56)
    movd  xmm2, eax
    mov   edi, 12
    mov   esi, 8
    call draw_ellipsoid

    ; Two big snapping pincer claws (+0.75 / -0.75, +0.22, +0.42)
    call glPushMatrix wrt ..plt
    mov   eax, __float32__(0.72)
    movd  xmm0, eax
    mov   eax, __float32__(0.18)
    movd  xmm1, eax
    mov   eax, __float32__(0.42)
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, __float32__(0.26)
    movd  xmm0, eax
    mov   edi, 8
    mov   esi, 6
    call draw_sphere
    call glPopMatrix wrt ..plt

    call glPushMatrix wrt ..plt
    mov   eax, __float32__(-0.72)
    movd  xmm0, eax
    mov   eax, __float32__(0.18)
    movd  xmm1, eax
    mov   eax, __float32__(0.42)
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, __float32__(0.26)
    movd  xmm0, eax
    mov   edi, 8
    mov   esi, 6
    call draw_sphere
    call glPopMatrix wrt ..plt

    ; Googly Crab Eye Stalks
    lea  rdi, [c_lh_white]
    call w_col_ptr
    call glPushMatrix wrt ..plt
    mov   eax, __float32__(0.26)
    movd  xmm0, eax
    mov   eax, __float32__(0.40)
    movd  xmm1, eax
    mov   eax, __float32__(0.34)
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, __float32__(0.11)
    movd  xmm0, eax
    mov   edi, 8
    mov   esi, 6
    call draw_sphere
    call glPopMatrix wrt ..plt

    call glPushMatrix wrt ..plt
    mov   eax, __float32__(-0.26)
    movd  xmm0, eax
    mov   eax, __float32__(0.40)
    movd  xmm1, eax
    mov   eax, __float32__(0.34)
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    mov   eax, __float32__(0.11)
    movd  xmm0, eax
    mov   edi, 8
    mov   esi, 6
    call draw_sphere
    call glPopMatrix wrt ..plt

    call glPopMatrix wrt ..plt
    jmp  .foe_pop

.draw_seagull:
    ; --- Swooping Pirate Seagull ---
    lea  rdi, [c_gull_white]
    call w_col_ptr
    mov  eax, __float32__(0.22)
    movd xmm0, eax
    mov  eax, __float32__(0.20)
    movd xmm1, eax
    mov  eax, __float32__(0.48)
    movd xmm2, eax
    mov  edi, 10
    mov  esi, 8
    call draw_ellipsoid

    ; Yellow Seagull Beak
    lea  rdi, [c_curb]
    call w_col_ptr
    call glPushMatrix wrt ..plt
    xorps xmm0, xmm0
    xorps xmm1, xmm1
    mov   eax, __float32__(0.50)
    movd  xmm2, eax
    call glTranslatef wrt ..plt
    movss xmm0, [w_90]
    movss xmm1, [w_one]
    xorps xmm2, xmm2
    xorps xmm3, xmm3
    call glRotatef wrt ..plt
    mov   eax, __float32__(0.08)
    movd  xmm0, eax
    mov   eax, __float32__(0.28)
    movd  xmm1, eax
    mov   edi, 8
    call draw_cone_y
    call glPopMatrix wrt ..plt

    ; Flapping Gull Wings
    lea  rdi, [c_gull_wing]
    call w_col_ptr
    movss xmm0, [world_time]
    addss xmm0, [rbx + 24]
    mov   eax, __float32__(9.0)
    movd  xmm1, eax
    mulss xmm0, xmm1
    call sinf wrt ..plt
    mov   eax, __float32__(32.0)
    movd  xmm1, eax
    mulss xmm0, xmm1
    movss [rbp - 4], xmm0       ; flap_deg

    call glPushMatrix wrt ..plt
    movss xmm0, [rbp - 4]
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    movss xmm3, [w_one]
    call glRotatef wrt ..plt
    mov   eax, __float32__(0.55)
    movd  xmm0, eax
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    call glTranslatef wrt ..plt
    mov   eax, __float32__(1.05)
    movd  xmm0, eax
    mov   eax, __float32__(0.05)
    movd  xmm1, eax
    mov   eax, __float32__(0.30)
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

    call glPushMatrix wrt ..plt
    movss xmm0, [w_zero]
    subss xmm0, [rbp - 4]
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    movss xmm3, [w_one]
    call glRotatef wrt ..plt
    mov   eax, __float32__(-0.55)
    movd  xmm0, eax
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    call glTranslatef wrt ..plt
    mov   eax, __float32__(1.05)
    movd  xmm0, eax
    mov   eax, __float32__(0.05)
    movd  xmm1, eax
    mov   eax, __float32__(0.30)
    movd  xmm2, eax
    call draw_box
    call glPopMatrix wrt ..plt

.foe_pop:
    call glPopMatrix wrt ..plt
    add  rbx, FOE_STRIDE
    inc  r12d
    jmp  .foe_loop
.foes_done:

    ; =========================================================================
    ; 6. EXPANDING GOLDEN BICYCLE-BELL & HONK SOUNDWAVE RING
    ; =========================================================================
    movss xmm0, [bell_wave_timer]
    ucomiss xmm0, [w_zero]
    jbe   .no_bell_wave

    ; bell_wave_timer counts down 0.70 -> 0.0
    mov   eax, __float32__(0.70)
    movd  xmm1, eax
    subss xmm1, xmm0
    mov   eax, __float32__(1.428571) ; 1 / 0.70
    movd  xmm2, eax
    mulss xmm1, xmm2            ; progress 0..1
    movss [rbp - 4], xmm1

    mov  edi, GL_LIGHTING
    call glDisable wrt ..plt
    mov  edi, GL_BLEND
    call glEnable wrt ..plt

    movss xmm3, [w_one]
    subss xmm3, [rbp - 4]       ; fade alpha
    mov   eax, __float32__(1.0)
    movd  xmm0, eax
    mov   eax, __float32__(0.88)
    movd  xmm1, eax
    mov   eax, __float32__(0.20)
    movd  xmm2, eax
    call set_color_rgba

    call glPushMatrix wrt ..plt
    movss xmm0, [bell_wave_x]
    movss xmm1, [bell_wave_y]
    movss xmm2, [bell_wave_z]
    call glTranslatef wrt ..plt
    movss xmm0, [w_90]
    movss xmm1, [w_one]
    xorps xmm2, xmm2
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

    movss xmm0, [rbp - 4]
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    mulss xmm0, xmm1
    addss xmm0, [w_one]         ; radius 1..15m!
    mov   eax, __float32__(0.16)
    movd  xmm1, eax
    call draw_ring_3d
    call glPopMatrix wrt ..plt

    mov  edi, GL_BLEND
    call glDisable wrt ..plt
    mov  edi, GL_LIGHTING
    call glEnable wrt ..plt

.no_bell_wave:

    ; =========================================================================
    ; 7. 3D VISUAL PARTICLES (Splashes, Puffer Bubbles, Delivery Fireworks!)
    ; =========================================================================
    mov  edi, GL_LIGHTING
    call glDisable wrt ..plt

    lea  rbx, [particles_data]
    xor  r12d, r12d
.part_loop:
    cmp  r12d, MAX_PARTICLES
    jge  .parts_done

    movss xmm0, [rbx + 40]      ; life > 0?
    ucomiss xmm0, [w_zero]
    jbe   .next_part

    movss xmm0, [rbx + 24]
    movss xmm1, [rbx + 28]
    movss xmm2, [rbx + 32]
    call set_color_rgb

    call glPushMatrix wrt ..plt
    movss xmm0, [rbx + 0]
    movss xmm1, [rbx + 4]
    movss xmm2, [rbx + 8]
    call glTranslatef wrt ..plt

    movss xmm0, [rbx + 36]      ; size
    movss xmm1, [rbx + 40]
    divss xmm1, [rbx + 44]      ; life / max_life shrink
    mulss xmm0, xmm1
    movaps xmm1, xmm0
    movaps xmm2, xmm0
    call draw_box
    call glPopMatrix wrt ..plt

.next_part:
    add  rbx, PART_STRIDE
    inc  r12d
    jmp  .part_loop
.parts_done:

    mov  edi, GL_LIGHTING
    call glEnable wrt ..plt

    mov  rbx, [rbp - 40]
    mov  r12, [rbp - 48]
    mov  r13, [rbp - 56]
    mov  rsp, rbp
    pop  rbp
    ret

section .data
    eax_tmp_70 dd 0.70

section .note.GNU-stack noalloc noexec nowrite progbits
