function indices = getSocIndices(adcName, numSocs, modelOrBlock)
%GETSOCINDICES Return the 0-based SOC indices an ADC Read block reads.
%
%   indices = am13x.blocks.adc.getSocIndices(adcName, numSocs)
%   indices = am13x.blocks.adc.getSocIndices(adcName, numSocs, modelOrBlock)
%
%   adcName       SysConfig ADC instance name, e.g. 'APP_ADC_0'
%   numSocs       Number of SOCs of the block
%   modelOrBlock  model name, block path or handle (default: gcs)
%
%   Returns [0 1 ... numSocs-1] for numSocs = 1 .. 16. Plain double array, no
%   strings -- safe to use with coder.const for any number of SOCs (avoids the
%   variable-length string field issue with struct arrays in codegen). Errors
%   with am13x:adc:NotEnoughSocs if SysConfig configures fewer SOCs than
%   numSocs, so a build cannot read a SOC that was never set up.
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

if nargin < 3, modelOrBlock = gcs; end
numSocs = am13x.blocks.adc.parseNumSocs(numSocs);
socs    = am13x.blocks.adc.getInstanceSocs(adcName, modelOrBlock);
if numSocs > numel(socs)
    error('am13x:adc:NotEnoughSocs', ...
        ['The block reads %d SOC(s) but SysConfig instance %s configures ' ...
         'only %d.'], numSocs, adcName, numel(socs));
end
indices = 0:numSocs - 1;
end
