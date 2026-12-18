function checkModel(model, exportError)
%CHECKMODEL Error if a PWM block of the model cannot be built.
%
%   am13x.blocks.pwm.checkModel(model)
%   am13x.blocks.pwm.checkModel(model, exportError)
%
%   model        model name
%   exportError  optional text, why am13x.syscfgExport.build failed (shown
%                with a missing-JSON problem)
%
%   Build-time side of the PWM checks. Looks at every 'PWM AM13x' block of
%   the model and collects all problems of all blocks, so the user fixes them
%   in one go, then throws one error am13x:pwm:BuildCheckFailed. Problems
%   are the issues of am13x.blocks.pwm.checkConfig (SysConfig missing, MCPWM
%   or instance missing, a ticked compare whose output is not enabled) and these problems
%   of the blocks:
%     NoCompare       no compare is ticked
%     DuplicateCompare two blocks write the same compare of the same instance
%     DuplicatePeriod two blocks of the same instance both have a Period input
%   Does nothing for a model without PWM blocks.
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
    'System', 'am13xPwm');
problems = struct('block', {}, 'id', {}, 'message', {});
for idx = 1:numel(blocks)
    problems = [problems, blockProblems(blocks{idx}, exportError)]; %#ok<AGROW>
end
problems = [problems, duplicateProblems(blocks)];
if isempty(problems)
    return;
end

am13x.blocks.checkBuildProblems(problems, 'PWM', 'am13x:pwm:BuildCheckFailed');
end

function problems = blockProblems(blk, exportError)
problems = struct('block', {}, 'id', {}, 'message', {});

cmpMask = am13x.blocks.pwm.getCompareMask(blk);
if ~any(cmpMask)
    problems = addProblem(problems, blk, 'am13x:pwm:NoCompare', ...
        'No compare is ticked. Tick at least one of the six compares.');
    return;
end

issues = am13x.blocks.pwm.checkConfig(get_param(blk, 'Instance'), cmpMask, blk);
for idx = 1:numel(issues)
    message = issues(idx).message;
    if strcmp(issues(idx).id, 'am13x:pwm:NoJson') && ~isempty(exportError)
        message = sprintf('%s\nSysConfig export failed: %s', message, exportError);
    end
    problems = addProblem(problems, blk, issues(idx).id, message);
end
end

function problems = duplicateProblems(blocks)
% Two blocks writing the same compare register, or two period writers on one
% instance, silently fight each other at run time.
problems = struct('block', {}, 'id', {}, 'message', {});
keys = {};
perKeys = {};
names = am13x.blocks.pwm.compareNames();
for idx = 1:numel(blocks)
    blk = blocks{idx};
    inst      = get_param(blk, 'Instance');
    cmpMask   = am13x.blocks.pwm.getCompareMask(blk);
    usePeriod = strcmp(get_param(blk, 'PeriodPort'), 'on');
    for cmpIdx = find(cmpMask)
        key = sprintf('%s/%s', inst, names{cmpIdx});
        if ismember(key, keys)
            problems = addProblem(problems, blk, 'am13x:pwm:DuplicateCompare', ...
                sprintf(['Another PWM block already writes %s of %s. Two ' ...
                         'blocks must not drive the same compare.'], names{cmpIdx}, inst));
        end
        keys{end + 1} = key; %#ok<AGROW>
    end
    if usePeriod
        if ismember(inst, perKeys)
            problems = addProblem(problems, blk, 'am13x:pwm:DuplicatePeriod', ...
                sprintf(['Another PWM block of %s already has a Period input. ' ...
                         'The period is shared by all outputs, so only one ' ...
                         'block may write it.'], inst));
        end
        perKeys{end + 1} = inst; %#ok<AGROW>
    end
end
end

function problems = addProblem(problems, blk, id, message)
problems(end + 1) = struct('block', getfullname(blk), 'id', id, 'message', message);
end
