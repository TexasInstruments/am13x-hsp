function labels = getSocLabels(adcName, numSocs, modelOrBlock)
%GETSOCLABELS Names of the output ports of an ADC Read block.
%
%   labels = am13x.blocks.adc.getSocLabels(adcName, numSocs)
%   labels = am13x.blocks.adc.getSocLabels(adcName, numSocs, modelOrBlock)
%
%   adcName       SysConfig ADC instance name, e.g. 'APP_ADC_0'
%   numSocs       number of SOCs of the block
%   modelOrBlock  model name, block path or handle (default: gcs)
%
%   Returns a cellstr with numSocs labels, one per output port, in the form
%   SOC<n>/Ch<channel number>/<pin>, for example {'SOC0/Ch15/PA16', ...}.
%   The channel number and pin are those SysConfig sets for the SOC. A SOC
%   that SysConfig does not configure, or any case where the SysConfig JSON
%   is not available (no file set yet, instance not found), gets the plain
%   label SOC<n>. Never throws, because the System object calls it for the
%   port names (getOutputNamesImpl).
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

labels = arrayfun(@(n) sprintf('SOC%d', n), 0:numSocs - 1, ...
    'UniformOutput', false);

try
    [jsonPath, status] = am13x.blocks.getSyscfgJsonPath(modelOrBlock);
    if ~ismember(status, {'ok', 'stale'})
        return;
    end
    socs = am13x.syscfgExport.parsePeripheral(jsonPath, 'adcSoc');
    socs = socs(strcmp({socs.ownedBy}, adcName));
    for idx = 1:numel(socs)
        token = regexp(socs(idx).name, 'SOC(\d+)$', 'tokens', 'once');
        if isempty(token)
            continue;
        end
        socIndex = str2double(token{1});
        if socIndex >= numSocs
            continue;
        end
        parts = {sprintf('SOC%d', socIndex)};
        if ~isempty(socs(idx).channelNumber)
            parts{end + 1} = ['Ch' char(string(socs(idx).channelNumber))]; %#ok<AGROW>
        end
        if ~isempty(socs(idx).channel)
            parts{end + 1} = char(string(socs(idx).channel)); %#ok<AGROW>
        end
        labels{socIndex + 1} = strjoin(parts, '/');
    end
catch
    % Keep the plain labels.
end
end
