; =============================================================================
; primitives.asm - Lit 3D Geometry Builders in Intel x86-64 NASM Assembly
; Boxes, Cylinders, Cones, Spheres, Ellipsoids, Arbitrary 3D Limb Tubes,
; Torus Wheels/Rings, and Soft Ground Shadow Discs
; =============================================================================
default rel
%define IN_PRIMITIVES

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

section .data
    align 16
    p_zero      dd 0.0
    p_one       dd 1.0
    p_neg_one   dd -1.0
    p_half      dd 0.5
    p_pi        dd 3.14159265
    p_two_pi    dd 6.28318531
    p_rad2deg   dd 57.2957795
    p_180       dd 180.0
    p_eps       dd 0.0001
    p_sh_lift   dd 0.035

section .text
    global set_color_rgb
    global set_color_rgba
    global draw_box
    global draw_sphere
    global draw_ellipsoid
    global draw_cylinder_y
    global draw_cone_y
    global draw_limb_segment
    global draw_torus_wheel
    global draw_ring_3d
    global draw_shadow_disc

; -----------------------------------------------------------------------------
; void set_color_rgb(float r, float g, float b)
; -----------------------------------------------------------------------------
set_color_rgb:
    push rbp
    mov  rbp, rsp
    call glColor3f wrt ..plt
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void set_color_rgba(float r, float g, float b, float a)
; -----------------------------------------------------------------------------
set_color_rgba:
    push rbp
    mov  rbp, rsp
    call glColor4f wrt ..plt
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void draw_box(float sx [xmm0], float sy [xmm1], float sz [xmm2])
; Centered lit 3D box [-hx..+hx, -hy..+hy, -hz..+hz]
; -----------------------------------------------------------------------------
draw_box:
    push rbp
    mov  rbp, rsp
    sub  rsp, 32

    mulss xmm0, [p_half]
    mulss xmm1, [p_half]
    mulss xmm2, [p_half]
    movss [rbp - 4],  xmm0      ; +hx
    movss [rbp - 8],  xmm1      ; +hy
    movss [rbp - 12], xmm2      ; +hz

    movss xmm3, [p_zero]
    subss xmm3, xmm0
    movss [rbp - 16], xmm3      ; -hx
    movss xmm3, [p_zero]
    subss xmm3, xmm1
    movss [rbp - 20], xmm3      ; -hy
    movss xmm3, [p_zero]
    subss xmm3, xmm2
    movss [rbp - 24], xmm3      ; -hz

    mov  edi, GL_QUADS
    call glBegin wrt ..plt

    ; +Z Front Face
    xorps xmm0, xmm0
    xorps xmm1, xmm1
    movss xmm2, [p_one]
    call glNormal3f wrt ..plt
    movss xmm0, [rbp - 16]
    movss xmm1, [rbp - 20]
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 20]
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 8]
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 16]
    movss xmm1, [rbp - 8]
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt

    ; -Z Back Face
    xorps xmm0, xmm0
    xorps xmm1, xmm1
    movss xmm2, [p_neg_one]
    call glNormal3f wrt ..plt
    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 20]
    movss xmm2, [rbp - 24]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 16]
    movss xmm1, [rbp - 20]
    movss xmm2, [rbp - 24]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 16]
    movss xmm1, [rbp - 8]
    movss xmm2, [rbp - 24]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 8]
    movss xmm2, [rbp - 24]
    call glVertex3f wrt ..plt

    ; +Y Top Face
    xorps xmm0, xmm0
    movss xmm1, [p_one]
    xorps xmm2, xmm2
    call glNormal3f wrt ..plt
    movss xmm0, [rbp - 16]
    movss xmm1, [rbp - 8]
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 8]
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 8]
    movss xmm2, [rbp - 24]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 16]
    movss xmm1, [rbp - 8]
    movss xmm2, [rbp - 24]
    call glVertex3f wrt ..plt

    ; -Y Bottom Face
    xorps xmm0, xmm0
    movss xmm1, [p_neg_one]
    xorps xmm2, xmm2
    call glNormal3f wrt ..plt
    movss xmm0, [rbp - 16]
    movss xmm1, [rbp - 20]
    movss xmm2, [rbp - 24]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 20]
    movss xmm2, [rbp - 24]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 20]
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 16]
    movss xmm1, [rbp - 20]
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt

    ; +X Right/Left Side Face
    movss xmm0, [p_one]
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    call glNormal3f wrt ..plt
    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 20]
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 20]
    movss xmm2, [rbp - 24]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 8]
    movss xmm2, [rbp - 24]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 8]
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt

    ; -X Side Face
    movss xmm0, [p_neg_one]
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    call glNormal3f wrt ..plt
    movss xmm0, [rbp - 16]
    movss xmm1, [rbp - 20]
    movss xmm2, [rbp - 24]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 16]
    movss xmm1, [rbp - 20]
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 16]
    movss xmm1, [rbp - 8]
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt
    movss xmm0, [rbp - 16]
    movss xmm1, [rbp - 8]
    movss xmm2, [rbp - 24]
    call glVertex3f wrt ..plt

    call glEnd wrt ..plt

    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void draw_cylinder_y(float r_bot [xmm0], float r_top [xmm1],
;                      float height [xmm2], int slices [edi])
; Draws lit cylinder/frustum along +Y from y=0 to y=height, with end caps.
; -----------------------------------------------------------------------------
draw_cylinder_y:
    push rbp
    mov  rbp, rsp
    sub  rsp, 64
    mov  [rbp - 40], rbx
    mov  [rbp - 48], r12

    movss [rbp - 4],  xmm0      ; r_bot
    movss [rbp - 8],  xmm1      ; r_top
    movss [rbp - 12], xmm2      ; height
    cmp   edi, 4
    jge   .sl_ok
    mov   edi, 8
