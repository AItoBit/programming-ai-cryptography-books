! MPI slabs in y, with one halo row at either end. The numerical loop and
! decomposition live here. A C adapter keeps the MPI ABI compiler independent.
program parallel
  use heat
  use iso_c_binding, only: c_int
  implicit none
  interface
    subroutine start_world(id,p) bind(C)
      import c_int
      integer(c_int), intent(out) :: id,p
    end subroutine
    subroutine abort_world() bind(C)
    end subroutine
    subroutine end_world() bind(C)
    end subroutine
    subroutine wait_world() bind(C)
    end subroutine
    real(dp) function seconds() bind(C)
      import dp
    end function
    subroutine halo(u,n,ny) bind(C)
      import dp,c_int
      real(dp), intent(inout) :: u(*)
      integer(c_int), value :: n,ny
    end subroutine
    subroutine report(trial,values) bind(C)
      import dp,c_int
      integer(c_int),value :: trial
      real(dp),intent(in) :: values(3)
    end subroutine
    subroutine gather_grid(local,whole,n,ny) bind(C)
      import dp,c_int
      real(dp), intent(in) :: local(*)
      real(dp), intent(inout) :: whole(*)
      integer(c_int), value :: n,ny
    end subroutine
  end interface

  integer :: n,ny,offset,trial,reps,k,base,extra
  integer(c_int) :: id,p
  real(dp) :: t0,t,now,comm,calc
  character(4096) :: path
  real(dp), allocatable,target :: a(:,:),b(:,:)
  real(dp), allocatable :: grid(:,:)
  real(dp), pointer,contiguous :: u(:,:)=>null(),v(:,:),tmp(:,:)
  call parameters(n,reps,path)
  call start_world(id,p)
  if(p>n-1) then
    if(id==0) print '(a)', 'Need at least one interior row per rank'
    call abort_world()
  end if
  base=(n-1)/p
  extra=mod(n-1,p)
  ny=base+merge(1,0,id<extra)
  offset=id*base+min(id,extra)
  allocate(a(0:n,0:ny+1),b(0:n,0:ny+1))
  do trial=0,reps
    u=>a
    v=>b
    call fill(n,ny,offset,u)
    v=0.0_dp
    comm=0.0_dp
    calc=0.0_dp
    call wait_world()
    t0=seconds()
    t=t0
    do k=1,n*n/16
      if(p>1) then
        call halo(u,n,ny)
        now=seconds()
        comm=comm+(now-t)
        t=now
      end if
      call step(n,ny,u,v)
      tmp=>u
      u=>v
      v=>tmp
      now=seconds()
      calc=calc+(now-t)
      t=now
    end do
    if(trial>0) call report(trial,1000.0_dp*[calc,comm,t-t0])
  end do
  if(id==0) then
    allocate(grid(0:n,0:n))
  else
    allocate(grid(0:0,0:0))
  end if
  grid=0.0_dp
  call gather_grid(u,grid,n,ny)
  if(id==0) call save_grid(path,grid)
  call end_world()
end program
