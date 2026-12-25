; =============================================================================
; hud.asm - Crisp 5x7 Pixel-Quad Font Renderer, Welcome Briefing, 6-Step
;           Interactive Tutorial Cards, Two-Line Detailed Banners & Smart Coach
; Pure Intel-syntax x86-64 NASM Assembly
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

    ; --- Core Dashboard Labels ---
    str_title       db "PELICAN PEDAL EXPRESS 3D", 0
    str_score       db "SCORE:", 0
    str_best        db "BEST:", 0
    str_combo       db "COMBO X", 0
    str_seals       db "SEALS FED:", 0
    str_time        db "SHIFT TIME:", 0
    str_sec         db "S", 0
    str_zen         db "ZEN FREE-RIDE [M]", 0
    str_tut_clock   db "TUTORIAL (NO TIMER)", 0
    str_vip_seal    db "HUNGRY SEAL:", 0
    str_meter_m     db "M", 0
    str_pouch       db "THROAT POUCH:", 0
    str_slash8      db "/8", 0
    str_puf_act     db "PUFFER JET ACTIVE!! (WATER OK)", 0
    str_puf_rdy     db "PUFFER READY! PRESS [L]/[CTRL]", 0
    str_puf_wait    db "SCOOP SPIKY PUFFER FOR TURBO!", 0
    str_speed       db "SPEED:", 0
    str_kmh         db "KM/H", 0
    str_wings       db "WING GLIDE STAMINA [HOLD SPACE]", 0
    str_cam_0       db "CAM [C]: CHASE 3D", 0
    str_cam_1       db "CAM [C]: SIDE ACTION", 0
    str_cam_2       db "CAM [C]: BEAK COCKPIT!", 0
    str_f1_hint     db "[F1] HIDE KEYS  [T] TUTORIAL", 0
    str_f1_show     db "[F1] KEYS  [T] TUTORIAL  [B] HONK", 0
    str_auto_on     db "AI PELICAN AUTOPILOT [TAB]", 0

    ; --- Controls Quick-Guide Card ---
    str_h1          db "W/S + A/D   : PEDAL + LEAN STEER", 0
    str_h2          db "SPACE       : HOP / HOLD WING-GLIDE", 0
    str_h3          db "J / SHIFT   : HOLD OPEN BEAK SCOOP", 0
    str_h4          db "K / F / ENT : SPIT FISH TO SEALS!", 0
    str_h5          db "L / CTRL    : PUFFER TURBO + WATER!", 0
    str_h6          db "B           : BELL HONK STUNS GULLS", 0
    str_h7          db "Q / E       : 360 AIR TAILWHIP", 0
    str_h8          db "C:CAM  M:ZEN  T:TUTORIAL  R:RESET", 0

    ; --- Welcome & Mission Briefing Overlay (TUT_WELCOME = 0) ---
    str_w_hdr       db "WELCOME TO PELICAN PEDAL EXPRESS 3D!", 0
    str_w_sub       db "COASTAL BICYCLE COURIER & GULAR-POUCH GLIDER GUIDE", 0
    str_w_1a        db "1. SCOOP FISH [HOLD J OR SHIFT] :", 0
    str_w_1b        db "   DROP YOUR GIANT BEAK WIDE TO VACUUM JUMPING SARDINES & FLYING GOLD FISH", 0
    str_w_1c        db "   INTO YOUR 3D THROAT POUCH (UP TO 8). HEAVY POUCH = FASTER DOWNHILL!", 0
    str_w_2a        db "2. BUNNY-HOP & WING-GLIDE [SPACE] :", 0
    str_w_2b        db "   LAUNCH OFF ORANGE RAMPS & HOLD [SPACE] IN MID-AIR TO SPREAD YOUR 2.8M", 0
    str_w_2c        db "   PELICAN WINGS! FLY THROUGH CYAN SKY RINGS TO REFILL 100% WING STAMINA.", 0
    str_w_3a        db "3. FEED HUNGRY SEALS [K / F / ENTER] :", 0
    str_w_3b        db "   FOLLOW THE TOP COMPASS ARROW TO TALL SKY BEACONS. SPIT 3 FISH INTO EACH", 0
    str_w_3c        db "   SEAL'S RED BASKET FOR +500 PTS & +TIME! (MID-AIR SPIT = 2X SKY BONUS!)", 0
    str_w_4a        db "4. PUFFER TURBO [L / CTRL] & BIKE BELL HONK [B] :", 0
    str_w_4b        db "   SPIKY CYAN PUFFERFISH UNLOCKS 120 KM/H TURBO + LAGOON WATER SKIMMING!", 0
    str_w_4c        db "   RING BELL [B] TO STUN FISH-STEALING SEAGULLS & WIN BONUS GOLDEN FISH!", 0
    str_w_go1       db ">> PRESS [SPACE] OR [ENTER] : START 6-STEP HANDS-ON TUTORIAL (RECOMMENDED) <<", 0
    str_w_go2       db "   PRESS [T] : SKIP TUTORIAL & START 90-SECOND EXPRESS SHIFT IMMEDIATELY", 0

    ; --- 6-Step Interactive Hands-On Tutorial Strings (<= 45 chars per line) ---
    str_t_skip      db "[T] SKIP", 0

    str_t1_hdr      db "TUTORIAL 1/6 : PEDAL & LEAN BICYCLE", 0
    str_t1_l1       db "HOLD [W] OR [UP] TO PEDAL FORWARD.", 0
    str_t1_l2       db "STEER WITH [A/D] OR [LEFT/RIGHT] TO BANK.", 0
    str_t1_goal     db "GOAL: RIDE 14 METERS ALONG THE COAST ROAD!", 0

    str_t2_hdr      db "TUTORIAL 2/6 : GIANT BEAK FISH SCOOP", 0
    str_t2_l1       db "HOLD [J] OR [SHIFT] TO OPEN YOUR BEAK WIDE!", 0
    str_t2_l2       db "OPEN BEAK MAGNET-PULLS NEARBY JUMPING FISH.", 0
    str_t2_goal     db "GOAL: HOLD [J]/[SHIFT] & SCOOP 1 FISH!", 0

    str_t3_hdr      db "TUTORIAL 3/6 : RAMP & WING-GLIDING", 0
    str_t3_l1       db "PRESS [SPACE] TO HOP OR HIT AN ORANGE RAMP.", 0
    str_t3_l2       db "IN MID-AIR, HOLD [SPACE] TO FLAP 2.8M WINGS!", 0
    str_t3_goal     db "GOAL: JUMP & HOLD [SPACE] TO GLIDE IN AIR!", 0

    str_t4_hdr      db "TUTORIAL 4/6 : BIKE BELL & PELICAN HONK", 0
    str_t4_l1       db "PIRATE SEAGULLS SWOOP WHEN YOU CARRY FISH!", 0
    str_t4_l2       db "BELL HONK [B] STUNS GULLS FOR BONUS GOLD!", 0
    str_t4_goal     db "GOAL: PRESS [B] TO FIRE A GOLDEN HONK WAVE!", 0

    str_t5_hdr      db "TUTORIAL 5/6 : SPIT-DELIVER TO A SEAL", 0
    str_t5_l1       db "FOLLOW TOP COMPASS ARROW TO A SKY BEACON!", 0
    str_t5_l2       db "WITHIN 25M, SPIT FISH INTO SEAL'S BASKET.", 0
    str_t5_goal     db "GOAL: PRESS [K]/[F]/[ENTER] NEAR A SEAL!", 0
    str_t5_need     db "POUCH EMPTY! HOLD [J] TO SCOOP A FISH FIRST!", 0

    str_t6_hdr      db "TUTORIAL 6/6 : PUFFER TURBO & WATER SKIM", 0
    str_t6_l1       db "SPIKY PUFFERFISH ARMS YOUR 120 KM/H JET!", 0
    str_t6_l2       db "TURBO LETS YOUR BIKE SKIM ACROSS THE LAGOON!", 0
    str_t6_goal     db "GOAL: PRESS [L] OR [CTRL] TO IGNITE TURBO!", 0

    ; --- Two-Line Detailed Action Callout Banners (Headline + Sub-Caption) ---
    str_b_scoop     db "FISH SCOOPED INTO THROAT POUCH!", 0
    str_bs_scoop    db "POUCH INFLATED! FOLLOW TOP ARROW & PRESS [K] NEAR A HUNGRY SEAL!", 0

    str_b_gold      db "GOLDEN FLYING FISH CAUGHT! +120", 0
    str_bs_gold     db "WORTH 2X DELIVERY POINTS WHEN SPIT INTO A HUNGRY SEAL BASKET!", 0

    str_b_puffer    db "PUFFERFISH TURBO JET!!", 0
    str_bs_puffer   db "PRESS [L]/[CTRL] FOR 120 KM/H BOOST, CRAB SMASH & WATER SKIMMING!", 0

    str_b_deliv     db "SEAL BASKET BULLSEYE! +3.5S TIME", 0
    str_bs_deliv    db "FEED ALL 3 ORBITING FISH TO FINISH SEAL'S ORDER FOR +500 & +9S!", 0

    str_b_sky       db "AIRBORNE SKY-MAIL DELIVERY! 2X BONUS!", 0
    str_bs_sky      db "SPITTING FISH WHILE WING-GLIDING IN MID-AIR DOUBLES DELIVERY SCORE!", 0

    str_b_order     db "SEAL ORDER COMPLETE! +500 PTS & +9S!", 0
    str_bs_order    db "NEW HUNGRY SEAL SKY BEACON LIT! FOLLOW THE TOP COMPASS ARROW!", 0

    str_b_ring      db "SKY WIND-RING UPDRAFT! +180 PTS", 0
    str_bs_ring     db "WING STAMINA REFILLED TO 100% + AIRSPEED BOOST! HOLD [SPACE]!", 0

    str_b_whip      db "360 PELICAN TAILWHIP STUNT! +200", 0
    str_bs_whip     db "STYLISH MID-AIR ROTATION! COMBO MULTIPLIER INCREASED!", 0

    str_b_crab      db "GIANT CRAB BONKED! +200 PTS", 0
    str_bs_crab     db "ROAD CLEARED! SPIT FISH [K] OR TURBO [L] KNOCKS CRABS SPINNING!", 0

    str_b_honk      db "BELL HONK! SEAGULL DROPPED GOLD FISH!", 0
    str_bs_honk     db "STARTLED PIRATE SEAGULL GIFTED A GOLDEN FISH INTO YOUR POUCH!", 0

    str_b_full      db "THROAT POUCH FULL (8/8 MAX)!", 0
    str_bs_full     db "YOU ARE SUPER HEAVY! RIDE TO A SEAL BEACON & PRESS [K] TO DELIVER!", 0

    str_b_hydro     db "TURBO WATER HYDROPLANING!!", 0
    str_bs_hydro    db "HIGH SPEED LETS YOUR BICYCLE TIRES SKIM ACROSS THE LAGOON!", 0

    str_b_grad      db "EXPRESS SHIFT STARTED! 90S ON CLOCK!", 0
    str_bs_grad     db "SCOOP FISH [J], SOAR RAMPS [SPACE], & FEED HUNGRY SEALS [K]!", 0

    ; --- Smart Contextual Coach Bar (Bottom-Center Live Tactical Advisor) ---
    str_coach_lbl   db "LIVE PELICAN COACH :", 0
    str_cx_def1     db "HOLD [W] TO PEDAL & [J]/[SHIFT] NEAR JUMPING FISH TO SCOOP!", 0
    str_cx_def2     db "FOLLOW THE TOP COMPASS ARROW TO TALL GLOWING SEAL BEACONS.", 0

    str_cx_gull1    db "ALERT: PIRATE SEAGULL SWOOPING AT YOUR THROAT POUCH!", 0
    str_cx_gull2    db "PRESS [B] BIKE BELL NOW TO STUN IT & WIN A BONUS GOLD FISH!", 0

    str_cx_crab1    db "WATCH OUT: GIANT RED CRAB SCUTTLING ACROSS THE ROAD!", 0
    str_cx_crab2    db "PRESS [SPACE] TO BUNNY-HOP OVER, OR [K] TO BONK WITH A FISH!", 0

    str_cx_puf1     db "PUFFER-JET CHARGED! PRESS [L] OR [CTRL] TO UNLEASH TURBO!", 0
    str_cx_puf2     db "TURBO LETS YOU SKIM ACROSS LAGOON WATER & SMASH RED CRABS!", 0

    str_cx_s_ok1    db "HUNGRY SEAL IN RANGE! PRESS [K] / [F] / [ENTER] TO SPIT FISH!", 0
    str_cx_s_ok2    db "TIP: JUMP WITH [SPACE] & SPIT IN MID-AIR FOR 2X SKY BONUS!", 0

    str_cx_s_em1    db "HUNGRY SEAL NEARBY, BUT YOUR THROAT POUCH IS EMPTY (0/8)!", 0
    str_cx_s_em2    db "HOLD [J] OR [SHIFT] AND RIDE THROUGH JUMPING FISH FIRST!", 0

    str_cx_air1     db "AIRBORNE! HOLD [SPACE] TO FLAP WINGS & GLIDE THRU CYAN RINGS!", 0
    str_cx_air2     db "PRESS [Q]/[E] FOR 360 TAILWHIP STUNT OR [K] FOR SKY-DELIVERY!", 0

    str_cx_hvy1     db "HEAVY POUCH (6+/8 FISH): EXTRA DOWNHILL SPEED & WOBBLY BARS!", 0
    str_cx_hvy2     db "FOLLOW TOP COMPASS ARROW & RAPID-SPIT [K] AT A HUNGRY SEAL!", 0

    str_cx_rmp1     db "ORANGE STUNT RAMP AHEAD! HIT THE YELLOW BOOST STRIPE FAST!", 0
    str_cx_rmp2     db "HOLD [SPACE] AT THE LIP TO SOAR & CATCH GOLDEN FLYING FISH!", 0

    str_cx_wat1     db "PUFFER TURBO ACTIVE! 120 KM/H JET FLAME ENGAGED!", 0
    str_cx_wat2     db "YOU CAN SHORTCUT STRAIGHT ACROSS THE BLUE LAGOON WATER NOW!", 0

    ; --- Shift Complete Overlay ---
    str_go_title    db "EXPRESS SHIFT COMPLETE!", 0
    str_go_rank_s   db "RANK S : LEGENDARY PELICAN COURIER!", 0
    str_go_rank_a   db "RANK A : ACE COASTAL CYCLIST!", 0
    str_go_rank_b   db "RANK B : HAPPY HARBOR PELICAN!", 0
    str_go_rank_c   db "RANK C : ROOKIE BEAK RIDER!", 0
    str_go_retry    db "PRESS [SPACE] / [R] FOR NEW SHIFT, OR [T] FOR TUTORIAL!", 0

    ; -------------------------------------------------------------------------
    ; 5x7 Bitmap Font Table: ASCII 32 (' ') to 95 ('_'), 8 bytes per glyph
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
; -----------------------------------------------------------------------------
draw_text_raw:
    push rbp
    mov  rbp, rsp
    sub  rsp, 64
    mov  [rbp - 32], rbx
    mov  [rbp - 40], r12
    mov  [rbp - 48], r13
    mov  [rbp - 56], r14

    mov   rbx, rdi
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
    sub  al, 32
