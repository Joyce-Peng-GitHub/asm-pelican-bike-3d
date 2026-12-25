; =============================================================================
; main.asm - X11 + GLX Windowing, OpenGL 3D Lighting & Fog Setup, Event Loop,
;            Monotonic Frame Timing & CLI --demo / --screenshot Support
; Pure Intel-syntax x86-64 NASM Assembly
; =============================================================================
default rel
%define IN_MAIN

%include "constants.inc"
%include "state.inc"

; libc / POSIX
extern fprintf
extern fopen
extern fwrite
extern fclose
extern malloc
extern free
extern strcmp
extern atoi
extern stderr
extern clock_gettime
extern nanosleep

; X11
extern XOpenDisplay
extern XCloseDisplay
extern XDefaultRootWindow
extern XCreateColormap
extern XCreateWindow
extern XStoreName
extern XMapWindow
extern XDestroyWindow
extern XPending
extern XNextEvent
extern XLookupKeysym
extern XInternAtom
extern XSetWMProtocols
extern XSync
extern XkbSetDetectableAutoRepeat

; OpenGL & GLX
extern glXChooseVisual
extern glXCreateContext
extern glXMakeCurrent
extern glXSwapBuffers
extern glXDestroyContext
extern glViewport
extern glClearColor
extern glClear
extern glEnable
extern glShadeModel
extern glBlendFunc
extern glLightfv
extern glColorMaterial
extern glFogi
extern glFogf
extern glFogfv
extern glFinish
extern glReadBuffer
extern glPixelStorei
extern glReadPixels

section .bss
    alignb 16
    global win_width, win_height, world_time, frame_dt, game_running
    global key_up, key_down, key_left, key_right, key_jump, key_scoop
    global jump_pressed, spit_pressed, turbo_pressed, bell_pressed
    global trick_pressed, cam_pressed, mode_pressed, reset_pressed, tut_pressed
    global help_visible, autopilot_on

    win_width           resd 1
    win_height          resd 1
    world_time          resd 1
    frame_dt            resd 1
    game_running        resd 1

    key_up              resd 1
    key_down            resd 1
    key_left            resd 1
    key_right           resd 1
    key_jump            resd 1
    key_scoop           resd 1
    jump_pressed        resd 1
    spit_pressed        resd 1
    turbo_pressed       resd 1
    bell_pressed        resd 1
    trick_pressed       resd 1
    cam_pressed         resd 1
    mode_pressed        resd 1
    reset_pressed       resd 1
    tut_pressed         resd 1
    help_visible        resd 1
    autopilot_on        resd 1

    x_display           resq 1
    x_window            resq 1
    glx_ctx             resq 1
    wm_delete_atom      resq 1

    ts_prev             resq 2
    ts_now              resq 2
    ts_sleep            resq 2

    x_event_buf         resb SIZEOF_XEVENT
    x_swa_buf           resb SIZEOF_XSETWINATTR

    screenshot_path     resq 1
    max_run_frames      resd 1
    cur_frame_num       resd 1
    xkb_supported       resd 1

section .data
    align 16
    win_title           db "PELICAN PEDAL EXPRESS 3D - Pure Intel x86-64 Assembly", 0
    atom_wm_del_str     db "WM_DELETE_WINDOW", 0
    err_no_x11          db "Error: Failed to open X11 display (check DISPLAY).", 10, 0
    err_no_glx          db "Error: Failed to find suitable OpenGL GLX visual.", 10, 0

    arg_demo            db "--demo", 0
    arg_shot            db "--screenshot", 0
    arg_frames          db "--frames", 0
    arg_cam             db "--cam", 0
    arg_tut             db "--tut", 0
    ppm_mode_wb         db "wb", 0
    ppm_header_fmt      db "P6", 10, "%d %d", 10, "255", 10, 0

    ; GLX Visual attribute lists
    align 16
    glx_attr_msaa       dd GLX_RGBA, GLX_DOUBLEBUFFER, GLX_DEPTH_SIZE, 24, \
                           GLX_SAMPLE_BUFFERS, 1, GLX_SAMPLES, 4, 0
    glx_attr_fallback   dd GLX_RGBA, GLX_DOUBLEBUFFER, GLX_DEPTH_SIZE, 16, 0

    ; OpenGL Sun Lighting & Sky Fog parameters
    align 16
    light0_pos          dd 0.45, 0.86, 0.35, 0.0    ; Warm directional sunlight
    light0_amb          dd 0.45, 0.48, 0.54, 1.0
    light0_dif          dd 0.96, 0.93, 0.85, 1.0
    fog_sky_col         dd 0.48, 0.80, 0.98, 1.0

    m_fovy              dd 58.0
    m_znear             dd 0.18
    m_zfar              dd 260.0
    m_fixed_dt          dd 0.0166667
    m_nsec_scale        dd 1.0e-9

