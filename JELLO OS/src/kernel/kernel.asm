org 0x0
bits 16

entry:
    ; setup stack
    mov ax, 0x1000
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0xFFFE

    ; switch to protected mode
    cli
    call EnableA20
    call LoadGDT

    mov eax, cr0
    or al, 1
    mov cr0, eax

    jmp dword 08h:(0x10000 + .pmode)

.pmode:
    [bits 32]
    
    mov ax, 0x10
    mov ds, ax
    mov es, ax                  
    mov ss, ax
    mov esp, 0x90000
    
    ; Initialization and print setup
    mov bl, 0x0F
    call GFX_SetColor
    call GFX_INIT
   

    

    mov bl, 0x04       ; Bright red
    call GFX_SetColor
    
    mov esi, 0x10000 + g_Hello  
    call GFX_PrintString

    mov dl , 0
    mov dh , 1
    call GFX_SetCursor
    mov bl, 0x0A      ; Bright red
    call GFX_SetColor
    mov esi, 0x10000 + g_CP
    call GFX_PrintString




main_kbd_loop:
    in al, 0x64             ; Read status port
    test al, 0x01           ; Is data ready?
    jz main_kbd_loop

    in al, 0x60             ; Read raw scancode

    ; --- SHIFT PRESS CHECKS ---
    cmp al, 0x2A            ; Left Shift Press
    je .shift_down
    cmp al, 0x36            ; Right Shift Press
    je .shift_down

    ; --- SHIFT RELEASE CHECKS ---
    cmp al, 0xAA            ; Left Shift Release
    je .shift_up
    cmp al, 0xB6            ; Right Shift Release
    je .shift_up

    ; --- IGNORE OTHER KEY RELEASES ---
    test al, 0x80           ; Is it a key release?
    jnz main_kbd_loop

    ; --- BACKSPACE ---
    cmp al, 0x0E
    je .do_backspace

    ; --- NUMBERS (1-0) ---
    cmp al, 0x02
    je .print_1
    cmp al, 0x03
    je .print_2
    cmp al, 0x04
    je .print_3
    cmp al, 0x05
    je .print_4
    cmp al, 0x06
    je .print_5
    cmp al, 0x07
    je .print_6
    cmp al, 0x08
    je .print_7
    cmp al, 0x09
    je .print_8
    cmp al, 0x0A
    je .print_9
    cmp al, 0x0B
    je .print_0

    ; --- LETTERS (A-Z) ---
    cmp al, 0x1E
    je .print_a
    cmp al, 0x30
    je .print_b
    cmp al, 0x2E
    je .print_c
    cmp al, 0x20
    je .print_d
    cmp al, 0x12
    je .print_e
    cmp al, 0x21
    je .print_f
    cmp al, 0x22
    je .print_g
    cmp al, 0x23
    je .print_h
    cmp al, 0x17
    je .print_i
    cmp al, 0x24
    je .print_j
    cmp al, 0x25
    je .print_k
    cmp al, 0x26
    je .print_l
    cmp al, 0x32
    je .print_m
    cmp al, 0x31
    je .print_n
    cmp al, 0x18
    je .print_o
    cmp al, 0x19
    je .print_p
    cmp al, 0x10
    je .print_q
    cmp al, 0x13
    je .print_r
    cmp al, 0x1F
    je .print_s
    cmp al, 0x14
    je .print_t
    cmp al, 0x16
    je .print_u
    cmp al, 0x2F
    je .print_v
    cmp al, 0x11
    je .print_w
    cmp al, 0x2D
    je .print_x
    cmp al, 0x15
    je .print_y
    cmp al, 0x2C
    je .print_z

    ; --- SPACE ---
    cmp al, 0x39
    je .print_space
    ; --- Enter ---
    cmp al, 0x1C
    je Exshell

    jmp main_kbd_loop       ; Ignore all other keys

.shift_down:
    mov byte [shift_flag], 1
    jmp main_kbd_loop

.shift_up:
    mov byte [shift_flag], 0
    jmp main_kbd_loop

.do_backspace:
    call GFX_Backspace

    
    jmp main_kbd_loop

; --- NUMBER HANDLERS (Unshifted / Shifted) ---
.print_1:
    mov al, '1'
    cmp byte [shift_flag], 1
    jne .do_print
    mov al, '!'
    jmp .do_print
.print_2:
    mov al, '2'
    cmp byte [shift_flag], 1
    jne .do_print
    mov al, '@'
    jmp .do_print
.print_3:
    mov al, '3'
    cmp byte [shift_flag], 1
    jne .do_print
    mov al, '#'
    jmp .do_print
.print_4:
    mov al, '4'
    cmp byte [shift_flag], 1
    jne .do_print
    mov al, '$'
    jmp .do_print
.print_5:
    mov al, '5'
    cmp byte [shift_flag], 1
    jne .do_print
    mov al, '%'
    jmp .do_print
.print_6:
    mov al, '6'
    cmp byte [shift_flag], 1
    jne .do_print
    mov al, '^'
    jmp .do_print
