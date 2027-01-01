	.file	"kernels.c"
	.text
	.p2align 4
	.globl	affine
	.type	affine, @function
affine:
.LFB0:
	.cfi_startproc
	endbr64
	movq	%rdi, %rcx
	testq	%rdx, %rdx
	je	.L1
	leaq	-1(%rdx), %rax
	cmpq	$2, %rax
	jbe	.L8
	movq	%rdx, %rdi
	movdqa	.LC0(%rip), %xmm1
	xorl	%eax, %eax
	shrq	$2, %rdi
	salq	$4, %rdi
	.p2align 4,,10
	.p2align 3
.L4:
	movdqu	(%rsi,%rax), %xmm0
	movdqu	(%rsi,%rax), %xmm2
	pslld	$2, %xmm0
	paddd	%xmm2, %xmm0
	paddd	%xmm1, %xmm0
	movups	%xmm0, (%rcx,%rax)
	addq	$16, %rax
	cmpq	%rax, %rdi
	jne	.L4
	testb	$3, %dl
	je	.L1
	movq	%rdx, %rax
	andq	$-4, %rax
.L3:
	subq	%rax, %rdx
	cmpq	$1, %rdx
	je	.L6
	movq	.LC1(%rip), %xmm0
	movq	(%rsi,%rax,4), %xmm1
	paddd	%xmm1, %xmm0
	pslld	$2, %xmm1
	paddd	%xmm1, %xmm0
	movq	%xmm0, (%rcx,%rax,4)
	testb	$1, %dl
	je	.L1
	andq	$-2, %rdx
	addq	%rdx, %rax
.L6:
	movl	(%rsi,%rax,4), %edx
	leal	9(%rdx,%rdx,4), %edx
	movl	%edx, (%rcx,%rax,4)
.L1:
	ret
.L8:
	xorl	%eax, %eax
	jmp	.L3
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
	je	.L23
	xorl	%eax, %eax
	xorl	%ecx, %ecx
	.p2align 4,,10
	.p2align 3
.L25:
	addl	(%rsi,%rax,4), %ecx
	movl	%ecx, (%rdi,%rax,4)
	addq	$1, %rax
	cmpq	%rax, %rdx
	jne	.L25
.L23:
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
	je	.L44
	leaq	-1(%rcx), %rax
	pushq	%rbx
	.cfi_def_cfa_offset 16
	.cfi_offset 3, -16
	movq	%rdx, %r8
	movq	%rcx, %r11
	cmpq	$2, %rax
	jbe	.L35
	movq	%rcx, %rbx
	xorl	%eax, %eax
	shrq	$2, %rbx
	salq	$4, %rbx
	.p2align 4,,10
	.p2align 3
.L33:
	leaq	(%r8,%rax), %rdx
	movl	(%rdx), %r9d
	movl	4(%rdx), %ecx
	movl	8(%rdx), %r10d
	movl	12(%rdx), %edx
	movd	(%rsi,%r9,4), %xmm0
	pinsrd	$1, (%rsi,%rcx,4), %xmm0
	movd	(%rsi,%r10,4), %xmm1
	pinsrd	$1, (%rsi,%rdx,4), %xmm1
	punpcklqdq	%xmm1, %xmm0
	movups	%xmm0, (%rdi,%rax)
	addq	$16, %rax
	cmpq	%rax, %rbx
	jne	.L33
	testb	$3, %r11b
	je	.L30
	movq	%r11, %rax
	andq	$-4, %rax
.L32:
	movl	(%r8,%rax,4), %ecx
	leaq	0(,%rax,4), %rdx
	movl	(%rsi,%rcx,4), %ecx
	movl	%ecx, (%rdi,%rax,4)
	leaq	1(%rax), %rcx
	cmpq	%r11, %rcx
	jnb	.L30
	movl	4(%r8,%rdx), %ecx
	addq	$2, %rax
	movl	(%rsi,%rcx,4), %ecx
	movl	%ecx, 4(%rdi,%rdx)
	cmpq	%r11, %rax
	jnb	.L30
	movl	8(%r8,%rdx), %eax
	movl	(%rsi,%rax,4), %eax
	movl	%eax, 8(%rdi,%rdx)
.L30:
	popq	%rbx
	.cfi_def_cfa_offset 8
	ret
	.p2align 4,,10
	.p2align 3
.L44:
	.cfi_restore 3
	ret
.L35:
	.cfi_def_cfa_offset 16
	.cfi_offset 3, -16
	xorl	%eax, %eax
	jmp	.L32
	.cfi_endproc
.LFE2:
	.size	gather, .-gather
	.section	.rodata.cst16,"aM",@progbits,16
	.align 16
.LC0:
	.long	9
	.long	9
	.long	9
	.long	9
	.set	.LC1,.LC0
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
