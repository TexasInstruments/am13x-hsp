function varargout = readAllStep(adcName, numSocs, hwTrigger)
%READALLSTEP Software-triggered multi-channel ADC conversion, polling.
%   Returns one uint16 result for each of SOC0 .. SOC<numSocs-1> of the ADC
%   instance. Fires every sequencer SysConfig defines for the instance.
%
%   hwTrigger (optional, default false): when true the sequencers are NOT
%   forced and not polled. The conversion is started by the hardware trigger
%   configured in SysConfig (for example an MCPWM SOC event) and only the
%   latest results are read. Use it inside an interrupt-triggered subsystem.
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

%#codegen

if nargin < 3
    hwTrigger = false;
end
hwTrigger = coder.const(hwTrigger);

% Resolve compile-time constants via coder.const + feval.
% Pull only the scalar/array values needed -- avoids coder.const on a
% struct array with variable-length string fields (breaks for >= 10 SOCs).
instDefine       = coder.const(feval('am13x.blocks.adc.getInstanceDefine',       adcName));
resultInstDefine = coder.const(feval('am13x.blocks.adc.getResultRegisterDefine', adcName));
socIndices       = coder.const(feval('am13x.blocks.adc.getSocIndices',            adcName, numSocs));
seqNums          = coder.const(feval('am13x.blocks.adc.getSeqsForInstance',     adcName));
numResults       = coder.const(numel(socIndices));

% Fire each sequencer in ascending order, poll to completion.
nFire = coder.const(numel(seqNums) * double(~hwTrigger));
coder.unroll();
for seqIdx = 1:nFire
    seqEnum = coder.const(['DL_ADC_SEQ_NUMBER' num2str(seqNums(seqIdx))]);
    coder.ceval('DL_ADC_forceSequencer', ...
        coder.opaque('ADC_Regs*',         instDefine), ...
        coder.opaque('DL_ADC_SEQ_NUMBER', seqEnum));
    busy = true;
    busy = coder.ceval('DL_ADC_isBusy', coder.opaque('ADC_Regs*', instDefine));
    while busy
        busy = true;
        busy = coder.ceval('DL_ADC_isBusy', coder.opaque('ADC_Regs*', instDefine));
    end
end

% Read each SOC. socIndices is a plain double array -- num2str on a scalar
% works cleanly with coder.const regardless of how many SOCs exist.
coder.unroll();
for resultIdx = 1:numResults
    socEnum      = coder.const(['DL_ADC_SOC_NUMBER' num2str(socIndices(resultIdx))]);
    varargout{resultIdx} = uint16(0);
    varargout{resultIdx} = coder.ceval('DL_ADC_readResult', ...
        coder.opaque('ADC_RESULT_Regs*',  resultInstDefine), ...
        coder.opaque('DL_ADC_SOC_NUMBER', socEnum));
end

end
