; =============================================================================
; hud.asm - Crisp 5x7 Pixel-Quad Font Renderer & Arcade 2D Dashboard Overlay
; Features:
;   - Self-contained 5x7 ASCII font (32..95, 8 bytes/glyph) with drop-shadows
;   - Score, Combo Multiplier, Express Shift Timer / Zen Mode indicator
;   - Live Rotating 2D Delivery Compass Arrow + Distance to Nearest Hungry Seal!
;   - Visual 8-Slot Throat Pouch Fish Meter + Puffer-Jet Turbo Indicator
;   - Speedometer (KM/H), Wing-Glide Stamina Bar, Action Callout Banners,
;     Controls Quick-Guide Card [F1], and Shift Complete Rank Summary!
; =============================================================================
default rel
%define IN_HUD

%include "constants.inc"
%include "state.inc"

extern sinf
extern cosf
extern atan2f
extern glMatrixMode
extern glPushMatrix
extern glPopMatrix
extern glLoadIdentity
extern glOrtho
extern glEnable
extern glDisable
extern glBegin
extern glEnd
extern glVertex2f
extern glColor3f
extern glColor4f
extern glTranslatef
extern glRotatef

section .data
    align 16
    h_zero          dd 0.0
    h_one           dd 1.0
    h_neg_one       dd -1.0
    h_half          dd 0.5
    h_two           dd 2.0
    h_rad2deg       dd 57.2957795
    h_kmh_scale     dd 3.6

    ; Strings
    str_title       db "PELICAN PEDAL EXPRESS 3D", 0
    str_score       db "SCORE:", 0
    str_best        db "BEST:", 0
    str_combo       db "COMBO X", 0
    str_seals       db "SEALS FED:", 0
    str_time        db "SHIFT TIME:", 0
    str_sec         db "S", 0
    str_zen         db "ZEN FREE-RIDE [M]", 0
    str_vip_seal    db "HUNGRY SEAL:", 0
    str_meter_m     db "M", 0
    str_pouch       db "THROAT POUCH:", 0
    str_slash8      db "/8", 0
    str_puf_act     db "PUFFER JET ACTIVE!!", 0
    str_puf_rdy     db "PUFFER READY! PRESS [L]", 0
    str_puf_wait    db "SCOOP PUFFER FOR TURBO", 0
    str_speed       db "SPEED:", 0
    str_kmh         db "KM/H", 0
    str_wings       db "WING GLIDE STAMINA", 0
    str_cam_0       db "CAM [C]: CHASE 3D", 0
    str_cam_1       db "CAM [C]: SIDE ACTION", 0
    str_cam_2       db "CAM [C]: BEAK COCKPIT!", 0
    str_f1_hint     db "[F1] HIDE HELP  [TAB] AI DEMO", 0
    str_f1_show     db "[F1] SHOW CONTROLS  [B] HONK!", 0
    str_auto_on     db "AI PELICAN AUTOPILOT [TAB]", 0

    ; Controls Help Lines
    str_h1          db "WASD/ARROWS : PEDAL + LEAN STEER", 0
    str_h2          db "SPACE       : HOP / HOLD WING-GLIDE", 0
    str_h3          db "J / SHIFT   : OPEN GIANT BEAK SCOOP", 0
    str_h4          db "K / F / ENT : SPIT FISH TO SEALS!", 0
    str_h5          db "L / CTRL    : PUFFER TURBO + WATER!", 0
    str_h6          db "B           : RING BELL + HONK GULLS", 0
    str_h7          db "Q / E       : 360 AIR TAILWHIP", 0
    str_h8          db "C: CAM   M: ZEN   R: RESTART", 0

    ; Action Callout Banners
    str_b_scoop     db "FISH SCOOPED INTO POUCH!", 0
    str_b_gold      db "GOLDEN FLYING FISH! +120", 0
    str_b_puffer    db "PUFFERFISH TURBO JET!!", 0
    str_b_deliv     db "SEAL DELIVERY! +3.5S", 0
    str_b_sky       db "SKY AIR-MAIL DELIVERY! BONUS!", 0
    str_b_order     db "SEAL ORDER COMPLETE! +500 +9S!", 0
    str_b_ring      db "SKY WIND-RING UPDRAFT!", 0
    str_b_whip      db "360 PELICAN TAILWHIP! +200", 0
    str_b_crab      db "CRAB BONKED! +200", 0
    str_b_honk      db "BELL HONK! SEAGULL DROPPED GOLD!", 0
    str_b_full      db "POUCH FULL (8/8)! SPIT WITH [K]!", 0
    str_b_hydro     db "TURBO WATER HYDROPLANING!!", 0

    ; Shift Complete Overlay
    str_go_title    db "EXPRESS SHIFT COMPLETE!", 0
    str_go_rank_s   db "RANK S : LEGENDARY PELICAN COURIER!", 0
    str_go_rank_a   db "RANK A : ACE COASTAL CYCLIST!", 0
    str_go_rank_b   db "RANK B : HAPPY HARBOR PELICAN!", 0
    str_go_rank_c   db "RANK C : ROOKIE BEAK RIDER!", 0
    str_go_retry    db "PRESS [SPACE] OR [R] FOR NEW SHIFT!", 0

    ; -------------------------------------------------------------------------
    ; 5x7 Bitmap Font Table: ASCII 32 (' ') to 95 ('_'), 8 bytes per glyph
    ; Each row byte uses bits 4..0 (0x10 = left col, 0x01 = right col)
    ; -------------------------------------------------------------------------
    align 16
    font_5x7:
        db 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0 ; 32 ' '
        db 0x04,0x04,0x04,0x04,0x04,0x00,0x04,0 ; 33 '!'
        db 0x0A,0x0A,0x00,0x00,0x00,0x00,0x00,0 ; 34 '"'
        db 0x0A,0x1F,0x0A,0x0A,0x1F,0x0A,0x00,0 ; 35 '#'
        db 0x04,0x0F,0x14,0x0E,0x05,0x1E,0x04,0 ; 36 '$'
        db 0x18,0x19,0x02,0x04,0x08,0x13,0x03,0 ; 37 '%'
        db 0x0C,0x12,0x14,0x08,0x15,0x12,0x0D,0 ; 38 '&'
        db 0x04,0x04,0x00,0x00,0x00,0x00,0x00,0 ; 39 '''
        db 0x02,0x04,0x08,0x08,0x08,0x04,0x02,0 ; 40 '('
        db 0x08,0x04,0x02,0x02,0x02,0x04,0x08,0 ; 41 ')'
        db 0x00,0x04,0x15,0x0E,0x15,0x04,0x00,0 ; 42 '*'
        db 0x00,0x04,0x04,0x1F,0x04,0x04,0x00,0 ; 43 '+'
        db 0x00,0x00,0x00,0x00,0x04,0x04,0x08,0 ; 44 ','
        db 0x00,0x00,0x00,0x1F,0x00,0x00,0x00,0 ; 45 '-'
        db 0x00,0x00,0x00,0x00,0x00,0x0C,0x0C,0 ; 46 '.'
        db 0x01,0x02,0x02,0x04,0x08,0x08,0x10,0 ; 47 '/'
        db 0x0E,0x11,0x13,0x15,0x19,0x11,0x0E,0 ; 48 '0'
        db 0x04,0x0C,0x04,0x04,0x04,0x04,0x0E,0 ; 49 '1'
        db 0x0E,0x11,0x01,0x06,0x08,0x10,0x1F,0 ; 50 '2'
        db 0x1F,0x02,0x04,0x06,0x01,0x11,0x0E,0 ; 51 '3'
        db 0x02,0x06,0x0A,0x12,0x1F,0x02,0x02,0 ; 52 '4'
        db 0x1F,0x10,0x1E,0x01,0x01,0x11,0x0E,0 ; 53 '5'
        db 0x06,0x08,0x10,0x1E,0x11,0x11,0x0E,0 ; 54 '6'
        db 0x1F,0x01,0x02,0x04,0x08,0x08,0x08,0 ; 55 '7'
        db 0x0E,0x11,0x11,0x0E,0x11,0x11,0x0E,0 ; 56 '8'
        db 0x0E,0x11,0x11,0x0F,0x01,0x02,0x0C,0 ; 57 '9'
        db 0x00,0x0C,0x0C,0x00,0x0C,0x0C,0x00,0 ; 58 ':'
        db 0x00,0x0C,0x0C,0x00,0x0C,0x04,0x08,0 ; 59 ';'
        db 0x02,0x04,0x08,0x10,0x08,0x04,0x02,0 ; 60 '<'
        db 0x00,0x00,0x1F,0x00,0x1F,0x00,0x00,0 ; 61 '='
        db 0x08,0x04,0x02,0x01,0x02,0x04,0x08,0 ; 62 '>'
        db 0x0E,0x11,0x01,0x02,0x04,0x00,0x04,0 ; 63 '?'
        db 0x0E,0x11,0x17,0x15,0x17,0x10,0x0E,0 ; 64 '@'
        db 0x0E,0x11,0x11,0x1F,0x11,0x11,0x11,0 ; 65 'A'
        db 0x1E,0x11,0x11,0x1E,0x11,0x11,0x1E,0 ; 66 'B'
        db 0x0E,0x11,0x10,0x10,0x10,0x11,0x0E,0 ; 67 'C'
        db 0x1E,0x11,0x11,0x11,0x11,0x11,0x1E,0 ; 68 'D'
        db 0x1F,0x10,0x10,0x1E,0x10,0x10,0x1F,0 ; 69 'E'
        db 0x1F,0x10,0x10,0x1E,0x10,0x10,0x10,0 ; 70 'F'
        db 0x0E,0x11,0x10,0x17,0x11,0x11,0x0F,0 ; 71 'G'
        db 0x11,0x11,0x11,0x1F,0x11,0x11,0x11,0 ; 72 'H'
        db 0x0E,0x04,0x04,0x04,0x04,0x04,0x0E,0 ; 73 'I'
        db 0x07,0x02,0x02,0x02,0x02,0x12,0x0C,0 ; 74 'J'
        db 0x11,0x12,0x14,0x18,0x14,0x12,0x11,0 ; 75 'K'
        db 0x10,0x10,0x10,0x10,0x10,0x10,0x1F,0 ; 76 'L'
        db 0x11,0x1B,0x15,0x15,0x11,0x11,0x11,0 ; 77 'M'
        db 0x11,0x19,0x15,0x13,0x11,0x11,0x11,0 ; 78 'N'
        db 0x0E,0x11,0x11,0x11,0x11,0x11,0x0E,0 ; 79 'O'
        db 0x1E,0x11,0x11,0x1E,0x10,0x10,0x10,0 ; 80 'P'
        db 0x0E,0x11,0x11,0x11,0x15,0x12,0x0D,0 ; 81 'Q'
        db 0x1E,0x11,0x11,0x1E,0x14,0x12,0x11,0 ; 82 'R'
        db 0x0F,0x10,0x10,0x0E,0x01,0x01,0x1E,0 ; 83 'S'
        db 0x1F,0x04,0x04,0x04,0x04,0x04,0x04,0 ; 84 'T'
        db 0x11,0x11,0x11,0x11,0x11,0x11,0x0E,0 ; 85 'U'
        db 0x11,0x11,0x11,0x11,0x11,0x0A,0x04,0 ; 86 'V'
        db 0x11,0x11,0x11,0x15,0x15,0x1B,0x11,0 ; 87 'W'
        db 0x11,0x11,0x0A,0x04,0x0A,0x11,0x11,0 ; 88 'X'
        db 0x11,0x11,0x0A,0x04,0x04,0x04,0x04,0 ; 89 'Y'
        db 0x1F,0x01,0x02,0x04,0x08,0x10,0x1F,0 ; 90 'Z'
        db 0x0E,0x08,0x08,0x08,0x08,0x08,0x0E,0 ; 91 '['
        db 0x10,0x08,0x08,0x04,0x02,0x02,0x01,0 ; 92 '\'
        db 0x0E,0x02,0x02,0x02,0x02,0x02,0x0E,0 ; 93 ']'
        db 0x04,0x0A,0x11,0x00,0x00,0x00,0x00,0 ; 94 '^'
        db 0x00,0x00,0x00,0x00,0x00,0x00,0x1F,0 ; 95 '_'

section .text
    global render_hud_2d

; -----------------------------------------------------------------------------
; Helper: draw_rect_2d(float x [xmm0], float y [xmm1], float w [xmm2], float h [xmm3])
; -----------------------------------------------------------------------------
draw_rect_2d:
    push rbp
    mov  rbp, rsp
    sub  rsp, 32

    movss [rbp - 4],  xmm0      ; x0
    movss [rbp - 8],  xmm1      ; y0
    addss xmm2, xmm0
    movss [rbp - 12], xmm2      ; x1
    addss xmm3, xmm1
    movss [rbp - 16], xmm3      ; y1

    mov  edi, GL_QUADS
    call glBegin wrt ..plt
    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 8]
    call glVertex2f wrt ..plt
    movss xmm0, [rbp - 12]
    movss xmm1, [rbp - 8]
    call glVertex2f wrt ..plt
    movss xmm0, [rbp - 12]
    movss xmm1, [rbp - 16]
    call glVertex2f wrt ..plt
    movss xmm0, [rbp - 4]
    movss xmm1, [rbp - 16]
    call glVertex2f wrt ..plt
    call glEnd wrt ..plt

    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; Helper: draw_text_raw(const char *s [rdi], float x [xmm0], float y [xmm1], float scale [xmm2])
; Emits all lit pixel quads in a single GL_QUADS batch! Returns end_x in xmm0.
; -----------------------------------------------------------------------------
draw_text_raw:
    push rbp
    mov  rbp, rsp
    sub  rsp, 64
    mov  [rbp - 32], rbx
    mov  [rbp - 40], r12
    mov  [rbp - 48], r13
    mov  [rbp - 56], r14

    mov   rbx, rdi              ; str ptr
    movss [rbp - 4],  xmm0      ; cur_x
    movss [rbp - 8],  xmm1      ; base_y
    movss [rbp - 12], xmm2      ; scale

    mov  edi, GL_QUADS
    call glBegin wrt ..plt

.ch_loop:
    movzx eax, byte [rbx]
    test  al, al
    jz    .str_done

    cmp  al, 'a'
    jb   .chk_range
    cmp  al, 'z'
    ja   .chk_range
    sub  al, 32                 ; uppercase
.chk_range:
    cmp  al, 32
    jb   .advance_ch
    cmp  al, 95
    ja   .advance_ch

    sub  eax, 32
    shl  eax, 3
    lea  r12, [font_5x7]
    add  r12, rax               ; glyph row ptr

    xor  r13d, r13d             ; row = 0 .. 6
.row_loop:
    cmp  r13d, 7
    jge  .advance_ch
    movzx eax, byte [r12 + r13]
    test  al, al
    jz    .next_row
    mov   [rbp - 16], eax

    xor  r14d, r14d             ; col = 0 .. 4
.col_loop:
    cmp  r14d, 5
    jge  .next_row

    mov  eax, [rbp - 16]
    mov  ecx, 4
    sub  ecx, r14d
    bt   eax, ecx
    jnc  .next_col

    ; Pixel quad at (cur_x + col*scale, base_y + row*scale, scale, scale)
    cvtsi2ss xmm0, r14d
    mulss xmm0, [rbp - 12]
    addss xmm0, [rbp - 4]
    movss [rbp - 20], xmm0      ; px0
    addss xmm0, [rbp - 12]
    movss [rbp - 24], xmm0      ; px1

    cvtsi2ss xmm1, r13d
    mulss xmm1, [rbp - 12]
    addss xmm1, [rbp - 8]
    movss [rbp - 28], xmm1      ; py0

    movss xmm0, [rbp - 20]
    call glVertex2f wrt ..plt

    movss xmm0, [rbp - 24]
    movss xmm1, [rbp - 28]
    call glVertex2f wrt ..plt

    movss xmm0, [rbp - 24]
    movss xmm1, [rbp - 28]
    addss xmm1, [rbp - 12]
    call glVertex2f wrt ..plt

    movss xmm0, [rbp - 20]
    movss xmm1, [rbp - 28]
    addss xmm1, [rbp - 12]
    call glVertex2f wrt ..plt

.next_col:
    inc  r14d
    jmp  .col_loop

.next_row:
    inc  r13d
    jmp  .row_loop

.advance_ch:
    ; Advance cur_x by 6 * scale
    mov   eax, __float32__(6.0)
    movd  xmm0, eax
    mulss xmm0, [rbp - 12]
    addss xmm0, [rbp - 4]
    movss [rbp - 4], xmm0

    inc  rbx
    jmp  .ch_loop

.str_done:
    call glEnd wrt ..plt

    movss xmm0, [rbp - 4]
    mov  rbx, [rbp - 32]
    mov  r12, [rbp - 40]
    mov  r13, [rbp - 48]
    mov  r14, [rbp - 56]
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; Helper: draw_text_shadow(const char *s [rdi], float x [xmm0], float y [xmm1],
;                          float scale [xmm2], float r [xmm3], float g [xmm4], float b [xmm5])
; Draws crisp dark drop-shadow at (+2,+2) then colored foreground text!
; Returns end_x in xmm0.
; -----------------------------------------------------------------------------
draw_text_shadow:
    push rbp
    mov  rbp, rsp
    sub  rsp, 48

    mov   [rbp - 8],  rdi
    movss [rbp - 12], xmm0
    movss [rbp - 16], xmm1
    movss [rbp - 20], xmm2
    movss [rbp - 24], xmm3
    movss [rbp - 28], xmm4
    movss [rbp - 32], xmm5

    ; Shadow pass
    xorps xmm0, xmm0
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    mov   eax, __float32__(0.78)
    movd  xmm3, eax
    call glColor4f wrt ..plt

    mov   rdi, [rbp - 8]
    movss xmm0, [rbp - 12]
    addss xmm0, [h_two]
    movss xmm1, [rbp - 16]
    addss xmm1, [h_two]
    movss xmm2, [rbp - 20]
    call draw_text_raw

    ; Foreground pass
    movss xmm0, [rbp - 24]
    movss xmm1, [rbp - 28]
    movss xmm2, [rbp - 32]
    call glColor3f wrt ..plt

    mov   rdi, [rbp - 8]
    movss xmm0, [rbp - 12]
    movss xmm1, [rbp - 16]
    movss xmm2, [rbp - 20]
    call draw_text_raw

    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; Helper: draw_int_shadow(int val [edi], float x [xmm0], float y [xmm1],
;                         float scale [xmm2], float r [xmm3], float g [xmm4], float b [xmm5])
; Converts non-negative integer to decimal string on stack and draws with shadow.
; -----------------------------------------------------------------------------
draw_int_shadow:
    push rbp
    mov  rbp, rsp
    sub  rsp, 32

    mov  eax, edi
    test eax, eax
    jns  .pos_ok
    xor  eax, eax
.pos_ok:
    lea  rcx, [rbp - 2]
    mov  byte [rcx], 0
    mov  r8d, 10
.dig_loop:
    dec  rcx
    xor  edx, edx
    div  r8d
    add  dl, '0'
    mov  [rcx], dl
    test eax, eax
    jnz  .dig_loop

    mov  rdi, rcx
    call draw_text_shadow

    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; void render_hud_2d(void)
; Switches to 2D top-left pixel ortho projection and draws full arcade HUD!
; -----------------------------------------------------------------------------
render_hud_2d:
    push rbp
    mov  rbp, rsp
    sub  rsp, 80
    mov  [rbp - 64], rbx
    mov  [rbp - 72], r12

    mov  edi, GL_LIGHTING
    call glDisable wrt ..plt
    mov  edi, GL_DEPTH_TEST
    call glDisable wrt ..plt
    mov  edi, GL_FOG
    call glDisable wrt ..plt
    mov  edi, GL_BLEND
    call glEnable wrt ..plt

    ; Setup 2D Orthographic Projection: (0, win_width, win_height, 0, -1, 1)
    mov  edi, GL_PROJECTION
    call glMatrixMode wrt ..plt
    call glPushMatrix wrt ..plt
    call glLoadIdentity wrt ..plt

    xorps    xmm0, xmm0
    cvtsi2sd xmm1, [win_width]
    cvtsi2sd xmm2, [win_height]
    xorps    xmm3, xmm3
    mov      eax, __float32__(-1.0)
    movd     xmm4, eax
    cvtss2sd xmm4, xmm4
    mov      eax, __float32__(1.0)
    movd     xmm5, eax
    cvtss2sd xmm5, xmm5
    call glOrtho wrt ..plt

    mov  edi, GL_MODELVIEW
    call glMatrixMode wrt ..plt
    call glPushMatrix wrt ..plt
    call glLoadIdentity wrt ..plt

    cvtsi2ss xmm0, [win_width]
    movss [rbp - 4], xmm0       ; W
    cvtsi2ss xmm0, [win_height]
    movss [rbp - 8], xmm0       ; H

    ; =========================================================================
    ; 1. TOP-LEFT PANEL: GAME TITLE, SCORE, COMBO & SEALS FED
    ; =========================================================================
    mov  eax, __float32__(0.05)
    movd xmm0, eax
    mov  eax, __float32__(0.11)
    movd xmm1, eax
    mov  eax, __float32__(0.20)
    movd xmm2, eax
    mov  eax, __float32__(0.72)
    movd xmm3, eax
    call glColor4f wrt ..plt

    mov  eax, __float32__(16.0)
    movd xmm0, eax
    mov  eax, __float32__(14.0)
    movd xmm1, eax
    mov  eax, __float32__(336.0)
    movd xmm2, eax
    mov  eax, __float32__(108.0)
    movd xmm3, eax
    call draw_rect_2d

    ; Title header
    lea  rdi, [str_title]
    mov  eax, __float32__(28.0)
    movd xmm0, eax
    mov  eax, __float32__(24.0)
    movd xmm1, eax
    mov  eax, __float32__(2.0)
    movd xmm2, eax
    mov  eax, __float32__(1.0)
    movd xmm3, eax
    mov  eax, __float32__(0.78)
    movd xmm4, eax
    mov  eax, __float32__(0.25)
    movd xmm5, eax
    call draw_text_shadow

    ; SCORE: <val>
    lea  rdi, [str_score]
    mov  eax, __float32__(28.0)
    movd xmm0, eax
    mov  eax, __float32__(48.0)
    movd xmm1, eax
    mov  eax, __float32__(3.0)
    movd xmm2, eax
    movss xmm3, [h_one]
    movss xmm4, [h_one]
    movss xmm5, [h_one]
    call draw_text_shadow

    mov  edi, [score]
    mov  eax, __float32__(148.0)
    movd xmm0, eax
    mov  eax, __float32__(48.0)
    movd xmm1, eax
    mov  eax, __float32__(3.0)
    movd xmm2, eax
    movss xmm3, [h_one]
    mov  eax, __float32__(0.90)
    movd xmm4, eax
    mov  eax, __float32__(0.20)
    movd xmm5, eax
    call draw_int_shadow

    ; COMBO X<n> & SEALS FED: <n>
    lea  rdi, [str_combo]
    mov  eax, __float32__(28.0)
    movd xmm0, eax
    mov  eax, __float32__(78.0)
    movd xmm1, eax
    mov  eax, __float32__(2.0)
    movd xmm2, eax
    mov  eax, __float32__(0.25)
    movd xmm3, eax
    mov  eax, __float32__(0.96)
    movd xmm4, eax
    mov  eax, __float32__(0.88)
    movd xmm5, eax
    call draw_text_shadow

    mov  edi, [combo_count]
    mov  eax, __float32__(116.0)
    movd xmm0, eax
    mov  eax, __float32__(78.0)
    movd xmm1, eax
    mov  eax, __float32__(2.0)
    movd xmm2, eax
    mov  eax, __float32__(0.25)
    movd xmm3, eax
    mov  eax, __float32__(0.96)
    movd xmm4, eax
    mov  eax, __float32__(0.88)
    movd xmm5, eax
    call draw_int_shadow

    lea  rdi, [str_seals]
    mov  eax, __float32__(156.0)
    movd xmm0, eax
    mov  eax, __float32__(78.0)
    movd xmm1, eax
    mov  eax, __float32__(2.0)
    movd xmm2, eax
    mov  eax, __float32__(0.95)
    movd xmm3, eax
    mov  eax, __float32__(0.75)
    movd xmm4, eax
    mov  eax, __float32__(0.65)
    movd xmm5, eax
    call draw_text_shadow

    mov  edi, [seals_completed]
    mov  eax, __float32__(286.0)
    movd xmm0, eax
    mov  eax, __float32__(78.0)
    movd xmm1, eax
    mov  eax, __float32__(2.0)
    movd xmm2, eax
    movss xmm3, [h_one]
    movss xmm4, [h_one]
    movss xmm5, [h_one]
    call draw_int_shadow

    ; Autopilot badge if active
    cmp  dword [autopilot_on], 0
    je   .top_center
    lea  rdi, [str_auto_on]
    mov  eax, __float32__(28.0)
    movd xmm0, eax
    mov  eax, __float32__(102.0)
    movd xmm1, eax
    mov  eax, __float32__(1.8)
    movd xmm2, eax
    mov  eax, __float32__(0.40)
    movd xmm3, eax
    movss xmm4, [h_one]
    mov  eax, __float32__(0.45)
    movd xmm5, eax
    call draw_text_shadow

    ; =========================================================================
    ; 2. TOP-CENTER: EXPRESS SHIFT TIMER & HUNGRY SEAL DELIVERY COMPASS ARROW!
    ; =========================================================================
.top_center:
    movss xmm0, [rbp - 4]
    mulss xmm0, [h_half]
    movss [rbp - 12], xmm0      ; cx = W / 2

    mov  eax, __float32__(0.05)
    movd xmm0, eax
    mov  eax, __float32__(0.11)
    movd xmm1, eax
    mov  eax, __float32__(0.20)
    movd xmm2, eax
    mov  eax, __float32__(0.72)
    movd xmm3, eax
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 12]
    mov   eax, __float32__(150.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    mov   eax, __float32__(300.0)
    movd  xmm2, eax
    mov   eax, __float32__(108.0)
    movd  xmm3, eax
    call draw_rect_2d

    cmp  dword [zen_mode], 0
    je   .draw_shift_clock
    lea  rdi, [str_zen]
    movss xmm0, [rbp - 12]
    mov   eax, __float32__(104.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    mov   eax, __float32__(24.0)
    movd  xmm1, eax
    mov   eax, __float32__(2.2)
    movd  xmm2, eax
    mov   eax, __float32__(0.30)
    movd  xmm3, eax
    movss xmm4, [h_one]
    mov   eax, __float32__(0.85)
    movd  xmm5, eax
    call draw_text_shadow
    jmp  .find_nearest_seal

.draw_shift_clock:
    lea  rdi, [str_time]
    movss xmm0, [rbp - 12]
    mov   eax, __float32__(122.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    mov   eax, __float32__(24.0)
    movd  xmm1, eax
    mov   eax, __float32__(2.5)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.92)
    movd  xmm4, eax
    mov   eax, __float32__(0.70)
    movd  xmm5, eax
    call draw_text_shadow

    movss    xmm0, [shift_timer]
    addss    xmm0, [h_half]
    cvttss2si edi, xmm0
    movss xmm0, [rbp - 12]
    mov   eax, __float32__(52.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    mov   eax, __float32__(22.0)
    movd  xmm1, eax
    mov   eax, __float32__(3.0)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.88)
    movd  xmm4, eax
    mov   eax, __float32__(0.22)
    movd  xmm5, eax
    call draw_int_shadow
    ; Append 'S'
    lea   rdi, [str_sec]
    mov   eax, __float32__(22.0)
    movd  xmm1, eax
    mov   eax, __float32__(3.0)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.88)
    movd  xmm4, eax
    mov   eax, __float32__(0.22)
    movd  xmm5, eax
    call draw_text_shadow

    ; --- Find Nearest Active Hungry Seal & Render Rotating Compass Arrow! ---
.find_nearest_seal:
    lea  rbx, [seals_data]
    xor  ecx, ecx
    mov  r12, 0                 ; best seal ptr
    mov  eax, __float32__(999999.0)
    movd xmm7, eax              ; best dist^2
.compass_scan:
    cmp  ecx, MAX_SEALS
    jge  .compass_draw
    cmp  dword [rbx + 16], 0
    je   .compass_nxt

    movss xmm0, [rbx + 0]
    subss xmm0, [bike_x]
    mulss xmm0, xmm0
    movss xmm1, [rbx + 8]
    subss xmm1, [bike_z]
    mulss xmm1, xmm1
    addss xmm0, xmm1
    ucomiss xmm0, xmm7
    jae  .compass_nxt
    movaps xmm7, xmm0
    mov    r12, rbx
.compass_nxt:
    add  rbx, SEAL_STRIDE
    inc  ecx
    jmp  .compass_scan

.compass_draw:
    test r12, r12
    jz   .bottom_left

    sqrtss xmm7, xmm7
    movss [rbp - 16], xmm7      ; seal_dist (meters)

    ; Angle to seal in world: atan2(dx, dz) - bike_yaw
    ; Screen rotation: +diff means seal is to our LEFT (+X when facing +Z), so rotate CCW (-diff_deg in top-down Y-down screen!)
    movss xmm0, [r12 + 0]
    subss xmm0, [bike_x]        ; dx
    movss xmm1, [r12 + 8]
    subss xmm1, [bike_z]        ; dz
    call atan2f wrt ..plt
    subss xmm0, [bike_yaw]
    mulss xmm0, [h_rad2deg]
    movss xmm1, [h_zero]
    subss xmm1, xmm0            ; screen arrow rotation deg (0 = UP = straight ahead!)
    movss [rbp - 20], xmm1

    ; Draw Rotating Compass Arrow at (cx - 95, 84)
    call glPushMatrix wrt ..plt
    movss xmm0, [rbp - 12]
    mov   eax, __float32__(95.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    mov   eax, __float32__(84.0)
    movd  xmm1, eax
    xorps xmm2, xmm2
    call glTranslatef wrt ..plt

    movss xmm0, [rbp - 20]
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    movss xmm3, [h_one]
    call glRotatef wrt ..plt

    cmp  dword [r12 + 28], 0
    jne  .comp_cyan
    movss xmm0, [h_one]
    mov   eax, __float32__(0.45)
    movd  xmm1, eax
    mov   eax, __float32__(0.18)
    movd  xmm2, eax
    jmp  .comp_setc
.comp_cyan:
    mov   eax, __float32__(0.20)
    movd  xmm0, eax
    movss xmm1, [h_one]
    mov   eax, __float32__(0.88)
    movd  xmm2, eax
.comp_setc:
    call glColor3f wrt ..plt

    ; Bold Arrow Triangle pointing UP (0, -22)
    mov  edi, GL_TRIANGLES
    call glBegin wrt ..plt
    xorps xmm0, xmm0
    mov   eax, __float32__(-22.0)
    movd  xmm1, eax
    call glVertex2f wrt ..plt
    mov   eax, __float32__(-15.0)
    movd  xmm0, eax
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    call glVertex2f wrt ..plt
    mov   eax, __float32__(15.0)
    movd  xmm0, eax
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    call glVertex2f wrt ..plt
    call glEnd wrt ..plt
    call glPopMatrix wrt ..plt

    ; Compass label "HUNGRY SEAL: 42M"
    lea  rdi, [str_vip_seal]
    movss xmm0, [rbp - 12]
    mov   eax, __float32__(62.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    mov   eax, __float32__(76.0)
    movd  xmm1, eax
    mov   eax, __float32__(2.0)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.86)
    movd  xmm4, eax
    mov   eax, __float32__(0.35)
    movd  xmm5, eax
    call draw_text_shadow

    cvttss2si edi, [rbp - 16]
    mov   eax, __float32__(8.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    mov   eax, __float32__(76.0)
    movd  xmm1, eax
    mov   eax, __float32__(2.2)
    movd  xmm2, eax
    movss xmm3, [h_one]
    movss xmm4, [h_one]
    movss xmm5, [h_one]
    call draw_int_shadow

    lea   rdi, [str_meter_m]
    mov   eax, __float32__(76.0)
    movd  xmm1, eax
    mov   eax, __float32__(2.2)
    movd  xmm2, eax
    movss xmm3, [h_one]
    movss xmm4, [h_one]
    movss xmm5, [h_one]
    call draw_text_shadow

    ; =========================================================================
    ; 3. BOTTOM-LEFT PANEL: 8-SLOT THROAT POUCH METER & PUFFER-JET TURBO!
    ; =========================================================================
.bottom_left:
    movss xmm1, [rbp - 8]       ; H
    mov   eax, __float32__(122.0)
    movd  xmm2, eax
    subss xmm1, xmm2
    movss [rbp - 24], xmm1      ; bl_y = H - 122

    mov  eax, __float32__(0.05)
    movd xmm0, eax
    mov  eax, __float32__(0.11)
    movd xmm1, eax
    mov  eax, __float32__(0.20)
    movd xmm2, eax
    mov  eax, __float32__(0.74)
    movd xmm3, eax
    call glColor4f wrt ..plt

    mov  eax, __float32__(16.0)
    movd xmm0, eax
    movss xmm1, [rbp - 24]
    mov  eax, __float32__(344.0)
    movd xmm2, eax
    mov  eax, __float32__(106.0)
    movd xmm3, eax
    call draw_rect_2d

    lea  rdi, [str_pouch]
    mov  eax, __float32__(28.0)
    movd xmm0, eax
    movss xmm1, [rbp - 24]
    mov  eax, __float32__(12.0)
    movd xmm2, eax
    addss xmm1, xmm2
    mov  eax, __float32__(2.2)
    movd xmm2, eax
    movss xmm3, [h_one]
    mov  eax, __float32__(0.65)
    movd xmm4, eax
    mov  eax, __float32__(0.20)
    movd xmm5, eax
    call draw_text_shadow

    mov  edi, [pouch_fish]
    mov  eax, __float32__(212.0)
    movd xmm0, eax
    movss xmm1, [rbp - 24]
    mov  eax, __float32__(12.0)
    movd xmm2, eax
    addss xmm1, xmm2
    mov  eax, __float32__(2.4)
    movd xmm2, eax
    movss xmm3, [h_one]
    movss xmm4, [h_one]
    movss xmm5, [h_one]
    call draw_int_shadow

    lea  rdi, [str_slash8]
    movss xmm1, [rbp - 24]
    mov  eax, __float32__(12.0)
    movd xmm2, eax
    addss xmm1, xmm2
    mov  eax, __float32__(2.4)
    movd xmm2, eax
    mov  eax, __float32__(0.85)
    movd xmm3, eax
    movaps xmm4, xmm3
    movaps xmm5, xmm3
    call draw_text_shadow

    ; Draw 8 Visual Fish Pouch Slots!
    xor  ebx, ebx
.slot_loop:
    cmp  ebx, MAX_POUCH_FISH
    jge  .puffer_hud

    cmp  ebx, [pouch_fish]
    jge  .empty_slot
    ; Filled slot (Gold for first pouch_golden slots, Silver-Orange for sardines!)
    cmp  ebx, [pouch_golden]
    jge  .sard_slot
    movss xmm0, [h_one]
    mov   eax, __float32__(0.86)
    movd  xmm1, eax
    mov   eax, __float32__(0.15)
    movd  xmm2, eax
    movss xmm3, [h_one]
    jmp  .draw_slot_box
.sard_slot:
    mov   eax, __float32__(0.45)
    movd  xmm0, eax
    mov   eax, __float32__(0.86)
    movd  xmm1, eax
    movss xmm2, [h_one]
    movss xmm3, [h_one]
    jmp  .draw_slot_box
.empty_slot:
    mov   eax, __float32__(0.22)
    movd  xmm0, eax
    mov   eax, __float32__(0.26)
    movd  xmm1, eax
    mov   eax, __float32__(0.34)
    movd  xmm2, eax
    mov   eax, __float32__(0.85)
    movd  xmm3, eax

.draw_slot_box:
    call glColor4f wrt ..plt
    cvtsi2ss xmm0, ebx
    mov   eax, __float32__(39.0)
    movd  xmm1, eax
    mulss xmm0, xmm1
    mov   eax, __float32__(28.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss xmm1, [rbp - 24]
    mov   eax, __float32__(42.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(33.0)
    movd  xmm2, eax
    mov   eax, __float32__(22.0)
    movd  xmm3, eax
    call draw_rect_2d

    inc  ebx
    jmp  .slot_loop

.puffer_hud:
    movss xmm0, [turbo_timer]
    ucomiss xmm0, [h_zero]
    ja   .puf_active_txt
    cmp  dword [puffer_ready], 0
    jne  .puf_ready_txt

    lea  rdi, [str_puf_wait]
    mov  eax, __float32__(0.65)
    movd xmm3, eax
    mov  eax, __float32__(0.78)
    movd xmm4, eax
    mov  eax, __float32__(0.88)
    movd xmm5, eax
    jmp  .puf_print
.puf_ready_txt:
    lea  rdi, [str_puf_rdy]
    mov  eax, __float32__(0.20)
    movd xmm3, eax
    movss xmm4, [h_one]
    mov  eax, __float32__(0.90)
    movd xmm5, eax
    jmp  .puf_print
.puf_active_txt:
    lea  rdi, [str_puf_act]
    movss xmm3, [h_one]
    mov  eax, __float32__(0.92)
    movd xmm4, eax
    mov  eax, __float32__(0.20)
    movd xmm5, eax

.puf_print:
    mov  eax, __float32__(28.0)
    movd xmm0, eax
    movss xmm1, [rbp - 24]
    mov  eax, __float32__(76.0)
    movd xmm2, eax
    addss xmm1, xmm2
    mov  eax, __float32__(2.0)
    movd xmm2, eax
    call draw_text_shadow

    ; =========================================================================
    ; 4. BOTTOM-RIGHT PANEL: SPEEDOMETER, WING STAMINA BAR & CAMERA BADGE
    ; =========================================================================
    movss xmm0, [rbp - 4]       ; W
    mov   eax, __float32__(336.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    movss [rbp - 28], xmm0      ; br_x = W - 336

    mov  eax, __float32__(0.05)
    movd xmm0, eax
    mov  eax, __float32__(0.11)
    movd xmm1, eax
    mov  eax, __float32__(0.20)
    movd xmm2, eax
    mov  eax, __float32__(0.74)
    movd xmm3, eax
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 28]
    movss xmm1, [rbp - 24]
    mov   eax, __float32__(320.0)
    movd  xmm2, eax
    mov   eax, __float32__(106.0)
    movd  xmm3, eax
    call draw_rect_2d

    ; SPEED: <km/h> KM/H
    lea  rdi, [str_speed]
    movss xmm0, [rbp - 28]
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss xmm1, [rbp - 24]
    mov   eax, __float32__(12.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(2.4)
    movd  xmm2, eax
    movss xmm3, [h_one]
    movss xmm4, [h_one]
    movss xmm5, [h_one]
    call draw_text_shadow

    movss xmm0, [bike_speed]
    ucomiss xmm0, [h_zero]
    jae  .kmh_pos
    movss xmm1, [h_zero]
    subss xmm1, xmm0
    movaps xmm0, xmm1
.kmh_pos:
    mulss xmm0, [h_kmh_scale]
    cvttss2si edi, xmm0
    movss xmm0, [rbp - 28]
    mov   eax, __float32__(112.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss xmm1, [rbp - 24]
    mov   eax, __float32__(12.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(2.5)
    movd  xmm2, eax
    mov   eax, __float32__(0.35)
    movd  xmm3, eax
    movss xmm4, [h_one]
    mov   eax, __float32__(0.60)
    movd  xmm5, eax
    call draw_int_shadow

    lea   rdi, [str_kmh]
    mov   eax, __float32__(8.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss xmm1, [rbp - 24]
    mov   eax, __float32__(12.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(2.2)
    movd  xmm2, eax
    mov   eax, __float32__(0.85)
    movd  xmm3, eax
    movaps xmm4, xmm3
    movaps xmm5, xmm3
    call draw_text_shadow

    ; Wing Stamina Label & Bar
    lea  rdi, [str_wings]
    movss xmm0, [rbp - 28]
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss xmm1, [rbp - 24]
    mov   eax, __float32__(42.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(1.8)
    movd  xmm2, eax
    mov   eax, __float32__(0.65)
    movd  xmm3, eax
    mov   eax, __float32__(0.92)
    movd  xmm4, eax
    movss xmm5, [h_one]
    call draw_text_shadow

    ; Stamina bar background
    mov  eax, __float32__(0.20)
    movd xmm0, eax
    mov  eax, __float32__(0.25)
    movd xmm1, eax
    mov  eax, __float32__(0.32)
    movd xmm2, eax
    mov  eax, __float32__(0.90)
    movd xmm3, eax
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 28]
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss xmm1, [rbp - 24]
    mov   eax, __float32__(60.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(290.0)
    movd  xmm2, eax
    mov   eax, __float32__(14.0)
    movd  xmm3, eax
    call draw_rect_2d

    ; Stamina bar fill
    mov  eax, __float32__(0.22)
    movd xmm0, eax
    mov  eax, __float32__(0.94)
    movd xmm1, eax
    mov  eax, __float32__(0.72)
    movd xmm2, eax
    movss xmm3, [h_one]
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 28]
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss xmm1, [rbp - 24]
    mov   eax, __float32__(60.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(290.0)
    movd  xmm2, eax
    mulss xmm2, [wing_stamina]
    mov   eax, __float32__(14.0)
    movd  xmm3, eax
    call draw_rect_2d

    ; Camera Mode Badge
    mov  eax, [cam_mode]
    cmp  eax, CAM_SIDE_ACTION
    je   .cm1
    cmp  eax, CAM_BEAK_FPV
    je   .cm2
    lea  rdi, [str_cam_0]
    jmp  .cm_draw
.cm1:
    lea  rdi, [str_cam_1]
    jmp  .cm_draw
.cm2:
    lea  rdi, [str_cam_2]
.cm_draw:
    movss xmm0, [rbp - 28]
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss xmm1, [rbp - 24]
    mov   eax, __float32__(82.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(1.9)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.85)
    movd  xmm4, eax
    mov   eax, __float32__(0.45)
    movd  xmm5, eax
    call draw_text_shadow

    ; =========================================================================
    ; 5. TOP-RIGHT CONTROLS QUICK-GUIDE CARD (Togglable via [F1])
    ; =========================================================================
    movss xmm0, [rbp - 4]
    mov   eax, __float32__(394.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    movss [rbp - 32], xmm0      ; tr_x = W - 394

    cmp  dword [help_visible], 0
    je   .help_collapsed

    mov  eax, __float32__(0.05)
    movd xmm0, eax
    mov  eax, __float32__(0.11)
    movd xmm1, eax
    mov  eax, __float32__(0.20)
    movd xmm2, eax
    mov  eax, __float32__(0.70)
    movd xmm3, eax
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 32]
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    mov   eax, __float32__(378.0)
    movd  xmm2, eax
    mov   eax, __float32__(178.0)
    movd  xmm3, eax
    call draw_rect_2d

    lea  rdi, [str_f1_hint]
    movss xmm0, [rbp - 32]
    mov   eax, __float32__(12.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    mov   eax, __float32__(22.0)
    movd  xmm1, eax
    mov   eax, __float32__(1.7)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.84)
    movd  xmm4, eax
    mov   eax, __float32__(0.26)
    movd  xmm5, eax
    call draw_text_shadow

    ; Print 8 control lines neatly
    %macro HELP_LINE 2
        lea   rdi, [%1]
        movss xmm0, [rbp - 32]
        mov   eax, __float32__(12.0)
        movd  xmm1, eax
        addss xmm0, xmm1
        mov   eax, __float32__(%2)
        movd  xmm1, eax
        mov   eax, __float32__(1.65)
        movd  xmm2, eax
        mov   eax, __float32__(0.90)
        movd  xmm3, eax
        mov   eax, __float32__(0.96)
        movd  xmm4, eax
        movss xmm5, [h_one]
        call  draw_text_shadow
    %endmacro

    HELP_LINE str_h1, 44.0
    HELP_LINE str_h2, 62.0
    HELP_LINE str_h3, 80.0
    HELP_LINE str_h4, 98.0
    HELP_LINE str_h5, 116.0
    HELP_LINE str_h6, 134.0
    HELP_LINE str_h7, 152.0
    HELP_LINE str_h8, 170.0
    jmp  .check_banner

.help_collapsed:
    lea  rdi, [str_f1_show]
    movss xmm0, [rbp - 32]
    mov   eax, __float32__(20.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    mov   eax, __float32__(22.0)
    movd  xmm1, eax
    mov   eax, __float32__(1.8)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.90)
    movd  xmm4, eax
    mov   eax, __float32__(0.40)
    movd  xmm5, eax
    call draw_text_shadow

    ; =========================================================================
    ; 6. CENTER ACTION CALLOUT BANNER!
    ; =========================================================================
.check_banner:
    movss xmm0, [banner_timer]
    ucomiss xmm0, [h_zero]
    jbe  .check_gameover

    mov  eax, [banner_id]
    cmp  eax, BANNER_SCOOP
    je   .b1
    cmp  eax, BANNER_GOLDEN_SCOOP
    je   .b2
    cmp  eax, BANNER_PUFFER_JET
    je   .b3
    cmp  eax, BANNER_DELIVERY
    je   .b4
    cmp  eax, BANNER_SKY_DELIVERY
    je   .b5
    cmp  eax, BANNER_ORDER_DONE
    je   .b6
    cmp  eax, BANNER_WIND_RING
    je   .b7
    cmp  eax, BANNER_TAILWHIP
    je   .b8
    cmp  eax, BANNER_CRAB_BONK
    je   .b9
    cmp  eax, BANNER_HONK_DEFLECT
    je   .b10
    cmp  eax, BANNER_POUCH_FULL
    je   .b11
    cmp  eax, BANNER_HYDROPLANE
    je   .b12
    jmp  .check_gameover

.b1:  lea rdi, [str_b_scoop]
      jmp .b_draw
.b2:  lea rdi, [str_b_gold]
      jmp .b_draw
.b3:  lea rdi, [str_b_puffer]
      jmp .b_draw
.b4:  lea rdi, [str_b_deliv]
      jmp .b_draw
.b5:  lea rdi, [str_b_sky]
      jmp .b_draw
.b6:  lea rdi, [str_b_order]
      jmp .b_draw
.b7:  lea rdi, [str_b_ring]
      jmp .b_draw
.b8:  lea rdi, [str_b_whip]
      jmp .b_draw
.b9:  lea rdi, [str_b_crab]
      jmp .b_draw
.b10: lea rdi, [str_b_honk]
      jmp .b_draw
.b11: lea rdi, [str_b_full]
      jmp .b_draw
.b12: lea rdi, [str_b_hydro]

.b_draw:
    ; Compute string length in ecx to center banner accurately!
    xor  ecx, ecx
.b_strlen:
    cmp  byte [rdi + rcx], 0
    je   .b_len_ok
    inc  ecx
    jmp  .b_strlen
.b_len_ok:
    cvtsi2ss xmm1, ecx
    mov   eax, __float32__(7.2) ; half of (6 * 2.4) per char
    movd  xmm2, eax
    mulss xmm1, xmm2
    movss xmm0, [rbp - 12]
    subss xmm0, xmm1
    mov   eax, __float32__(136.0)
    movd  xmm1, eax
    mov   eax, __float32__(2.4)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.92)
    movd  xmm4, eax
    mov   eax, __float32__(0.18)
    movd  xmm5, eax
    call draw_text_shadow

    ; =========================================================================
    ; 7. EXPRESS SHIFT COMPLETE SUMMARY OVERLAY (game_over == 1)
    ; =========================================================================
.check_gameover:
    cmp  dword [game_over], 0
    je   .hud_restore

    mov  eax, __float32__(0.04)
    movd xmm0, eax
    mov  eax, __float32__(0.08)
    movd xmm1, eax
    mov  eax, __float32__(0.16)
    movd xmm2, eax
    mov  eax, __float32__(0.86)
    movd xmm3, eax
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 12]
    mov   eax, __float32__(280.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    movss xmm1, [rbp - 8]
    mulss xmm1, [h_half]
    mov   eax, __float32__(120.0)
    movd  xmm2, eax
    subss xmm1, xmm2
    movss [rbp - 36], xmm1      ; box_y
    mov   eax, __float32__(560.0)
    movd  xmm2, eax
    mov   eax, __float32__(240.0)
    movd  xmm3, eax
    call draw_rect_2d

    lea   rdi, [str_go_title]
    movss xmm0, [rbp - 12]
    mov   eax, __float32__(230.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    movss xmm1, [rbp - 36]
    mov   eax, __float32__(28.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(3.4)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.85)
    movd  xmm4, eax
    mov   eax, __float32__(0.20)
    movd  xmm5, eax
    call draw_text_shadow

    ; Rank based on score
    mov  eax, [score]
    cmp  eax, 4000
    jge  .rk_s
    cmp  eax, 2200
    jge  .rk_a
    cmp  eax, 1000
    jge  .rk_b
    lea  rdi, [str_go_rank_c]
    jmp  .rk_draw
.rk_s:
    lea  rdi, [str_go_rank_s]
    jmp  .rk_draw
.rk_a:
    lea  rdi, [str_go_rank_a]
    jmp  .rk_draw
.rk_b:
    lea  rdi, [str_go_rank_b]
.rk_draw:
    movss xmm0, [rbp - 12]
    mov   eax, __float32__(235.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    movss xmm1, [rbp - 36]
    mov   eax, __float32__(86.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(2.3)
    movd  xmm2, eax
    mov   eax, __float32__(0.30)
    movd  xmm3, eax
    movss xmm4, [h_one]
    mov   eax, __float32__(0.85)
    movd  xmm5, eax
    call draw_text_shadow

    lea   rdi, [str_best]
    movss xmm0, [rbp - 12]
    mov   eax, __float32__(110.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    movss xmm1, [rbp - 36]
    mov   eax, __float32__(132.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(2.6)
    movd  xmm2, eax
    movss xmm3, [h_one]
    movss xmm4, [h_one]
    movss xmm5, [h_one]
    call draw_text_shadow

    mov   edi, [high_score]
    mov   eax, __float32__(12.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss xmm1, [rbp - 36]
    mov   eax, __float32__(132.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(2.6)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.90)
    movd  xmm4, eax
    mov   eax, __float32__(0.25)
    movd  xmm5, eax
    call draw_int_shadow

    lea   rdi, [str_go_retry]
    movss xmm0, [rbp - 12]
    mov   eax, __float32__(245.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    movss xmm1, [rbp - 36]
    mov   eax, __float32__(188.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(2.3)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.78)
    movd  xmm4, eax
    mov   eax, __float32__(0.35)
    movd  xmm5, eax
    call draw_text_shadow

.hud_restore:
    mov  edi, GL_MODELVIEW
    call glMatrixMode wrt ..plt
    call glPopMatrix wrt ..plt

    mov  edi, GL_PROJECTION
    call glMatrixMode wrt ..plt
    call glPopMatrix wrt ..plt

    mov  edi, GL_MODELVIEW
    call glMatrixMode wrt ..plt

    mov  edi, GL_BLEND
    call glDisable wrt ..plt
    mov  edi, GL_FOG
    call glEnable wrt ..plt
    mov  edi, GL_DEPTH_TEST
    call glEnable wrt ..plt
    mov  edi, GL_LIGHTING
    call glEnable wrt ..plt

    mov  rbx, [rbp - 64]
    mov  r12, [rbp - 72]
    mov  rsp, rbp
    pop  rbp
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
