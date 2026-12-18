function issues = checkConfig(pwmName, cmpMask, modelOrBlock)
%CHECKCONFIG List the differences between a PWM block and the model's SysConfig.
%
%   issues = am13x.blocks.pwm.checkConfig(pwmName, cmpMask)
%   issues = am13x.blocks.pwm.checkConfig(pwmName, cmpMask, modelOrBlock)
%
%   pwmName       SysConfig MCPWM instance name, e.g. 'MTR1_MCPWM_BASE'
%   cmpMask       1x6 logical, ticked compares (am13x.blocks.pwm.compareNames)
%   modelOrBlock  model name, block path or handle (default: gcs)
%
%   Returns a struct array with the fields .id and .message, empty if the
%   block and SysConfig agree. Never throws, so the caller decides how loud
%   to be: am13x.blocks.pwm.reportIssues turns the issues into warnings while
%   the user edits the block, am13x.blocks.pwm.checkModel turns them into one
%   error when the model is built. Reads the JSON written by
%   am13x.syscfgExport.build, never rebuilds it.
%
%   Issue ids (all start with am13x:pwm:)
%     NoSyscfg          no SysConfig file is set, or the file does not exist
%     NoJson            the parsed SysConfig JSON is missing or unreadable
%     NoLoadMode        the JSON has no shadow to active load mode for a ticked
%                       compare (the block needs it to pick the Active or
%                       Shadow driverlib call)
%     NoMcpwmModule     the SysConfig file has no MCPWM instance
%     InstanceNotFound  pwmName is not an MCPWM instance of the SysConfig file
%     CompareDisabled   a ticked compare belongs to an output (1A..3B) that
%                       SysConfig does not enable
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

if nargin < 3
    modelOrBlock = gcs;
end
issues = struct('id', {}, 'message', {});

[jsonPath, status] = am13x.blocks.getSyscfgJsonPath(modelOrBlock);
switch status
    case {'ok', 'stale'}
        % usable
    case 'noJson'
        [~, body] = am13x.internal.sysConfigMessage('jsonMissing', '', jsonPath, ...
            am13x.internal.syscfgBuildLink(modelOrBlock));
        issues = addIssue(issues, 'NoJson', '%s', body);
        return;
    case 'noFile'
        [~, body] = am13x.internal.sysConfigMessage('linkedFileMissing', '');
        issues = addIssue(issues, 'NoSyscfg', '%s', body);
        return;
    otherwise
        [~, body] = am13x.internal.sysConfigMessage('noSyscfgLinked', '');
        issues = addIssue(issues, 'NoSyscfg', '%s', body);
        return;
end

try
    pwms = am13x.syscfgExport.parsePeripheral(jsonPath, 'mcpwm');
catch ME
    [~, body] = am13x.internal.sysConfigMessage('jsonUnreadable', '', ME.message, ...
        am13x.internal.syscfgBuildLink(modelOrBlock));
    issues = addIssue(issues, 'NoJson', '%s', body);
    return;
end

if isempty(pwms)
    issues = addIssue(issues, 'NoMcpwmModule', ...
        ['The SysConfig file has no MCPWM instance. Add an MCPWM instance ' ...
         '(module /drivers/mcpwm) to it.']);
    return;
end
idx = find(strcmp({pwms.name}, pwmName), 1);
if isempty(idx)
    issues = addIssue(issues, 'InstanceNotFound', ...
        '"%s" is not an MCPWM instance of the SysConfig file. Valid instances: %s', ...
        pwmName, strjoin({pwms.name}, ', '));
    return;
end
pwm = pwms(idx);

names = am13x.blocks.pwm.compareNames();
outs  = {'1A', '1B', '2A', '2B', '3A', '3B'};
for cmpIdx = find(logical(cmpMask))
    if ~isequal(pwm.(['enablePWM' outs{cmpIdx}]), true)
        issues = addIssue(issues, 'CompareDisabled', ...
            ['The block writes %s but SysConfig instance %s does not enable ' ...
             'output %s. Enable it in SysConfig, or untick %s in the block.'], ...
            names{cmpIdx}, pwmName, outs{cmpIdx}, names{cmpIdx});
    end
    field = [names{cmpIdx} '_loadMode'];
    if ~isstruct(pwm.loadMode) || ~isfield(pwm.loadMode, field) ...
            || isempty(pwm.loadMode.(field))
        issues = addIssue(issues, 'NoLoadMode', ...
            ['The SysConfig export has no load mode for %s of instance %s, ' ...
             'so the block cannot choose between the active and shadow ' ...
             'register. Rebuild the JSON with am13x.syscfgExport.build.'], ...
            names{cmpIdx}, pwmName);
    end
end
end

function issues = addIssue(issues, name, fmt, varargin)
issues(end + 1) = struct('id', ['am13x:pwm:' name], ...
    'message', sprintf(fmt, varargin{:}));
end
