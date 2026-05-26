; ============================================================
; Virtual Machine – with MUL, DIV, CMPI
; Instructions: LOAD, ADD, SUB, PRINT, HALT, JMP, JZ, CMP, JNZ,
;               PUSH, POP, CALL, RET, MUL, DIV, CMPI
; ============================================================

.386                  ; enable 32-bit instructions
INCLUDE Irvine32.inc

.data

; ----- Virtual registers -----
R1 DWORD 0
R2 DWORD 0
R3 DWORD 0
R4 DWORD 0

; ----- Virtual CPU state -----
PC DWORD 0
zeroFlag DWORD 0
carryFlag   DWORD 0
overflowFlag DWORD 0

; ----- Virtual Stack -----
vstack   DWORD 100 DUP(0)
vSP      DWORD 0

; ----- Program memory (test for ADC) -----
program DWORD 1, 1, 10, 1, 2, 20, 10, 1
        DWORD 10, 2, 11, 3, 11, 4, 4, 3
        DWORD 4, 4, 5

        DWORD 10, 2, 11, 3, 11, 4, 4, 3

        DWORD 4, 4, 5


        DWORD 30, 1, 4, 40, 4, 1, 4, 2

        DWORD 4, 3, 4, 4, 5


        DWORD 30, 1, 4, 40, 4, 1, 4, 2

        DWORD 4, 3, 4, 4, 5


        DWORD 1, 8, 1, 3, 7, 21, 14, 2

        DWORD 1, 26, 1, 6, 9, 4, 2, 5


        DWORD 8, 4, 1, 29, 1, 2, 2, 2

        DWORD 1, 26, 3, 9, 9, 5



        DWORD 4, 1, 5, 14, 1, 2, 13


        DWORD 4, 1, 5, 14, 1, 2, 13


        DWORD 2, 4, 1, 1, 1, 15, 3, 1

        DWORD 2, 4, 1, 5

programSize = 19

; ----- Error messages -----
overflowMsg  BYTE "Stack overflow!",0
underflowMsg BYTE "Stack underflow!",0
divZeroMsg   BYTE "Error: Division by zero!",0
promptInt   BYTE "Enter integer: ", 0
promptChar  BYTE "Enter character: ", 0

.code

; -----------------------------------------------------------------
; Main program
; -----------------------------------------------------------------
main PROC
    mov PC, 0
    mov vSP, 0

main_loop:
    ; ---- FETCH ----
    mov ebx, PC
    cmp ebx, programSize
    jae vm_exit
    mov eax, program[ebx*4]         ; opcode

    ; ---- EXECUTION TRACE ----
    push eax
    mov eax, PC
    call WriteInt
    mov al, ':'
    call WriteChar
    mov al, ' '
    call WriteChar
    pop eax
    call WriteInt
    call Crlf

    ; ---- DECODE ----
    cmp eax, 1
    je do_load
    cmp eax, 2   
    je do_add
    cmp eax, 3
    je do_sub
    cmp eax, 4
    je do_print
    cmp eax, 5
    je vm_exit
    cmp eax, 6
    je do_jmp
    cmp eax, 7
    je do_jz
    cmp eax, 8
    je do_cmp
    cmp eax, 9
    je do_jnz
    cmp eax, 10
    je do_push
    cmp eax, 11
    je do_pop
    cmp eax, 12
    je do_call
    cmp eax, 13
    je do_ret
    cmp eax, 14
    je do_mul
    cmp eax, 15
    je do_div
    cmp eax, 16
    je do_cmpi
    cmp eax, 17
    je do_and
    cmp eax, 18
    je do_or
    cmp eax, 19
    je do_xor
    cmp eax, 20
    je do_not
    cmp eax, 21
    je do_shl
    cmp eax, 22
    je do_shr
    cmp eax, 23
    je do_rol
    cmp eax, 24
    je do_ror
    cmp eax, 25
    je do_inc
    cmp eax, 26
    je do_dec
    cmp eax, 27
    je do_neg
    cmp eax, 28
    je do_nop
    cmp eax, 29
    je do_swap
    cmp eax, 30
    je do_addi
    cmp eax, 31
    je do_subi
    cmp eax, 32
    je do_muli
    cmp eax, 33
    je do_divi
    cmp eax, 34
    je do_jc
    cmp eax, 35
    je do_jnc
    cmp eax, 36
    je do_jo
    cmp eax, 37
    je do_jno
    cmp eax, 38
    je do_adc
    cmp eax, 39
    je do_sbb
    cmp eax, 40
    je do_shld
    cmp eax, 41
    je do_shrd
    cmp eax, 42
    je do_bsf
    cmp eax, 43
    je do_bsr
    cmp eax, 44
    je do_readint
    cmp eax, 45
    je do_readchar
    cmp eax, 46
    je do_printchar
    cmp eax, 47
    je do_println

    ; Unknown opcode: skip one DWORD
    inc PC
    jmp main_loop

; =============================================================
; LOAD  reg, immediate
; =============================================================
do_load:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]
    mov edx, program[ebx*4 + 8]
    cmp ecx, 1
    je store_r1
    cmp ecx, 2
    je store_r2
    cmp ecx, 3
    je store_r3
    cmp ecx, 4
    je store_r4
    jmp after_load
store_r1:
    mov R1, edx
    jmp after_load
store_r2:
    mov R2, edx
    jmp after_load
store_r3:
    mov R3, edx
    jmp after_load
store_r4:
    mov R4, edx
after_load:
    add PC, 3
    jmp main_loop

; =============================================================
; ADD  dest, src
; =============================================================
do_add:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]
    mov edx, program[ebx*4 + 8]

    cmp edx, 1
    je src_r1_add
    cmp edx, 2
    je src_r2_add
    cmp edx, 3
    je src_r3_add
    cmp edx, 4
    je src_r4_add
    jmp after_add

src_r1_add:
    mov eax, R1
    jmp add_calc
src_r2_add:
    mov eax, R2
    jmp add_calc
src_r3_add:
    mov eax, R3
    jmp add_calc
src_r4_add:
    mov eax, R4

add_calc:
    cmp ecx, 1
    je dest_r1_add
    cmp ecx, 2
    je dest_r2_add
    cmp ecx, 3
    je dest_r3_add
    cmp ecx, 4
    je dest_r4_add
    jmp after_add

dest_r1_add:
    mov ebx, R1
    add ebx, eax
    pushfd
    pop edx
    test edx, 1
    jz cf_clear1
    mov carryFlag, 1
    jmp of_chk1
cf_clear1:
    mov carryFlag, 0
of_chk1:
    test edx, 800h
    jz of_clear1
    mov overflowFlag, 1
    jmp store1
of_clear1:
    mov overflowFlag, 0
store1:
    mov R1, ebx
    cmp ebx, 0
    jne nz1_add
    mov zeroFlag, 1
    jmp after_add
nz1_add:
    mov zeroFlag, 0
    jmp after_add

dest_r2_add:
    mov ebx, R2
    add ebx, eax
    pushfd
    pop edx
    test edx, 1
    jz cf_clear2
    mov carryFlag, 1
    jmp of_chk2
cf_clear2:
    mov carryFlag, 0
of_chk2:
    test edx, 800h
    jz of_clear2
    mov overflowFlag, 1
    jmp store2
of_clear2:
    mov overflowFlag, 0
store2:
    mov R2, ebx
    cmp ebx, 0
    jne nz2_add
    mov zeroFlag, 1
    jmp after_add
nz2_add:
    mov zeroFlag, 0
    jmp after_add

dest_r3_add:
    mov ebx, R3
    add ebx, eax
    pushfd
    pop edx
    test edx, 1
    jz cf_clear3
    mov carryFlag, 1
    jmp of_chk3
cf_clear3:
    mov carryFlag, 0
of_chk3:
    test edx, 800h
    jz of_clear3
    mov overflowFlag, 1
    jmp store3
of_clear3:
    mov overflowFlag, 0
store3:
    mov R3, ebx
    cmp ebx, 0
    jne nz3_add
    mov zeroFlag, 1
    jmp after_add
nz3_add:
    mov zeroFlag, 0
    jmp after_add

dest_r4_add:
    mov ebx, R4
    add ebx, eax
    pushfd
    pop edx
    test edx, 1
    jz cf_clear4
    mov carryFlag, 1
    jmp of_chk4
cf_clear4:
    mov carryFlag, 0
of_chk4:
    test edx, 800h
    jz of_clear4
    mov overflowFlag, 1
    jmp store4
of_clear4:
    mov overflowFlag, 0
