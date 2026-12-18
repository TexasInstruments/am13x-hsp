function text = blockMessage(blk, message)
%BLOCKMESSAGE Start a message with the ADC Read block it is about.
%
%   text = am13x.blocks.adc.blockMessage(blk, message)
%
%   blk      path or handle of an 'ADC Read AM13x' block
%   message  text of the message
%
%   Returns "ADC Read block '<path>': <message>". In the MATLAB desktop the
%   path is a link: clicking it opens the model and highlights the block
%   (hilite_system). If the link cannot be built, the path is plain text.
%   Used by every warning and error of the ADC Read block that is about one
%   block, so they all start the same way.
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

path  = getfullname(blk);
label = ['''' strrep(path, newline, ' ') ''''];

try
    % Single quotes inside the quoted matlab: command are doubled.
    command = sprintf('hilite_system(''%s'')', strrep(path, '''', ''''''));
    label   = sprintf('<a href="matlab:%s">%s</a>', command, label);
catch
    % Keep the plain quoted path.
end
text = sprintf('ADC Read block %s: %s', label, message);
end
