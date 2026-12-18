function link = syscfgBuildLink(h)
%SYSCFGBUILDLINK Command text that runs the SysConfig build for a model's .syscfg.
%
%   link = am13x.internal.syscfgBuildLink(h)
%
%   h is a model name, block path or handle. link is plain text,
%   am13x.syscfgExport.build('<path to .syscfg>'), for warning(), error() and
%   dialog text.
%   Falls back to the text 'the SysConfig build' when the .syscfg path is unknown.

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

link = 'the SysConfig build';
try
    mdl = bdroot(getfullname(h));
    p = char(am13x.getSyscfgPath(mdl));
    if isempty(p) || startsWith(p, '<')
        return;
    end
    if isempty(regexp(p, '^([A-Za-z]:[/\\]|[/\\]{2}|/)', 'once'))
        p = fullfile(fileparts(get_param(mdl, 'FileName')), p);
    end
    link = sprintf('am13x.syscfgExport.build(''%s'')', p);
catch
end
end
