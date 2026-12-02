# Entorno para ARM

Arquitectura del computador - LCC - UNR

Entorno dockerizado para compilar, ejecutar y depurar programas en **C** y ensamblador para arquitectura **ARM (32 bits)** desde una máquina host `x86_64`.

---

## Requisitos previos

- Sistema operativo Linux con arquitectura **`x86_64`** (verificado automáticamente por `entorno.sh`).
- **Docker** instalado y en ejecución (con permisos para ejecutar `docker`).

Si el script no tiene permisos de ejecución, otorgarlos con:

```bash
chmod +x entorno.sh
```

---

## Cómo usar `entorno.sh`

El script `entorno.sh` prepara y lanza el contenedor de trabajo montando tu carpeta de código dentro de `/workspace`.

### Opciones de uso

- **Iniciar usando el directorio actual:**
  ```bash
  ./entorno.sh
  ```
- **Iniciar montando un directorio específico:**
  ```bash
  ./entorno.sh /ruta/a/tu/proyecto
  ```
- **Ver la ayuda rápida y los paquetes instalados:**
  ```bash
  ./entorno.sh -h
  # o
  ./entorno.sh --help
  ```

### Qué hace el script internamente

1. Comprueba que la arquitectura del host sea `x86_64` (`uname -m`).
2. Verifica que `docker` esté instalado.
3. Busca la imagen local `joaquincaporalini/arquitectura:2611b`. Si no existe, la descarga de [Docker Hub](https://hub.docker.com/r/joaquincaporalini/arquitectura/tags).
4. Lanza una sesión interactiva de `bash` dentro del contenedor, ubicado en `/workspace`.

---

## Trabajar en C para ARM dentro del contenedor

Una vez dentro del contenedor (`alumno@arquitectura:/workspace$`), podés editar los archivos desde tu editor habitual en el host (VS Code, Vim, etc.) y usar la terminal del contenedor para compilar, ejecutar y depurar.

### 1. Compilar (compilación cruzada)

La imagen incluye el alias `gcc-arm`, que invoca `arm-linux-gnueabi-gcc -static`:

```bash
# Compilación básica (genera a.out)
gcc-arm programa.c

# Compilación con símbolos de depuración (recomendado para usar GDB)
gcc-arm -g programa.c -o programa
```

> **¿Por qué `-static`?** Al enlazar estáticamente, las bibliotecas estándar de C (`libc`) quedan incluidas dentro del ejecutable, evitando depender de librerías dinámicas ARM en tiempo de ejecución con QEMU.

También disponés directamente de:
- `arm-linux-gnueabi-gcc` (ARM 32-bit, *soft-float*)
- `arm-linux-gnueabihf-gcc` (ARM 32-bit, *hard-float*)
- `gcc`, `make`, `gdb` y `valgrind` (para pruebas nativas en `x86_64`)

### 2. Ejecutar binarios ARM

Para ejecutar un binario compilado para ARM usá el emulador en modo usuario `qemu-arm-static`:

```bash
qemu-arm-static ./programa
```

### 3. Depurar con GDB

#### Opción recomendada: comando `debugg`

La imagen incluye el comando `debugg` (instalado en `/usr/local/bin/debugg`), que automatiza el arranque de QEMU en modo servidor GDB y conecta `gdb-multiarch`:

```bash
# Depurar a.out en el puerto 1234 (valores por defecto)
debugg

# Depurar un ejecutable específico
debugg ./programa

# Depurar un ejecutable en un puerto específico
debugg ./programa 2345
```

#### Opción manual

También podés lanzar ambos procesos manualmente aprovechando el alias `gdb-arm`:

```bash
qemu-arm-static -g 1234 ./programa &
gdb-arm ./programa
```

---

## Cómo funciona Docker en este entorno

Al ejecutar `entorno.sh`, Docker corre el siguiente comando:

```bash
docker run -it --rm --name arquitectura -u $(id -u):$(id -g) -v $RUTA:/workspace -h arquitectura joaquincaporalini/arquitectura:2611b
```

### Detalle de cada parámetro

| Parámetro | Función |
| --- | --- |
| `-it` | Abre una terminal interactiva (`stdin` abierto + pseudo-TTY) para trabajar con `bash`. |
| `--rm` | Elimina el contenedor automáticamente al salir (`exit`), evitando acumular contenedores detenidos. |
| `--name arquitectura` | Asigna un nombre legible al contenedor en ejecución. |
| `-u $(id -u):$(id -g)` | Ejecuta el contenedor con el mismo UID y GID de tu usuario en el host, para que los archivos creados o compilados en `/workspace` conserven tus permisos y no queden como propiedad de `root`. |
| `-v $RUTA:/workspace` | Monta el directorio local (`$RUTA`) dentro de `/workspace` en el contenedor (*bind mount*). Los archivos se comparten en tiempo real y **persisten en tu disco** al cerrar el contenedor. |
| `-h arquitectura` | Define el hostname del contenedor como `arquitectura`. |

### ¿Cómo corre un binario ARM en una PC `x86_64`?

Docker **no virtualiza** un procesador ni un sistema operativo completo: el contenedor comparte el kernel Linux del host (`x86_64`) pero aísla el sistema de archivos y las herramientas.

1. **Compilación cruzada:** `arm-linux-gnueabi-gcc` es un programa `x86_64` que genera código máquina ARM (formato ELF ARM).
2. **Emulación en espacio de usuario (*user-mode emulation*):** `qemu-arm-static` interpreta y traduce las instrucciones ARM a `x86_64` al vuelo, y reenvía las llamadas al sistema (*syscalls*) al kernel Linux del host.
3. **Depuración remota:** Al ejecutar `qemu-arm-static -g 1234 ./programa`, QEMU detiene el programa antes de la primera instrucción y expone un servidor GDB en el puerto TCP `1234`. Luego `gdb-multiarch` se conecta a `localhost:1234` para inspeccionar registros ARM, memoria y desensamblado paso a paso.


## Cómo está construida la imagen

La imagen `joaquincaporalini/arquitectura:2611b` se define en [`Dockerfile`](https://github.com/JoaquinCaporalini/LCC-UNR-222-ContenedorARM/blob/Build/Dockerfile) y se construye en las siguientes etapas:

1. **Imagen base:**
   ```dockerfile
   FROM debian:trixie-backports
   ```
   Parte de una imagen oficial de Debian Trixie con soporte de *backports*.

2. **Instalación de herramientas:**
   ```dockerfile
   RUN apt-get update
   RUN apt-get install -y gcc make gdb valgrind gcc-arm-linux-gnueabi qemu-user-static binfmt-support gcc-arm-linux-gnueabihf gdb-multiarch
   ```
   Instala:
   - **`gcc-arm-linux-gnueabi` / `gcc-arm-linux-gnueabihf`**: compiladores cruzados de C/ensamblador para ARM 32-bit (*soft-float* y *hard-float*).
   - **`qemu-user-static`**: emulador QEMU estático en modo usuario (`qemu-arm-static`).
   - **`binfmt-support`**: soporte para registrar formatos binarios externos en el kernel.
   - **`gdb-multiarch`**: depurador GDB con soporte para arquitecturas distintas a la del host (ARM).
   - **`gcc`, `make`, `gdb`, `valgrind`**: herramientas estándar de compilación, automatización y análisis de memoria.

3. **Script auxiliar de depuración:**
   ```dockerfile
   COPY --chmod=755 debugg /usr/local/bin/debugg
   ```
   Copia el script [`debugg`](./debugg) dentro del `PATH` con permisos de ejecución para que pueda invocarse desde cualquier directorio del contenedor.

4. **Alias y prompt global en `/etc/bash.bashrc`:**
   ```dockerfile
   RUN echo 'alias gdb-arm="gdb-multiarch --eval-command=\"target remote localhost:1234\""' >> /etc/bash.bashrc && \
       echo 'alias gcc-arm="arm-linux-gnueabi-gcc -static"' >> /etc/bash.bashrc && \
       echo 'PS1="alumno@\h:\w\$ "' >> /etc/bash.bashrc
   ```
   Define atajos globales (disponibles para cualquier UID) para compilar en estático para ARM (`gcc-arm`), conectar GDB al puerto `1234` (`gdb-arm`) y mostrar un prompt legible (`alumno@arquitectura:...`).

5. **Directorio de trabajo y comando inicial:**
   ```dockerfile
   WORKDIR /workspace
   CMD ["/bin/bash"]
   ```
   Establece `/workspace` como directorio inicial (donde se monta el proyecto del usuario) e inicia `bash` al arrancar el contenedor.