store4:
    mov R4, ebx
    cmp ebx, 0
    jne nz4_add
    mov zeroFlag, 1
    jmp after_add
nz4_add:
    mov zeroFlag, 0

after_add:
    add PC, 3
    jmp main_loop

; =============================================================
; SUB  dest, src
; =============================================================
do_sub:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]
    mov edx, program[ebx*4 + 8]
    cmp edx, 1
    je src_r1_sub
    cmp edx, 2
    je src_r2_sub
    cmp edx, 3
    je src_r3_sub
    cmp edx, 4
    je src_r4_sub
    jmp after_sub
src_r1_sub:
    mov eax, R1
    jmp sub_dest
src_r2_sub:
    mov eax, R2
    jmp sub_dest
src_r3_sub:
    mov eax, R3
    jmp sub_dest
src_r4_sub:
    mov eax, R4
sub_dest:
    cmp ecx, 1
    je dest_r1_sub
    cmp ecx, 2
    je dest_r2_sub
    cmp ecx, 3
    je dest_r3_sub
    cmp ecx, 4
    je dest_r4_sub
    jmp after_sub
dest_r1_sub:
    sub R1, eax
    cmp R1, 0
    jne nz1_sub
    mov zeroFlag, 1
    jmp after_sub
nz1_sub:
    mov zeroFlag, 0
    jmp after_sub
dest_r2_sub:
    sub R2, eax
    cmp R2, 0
    jne nz2_sub
    mov zeroFlag, 1
    jmp after_sub
nz2_sub:
    mov zeroFlag, 0
    jmp after_sub
dest_r3_sub:
    sub R3, eax
    cmp R3, 0
    jne nz3_sub
    mov zeroFlag, 1
    jmp after_sub
nz3_sub:
    mov zeroFlag, 0
    jmp after_sub
dest_r4_sub:
    sub R4, eax
    cmp R4, 0
    jne nz4_sub
    mov zeroFlag, 1
    jmp after_sub
nz4_sub:
    mov zeroFlag, 0
after_sub:
    add PC, 3
    jmp main_loop

; =============================================================
; PRINT reg
; =============================================================
do_print:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]
    cmp ecx, 1
    je print_r1
    cmp ecx, 2
    je print_r2
    cmp ecx, 3
    je print_r3
    cmp ecx, 4
    je print_r4
    jmp after_print
print_r1:
    mov eax, R1
    call WriteInt
    call Crlf
    jmp after_print
print_r2:
    mov eax, R2
    call WriteInt
    call Crlf
    jmp after_print
print_r3:
    mov eax, R3
    call WriteInt
    call Crlf
    jmp after_print
print_r4:
    mov eax, R4
    call WriteInt
    call Crlf
after_print:
    add PC, 2
    jmp main_loop

; =============================================================
; JMP target
; =============================================================
do_jmp:
    mov ebx, PC
    mov eax, program[ebx*4 + 4]
    mov PC, eax
    jmp main_loop

; =============================================================
; JZ target
; =============================================================
do_jz:
    cmp zeroFlag, 1
    jne jz_not_taken
    mov ebx, PC
    mov eax, program[ebx*4 + 4]
    mov PC, eax
    jmp main_loop
jz_not_taken:
    add PC, 2
    jmp main_loop

; =============================================================
; CMP reg1, reg2
; =============================================================
do_cmp:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]
    mov edx, program[ebx*4 + 8]
    cmp ecx, 1
    je cmp_r1
    cmp ecx, 2
    je cmp_r2
    cmp ecx, 3
    je cmp_r3
    cmp ecx, 4
    je cmp_r4
    jmp after_cmp
cmp_r1:
    mov eax, R1
    jmp cmp_second
cmp_r2:
    mov eax, R2
    jmp cmp_second
cmp_r3:
    mov eax, R3
    jmp cmp_second
cmp_r4:
    mov eax, R4
cmp_second:
    cmp edx, 1
    je cmp_src_r1
    cmp edx, 2
    je cmp_src_r2
    cmp edx, 3
    je cmp_src_r3
    cmp edx, 4
    je cmp_src_r4
    jmp after_cmp
cmp_src_r1:
    cmp eax, R1
    jne not_equal
    mov zeroFlag, 1
    jmp after_cmp
cmp_src_r2:
    cmp eax, R2
    jne not_equal
    mov zeroFlag, 1
    jmp after_cmp
cmp_src_r3:
    cmp eax, R3
    jne not_equal
    mov zeroFlag, 1
    jmp after_cmp
cmp_src_r4:
    cmp eax, R4
    jne not_equal
    mov zeroFlag, 1
    jmp after_cmp
not_equal:
    mov zeroFlag, 0
after_cmp:
    add PC, 3
    jmp main_loop

; =============================================================
; JNZ target
; =============================================================
do_jnz:
    cmp zeroFlag, 0
    jne jnz_not_taken
    mov ebx, PC
    mov eax, program[ebx*4 + 4]
    mov PC, eax
    jmp main_loop
jnz_not_taken:
    add PC, 2
    jmp main_loop

; =============================================================
; PUSH reg
; =============================================================
do_push:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]
    cmp ecx, 1
    je push_r1
    cmp ecx, 2
    je push_r2
    cmp ecx, 3
    je push_r3
    cmp ecx, 4
    je push_r4
    jmp after_push
push_r1:
    mov eax, R1
    jmp push_done
push_r2:
    mov eax, R2
    jmp push_done
push_r3:
    mov eax, R3
    jmp push_done
push_r4:
    mov eax, R4
push_done:
    mov ebx, vSP
    cmp ebx, 100
    jae stack_overflow
    mov vstack[ebx*4], eax
    inc vSP
after_push:
    add PC, 2
    jmp main_loop

; =============================================================
; POP reg
; =============================================================
do_pop:
    cmp vSP, 0
    je stack_underflow
    dec vSP
    mov ebx, vSP
    mov eax, vstack[ebx*4]
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]
    cmp ecx, 1
    je pop_r1
    cmp ecx, 2
    je pop_r2
    cmp ecx, 3
    je pop_r3
    cmp ecx, 4
    je pop_r4
    jmp after_pop
pop_r1:
    mov R1, eax
    jmp after_pop
pop_r2:
    mov R2, eax
    jmp after_pop
pop_r3:
    mov R3, eax
    jmp after_pop
pop_r4:
    mov R4, eax
after_pop:
    add PC, 2
    jmp main_loop

; =============================================================
; CALL target
; =============================================================
do_call:
    mov ebx, PC
    mov edx, program[ebx*4 + 4]
    mov eax, PC
    add eax, 2
    ; push return address onto stack
    mov ebx, vSP
    cmp ebx, 100
    jae stack_overflow
    mov vstack[ebx*4], eax
    inc vSP
    mov PC, edx
    jmp main_loop

; =============================================================
; RET
; =============================================================
do_ret:
    cmp vSP, 0
    je stack_underflow
    dec vSP
    mov ebx, vSP
    mov eax, vstack[ebx*4]
    mov PC, eax
    jmp main_loop

; =============================================================
; MUL reg1, reg2
; =============================================================
do_mul:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; dest
    mov edx, program[ebx*4 + 8]   ; src
    ; get src value
    cmp edx, 1
    je mul_src_r1
    cmp edx, 2
    je mul_src_r2
    cmp edx, 3
    je mul_src_r3
    cmp edx, 4
    je mul_src_r4
    jmp after_mul
mul_src_r1:
    mov eax, R1
    jmp mul_dest
mul_src_r2:
    mov eax, R2
    jmp mul_dest
mul_src_r3:
    mov eax, R3
    jmp mul_dest
mul_src_r4:
    mov eax, R4
mul_dest:
    cmp ecx, 1
    je dest_r1_mul
    cmp ecx, 2
    je dest_r2_mul
    cmp ecx, 3
    je dest_r3_mul
    cmp ecx, 4
    je dest_r4_mul
    jmp after_mul
dest_r1_mul:
    mov ebx, R1
    imul ebx, eax
    mov R1, ebx
    cmp R1, 0
    jne mul_nz1
    mov zeroFlag, 1
    jmp after_mul
mul_nz1:
    mov zeroFlag, 0
    jmp after_mul
dest_r2_mul:
    mov ebx, R2
    imul ebx, eax
    mov R2, ebx
    cmp R2, 0
    jne mul_nz2
    mov zeroFlag, 1
    jmp after_mul
mul_nz2:
    mov zeroFlag, 0
    jmp after_mul
dest_r3_mul:
    mov ebx, R3
    imul ebx, eax
    mov R3, ebx
    cmp R3, 0
    jne mul_nz3
    mov zeroFlag, 1
    jmp after_mul