section .text
    global main

; -----------------------------------------------------------------------------
; Helper: save_screenshot_ppm(const char *path [rdi], int w [esi], int h [edx])
; Reads OpenGL RGB framebuffer and writes top-to-bottom binary P6 PPM image.
; -----------------------------------------------------------------------------
save_screenshot_ppm:
    push rbp
    mov  rbp, rsp
    sub  rsp, 64
    mov  [rbp - 40], rbx
    mov  [rbp - 48], r12
    mov  [rbp - 56], r13
    mov  [rbp - 64], r14

    mov  [rbp - 8],  rdi        ; path
    mov  r12d, esi              ; w
    mov  r13d, edx              ; h

    call glFinish wrt ..plt
    mov  edi, 0x0405            ; GL_BACK
    call glReadBuffer wrt ..plt
    mov  edi, GL_PACK_ALIGNMENT
    mov  esi, 1
    call glPixelStorei wrt ..plt

    ; row_bytes = w * 3, total = row_bytes * h
    imul ebx, r12d, 3           ; row_bytes
    mov  eax, ebx
    imul eax, r13d
    movsxd rdi, eax
    call malloc wrt ..plt
    test rax, rax
    jz   .shot_exit
    mov  r14, rax               ; pixel buffer

    xor  edi, edi
    xor  esi, esi
    mov  edx, r12d
    mov  ecx, r13d
    mov  r8d, GL_RGB
    mov  r9d, GL_UNSIGNED_BYTE
    sub  rsp, 16
    mov  [rsp], r14             ; 7th arg on stack!
    call glReadPixels wrt ..plt
    add  rsp, 16

    mov  rdi, [rbp - 8]
    lea  rsi, [ppm_mode_wb]
    call fopen wrt ..plt
    test rax, rax
    jz   .shot_free
    mov  [rbp - 16], rax        ; FILE*

    mov  rdi, rax
    lea  rsi, [ppm_header_fmt]
    mov  edx, r12d
    mov  ecx, r13d
    xor  eax, eax
    call fprintf wrt ..plt

    ; Write rows top-to-bottom (OpenGL y=0 is bottom row)
    mov  ecx, r13d
    dec  ecx
    mov  [rbp - 20], ecx
.row_wr:
    mov  ecx, [rbp - 20]
    cmp  ecx, 0
    jl   .shot_close

    movsxd rax, ecx
    movsxd rdx, ebx
    imul rax, rdx
    lea  rdi, [r14 + rax]       ; ptr
    mov  rsi, 1
    ; rdx already row_bytes
    mov  rcx, [rbp - 16]
    call fwrite wrt ..plt

    dec  dword [rbp - 20]
    jmp  .row_wr

.shot_close:
    mov  rdi, [rbp - 16]
    call fclose wrt ..plt

.shot_free:
    mov  rdi, r14
    call free wrt ..plt

.shot_exit:
    mov  rbx, [rbp - 40]
    mov  r12, [rbp - 48]
    mov  r13, [rbp - 56]
    mov  r14, [rbp - 64]
    mov  rsp, rbp
    pop  rbp
    ret

; -----------------------------------------------------------------------------
; Helper: handle_key_event(unsigned long keysym [rdi], int is_press [esi])
; -----------------------------------------------------------------------------
handle_key_event:
    ; Normalize uppercase ASCII A-Z -> lowercase a-z
    cmp  rdi, 'A'
    jb   .dispatch
    cmp  rdi, 'Z'
    ja   .dispatch
    add  rdi, 32

.dispatch:
    cmp  rdi, XK_Escape
    jne  .k_up
    test esi, esi
    jz   .k_done
    mov  dword [game_running], 0
    ret