.sl_ok:
    mov   r12d, edi             ; slices
    cvtsi2ss xmm3, r12d
    movss xmm4, [p_two_pi]
    divss xmm4, xmm3
    movss [rbp - 16], xmm4      ; d_theta

    ; Slope ny = (r_bot - r_top) / max(height, eps)
    subss xmm0, xmm1
    maxss xmm2, [p_eps]
    divss xmm0, xmm2
    movss [rbp - 20], xmm0      ; ny

    ; Side wall strip
    mov  edi, GL_TRIANGLE_STRIP
    call glBegin wrt ..plt

    xor  ebx, ebx
.side_loop:
    cmp  ebx, r12d
    jg   .side_done

    cvtsi2ss xmm0, ebx
    mulss xmm0, [rbp - 16]
    movss [rbp - 24], xmm0      ; theta
    call cosf wrt ..plt
    movss [rbp - 28], xmm0      ; c = cos(theta)
    movss xmm0, [rbp - 24]
    call sinf wrt ..plt
    movss [rbp - 32], xmm0      ; s = sin(theta)

    movss xmm0, [rbp - 28]
    movss xmm1, [rbp - 20]
    movss xmm2, [rbp - 32]
    call glNormal3f wrt ..plt

    ; Top ring vertex (y = height)
    movss xmm0, [rbp - 28]
    mulss xmm0, [rbp - 8]
    movss xmm1, [rbp - 12]
    movss xmm2, [rbp - 32]
    mulss xmm2, [rbp - 8]
    call glVertex3f wrt ..plt

    ; Bottom ring vertex (y = 0)
    movss xmm0, [rbp - 28]
    mulss xmm0, [rbp - 4]
    xorps xmm1, xmm1
    movss xmm2, [rbp - 32]
    mulss xmm2, [rbp - 4]
    call glVertex3f wrt ..plt

    inc  ebx
    jmp  .side_loop

