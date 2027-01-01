	.text
	.file	"kernels.c"
	.globl	affine                          # -- Begin function affine
	.p2align	4, 0x90
	.type	affine,@function
affine:                                 # @affine
	.cfi_startproc
# %bb.0:
	testq	%rdx, %rdx
	je	.LBB0_6
# %bb.1:
	movl	%edx, %eax
	andl	$3, %eax
	cmpq	$4, %rdx
	jae	.LBB0_7
# %bb.2:
	xorl	%ecx, %ecx
	jmp	.LBB0_3
.LBB0_7:
	andq	$-4, %rdx
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB0_8:                                # =>This Inner Loop Header: Depth=1
	movl	(%rsi,%rcx,4), %r8d
	leal	(%r8,%r8,4), %r8d
	addl	$9, %r8d
	movl	%r8d, (%rdi,%rcx,4)
	movl	4(%rsi,%rcx,4), %r8d
	leal	9(%r8,%r8,4), %r8d
	movl	%r8d, 4(%rdi,%rcx,4)
	movl	8(%rsi,%rcx,4), %r8d
	leal	9(%r8,%r8,4), %r8d
	movl	%r8d, 8(%rdi,%rcx,4)
	movl	12(%rsi,%rcx,4), %r8d
	leal	(%r8,%r8,4), %r8d
	addl	$9, %r8d
	movl	%r8d, 12(%rdi,%rcx,4)
	addq	$4, %rcx
	cmpq	%rcx, %rdx
	jne	.LBB0_8
.LBB0_3:
	testq	%rax, %rax
	je	.LBB0_6
# %bb.4:
	leaq	(%rdi,%rcx,4), %rdx
	leaq	(%rsi,%rcx,4), %rcx
	xorl	%esi, %esi
	.p2align	4, 0x90
.LBB0_5:                                # =>This Inner Loop Header: Depth=1
	movl	(%rcx,%rsi,4), %edi
	leal	(%rdi,%rdi,4), %edi
	addl	$9, %edi
	movl	%edi, (%rdx,%rsi,4)
	incq	%rsi
	cmpq	%rsi, %rax
	jne	.LBB0_5
.LBB0_6:
	retq
.Lfunc_end0:
	.size	affine, .Lfunc_end0-affine
	.cfi_endproc
                                        # -- End function
	.globl	prefix                          # -- Begin function prefix
	.p2align	4, 0x90
	.type	prefix,@function
prefix:                                 # @prefix
	.cfi_startproc
# %bb.0:
	testq	%rdx, %rdx
	je	.LBB1_6
# %bb.1:
	movl	%edx, %eax
	andl	$3, %eax
	cmpq	$4, %rdx
	jae	.LBB1_7
# %bb.2:
	xorl	%r8d, %r8d
	xorl	%ecx, %ecx
	jmp	.LBB1_3
.LBB1_7:
	andq	$-4, %rdx
	xorl	%r8d, %r8d
	xorl	%ecx, %ecx
	.p2align	4, 0x90
.LBB1_8:                                # =>This Inner Loop Header: Depth=1
	addl	(%rsi,%r8,4), %ecx
	movl	%ecx, (%rdi,%r8,4)
	addl	4(%rsi,%r8,4), %ecx
	movl	%ecx, 4(%rdi,%r8,4)
	addl	8(%rsi,%r8,4), %ecx
	movl	%ecx, 8(%rdi,%r8,4)
	addl	12(%rsi,%r8,4), %ecx
	movl	%ecx, 12(%rdi,%r8,4)
	addq	$4, %r8
	cmpq	%r8, %rdx
	jne	.LBB1_8
.LBB1_3:
	testq	%rax, %rax
	je	.LBB1_6
# %bb.4:
	leaq	(%rdi,%r8,4), %rdx
	leaq	(%rsi,%r8,4), %rsi
	xorl	%edi, %edi
	.p2align	4, 0x90
.LBB1_5:                                # =>This Inner Loop Header: Depth=1
	addl	(%rsi,%rdi,4), %ecx
	movl	%ecx, (%rdx,%rdi,4)
	incq	%rdi
	cmpq	%rdi, %rax
	jne	.LBB1_5
.LBB1_6:
	retq
.Lfunc_end1:
	.size	prefix, .Lfunc_end1-prefix
	.cfi_endproc
                                        # -- End function
	.globl	gather                          # -- Begin function gather
	.p2align	4, 0x90
	.type	gather,@function
gather:                                 # @gather
	.cfi_startproc
# %bb.0:
	testq	%rcx, %rcx
	je	.LBB2_6
# %bb.1:
	movl	%ecx, %eax
	andl	$3, %eax
	cmpq	$4, %rcx
	jae	.LBB2_7
# %bb.2:
	xorl	%r8d, %r8d
	jmp	.LBB2_3
.LBB2_7:
	andq	$-4, %rcx
	xorl	%r8d, %r8d
	.p2align	4, 0x90
.LBB2_8:                                # =>This Inner Loop Header: Depth=1
	movl	(%rdx,%r8,4), %r9d
	movl	(%rsi,%r9,4), %r9d
	movl	%r9d, (%rdi,%r8,4)
	movl	4(%rdx,%r8,4), %r9d
	movl	(%rsi,%r9,4), %r9d
	movl	%r9d, 4(%rdi,%r8,4)
	movl	8(%rdx,%r8,4), %r9d
	movl	(%rsi,%r9,4), %r9d
	movl	%r9d, 8(%rdi,%r8,4)
	movl	12(%rdx,%r8,4), %r9d
	movl	(%rsi,%r9,4), %r9d
	movl	%r9d, 12(%rdi,%r8,4)
	addq	$4, %r8
	cmpq	%r8, %rcx
	jne	.LBB2_8
.LBB2_3:
	testq	%rax, %rax
	je	.LBB2_6
# %bb.4:
	leaq	(%rdi,%r8,4), %rcx
	leaq	(%rdx,%r8,4), %rdx
	xorl	%edi, %edi
	.p2align	4, 0x90
.LBB2_5:                                # =>This Inner Loop Header: Depth=1
	movl	(%rdx,%rdi,4), %r8d
	movl	(%rsi,%r8,4), %r8d
	movl	%r8d, (%rcx,%rdi,4)
	incq	%rdi
	cmpq	%rdi, %rax
	jne	.LBB2_5
.LBB2_6:
	retq
.Lfunc_end2:
	.size	gather, .Lfunc_end2-gather
	.cfi_endproc
                                        # -- End function
	.ident	"Ubuntu clang version 18.1.3 (1ubuntu1)"
	.section	".note.GNU-stack","",@progbits
	.addrsig
