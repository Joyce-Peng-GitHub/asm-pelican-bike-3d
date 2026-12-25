; =============================================================================
; math3d.asm - SSE 3D Math, Matrix Builders, Terrain/Ramp Heightfield & 2-Bone IK
; Pure Intel-syntax x86-64 NASM Assembly (System V AMD64 ABI)
; =============================================================================
default rel
%define IN_MATH3D

%include "constants.inc"
%include "state.inc"

extern sinf
extern cosf
extern tanf
extern atan2f
extern glMatrixMode
extern glLoadIdentity
extern glFrustum
extern glMultMatrixf

section .data
    align 16
    f_zero          dd 0.0
    f_one           dd 1.0
    f_neg_one       dd -1.0
    f_half          dd 0.5
    f_two           dd 2.0
    f_pi            dd 3.14159265
    f_two_pi        dd 6.28318531
    f_deg2rad       dd 0.0174532925
    f_half_deg2rad  dd 0.00872664626
    f_rad2deg       dd 57.2957795
    f_eps           dd 0.0001
    f_rng_scale     dd 5.96046483e-8      ; 1.0 / 16777215.0

    ; Terrain & Island shaping constants
    f_ring_mid      dd 56.0
    f_ring_inv_w    dd 0.03125            ; 1 / 32.0
    f_island_peak   dd 2.35
    f_lagoon_r      dd 27.5
    f_outer_r       dd 91.0
    f_sea_bed       dd -1.55
    f_hill_freq1    dd 0.045
    f_hill_freq2    dd 0.032
    f_hill_amp1     dd 0.80
    f_hill_amp2     dd 0.42
    f_road_hw       dd 8.5

    ; Cross-lagoon wooden pier bridge
    f_bridge_hw     dd 3.7
    f_bridge_flat_z dd 27.0
    f_bridge_end_z  dd 38.0
    f_bridge_y      dd 1.65

    ; Lighthouse rocky cape mound at (+56, +56)
    f_cape_x        dd 56.0
    f_cape_z        dd 56.0
    f_cape_r        dd 16.0
    f_cape_h        dd 2.8

    ; Ramp lip tolerance
    f_ramp_lip_ext  dd 0.54
    f_ramp_c1       dd 0.72
    f_ramp_c2       dd 0.28

    rng_state       dd 0x50454C49         ; "PELI" initial seed

section .text
    global sin_f
    global cos_f
    global sincos_f
    global atan2_f
    global clamp_f
    global lerp_f
    global dist2d_f
    global rand_unit_f
    global rand_signed_f
    global setup_perspective
    global setup_lookat
    global get_terrain_height
    global get_surface_height
    global solve_2bone_ik

; -----------------------------------------------------------------------------
; float sin_f(float rad)
; -----------------------------------------------------------------------------
sin_f:
    push rbp
    mov  rbp, rsp
    call sinf wrt ..plt
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; float cos_f(float rad)
; -----------------------------------------------------------------------------
cos_f:
    push rbp
    mov  rbp, rsp
    call cosf wrt ..plt
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void sincos_f(float rad [xmm0], float *s_out [rdi], float *c_out [rsi])
; -----------------------------------------------------------------------------
sincos_f:
    push rbp
    mov  rbp, rsp
    sub  rsp, 32
    movss [rbp - 4], xmm0
    mov   [rbp - 16], rdi
    mov   [rbp - 24], rsi

    call sinf wrt ..plt
    mov  rdi, [rbp - 16]
    movss [rdi], xmm0

    movss xmm0, [rbp - 4]
    call cosf wrt ..plt
    mov  rsi, [rbp - 24]
    movss [rsi], xmm0

    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; float atan2_f(float y [xmm0], float x [xmm1])
; -----------------------------------------------------------------------------
atan2_f:
    push rbp
    mov  rbp, rsp
    call atan2f wrt ..plt
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; float clamp_f(float v [xmm0], float lo [xmm1], float hi [xmm2])
; -----------------------------------------------------------------------------
clamp_f:
    maxss xmm0, xmm1
    minss xmm0, xmm2
    ret

