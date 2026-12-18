function written = writeStep(uartName, txData)
%WRITESTEP Driverlib blocking transmit of a UART Write block.
%  Spins on DL_UART_isTXFIFOFull per byte so the full buffer is always sent.
%  txData is uint8, or any other numeric type sent low byte first (see toBytes).
%#codegen
uart = coder.const(feval('am13x.blocks.uart.getInstance', uartName, 'TX'));

txData = am13x.blocks.uart.toBytes(txData);
written = uint32(0);
for idx = 1:numel(txData)
    isFull = true;
    while isFull
        isFull = false;
        isFull = coder.ceval('DL_UART_isTXFIFOFull', ...
            coder.opaque('DL_UNICOMM_Inst_Regs*', uart.instDefine));
    end
    coder.ceval('DL_UART_transmitData', ...
        coder.opaque('DL_UNICOMM_Inst_Regs*', uart.instDefine), txData(idx));
    written = written + uint32(1);
end
end

% All bytes are written; the loop spins on the TX FIFO full flag rather than
% dropping bytes when the FIFO is full. Appropriate for messages that fit
% within one model step (e.g. 145 bytes @ 115200 baud ≈ 12 ms << 1 s step).
% Nothing checks that the last byte has left the shift register (DL_UART_isBusy).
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
