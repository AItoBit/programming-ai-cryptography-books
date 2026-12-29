! Serial CPU control. The C ABI uses the same entry point as the GPU backends.
! Compile with strict IEEE addition order and FP contraction disabled.
function run_gpu(x, y, total, h, w, device, trials, ms, info, info_len) &
    bind(C, name="run_gpu") result(status)
  use iso_c_binding, only: c_int, c_float, c_double, c_char, c_null_char
  use iso_fortran_env, only: int64, compiler_version, compiler_options
  implicit none
  integer(c_int) :: status
  integer(c_int), value :: h, w, device, trials, info_len
  real(c_float), intent(in) :: x(*)
  real(c_float), intent(out) :: y(*), total
  real(c_double), intent(out) :: ms(*)
  character(kind=c_char), intent(out) :: info(*)
  integer, parameter :: block_size = 256, warmups = 3
  real(c_float), allocatable :: field(:,:), result_grid(:), partial(:)
  real(c_float) :: ns, ew
  integer :: n, iteration, i, j, base, groups, k, alloc_status
  integer(int64) :: tick_rate, first, last

  status = 1
  if (info_len < 1) return
  if (device /= 0) then
    call describe("The Fortran CPU control only accepts device 0")
    return
  end if
  if (min(h,w,trials) < 1 .or. int(h,int64)*w > 16000000_int64) then
    call describe("Bad dimensions or trial count")
    return
  end if
  call system_clock(count_rate=tick_rate)
  if (tick_rate <= 0) then
    call describe("No wall clock available")
    return
  end if

  n = h*w
  groups = (n+block_size-1)/block_size
  ! Fortran's first subscript is contiguous. Put the column index first
  ! so that each C row maps to one contiguous slice without transposition.
  allocate(field(0:w+1,0:h+1), result_grid(n), partial(groups), stat=alloc_status)
  if (alloc_status /= 0) then
    call describe("Could not allocate the CPU work arrays")
    return
  end if
  field = 0.0_c_float
  do iteration = 1-warmups, trials
    call system_clock(count=first)
    do i = 1, h
      base = (i-1)*w
      field(1:w,i) = x(base+1:base+w)
    end do
    do i = 1, h
      base = (i-1)*w
      do j = 1, w
        ns = field(j,i-1) + field(j,i+1)
        ew = field(j-1,i) + field(j+1,i)
        result_grid(base+j) = 0.5_c_float*field(j,i) + 0.125_c_float*(ns+ew)
      end do
    end do

    ! Each contiguous 256-element group produces one partial. Later passes
    ! compress in place, writing only after reading every input to that group.
    do k = 1, groups
      base = (k-1)*block_size
      partial(k) = reduce_group(result_grid(base+1:min(n,base+block_size)))
    end do
    j = groups
    do while (j > 1)
      do k = 1, (j+block_size-1)/block_size
        base = (k-1)*block_size
        partial(k) = reduce_group(partial(base+1:min(j,base+block_size)))
      end do
      j = (j+block_size-1)/block_size
    end do
    y(1:n) = result_grid
    total = partial(1)
    call system_clock(count=last)
    if (iteration > 0) then
      if (last <= first) then
        call describe("Clock wrap or insufficient resolution. Use a larger grid.")
        return
      end if
      ms(iteration) = 1000.0_c_double*real(last-first,c_double)/real(tick_rate,c_double)
    end if
  end do
  call describe("Fortran serial CPU, "//compiler_version()//" "//compiler_options())
  status = 0

contains
  pure function reduce_group(values) result(z)
    real(c_float), contiguous, intent(in) :: values(:)
    real(c_float) :: z, lanes(block_size)
    integer :: stride
    lanes(1:size(values)) = values
    lanes(size(values)+1:) = 0.0_c_float
    stride = block_size/2
    do while (stride > 0)
      lanes(1:stride) = lanes(1:stride) + lanes(stride+1:2*stride)
      stride = stride/2
    end do
    z = lanes(1)
  end function reduce_group

  subroutine describe(message)
    character(*), intent(in) :: message
    integer :: pos, length
    length = min(info_len-1, len_trim(message))
    do pos = 1, length
      info(pos) = message(pos:pos)
    end do
    info(length+1) = c_null_char
  end subroutine describe
end function run_gpu