.chk_range:
    cmp  al, 32
    jb   .advance_ch
    cmp  al, 95
    ja   .advance_ch

    sub  eax, 32
    shl  eax, 3
    lea  r12, [font_5x7]
    add  r12, rax

    xor  r13d, r13d
.row_loop:
    cmp  r13d, 7
    jge  .advance_ch
    movzx eax, byte [r12 + r13]
    test  al, al
    jz    .next_row
    mov   [rbp - 16], eax

    xor  r14d, r14d
.col_loop:
    cmp  r14d, 5
    jge  .next_row

    mov  eax, [rbp - 16]
    mov  ecx, 4
    sub  ecx, r14d
    bt   eax, ecx
    jnc  .next_col

    cvtsi2ss xmm0, r14d
    mulss xmm0, [rbp - 12]
    addss xmm0, [rbp - 4]
    movss [rbp - 20], xmm0
    addss xmm0, [rbp - 12]
    movss [rbp - 24], xmm0

    cvtsi2ss xmm1, r13d
    mulss xmm1, [rbp - 12]
    addss xmm1, [rbp - 8]
    movss [rbp - 28], xmm1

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
    mov   eax, __float32__(6.0)
    movd  xmm0, eax
    mulss xmm0, [rbp - 12]
    addss xmm0, [rbp - 4]
    movss [rbp - 4], xmm0
    inc   rbx
    jmp   .ch_loop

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

    xorps xmm0, xmm0
    xorps xmm1, xmm1
    xorps xmm2, xmm2
    mov   eax, __float32__(0.80)
    movd  xmm3, eax
    call glColor4f wrt ..plt

    mov   rdi, [rbp - 8]
    movss xmm0, [rbp - 12]
    addss xmm0, [h_two]
    movss xmm1, [rbp - 16]
    addss xmm1, [h_two]
    movss xmm2, [rbp - 20]
    call draw_text_raw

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
; Helper: draw_text_centered(const char *s [rdi], float cx [xmm0], float y [xmm1],
;                            float scale [xmm2], float r [xmm3], float g [xmm4], float b [xmm5])
; -----------------------------------------------------------------------------
draw_text_centered:
    push rbp
    mov  rbp, rsp
    xor  ecx, ecx
