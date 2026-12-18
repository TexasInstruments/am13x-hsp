function written = halWriteStep(uartName, u)
%HALWRITESTEP HAL non-blocking transmit of a UART HAL Write block.
%
%   written = am13x.blocks.uart.halWriteStep(uartName, u)
%
%   Sends the bytes of u (uint8, or any other numeric type sent low byte
%   first, see toBytes) with the SDK UART HAL API: Uart_Hal_TxPolling puts what
%   fits into the TX FIFO, Uart_Hal_TxContinuePolling finishes an element that
%   was started, Uart_Hal_TxAbort ends the transfer so the HAL instance never
%   keeps a pointer to the block's buffer. The calls are wrapped in
%   am13x_uartHal_write (include/am13x_uart_hal.h). written is the number of
%   bytes accepted (uint32), always a whole number of elements.
%   The HAL instance is SYSCFG_HAL_<name>_Instance, initialized by
%   SYSCFG_HAL_Init().
%
%  Copyright (C) 2026 Texas Instruments Incorporated
%
%  Redistribution and use in source and binary forms, with or without
%  modification, are permitted provided that the following conditions
%  are met:
%
%    Redistributions of source code must retain the above copyright
%    notice, this list of conditions and the following disclaimer.
%
%    Redistributions in binary form must reproduce the above copyright
%    notice, this list of conditions and the following disclaimer in the
%    documentation and/or other materials provided with the
%    distribution.
%
%    Neither the name of Texas Instruments Incorporated nor the names of
%    its contributors may be used to endorse or promote products derived
%    from this software without specific prior written permission.
%
%  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
%  "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
%  LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
%  A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
%  OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
%  SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
%  LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
%  DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
%  THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
%  (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
%  OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

%#codegen

uart = coder.const(feval('am13x.blocks.uart.getHalInstance', uartName, 'TX'));

[bytes, elemBytes] = am13x.blocks.uart.toBytes(u);
written = uint32(0);
written = coder.ceval('am13x_uartHal_write', ...
    coder.opaque('Uart_Hal_InstanceType*', uart.instDefine), ...
    coder.rref(bytes), uint32(numel(bytes)), elemBytes);
end