.k_up:
    cmp  rdi, 'w'
    je   .set_up
    cmp  rdi, XK_Up
    jne  .k_down
.set_up:
    mov  [key_up], esi
    ret

.k_down:
    cmp  rdi, 's'
    je   .set_dn
    cmp  rdi, XK_Down
    jne  .k_left
.set_dn:
    mov  [key_down], esi
    ret

.k_left:
    cmp  rdi, 'a'
    je   .set_lt
    cmp  rdi, XK_Left
    jne  .k_right
.set_lt:
    mov  [key_left], esi
    ret

.k_right:
    cmp  rdi, 'd'
    je   .set_rt
    cmp  rdi, XK_Right
    jne  .k_jump
.set_rt:
    mov  [key_right], esi
    ret

.k_jump:
    cmp  rdi, XK_space
    jne  .k_scoop
    test esi, esi
    jz   .rel_jump
    cmp  dword [key_jump], 0
    jne  .rel_jump
    mov  dword [jump_pressed], 1
.rel_jump:
    mov  [key_jump], esi
    ret

.k_scoop:
    cmp  rdi, 'j'
    je   .set_sc
    cmp  rdi, XK_Shift_L
    je   .set_sc
    cmp  rdi, XK_Shift_R
    jne  .k_spit
.set_sc:
    mov  [key_scoop], esi
    ret

.k_spit:
    cmp  rdi, 'k'
    je   .set_sp
    cmp  rdi, 'f'
    je   .set_sp
    cmp  rdi, XK_Return
    jne  .k_turbo
.set_sp:
    test esi, esi
    jz   .k_done
    mov  dword [spit_pressed], 1
    ret

.k_turbo:
    cmp  rdi, 'l'
    je   .set_tb
    cmp  rdi, XK_Control_L
    je   .set_tb
    cmp  rdi, XK_Control_R
    jne  .k_bell
.set_tb:
    test esi, esi
    jz   .k_done
    mov  dword [turbo_pressed], 1
    ret

.k_bell:
    cmp  rdi, 'b'
    jne  .k_trick
    test esi, esi
    jz   .k_done
    mov  dword [bell_pressed], 1
    ret

.k_trick:
    cmp  rdi, 'q'
    je   .set_tr
    cmp  rdi, 'e'
    jne  .k_cam
.set_tr:
    test esi, esi
    jz   .k_done
    mov  dword [trick_pressed], 1
    ret

.k_cam:
    cmp  rdi, 'c'
    jne  .k_mode
    test esi, esi
    jz   .k_done
    mov  dword [cam_pressed], 1
    ret

.k_mode:
    cmp  rdi, 'm'
    jne  .k_reset
    test esi, esi
    jz   .k_done
    mov  dword [mode_pressed], 1
    ret

.k_reset:
    cmp  rdi, 'r'
    jne  .k_tut
    test esi, esi
    jz   .k_done
    mov  dword [reset_pressed], 1
    ret

.k_tut:
    cmp  rdi, 't'
    jne  .k_help
    test esi, esi
    jz   .k_done
    mov  dword [tut_pressed], 1
    ret

.k_help:
    cmp  rdi, XK_F1
    je   .tog_help
    cmp  rdi, 'h'
    jne  .k_tab
.tog_help:
    test esi, esi
    jz   .k_done
    xor  dword [help_visible], 1
    ret

.k_tab:
    cmp  rdi, XK_Tab
    jne  .k_done
    test esi, esi
    jz   .k_done
    xor  dword [autopilot_on], 1

.k_done:
    ret

; -----------------------------------------------------------------------------
; int main(int argc [edi], char **argv [rsi])
; -----------------------------------------------------------------------------
main:
    push rbp
    mov  rbp, rsp
    sub  rsp, 64
    mov  [rbp - 32], rbx
    mov  [rbp - 40], r12
    mov  [rbp - 48], r13
    mov  [rbp - 56], r14

    mov  r12d, edi              ; argc
    mov  r13,  rsi              ; argv

    mov  dword [win_width],  INIT_WIN_WIDTH
    mov  dword [win_height], INIT_WIN_HEIGHT
    mov  dword [help_visible], 1
    mov  dword [autopilot_on], 0
    mov  dword [tutorial_stage], TUT_WELCOME
    mov  qword [screenshot_path], 0
    mov  dword [max_run_frames], 0

    ; --- Parse CLI Arguments (--demo, --screenshot <file>, --frames <N>, --cam <0..2>, --tut <0..7>) ---
    mov  ebx, 1