.side_done:
    call glEnd wrt ..plt

    ; Top cap if r_top > eps
    movss xmm0, [rbp - 8]
    ucomiss xmm0, [p_eps]
    jbe   .check_bot_cap

    mov  edi, GL_TRIANGLE_FAN
    call glBegin wrt ..plt
    xorps xmm0, xmm0
    movss xmm1, [p_one]
    xorps xmm2, xmm2
    call glNormal3f wrt ..plt
    xorps xmm0, xmm0
    movss xmm1, [rbp - 12]
    xorps xmm2, xmm2
    call glVertex3f wrt ..plt

    xor  ebx, ebx
.top_loop:
    cmp  ebx, r12d
    jg   .top_done
    cvtsi2ss xmm0, ebx
    mulss xmm0, [rbp - 16]
    movss [rbp - 24], xmm0
    call cosf wrt ..plt
    movss [rbp - 28], xmm0
    movss xmm0, [rbp - 24]
    call sinf wrt ..plt
    movaps xmm2, xmm0
    mulss  xmm2, [rbp - 8]
    movss  xmm0, [rbp - 28]
    mulss  xmm0, [rbp - 8]
    movss  xmm1, [rbp - 12]
    call glVertex3f wrt ..plt
    inc  ebx
    jmp  .top_loop
.top_done:
    call glEnd wrt ..plt

.check_bot_cap:
    movss xmm0, [rbp - 4]
    ucomiss xmm0, [p_eps]
    jbe   .done

    mov  edi, GL_TRIANGLE_FAN
    call glBegin wrt ..plt
    xorps xmm0, xmm0
    movss xmm1, [p_neg_one]
    xorps xmm2, xmm2
    call glNormal3f wrt ..plt
    xorps xmm0, xmm0
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    call glVertex3f wrt ..plt

    xor  ebx, ebx
.bot_loop:
    cmp  ebx, r12d
    jg   .bot_done
    cvtsi2ss xmm0, ebx
    mulss xmm0, [rbp - 16]
    movss [rbp - 24], xmm0
    call cosf wrt ..plt
    movss [rbp - 28], xmm0
    movss xmm0, [rbp - 24]
    call sinf wrt ..plt
    movaps xmm2, xmm0
    mulss  xmm2, [rbp - 4]
    movss  xmm0, [rbp - 28]
    mulss  xmm0, [rbp - 4]
    xorps  xmm1, xmm1
    call glVertex3f wrt ..plt
    inc  ebx
    jmp  .bot_loop
.bot_done:
    call glEnd wrt ..plt

.done:
    mov  rbx, [rbp - 40]
    mov  r12, [rbp - 48]
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void draw_cone_y(float radius [xmm0], float height [xmm1], int slices [edi])
; -----------------------------------------------------------------------------
draw_cone_y:
    push rbp
    mov  rbp, rsp
    movaps xmm2, xmm1
    xorps  xmm1, xmm1
    call draw_cylinder_y
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void draw_sphere(float radius [xmm0], int slices [edi], int stacks [esi])
; -----------------------------------------------------------------------------
draw_sphere:
    push rbp
    mov  rbp, rsp
    sub  rsp, 96
    mov  [rbp - 64], rbx
    mov  [rbp - 72], r12
    mov  [rbp - 80], r13
    mov  [rbp - 88], r14

    movss [rbp - 4], xmm0       ; radius
    cmp  edi, 5
    jge  .sl_ok
    mov  edi, 10
.sl_ok:
    cmp  esi, 4
    jge  .st_ok
    mov  esi, 8
.st_ok:
    mov  r12d, edi              ; slices
    mov  r13d, esi              ; stacks

    cvtsi2ss xmm1, r12d
    movss xmm2, [p_two_pi]
    divss xmm2, xmm1
    movss [rbp - 8], xmm2       ; d_phi = 2*PI / slices

    cvtsi2ss xmm1, r13d
    movss xmm2, [p_pi]
    divss xmm2, xmm1
    movss [rbp - 12], xmm2      ; d_theta = PI / stacks

    xor  ebx, ebx               ; stack index i = 0 .. stacks-1
