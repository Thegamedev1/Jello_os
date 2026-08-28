[bits 32]

; --- Driver State Variables ---
cursor_x      db 0
cursor_y      db 0
current_attr  db 0x0F   ; 0x0F = Black background with bright white text

; ==========================================
; GFX_INIT
; Initializes the display driver and clears the screen
; ==========================================
GFX_INIT:
    call GFX_EnableHardwareCursor
    call ClearScreenWithColor
    ret

; ==========================================
; GFX_EnableHardwareCursor
; Configures standard blinking hardware cursor scanlines
; ==========================================
GFX_EnableHardwareCursor:
    push dx
    push ax

    ; Set Cursor Start Scanline (Index 0x0A, scanline 14)
    mov dx, 0x3D4
    mov al, 0x0A
    out dx, al
    mov dx, 0x3D5
    mov al, 0x0E        ; Enable cursor + start line 14
    out dx, al

    ; Set Cursor End Scanline (Index 0x0B, scanline 15)
    mov dx, 0x3D4
    mov al, 0x0B
    out dx, al
    mov dx, 0x3D5
    mov al, 0x0F        ; End line 15 (bottom underline block)
    out dx, al

    pop ax
    pop dx
    ret

; ==========================================
; GFX_UpdateHardwareCursor
; Moves hardware cursor to match (cursor_x, cursor_y)
; ==========================================
GFX_UpdateHardwareCursor:
    push eax
    push edx
    push ebx

    ; Linear position = (cursor_y * 80) + cursor_x
    movzx eax, byte [cursor_y]
    imul eax, eax, 80
    movzx ebx, byte [cursor_x]
    add eax, ebx
    mov ebx, eax

    ; Send low byte of cursor position
    mov dx, 0x3D4
    mov al, 0x0F
    out dx, al
    mov dx, 0x3D5
    mov al, bl
    out dx, al

    ; Send high byte of cursor position
    mov dx, 0x3D4
    mov al, 0x0E
    out dx, al
    mov dx, 0x3D5
    mov al, bh
    out dx, al

    pop ebx
    pop edx
    pop eax
    ret

; ==========================================
; GFX_Backspace
; Moves cursor backward 1 space and clears character
; ==========================================
GFX_Backspace:
    push eax
    push edx
    push edi

    ; Check if we can move back on current line
    cmp byte [cursor_x], 0
    jne .dec_x
    
    ; Check if we can move back to previous line
    cmp byte [cursor_y], 0
    je .done                    ; Cannot backspace beyond top-left corner (0,0)

    dec byte [cursor_y]
    mov byte [cursor_x], 79
    jmp .erase

.dec_x:
    dec byte [cursor_x]

.erase:
    ; Calculate offset: ((cursor_y * 80) + cursor_x) * 2
    movzx edx, byte [cursor_y]
    imul edx, edx, 80
    movzx eax, byte [cursor_x]
    add edx, eax
    shl edx, 1
    mov edi, 0xB8000
    add edi, edx

    ; Overwrite character with space ' '
    mov byte [edi], ' '
    mov ah, [current_attr]
    mov [edi + 1], ah

    call GFX_UpdateHardwareCursor

.done:
    pop edi
    pop edx
    pop eax
    ret

; ==========================================
; ClearScreenWithColor
; Clears the 80x25 text mode screen using current_attr
; ==========================================
ClearScreenWithColor:
    push edi
    push ecx
    push eax

    mov edi, 0xB8000
    mov ecx, 2000
    
    mov ah, [current_attr]  ; Set background/text attribute in AH
    mov al, 0x20            ; Set space character in AL
    rep stosw               ; Fill screen buffer

    mov byte [cursor_x], 0
    mov byte [cursor_y], 0
    call GFX_UpdateHardwareCursor

    pop eax
    pop ecx
    pop edi
    ret

; ==========================================
; GFX_SetColor
; Input: BL = Color attribute
; ==========================================
GFX_SetColor:
    mov [current_attr], bl
    ret

; ==========================================
; GFX_SetCursor
; Input: DL = Column (X: 0-79), DH = Row (Y: 0-24)
; ==========================================
GFX_SetCursor:
    mov [cursor_x], dl
    mov [cursor_y], dh
    call GFX_UpdateHardwareCursor
    ret

; ==========================================
; GFX_PrintChar
; Input: AL = ASCII character to print
; ==========================================
GFX_PrintChar:
    push edi
    push edx
    push eax

    ; Calculate memory offset: 0xB8000 + ((cursor_y * 80) + cursor_x) * 2
    movzx edx, byte [cursor_y]
    imul edx, edx, 80
    movzx eax, byte [cursor_x]
    add edx, eax
    shl edx, 1                  ; Multiply by 2 (char + attribute)
    mov edi, 0xB8000
    add edi, edx

    ; Write character byte and color attribute byte
    pop eax                     ; Restore character from stack
    push eax
    mov [edi], al               ; Write character byte
    mov ah, [current_attr]      ; Load current color attribute
    mov [edi + 1], ah           ; Write attribute byte

    ; Advance cursor position
    inc byte [cursor_x]
    cmp byte [cursor_x], 80
    jge .newline
    jmp .done

.newline:
    mov byte [cursor_x], 0
    inc byte [cursor_y]

.done:
    call GFX_UpdateHardwareCursor
    pop eax
    pop edx
    pop edi
    ret

; ==========================================
; GFX_PrintString
; Input: ESI = Pointer to null-terminated string
; ==========================================
GFX_PrintString:
    push esi
    push eax

.print_loop:
    lodsb                       ; Load next character into AL, increment ESI
    or al, al                   ; Check for null terminator (0)
    jz .done_string

    call GFX_PrintChar          ; Print character
    jmp .print_loop

.done_string:
    pop eax
    pop esi
    ret

; ==========================================
; GFX_DrawPixel
; Input: DL = X coordinate (0-79)
;        DH = Y coordinate (0-24)
;        BL = Color byte
; ==========================================
GFX_DrawPixel:
    push edi
    push edx
    push eax

    ; Calculate memory offset: 0xB8000 + ((Y * 80) + X) * 2
    movzx eax, dh               ; Y coordinate
    imul eax, eax, 80
    movzx edx, dl               ; X coordinate
    add eax, edx
    shl eax, 1                  ; Multiply by 2
    mov edi, 0xB8000
    add edi, eax

    ; Direct write: full block character + color attribute
    mov byte [edi], 0xDB        ; Full solid block character (█)
    mov [edi + 1], bl           ; Write color directly into video memory

    pop eax
    pop edx
    pop edi
    ret