# Windows x64 with GCC and GNU Fortran (MSYS2 UCRT64) and Intel MPI.
param(
    [Parameter(Mandatory)][string] $MpiInclude,
    [Parameter(Mandatory)][string] $MpiLib,
    [Parameter(Mandatory)][string] $Sysroot,
    [string] $Destination = 'build'
)
$ErrorActionPreference = 'Stop'
$src = Join-Path $PSScriptRoot 'src'
$inc = (Resolve-Path -LiteralPath $MpiInclude).Path
$lib = (Resolve-Path -LiteralPath $MpiLib).Path
$sys = (Resolve-Path -LiteralPath $Sysroot).Path
New-Item -ItemType Directory -Path $Destination | Out-Null
Push-Location $Destination
try {
    $options = @('-std=f2008','-O3','-ffp-contract=off','-fno-fast-math','-Wall','-Wextra')
    gfortran.exe @options "$src/heat.f90" "$src/serial.f90" -static -o serial.exe
    if ($LASTEXITCODE) { throw "Fortran serial build failed" }
    gcc.exe "--sysroot=$sys" -std=c11 -O3 -Wall -Wextra -isystem $inc -c "$src/mpi_adapter.c" -o mpi_adapter.o
    if ($LASTEXITCODE) { throw "MPI adapter build failed" }
    gfortran.exe @options "$src/heat.f90" "$src/parallel.f90" mpi_adapter.o $lib -static -o parallel.exe
    if ($LASTEXITCODE) { throw "Fortran MPI build failed" }
} finally { Pop-Location }