mul_nz3:
    mov zeroFlag, 0
    jmp after_mul
dest_r4_mul:
    mov ebx, R4
    imul ebx, eax
    mov R4, ebx
    cmp R4, 0
    jne mul_nz4
    mov zeroFlag, 1
    jmp after_mul
mul_nz4:
    mov zeroFlag, 0
after_mul:
    add PC, 3
    jmp main_loop

; =============================================================
; DIV reg1, reg2
; =============================================================
do_div:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; dest
    mov edx, program[ebx*4 + 8]   ; src
    ; get src value
    cmp edx, 1
    je div_src_r1
    cmp edx, 2
    je div_src_r2
    cmp edx, 3
    je div_src_r3
    cmp edx, 4
    je div_src_r4
    jmp after_div
div_src_r1:
    mov eax, R1
    jmp div_check
div_src_r2:
    mov eax, R2
    jmp div_check
div_src_r3:
    mov eax, R3
    jmp div_check
div_src_r4:
    mov eax, R4
div_check:
    cmp eax, 0
    je div_by_zero_error
    ; get dest value
    cmp ecx, 1
    je dest_r1_div
    cmp ecx, 2
    je dest_r2_div
    cmp ecx, 3
    je dest_r3_div
    cmp ecx, 4
    je dest_r4_div
    jmp after_div
dest_r1_div:
    mov ebx, eax          ; divisor
    mov eax, R1           ; dividend
    xor edx, edx
    div ebx
    mov R1, eax
    cmp R1, 0
    jne div_nz1
    mov zeroFlag, 1
    jmp after_div
div_nz1:
    mov zeroFlag, 0
    jmp after_div
dest_r2_div:
    mov ebx, eax
    mov eax, R2
    xor edx, edx
    div ebx
    mov R2, eax
    cmp R2, 0
    jne div_nz2
    mov zeroFlag, 1
    jmp after_div
div_nz2:
    mov zeroFlag, 0
    jmp after_div
dest_r3_div:
    mov ebx, eax
    mov eax, R3
    xor edx, edx
    div ebx
    mov R3, eax
    cmp R3, 0
    jne div_nz3
    mov zeroFlag, 1
    jmp after_div
div_nz3:
    mov zeroFlag, 0
    jmp after_div
dest_r4_div:
    mov ebx, eax
    mov eax, R4
    xor edx, edx
    div ebx
    mov R4, eax
    cmp R4, 0
    jne div_nz4
    mov zeroFlag, 1
    jmp after_div
div_nz4:
    mov zeroFlag, 0
after_div:
    add PC, 3
    jmp main_loop

; =============================================================
; CMPI reg, immediate
; =============================================================
do_cmpi:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; reg index
    mov edx, program[ebx*4 + 8]   ; immediate
    ; get register value
    cmp ecx, 1
    je cmpi_r1
    cmp ecx, 2
    je cmpi_r2
    cmp ecx, 3
    je cmpi_r3
    cmp ecx, 4
    je cmpi_r4
    jmp after_cmpi
cmpi_r1:
    mov eax, R1
    jmp cmpi_compare
cmpi_r2:
    mov eax, R2
    jmp cmpi_compare
cmpi_r3:
    mov eax, R3
    jmp cmpi_compare
cmpi_r4:
    mov eax, R4
cmpi_compare:
    cmp eax, edx
    jne cmpi_not_equal
    mov zeroFlag, 1
    jmp after_cmpi
cmpi_not_equal:
    mov zeroFlag, 0
after_cmpi:
    add PC, 3
    jmp main_loop

; =============================================================
; AND dest, src
; Format: [opcode=17] [dest_reg] [src_reg]
; dest = dest AND src
; Updates zeroFlag if result is zero
; =============================================================
do_and:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; dest register
    mov edx, program[ebx*4 + 8]   ; src register

    ; get source value
    cmp edx, 1
    je and_src_r1
    cmp edx, 2
    je and_src_r2
    cmp edx, 3
    je and_src_r3
    cmp edx, 4
    je and_src_r4
    jmp after_and

and_src_r1:
    mov eax, R1
    jmp and_dest
and_src_r2:
    mov eax, R2
    jmp and_dest
and_src_r3:
    mov eax, R3
    jmp and_dest
and_src_r4:
    mov eax, R4

and_dest:
    cmp ecx, 1
    je dest_r1_and
    cmp ecx, 2
    je dest_r2_and
    cmp ecx, 3
    je dest_r3_and
    cmp ecx, 4
    je dest_r4_and
    jmp after_and

dest_r1_and:
    and R1, eax
    cmp R1, 0
    jne and_nz1
    mov zeroFlag, 1
    jmp after_and
and_nz1:
    mov zeroFlag, 0
    jmp after_and

dest_r2_and:
    and R2, eax
    cmp R2, 0
    jne and_nz2
    mov zeroFlag, 1
    jmp after_and
and_nz2:
    mov zeroFlag, 0
    jmp after_and

dest_r3_and:
    and R3, eax
    cmp R3, 0
    jne and_nz3
    mov zeroFlag, 1
    jmp after_and
and_nz3:
    mov zeroFlag, 0
    jmp after_and

dest_r4_and:
    and R4, eax
    cmp R4, 0
    jne and_nz4
    mov zeroFlag, 1
    jmp after_and
and_nz4:
    mov zeroFlag, 0

after_and:
    add PC, 3
    jmp main_loop

; =============================================================
; OR dest, src
; Format: [opcode=18] [dest_reg] [src_reg]
; dest = dest OR src
; Updates zeroFlag if result is zero
; =============================================================
do_or:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; dest register
    mov edx, program[ebx*4 + 8]   ; src register

    ; get source value
    cmp edx, 1
    je or_src_r1
    cmp edx, 2
    je or_src_r2
    cmp edx, 3
    je or_src_r3
    cmp edx, 4
    je or_src_r4
    jmp after_or

or_src_r1:
    mov eax, R1
    jmp or_dest
or_src_r2:
    mov eax, R2
    jmp or_dest
or_src_r3:
    mov eax, R3
    jmp or_dest
or_src_r4:
    mov eax, R4

or_dest:
    cmp ecx, 1
    je dest_r1_or
    cmp ecx, 2
    je dest_r2_or
    cmp ecx, 3
    je dest_r3_or
    cmp ecx, 4
    je dest_r4_or
    jmp after_or

dest_r1_or:
    or R1, eax
    cmp R1, 0
    jne or_nz1
    mov zeroFlag, 1
    jmp after_or
or_nz1:
    mov zeroFlag, 0
    jmp after_or

dest_r2_or:
    or R2, eax
    cmp R2, 0
    jne or_nz2
    mov zeroFlag, 1
    jmp after_or
or_nz2:
    mov zeroFlag, 0
    jmp after_or

dest_r3_or:
    or R3, eax
    cmp R3, 0
    jne or_nz3
    mov zeroFlag, 1
    jmp after_or
or_nz3:
    mov zeroFlag, 0
    jmp after_or

dest_r4_or:
    or R4, eax
    cmp R4, 0
    jne or_nz4
    mov zeroFlag, 1
    jmp after_or
or_nz4:
    mov zeroFlag, 0

after_or:
    add PC, 3
    jmp main_loop

; =============================================================
; XOR dest, src
; Format: [opcode=19] [dest_reg] [src_reg]
; dest = dest XOR src
; Updates zeroFlag if result is zero
; =============================================================
do_xor:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; dest register
    mov edx, program[ebx*4 + 8]   ; src register

    ; get source value
    cmp edx, 1
    je xor_src_r1
    cmp edx, 2
    je xor_src_r2
    cmp edx, 3
    je xor_src_r3
    cmp edx, 4
    je xor_src_r4
    jmp after_xor

xor_src_r1:
    mov eax, R1
    jmp xor_dest
xor_src_r2:
    mov eax, R2
    jmp xor_dest
xor_src_r3:
    mov eax, R3
    jmp xor_dest
xor_src_r4:
    mov eax, R4

xor_dest:
    cmp ecx, 1
    je dest_r1_xor
    cmp ecx, 2
    je dest_r2_xor
    cmp ecx, 3
    je dest_r3_xor
    cmp ecx, 4
    je dest_r4_xor
    jmp after_xor

dest_r1_xor:
    xor R1, eax
    cmp R1, 0
    jne xor_nz1
    mov zeroFlag, 1
    jmp after_xor
xor_nz1:
    mov zeroFlag, 0
    jmp after_xor

dest_r2_xor:
    xor R2, eax
    cmp R2, 0
    jne xor_nz2
    mov zeroFlag, 1
    jmp after_xor
