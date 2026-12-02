#!/bin/bash
# Script para configurar el entorno de ARM
#

CONTENEDOR=2611b


# bandera "-h"
if [ "$1" == "-h" -o "$1" == "--help" ]; then
    echo "Uso: ./entorno.sh [directorio]"
    echo "Si se quiere ejecutar GDB para ARM se debe ejecutar:"
    echo ">>    qemu-arm-static -g 1234 [ejecutable] & gdb-arm"
    echo "paquetes instalados:"
    echo " - make"
    echo " - gcc"
    echo " - valgrind"
    echo " - gdb"
    echo " - gcc-arm-linux-gnueabi"
    echo " - gdb-multiarch"
    echo " - qemu-user-static"
    exit 0
fi

if [ $(uname -m) != "x86_64" ]; then
    echo "No se puede ejecutar el script en esta arquitectura"
    exit 1
fi

if ! docker --version > /dev/null 2>&1 ; then
    echo "Docker no está instalado"
    exit 1
fi

if ! docker image inspect joaquincaporalini/arquitectura:"$CONTENEDOR" > /dev/null 2>&1; then
    echo "La imagen joaquincaporalini/arquitectura:"$CONTENEDOR" no existe, se va a descargar"
    # docker build -t joaquincaporalini/arquitectura:"$CONTENEDOR" .
    docker pull joaquincaporalini/arquitectura:"$CONTENEDOR"
else
    echo "Entorno listo para usar"
fi

if [ "$#" -eq 0 ];then
    RUTA=$(pwd)
else
    RUTA=$1
fi

docker run -it --rm --name arquitectura -u $(id -u):$(id -g) -v $RUTA:/workspace -h arquitectura joaquincaporalini/arquitectura:"$CONTENEDOR"