.len_lp:
    cmp  byte [rdi + rcx], 0
    je   .len_done
    inc  ecx
    jmp  .len_lp
.len_done:
    cvtsi2ss xmm6, ecx
    mov   eax, __float32__(3.0) ; half of 6.0 cell width
    movd  xmm7, eax
    mulss xmm6, xmm7
    mulss xmm6, xmm2
    subss xmm0, xmm6
    call draw_text_shadow
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; Helper: draw_int_shadow(int val [edi], float x [xmm0], float y [xmm1],
;                         float scale [xmm2], float r [xmm3], float g [xmm4], float b [xmm5])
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
; -----------------------------------------------------------------------------
render_hud_2d:
    push rbp
    mov  rbp, rsp
    sub  rsp, 96
    mov  [rbp - 72], rbx
    mov  [rbp - 80], r12

    mov  edi, GL_LIGHTING
    call glDisable wrt ..plt
    mov  edi, GL_DEPTH_TEST
    call glDisable wrt ..plt
    mov  edi, GL_FOG
    call glDisable wrt ..plt
    mov  edi, GL_BLEND
    call glEnable wrt ..plt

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
    movss xmm0, [rbp - 4]
    mulss xmm0, [h_half]
    movss [rbp - 12], xmm0      ; cx = W / 2

    ; =========================================================================
    ; 0. IF ON WELCOME BRIEFING (TUT_WELCOME = 0), RENDER FULL BRIEFING OVERLAY
    ; =========================================================================
    cmp  dword [tutorial_stage], TUT_WELCOME
    jne  .hud_dashboard

    ; Centered Welcome Card: 920 x 500
    movss xmm0, [rbp - 12]
    mov   eax, __float32__(460.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    movss [rbp - 40], xmm0      ; wx = cx - 460

    movss xmm1, [rbp - 8]
    mulss xmm1, [h_half]
    mov   eax, __float32__(250.0)
    movd  xmm2, eax
    subss xmm1, xmm2
    movss [rbp - 44], xmm1      ; wy = H/2 - 250

    ; Dark navy card backdrop
    mov  eax, __float32__(0.04)
    movd xmm0, eax
    mov  eax, __float32__(0.09)
    movd xmm1, eax
    mov  eax, __float32__(0.18)
    movd xmm2, eax
    mov  eax, __float32__(0.88)
    movd xmm3, eax
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 40]
    movss xmm1, [rbp - 44]
    mov   eax, __float32__(920.0)
    movd  xmm2, eax
    mov   eax, __float32__(500.0)
    movd  xmm3, eax
    call draw_rect_2d

    ; Golden top accent bar
    movss xmm0, [h_one]
    mov   eax, __float32__(0.78)
    movd  xmm1, eax
    mov   eax, __float32__(0.18)
    movd  xmm2, eax
    movss xmm3, [h_one]
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 40]
    movss xmm1, [rbp - 44]
    mov   eax, __float32__(920.0)
    movd  xmm2, eax
    mov   eax, __float32__(8.0)
    movd  xmm3, eax
    call draw_rect_2d

    ; Header & Subtitle
    lea   rdi, [str_w_hdr]
    movss xmm0, [rbp - 12]
    movss xmm1, [rbp - 44]
    mov   eax, __float32__(24.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(3.1)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.86)
    movd  xmm4, eax
    mov   eax, __float32__(0.22)
    movd  xmm5, eax
    call draw_text_centered

    lea   rdi, [str_w_sub]
    movss xmm0, [rbp - 12]
    movss xmm1, [rbp - 44]
    mov   eax, __float32__(58.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(2.0)
    movd  xmm2, eax
    mov   eax, __float32__(0.35)
    movd  xmm3, eax
    mov   eax, __float32__(0.95)
    movd  xmm4, eax
    movss xmm5, [h_one]
    call draw_text_centered

    %macro W_ROW 6
        lea   rdi, [%1]
        movss xmm0, [rbp - 40]
        mov   eax, __float32__(30.0)
        movd  xmm1, eax
        addss xmm0, xmm1
        movss xmm1, [rbp - 44]
        mov   eax, __float32__(%2)
        movd  xmm2, eax
        addss xmm1, xmm2
        mov   eax, __float32__(%3)
        movd  xmm2, eax
        mov   eax, __float32__(%4)
        movd  xmm3, eax
        mov   eax, __float32__(%5)
        movd  xmm4, eax
        mov   eax, __float32__(%6)
        movd  xmm5, eax
        call  draw_text_shadow
    %endmacro

    W_ROW str_w_1a,  92.0, 2.0, 1.00, 0.72, 0.22
    W_ROW str_w_1b, 114.0, 1.7, 0.92, 0.96, 1.00
    W_ROW str_w_1c, 132.0, 1.7, 0.80, 0.90, 0.98

    W_ROW str_w_2a, 162.0, 2.0, 0.28, 0.96, 0.86
    W_ROW str_w_2b, 184.0, 1.7, 0.92, 0.96, 1.00
    W_ROW str_w_2c, 202.0, 1.7, 0.80, 0.90, 0.98

    W_ROW str_w_3a, 232.0, 2.0, 1.00, 0.55, 0.35
    W_ROW str_w_3b, 254.0, 1.7, 0.92, 0.96, 1.00
    W_ROW str_w_3c, 272.0, 1.7, 0.80, 0.90, 0.98

    W_ROW str_w_4a, 302.0, 2.0, 0.55, 1.00, 0.45
    W_ROW str_w_4b, 324.0, 1.7, 0.92, 0.96, 1.00
    W_ROW str_w_4c, 342.0, 1.7, 0.80, 0.90, 0.98

    ; Bottom CTA Box inside Welcome Card
    mov  eax, __float32__(0.10)
    movd xmm0, eax
    mov  eax, __float32__(0.24)
    movd xmm1, eax
    mov  eax, __float32__(0.36)
    movd xmm2, eax
    mov  eax, __float32__(0.92)
    movd xmm3, eax
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 40]
    mov   eax, __float32__(24.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss xmm1, [rbp - 44]
    mov   eax, __float32__(384.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(872.0)
    movd  xmm2, eax
    mov   eax, __float32__(94.0)
    movd  xmm3, eax
    call draw_rect_2d

    lea   rdi, [str_w_go1]
    movss xmm0, [rbp - 12]
    movss xmm1, [rbp - 44]
    mov   eax, __float32__(404.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(1.85)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.92)
    movd  xmm4, eax
    mov   eax, __float32__(0.22)
    movd  xmm5, eax
    call draw_text_centered

    lea   rdi, [str_w_go2]
    movss xmm0, [rbp - 12]
    movss xmm1, [rbp - 44]
    mov   eax, __float32__(442.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(1.75)
    movd  xmm2, eax
    mov   eax, __float32__(0.55)
    movd  xmm3, eax
    mov   eax, __float32__(0.95)
    movd  xmm4, eax
    movss xmm5, [h_one]
    call draw_text_centered

    jmp  .hud_restore

    ; =========================================================================
    ; 1. TOP-LEFT PANEL: GAME TITLE, SCORE, COMBO & SEALS FED
    ; =========================================================================
.hud_dashboard:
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

    lea  rdi, [str_title]
    mov  eax, __float32__(28.0)
    movd xmm0, eax
    mov  eax, __float32__(24.0)
    movd xmm1, eax
    mov  eax, __float32__(2.0)
    movd xmm2, eax
    movss xmm3, [h_one]
    mov  eax, __float32__(0.78)
    movd xmm4, eax
    mov  eax, __float32__(0.25)
    movd xmm5, eax
    call draw_text_shadow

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
    ; 2. TOP-CENTER: SHIFT TIMER / TUTORIAL BADGE & HUNGRY SEAL COMPASS!
    ; =========================================================================
.top_center:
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

    cmp  dword [tutorial_stage], TUT_DONE
    jge  .chk_zen_clock

    lea   rdi, [str_tut_clock]
    movss xmm0, [rbp - 12]
    mov   eax, __float32__(24.0)
    movd  xmm1, eax
    mov   eax, __float32__(2.1)
    movd  xmm2, eax
    mov   eax, __float32__(0.45)
    movd  xmm3, eax
    movss xmm4, [h_one]
    mov   eax, __float32__(0.55)
    movd  xmm5, eax
    call draw_text_centered
    jmp  .find_nearest_seal

.chk_zen_clock:
    cmp  dword [zen_mode], 0
    je   .draw_shift_clock
    lea  rdi, [str_zen]
    movss xmm0, [rbp - 12]
    mov   eax, __float32__(24.0)
    movd  xmm1, eax
    mov   eax, __float32__(2.2)
    movd  xmm2, eax
    mov   eax, __float32__(0.30)
    movd  xmm3, eax
    movss xmm4, [h_one]
    mov   eax, __float32__(0.85)
    movd  xmm5, eax
    call draw_text_centered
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

.find_nearest_seal:
    lea  rbx, [seals_data]
    xor  ecx, ecx
    xor  r12d, r12d
    mov  eax, __float32__(999999.0)
    movd xmm7, eax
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
    movss [rbp - 16], xmm7

    movss xmm0, [r12 + 0]
    subss xmm0, [bike_x]
    movss xmm1, [r12 + 8]
    subss xmm1, [bike_z]
    call atan2f wrt ..plt
    subss xmm0, [bike_yaw]
    mulss xmm0, [h_rad2deg]
    movss xmm1, [h_zero]
    subss xmm1, xmm0
    movss [rbp - 20], xmm1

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
    movss xmm1, [rbp - 8]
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

    xor  ebx, ebx
.slot_loop:
    cmp  ebx, MAX_POUCH_FISH
    jge  .puffer_hud

    cmp  ebx, [pouch_fish]
    jge  .empty_slot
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
    mov  eax, __float32__(78.0)
    movd xmm2, eax
    addss xmm1, xmm2
    mov  eax, __float32__(1.7)
    movd xmm2, eax
    call draw_text_shadow

    ; =========================================================================
    ; 4. BOTTOM-RIGHT PANEL: SPEEDOMETER, WING STAMINA BAR & CAMERA BADGE
    ; =========================================================================
    movss xmm0, [rbp - 4]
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

    lea  rdi, [str_wings]
    movss xmm0, [rbp - 28]
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss xmm1, [rbp - 24]
    mov   eax, __float32__(42.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(1.55)
    movd  xmm2, eax
    mov   eax, __float32__(0.65)
    movd  xmm3, eax
    mov   eax, __float32__(0.92)
    movd  xmm4, eax
    movss xmm5, [h_one]
    call draw_text_shadow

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
    ; 4B. BOTTOM-CENTER SMART CONTEXTUAL COACH BAR (Live Situation Advisor!)
    ;     Fits cleanly between Bottom-Left (x=360) and Bottom-Right (x=944)!
    ; =========================================================================
    movss xmm0, [rbp - 12]
    mov   eax, __float32__(282.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    movss [rbp - 48], xmm0      ; coach_x = cx - 282 (358..922? Let's use cx - 270 = 370..910!)
    movss xmm0, [rbp - 12]
    mov   eax, __float32__(270.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    movss [rbp - 48], xmm0      ; 370 .. 934 (width 564)

    movss xmm1, [rbp - 8]
    mov   eax, __float32__(86.0)
    movd  xmm2, eax
    subss xmm1, xmm2
    movss [rbp - 52], xmm1      ; coach_y = H - 86

    mov  eax, __float32__(0.05)
    movd xmm0, eax
    mov  eax, __float32__(0.13)
    movd xmm1, eax
    mov  eax, __float32__(0.22)
    movd xmm2, eax
    mov  eax, __float32__(0.76)
    movd xmm3, eax
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 48]
    movss xmm1, [rbp - 52]
    mov   eax, __float32__(564.0)
    movd  xmm2, eax
    mov   eax, __float32__(70.0)
    movd  xmm3, eax
    call draw_rect_2d

    lea   rdi, [str_coach_lbl]
    movss xmm0, [rbp - 48]
    mov   eax, __float32__(12.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss xmm1, [rbp - 52]
    mov   eax, __float32__(8.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(1.55)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.82)
    movd  xmm4, eax
    mov   eax, __float32__(0.24)
    movd  xmm5, eax
    call draw_text_shadow

    ; Select 2-line detailed tactical hint from context_hint_id!
    mov  eax, [context_hint_id]
    cmp  eax, CTX_HINT_SEAGULL_NEAR
    je   .cx_gull
    cmp  eax, CTX_HINT_CRAB_NEAR
    je   .cx_crab
    cmp  eax, CTX_HINT_PUFFER_READY
    je   .cx_puf
    cmp  eax, CTX_HINT_SEAL_READY
    je   .cx_sok
    cmp  eax, CTX_HINT_SEAL_NEED_FISH
    je   .cx_sem
    cmp  eax, CTX_HINT_AIRBORNE
    je   .cx_air
    cmp  eax, CTX_HINT_POUCH_HEAVY
    je   .cx_hvy
    cmp  eax, CTX_HINT_RAMP_AHEAD
    je   .cx_rmp
    cmp  eax, CTX_HINT_TURBO_WATER
    je   .cx_wat

    lea  rbx, [str_cx_def1]
    lea  r12, [str_cx_def2]
    jmp  .cx_render
.cx_gull:
    lea  rbx, [str_cx_gull1]
    lea  r12, [str_cx_gull2]
    jmp  .cx_render
.cx_crab:
    lea  rbx, [str_cx_crab1]
    lea  r12, [str_cx_crab2]
    jmp  .cx_render
.cx_puf:
    lea  rbx, [str_cx_puf1]
    lea  r12, [str_cx_puf2]
    jmp  .cx_render
.cx_sok:
    lea  rbx, [str_cx_s_ok1]
    lea  r12, [str_cx_s_ok2]
    jmp  .cx_render
.cx_sem:
    lea  rbx, [str_cx_s_em1]
    lea  r12, [str_cx_s_em2]
    jmp  .cx_render
.cx_air:
    lea  rbx, [str_cx_air1]
    lea  r12, [str_cx_air2]
    jmp  .cx_render
.cx_hvy:
    lea  rbx, [str_cx_hvy1]
    lea  r12, [str_cx_hvy2]
    jmp  .cx_render
.cx_rmp:
    lea  rbx, [str_cx_rmp1]
    lea  r12, [str_cx_rmp2]
    jmp  .cx_render
.cx_wat:
    lea  rbx, [str_cx_wat1]
    lea  r12, [str_cx_wat2]

.cx_render:
    mov   rdi, rbx
    movss xmm0, [rbp - 48]
    mov   eax, __float32__(12.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss xmm1, [rbp - 52]
    mov   eax, __float32__(27.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(1.5)
    movd  xmm2, eax
    mov   eax, __float32__(0.40)
    movd  xmm3, eax
    movss xmm4, [h_one]
    mov   eax, __float32__(0.92)
    movd  xmm5, eax
    call draw_text_shadow

    mov   rdi, r12
    movss xmm0, [rbp - 48]
    mov   eax, __float32__(12.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    movss xmm1, [rbp - 52]
    mov   eax, __float32__(46.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(1.5)
    movd  xmm2, eax
    mov   eax, __float32__(0.92)
    movd  xmm3, eax
    mov   eax, __float32__(0.96)
    movd  xmm4, eax
    movss xmm5, [h_one]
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
    jmp  .check_tutorial_card

.help_collapsed:
    lea  rdi, [str_f1_show]
    movss xmm0, [rbp - 32]
    mov   eax, __float32__(16.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    mov   eax, __float32__(22.0)
    movd  xmm1, eax
    mov   eax, __float32__(1.75)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.90)
    movd  xmm4, eax
    mov   eax, __float32__(0.40)
    movd  xmm5, eax
    call draw_text_shadow

    ; =========================================================================
    ; 5B. GUIDED 6-STEP HANDS-ON TUTORIAL CARD (TUT_STEP_RIDE .. TUT_STEP_TURBO)
    ;     Fits cleanly at x = 368..874 (width 506, between 352 and 886!), y = 130
    ; =========================================================================
.check_tutorial_card:
    mov  eax, [tutorial_stage]
    cmp  eax, TUT_STEP_RIDE
    jl   .check_banner
    cmp  eax, TUT_STEP_TURBO
    jg   .check_banner

    movss xmm0, [rbp - 12]
    mov   eax, __float32__(272.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    movss [rbp - 56], xmm0      ; tx = cx - 272 (368 on 1280px)

    ; Tutorial Card backdrop + golden top strip
    mov  eax, __float32__(0.04)
    movd xmm0, eax
    mov  eax, __float32__(0.14)
    movd xmm1, eax
    mov  eax, __float32__(0.24)
    movd xmm2, eax
    mov  eax, __float32__(0.84)
    movd xmm3, eax
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 56]
    mov   eax, __float32__(128.0)
    movd  xmm1, eax
    mov   eax, __float32__(506.0)
    movd  xmm2, eax
    mov   eax, __float32__(122.0)
    movd  xmm3, eax
    call draw_rect_2d

    movss xmm0, [h_one]
    mov   eax, __float32__(0.82)
    movd  xmm1, eax
    mov   eax, __float32__(0.18)
    movd  xmm2, eax
    movss xmm3, [h_one]
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 56]
    mov   eax, __float32__(128.0)
    movd  xmm1, eax
    mov   eax, __float32__(506.0)
    movd  xmm2, eax
    mov   eax, __float32__(5.0)
    movd  xmm3, eax
    call draw_rect_2d

    ; "[T] SKIP" badge at top-right of tutorial card
    lea   rdi, [str_t_skip]
    movss xmm0, [rbp - 56]
    mov   eax, __float32__(414.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    mov   eax, __float32__(139.0)
    movd  xmm1, eax
    mov   eax, __float32__(1.6)
    movd  xmm2, eax
    mov   eax, __float32__(0.72)
    movd  xmm3, eax
    mov   eax, __float32__(0.88)
    movd  xmm4, eax
    movss xmm5, [h_one]
    call draw_text_shadow

    ; Dispatch step strings: rbx = hdr, r12 = line1, [rbp-64] = line2, [rbp-88] = goal
    mov  eax, [tutorial_stage]
    cmp  eax, TUT_STEP_RIDE
    je   .ts1
    cmp  eax, TUT_STEP_SCOOP
    je   .ts2
    cmp  eax, TUT_STEP_GLIDE
    je   .ts3
    cmp  eax, TUT_STEP_BELL
    je   .ts4
    cmp  eax, TUT_STEP_DELIVER
    je   .ts5

    ; Step 6
    lea  rbx, [str_t6_hdr]
    lea  r12, [str_t6_l1]
    lea  rax, [str_t6_l2]
    mov  [rbp - 64], rax
    lea  rax, [str_t6_goal]
    mov  [rbp - 88], rax
    jmp  .ts_draw

.ts1:
    lea  rbx, [str_t1_hdr]
    lea  r12, [str_t1_l1]
    lea  rax, [str_t1_l2]
    mov  [rbp - 64], rax
    lea  rax, [str_t1_goal]
    mov  [rbp - 88], rax
    jmp  .ts_draw
.ts2:
    lea  rbx, [str_t2_hdr]
    lea  r12, [str_t2_l1]
    lea  rax, [str_t2_l2]
    mov  [rbp - 64], rax
    lea  rax, [str_t2_goal]
    mov  [rbp - 88], rax
    jmp  .ts_draw
.ts3:
    lea  rbx, [str_t3_hdr]
    lea  r12, [str_t3_l1]
    lea  rax, [str_t3_l2]
    mov  [rbp - 64], rax
    lea  rax, [str_t3_goal]
    mov  [rbp - 88], rax
    jmp  .ts_draw
.ts4:
    lea  rbx, [str_t4_hdr]
    lea  r12, [str_t4_l1]
    lea  rax, [str_t4_l2]
    mov  [rbp - 64], rax
    lea  rax, [str_t4_goal]
    mov  [rbp - 88], rax
    jmp  .ts_draw
.ts5:
    lea  rbx, [str_t5_hdr]
    lea  r12, [str_t5_l1]
    lea  rax, [str_t5_l2]
    mov  [rbp - 64], rax
    cmp  dword [pouch_fish], 0
    jg   .ts5_has_fish
    lea  rax, [str_t5_need]
    mov  [rbp - 88], rax
    jmp  .ts_draw
.ts5_has_fish:
    lea  rax, [str_t5_goal]
    mov  [rbp - 88], rax

.ts_draw:
    mov   rdi, rbx
    movss xmm0, [rbp - 56]
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    mov   eax, __float32__(138.0)
    movd  xmm1, eax
    mov   eax, __float32__(1.85)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.86)
    movd  xmm4, eax
    mov   eax, __float32__(0.22)
    movd  xmm5, eax
    call draw_text_shadow

    mov   rdi, r12
    movss xmm0, [rbp - 56]
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    mov   eax, __float32__(162.0)
    movd  xmm1, eax
    mov   eax, __float32__(1.65)
    movd  xmm2, eax
    mov   eax, __float32__(0.92)
    movd  xmm3, eax
    mov   eax, __float32__(0.97)
    movd  xmm4, eax
    movss xmm5, [h_one]
    call draw_text_shadow

    mov   rdi, [rbp - 64]
    movss xmm0, [rbp - 56]
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    mov   eax, __float32__(182.0)
    movd  xmm1, eax
    mov   eax, __float32__(1.65)
    movd  xmm2, eax
    mov   eax, __float32__(0.85)
    movd  xmm3, eax
    mov   eax, __float32__(0.94)
    movd  xmm4, eax
    movss xmm5, [h_one]
    call draw_text_shadow

    mov   rdi, [rbp - 88]
    movss xmm0, [rbp - 56]
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    mov   eax, __float32__(205.0)
    movd  xmm1, eax
    mov   eax, __float32__(1.72)
    movd  xmm2, eax
    mov   eax, __float32__(0.32)
    movd  xmm3, eax
    movss xmm4, [h_one]
    mov   eax, __float32__(0.78)
    movd  xmm5, eax
    call draw_text_shadow

    ; Tutorial Progress Bar at y = 230
    mov  eax, __float32__(0.18)
    movd xmm0, eax
    mov  eax, __float32__(0.26)
    movd xmm1, eax
    mov  eax, __float32__(0.36)
    movd xmm2, eax
    mov  eax, __float32__(0.95)
    movd xmm3, eax
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 56]
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    mov   eax, __float32__(230.0)
    movd  xmm1, eax
    mov   eax, __float32__(478.0)
    movd  xmm2, eax
    mov   eax, __float32__(10.0)
    movd  xmm3, eax
    call draw_rect_2d

    movss xmm0, [h_one]
    mov   eax, __float32__(0.85)
    movd  xmm1, eax
    mov   eax, __float32__(0.20)
    movd  xmm2, eax
    movss xmm3, [h_one]
    call glColor4f wrt ..plt

    movss xmm2, [tutorial_progress]
    maxss xmm2, [h_zero]
    minss xmm2, [h_one]
    mov   eax, __float32__(478.0)
    movd  xmm3, eax
    mulss xmm2, xmm3
    movss xmm0, [rbp - 56]
    mov   eax, __float32__(14.0)
    movd  xmm1, eax
    addss xmm0, xmm1
    mov   eax, __float32__(230.0)
    movd  xmm1, eax
    mov   eax, __float32__(10.0)
    movd  xmm3, eax
    call draw_rect_2d

    ; =========================================================================
    ; 6. TWO-LINE DETAILED CENTER ACTION CALLOUT BANNER!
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
    cmp  eax, BANNER_TUT_GRADUATE
    je   .b13
    jmp  .check_gameover

.b1:  lea rbx, [str_b_scoop]
      lea r12, [str_bs_scoop]
      jmp .b_draw
.b2:  lea rbx, [str_b_gold]
      lea r12, [str_bs_gold]
      jmp .b_draw
.b3:  lea rbx, [str_b_puffer]
      lea r12, [str_bs_puffer]
      jmp .b_draw
.b4:  lea rbx, [str_b_deliv]
      lea r12, [str_bs_deliv]
      jmp .b_draw
.b5:  lea rbx, [str_b_sky]
      lea r12, [str_bs_sky]
      jmp .b_draw
.b6:  lea rbx, [str_b_order]
      lea r12, [str_bs_order]
      jmp .b_draw
.b7:  lea rbx, [str_b_ring]
      lea r12, [str_bs_ring]
      jmp .b_draw
.b8:  lea rbx, [str_b_whip]
      lea r12, [str_bs_whip]
      jmp .b_draw
.b9:  lea rbx, [str_b_crab]
      lea r12, [str_bs_crab]
      jmp .b_draw
.b10: lea rbx, [str_b_honk]
      lea r12, [str_bs_honk]
      jmp .b_draw
.b11: lea rbx, [str_b_full]
      lea r12, [str_bs_full]
      jmp .b_draw
.b12: lea rbx, [str_b_hydro]
      lea r12, [str_bs_hydro]
      jmp .b_draw
.b13: lea rbx, [str_b_grad]
      lea r12, [str_bs_grad]

.b_draw:
    ; Place banner at y=132 normally, or y=258 if tutorial card is visible!
    ; Center horizontally at cx - 22 (x=618 on 1280px, exact midpoint between 352 and 886!)
    mov   eax, __float32__(132.0)
    cmp   dword [tutorial_stage], TUT_DONE
    jge   .by_ok
    mov   eax, __float32__(258.0)
.by_ok:
    movd  xmm1, eax
    movss [rbp - 60], xmm1

    movss xmm0, [rbp - 12]
    mov   eax, __float32__(22.0)
    movd  xmm2, eax
    subss xmm0, xmm2
    movss [rbp - 64], xmm0      ; banner_cx

    ; Subtle translucent backdrop pill behind 2-line event banner for crisp contrast
    mov  eax, __float32__(0.04)
    movd xmm0, eax
    mov  eax, __float32__(0.10)
    movd xmm1, eax
    mov  eax, __float32__(0.19)
    movd xmm2, eax
    mov  eax, __float32__(0.76)
    movd xmm3, eax
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 64]
    mov   eax, __float32__(258.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    movss xmm1, [rbp - 60]
    mov   eax, __float32__(6.0)
    movd  xmm2, eax
    subss xmm1, xmm2
    mov   eax, __float32__(516.0)
    movd  xmm2, eax
    mov   eax, __float32__(48.0)
    movd  xmm3, eax
    call draw_rect_2d

    mov   rdi, rbx
    movss xmm0, [rbp - 64]
    movss xmm1, [rbp - 60]
    mov   eax, __float32__(2.15)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.92)
    movd  xmm4, eax
    mov   eax, __float32__(0.18)
    movd  xmm5, eax
    call draw_text_centered

    mov   rdi, r12
    movss xmm0, [rbp - 64]
    movss xmm1, [rbp - 60]
    mov   eax, __float32__(22.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(1.38)
    movd  xmm2, eax
    mov   eax, __float32__(0.85)
    movd  xmm3, eax
    mov   eax, __float32__(0.97)
    movd  xmm4, eax
    movss xmm5, [h_one]
    call draw_text_centered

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
    mov  eax, __float32__(0.88)
    movd xmm3, eax
    call glColor4f wrt ..plt

    movss xmm0, [rbp - 12]
    mov   eax, __float32__(310.0)
    movd  xmm1, eax
    subss xmm0, xmm1
    movss xmm1, [rbp - 8]
    mulss xmm1, [h_half]
    mov   eax, __float32__(120.0)
    movd  xmm2, eax
    subss xmm1, xmm2
    movss [rbp - 36], xmm1
    mov   eax, __float32__(620.0)
    movd  xmm2, eax
    mov   eax, __float32__(240.0)
    movd  xmm3, eax
    call draw_rect_2d

    lea   rdi, [str_go_title]
    movss xmm0, [rbp - 12]
    movss xmm1, [rbp - 36]
    mov   eax, __float32__(28.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(3.3)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.85)
    movd  xmm4, eax
    mov   eax, __float32__(0.20)
    movd  xmm5, eax
    call draw_text_centered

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
    movss xmm1, [rbp - 36]
    mov   eax, __float32__(86.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(2.2)
    movd  xmm2, eax
    mov   eax, __float32__(0.30)
    movd  xmm3, eax
    movss xmm4, [h_one]
    mov   eax, __float32__(0.85)
    movd  xmm5, eax
    call draw_text_centered

    lea   rdi, [str_best]
    movss xmm0, [rbp - 12]
    mov   eax, __float32__(100.0)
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
    movss xmm1, [rbp - 36]
    mov   eax, __float32__(190.0)
    movd  xmm2, eax
    addss xmm1, xmm2
    mov   eax, __float32__(1.8)
    movd  xmm2, eax
    movss xmm3, [h_one]
    mov   eax, __float32__(0.82)
    movd  xmm4, eax
    mov   eax, __float32__(0.35)
    movd  xmm5, eax
    call draw_text_centered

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

    mov  rbx, [rbp - 72]
    mov  r12, [rbp - 80]
    mov  rsp, rbp
    pop  rbp
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