xor_nz2:
    mov zeroFlag, 0
    jmp after_xor

dest_r3_xor:
    xor R3, eax
    cmp R3, 0
    jne xor_nz3
    mov zeroFlag, 1
    jmp after_xor
xor_nz3:
    mov zeroFlag, 0
    jmp after_xor

dest_r4_xor:
    xor R4, eax
    cmp R4, 0
    jne xor_nz4
    mov zeroFlag, 1
    jmp after_xor
xor_nz4:
    mov zeroFlag, 0

after_xor:
    add PC, 3
    jmp main_loop

; =============================================================
; NOT reg
; Format: [opcode=20] [reg_index]
; dest = NOT dest (bitwise complement)
; Updates zeroFlag if result is zero
; =============================================================
do_not:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; register index

    ; get the register value, complement it, store back
    cmp ecx, 1
    je not_r1
    cmp ecx, 2
    je not_r2
    cmp ecx, 3
    je not_r3
    cmp ecx, 4
    je not_r4
    jmp after_not

not_r1:
    not R1
    cmp R1, 0
    jne not_nz1
    mov zeroFlag, 1
    jmp after_not
not_nz1:
    mov zeroFlag, 0
    jmp after_not

not_r2:
    not R2
    cmp R2, 0
    jne not_nz2
    mov zeroFlag, 1
    jmp after_not
not_nz2:
    mov zeroFlag, 0
    jmp after_not

not_r3:
    not R3
    cmp R3, 0
    jne not_nz3
    mov zeroFlag, 1
    jmp after_not
not_nz3:
    mov zeroFlag, 0
    jmp after_not

not_r4:
    not R4
    cmp R4, 0
    jne not_nz4
    mov zeroFlag, 1
    jmp after_not
not_nz4:
    mov zeroFlag, 0

after_not:
    add PC, 2           ; NOT uses 2 DWORDs
    jmp main_loop

; =============================================================
; SHL reg, count
; Format: [opcode=21] [reg_index] [shift_count]
; reg = reg << shift_count
; Updates zeroFlag if result is zero
; =============================================================
do_shl:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; register index
    mov edx, program[ebx*4 + 8]   ; shift count (immediate)

    ; shift count must be between 0 and 31
    cmp edx, 31
    ja shl_invalid_count
    cmp edx, 0
    je shl_zero_shift

    ; get register value, shift it, store back
    cmp ecx, 1
    je shl_r1
    cmp ecx, 2
    je shl_r2
    cmp ecx, 3
    je shl_r3
    cmp ecx, 4
    je shl_r4
    jmp after_shl

shl_r1:
    mov eax, R1
    shl eax, cl               ; shift by count in cl (but we have edx)
    ; better: use edx as count
    mov ecx, edx
    shl eax, cl
    mov R1, eax
    cmp R1, 0
    jne shl_nz1
    mov zeroFlag, 1
    jmp after_shl
shl_nz1:
    mov zeroFlag, 0
    jmp after_shl

shl_r2:
    mov eax, R2
    mov ecx, edx
    shl eax, cl
    mov R2, eax
    cmp R2, 0
    jne shl_nz2
    mov zeroFlag, 1
    jmp after_shl
shl_nz2:
    mov zeroFlag, 0
    jmp after_shl

shl_r3:
    mov eax, R3
    mov ecx, edx
    shl eax, cl
    mov R3, eax
    cmp R3, 0
    jne shl_nz3
    mov zeroFlag, 1
    jmp after_shl
shl_nz3:
    mov zeroFlag, 0
    jmp after_shl

shl_r4:
    mov eax, R4
    mov ecx, edx
    shl eax, cl
    mov R4, eax
    cmp R4, 0
    jne shl_nz4
    mov zeroFlag, 1
    jmp after_shl
shl_nz4:
    mov zeroFlag, 0
    jmp after_shl

shl_zero_shift:
    ; shift by 0 – no change, zeroFlag already appropriate? We'll just skip.
    jmp after_shl

shl_invalid_count:
    ; invalid shift count – treat as no operation (or error)
    jmp after_shl

after_shl:
    add PC, 3
    jmp main_loop

; =============================================================
; SHR reg, count
; Format: [opcode=22] [reg_index] [shift_count]
; reg = reg >> shift_count
; Updates zeroFlag if result is zero
; =============================================================
do_shr:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; register index
    mov edx, program[ebx*4 + 8]   ; shift count

    cmp edx, 31
    ja shr_invalid
    cmp edx, 0
    je shr_zero

    cmp ecx, 1
    je shr_r1
    cmp ecx, 2
    je shr_r2
    cmp ecx, 3
    je shr_r3
    cmp ecx, 4
    je shr_r4
    jmp after_shr

shr_r1:
    mov eax, R1
    mov ecx, edx
    shr eax, cl
    mov R1, eax
    cmp R1, 0
    jne shr_nz1
    mov zeroFlag, 1
    jmp after_shr
shr_nz1:
    mov zeroFlag, 0
    jmp after_shr

shr_r2:
    mov eax, R2
    mov ecx, edx
    shr eax, cl
    mov R2, eax
    cmp R2, 0
    jne shr_nz2
    mov zeroFlag, 1
    jmp after_shr
shr_nz2:
    mov zeroFlag, 0
    jmp after_shr

shr_r3:
    mov eax, R3
    mov ecx, edx
    shr eax, cl
    mov R3, eax
    cmp R3, 0
    jne shr_nz3
    mov zeroFlag, 1
    jmp after_shr
shr_nz3:
    mov zeroFlag, 0
    jmp after_shr

shr_r4:
    mov eax, R4
    mov ecx, edx
    shr eax, cl
    mov R4, eax
    cmp R4, 0
    jne shr_nz4
    mov zeroFlag, 1
    jmp after_shr
shr_nz4:
    mov zeroFlag, 0

shr_zero:
shr_invalid:
after_shr:
    add PC, 3
    jmp main_loop

; =============================================================
; ROL reg, count
; =============================================================
do_rol:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; reg index
    mov edx, program[ebx*4 + 8]   ; rotate count
    and edx, 31                    ; only 0-31 valid
    cmp ecx, 1
    je rol_r1
    cmp ecx, 2
    je rol_r2
    cmp ecx, 3
    je rol_r3
    cmp ecx, 4
    je rol_r4
    jmp after_rol

rol_r1:
    mov eax, R1
    mov ecx, edx
    rol eax, cl
    mov R1, eax
    cmp R1, 0
    jne rol_nz1
    mov zeroFlag, 1
    jmp after_rol
rol_nz1:
    mov zeroFlag, 0
    jmp after_rol

rol_r2:
    mov eax, R2
    mov ecx, edx
    rol eax, cl
    mov R2, eax
    cmp R2, 0
    jne rol_nz2
    mov zeroFlag, 1
    jmp after_rol
rol_nz2:
    mov zeroFlag, 0
    jmp after_rol

rol_r3:
    mov eax, R3
    mov ecx, edx
    rol eax, cl
    mov R3, eax
    cmp R3, 0
    jne rol_nz3
    mov zeroFlag, 1
    jmp after_rol
rol_nz3:
    mov zeroFlag, 0
    jmp after_rol

rol_r4:
    mov eax, R4
    mov ecx, edx
    rol eax, cl
    mov R4, eax
    cmp R4, 0
    jne rol_nz4
    mov zeroFlag, 1
    jmp after_rol
rol_nz4:
    mov zeroFlag, 0

after_rol:
    add PC, 3
    jmp main_loop

; =============================================================
; ROR reg, count
; =============================================================
do_ror:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; reg index
    mov edx, program[ebx*4 + 8]   ; rotate count
    and edx, 31
    cmp ecx, 1
    je ror_r1
    cmp ecx, 2
    je ror_r2
    cmp ecx, 3
    je ror_r3
    cmp ecx, 4
    je ror_r4
    jmp after_ror

ror_r1:
    mov eax, R1
    mov ecx, edx
    ror eax, cl
    mov R1, eax
    cmp R1, 0
    jne ror_nz1
    mov zeroFlag, 1
    jmp after_ror
ror_nz1:
    mov zeroFlag, 0
    jmp after_ror

ror_r2:
    mov eax, R2
    mov ecx, edx
    ror eax, cl
    mov R2, eax
    cmp R2, 0
    jne ror_nz2
    mov zeroFlag, 1
    jmp after_ror
ror_nz2:
    mov zeroFlag, 0
    jmp after_ror

ror_r3:
    mov eax, R3
    mov ecx, edx
    ror eax, cl
    mov R3, eax
    cmp R3, 0
    jne ror_nz3
    mov zeroFlag, 1
    jmp after_ror