; -----------------------------------------------------------------------------
; float lerp_f(float a [xmm0], float b [xmm1], float t [xmm2])
; -----------------------------------------------------------------------------
lerp_f:
    subss xmm1, xmm0
    mulss xmm1, xmm2
    addss xmm0, xmm1
    ret

; -----------------------------------------------------------------------------
; float dist2d_f(float dx [xmm0], float dz [xmm1])
; -----------------------------------------------------------------------------
dist2d_f:
    mulss  xmm0, xmm0
    mulss  xmm1, xmm1
    addss  xmm0, xmm1
    sqrtss xmm0, xmm0
    ret

; -----------------------------------------------------------------------------
; float rand_unit_f(void) -> [0.0, 1.0]
; -----------------------------------------------------------------------------
rand_unit_f:
    mov  eax, [rng_state]
    test eax, eax
    jnz  .ok
    mov  eax, 0x50454C49
.ok:
    mov  ecx, eax
    shl  ecx, 13
    xor  eax, ecx
    mov  ecx, eax
    shr  ecx, 17
    xor  eax, ecx
    mov  ecx, eax
    shl  ecx, 5
    xor  eax, ecx
    mov  [rng_state], eax
    and  eax, 0x00FFFFFF
    cvtsi2ss xmm0, eax
    mulss xmm0, [f_rng_scale]
    ret

; -----------------------------------------------------------------------------
; float rand_signed_f(void) -> [-1.0, 1.0]
; -----------------------------------------------------------------------------
rand_signed_f:
    call rand_unit_f
    mulss xmm0, [f_two]
    subss xmm0, [f_one]
    ret

; -----------------------------------------------------------------------------
; void setup_perspective(float fovy_deg [xmm0], float aspect [xmm1],
;                        float znear [xmm2], float zfar [xmm3])
; -----------------------------------------------------------------------------
setup_perspective:
    push rbp
    mov  rbp, rsp
    sub  rsp, 32

    movss [rbp - 4],  xmm0      ; fovy_deg
    movss [rbp - 8],  xmm1      ; aspect
    movss [rbp - 12], xmm2      ; znear
    movss [rbp - 16], xmm3      ; zfar

    mov  edi, GL_PROJECTION
    call glMatrixMode wrt ..plt
    call glLoadIdentity wrt ..plt

    movss xmm0, [rbp - 4]
    mulss xmm0, [f_half_deg2rad]
    call tanf wrt ..plt

    ; top = znear * tan(fovy/2)
    movss xmm1, [rbp - 12]
    mulss xmm0, xmm1            ; xmm0 = top
    movaps xmm3, xmm0           ; top (float)
    movss xmm2, [f_zero]
    subss xmm2, xmm3            ; bottom = -top
    movaps xmm1, xmm3
    mulss xmm1, [rbp - 8]       ; right = top * aspect
    movss xmm0, [f_zero]
    subss xmm0, xmm1            ; left = -right

    movss xmm4, [rbp - 12]      ; znear
    movss xmm5, [rbp - 16]      ; zfar

    ; glFrustum expects 6 doubles in xmm0..xmm5
    cvtss2sd xmm0, xmm0
    cvtss2sd xmm1, xmm1
    cvtss2sd xmm2, xmm2
    cvtss2sd xmm3, xmm3
    cvtss2sd xmm4, xmm4
    cvtss2sd xmm5, xmm5
    call glFrustum wrt ..plt

    mov  edi, GL_MODELVIEW
    call glMatrixMode wrt ..plt
    call glLoadIdentity wrt ..plt

    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void setup_lookat(float ex [xmm0], float ey [xmm1], float ez [xmm2],
;                   float cx [xmm3], float cy [xmm4], float cz [xmm5])
; Builds column-major 4x4 view matrix and multiplies GL_MODELVIEW.
; -----------------------------------------------------------------------------
setup_lookat:
    push rbp
    mov  rbp, rsp
    sub  rsp, 112               ; [rbp-64 .. rbp-1] = float m[16], [rbp-112..-65] = locals

    movss [rbp - 68], xmm0      ; ex
    movss [rbp - 72], xmm1      ; ey
    movss [rbp - 76], xmm2      ; ez

    ; F = normalize(center - eye)
    subss xmm3, xmm0            ; fx
    subss xmm4, xmm1            ; fy
    subss xmm5, xmm2            ; fz

    movaps xmm6, xmm3
    mulss  xmm6, xmm6
    movaps xmm7, xmm4
    mulss  xmm7, xmm7
    addss  xmm6, xmm7
    movaps xmm7, xmm5
    mulss  xmm7, xmm7
    addss  xmm6, xmm7
    sqrtss xmm6, xmm6
    maxss  xmm6, [f_eps]

    divss xmm3, xmm6            ; fx
    divss xmm4, xmm6            ; fy
    divss xmm5, xmm6            ; fz

    ; S = normalize(F x (0,1,0)) = normalize(-fz, 0, fx)
    movss xmm0, [f_zero]
    subss xmm0, xmm5            ; sx = -fz
    xorps xmm1, xmm1            ; sy = 0
    movaps xmm2, xmm3           ; sz = fx

    movaps xmm6, xmm0
    mulss  xmm6, xmm6
    movaps xmm7, xmm2
    mulss  xmm7, xmm7
    addss  xmm6, xmm7
    sqrtss xmm6, xmm6
    ucomiss xmm6, [f_eps]
    jae   .s_ok
    movss xmm0, [f_one]
    xorps xmm2, xmm2
    movss xmm6, [f_one]
