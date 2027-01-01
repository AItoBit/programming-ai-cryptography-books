	.file	"kernels.c"
	.text
	.p2align 4
	.globl	affine
	.type	affine, @function
affine:
.LFB0:
	.cfi_startproc
	endbr64
	testq	%rdx, %rdx
	je	.L1
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L3:
	movl	(%rsi,%rax,4), %ecx
	leal	9(%rcx,%rcx,4), %ecx
	movl	%ecx, (%rdi,%rax,4)
	addq	$1, %rax
	cmpq	%rax, %rdx
	jne	.L3
.L1:
	ret
	.cfi_endproc
.LFE0:
	.size	affine, .-affine
	.p2align 4
	.globl	prefix
	.type	prefix, @function
prefix:
.LFB1:
	.cfi_startproc
	endbr64
	testq	%rdx, %rdx
	je	.L9
	xorl	%eax, %eax
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L11:
	addl	(%rsi,%rax,4), %ecx
	movl	%ecx, (%rdi,%rax,4)
	addq	$1, %rax
	cmpq	%rax, %rdx
	jne	.L11
.L9:
	ret
	.cfi_endproc
.LFE1:
	.size	prefix, .-prefix
	.p2align 4
	.globl	gather
	.type	gather, @function
gather:
.LFB2:
	.cfi_startproc
	endbr64
	testq	%rcx, %rcx
	je	.L16
	xorl	%eax, %eax
	.p2align 4,,10
	.p2align 3
.L18:
	movl	(%rdx,%rax,4), %r8d
	movl	(%rsi,%r8,4), %r8d
	movl	%r8d, (%rdi,%rax,4)
	addq	$1, %rax
	cmpq	%rax, %rcx
	jne	.L18
.L16:
	ret
	.cfi_endproc
.LFE2:
	.size	gather, .-gather
	.ident	"GCC: (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0"
	.section	.note.GNU-stack,"",@progbits
	.section	.note.gnu.property,"a"
	.align 8
	.long	1f - 0f
	.long	4f - 1f
	.long	5
0:
	.string	"GNU"
1:
	.align 8
	.long	0xc0000002
	.long	3f - 2f
2:
	.long	0x3
3:
	.align 8
4:
