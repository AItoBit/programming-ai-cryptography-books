! Cell (i,j) is at (i/n,j/n). The first index is contiguous in memory.
module heat
  use iso_c_binding, only: dp => c_double
  implicit none
  real(dp), parameter :: r=0.125_dp, pi=acos(-1.0_dp)
contains
  subroutine parameters(n,reps,path)
    integer, intent(out) :: n,reps
    character(*), intent(out) :: path
    character(32) :: arg
    if(command_argument_count()/=3) error stop "usage: solver N REPEATS NEW_FIELD.bin"
    call get_command_argument(1,arg)
    read(arg,*) n
    call get_command_argument(2,arg)
    read(arg,*) reps
    call get_command_argument(3,path)
    if(n<4 .or. mod(n,4)/=0 .or. n>4096 .or. reps<1 .or. reps>200) &
      error stop "N must be a multiple of four in [4,4096], REPEATS in [1,200]"
  end subroutine

  subroutine fill(n,ny,offset,u)
    integer, intent(in) :: n,ny,offset
    real(dp), intent(out) :: u(0:n,0:ny+1)
    integer :: i,j
    u=0.0_dp
    do j=1,ny
      do i=1,n-1
        u(i,j)=sin(pi*i/n)*sin(pi*(j+offset)/n)
      end do
    end do
  end subroutine

  subroutine step(n,ny,u,v)
    integer, intent(in) :: n,ny
    real(dp), intent(in) :: u(0:n,0:ny+1)
    real(dp), intent(inout) :: v(0:n,0:ny+1)
    integer :: i,j
    do j=1,ny
      do i=1,n-1
        v(i,j)=(1.0_dp-4.0_dp*r)*u(i,j) + &
               r*((u(i-1,j)+u(i+1,j)) + (u(i,j-1)+u(i,j+1)))
      end do
    end do
  end subroutine

  subroutine save_grid(path,u)
    character(*), intent(in) :: path
    real(dp), intent(in) :: u(:,:)
    integer :: f
    open(newunit=f,file=trim(path),access='stream',form='unformatted',action='write',status='new')
    write(f) u
    close(f)
  end subroutine
end module