.s_ok:
    divss xmm0, xmm6            ; sx
    divss xmm2, xmm6            ; sz

    ; U = S x F:
    ; ux = sy*fz - sz*fy = -sz*fy
    ; uy = sz*fx - sx*fz
    ; uz = sx*fy - sy*fx = sx*fy
    movss  xmm6, [f_zero]
    movaps xmm7, xmm2
    mulss  xmm7, xmm4
    subss  xmm6, xmm7           ; ux

    movaps xmm7, xmm2
    mulss  xmm7, xmm3
    movaps xmm1, xmm0
    mulss  xmm1, xmm5
    subss  xmm7, xmm1           ; uy

    movaps xmm1, xmm0
    mulss  xmm1, xmm4           ; uz

    ; Store column-major matrix m[0..15] at [rbp - 64]
    ; Note: xmm0 = sx, xmm2 = sz, xmm6 = ux, xmm7 = uy, xmm1 = uz
    movss [rbp - 80], xmm2      ; save sz before reusing xmm2!

    ; Col 0
    movss [rbp - 64 + 0],  xmm0 ; sx
    movss [rbp - 64 + 4],  xmm6 ; ux
    movss xmm2, [f_zero]
    subss xmm2, xmm3            ; -fx
    movss [rbp - 64 + 8],  xmm2
    mov   dword [rbp - 64 + 12], 0

    ; Col 1 (sy = 0)
    mov   dword [rbp - 64 + 16], 0
    movss [rbp - 64 + 20], xmm7 ; uy
    movss xmm2, [f_zero]
    subss xmm2, xmm4            ; -fy
    movss [rbp - 64 + 24], xmm2
    mov   dword [rbp - 64 + 28], 0

    ; Col 2
    movss xmm2, [rbp - 80]      ; sz
    movss [rbp - 64 + 32], xmm2 ; sz
    movss [rbp - 64 + 36], xmm1 ; uz
    movss xmm2, [f_zero]
    subss xmm2, xmm5            ; -fz
    movss [rbp - 64 + 40], xmm2
    mov   dword [rbp - 64 + 44], 0

    ; Col 3: translations (-dot(S, eye), -dot(U, eye), +dot(F, eye), 1.0)
    ; -dot(S, eye) = -(sx*ex + sz*ez)
    movaps xmm2, xmm0
    mulss  xmm2, [rbp - 68]
    movss  xmm0, [rbp - 80]
    mulss  xmm0, [rbp - 76]
    addss  xmm2, xmm0
    movss  xmm0, [f_zero]
    subss  xmm0, xmm2
    movss  [rbp - 64 + 48], xmm0

    ; -dot(U, eye) = -(ux*ex + uy*ey + uz*ez)
    mulss  xmm6, [rbp - 68]
    mulss  xmm7, [rbp - 72]
    mulss  xmm1, [rbp - 76]
    addss  xmm6, xmm7
    addss  xmm6, xmm1
    movss  xmm0, [f_zero]
    subss  xmm0, xmm6
    movss  [rbp - 64 + 52], xmm0

    ; +dot(F, eye) = fx*ex + fy*ey + fz*ez
    mulss  xmm3, [rbp - 68]
    mulss  xmm4, [rbp - 72]
    mulss  xmm5, [rbp - 76]
    addss  xmm3, xmm4
    addss  xmm3, xmm5
    movss  [rbp - 64 + 56], xmm3

    movss  xmm0, [f_one]
    movss  [rbp - 64 + 60], xmm0

    lea   rdi, [rbp - 64]
    call  glMultMatrixf wrt ..plt

    mov   rsp, rbp
    pop   rbp
    ret