.arg_loop:
    cmp  ebx, r12d
    jge  .args_done

    mov  rdi, [r13 + rbx * 8]
    lea  rsi, [arg_demo]
    call strcmp wrt ..plt
    test eax, eax
    jnz  .chk_arg_shot
    mov  dword [autopilot_on], 1
    mov  dword [tutorial_stage], TUT_DONE
    inc  ebx
    jmp  .arg_loop

.chk_arg_shot:
    mov  rdi, [r13 + rbx * 8]
    lea  rsi, [arg_shot]
    call strcmp wrt ..plt
    test eax, eax
    jnz  .chk_arg_frames
    inc  ebx
    cmp  ebx, r12d
    jge  .args_done
    mov  rax, [r13 + rbx * 8]
    mov  [screenshot_path], rax
    cmp  dword [max_run_frames], 0
    jne  .shot_fr_ok
    mov  dword [max_run_frames], 60
.shot_fr_ok:
    inc  ebx
    jmp  .arg_loop

.chk_arg_frames:
    mov  rdi, [r13 + rbx * 8]
    lea  rsi, [arg_frames]
    call strcmp wrt ..plt
    test eax, eax
    jnz  .chk_arg_cam
    inc  ebx
    cmp  ebx, r12d
    jge  .args_done
    mov  rdi, [r13 + rbx * 8]
    call atoi wrt ..plt
    mov  [max_run_frames], eax
    inc  ebx
    jmp  .arg_loop

.chk_arg_cam:
    mov  rdi, [r13 + rbx * 8]
    lea  rsi, [arg_cam]
    call strcmp wrt ..plt
    test eax, eax
    jnz  .chk_arg_tut
    inc  ebx
    cmp  ebx, r12d
    jge  .args_done
    mov  rdi, [r13 + rbx * 8]
    call atoi wrt ..plt
    mov  [cam_mode], eax
    inc  ebx
    jmp  .arg_loop

.chk_arg_tut:
    mov  rdi, [r13 + rbx * 8]
    lea  rsi, [arg_tut]
    call strcmp wrt ..plt
    test eax, eax
    jnz  .arg_nxt
    inc  ebx
    cmp  ebx, r12d
    jge  .args_done
    mov  rdi, [r13 + rbx * 8]
    call atoi wrt ..plt
    mov  [tutorial_stage], eax
.arg_nxt:
    inc  ebx
    jmp  .arg_loop

.args_done:
    ; =========================================================================
    ; 1. OPEN X11 DISPLAY & CREATE 4x-MSAA OPENGL GLX WINDOW
    ; =========================================================================
    xor  edi, edi
    call XOpenDisplay wrt ..plt
    test rax, rax
    jnz  .dpy_ok
    mov  rdi, [stderr]
    lea  rsi, [err_no_x11]
    xor  eax, eax
    call fprintf wrt ..plt
    mov  eax, 1
    jmp  .exit_main

.dpy_ok:
    mov  [x_display], rax

    ; Enable detectable auto-repeat so held keys don't emit fake KeyRelease!
    mov  rdi, rax
    mov  esi, 1
    lea  rdx, [xkb_supported]
    call XkbSetDetectableAutoRepeat wrt ..plt

    ; Choose GLX Visual (use non-MSAA when capturing --screenshot so Mesa D3D12 glReadPixels reads directly; 4x MSAA for interactive play!)
    cmp  qword [screenshot_path], 0
    jne  .try_std_vis
    mov  rdi, [x_display]
    xor  esi, esi
    lea  rdx, [glx_attr_msaa]
    call glXChooseVisual wrt ..plt
    test rax, rax
    jnz  .vis_ok

.try_std_vis:
    mov  rdi, [x_display]
    xor  esi, esi
    lea  rdx, [glx_attr_fallback]
    call glXChooseVisual wrt ..plt
    test rax, rax
    jnz  .vis_ok

    mov  rdi, [stderr]
    lea  rsi, [err_no_glx]
    xor  eax, eax
    call fprintf wrt ..plt
    mov  eax, 1
    jmp  .exit_main

