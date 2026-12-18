function socs = getInstanceSocs(adcName, modelOrBlock)
%GETINSTANCESOCS Return all SOC sub-instances owned by one ADC instance.
%
%   socs = am13x.blocks.adc.getInstanceSocs(adcName)
%   socs = am13x.blocks.adc.getInstanceSocs(adcName, modelOrBlock)
%
%   adcName       SysConfig ADC instance name, e.g. 'APP_ADC_0'
%   modelOrBlock  model name, block path or handle (default: gcb)
%
%   Returns a struct array sorted by SOC index with one entry per SOC:
%     .name             SysConfig SOC name (e.g. 'APP_ADC_0_SOC0')
%     .instDefine       parent ADC control register macro (e.g. 'APP_ADC_0_INST')
%     .resultInstDefine parent ADC result register macro  (e.g. 'APP_ADC_0_RESULT_INST')
%     .socIndex         0-based SOC number (double, e.g. 0)
%     .socIndexStr      '0'-based SOC number as string (e.g. '0')
%
%   The socIndexStr field is a compile-time-safe char that can be used
%   directly in coder.const(['DL_ADC_SOC_NUMBER' socs(k).socIndexStr]).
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
    modelOrBlock = gcb;
end

[jsonPath, status] = am13x.blocks.getSyscfgJsonPath(modelOrBlock);
switch status
    case {'ok', 'stale'}
        % usable
    case 'noJson'
        error('am13x:blocks:adc:getInstanceSocs:NoJson', ...
            ['Parsed SysConfig JSON not found:\n  %s\n' ...
             'Run am13x.syscfgExport.build on the model''s .syscfg first.'], jsonPath);
    otherwise
        error('am13x:blocks:adc:getInstanceSocs:NoSyscfg', ...
            'No usable SysConfig project file for "%s" (%s).', modelOrBlock, status);
end

% Get parent ADC instance (supplies instDefine / resultInstDefine).
adcs = am13x.syscfgExport.parsePeripheral(jsonPath, 'adc');
if isempty(adcs)
    error('am13x:blocks:adc:getInstanceSocs:NoAdc', ...
        'No ADC instances found in SysConfig JSON: %s', jsonPath);
end
adcIdx = find(strcmp({adcs.name}, adcName), 1);
if isempty(adcIdx)
    error('am13x:blocks:adc:getInstanceSocs:NotFound', ...
        'ADC instance "%s" not found. Valid: %s', adcName, strjoin({adcs.name}, ', '));
end
adcInst = adcs(adcIdx);

% Get all SOC sub-instances owned by this ADC.
allSocs = am13x.syscfgExport.parsePeripheral(jsonPath, 'adcSoc');
if isempty(allSocs)
    error('am13x:blocks:adc:getInstanceSocs:NoSocs', ...
        'No ADC SOC sub-instances found in SysConfig JSON: %s', jsonPath);
end
ownedMask = strcmp({allSocs.ownedBy}, adcName);
owned     = allSocs(ownedMask);
if isempty(owned)
    error('am13x:blocks:adc:getInstanceSocs:NoSocs', ...
        'No SOCs configured for ADC instance "%s".', adcName);
end

% Parse SOC indices from the instance name (e.g. 'ADC_0_SOC1' -> 1). cfg_name is
% not used: with a custom SOC name (independentNameMode) it is that name, e.g.
% 'MTR1_IU_SEN'.
socIndices = zeros(1, numel(owned));
for ownedIdx = 1:numel(owned)
    tok = regexp(owned(ownedIdx).name, 'SOC(\d+)$', 'tokens', 'once');
    if isempty(tok)
        error('am13x:blocks:adc:getInstanceSocs:BadName', ...
            'Cannot parse SOC index from SOC instance name "%s".', owned(ownedIdx).name);
    end
    socIndices(ownedIdx) = str2double(tok{1});
end

% Sort by SOC index so outputs are in order SOC0, SOC1, ...
[socIndices, order] = sort(socIndices);
owned = owned(order);

% Build output struct array.
template = struct('name', '', 'instDefine', '', 'resultInstDefine', '', ...
    'socIndex', 0, 'socIndexStr', '');
socs = repmat(template, 1, numel(owned));
for ownedIdx = 1:numel(owned)
    socs(ownedIdx).name             = owned(ownedIdx).name;
    socs(ownedIdx).instDefine       = adcInst.instDefine;
    socs(ownedIdx).resultInstDefine = adcInst.resultInstDefine;
    socs(ownedIdx).socIndex         = socIndices(ownedIdx);
    socs(ownedIdx).socIndexStr      = num2str(socIndices(ownedIdx));
end
end
