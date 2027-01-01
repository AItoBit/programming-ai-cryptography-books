/* Linux RV64I syscall harness. CASE is supplied to the assembler. */
.option norvc
.option norelax
.text
.globl _start, region_begin, region_end
_start:
    la      s0, values
    la      s4, output
    li      s1, 5
.if CASE == 1
    li      s2, -1
.elseif CASE == 2
    li      s2, 9
.else
    li      s2, 0
.endif
.ifdef BOARD_COUNTERS
    rdcycle s6
    rdinstret s7
.endif
region_begin:
.if CASE == 2
    sd      s2, 0(s0)
.endif
loop:
    ld      t0, 0(s0)
    add     s2, s2, t0
    addi    s0, s0, 8
    addi    s1, s1, -1
    bne     s1, zero, loop
    sub     s3, s2, t0
region_end:
.ifdef BOARD_COUNTERS
    rdinstret t1
    rdcycle t2
    sub     t1, t1, s7
    sub     t2, t2, s6
.else
    li      t1, 0
    li      t2, 0
.endif
    sd      s2, 0(s4)
    sd      s3, 8(s4)
    sd      s1, 16(s4)
    sd      t0, 24(s4)
    sd      t1, 32(s4)
    sd      t2, 40(s4)
    li      a0, 1
    addi    a1, s4, 0
    li      a2, 48
    li      a7, 64
    ecall
    li      a0, 0
    li      a7, 93
    ecall
.data
.balign 8
values:
.if CASE == 1
    .quad 1,0,0,0,0
.else
    .quad 3,1,4,1,5
.endif
output:
    .zero 48