ror_nz3:
    mov zeroFlag, 0
    jmp after_ror

ror_r4:
    mov eax, R4
    mov ecx, edx
    ror eax, cl
    mov R4, eax
    cmp R4, 0
    jne ror_nz4
    mov zeroFlag, 1
    jmp after_ror
ror_nz4:
    mov zeroFlag, 0

after_ror:
    add PC, 3
    jmp main_loop

; =============================================================
; INC reg
; Format: [opcode=25] [reg_index]
; reg = reg + 1
; Updates zeroFlag
; =============================================================
do_inc:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; register index

    cmp ecx, 1
    je inc_r1
    cmp ecx, 2
    je inc_r2
    cmp ecx, 3
    je inc_r3
    cmp ecx, 4
    je inc_r4
    jmp after_inc

inc_r1:
    inc R1
    cmp R1, 0
    jne inc_nz1
    mov zeroFlag, 1
    jmp after_inc
inc_nz1:
    mov zeroFlag, 0
    jmp after_inc

inc_r2:
    inc R2
    cmp R2, 0
    jne inc_nz2
    mov zeroFlag, 1
    jmp after_inc
inc_nz2:
    mov zeroFlag, 0
    jmp after_inc

inc_r3:
    inc R3
    cmp R3, 0
    jne inc_nz3
    mov zeroFlag, 1
    jmp after_inc
inc_nz3:
    mov zeroFlag, 0
    jmp after_inc

inc_r4:
    inc R4
    cmp R4, 0
    jne inc_nz4
    mov zeroFlag, 1
    jmp after_inc
inc_nz4:
    mov zeroFlag, 0

after_inc:
    add PC, 2
    jmp main_loop

; =============================================================
; DEC reg
; Format: [opcode=26] [reg_index]
; reg = reg - 1
; Updates zeroFlag
; =============================================================
do_dec:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; register index

    cmp ecx, 1
    je dec_r1
    cmp ecx, 2
    je dec_r2
    cmp ecx, 3
    je dec_r3
    cmp ecx, 4
    je dec_r4
    jmp after_dec

dec_r1:
    dec R1
    cmp R1, 0
    jne dec_nz1
    mov zeroFlag, 1
    jmp after_dec
dec_nz1:
    mov zeroFlag, 0
    jmp after_dec

dec_r2:
    dec R2
    cmp R2, 0
    jne dec_nz2
    mov zeroFlag, 1
    jmp after_dec
dec_nz2:
    mov zeroFlag, 0
    jmp after_dec

dec_r3:
    dec R3
    cmp R3, 0
    jne dec_nz3
    mov zeroFlag, 1
    jmp after_dec
dec_nz3:
    mov zeroFlag, 0
    jmp after_dec

dec_r4:
    dec R4
    cmp R4, 0
    jne dec_nz4
    mov zeroFlag, 1
    jmp after_dec
dec_nz4:
    mov zeroFlag, 0

after_dec:
    add PC, 2
    jmp main_loop

; =============================================================
; NEG reg
; Format: [opcode=27] [reg_index]
; reg = -reg  (two's complement negation)
; Updates zeroFlag if result is zero
; =============================================================
do_neg:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; register index

    cmp ecx, 1
    je neg_r1
    cmp ecx, 2
    je neg_r2
    cmp ecx, 3
    je neg_r3
    cmp ecx, 4
    je neg_r4
    jmp after_neg

neg_r1:
    neg R1
    cmp R1, 0
    jne neg_nz1
    mov zeroFlag, 1
    jmp after_neg
neg_nz1:
    mov zeroFlag, 0
    jmp after_neg

neg_r2:
    neg R2
    cmp R2, 0
    jne neg_nz2
    mov zeroFlag, 1
    jmp after_neg
neg_nz2:
    mov zeroFlag, 0
    jmp after_neg

neg_r3:
    neg R3
    cmp R3, 0
    jne neg_nz3
    mov zeroFlag, 1
    jmp after_neg
neg_nz3:
    mov zeroFlag, 0
    jmp after_neg

neg_r4:
    neg R4
    cmp R4, 0
    jne neg_nz4
    mov zeroFlag, 1
    jmp after_neg
neg_nz4:
    mov zeroFlag, 0

after_neg:
    add PC, 2
    jmp main_loop

; =============================================================
; NOP
; Format: [opcode=28]
; Does nothing, consumes 1 DWORD
; =============================================================
do_nop:
    add PC, 1
    jmp main_loop

; =============================================================
; SWAP reg1, reg2
; Format: [opcode=29] [reg1] [reg2]
; Exchanges values of two registers
; =============================================================
do_swap:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; first register index
    mov edx, program[ebx*4 + 8]   ; second register index

    ; Get value of first register
    cmp ecx, 1
    je swap_get1_r1
    cmp ecx, 2
    je swap_get1_r2
    cmp ecx, 3
    je swap_get1_r3
    cmp ecx, 4
    je swap_get1_r4
    jmp after_swap

swap_get1_r1: 
    mov eax, R1
    jmp swap_get2
swap_get1_r2:
    mov eax, R2
    jmp swap_get2
swap_get1_r3:
    mov eax, R3
    jmp swap_get2
swap_get1_r4:
    mov eax, R4

swap_get2:
    ; Get value of second register
    cmp edx, 1
    je swap_get2_r1
    cmp edx, 2
    je swap_get2_r2
    cmp edx, 3
    je swap_get2_r3
    cmp edx, 4
    je swap_get2_r4
    jmp after_swap

swap_get2_r1:
    mov ebx, R1
    jmp swap_store
swap_get2_r2:
    mov ebx, R2
    jmp swap_store
swap_get2_r3:
    mov ebx, R3
    jmp swap_store
swap_get2_r4:
    mov ebx, R4

swap_store:
    ; Store first value into second register
    cmp edx, 1
    je swap_store1_in_r1
    cmp edx, 2
    je swap_store1_in_r2
    cmp edx, 3
    je swap_store1_in_r3
    cmp edx, 4
    je swap_store1_in_r4
    jmp after_swap

swap_store1_in_r1:
    mov R1, eax
    jmp swap_store2
swap_store1_in_r2:
    mov R2, eax
    jmp swap_store2
swap_store1_in_r3:
    mov R3, eax
    jmp swap_store2
swap_store1_in_r4:
    mov R4, eax

swap_store2:
    ; Store second value into first register
    cmp ecx, 1
    je swap_store2_in_r1
    cmp ecx, 2
    je swap_store2_in_r2
    cmp ecx, 3
    je swap_store2_in_r3
    cmp ecx, 4
    je swap_store2_in_r4
    jmp after_swap

swap_store2_in_r1:
    mov R1, ebx
    jmp after_swap
swap_store2_in_r2:
    mov R2, ebx
    jmp after_swap
swap_store2_in_r3:
    mov R3, ebx
    jmp after_swap
swap_store2_in_r4:
    mov R4, ebx

after_swap:
    add PC, 3
    jmp main_loop

; =============================================================
; ADDI reg, imm
; =============================================================
do_addi:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]
    mov edx, program[ebx*4 + 8]
    cmp ecx, 1
    je addi_r1
    cmp ecx, 2
    je addi_r2
    cmp ecx, 3
    je addi_r3
    cmp ecx, 4
    je addi_r4
    jmp after_addi
addi_r1:
    add R1, edx
    cmp R1, 0
    jne addi_nz1
    mov zeroFlag, 1
    jmp after_addi
addi_nz1:
    mov zeroFlag, 0
    jmp after_addi
addi_r2:
    add R2, edx
    cmp R2, 0
    jne addi_nz2
    mov zeroFlag, 1
    jmp after_addi
addi_nz2:
    mov zeroFlag, 0
    jmp after_addi
addi_r3:
    add R3, edx
    cmp R3, 0
    jne addi_nz3
    mov zeroFlag, 1
    jmp after_addi
addi_nz3:
    mov zeroFlag, 0
    jmp after_addi
addi_r4:
    add R4, edx
    cmp R4, 0
    jne addi_nz4
    mov zeroFlag, 1
    jmp after_addi
addi_nz4:
    mov zeroFlag, 0
after_addi:
    add PC, 3
    jmp main_loop

; =============================================================
; SUBI reg, imm
; =============================================================
do_subi:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]
    mov edx, program[ebx*4 + 8]
    cmp ecx, 1
    je subi_r1
    cmp ecx, 2
    je subi_r2
    cmp ecx, 3
    je subi_r3
    cmp ecx, 4
    je subi_r4
    jmp after_subi
subi_r1:
    sub R1, edx
    cmp R1, 0
    jne subi_nz1
    mov zeroFlag, 1
    jmp after_subi
subi_nz1:
    mov zeroFlag, 0
    jmp after_subi
subi_r2:
    sub R2, edx
    cmp R2, 0
    jne subi_nz2
    mov zeroFlag, 1
    jmp after_subi
subi_nz2:
    mov zeroFlag, 0
    jmp after_subi
subi_r3:
    sub R3, edx
    cmp R3, 0
    jne subi_nz3
    mov zeroFlag, 1
    jmp after_subi
subi_nz3:
    mov zeroFlag, 0
    jmp after_subi
subi_r4:
    sub R4, edx
    cmp R4, 0
    jne subi_nz4
    mov zeroFlag, 1
    jmp after_subi
subi_nz4:
    mov zeroFlag, 0
after_subi:
    add PC, 3
    jmp main_loop

; =============================================================
; MULI reg, imm
; =============================================================
do_muli:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]
    mov edx, program[ebx*4 + 8]
    cmp ecx, 1
    je muli_r1
    cmp ecx, 2
    je muli_r2
    cmp ecx, 3
    je muli_r3
    cmp ecx, 4
    je muli_r4
    jmp after_muli
muli_r1:
    mov eax, R1
    imul eax, edx
    mov R1, eax
    cmp R1, 0
    jne muli_nz1
    mov zeroFlag, 1
    jmp after_muli
muli_nz1:
    mov zeroFlag, 0
    jmp after_muli
muli_r2:
    mov eax, R2
    imul eax, edx
    mov R2, eax
    cmp R2, 0
    jne muli_nz2
    mov zeroFlag, 1
    jmp after_muli
muli_nz2:
    mov zeroFlag, 0
    jmp after_muli
muli_r3:
    mov eax, R3
    imul eax, edx
    mov R3, eax
    cmp R3, 0
    jne muli_nz3
    mov zeroFlag, 1
    jmp after_muli
muli_nz3:
    mov zeroFlag, 0
    jmp after_muli
muli_r4:
    mov eax, R4
    imul eax, edx
    mov R4, eax
    cmp R4, 0
    jne muli_nz4
    mov zeroFlag, 1
    jmp after_muli
muli_nz4:
    mov zeroFlag, 0
after_muli:
    add PC, 3
    jmp main_loop
; =============================================================
; DIVI reg, imm
; =============================================================
do_divi:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]
    mov edx, program[ebx*4 + 8]
    cmp edx, 0
    je divi_by_zero
    push ebx
    mov ebx, edx          ; divisor (immediate)
    cmp ecx, 1
    je divi_r1
    cmp ecx, 2
    je divi_r2
    cmp ecx, 3
    je divi_r3
    cmp ecx, 4
    je divi_r4
    pop ebx
    jmp after_divi
divi_r1:
    mov eax, R1
    xor edx, edx
    div ebx
    mov R1, eax
    cmp R1, 0
    jne divi_nz1
    mov zeroFlag, 1
    jmp after_divi
divi_nz1:
    mov zeroFlag, 0
    jmp after_divi
divi_r2:
    mov eax, R2
    xor edx, edx
    div ebx
    mov R2, eax
    cmp R2, 0
    jne divi_nz2
    mov zeroFlag, 1
    jmp after_divi
divi_nz2:
    mov zeroFlag, 0
    jmp after_divi
divi_r3:
    mov eax, R3
    xor edx, edx
    div ebx
    mov R3, eax
    cmp R3, 0
    jne divi_nz3
    mov zeroFlag, 1
    jmp after_divi
divi_nz3:
    mov zeroFlag, 0
    jmp after_divi
divi_r4:
    mov eax, R4
    xor edx, edx
    div ebx
    mov R4, eax
    cmp R4, 0
    jne divi_nz4
    mov zeroFlag, 1
    jmp after_divi
divi_nz4:
    mov zeroFlag, 0
after_divi:
    pop ebx
    add PC, 3
    jmp main_loop

divi_by_zero:
    mov edx, OFFSET divZeroMsg
    call WriteString
    call Crlf
    jmp vm_exit

; =============================================================
; JC target
; Format: [opcode=34] [target_index]
; Jump if carryFlag = 1
; =============================================================
do_jc:
    cmp carryFlag, 1
    jne jc_not_taken
    ; jump taken
    mov ebx, PC
    mov eax, program[ebx*4 + 4]
    mov PC, eax
    jmp main_loop
jc_not_taken:
    add PC, 2
    jmp main_loop

; =============================================================
; JNC target
; Format: [opcode=35] [target_index]
; Jump if carryFlag = 0
; =============================================================
do_jnc:
    cmp carryFlag, 0
    jne jnc_not_taken
    ; jump taken
    mov ebx, PC
    mov eax, program[ebx*4 + 4]
    mov PC, eax
    jmp main_loop
jnc_not_taken:
    add PC, 2
    jmp main_loop

; =============================================================
; JO target
; =============================================================
do_jo:
    cmp overflowFlag, 1
    jne jo_not_taken
    mov ebx, PC
    mov eax, program[ebx*4 + 4]
    mov PC, eax
    jmp main_loop
jo_not_taken:
    add PC, 2
    jmp main_loop

; =============================================================
; JNO target
; =============================================================
do_jno:
    cmp overflowFlag, 0
    jne jno_not_taken
    mov ebx, PC
    mov eax, program[ebx*4 + 4]
    mov PC, eax
    jmp main_loop
jno_not_taken:
    add PC, 2
    jmp main_loop

; =============================================================
; ADC
; =============================================================
do_adc:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]
    mov edx, program[ebx*4 + 8]

    cmp edx, 1
    je adc_src_r1
    cmp edx, 2
    je adc_src_r2
    cmp edx, 3
    je adc_src_r3
    cmp edx, 4
    je adc_src_r4
    jmp after_adc

adc_src_r1:
    mov eax, R1
    jmp adc_calc
adc_src_r2:
    mov eax, R2
    jmp adc_calc
adc_src_r3:
    mov eax, R3
    jmp adc_calc
adc_src_r4:
    mov eax, R4

adc_calc:
    add eax, carryFlag
    cmp ecx, 1
    je adc_dest_r1
    cmp ecx, 2
    je adc_dest_r2
    cmp ecx, 3
    je adc_dest_r3
    cmp ecx, 4
    je adc_dest_r4
    jmp after_adc

adc_dest_r1:
    mov ebx, R1
    add ebx, eax
    pushfd
    pop edx
    test edx, 1
    jz adc_cf_clear1
    mov carryFlag, 1
    jmp adc_of_chk1
adc_cf_clear1:
    mov carryFlag, 0
adc_of_chk1:
    test edx, 800h
    jz adc_of_clear1
    mov overflowFlag, 1
    jmp adc_store1
adc_of_clear1:
    mov overflowFlag, 0
adc_store1:
    mov R1, ebx
    cmp ebx, 0
    jne adc_nz1
    mov zeroFlag, 1
    jmp after_adc
adc_nz1:
    mov zeroFlag, 0
    jmp after_adc

adc_dest_r2:
    mov ebx, R2
    add ebx, eax
    pushfd
    pop edx
    test edx, 1
    jz adc_cf_clear2
    mov carryFlag, 1
    jmp adc_of_chk2
adc_cf_clear2:
    mov carryFlag, 0
adc_of_chk2:
    test edx, 800h
    jz adc_of_clear2
    mov overflowFlag, 1
    jmp adc_store2
adc_of_clear2:
    mov overflowFlag, 0
adc_store2:
    mov R2, ebx
    cmp ebx, 0
    jne adc_nz2
    mov zeroFlag, 1
    jmp after_adc
adc_nz2:
    mov zeroFlag, 0
    jmp after_adc

adc_dest_r3:
    mov ebx, R3
    add ebx, eax
    pushfd
    pop edx
    test edx, 1
    jz adc_cf_clear3
    mov carryFlag, 1
    jmp adc_of_chk3
adc_cf_clear3:
    mov carryFlag, 0
adc_of_chk3:
    test edx, 800h
    jz adc_of_clear3
    mov overflowFlag, 1
    jmp adc_store3
adc_of_clear3:
    mov overflowFlag, 0
adc_store3:
    mov R3, ebx
    cmp ebx, 0
    jne adc_nz3
    mov zeroFlag, 1
    jmp after_adc
adc_nz3:
    mov zeroFlag, 0
    jmp after_adc

adc_dest_r4:
    mov ebx, R4
    add ebx, eax
    pushfd
    pop edx
    test edx, 1
    jz adc_cf_clear4
    mov carryFlag, 1
    jmp adc_of_chk4
