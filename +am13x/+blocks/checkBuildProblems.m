function checkBuildProblems(problems, blockName, errorId)
%CHECKBUILDPROBLEMS Raise one build error that lists every problem of a block type.
%
%   am13x.blocks.checkBuildProblems(problems, blockName, errorId)
%
%   problems   struct array with fields block (path), id and message
%   blockName  display name, e.g. 'ADC Read' (see am13x.internal.blockMessage)
%   errorId    identifier of the error, e.g. 'am13x:adc:checkModel:BuildCheckFailed'
%
%   Does nothing when problems is empty. Otherwise throws one error with a
%   numbered list, each item showing the block link and the problem id.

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

if isempty(problems)
    return;
end

lines = cell(1, numel(problems));
for idx = 1:numel(problems)
    text = am13x.internal.blockMessage(problems(idx).block, blockName, ...
        strrep(problems(idx).message, newline, [newline '    ']));
    lines{idx} = sprintf('  %s\n    [%s]', text, problems(idx).id);
end
error(errorId, '%s block check failed with %d problem(s):\n\n%s\n', ...
    blockName, numel(problems), strjoin(lines, '\n\n'));
end
