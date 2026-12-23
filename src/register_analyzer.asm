; =============================================================================
; Program: Register and Memory Operations Analyzer (register_analyzer.asm)
; Course:  Assembly Programming - Assignment 2
; Target:  x86-64 (Windows 64-bit, NASM syntax, SASM IDE)
; =============================================================================

default rel

section .data
    ; Part 1, Section A: General-purpose register test data
    value_a     dq 100                  ; 64-bit signed/unsigned integer (8 bytes)
    value_b     dq 250                  ; 64-bit signed/unsigned integer (8 bytes)
    value_c     dq 500                  ; 64-bit signed/unsigned integer (8 bytes)
    byte_data   db 0x3A                 ; 8-bit byte (1 byte)  = 58 decimal
    word_data   dw 0x1234               ; 16-bit word (2 bytes) = 4660 decimal

    ; Part 2, Section B: Array of five 64-bit integers (8 bytes per element)
    numbers     dq 10, 20, 30, 40, 50

    ; Part 4: Bitwise operation operands (8-bit bytes)
    bit_a       db 0x3C                 ; 0011 1100b = 60 decimal
    bit_b       db 0x0F                 ; 0000 1111b = 15 decimal

section .bss
    ; Part 2, Section B: Storage for values retrieved via memory addressing modes
    direct_val   resq 1                 ; Task 1: direct memory addressing (numbers[0])
    indirect_val resq 1                 ; Task 2: register indirect addressing (numbers[0])
    indexed_val  resq 1                 ; Task 3: based-indexed addressing (numbers[2])
    elem_second  resq 1                 ; Task 4: displacement addressing (numbers[1])
    elem_third   resq 1                 ; Task 4: displacement + indexed (numbers[2])
    elem_fifth   resq 1                 ; Task 4: displacement + indexed (numbers[4])

    ; Part 4: Storage for 8-bit bitwise operation results
    and_result   resb 1                 ; bit_a AND bit_b (expected 0x0C)
    or_result    resb 1                 ; bit_a OR  bit_b (expected 0x3F)
    xor_result   resb 1                 ; bit_a XOR bit_b (expected 0x33)
    not_result   resb 1                 ; NOT bit_a       (expected 0xC3)

section .text
global main

main:
    push rbp                            ; preserve non-volatile RBP (Windows x64 ABI)
    mov  rbp, rsp                       ; establish stack frame pointer
    push rbx                            ; preserve non-volatile RBX (Windows x64 ABI)

    ; =========================================================================
    ; PART 1: REGISTER OPERATIONS AND ORGANIZATION
    ; =========================================================================

    ; -------------------------------------------------------------------------
    ; Part 1A, Task 1: Register Assignment
    ; Load declared .data variables into general-purpose registers of matching size
    ; -------------------------------------------------------------------------
part1_assign:
    mov  rax, qword [value_a]           ; RAX = 100 (0x64)
    mov  rbx, qword [value_b]           ; RBX = 250 (0xFA)
    mov  rcx, qword [value_c]           ; RCX = 500 (0x1F4)
    mov  al,  byte [byte_data]          ; AL  = 0x3A (low 8 bits of RAX updated)
    xor  rdx, rdx                       ; clear RDX before 16-bit write to DX
    mov  dx,  word [word_data]          ; DX  = 0x1234

    ; -------------------------------------------------------------------------
    ; Part 1A, Task 2: Register Relationships (64 / 32 / 16 / 8-bit sub-registers)
    ; -------------------------------------------------------------------------
part1_relations:
    ; Steps 1-2: Load 64-bit pattern into RAX and inspect RAX/EAX/AX/AH/AL
    mov  rax, 0x123456789ABCDEF0
bp_rax_init:
    nop                                 ; RAX = 0x123456789ABCDEF0

    ; Steps 3-4: Modify AL (8-bit write preserves upper 56 bits of RAX)
    mov  al,  0x55
bp_rax_al:
    nop                                 ; RAX = 0x123456789ABCDE55

    ; Steps 5-6: Modify AX (16-bit write preserves upper 48 bits of RAX)
    mov  ax,  0x1122
bp_rax_ax:
    nop                                 ; RAX = 0x123456789ABC1122

    ; Steps 7-8: Modify EAX (32-bit write zero-extends, clearing upper 32 bits of RAX)
    mov  eax, 0xAABBCCDD
bp_rax_eax:
    nop                                 ; RAX = 0x00000000AABBCCDD

    ; Demonstrate relationships for RBX, RCX, and RDX families
    mov  rbx, 0x1122334455667788
    mov  bh,  0xAA                      ; RBX = 0x112233445566AA88 (bits 8..15)
    mov  bl,  0xBB                      ; RBX = 0x112233445566AABB (bits 0..7)

    mov  rcx, 0x1122334455667788
    mov  cx,  0xBEEF                    ; RCX = 0x112233445566BEEF (bits 0..15)

    mov  rdx, 0x1122334455667788
    mov  edx, 0xCAFEBABE                ; RDX = 0x00000000CAFEBABE (upper 32 bits cleared)

    ; Note: Segment registers (CS, DS, SS, ES) are observed conceptually only
    ; and are intentionally not modified in 64-bit mode.

    ; =========================================================================
    ; PART 2: ADDRESSING MODES
    ; =========================================================================

    ; -------------------------------------------------------------------------
    ; Part 2A: Register and Immediate Addressing
    ; Syntax: mov destination, source
    ; -------------------------------------------------------------------------
