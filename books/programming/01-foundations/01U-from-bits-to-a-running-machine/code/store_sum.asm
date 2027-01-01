# Exercise extension: write the sum just past the five inputs.
movi r0, 0
movi r1, 32
movi r2, 5
loop:
load r3, r1
add r0, r3
addi r1, 1
dec r2
jnz r2, loop
store r0, r1
halt
