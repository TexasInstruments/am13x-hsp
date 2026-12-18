function reportBlockIssues(blk, blockName, issuesFcn)
%REPORTBLOCKISSUES Warn about the SysConfig differences of one peripheral block.
%
%   am13x.blocks.reportBlockIssues(blk, blockName, issuesFcn)
%
%   blk        path or handle of the block
%   blockName  display name, e.g. 'ADC Read' (see am13x.internal.blockMessage)
%   issuesFcn  issuesFcn(blk) returns a struct array with fields id and message,
%              for example from am13x.blocks.adc.checkConfig
%
%   Mask-callback side of the block checks. Prints every issue as a warning and
%   never errors, so a model can be edited before its SysConfig file exists.
%   Does nothing in a library. The same issues are errors at build time.
%   Mute one kind with warning('off', id).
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

if strcmp(get_param(bdroot(blk), 'BlockDiagramType'), 'library')
    return;
end

backtrace = warning('off', 'backtrace');
restore = onCleanup(@() warning(backtrace));

issues = issuesFcn(blk);
for idx = 1:numel(issues)
    warning(issues(idx).id, '%s', ...
        am13x.internal.blockMessage(blk, blockName, issues(idx).message));
end
end
