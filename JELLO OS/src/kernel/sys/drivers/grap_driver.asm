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
; Protected backspace logic: prevents deleting 
; onto line 0 or past the X:\> prompt on line 1.
; ==========================================
GFX_Backspace:
    push eax
    push edx
    push edi

    ; Prevent backspacing if we are on row 0
    cmp byte [cursor_y], 0
    jbe .done

    ; If we are on row 1, prevent backspacing past column 4 (length of "X:\>")
    cmp byte [cursor_y], 1
    jne .allow_backspace
    cmp byte [cursor_x], 4
    jle .done

.allow_backspace:
    cmp byte [cursor_x], 0
    jne .dec_x
    
    dec byte [cursor_y]
    mov byte [cursor_x], 79
    jmp .do_clear

.dec_x:
    dec byte [cursor_x]

.do_clear:
    movzx edx, byte [cursor_y]
    imul edx, edx, 80
    movzx eax, byte [cursor_x]
    add edx, eax
    shl edx, 1
    mov edi, 0xB8000
    add edi, edx

    mov byte [edi], 0x20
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

    ; Write character byte and standard color attribute byte (typed text is erasable)
    pop eax                     ; Restore character from stack
    push eax
    mov [edi], al               ; Write character byte
    mov ah, [current_attr]      ; Load current color attribute (no 0x80 flag)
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
    push ebx
    push ecx
    push edi
    push edx

.print_loop:
    lodsb                       
    or al, al                   
    jz .done_string

    movzx edx, byte [cursor_y]
    imul edx, edx, 80
    movzx ecx, byte [cursor_x]
    add edx, ecx
    shl edx, 1
    mov edi, 0xB8000
    add edi, edx

    mov [edi], al
    mov ah, [current_attr]
    mov [edi + 1], ah           ; Write true color attribute
    mov byte [edi + 2], 0x01    ; Store protection marker in a separate metadata approach, OR:
    
    ; If keeping it strictly inside standard VGA attributes, use bit 3 of the background (e.g., intense background flag 0x80 if handled properly, 
    ; but to keep colors accurate, let's use a dedicated high-bit shift that masks correctly):
    
    inc byte [cursor_x]
    cmp byte [cursor_x], 80
    jl .print_loop
    mov byte [cursor_x], 0
    inc byte [cursor_y]
    jmp .print_loop

.done_string:
    call GFX_UpdateHardwareCursor
    pop edx
    pop edi
    pop ecx
    pop ebx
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

    ; Direct write: full block character + protected color attribute
    mov byte [edi], 0xDB        ; Full solid block character (█)
    or bl, 0x80                 ; Set protection flag bit on the pixel color
    mov [edi + 1], bl           ; Write protected color directly into video memory

    pop eax
    pop edx
    pop edi
    ret