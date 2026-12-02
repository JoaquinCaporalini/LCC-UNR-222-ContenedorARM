# Script para configurar el entorno de ARM en Windows (PowerShell)
#

$CONTENEDOR = "2611b"
$IMAGEN = "joaquincaporalini/arquitectura:$CONTENEDOR"

# Bandera "-h" o "--help"
if ($args.Count -gt 0 -and ($args[0] -eq "-h" -or $args[0] -eq "--help")) {
    Write-Host "Uso: .\entornoW.ps1 [directorio]"
    Write-Host "Si se quiere ejecutar GDB para ARM se debe ejecutar:"
    Write-Host ">>    qemu-arm-static -g 1234 [ejecutable] & gdb-arm"
    Write-Host "paquetes instalados:"
    Write-Host " - make"
    Write-Host " - gcc"
    Write-Host " - valgrind"
    Write-Host " - gdb"
    Write-Host " - gcc-arm-linux-gnueabi"
    Write-Host " - gdb-multiarch"
    Write-Host " - qemu-user-static"
    exit 0
}

if ($env:PROCESSOR_ARCHITECTURE -ne "AMD64" -and $env:PROCESSOR_ARCHITEW6432 -ne "AMD64") {
    Write-Host "No se puede ejecutar el script en esta arquitectura"
    exit 1
}

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host "Docker no está instalado"
    exit 1
}

docker image inspect $IMAGEN *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host "La imagen $IMAGEN no existe, se va a descargar"
    # docker build -t $IMAGEN .
    docker pull $IMAGEN
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Error al descargar la imagen. Verificá que Docker Desktop esté en ejecución."
        exit 1
    }
} else {
    Write-Host "Entorno listo para usar"
}

if ($args.Count -eq 0) {
    $RUTA = (Get-Location).Path
} else {
    if (-not (Test-Path $args[0])) {
        Write-Host "El directorio '$($args[0])' no existe"
        exit 1
    }
    $RUTA = (Resolve-Path $args[0]).Path
}

docker run -it --rm --name arquitectura -v "${RUTA}:/workspace" -h arquitectura $IMAGEN