.stack_loop:
    cmp  ebx, r13d
    jge  .sphere_done

    ; lat0 = PI*0.5 - i * d_theta, lat1 = PI*0.5 - (i+1) * d_theta
    cvtsi2ss xmm1, ebx
    mulss xmm1, [rbp - 12]
    movss xmm0, [p_pi]
    mulss xmm0, [p_half]
    subss xmm0, xmm1
    movss [rbp - 16], xmm0      ; lat0
    subss xmm0, [rbp - 12]
    movss [rbp - 20], xmm0      ; lat1

    movss xmm0, [rbp - 16]
    call sinf wrt ..plt
    movss [rbp - 24], xmm0      ; y0 = sin(lat0)
    movss xmm0, [rbp - 16]
    call cosf wrt ..plt
    movss [rbp - 28], xmm0      ; r0 = cos(lat0)

    movss xmm0, [rbp - 20]
    call sinf wrt ..plt
    movss [rbp - 32], xmm0      ; y1 = sin(lat1)
    movss xmm0, [rbp - 20]
    call cosf wrt ..plt
    movss [rbp - 36], xmm0      ; r1 = cos(lat1)

    mov  edi, GL_TRIANGLE_STRIP
    call glBegin wrt ..plt

    xor  r14d, r14d             ; slice j = 0 .. slices
.slice_loop:
    cmp  r14d, r12d
    jg   .slice_done

    cvtsi2ss xmm0, r14d
    mulss xmm0, [rbp - 8]
    movss [rbp - 40], xmm0      ; phi
    call cosf wrt ..plt
    movss [rbp - 44], xmm0      ; cp = cos(phi)
    movss xmm0, [rbp - 40]
    call sinf wrt ..plt
    movss [rbp - 48], xmm0      ; sp = sin(phi)

    ; Ring 0 vertex
    movss xmm0, [rbp - 44]
    mulss xmm0, [rbp - 28]      ; nx0
    movss xmm1, [rbp - 24]      ; ny0
    movss xmm2, [rbp - 48]
    mulss xmm2, [rbp - 28]      ; nz0
    movss [rbp - 52], xmm0
    movss [rbp - 56], xmm2
    call glNormal3f wrt ..plt

    movss xmm0, [rbp - 52]
    mulss xmm0, [rbp - 4]
    movss xmm1, [rbp - 24]
    mulss xmm1, [rbp - 4]
    movss xmm2, [rbp - 56]
    mulss xmm2, [rbp - 4]
    call glVertex3f wrt ..plt

    ; Ring 1 vertex
    movss xmm0, [rbp - 44]
    mulss xmm0, [rbp - 36]      ; nx1
    movss xmm1, [rbp - 32]      ; ny1
    movss xmm2, [rbp - 48]
    mulss xmm2, [rbp - 36]      ; nz1
    movss [rbp - 52], xmm0
    movss [rbp - 56], xmm2
    call glNormal3f wrt ..plt

    movss xmm0, [rbp - 52]
    mulss xmm0, [rbp - 4]
    movss xmm1, [rbp - 32]
    mulss xmm1, [rbp - 4]
    movss xmm2, [rbp - 56]
    mulss xmm2, [rbp - 4]
    call glVertex3f wrt ..plt

    inc  r14d
    jmp  .slice_loop

.slice_done:
    call glEnd wrt ..plt
    inc  ebx
    jmp  .stack_loop

