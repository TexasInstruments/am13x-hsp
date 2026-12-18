function [buf, n, idle, last, packets] = assemblePackets(data, count, buf, n, idle, last, timeoutPolls)
%ASSEMBLEPACKETS Collect fixed-size packets from polled UART bytes.
%
%   [buf, n, idle, last, packets] = am13x.blocks.uart.assemblePackets( ...
%       data, count, buf, n, idle, last, timeoutPolls)
%
%   data, count   bytes taken from the RX FIFO in this step (uint8 column) and
%                 how many of them are valid (uint32)
%   buf, n        partial packet (uint8 column, one packet long) and the number
%                 of bytes in it; kept between steps by the caller
%   idle          steps in a row with a partial packet and no new byte
%   last          the last complete packet (uint8 column, one packet long)
%   timeoutPolls  a partial packet is dropped after this many steps without a
%                 byte, so one lost byte cannot misalign every later packet
%
%   packets is the number of packets completed in this step. The caller owns
%   the state, so the UART Read blocks (DL and HAL) share this code.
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

packets = uint32(0);
pk = uint32(numel(buf));
nIn = min(count, uint32(numel(data)));
for i = 1:nIn
    n = n + uint32(1);
    buf(n) = data(i);
    if n == pk
        last = buf;
        n = uint32(0);
        packets = packets + uint32(1);
    end
end
if nIn > 0
    idle = uint32(0);
elseif n > 0
    idle = idle + uint32(1);
    if idle >= timeoutPolls
        n = uint32(0);
        idle = uint32(0);
    end
end
end
