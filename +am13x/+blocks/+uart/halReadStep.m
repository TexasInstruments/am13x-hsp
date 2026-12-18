function [data, count, err] = halReadStep(uartName, maxBytes)
%HALREADSTEP HAL non-blocking receive of a UART HAL Read block.
%
%   [data, count, err] = am13x.blocks.uart.halReadStep(uartName, maxBytes)
%
%   Takes what is in the RX FIFO, up to maxBytes, with the SDK UART HAL API:
%   Uart_Hal_GetRxStatus reads the errors latched since the last step,
%   Uart_Hal_RxPolling and Uart_Hal_RxContinuePolling drain the FIFO,
%   Uart_Hal_RxAbort ends the transfer so the HAL instance never keeps a
%   pointer to the block's buffer. The calls are wrapped in am13x_uartHal_read
%   (include/am13x_uart_hal.h). The HAL instance is SYSCFG_HAL_<name>_Instance,
%   initialized by SYSCFG_HAL_Init().
%
%   data   uint8 column of maxBytes; unused elements are zero
%   count  uint32 number of bytes received this step
%   err    uint8 bit mask: 1 overrun, 2 break, 4 parity, 8 framing, 16 noise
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

uart = coder.const(feval('am13x.blocks.uart.getHalInstance', uartName, 'RX'));

data  = zeros(maxBytes, 1, 'uint8');
count = uint32(0);
err   = uint8(0);
count = coder.ceval('am13x_uartHal_read', ...
    coder.opaque('Uart_Hal_InstanceType*', uart.instDefine), ...
    coder.wref(data), uint32(maxBytes), coder.wref(err));
end