.sphere_done:
    mov  rbx, [rbp - 64]
    mov  r12, [rbp - 72]
    mov  r13, [rbp - 80]
    mov  r14, [rbp - 88]
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void draw_ellipsoid(float rx [xmm0], float ry [xmm1], float rz [xmm2],
;                     int slices [edi], int stacks [esi])
; -----------------------------------------------------------------------------
draw_ellipsoid:
    push rbp
    mov  rbp, rsp
    sub  rsp, 32

    movss [rbp - 4],  xmm0
    movss [rbp - 8],  xmm1
    movss [rbp - 12], xmm2
    mov   [rbp - 16], edi
    mov   [rbp - 20], esi

    call glPushMatrix wrt ..plt
    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 8]
    movss xmm2, [rbp - 12]
    call glScalef wrt ..plt

    movss xmm0, [p_one]
    mov   edi, [rbp - 16]
    mov   esi, [rbp - 20]
    call draw_sphere

    call glPopMatrix wrt ..plt

    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void draw_limb_segment(float x1 [xmm0], float y1 [xmm1], float z1 [xmm2],
;                        float x2 [xmm3], float y2 [xmm4], float z2 [xmm5],
;                        float r1 [xmm6], float r2 [xmm7])
; Connects any two 3D points P1 -> P2 with a shaded 3D tapered cylinder!
; -----------------------------------------------------------------------------
draw_limb_segment:
    push rbp
    mov  rbp, rsp
    sub  rsp, 64

    movss [rbp - 4],  xmm0      ; x1
    movss [rbp - 8],  xmm1      ; y1
    movss [rbp - 12], xmm2      ; z1
    movss [rbp - 28], xmm6      ; r1
    movss [rbp - 32], xmm7      ; r2

    subss xmm3, xmm0            ; dx
    subss xmm4, xmm1            ; dy
    subss xmm5, xmm2            ; dz

    movaps xmm0, xmm3
    mulss  xmm0, xmm0
    movaps xmm1, xmm4
    mulss  xmm1, xmm1
    addss  xmm0, xmm1
    movaps xmm1, xmm5
    mulss  xmm1, xmm1
    addss  xmm0, xmm1
    sqrtss xmm0, xmm0           ; len
    ucomiss xmm0, [p_eps]
    jbe   .skip

    movss [rbp - 16], xmm0      ; len
    divss xmm3, xmm0            ; ux
    divss xmm4, xmm0            ; uy
    divss xmm5, xmm0            ; uz
    movss [rbp - 20], xmm3      ; ux
    movss [rbp - 24], xmm4      ; uy
    movss [rbp - 36], xmm5      ; uz

    call glPushMatrix wrt ..plt

    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 8]
    movss xmm2, [rbp - 12]
    call glTranslatef wrt ..plt

    ; Axis = (0,1,0) x U = (uz, 0, -ux), axis_len = sqrt(uz^2 + ux^2)
    movss xmm0, [rbp - 36]
    mulss xmm0, xmm0
    movss xmm1, [rbp - 20]
    mulss xmm1, xmm1
    addss xmm0, xmm1
    sqrtss xmm0, xmm0           ; s = axis_len
    movss [rbp - 40], xmm0

    ucomiss xmm0, [p_eps]
    jbe   .collinear

    ; angle_deg = atan2(s, uy) * RAD2DEG
    movss xmm1, [rbp - 24]
    call atan2f wrt ..plt
    mulss xmm0, [p_rad2deg]     ; angle_deg

    movss xmm4, [rbp - 40]      ; s
    movss xmm1, [rbp - 36]
    divss xmm1, xmm4            ; ax = uz / s
    xorps xmm2, xmm2            ; ay = 0
    movss xmm3, [p_zero]
    subss xmm3, [rbp - 20]
    divss xmm3, xmm4            ; az = -ux / s
    call glRotatef wrt ..plt
    jmp  .draw_tube

.collinear:
    movss xmm0, [rbp - 24]
    ucomiss xmm0, [p_zero]
    jae   .draw_tube
    movss xmm0, [p_180]
    movss xmm1, [p_one]
    xorps xmm2, xmm2
    xorps xmm3, xmm3
    call glRotatef wrt ..plt

