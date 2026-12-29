/* C bindings avoid dependence on a vendor's compiler-specific Fortran modules.
   Only the halo function is used for data exchange within the timed solve. */
#include <mpi.h>
#include <stdio.h>
#include <stdlib.h>

static int id,p;
void start_world(int *rank,int *size) {
    MPI_Init(NULL,NULL);
    MPI_Comm_rank(MPI_COMM_WORLD,&id);
    MPI_Comm_size(MPI_COMM_WORLD,&p);
    *rank=id;
    *size=p;
}
void abort_world(void) { MPI_Abort(MPI_COMM_WORLD,1); }
void end_world(void)   { MPI_Finalize(); }
void wait_world(void)  { MPI_Barrier(MPI_COMM_WORLD); }
double seconds(void)   { return MPI_Wtime(); }

void halo(double *u,int n,int ny) {
    int pitch=n+1;
    double *low=u+pitch+1;     /* first interior point of the first owned row */
    double *high=u+ny*pitch+1; /* first interior point of the last owned row */
    MPI_Request req[4];
    int q=0;
    if(id>0)
        MPI_Irecv(low-pitch,n-1,MPI_DOUBLE,id-1,12,MPI_COMM_WORLD,&req[q++]);
    if(id+1<p)
        MPI_Irecv(high+pitch,n-1,MPI_DOUBLE,id+1,11,MPI_COMM_WORLD,&req[q++]);
    if(id>0)
        MPI_Isend(low,n-1,MPI_DOUBLE,id-1,11,MPI_COMM_WORLD,&req[q++]);
    if(id+1<p)
        MPI_Isend(high,n-1,MPI_DOUBLE,id+1,12,MPI_COMM_WORLD,&req[q++]);
    MPI_Waitall(q,req,MPI_STATUSES_IGNORE);
}

void report(int trial,const double values[3]) {
    double *all=id ? NULL : malloc(3*p*sizeof(*all));
    if(!id && !all) abort_world();
    MPI_Gather(values,3,MPI_DOUBLE,all,3,MPI_DOUBLE,0,MPI_COMM_WORLD);
    if(!id) {
        for(int r=0;r<p;r++)
            printf("%d,%d,%.17g,%.17g,%.17g\n",trial,r,all[3*r],all[3*r+1],all[3*r+2]);
        fflush(stdout);
    }
    free(all);
}

/* A single gather after the last trial produces a file for the independent
   reference check. Count whole rows so x boundary values are also verified. */
void gather_grid(const double *u,double *whole,int n,int ny) {
    int *counts=NULL,*offsets=NULL;
    if(!id) {
        counts=malloc(p*sizeof(*counts));
        offsets=malloc(p*sizeof(*offsets));
        if(!counts || !offsets) abort_world();
        int base=(n-1)/p,rem=(n-1)%p,first=1;
        for(int i=0;i<p;i++) {
            counts[i]=(base+(i<rem))*(n+1);
            offsets[i]=first*(n+1);
            first+=base+(i<rem);
        }
    }
    MPI_Gatherv(u+n+1,ny*(n+1),MPI_DOUBLE,whole,counts,offsets,MPI_DOUBLE,0,MPI_COMM_WORLD);
    free(counts);
    free(offsets);
}
