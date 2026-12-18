function [bytes, elemBytes] = toBytes(u)
%TOBYTES Bytes of a numeric input, low byte first, and the size of one element.
%
%   [bytes, elemBytes] = am13x.blocks.uart.toBytes(u)
%
%   u is a numeric or logical array of any size. bytes is a uint8 column with
%   the memory image of u(:) on the little-endian Cortex-M33, so a uint16 word
%   goes out low byte first, like a memcpy of the word. elemBytes is the number
%   of bytes of one element of u (uint32): 1 for uint8, int8 and logical, 2 for
%   16-bit types, 4 for 32-bit types and single, 8 for double. A uint8 input is
%   passed through unchanged. The UART Write blocks (DL and HAL) share this code.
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

if isa(u, 'uint8')
    bytes = u(:);
    elemBytes = uint32(1);
elseif islogical(u)
    bytes = uint8(u(:));
    elemBytes = uint32(1);
else
    bytes = typecast(u(:), 'uint8');
    elemBytes = uint32(numel(bytes) / max(numel(u), 1));
end
end