; -----------------------------------------------------------------------------
; float get_terrain_height(float x [xmm0], float z [xmm1]) -> xmm0
; Analytical ring-island heightfield with central turquoise lagoon, rolling
; coastal hills, smooth bike ring-road, and lighthouse cape mound.
; -----------------------------------------------------------------------------
get_terrain_height:
    push rbp
    mov  rbp, rsp
    sub  rsp, 32

    movss [rbp - 4], xmm0       ; x
    movss [rbp - 8], xmm1       ; z

    ; r = sqrt(x*x + z*z)
    mulss  xmm0, xmm0
    mulss  xmm1, xmm1
    addss  xmm0, xmm1
    sqrtss xmm0, xmm0
    movss  [rbp - 12], xmm0     ; r

    ; Ring profile centered at r = 56.0, half-span 32.0:
    ; u = (r - 56.0) / 32.0
    ; arch = 1.0 - u*u
    subss  xmm0, [f_ring_mid]
    movss  [rbp - 16], xmm0     ; dr = r - 56.0
    mulss  xmm0, [f_ring_inv_w] ; u
    mulss  xmm0, xmm0           ; u^2
    movss  xmm1, [f_one]
    subss  xmm1, xmm0           ; 1 - u^2

    ; Scale positive island arch by 2.35, negative underwater slope to sea_bed
    ucomiss xmm1, [f_zero]
    jb    .underwater_base
    mulss  xmm1, [f_island_peak]
    movss  [rbp - 20], xmm1     ; base_h
    jmp   .add_hills

.underwater_base:
    mulss  xmm1, [f_two]
    maxss  xmm1, [f_sea_bed]
    movss  [rbp - 20], xmm1
    jmp   .check_cape

.add_hills:
    ; Gentle rolling hills: 0.80*sin(x*0.045)*cos(z*0.045) + 0.42*sin((x+z)*0.032)
    ; Dampened slightly along the main coastal road (|r - 56| < 8.5)
    movss xmm0, [rbp - 4]
    mulss xmm0, [f_hill_freq1]
    call  sinf wrt ..plt
    movss [rbp - 24], xmm0

    movss xmm0, [rbp - 8]
    mulss xmm0, [f_hill_freq1]
    call  cosf wrt ..plt
    mulss xmm0, [rbp - 24]
    mulss xmm0, [f_hill_amp1]
    movss [rbp - 24], xmm0

    movss xmm0, [rbp - 4]
    addss xmm0, [rbp - 8]
    mulss xmm0, [f_hill_freq2]
    call  sinf wrt ..plt
    mulss xmm0, [f_hill_amp2]
    addss xmm0, [rbp - 24]      ; hill_raw

    ; Road smoothing factor: near r=56, keep 45% gentle undulation; off-road 100%
    movss xmm1, [rbp - 16]      ; dr
    ucomiss xmm1, [f_zero]
    jae   .dr_pos
    movss xmm2, [f_zero]
    subss xmm2, xmm1
    movaps xmm1, xmm2
