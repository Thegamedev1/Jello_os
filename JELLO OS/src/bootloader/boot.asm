org 0x7C00
bits 16


%define ENDL 0x0D, 0x0A


;
; FAT12 header
; 
jmp short start
nop

bdb_oem:                    db 'MSWIN4.1'           ; 8 bytes
bdb_bytes_per_sector:       dw 512
bdb_sectors_per_cluster:    db 1
bdb_reserved_sectors:       dw 1
bdb_fat_count:              db 2
bdb_dir_entries_count:      dw 0E0h
bdb_total_sectors:          dw 2880                 ; 2880 * 512 = 1.44MB
bdb_media_descriptor_type:  db 0F0h                 ; F0 = 3.5" floppy disk
bdb_sectors_per_fat:        dw 9                    ; 9 sectors/fat
bdb_sectors_per_track:      dw 18
bdb_heads:                  dw 2
bdb_hidden_sectors:         dd 0
bdb_large_sector_count:     dd 0

; extended boot record
ebr_drive_number:           db 0                    ; 0x00 floppy, 0x80 hdd
                            db 0                    ; reserved
ebr_signature:              db 29h
ebr_volume_id:              db 12h, 34h, 56h, 78h   ; serial number
ebr_volume_label:           db 'JELLO OS   '        ; 11 bytes, padded with spaces
ebr_system_id:              db 'FAT12   '           ; 8 bytes

;
; Code goes here
;

start:
    jmp main


;
; Prints a string to the screen
; Params:
;   - ds:si points to string
;
puts:
    push si
    push ax
    push bx

.loop:
    lodsb               ; loads next character in al
    or al, al           ; verify if next character is null?
    jz .done

    mov ah, 0x0E        ; call bios interrupt
    mov bh, 0           ; set page number to 0
    int 0x10

    jmp .loop

.done:
    pop bx
    pop ax
    pop si    
    ret
    

main:
    mov ax, 0
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00

    mov [ebr_drive_number], dl  ; Store boot drive number from BIOS

    mov si, msg_load
    call puts

    call load_root_dir
    mov si, file_kernel_bin
    call search_file

    cli                         ; disable interrupts
    hlt


;
; Error handlers
;

floppy_error:
    mov si, msg_read_failed
    call puts
    jmp wait_key_and_reboot

wait_key_and_reboot:
    mov ah, 0
    int 16h                     ; wait for keypress
    jmp 0FFFFh:0                ; reboot

.halt:
    cli
    hlt


;
; Disk routines
;

lba_to_chs:
    push ax
    push dx

    xor dx, dx                          ; dx = 0
    div word [bdb_sectors_per_track]    ; ax = LBA / SectorsPerTrack, dx = LBA % SectorsPerTrack

    inc dx                              ; sector number (1-based)
    mov cx, dx                          ; cx = sector

    xor dx, dx                          ; dx = 0
    div word [bdb_heads]                ; ax = cylinder, dx = head
    mov dh, dl                          ; dh = head
    mov ch, al                          ; ch = cylinder (lower 8 bits)
    shl ah, 6
    or cl, ah                           ; put upper 2 bits of cylinder in CL

    pop ax
    mov dl, al                          ; restore DL
    pop ax
    ret


disk_read:
    push ax                             ; save registers
    push bx
    push cx
    push dx
    push di

    mov dl, [ebr_drive_number]          ; Ensure correct drive number is always used

    push cx                             ; temporarily save CL
    call lba_to_chs                     ; compute CHS
    pop ax                              ; AL = number of sectors to read
    
    mov ah, 02h
    mov di, 3                           ; retry count

.retry:
    pusha
    stc
    int 13h
    jnc .done

    popa
    call disk_reset

    dec di
    test di, di
    jnz .retry

.fail:
    jmp floppy_error

.done:
    popa

    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    ret


disk_reset:
    pusha
    mov ah, 0
    stc
    int 13h
    jc floppy_error
    popa
    ret


load_root_dir:
    mov ax, 19
    mov cl, 14
    mov bx, 0x7E00
    call disk_read
    ret

load_fat:
    mov ax, 1                           ; FAT starts at LBA 1
    mov cl, 9                           ; Read 9 sectors
    mov bx, 0x7E00                      ; Read into scratch buffer
    call disk_read
    ret

file_kernel_bin:        db 'KERNEL  BIN'

search_file:
    mov cx, [bdb_dir_entries_count]
    mov di, 0x7E00
.loop:
    push cx                             ; Preserve outer loop counter
    push si
    push di
    mov cx, 11
    rep cmpsb
    pop di
    pop si
    pop cx                              ; Restore outer loop counter
    je .found
    add di, 32
    loop .loop
    jmp floppy_error

.found:
    mov ax, [di + 26]                   ; Get starting cluster number
    mov [kernel_cluster], ax

    call load_fat                       ; Load FAT table into 0x7E00

    mov ax, 0x1000                      ; Kernel load segment address
    mov es, ax
    mov bx, 0

.load_kernel_loop:
    mov ax, [kernel_cluster]
    add ax, 31                          ; Convert cluster to LBA (LBA = cluster + 31)
    mov cl, 1                           ; Read 1 sector per cluster
    call disk_read

    add bx, 512                         ; Advance destination offset
    jnc .no_es_inc                      ; Handle 64KB boundary wrap if necessary
    mov ax, es
    add ax, 0x1000
    mov es, ax
.no_es_inc:

    mov ax, [kernel_cluster]
    call get_next_cluster
    mov [kernel_cluster], ax

    cmp ax, 0x0FF8                      ; FAT12 EOF marker check (>= 0x0FF8)
    jb .load_kernel_loop

    jmp 0x1000:0x0000                   ; Jump to loaded kernel

get_next_cluster:
    push bx
    push cx

    mov cx, ax
    mov bx, ax
    shr bx, 1                           ; cluster / 2
    add ax, bx                          ; cluster * 1.5
    mov bx, 0x7E00                      ; FAT buffer offset
    add bx, ax
    mov ax, [bx]                        ; Read 16-bit word from FAT buffer

    test cx, 1                          ; Determine odd/even cluster
    jnz .odd
.even:
    and ax, 0x0FFF                      ; Even cluster: keep lower 12 bits
    jmp .done
.odd:
    shr ax, 4                           ; Odd cluster: shift right 4 bits
.done:
    pop cx
    pop bx
    ret

msg_load:               db 'LOADING KERNEL...', ENDL, 0
msg_read_failed:        db 'Read from disk failed!', ENDL, 0
kernel_cluster:         dw 0

times 510-($-$$) db 0
dw 0AA55h