function checkModel(model, exportError)
%CHECKMODEL Error if an ADC Read block of the model cannot be built.
%
%   am13x.blocks.adc.checkModel(model)
%   am13x.blocks.adc.checkModel(model, exportError)
%
%   model        model name
%   exportError  optional text, why am13x.syscfgExport.build failed (shown
%                with a missing-JSON problem)
%
%   Build-time side of the ADC checks. Looks at every 'ADC Read AM13x' block
%   of the model and collects all problems of all blocks, so the user fixes
%   them in one go, then throws one error am13x:adc:BuildCheckFailed. Problems
%   are the issues of am13x.blocks.adc.checkConfig (SysConfig missing, ADC or
%   instance missing, more SOCs in the block than in SysConfig, SOCs without
%   sequencer, ...) and these problems of the block itself:
%     BadNumSocs     Number of SOCs is not an integer from 1 to 16
%   Does nothing for a model without ADC Read blocks.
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

if nargin < 2
    exportError = '';
end

blocks = find_system(model, 'LookUnderMasks', 'all', 'FollowLinks', 'on', ...
    'MatchFilter', @Simulink.match.allVariants, 'BlockType', 'MATLABSystem', ...
    'System', 'am13xAdcRead');
problems = struct('block', {}, 'id', {}, 'message', {});
for idx = 1:numel(blocks)
    problems = [problems, blockProblems(blocks{idx}, exportError)]; %#ok<AGROW>
end
if isempty(problems)
    return;
end

lines = cell(1, numel(problems));
for idx = 1:numel(problems)
    text = am13x.blocks.adc.blockMessage(problems(idx).block, ...
        strrep(problems(idx).message, newline, [newline '    ']));
    lines{idx} = sprintf('  %s\n    [%s]', text, problems(idx).id);
end
error('am13x:adc:BuildCheckFailed', ...
    'ADC Read block check failed with %d problem(s):\n\n%s\n', ...
    numel(problems), strjoin(lines, '\n\n'));
end

function problems = blockProblems(blk, exportError)
problems = struct('block', {}, 'id', {}, 'message', {});

try
    numSocs = am13x.blocks.adc.parseNumSocs(get_param(blk, 'NumSocs'));
catch ME
    problems = addProblem(problems, blk, 'am13x:adc:BadNumSocs', ME.message);
    return;
end

issues = am13x.blocks.adc.checkConfig(get_param(blk, 'Instance'), numSocs, blk);
for idx = 1:numel(issues)
    message = issues(idx).message;
    if strcmp(issues(idx).id, 'am13x:adc:NoJson') && ~isempty(exportError)
        message = sprintf('%s\nSysConfig export failed: %s', message, exportError);
    end
    problems = addProblem(problems, blk, issues(idx).id, message);
end
end

function problems = addProblem(problems, blk, id, message)
problems(end + 1) = struct('block', getfullname(blk), 'id', id, 'message', message);
end