.dr_pos:
    ucomiss xmm1, [f_road_hw]
    jae   .apply_hill
    mulss xmm0, [f_half]
.apply_hill:
    addss xmm0, [rbp - 20]
    movss [rbp - 20], xmm0

.check_cape:
    ; Lighthouse rocky cape mound centered at (+56, +56), radius 16
    movss xmm0, [rbp - 4]
    subss xmm0, [f_cape_x]
    mulss xmm0, xmm0
    movss xmm1, [rbp - 8]
    subss xmm1, [f_cape_z]
    mulss xmm1, xmm1
    addss xmm0, xmm1
    sqrtss xmm0, xmm0
    ucomiss xmm0, [f_cape_r]
    jae   .done
    divss xmm0, [f_cape_r]      ; d in [0,1]
    mulss xmm0, xmm0
    movss xmm1, [f_one]
    subss xmm1, xmm0
    mulss xmm1, [f_cape_h]
    addss xmm1, [rbp - 20]
    movss [rbp - 20], xmm1

.done:
    movss xmm0, [rbp - 20]
    mov   rsp, rbp
    pop   rbp
    ret

; -----------------------------------------------------------------------------
; float get_surface_height(float x [xmm0], float z [xmm1]) -> xmm0
; Returns rideable height including terrain, cross-lagoon wooden pier bridge,
; and all 3D stunt ramps.
; -----------------------------------------------------------------------------
get_surface_height:
    push rbp
    mov  rbp, rsp
    sub  rsp, 48
    mov  [rbp - 40], rbx

    movss [rbp - 4], xmm0       ; x
    movss [rbp - 8], xmm1       ; z

    call get_terrain_height
    movss [rbp - 12], xmm0      ; best_y

    ; 1. Cross-lagoon wooden boardwalk bridge (|x| <= 3.7, |z| <= 38.0)
    movss xmm0, [rbp - 4]
    ucomiss xmm0, [f_zero]
    jae   .bx_pos
    movss xmm1, [f_zero]
    subss xmm1, xmm0
    movaps xmm0, xmm1
.bx_pos:
    ucomiss xmm0, [f_bridge_hw]
    ja    .check_ramps

    movss xmm1, [rbp - 8]
    ucomiss xmm1, [f_zero]
    jae   .bz_pos
    movss xmm2, [f_zero]
    subss xmm2, xmm1
    movaps xmm1, xmm2
.bz_pos:
    ucomiss xmm1, [f_bridge_end_z]
    ja    .check_ramps

    ; Compute bridge deck height (flat 1.65 for |z|<=27, smooth ramp down 27..38)
    movss xmm2, [f_bridge_y]
    ucomiss xmm1, [f_bridge_flat_z]
    jbe   .bridge_cmp
    ; t = (38.0 - |z|) / (38.0 - 27.0)
    movss xmm3, [f_bridge_end_z]
    subss xmm3, xmm1
    movss xmm4, [f_bridge_end_z]
    subss xmm4, [f_bridge_flat_z]
    divss xmm3, xmm4            ; t in [0, 1]
    ; lerp(terrain_y, bridge_y, t)
    movss xmm0, [rbp - 12]
    subss xmm2, xmm0
    mulss xmm2, xmm3
    addss xmm2, xmm0