.vis_ok:
    mov  r14, rax               ; XVisualInfo*

    mov  rdi, [x_display]
    call XDefaultRootWindow wrt ..plt
    mov  rbx, rax               ; root Window

    ; Create Colormap
    mov  rdi, [x_display]
    mov  rsi, rbx
    mov  rdx, [r14 + XVISINFO_VISUAL_OFF]
    mov  ecx, AllocNone
    call XCreateColormap wrt ..plt

    ; Populate XSetWindowAttributes
    mov  [x_swa_buf + XSWATTR_COLORMAP_OFF], rax
    mov  qword [x_swa_buf + XSWATTR_EVENT_MASK_OFF], X11_EVENT_MASK

    ; XCreateWindow(dpy, root, 0, 0, w, h, 0, depth, InputOutput, visual, mask, &swa)
    mov  rdi, [x_display]
    mov  rsi, rbx
    xor  edx, edx
    xor  ecx, ecx
    mov  r8d, [win_width]
    mov  r9d, [win_height]
    sub  rsp, 48                ; 6 stack args (48 bytes -> preserves 16-byte stack alignment!)
    mov  qword [rsp + 0], 0
    mov  eax, [r14 + XVISINFO_DEPTH_OFF]
    mov  [rsp + 8], rax
    mov  qword [rsp + 16], InputOutput
    mov  rax, [r14 + XVISINFO_VISUAL_OFF]
    mov  [rsp + 24], rax
    mov  qword [rsp + 32], X11_ATTR_MASK
    lea  rax, [x_swa_buf]
    mov  [rsp + 40], rax
    call XCreateWindow wrt ..plt
    add  rsp, 48
    mov  [x_window], rax

    ; Set Window Title & WM_DELETE_WINDOW close protocol
    mov  rdi, [x_display]
    mov  rsi, [x_window]
    lea  rdx, [win_title]
    call XStoreName wrt ..plt

    mov  rdi, [x_display]
    lea  rsi, [atom_wm_del_str]
    xor  edx, edx
    call XInternAtom wrt ..plt
    mov  [wm_delete_atom], rax

    mov  rdi, [x_display]
    mov  rsi, [x_window]
    lea  rdx, [wm_delete_atom]
    mov  ecx, 1
    call XSetWMProtocols wrt ..plt

    mov  rdi, [x_display]
    mov  rsi, [x_window]
    call XMapWindow wrt ..plt

    ; Wait until X server / compositor maps the window (MapNotify = 19)
    mov  rdi, [x_display]
    xor  esi, esi
    call XSync wrt ..plt
