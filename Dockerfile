FROM debian:trixie-backports

RUN apt-get update

RUN apt-get install -y gcc make gdb valgrind gcc-arm-linux-gnueabi qemu-user-static binfmt-support gcc-arm-linux-gnueabihf gdb-multiarch

COPY --chmod=755 debugg /usr/local/bin/debugg

RUN echo 'alias gdb-arm="gdb-multiarch --eval-command=\"target remote localhost:1234\""' >> ~/.bashrc && \
    echo 'alias gcc-arm="arm-linux-gnueabi-gcc -static"' >> ~/.bashrc

WORKDIR /workspace

CMD ["/bin/bash"]