.bridge_cmp:
    movss xmm0, [rbp - 12]
    maxss xmm0, xmm2
    movss [rbp - 12], xmm0

.check_ramps:
    ; 2. Check stunt ramps array
    lea  rbx, [ramps_data]
    xor  ecx, ecx
.ramp_loop:
    cmp  ecx, MAX_RAMPS
    jge  .finish

    ; Ramp fields: +0 x, +4 z, +8 dir_x, +12 dir_z, +16 len, +20 hw, +24 h
    movss xmm4, [rbx + 16]      ; len
    ucomiss xmm4, [f_eps]
    jbe   .next_ramp

    movss xmm0, [rbp - 4]
    subss xmm0, [rbx + 0]       ; dx
    movss xmm1, [rbp - 8]
    subss xmm1, [rbx + 4]       ; dz

    movss xmm2, [rbx + 8]       ; dir_x
    movss xmm3, [rbx + 12]      ; dir_z

    ; across = abs(-dx * dir_z + dz * dir_x)
    movaps xmm5, xmm1
    mulss  xmm5, xmm2
    movaps xmm6, xmm0
    mulss  xmm6, xmm3
    subss  xmm5, xmm6
    ucomiss xmm5, [f_zero]
    jae   .ac_pos
    movss xmm6, [f_zero]
    subss xmm6, xmm5
    movaps xmm5, xmm6
.ac_pos:
    ucomiss xmm5, [rbx + 20]    ; across <= half_width?
    ja    .next_ramp

    ; along = dx * dir_x + dz * dir_z
    mulss xmm0, xmm2
    mulss xmm1, xmm3
    addss xmm0, xmm1            ; along

    movaps xmm5, xmm4
    mulss  xmm5, [f_half]       ; half_len = len * 0.5
    movss  xmm6, [f_zero]
    subss  xmm6, xmm5           ; -half_len
    ucomiss xmm0, xmm6
    jb    .next_ramp

    movaps xmm7, xmm4
    mulss  xmm7, [f_ramp_lip_ext]
    ucomiss xmm0, xmm7
    ja    .next_ramp

    ; t = clamp((along + half_len) / len, 0.0, 1.0)
    addss xmm0, xmm5
    divss xmm0, xmm4
    maxss xmm0, [f_zero]
    minss xmm0, [f_one]

    ; Slightly curved ski-jump ramp profile: t * (0.72 + 0.28 * t) * height
    movaps xmm1, xmm0
    mulss  xmm1, [f_ramp_c2]
    addss  xmm1, [f_ramp_c1]
    mulss  xmm0, xmm1
    mulss  xmm0, [rbx + 24]     ; ramp elevation gain
    movss  xmm1, [rbp - 12]
    maxss  xmm1, [f_zero]       ; never sink underwater on shore ramps
    addss  xmm0, xmm1

    movss  xmm2, [rbp - 12]
    maxss  xmm2, xmm0
    movss  [rbp - 12], xmm2

.next_ramp:
    add  rbx, RAMP_STRIDE
    inc  ecx
    jmp  .ramp_loop

.finish:
    movss xmm0, [rbp - 12]
    mov   rbx, [rbp - 40]
    mov   rsp, rbp
    pop   rbp
    ret

