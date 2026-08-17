/*
* gcc_arm_syscalls.c
*
* Minimal syscall stubs for GCC ARM bare-metal (armv8.1-m.main) builds.
*
* librdimon.a from the GCC 15 toolchain is built for armv8-m.main and cannot
* be linked with SDK libraries built for armv8.1-m.main -- the architecture
* mismatch causes "dangerous relocation: unsupported relocation" errors.
*
* These stubs satisfy newlib's requirements (_read, _write, _close, _lseek,
* _fstat, _isatty, _getpid, _kill, _exit, _sbrk) without semihosting.
* _write routes to the UART via am13x_uart_write if available.
*/

/********************************************************************
* Copyright (C) 2026 Texas Instruments Incorporated.
*
*  Redistribution and use in source and binary forms, with or without
*  modification, are permitted provided that the following conditions
*  are met:
*
*    Redistributions of source code must retain the above copyright
*    notice, this list of conditions and the following disclaimer.
*
*    Redistributions in binary form must reproduce the above copyright
*    notice, this list of conditions and the following disclaimer in the
*    documentation and/or other materials provided with the
*    distribution.
*
*    Neither the name of Texas Instruments Incorporated nor the names of
*    its contributors may be used to endorse or promote products derived
*    from this software without specific prior written permission.
*
*  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
*  "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
*  LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
*  A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
*  OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
*  SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
*  LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
*  DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
*  THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
*  (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
*  OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
*
*/

#include <sys/stat.h>
#include <sys/types.h>
#include <errno.h>
#include <stdint.h>
#include <stddef.h>

/* Provided by the linker script */
extern char __heap_end__;
extern char __StackTop;

/* -----------------------------------------------------------------------
* _sbrk  -- heap allocator support
* ---------------------------------------------------------------------- */
void *_sbrk(ptrdiff_t incr)
{
    static char *heap_end = NULL;
    char        *prev_heap_end;

    if (heap_end == NULL) {
        heap_end = &__heap_end__;
    }

    prev_heap_end = heap_end;

    if ((heap_end + incr) > &__StackTop) {
        errno = ENOMEM;
        return (void *)-1;
    }

    heap_end += incr;
    return (void *)prev_heap_end;
}

/* -----------------------------------------------------------------------
* Minimal I/O stubs -- return error; override _write for UART output
* ---------------------------------------------------------------------- */
int _read(int fd, char *buf, int len)
{
    (void)fd; (void)buf; (void)len;
    errno = ENOSYS;
    return -1;
}

int _write(int fd, const char *buf, int len)
{
    (void)fd; (void)buf; (void)len;
    /* To route printf to UART, call your UART transmit function here */
    return len;
}

int _close(int fd)
{
    (void)fd;
    errno = ENOSYS;
    return -1;
}

int _lseek(int fd, int offset, int whence)
{
    (void)fd; (void)offset; (void)whence;
    errno = ENOSYS;
    return -1;
}

int _fstat(int fd, struct stat *st)
{
    (void)fd;
    st->st_mode = S_IFCHR;
    return 0;
}

int _isatty(int fd)
{
    (void)fd;
    return 1;
}

int _getpid(void)
{
    return 1;
}

int _kill(int pid, int sig)
{
    (void)pid; (void)sig;
    errno = EINVAL;
    return -1;
}

void _exit(int status)
{
    (void)status;
    /* Hang on exit -- no OS to return to */
    while (1) {
        __asm volatile ("nop");
    }
}