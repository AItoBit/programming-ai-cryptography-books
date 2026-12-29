! Standalone sequential heat equation solver. No MPI required.
program serial
  use iso_fortran_env, only: int64
  use heat
  implicit none
  integer :: n,trial,reps,k
  integer(int64) :: t0,t1,hz
  real(dp) :: ms
  character(4096) :: path
  real(dp), allocatable,target :: a(:,:),b(:,:)
  real(dp), pointer,contiguous :: u(:,:),v(:,:),tmp(:,:)
  call parameters(n,reps,path)
  allocate(a(0:n,0:n),b(0:n,0:n))
  call system_clock(count_rate=hz)
  if(hz<=0) error stop "no wall clock"
  do trial=0,reps
    u=>a
    v=>b
    call fill(n,n-1,0,u)
    v=0.0_dp
    call system_clock(count=t0)
    do k=1,n*n/16
      call step(n,n-1,u,v)
      tmp=>u
      u=>v
      v=>tmp
    end do
    call system_clock(count=t1)
    if(trial==0) cycle
    ms=1000.0_dp*real(t1-t0,dp)/real(hz,dp)
    write(*,'(i0,3(",",es24.16))') trial,ms,0.0_dp,ms
  end do
  call save_grid(path,u)
end program
