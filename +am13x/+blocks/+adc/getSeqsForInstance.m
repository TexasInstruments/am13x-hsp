function seqNums = getSeqsForInstance(adcName, modelOrBlock)
%GETSEQSFORINSTANCE Return sequencer numbers to fire for one ADC instance.
%
%   seqNums = am13x.blocks.adc.getSeqsForInstance(adcName)
%   seqNums = am13x.blocks.adc.getSeqsForInstance(adcName, modelOrBlock)
%
%   adcName       SysConfig ADC instance name, e.g. 'APP_ADC_0'
%   modelOrBlock  model name, block path or handle (default: gcs)
%
%   Returns a row vector of 1-based sequencer numbers in ascending order,
%   e.g. [1] or [1 2]. These numbers map directly to DL_ADC_SEQ_NUMBER1,
%   DL_ADC_SEQ_NUMBER2, etc. in readAllStep.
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
    modelOrBlock = gcs;
end

[jsonPath, status] = am13x.blocks.getSyscfgJsonPath(modelOrBlock);
switch status
    case {'ok', 'stale'}
        % usable
    case 'noJson'
        [title, body] = am13x.internal.sysConfigMessage('jsonMissing', '', jsonPath, ...
            am13x.internal.syscfgBuildLink(modelOrBlock));
        error('am13x:blocks:adc:getSeqsForInstance:NoJson', '%s: %s', title, body);
    otherwise
        error('am13x:blocks:adc:getSeqsForInstance:NoSyscfg', ...
            'No usable SysConfig project file for "%s" (%s).', modelOrBlock, status);
end

% adcSeq has no extra defines; parsePeripheral returns raw instances.
seqs = am13x.syscfgExport.parsePeripheral(jsonPath, 'adcSeq');
if isempty(seqs)
    error('am13x:blocks:adc:getSeqsForInstance:NoSeqs', ...
        'No ADC sequencer sub-instances found in SysConfig JSON: %s', jsonPath);
end

% Filter sequencers owned by this ADC instance.
ownedMask = strcmp({seqs.ownedBy}, adcName);
owned     = seqs(ownedMask);
if isempty(owned)
    error('am13x:blocks:adc:getSeqsForInstance:NoSeqs', ...
        'No sequencers configured for ADC instance "%s".', adcName);
end

% Parse sequencer numbers from cfg_name (e.g. 'SEQ1' -> 1, 'SEQ2' -> 2).
seqNums = zeros(1, numel(owned));
for ownedIdx = 1:numel(owned)
    tok = regexp(owned(ownedIdx).cfg_name, 'SEQ(\d+)', 'tokens', 'once');
    if isempty(tok)
        error('am13x:blocks:adc:getSeqsForInstance:BadName', ...
            'Cannot parse sequencer number from cfg_name "%s".', owned(ownedIdx).cfg_name);
    end
    seqNums(ownedIdx) = str2double(tok{1});
end

seqNums = sort(seqNums);
end