.draw_tube:
    movss xmm0, [rbp - 28]      ; r1
    movss xmm1, [rbp - 32]      ; r2
    movss xmm2, [rbp - 16]      ; len
    mov   edi, 10
    call draw_cylinder_y

    call glPopMatrix wrt ..plt
.skip:
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void draw_torus_wheel(float major_r [xmm0], float tube_r [xmm1],
;                       int major_seg [edi], int minor_seg [esi])
; Draws a 3D lit torus in the XY plane (axis along Z, so wheel in YZ uses rotY 90)
; -----------------------------------------------------------------------------
draw_torus_wheel:
    push rbp
    mov  rbp, rsp
    sub  rsp, 96
    mov  [rbp - 64], rbx
    mov  [rbp - 72], r12
    mov  [rbp - 80], r13
    mov  [rbp - 88], r14

    movss [rbp - 4], xmm0       ; R
    movss [rbp - 8], xmm1       ; r
    mov   r12d, edi             ; major_seg
    mov   r13d, esi             ; minor_seg

    cvtsi2ss xmm2, r12d
    movss xmm3, [p_two_pi]
    divss xmm3, xmm2
    movss [rbp - 12], xmm3      ; d_u

    cvtsi2ss xmm2, r13d
    movss xmm3, [p_two_pi]
    divss xmm3, xmm2
    movss [rbp - 16], xmm3      ; d_v

    xor  ebx, ebx               ; i = 0 .. major_seg-1
.maj_loop:
    cmp  ebx, r12d
    jge  .torus_done

    cvtsi2ss xmm0, ebx
    mulss xmm0, [rbp - 12]
    movss [rbp - 20], xmm0      ; u0
    addss xmm0, [rbp - 12]
    movss [rbp - 24], xmm0      ; u1

    movss xmm0, [rbp - 20]
    call cosf wrt ..plt
    movss [rbp - 28], xmm0      ; cu0
    movss xmm0, [rbp - 20]
    call sinf wrt ..plt
    movss [rbp - 32], xmm0      ; su0

    movss xmm0, [rbp - 24]
    call cosf wrt ..plt
    movss [rbp - 36], xmm0      ; cu1
    movss xmm0, [rbp - 24]
    call sinf wrt ..plt
    movss [rbp - 40], xmm0      ; su1

    mov  edi, GL_TRIANGLE_STRIP
    call glBegin wrt ..plt

    xor  r14d, r14d
.min_loop:
    cmp  r14d, r13d
    jg   .min_done

    cvtsi2ss xmm0, r14d
    mulss xmm0, [rbp - 16]
    movss [rbp - 44], xmm0      ; v
    call cosf wrt ..plt
    movss [rbp - 48], xmm0      ; cv
    movss xmm0, [rbp - 44]
    call sinf wrt ..plt
    movss [rbp - 52], xmm0      ; sv

    ; Vertex on ring u0
    movss xmm0, [rbp - 28]
    mulss xmm0, [rbp - 48]      ; nx = cu0 * cv
    movss xmm1, [rbp - 32]
    mulss xmm1, [rbp - 48]      ; ny = su0 * cv
    movss xmm2, [rbp - 52]      ; nz = sv
    call glNormal3f wrt ..plt

    movss xmm3, [rbp - 48]
    mulss xmm3, [rbp - 8]
    addss xmm3, [rbp - 4]       ; R + r*cv
    movaps xmm0, xmm3
    mulss  xmm0, [rbp - 28]
    movaps xmm1, xmm3
    mulss  xmm1, [rbp - 32]
    movss  xmm2, [rbp - 52]
    mulss  xmm2, [rbp - 8]
    call glVertex3f wrt ..plt

    ; Vertex on ring u1
    movss xmm0, [rbp - 36]
    mulss xmm0, [rbp - 48]
    movss xmm1, [rbp - 40]
    mulss xmm1, [rbp - 48]
    movss xmm2, [rbp - 52]
    call glNormal3f wrt ..plt

    movss xmm3, [rbp - 48]
    mulss xmm3, [rbp - 8]
    addss xmm3, [rbp - 4]
    movaps xmm0, xmm3
    mulss  xmm0, [rbp - 36]
    movaps xmm1, xmm3
    mulss  xmm1, [rbp - 40]
    movss  xmm2, [rbp - 52]
    mulss  xmm2, [rbp - 8]
    call glVertex3f wrt ..plt

    inc  r14d
    jmp  .min_loop