part2_reg_imm:
    mov  rax, rbx                       ; register addressing (src=RBX, dst=RAX)
    mov  rcx, 100                       ; immediate addressing (src=100, dst=RCX)
    mov  rdx, 0x1234                    ; immediate addressing (src=0x1234, dst=RDX)

    ; -------------------------------------------------------------------------
    ; Part 2B: Memory Addressing (numbers dq 10, 20, 30, 40, 50; elem size = 8)
    ; -------------------------------------------------------------------------
part2_memory:
    ; Task 1: Direct Memory Addressing (using RIP-relative label)
    mov  rax, qword [numbers]           ; RAX = numbers[0] = 10
    mov  qword [direct_val], rax

    ; Task 2: Register Indirect Addressing (LEA loads effective address into RBX)
    lea  rbx, [numbers]                 ; RBX = base address of numbers[]
    mov  rax, qword [rbx]               ; RAX = *(RBX) = numbers[0] = 10
    mov  qword [indirect_val], rax

    ; Task 3: Based-Indexed Addressing (Base + Index * Scale)
    mov  rcx, 2                         ; index = 2
    mov  rax, qword [rbx + rcx*8]       ; RAX = *(RBX + 2*8) = numbers[2] = 30
    mov  qword [indexed_val], rax

    ; Task 4: Displacement and Indexed Addressing
    ; Second element: numbers[1] = 20 -> EA = RBX + 8
    mov  rax, qword [rbx + 8]
    mov  qword [elem_second], rax

    ; Third element: numbers[2] = 30 -> EA = RBX + RCX*8 + 8 (with RCX = 1)
    mov  rcx, 1
    mov  rax, qword [rbx + rcx*8 + 8]
    mov  qword [elem_third], rax

    ; Fifth element: numbers[4] = 50 -> EA = RBX + RCX*8 + 16 (with RCX = 2)
    mov  rcx, 2
    mov  rax, qword [rbx + rcx*8 + 16]
    mov  qword [elem_fifth], rax
bp_after_memory:
    nop

    ; =========================================================================
    ; PART 3: PROCESSOR FLAGS (RFLAGS: ZF, CF, SF, OF)
    ; =========================================================================

    ; -------------------------------------------------------------------------
    ; Part 3A: Zero Flag (ZF)
    ; Expected: RAX = 0, ZF = 1, CF = 0, SF = 0, OF = 0
    ; -------------------------------------------------------------------------
part3_zf:
    mov  rax, 25
    sub  rax, 25                        ; result is 0 -> ZF = 1
bp_after_zf:
    nop

    ; -------------------------------------------------------------------------
    ; Part 3B & 3C: Carry Flag (CF) and Sign Flag (SF)
    ; Expected: AX = 0xFFFE, ZF = 0, CF = 1, SF = 1, OF = 0
    ; -------------------------------------------------------------------------
part3_cf_sf:
    xor  rax, rax                       ; clear RAX cleanly before 16-bit experiment
    mov  ax,  3
    sub  ax,  5                         ; unsigned borrow (CF=1), MSB=1 (SF=1)
bp_after_cf_sf:
    nop

    ; -------------------------------------------------------------------------
    ; Part 3D: Overflow Flag (OF)
    ; Expected: AL = 0x80 (-128 signed / 128 unsigned), ZF = 0, CF = 0, SF = 1, OF = 1
    ; -------------------------------------------------------------------------
part3_of:
    xor  rax, rax                       ; clear RAX cleanly before 8-bit experiment
    mov  al,  127                       ; max signed 8-bit integer (+127 = 0x7F)
    add  al,  1                         ; signed overflow -> AL = 0x80, OF = 1, SF = 1
bp_after_of:
    nop

    ; =========================================================================
    ; PART 4: BITWISE OPERATIONS (bit_a = 0x3C, bit_b = 0x0F, using 8-bit AL)
    ; =========================================================================
part4_bitwise:
    ; Part 4A: AND (0x3C & 0x0F = 0x0C)
    xor  rax, rax
    mov  al,  byte [bit_a]
    and  al,  byte [bit_b]              ; 00111100 & 00001111 = 00001100 (0x0C)
    mov  byte [and_result], al

    ; Part 4B: OR (0x3C | 0x0F = 0x3F)
    xor  rax, rax
    mov  al,  byte [bit_a]
    or   al,  byte [bit_b]              ; 00111100 | 00001111 = 00111111 (0x3F)
    mov  byte [or_result], al

    ; Part 4C: XOR (0x3C ^ 0x0F = 0x33)
    xor  rax, rax
    mov  al,  byte [bit_a]
    xor  al,  byte [bit_b]              ; 00111100 ^ 00001111 = 00110011 (0x33)
    mov  byte [xor_result], al

    ; Part 4D: NOT (~0x3C = 0xC3; NOT does not modify RFLAGS)
    xor  rax, rax
    mov  al,  byte [bit_a]
    not  al                             ; ~00111100 = 11000011 (0xC3)
    mov  byte [not_result], al
bp_after_bitwise:
    nop

    pop  rbx                            ; restore non-volatile RBX
    xor  rax, rax                       ; return exit code 0 (success)
    pop  rbp                            ; restore non-volatile RBP
    ret