.wait_map:
    mov  rdi, [x_display]
    lea  rsi, [x_event_buf]
    call XNextEvent wrt ..plt
    cmp  dword [x_event_buf + XEVENT_TYPE_OFF], 19 ; MapNotify
    jne  .wait_map
    ; Brief 40ms compositor settle so XWayland backing buffer is viewable
    mov  qword [ts_sleep + 0], 0
    mov  qword [ts_sleep + 8], 40000000
    lea  rdi, [ts_sleep]
    xor  esi, esi
    call nanosleep wrt ..plt

    ; Create & Activate GLX OpenGL Context
    mov  rdi, [x_display]
    mov  rsi, r14
    xor  edx, edx
    mov  ecx, 1
    call glXCreateContext wrt ..plt
    mov  [glx_ctx], rax

    mov  rdi, [x_display]
    mov  rsi, [x_window]
    mov  rdx, rax
    call glXMakeCurrent wrt ..plt

    ; =========================================================================
    ; 2. CONFIGURE OPENGL 3D LIGHTING, DEPTH, MSAA & COASTAL HORIZON FOG
    ; =========================================================================
    mov  edi, GL_DEPTH_TEST
    call glEnable wrt ..plt
    mov  edi, GL_NORMALIZE
    call glEnable wrt ..plt
    mov  edi, GL_MULTISAMPLE
    call glEnable wrt ..plt
    mov  edi, GL_SMOOTH
    call glShadeModel wrt ..plt

    mov  edi, GL_SRC_ALPHA
    mov  esi, GL_ONE_MINUS_SRC_ALPHA
    call glBlendFunc wrt ..plt

    mov  edi, GL_LIGHTING
    call glEnable wrt ..plt
    mov  edi, GL_LIGHT0
    call glEnable wrt ..plt

    mov  edi, GL_LIGHT0
    mov  esi, GL_AMBIENT
    lea  rdx, [light0_amb]
    call glLightfv wrt ..plt

    mov  edi, GL_LIGHT0
    mov  esi, GL_DIFFUSE
    lea  rdx, [light0_dif]
    call glLightfv wrt ..plt

    mov  edi, GL_COLOR_MATERIAL
    call glEnable wrt ..plt
    mov  edi, GL_FRONT_AND_BACK
    mov  esi, GL_AMBIENT_AND_DIFFUSE
    call glColorMaterial wrt ..plt

    mov  edi, GL_FOG
    call glEnable wrt ..plt
    mov  edi, GL_FOG_MODE
    mov  esi, GL_LINEAR
    call glFogi wrt ..plt
    mov  edi, GL_FOG_COLOR
    lea  rsi, [fog_sky_col]
    call glFogfv wrt ..plt
    mov  edi, GL_FOG_START
    mov  eax, __float32__(105.0)
    movd xmm0, eax
    call glFogf wrt ..plt
    mov  edi, GL_FOG_END
    mov  eax, __float32__(235.0)
    movd xmm0, eax
    call glFogf wrt ..plt

    movss xmm0, [fog_sky_col + 0]
    movss xmm1, [fog_sky_col + 4]
    movss xmm2, [fog_sky_col + 8]
    movss xmm3, [fog_sky_col + 12]
    call glClearColor wrt ..plt

    ; Initialize 3D Island World & Gameplay Session
    mov  ebx, [cam_mode]        ; preserve --cam CLI override if passed!
    call init_world_layout
    call reset_game_session
    mov  [cam_mode], ebx

    mov  edi, CLOCK_MONOTONIC
    lea  rsi, [ts_prev]
    call clock_gettime wrt ..plt

    mov  dword [game_running], 1
    mov  dword [cur_frame_num], 0

    ; =========================================================================
    ; 3. MAIN 60-FPS GAME & RENDERING LOOP
    ; =========================================================================
.main_loop:
    cmp  dword [game_running], 0
    je   .cleanup

    ; --- Drain X11 Event Queue ---
.evt_loop:
    mov  rdi, [x_display]
    call XPending wrt ..plt
    test eax, eax
    jz   .events_done

    mov  rdi, [x_display]
    lea  rsi, [x_event_buf]
    call XNextEvent wrt ..plt

    mov  eax, [x_event_buf + XEVENT_TYPE_OFF]
    cmp  eax, KeyPress
    je   .on_keypress
    cmp  eax, KeyRelease
    je   .on_keyrelease
    cmp  eax, ConfigureNotify
    je   .on_configure
    cmp  eax, ClientMessage
    je   .on_client_msg
    jmp  .evt_loop

.on_keypress:
    lea  rdi, [x_event_buf]
    xor  esi, esi
    call XLookupKeysym wrt ..plt
    mov  rdi, rax
    mov  esi, 1
    call handle_key_event
    jmp  .evt_loop

.on_keyrelease:
    lea  rdi, [x_event_buf]
    xor  esi, esi
    call XLookupKeysym wrt ..plt
    mov  rdi, rax
    xor  esi, esi
    call handle_key_event
    jmp  .evt_loop

.on_configure:
    mov  eax, [x_event_buf + XCONFIG_WIDTH_OFF]
    cmp  eax, 64
    jl   .evt_loop
    mov  [win_width], eax
    mov  eax, [x_event_buf + XCONFIG_HEIGHT_OFF]
    cmp  eax, 64
    jl   .evt_loop
    mov  [win_height], eax
    jmp  .evt_loop

.on_client_msg:
    mov  rax, [x_event_buf + XCLIENT_DATA_L_OFF]
    cmp  rax, [wm_delete_atom]
    jne  .evt_loop
    mov  dword [game_running], 0
    jmp  .evt_loop