adc_cf_clear4:
    mov carryFlag, 0
adc_of_chk4:
    test edx, 800h
    jz adc_of_clear4
    mov overflowFlag, 1
    jmp adc_store4
adc_of_clear4:
    mov overflowFlag, 0
adc_store4:
    mov R4, ebx
    cmp ebx, 0
    jne adc_nz4
    mov zeroFlag, 1
    jmp after_adc
adc_nz4:
    mov zeroFlag, 0

after_adc:
    add PC, 3
    jmp main_loop

; =============================================================
; SBB dest, src
; Format: [opcode=39] [dest] [src]
; dest = dest - src - carryFlag
; Updates flags
; =============================================================
do_sbb:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; dest
    mov edx, program[ebx*4 + 8]   ; src

    ; get src value
    cmp edx, 1
    je sbb_src_r1
    cmp edx, 2
    je sbb_src_r2
    cmp edx, 3
    je sbb_src_r3
    cmp edx, 4
    je sbb_src_r4
    jmp after_sbb

sbb_src_r1:
    mov eax, R1
    jmp sbb_calc
sbb_src_r2:
    mov eax, R2
    jmp sbb_calc
sbb_src_r3:
    mov eax, R3
    jmp sbb_calc
sbb_src_r4:
    mov eax, R4

