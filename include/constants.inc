; =============================================================================
; PELICAN PEDAL EXPRESS 3D - Shared Constants (Intel x86-64 NASM)
; =============================================================================

%ifndef CONSTANTS_INC
%define CONSTANTS_INC

; --- Window Defaults ---
%define INIT_WIN_WIDTH              1280
%define INIT_WIN_HEIGHT             720

; --- X11 Constants & Offsets (verified for Linux x86-64 Xlib) ---
%define KeyPress                    2
%define KeyRelease                  3
%define DestroyNotify               17
%define ConfigureNotify             22
%define ClientMessage               33

%define KeyPressMask                0x00000001
%define KeyReleaseMask              0x00000002
%define ExposureMask                0x00008000
%define StructureNotifyMask         0x00020000
%define X11_EVENT_MASK              (KeyPressMask | KeyReleaseMask | ExposureMask | StructureNotifyMask)

%define InputOutput                 1
%define AllocNone                   0
%define CWEventMask                 0x0800
%define CWColormap                  0x2000
%define X11_ATTR_MASK               (CWColormap | CWEventMask)

%define SIZEOF_XEVENT               192
%define XEVENT_TYPE_OFF             0
%define XKEY_STATE_OFF              80
%define XKEY_KEYCODE_OFF            84
%define XCONFIG_WIDTH_OFF           56
%define XCONFIG_HEIGHT_OFF          60
%define XCLIENT_DATA_L_OFF          56

%define SIZEOF_XSETWINATTR          112
%define XSWATTR_EVENT_MASK_OFF      72
%define XSWATTR_COLORMAP_OFF        96

%define XVISINFO_VISUAL_OFF         0
%define XVISINFO_SCREEN_OFF         16
%define XVISINFO_DEPTH_OFF          20

; --- X11 KeySyms ---
%define XK_Tab                      0xff09
%define XK_Return                   0xff0d
%define XK_Escape                   0xff1b
%define XK_space                    0x0020
%define XK_Left                     0xff51
%define XK_Up                       0xff52
%define XK_Right                    0xff53
%define XK_Down                     0xff54
%define XK_F1                       0xffbe
%define XK_Shift_L                  0xffe1
%define XK_Shift_R                  0xffe2
%define XK_Control_L                0xffe3
%define XK_Control_R                0xffe4

; --- GLX Constants ---
%define GLX_RGBA                    4
%define GLX_DOUBLEBUFFER            5
%define GLX_DEPTH_SIZE              12
%define GLX_SAMPLE_BUFFERS          100000
%define GLX_SAMPLES                 100001

; --- OpenGL Constants ---
%define GL_DEPTH_BUFFER_BIT         0x00000100
%define GL_COLOR_BUFFER_BIT         0x00004000

%define GL_LINES                    0x0001
%define GL_LINE_LOOP                0x0002
%define GL_LINE_STRIP               0x0003
%define GL_TRIANGLES                0x0004
%define GL_TRIANGLE_STRIP           0x0005
%define GL_TRIANGLE_FAN             0x0006
%define GL_QUADS                    0x0007

%define GL_SRC_ALPHA                0x0302
%define GL_ONE_MINUS_SRC_ALPHA      0x0303
%define GL_FRONT_AND_BACK           0x0408
%define GL_LINE_SMOOTH              0x0b20
%define GL_CULL_FACE                0x0b44
%define GL_LIGHTING                 0x0b50
%define GL_COLOR_MATERIAL           0x0b57
%define GL_FOG                      0x0b60
%define GL_FOG_START                0x0b63
%define GL_FOG_END                  0x0b64
%define GL_FOG_MODE                 0x0b65
%define GL_FOG_COLOR                0x0b66
%define GL_DEPTH_TEST               0x0b71
%define GL_NORMALIZE                0x0ba1
%define GL_BLEND                    0x0be2
%define GL_PACK_ALIGNMENT           0x0d05

%define GL_AMBIENT                  0x1200
%define GL_DIFFUSE                  0x1201
%define GL_SPECULAR                 0x1202
%define GL_POSITION                 0x1203
%define GL_UNSIGNED_BYTE            0x1401
%define GL_SHININESS                0x1601
%define GL_AMBIENT_AND_DIFFUSE      0x1602
%define GL_MODELVIEW                0x1700
%define GL_PROJECTION               0x1701
%define GL_RGB                      0x1907
%define GL_SMOOTH                   0x1d01
%define GL_LINEAR                   0x2601
%define GL_LIGHT0                   0x4000
%define GL_LIGHT1                   0x4001
%define GL_POLYGON_OFFSET_FILL      0x8037
%define GL_MULTISAMPLE              0x809d

; --- POSIX Clock ---
%define CLOCK_MONOTONIC             1

; --- Gameplay & Entity Pool Limits ---
%define MAX_POUCH_FISH              8
%define MAX_RAMPS                   10
%define RAMP_STRIDE                 32

%define MAX_RINGS                   10
%define RING_STRIDE                 32

%define MAX_FISH                    44
%define FISH_STRIDE                 32

%define FISH_TYPE_SARDINE           0
%define FISH_TYPE_GOLDEN            1
%define FISH_TYPE_PUFFER            2
%define FISH_TYPE_DROPPED           3

%define MAX_SEALS                   6
%define SEAL_STRIDE                 32

%define MAX_PROJ                    12
%define PROJ_STRIDE                 32

%define MAX_FOES                    12
%define FOE_STRIDE                  48
%define FOE_TYPE_CRAB               0
%define FOE_TYPE_SEAGULL            1

%define MAX_PARTICLES               160
%define PART_STRIDE                 48

%define MAX_PROPS                   40
%define PROP_STRIDE                 24
%define PROP_TYPE_PALM              0
%define PROP_TYPE_UMBRELLA          1
%define PROP_TYPE_BOLLARD           2

; --- Camera Modes ---
%define CAM_CHASE                   0
%define CAM_SIDE_ACTION             1
%define CAM_BEAK_FPV                2

; --- Banner Event IDs ---
%define BANNER_NONE                 0
%define BANNER_SCOOP                1
%define BANNER_GOLDEN_SCOOP         2
%define BANNER_PUFFER_JET           3
%define BANNER_DELIVERY             4
%define BANNER_SKY_DELIVERY         5
%define BANNER_ORDER_DONE           6
%define BANNER_WIND_RING            7
%define BANNER_TAILWHIP             8
%define BANNER_CRAB_BONK            9
%define BANNER_HONK_DEFLECT         10
%define BANNER_POUCH_FULL           11
%define BANNER_HYDROPLANE           12
%define BANNER_TUT_GRADUATE         13

; --- Interactive Tutorial Stages ---
%define TUT_WELCOME                 0
%define TUT_STEP_RIDE               1
%define TUT_STEP_SCOOP              2
%define TUT_STEP_GLIDE              3
%define TUT_STEP_BELL               4
%define TUT_STEP_DELIVER            5
%define TUT_STEP_TURBO              6
%define TUT_DONE                    7

; --- Smart Contextual Coach Hint IDs ---
%define CTX_HINT_DEFAULT            0
%define CTX_HINT_SEAGULL_NEAR       1
%define CTX_HINT_CRAB_NEAR          2
%define CTX_HINT_PUFFER_READY       3
%define CTX_HINT_SEAL_READY         4
%define CTX_HINT_SEAL_NEED_FISH     5
%define CTX_HINT_AIRBORNE           6
%define CTX_HINT_POUCH_HEAVY        7
%define CTX_HINT_RAMP_AHEAD         8
%define CTX_HINT_TURBO_WATER        9

%endif