.events_done:
    ; --- Compute Delta Time (fixed 1/60s when capturing deterministic --screenshot) ---
    cmp  qword [screenshot_path], 0
    je   .real_clock
    movss xmm0, [m_fixed_dt]
    jmp  .dt_ready

.real_clock:
    mov  edi, CLOCK_MONOTONIC
    lea  rsi, [ts_now]
    call clock_gettime wrt ..plt

    mov  rax, [ts_now + 0]
    sub  rax, [ts_prev + 0]
    cvtsi2ss xmm0, rax

    mov  rax, [ts_now + 8]
    sub  rax, [ts_prev + 8]
    cvtsi2ss xmm1, rax
    mulss xmm1, [m_nsec_scale]
    addss xmm0, xmm1

    mov  rax, [ts_now + 0]
    mov  [ts_prev + 0], rax
    mov  rax, [ts_now + 8]
    mov  [ts_prev + 8], rax

.dt_ready:
    movss [frame_dt], xmm0
    movss xmm1, [world_time]
    addss xmm1, xmm0
    movss [world_time], xmm1

    ; --- Step Gameplay & Physics ---
    call update_gameplay

    ; --- Render 3D Scene ---
    xor  edi, edi
    xor  esi, esi
    mov  edx, [win_width]
    mov  ecx, [win_height]
    call glViewport wrt ..plt

    mov  edi, (GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT)
    call glClear wrt ..plt

    cvtsi2ss xmm1, [win_width]
    cvtsi2ss xmm2, [win_height]
    divss    xmm1, xmm2         ; aspect
    movss    xmm0, [m_fovy]
    movss    xmm2, [m_znear]
    movss    xmm3, [m_zfar]
    call setup_perspective

    movss xmm0, [cam_x]
    movss xmm1, [cam_y]
    movss xmm2, [cam_z]
    movss xmm3, [cam_look_x]
    movss xmm4, [cam_look_y]
    movss xmm5, [cam_look_z]
    call setup_lookat

    ; Position Sun Light in World Space AFTER View Matrix!
    mov  edi, GL_LIGHT0
    mov  esi, GL_POSITION
    lea  rdx, [light0_pos]
    call glLightfv wrt ..plt

    call render_world_3d
    call render_entities_3d
    call render_pelican_and_bike
    call render_beak_fpv_overlay
    call render_hud_2d

    ; --- Optional Frame Limit / Screenshot Capture ---
    inc  dword [cur_frame_num]
    mov  eax, [max_run_frames]
    test eax, eax
    jz   .swap_bufs
    cmp  [cur_frame_num], eax
    jl   .swap_bufs

    mov  rdi, [screenshot_path]
    test rdi, rdi
    jz   .stop_after_frames
    mov  esi, [win_width]
    mov  edx, [win_height]
    call save_screenshot_ppm
.stop_after_frames:
    mov  dword [game_running], 0

.swap_bufs:
    mov  rdi, [x_display]
    mov  rsi, [x_window]
    call glXSwapBuffers wrt ..plt

    ; Light 2ms sleep cap only if VSync isn't throttling (keeps CPU cool)
    cmp  qword [screenshot_path], 0
    jne  .main_loop
    mov  qword [ts_sleep + 0], 0
    mov  qword [ts_sleep + 8], 2000000
    lea  rdi, [ts_sleep]
    xor  esi, esi
    call nanosleep wrt ..plt
    jmp  .main_loop

    ; =========================================================================
    ; 4. CLEAN SHUTDOWN
    ; =========================================================================
.cleanup:
    mov  rdi, [x_display]
    xor  esi, esi
    xor  edx, edx
    call glXMakeCurrent wrt ..plt

    mov  rdi, [x_display]
    mov  rsi, [glx_ctx]
    call glXDestroyContext wrt ..plt

    mov  rdi, [x_display]
    mov  rsi, [x_window]
    call XDestroyWindow wrt ..plt

    mov  rdi, [x_display]
    call XCloseDisplay wrt ..plt

    xor  eax, eax

.exit_main:
    mov  rbx, [rbp - 32]
    mov  r12, [rbp - 40]
    mov  r13, [rbp - 48]
    mov  r14, [rbp - 56]
    mov  rsp, rbp
    pop  rbp
    ret

section .note.GNU-stack noalloc noexec nowrite progbits
