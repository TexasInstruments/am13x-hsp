function [data, count, err] = readStep(uartName, maxBytes)
%READSTEP Driverlib non-blocking receive of a UART Read block.
%
% err is a bit mask: 1 overrun, 2 break, 4 parity, 8 framing. The block never
% waits: it reads what is in the RX FIFO, up to maxBytes.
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

% RXDATA register error-bit masks from hw_unicommuart.h.
% Each raw read returns the data byte (bits 7:0) plus these status bits.
BRKERR_BIT = uint32(1024);   % bit 10: break error
PARERR_BIT = uint32(512);    % bit  9: parity error
FRMERR_BIT = uint32(256);    % bit  8: framing error
DATA_MASK  = uint32(255);    % bits 7:0: received data byte

uart = coder.const(feval('am13x.blocks.uart.getInstance', uartName, 'RX'));

data  = zeros(maxBytes, 1, 'uint8');
count = uint32(0);
err   = uint8(0);
for idx = 1:maxBytes
    isEmpty = true;
    isEmpty = coder.ceval('DL_UART_isRXFIFOEmpty', ...
        coder.opaque('DL_UNICOMM_Inst_Regs*', uart.instDefine));
    if isEmpty
        break;
    end
    % One read of RXDATA gives the data byte and its error bits together.
    raw = uint32(0);
    raw = coder.ceval('DL_UART_getErrorStatus', ...
        coder.opaque('DL_UNICOMM_Inst_Regs*', uart.instDefine), ...
        coder.opaque('uint32_T', ['(UNICOMMUART_RXDATA_DATA_MASK | ' ...
        'UNICOMMUART_RXDATA_BRKERR_SET | UNICOMMUART_RXDATA_PARERR_SET | ' ...
        'UNICOMMUART_RXDATA_FRMERR_SET)']));
    data(idx) = uint8(bitand(raw, DATA_MASK));
    count = count + uint32(1);
    % Map RXDATA error bits (10, 9, 8) to output err bits (2, 4, 8).
    if bitand(raw, BRKERR_BIT) ~= 0
        err = bitor(err, uint8(2));
    end
    if bitand(raw, PARERR_BIT) ~= 0
        err = bitor(err, uint8(4));
    end
    if bitand(raw, FRMERR_BIT) ~= 0
        err = bitor(err, uint8(8));
    end
end

% Overrun has no RXDATA bit, it is latched in the raw interrupt status.
overrun = uint32(0);
overrun = coder.ceval('DL_UART_getRawInterruptStatus', ...
    coder.opaque('DL_UNICOMM_Inst_Regs*', uart.instDefine), ...
    coder.opaque('uint32_T', 'DL_UART_INTERRUPT_OVERRUN_ERROR'));
if overrun ~= 0
    err = bitor(err, uint8(1));
    coder.ceval('DL_UART_clearInterruptStatus', ...
        coder.opaque('DL_UNICOMM_Inst_Regs*', uart.instDefine), ...
        coder.opaque('uint32_T', 'DL_UART_INTERRUPT_OVERRUN_ERROR'));
end
end