; -----------------------------------------------------------------------------
; void solve_2bone_ik(const float *hip [rdi], const float *foot [rsi],
;                     const float *hint [rdx], float L1 [xmm0], float L2 [xmm1],
;                     float *knee_out [rcx])
; Analytical 3D 2-bone limb IK for pelican's pedaling knees!
; -----------------------------------------------------------------------------
solve_2bone_ik:
    push rbp
    mov  rbp, rsp
    sub  rsp, 32

    ; Vector D = foot - hip
    movss xmm2, [rsi + 0]
    subss xmm2, [rdi + 0]       ; dx
    movss xmm3, [rsi + 4]
    subss xmm3, [rdi + 4]       ; dy
    movss xmm4, [rsi + 8]
    subss xmm4, [rdi + 8]       ; dz

    ; dist = sqrt(dx^2 + dy^2 + dz^2)
    movaps xmm5, xmm2
    mulss  xmm5, xmm5
    movaps xmm6, xmm3
    mulss  xmm6, xmm6
    addss  xmm5, xmm6
    movaps xmm6, xmm4
    mulss  xmm6, xmm6
    addss  xmm5, xmm6
    sqrtss xmm5, xmm5
    maxss  xmm5, [f_eps]        ; dist

    ; Unit axis U = D / dist
    divss xmm2, xmm5            ; ux
    divss xmm3, xmm5            ; uy
    divss xmm4, xmm5            ; uz

    ; Clamp effective reach d_eff in [|L1-L2|+0.01, (L1+L2)*0.995]
    movaps xmm6, xmm0
    addss  xmm6, xmm1
    movss  xmm7, [f_eps]
    subss  xmm6, xmm7           ; max_d
    minss  xmm5, xmm6

    ; a = (L1^2 - L2^2 + d^2) / (2 * d)
    movaps xmm6, xmm0
    mulss  xmm6, xmm6           ; L1^2
    movaps xmm7, xmm1
    mulss  xmm7, xmm7           ; L2^2
    movaps xmm8, xmm5
    mulss  xmm8, xmm8           ; d^2

    movaps xmm9, xmm6
    subss  xmm9, xmm7
    addss  xmm9, xmm8
    movaps xmm10, xmm5
    addss  xmm10, xmm10         ; 2*d
    divss  xmm9, xmm10          ; a = xmm9

    ; h = sqrt(max(0, L1^2 - a^2))
    movaps xmm10, xmm9
    mulss  xmm10, xmm10         ; a^2
    subss  xmm6, xmm10
    maxss  xmm6, [f_zero]
    sqrtss xmm6, xmm6           ; h = xmm6

    ; Orthogonalize hint vector H against U: P = normalize(H - dot(H, U) * U)
    movss xmm10, [rdx + 0]      ; hx
    movss xmm11, [rdx + 4]      ; hy
    movss xmm12, [rdx + 8]      ; hz

    movaps xmm13, xmm10
    mulss  xmm13, xmm2
    movaps xmm14, xmm11
    mulss  xmm14, xmm3
    addss  xmm13, xmm14
    movaps xmm14, xmm12
    mulss  xmm14, xmm4
    addss  xmm13, xmm14         ; dot(H, U)

    movaps xmm14, xmm2
    mulss  xmm14, xmm13
    subss  xmm10, xmm14         ; px

    movaps xmm14, xmm3
    mulss  xmm14, xmm13
    subss  xmm11, xmm14         ; py

    movaps xmm14, xmm4
    mulss  xmm14, xmm13
    subss  xmm12, xmm14         ; pz

    movaps xmm13, xmm10
    mulss  xmm13, xmm10
    movaps xmm14, xmm11
    mulss  xmm14, xmm11
    addss  xmm13, xmm14
    movaps xmm14, xmm12
    mulss  xmm14, xmm12
    addss  xmm13, xmm14
    sqrtss xmm13, xmm13
    maxss  xmm13, [f_eps]

    divss xmm10, xmm13
    divss xmm11, xmm13
    divss xmm12, xmm13

    ; knee = hip + a * U + h * P
    mulss xmm2, xmm9
    mulss xmm10, xmm6
    addss xmm2, xmm10
    addss xmm2, [rdi + 0]
    movss [rcx + 0], xmm2

    mulss xmm3, xmm9
    mulss xmm11, xmm6
    addss xmm3, xmm11
    addss xmm3, [rdi + 4]
    movss [rcx + 4], xmm3

    mulss xmm4, xmm9
    mulss xmm12, xmm6
    addss xmm4, xmm12
    addss xmm4, [rdi + 8]
    movss [rcx + 8], xmm4

    mov   rsp, rbp
    pop   rbp
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
