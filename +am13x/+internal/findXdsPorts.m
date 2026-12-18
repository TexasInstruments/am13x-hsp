function ports = findXdsPorts()
%FINDXDSPORTS COM ports of the XDS110 on the LaunchPad (Windows).
%
%   ports = am13x.internal.findXdsPorts() returns a struct array with fields
%   Port (for example "COM4"), Caption, and IsApplicationUart. The
%   "Application/User UART" port is the one the application UART and PIL use;
%   the Auxiliary Data Port is the other one. Returns an empty struct array
%   when no XDS110 is connected.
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

ports = struct('Port', {}, 'Caption', {}, 'IsApplicationUart', {});

cmd = ['powershell -NoProfile -Command "Get-CimInstance Win32_PnPEntity | ' ...
    'Where-Object { $_.Caption -match ''XDS110.*\(COM\d+\)'' } | ' ...
    'Select-Object -ExpandProperty Caption"'];
[st, out] = system(cmd);
if st ~= 0
    return
end

lines = strtrim(splitlines(string(out)));
lines = lines(lines ~= "");
for k = 1:numel(lines)
    tok = regexp(lines(k), '\((COM\d+)\)', 'tokens', 'once');
    if isempty(tok), continue, end
    ports(end+1) = struct('Port', tok{1}, 'Caption', lines(k), ...
        'IsApplicationUart', contains(lines(k), 'Application/User UART')); %#ok<AGROW>
end
end
