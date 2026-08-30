; Reads a specific row from the screen into a buffer
; Input: EAX = row number (0 to 24), EDI = destination buffer pointer
ReadSpecificScreenRow:
    push esi
    push ecx
    push edx

    ; Calculate row offset: row_number * 160
    mov edx, 160
    mul edx             ; EAX = EAX * 160
    mov esi, 0xB8000
    add esi, eax        ; ESI now points to the start of the target row

    mov ecx, 80         ; Max columns per row

.read_loop:
    mov al, [esi]       ; Read ASCII character
    mov [edi], al       ; Store in buffer
    inc edi
    add esi, 2          ; Skip color attribute byte
    loop .read_loop

    mov byte [edi], 0   ; Null-terminate buffer
    pop edx
    pop ecx
    pop esi
    ret