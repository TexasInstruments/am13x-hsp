function issues = checkConfig(adcName, numSocs, modelOrBlock)
%CHECKCONFIG List the differences between an ADC Read block and the model's SysConfig.
%
%   issues = am13x.blocks.adc.checkConfig(adcName, numSocs)
%   issues = am13x.blocks.adc.checkConfig(adcName, numSocs, modelOrBlock)
%
%   adcName       SysConfig ADC instance name, e.g. 'APP_ADC_0'
%   numSocs       number of SOCs the block reads (SOC0 .. SOC<numSocs-1>)
%   modelOrBlock  model name, block path or handle (default: gcs)
%
%   Returns a struct array with the fields .id and .message, empty if the
%   block and SysConfig agree. Never throws, so the caller decides how loud
%   to be: am13x.blocks.adc.reportIssues turns the issues into warnings while
%   the user edits the block, am13x.blocks.adc.checkModel turns them into one
%   error when the model is built. Reads the JSON written by
%   am13x.syscfgExport.build, never rebuilds it.
%
%   Issue ids (all start with am13x:adc:)
%     NoSyscfg            no SysConfig file is set, or the file does not exist
%     NoJson              the parsed SysConfig JSON is missing or unreadable
%     NoAdcModule         the SysConfig file has no ADC instance
%     InstanceNotFound    adcName is not an ADC instance of the SysConfig file
%     NotEnoughSocs       numSocs is larger than the SOCs configured
%     NoSequencer         the instance has no sequencer to start conversions
%     SocNotSequenced     SOC0 .. SOC<numSocs-1> are not all in a sequencer
%     SequencersDisabled  SysConfig does not enable the sequencers at start-up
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

if nargin < 3 || isempty(modelOrBlock)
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
    adcs = am13x.syscfgExport.parsePeripheral(jsonPath, 'adc');
    socs = am13x.syscfgExport.parsePeripheral(jsonPath, 'adcSoc');
    seqs = am13x.syscfgExport.parsePeripheral(jsonPath, 'adcSeq');
catch ME
    [~, body] = am13x.internal.sysConfigMessage('jsonUnreadable', '', ME.message, ...
        am13x.internal.syscfgBuildLink(modelOrBlock));
    issues = addIssue(issues, 'NoJson', '%s', body);
    return;
end

if isempty(adcs)
    issues = addIssue(issues, 'NoAdcModule', ...
        ['The SysConfig file has no ADC instance. Add an ADC instance ' ...
         '(module /drivers/adc) to it.']);
    return;
end
adcIdx = find(strcmp({adcs.name}, adcName), 1);
if isempty(adcIdx)
    issues = addIssue(issues, 'InstanceNotFound', ...
        '"%s" is not an ADC instance of the SysConfig file. Valid instances: %s', ...
        adcName, strjoin({adcs.name}, ', '));
    return;
end
adc = adcs(adcIdx);

% SOCs configured on this instance
nConfigured = 0;
if ~isempty(socs)
    nConfigured = sum(strcmp({socs.ownedBy}, adcName));
end
if numSocs > nConfigured
    if nConfigured == 0
        issues = addIssue(issues, 'NotEnoughSocs', ...
            ['The block reads %d SOC(s) but SysConfig instance %s has no ' ...
             'SOC configured. Set "Number Of SOCs" of %s in SysConfig.'], ...
            numSocs, adcName, adcName);
    else
        issues = addIssue(issues, 'NotEnoughSocs', ...
            ['The block reads %d SOC(s) but SysConfig instance %s configures ' ...
             'only %d. Lower Number of SOCs of the block to %d or less, or ' ...
             'raise "Number Of SOCs" of %s in SysConfig.'], ...
            numSocs, adcName, nConfigured, nConfigured, adcName);
    end
end

% Sequencers: the block starts conversions by forcing the sequencers, so
% every SOC it reads has to belong to one of them.
ownedSeqs = [];
if ~isempty(seqs)
    ownedSeqs = seqs(strcmp({seqs.ownedBy}, adcName));
end
if isempty(ownedSeqs)
    issues = addIssue(issues, 'NoSequencer', ...
        ['SysConfig instance %s has no sequencer, so no conversion can be ' ...
         'started. Set "Number Of SEQs" to at least 1 and let SEQ1 cover ' ...
         'SOC0 .. SOC%d.'], adcName, numSocs - 1);
else
    covered = false(1, 16);
    for seqIdx = 1:numel(ownedSeqs)
        first = socNumber(ownedSeqs(seqIdx).startSOC);
        last  = socNumber(ownedSeqs(seqIdx).endSOC);
        if ~isnan(first) && ~isnan(last)
            covered(first + 1:last + 1) = true;
        end
    end
    checked = 1:min(numSocs, nConfigured);      % unconfigured SOCs: NotEnoughSocs
    missing = checked(~covered(checked)) - 1;   % 0-based SOC numbers
    if ~isempty(missing)
        issues = addIssue(issues, 'SocNotSequenced', ...
            ['SOC %s of %s do not belong to any sequencer in SysConfig, so ' ...
             'they are never converted. Extend a sequencer ("Number Of ' ...
             'SOCs" of the SEQ) to cover them, or lower Number of SOCs of ' ...
             'the block.'], ...
            strjoin(arrayfun(@num2str, missing, 'UniformOutput', false), ', '), ...
            adcName);
    end
end

if ~isequal(adc.enableSEQs, true)
    issues = addIssue(issues, 'SequencersDisabled', ...
        ['The sequencers of %s are not enabled at start-up ("Enable SEQs" ' ...
         'is off in SysConfig), so the block would read stale results. ' ...
         'Turn "Enable SEQs" on for the ADC instance.'], adcName);
end
end

function issues = addIssue(issues, name, fmt, varargin)
issues(end + 1) = struct('id', ['am13x:adc:' name], ...
    'message', sprintf(fmt, varargin{:}));
end

function number = socNumber(socName)
% 'SOC12' -> 12, NaN if the sequencer does not name a SOC
number = NaN;
if ischar(socName)
    token = regexp(socName, '^SOC(\d+)$', 'tokens', 'once');
    if ~isempty(token)
        number = str2double(token{1});
    end
end
end
