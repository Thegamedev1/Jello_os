[bits 32]
execute_shell_command:
    ; 1. Read the command FIRST before we print anything and mess up cursor_x!
    movzx ecx, byte [cursor_x]
    sub ecx, 4
    jle .empty_command          ; If they just hit Enter without typing, skip

    ; Copy text from screen to RAM buffer
    mov esi, 0xB8000 + (1 * 160) + (4 * 2)
    mov edi, 0x10000 + user_cmd_buffer

.copy_loop:
    mov al, [esi]
    mov [edi], al
    add esi, 2
    inc edi
    loop .copy_loop

    mov byte [edi], 0           ; Null-terminate the string

    ; 2. Now it is safe to clear the old output on row 3
    mov dl, 0
    mov dh, 3
    call GFX_SetCursor
    mov esi, 0x10000 + g_del_str
    call GFX_PrintString

    ; 3. Compare with "help"
    mov esi, 0x10000 + user_cmd_buffer
    mov edi, 0x10000 + str_help_cmd_target
    call StrCompareCustom
    jc .trigger_help_menu       ; Match!

    mov esi, 0x10000 + user_cmd_buffer
    mov edi, 0x10000 + str_hello_cmd_target
    call StrCompareCustom
    jc .trigger_hello      ; Match!

    ; 4. If no match, print Unknown Command
    mov dl, 0
    mov dh, 3
    call GFX_SetCursor
    mov bl, 0x0C                ; Light red text for error
    call GFX_SetColor
    mov esi, 0x10000 + g_unkown
    call GFX_PrintString
    jmp reset_shell_line

.trigger_help_menu:
    mov dl, 0
    mov dh, 3
    call GFX_SetCursor
    mov bl, 0x0A                ; Bright green text
    call GFX_SetColor
    mov esi, 0x10000 + g_help
    call GFX_PrintString
    jmp reset_shell_line

.trigger_hello:
    mov dl, 0
    mov dh, 3
    call GFX_SetCursor
    mov bl, 0x0A                ; Bright green text
    call GFX_SetColor
    mov esi, 0x10000 + g_hello_msg
    call GFX_PrintString
    jmp reset_shell_line

.empty_command:
    jmp reset_shell_line

reset_shell_line:
    ; Erase what the user typed on row 1
    mov dl, 4
    mov dh, 1
    call GFX_SetCursor
    mov esi, 0x10000 + g_del_str
    call GFX_PrintString
    
    ; Put cursor back to row 1, col 4 to accept next command
    mov dl, 4
    mov dh, 1
    call GFX_SetCursor
    jmp main_kbd_loop

StrCompareCustom:
.s_loop:
    mov al, [esi]
    mov bl, [edi]
    cmp al, bl
    jne .s_not_equal
    test al, al
    jz .s_equal
    inc esi
    inc edi
    jmp .s_loop
.s_not_equal:
    clc             ; Clear carry flag (No match)
    ret
.s_equal:
    stc             ; Set carry flag (Match!)
    ret

; Removed section directives to prevent flat binary memory alignment issues
user_cmd_buffer:     times 32 db 0
str_help_nc:         db 0
str_help_cmd_target: db "help", 0
g_help:              db "Commands: help,hello", 0
str_hello_cmd_target: db "hello", 0
g_hello_msg:          db "Hello there! Welcome to Jello OS, A 32 bit operating system, i hope you like it :)", 0
g_unkown:            db "unknown command", 0
g_del_str:           db "                                                                                                                                                       ", 0