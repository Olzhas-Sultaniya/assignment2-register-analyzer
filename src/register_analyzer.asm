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

    ; Program sections will be added step by step.

    pop  rbx                            ; restore non-volatile RBX
    xor  rax, rax                       ; return exit code 0 (success)
    pop  rbp                            ; restore non-volatile RBP
    ret