sbb_calc:
    ; subtract carryFlag from eax (since we'll do dest - src - carry)
    add eax, carryFlag          ; eax = src + carry
    ; now subtract from dest
    cmp ecx, 1
    je sbb_dest_r1
    cmp ecx, 2
    je sbb_dest_r2
    cmp ecx, 3
    je sbb_dest_r3
    cmp ecx, 4
    je sbb_dest_r4
    jmp after_sbb

sbb_dest_r1:
    mov ebx, R1
    sub ebx, eax
    pushfd
    pop edx
    test edx, 1
    jz sbb_cf_clear1
    mov carryFlag, 1
    jmp sbb_of_chk1
sbb_cf_clear1:
    mov carryFlag, 0
sbb_of_chk1:
    test edx, 800h
    jz sbb_of_clear1
    mov overflowFlag, 1
    jmp sbb_store1
sbb_of_clear1:
    mov overflowFlag, 0
sbb_store1:
    mov R1, ebx
    cmp ebx, 0
    jne sbb_nz1
    mov zeroFlag, 1
    jmp after_sbb
sbb_nz1:
    mov zeroFlag, 0
    jmp after_sbb

sbb_dest_r2:
    mov ebx, R2
    sub ebx, eax
    pushfd
    pop edx
    test edx, 1
    jz sbb_cf_clear2
    mov carryFlag, 1
    jmp sbb_of_chk2
sbb_cf_clear2:
    mov carryFlag, 0
sbb_of_chk2:
    test edx, 800h
    jz sbb_of_clear2
    mov overflowFlag, 1
    jmp sbb_store2
sbb_of_clear2:
    mov overflowFlag, 0
sbb_store2:
    mov R2, ebx
    cmp ebx, 0
    jne sbb_nz2
    mov zeroFlag, 1
    jmp after_sbb
sbb_nz2:
    mov zeroFlag, 0
    jmp after_sbb

sbb_dest_r3:
    mov ebx, R3
    sub ebx, eax
    pushfd
    pop edx
    test edx, 1
    jz sbb_cf_clear3
    mov carryFlag, 1
    jmp sbb_of_chk3
sbb_cf_clear3:
    mov carryFlag, 0
sbb_of_chk3:
    test edx, 800h
    jz sbb_of_clear3
    mov overflowFlag, 1
    jmp sbb_store3
sbb_of_clear3:
    mov overflowFlag, 0
sbb_store3:
    mov R3, ebx
    cmp ebx, 0
    jne sbb_nz3
    mov zeroFlag, 1
    jmp after_sbb
sbb_nz3:
    mov zeroFlag, 0
    jmp after_sbb

sbb_dest_r4:
    mov ebx, R4
    sub ebx, eax
    pushfd
    pop edx
    test edx, 1
    jz sbb_cf_clear4
    mov carryFlag, 1
    jmp sbb_of_chk4
sbb_cf_clear4:
    mov carryFlag, 0
sbb_of_chk4:
    test edx, 800h
    jz sbb_of_clear4
    mov overflowFlag, 1
    jmp sbb_store4
sbb_of_clear4:
    mov overflowFlag, 0
sbb_store4:
    mov R4, ebx
    cmp ebx, 0
    jne sbb_nz4
    mov zeroFlag, 1
    jmp after_sbb
sbb_nz4:
    mov zeroFlag, 0

after_sbb:
    add PC, 3
    jmp main_loop

; =============================================================
;SHLD
; =============================================================
do_shld:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; dest reg index
    mov edx, program[ebx*4 + 8]   ; src reg index
    mov esi, program[ebx*4 + 12]  ; shift count
    and esi, 31
    cmp esi, 0
    je shld_skip

    ; save dest index in ebp
    mov ebp, ecx

    ; get dest value into eax
    cmp ecx, 1
    je shld_d1
    cmp ecx, 2
    je shld_d2
    cmp ecx, 3
    je shld_d3
    cmp ecx, 4
    je shld_d4
    jmp after_shld

shld_d1:
    mov eax, R1
    jmp shld_getsrc
shld_d2:
    mov eax, R2
    jmp shld_getsrc
shld_d3:
    mov eax, R3
    jmp shld_getsrc
shld_d4:
    mov eax, R4

shld_getsrc:
    ; get src value into ebx
    cmp edx, 1
    je shld_s1
    cmp edx, 2
    je shld_s2
    cmp edx, 3
    je shld_s3
    cmp edx, 4
    je shld_s4
    jmp after_shld

shld_s1:
    mov ebx, R1
    jmp shld_do
shld_s2:
    mov ebx, R2
    jmp shld_do
shld_s3:
    mov ebx, R3
    jmp shld_do
shld_s4:
    mov ebx, R4

shld_do:
    mov ecx, esi          ; shift count in cl
    shld eax, ebx, cl

    ; restore dest index from ebp
    mov ecx, ebp

    ; store result back
    cmp ecx, 1
    je shld_st1
    cmp ecx, 2
    je shld_st2
    cmp ecx, 3
    je shld_st3
    cmp ecx, 4
    je shld_st4
    jmp shld_flags

shld_st1:
    mov R1, eax
    jmp shld_flags
shld_st2:
    mov R2, eax
    jmp shld_flags
shld_st3:
    mov R3, eax
    jmp shld_flags
shld_st4:
    mov R4, eax

shld_flags:
    cmp eax, 0
    jne shld_nz
    mov zeroFlag, 1
    jmp after_shld
shld_nz:
    mov zeroFlag, 0

shld_skip:
after_shld:
    add PC, 4
    jmp main_loop

; =============================================================
;SHRD
; =============================================================
do_shrd:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; dest reg index
    mov edx, program[ebx*4 + 8]   ; src reg index
    mov esi, program[ebx*4 + 12]  ; shift count
    and esi, 31
    cmp esi, 0
    je shrd_skip

    mov ebp, ecx                  ; save dest index

    ; get dest value into eax
    cmp ecx, 1
    je shrd_d1
    cmp ecx, 2
    je shrd_d2
    cmp ecx, 3
    je shrd_d3
    cmp ecx, 4
    je shrd_d4
    jmp after_shrd

shrd_d1:
    mov eax, R1
    jmp shrd_getsrc
shrd_d2:
    mov eax, R2
    jmp shrd_getsrc
shrd_d3:
    mov eax, R3
    jmp shrd_getsrc
shrd_d4:
    mov eax, R4

shrd_getsrc:
    cmp edx, 1
    je shrd_s1
    cmp edx, 2
    je shrd_s2
    cmp edx, 3
    je shrd_s3
    cmp edx, 4
    je shrd_s4
    jmp after_shrd

shrd_s1:
    mov ebx, R1
    jmp shrd_do
shrd_s2:
    mov ebx, R2
    jmp shrd_do
shrd_s3:
    mov ebx, R3
    jmp shrd_do
shrd_s4:
    mov ebx, R4

shrd_do:
    mov ecx, esi
    shrd eax, ebx, cl

    mov ecx, ebp                  ; restore dest index

    cmp ecx, 1
    je shrd_st1
    cmp ecx, 2
    je shrd_st2
    cmp ecx, 3
    je shrd_st3
    cmp ecx, 4
    je shrd_st4
    jmp shrd_flags

shrd_st1:
    mov R1, eax
    jmp shrd_flags
shrd_st2:
    mov R2, eax
    jmp shrd_flags
shrd_st3:
    mov R3, eax
    jmp shrd_flags
shrd_st4:
    mov R4, eax

shrd_flags:
    cmp eax, 0
    jne shrd_nz
    mov zeroFlag, 1
    jmp after_shrd
shrd_nz:
    mov zeroFlag, 0

shrd_skip:
after_shrd:
    add PC, 4
    jmp main_loop

; =============================================================
; BSF dest, src   (opcode 42)
; Bit Scan Forward: finds lowest set bit index (0..31) in src.
; Result stored in dest. If src == 0, dest = 0 and zeroFlag = 1.
; Format: [42] [dest_reg] [src_reg] (3 DWORDs)
; =============================================================
do_bsf:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; dest register index
    mov edx, program[ebx*4 + 8]   ; src register index

    ; Get source value into eax
    cmp edx, 1
    je bsf_src_r1
    cmp edx, 2
    je bsf_src_r2
    cmp edx, 3
    je bsf_src_r3
    cmp edx, 4
    je bsf_src_r4
    jmp after_bsf

bsf_src_r1:
    mov eax, R1
    jmp bsf_scan
bsf_src_r2:
    mov eax, R2
    jmp bsf_scan
bsf_src_r3:
    mov eax, R3
    jmp bsf_scan
bsf_src_r4:
    mov eax, R4

bsf_scan:
    ; Use x86 BSF instruction on the value in eax.
    ; BSF eax, eax sets ZF if eax==0, and stores bit index in eax.
    bsf eax, eax
    jz bsf_zero

    ; Non‑zero: store bit index into destination register
    cmp ecx, 1
    je bsf_dest_r1
    cmp ecx, 2
    je bsf_dest_r2
    cmp ecx, 3
    je bsf_dest_r3
    cmp ecx, 4
    je bsf_dest_r4
    jmp after_bsf

bsf_dest_r1:
    mov R1, eax
    jmp bsf_set_zf0
bsf_dest_r2:
    mov R2, eax
    jmp bsf_set_zf0
bsf_dest_r3:
    mov R3, eax
    jmp bsf_set_zf0
bsf_dest_r4:
    mov R4, eax

bsf_set_zf0:
    mov zeroFlag, 0
    jmp after_bsf

bsf_zero:
    ; Source was zero: store 0 in destination, set zeroFlag = 1
    xor eax, eax
    cmp ecx, 1
    je bsf_zero_dest_r1
    cmp ecx, 2
    je bsf_zero_dest_r2
    cmp ecx, 3
    je bsf_zero_dest_r3
    cmp ecx, 4
    je bsf_zero_dest_r4
    jmp after_bsf

bsf_zero_dest_r1:
    mov R1, eax
    jmp bsf_set_zf1
bsf_zero_dest_r2:
    mov R2, eax
    jmp bsf_set_zf1
bsf_zero_dest_r3:
    mov R3, eax
    jmp bsf_set_zf1
bsf_zero_dest_r4:
    mov R4, eax

bsf_set_zf1:
    mov zeroFlag, 1

after_bsf:
    add PC, 3
    jmp main_loop

; =============================================================
; BSR dest, src   (opcode 43)
; Bit Scan Reverse: finds highest set bit index (0..31) in src.
; Result stored in dest. If src == 0, dest = 0 and zeroFlag = 1.
; Format: [43] [dest_reg] [src_reg] (3 DWORDs)
; =============================================================
do_bsr:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; dest register index
    mov edx, program[ebx*4 + 8]   ; src register index

    ; Get source value into eax
    cmp edx, 1
    je bsr_src_r1
    cmp edx, 2
    je bsr_src_r2
    cmp edx, 3
    je bsr_src_r3
    cmp edx, 4
    je bsr_src_r4
    jmp after_bsr

bsr_src_r1:
    mov eax, R1
    jmp bsr_scan
bsr_src_r2:
    mov eax, R2
    jmp bsr_scan
bsr_src_r3:
    mov eax, R3
    jmp bsr_scan
bsr_src_r4:
    mov eax, R4

bsr_scan:
    ; Use x86 BSR instruction
    bsr eax, eax
    jz bsr_zero

    ; Non‑zero: store bit index into destination
    cmp ecx, 1
    je bsr_dest_r1
    cmp ecx, 2
    je bsr_dest_r2
    cmp ecx, 3
    je bsr_dest_r3
    cmp ecx, 4
    je bsr_dest_r4
    jmp after_bsr

bsr_dest_r1:
    mov R1, eax
    jmp bsr_set_zf0
bsr_dest_r2:
    mov R2, eax
    jmp bsr_set_zf0
bsr_dest_r3:
    mov R3, eax
    jmp bsr_set_zf0
bsr_dest_r4:
    mov R4, eax

bsr_set_zf0:
    mov zeroFlag, 0
    jmp after_bsr

bsr_zero:
    xor eax, eax
    cmp ecx, 1
    je bsr_zero_dest_r1
    cmp ecx, 2
    je bsr_zero_dest_r2
    cmp ecx, 3
    je bsr_zero_dest_r3
    cmp ecx, 4
    je bsr_zero_dest_r4
    jmp after_bsr

bsr_zero_dest_r1:
    mov R1, eax
    jmp bsr_set_zf1
bsr_zero_dest_r2:
    mov R2, eax
    jmp bsr_set_zf1
bsr_zero_dest_r3:
    mov R3, eax
    jmp bsr_set_zf1
bsr_zero_dest_r4:
    mov R4, eax

bsr_set_zf1:
    mov zeroFlag, 1

after_bsr:
    add PC, 3
    jmp main_loop

; =============================================================
; READINT reg
; =============================================================
do_readint:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; register index

    ; Print prompt
    mov edx, OFFSET promptInt
    call WriteString

    call ReadInt                   ; returns integer in eax

    cmp ecx, 1
    je readint_r1
    cmp ecx, 2
    je readint_r2
    cmp ecx, 3
    je readint_r3
    cmp ecx, 4
    je readint_r4
    jmp after_readint

readint_r1:
    mov R1, eax
    jmp after_readint
readint_r2:
    mov R2, eax
    jmp after_readint
readint_r3:
    mov R3, eax
    jmp after_readint
readint_r4:
    mov R4, eax

after_readint:
    add PC, 2
    jmp main_loop

; =============================================================
; READCHAR reg
; =============================================================
do_readchar:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; register index

    ; Print prompt
    mov edx, OFFSET promptChar
    call WriteString

    call ReadChar                  ; returns character in al
    movzx eax, al                  ; zero-extend to 32 bits

    cmp ecx, 1
    je readchar_r1
    cmp ecx, 2
    je readchar_r2
    cmp ecx, 3
    je readchar_r3
    cmp ecx, 4
    je readchar_r4
    jmp after_readchar

readchar_r1:
    mov R1, eax
    jmp after_readchar
readchar_r2:
    mov R2, eax
    jmp after_readchar
readchar_r3:
    mov R3, eax
    jmp after_readchar
readchar_r4:
    mov R4, eax

after_readchar:
    add PC, 2
    jmp main_loop

; =============================================================
; PRINTCHAR reg   (opcode 46)
; Prints a single character from the low byte of the register
; =============================================================
do_printchar:
    mov ebx, PC
    mov ecx, program[ebx*4 + 4]   ; register index

    ; get register value into eax
    cmp ecx, 1
    je pchar_r1
    cmp ecx, 2
    je pchar_r2
    cmp ecx, 3
    je pchar_r3
    cmp ecx, 4
    je pchar_r4
    jmp after_pchar

pchar_r1:
    mov eax, R1
    jmp pchar_do
pchar_r2:
    mov eax, R2
    jmp pchar_do
pchar_r3:
    mov eax, R3
    jmp pchar_do
pchar_r4:
    mov eax, R4

pchar_do:
    call WriteChar          ; prints the low byte of eax

after_pchar:
    add PC, 2
    jmp main_loop

; =============================================================
; do_println
; =============================================================
do_println:
    call Crlf
    add PC, 1
    jmp main_loop

; =============================================================
; Error handlers
; =============================================================
stack_overflow:
    mov edx, OFFSET overflowMsg
    call WriteString
    call Crlf
    jmp vm_exit

stack_underflow:
    mov edx, OFFSET underflowMsg
    call WriteString
    call Crlf
    jmp vm_exit

div_by_zero_error:
    mov edx, OFFSET divZeroMsg
    call WriteString
    call Crlf
    jmp vm_exit

vm_exit:
    exit

main ENDP
END main