.min_done:
    call glEnd wrt ..plt
    inc  ebx
    jmp  .maj_loop

.torus_done:
    mov  rbx, [rbp - 64]
    mov  r12, [rbp - 72]
    mov  r13, [rbp - 80]
    mov  r14, [rbp - 88]
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void draw_ring_3d(float major_r [xmm0], float tube_r [xmm1])
; Convenience wrapper for sky wind-rings & sonic waves
; -----------------------------------------------------------------------------
draw_ring_3d:
    push rbp
    mov  rbp, rsp
    mov  edi, 20
    mov  esi, 8
    call draw_torus_wheel
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void draw_shadow_disc(float x [xmm0], float y [xmm1], float z [xmm2],
;                       float rx [xmm3], float rz [xmm4], float alpha [xmm5])
; Soft ground blob shadow on XZ plane at y + 0.035
; -----------------------------------------------------------------------------
draw_shadow_disc:
    push rbp
    mov  rbp, rsp
    sub  rsp, 48
    mov  [rbp - 40], rbx

    addss xmm1, [p_sh_lift]
    movss [rbp - 4],  xmm0      ; x
    movss [rbp - 8],  xmm1      ; y
    movss [rbp - 12], xmm2      ; z
    movss [rbp - 16], xmm3      ; rx
    movss [rbp - 20], xmm4      ; rz
    movss [rbp - 24], xmm5      ; alpha

    mov  edi, GL_LIGHTING
    call glDisable wrt ..plt
    mov  edi, GL_BLEND
    call glEnable wrt ..plt

    mov  edi, GL_TRIANGLE_FAN
    call glBegin wrt ..plt

    ; Center dark core
    xorps xmm0, xmm0
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    movss xmm3, [rbp - 24]
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 8]
    movss xmm2, [rbp - 12]
    call glVertex3f wrt ..plt

    ; Outer faded rim (16 segments)
    xorps xmm0, xmm0
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    xorps xmm3, xmm3
    call glColor4f wrt ..plt

    xor  ebx, ebx
.sh_loop:
    cmp  ebx, 16
    jg   .sh_done
    cvtsi2ss xmm0, ebx
    mov   eax, 16
    cvtsi2ss xmm1, eax
    divss xmm0, xmm1
    mulss xmm0, [p_two_pi]
    movss [rbp - 28], xmm0
    call cosf wrt ..plt
    movss [rbp - 32], xmm0
    movss xmm0, [rbp - 28]
    call sinf wrt ..plt
    mulss xmm0, [rbp - 20]
    addss xmm0, [rbp - 12]      ; z + sin*rz
    movaps xmm2, xmm0
    movss xmm0, [rbp - 32]
    mulss xmm0, [rbp - 16]
    addss xmm0, [rbp - 4]       ; x + cos*rx
    movss xmm1, [rbp - 8]
    call glVertex3f wrt ..plt
    inc  ebx
    jmp  .sh_loop

.sh_done:
    call glEnd wrt ..plt

    mov  edi, GL_BLEND
    call glDisable wrt ..plt
    mov  edi, GL_LIGHTING
    call glEnable wrt ..plt

    mov  rbx, [rbp - 40]
    mov  rsp, rbp
    pop  rbp
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