.print_7:
    mov al, '7'
    cmp byte [shift_flag], 1
    jne .do_print
    mov al, '&'
    jmp .do_print
.print_8:
    mov al, '8'
    cmp byte [shift_flag], 1
    jne .do_print
    mov al, '*'
    jmp .do_print
.print_9:
    mov al, '9'
    cmp byte [shift_flag], 1
    jne .do_print
    mov al, '('
    jmp .do_print
.print_0:
    mov al, '0'
    cmp byte [shift_flag], 1
    jne .do_print
    mov al, ')'
    jmp .do_print

; --- LETTER HANDLERS ---
.print_a:
    mov al, 'a'
    jmp .do_print
.print_b:
    mov al, 'b'
    jmp .do_print
.print_c:
    mov al, 'c'
    jmp .do_print
.print_d:
    mov al, 'd'
    jmp .do_print
.print_e:
    mov al, 'e'
    jmp .do_print
.print_f:
    mov al, 'f'
    jmp .do_print
.print_g:
    mov al, 'g'
    jmp .do_print
.print_h:
    mov al, 'h'
    jmp .do_print
.print_i:
    mov al, 'i'
    jmp .do_print
.print_j:
    mov al, 'j'
    jmp .do_print
.print_k:
    mov al, 'k'
    jmp .do_print
.print_l:
    mov al, 'l'
    jmp .do_print
.print_m:
    mov al, 'm'
    jmp .do_print
.print_n:
    mov al, 'n'
    jmp .do_print
.print_o:
    mov al, 'o'
    jmp .do_print
.print_p:
    mov al, 'p'
    jmp .do_print
.print_q:
    mov al, 'q'
    jmp .do_print
.print_r:
    mov al, 'r'
    jmp .do_print
.print_s:
    mov al, 's'
    jmp .do_print
.print_t:
    mov al, 't'
    jmp .do_print
.print_u:
    mov al, 'u'
    jmp .do_print
.print_v:
    mov al, 'v'
    jmp .do_print
.print_w:
    mov al, 'w'
    jmp .do_print
.print_x:
    mov al, 'x'
    jmp .do_print
.print_y:
    mov al, 'y'
    jmp .do_print
.print_z:
    mov al, 'z'
    jmp .do_print
.print_space:
    mov al, ' '
    jmp .do_print

.do_print:
    ; Convert lowercase letters to uppercase if Shift is held
    cmp byte [shift_flag], 1
    jne .output_char
    cmp al, 'a'
    jb .output_char
    cmp al, 'z'
    ja .output_char
    sub al, 0x20            ; Convert 'a'-'z' to 'A'-'Z'

.output_char:
    mov bl, 0x0A            ; Bright green text color
    call GFX_SetColor
    call GFX_PrintChar      ; Prints character and advances cursor

    jmp main_kbd_loop       ; Loop back for next input

Exshell:
    call execute_shell_command

EnableA20:
    [bits 16]
    call A20WaitInput
    mov al, KbdControllerDisableKeyboard
    out KbdControllerCommandPort, al

    call A20WaitInput
    mov al, KbdControllerReadCtrlOutputPort
    out KbdControllerCommandPort, al

    call A20WaitOutput
    in al, KbdControllerDataPort
    push eax

    call A20WaitInput
    mov al, KbdControllerWriteCtrlOutputPort
    out KbdControllerCommandPort, al
    
    call A20WaitInput
    pop eax
    or al, 2
    out KbdControllerDataPort, al

    call A20WaitInput
    mov al, KbdControllerEnableKeyboard
    out KbdControllerCommandPort, al

    call A20WaitInput
    ret

A20WaitInput:
    [bits 16]
    in al, KbdControllerCommandPort
    test al, 2
    jnz A20WaitInput
    ret

A20WaitOutput:
    [bits 16]
    in al, KbdControllerCommandPort
    test al, 1
    jz A20WaitOutput
    ret

LoadGDT:
    [bits 16]
    lgdt [g_GDTDesc]
    ret

KbdControllerDataPort               equ 0x60
KbdControllerCommandPort            equ 0x64
KbdControllerDisableKeyboard        equ 0xAD
KbdControllerEnableKeyboard         equ 0xAE
KbdControllerReadCtrlOutputPort     equ 0xD0
KbdControllerWriteCtrlOutputPort    equ 0xD1

ScreenBuffer                        equ 0xB8000

g_GDT:      ; NULL descriptor
            dq 0

            ; 32-bit code segment
            dw 0FFFFh
            dw 0
            db 0
            db 10011010b
            db 11001111b
            db 0

            ; 32-bit data segment
            dw 0FFFFh
            dw 0
            db 0
            db 10010010b
            db 11001111b
            db 0

g_GDTDesc:  dw g_GDTDesc - g_GDT - 1
            dd 0x10000 + g_GDT

shift_flag: db 0

g_Hello:    db "Welcome to Jello OS (32 bit mode)", 0
g_CP:       db "32/>", 0

%include "sys/drivers/grap_driver.asm"
%include "sys/shell.asm"
