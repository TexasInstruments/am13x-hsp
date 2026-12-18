function labels = getPortLabels(pwmName, cmpMask, usePeriod, modelOrBlock)
%GETPORTLABELS Names of the input ports of a PWM block.
%
%   labels = am13x.blocks.pwm.getPortLabels(pwmName, cmpMask, usePeriod)
%   labels = am13x.blocks.pwm.getPortLabels(pwmName, cmpMask, usePeriod, modelOrBlock)
%
%   pwmName       SysConfig MCPWM instance name
%   cmpMask       1x6 logical, ticked compares (am13x.blocks.pwm.compareNames)
%   usePeriod     true if the block has a Period port
%   modelOrBlock  model name, block path or handle (default: gcs)
%
%   Returns a cellstr with one label per input port, in port order: the
%   ticked compares, then Period if used. When SysConfig names the pin of an
%   output the label carries it, for example {'PWM1_CMPA/PB3',
%   'PWM1_CMPB/PA7'}. If SysConfig is not available (no file set yet,
%   instance not found), the labels are plain. Never throws, because the
%   System object calls it for the port names (getInputNamesImpl).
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


cmpMask = logical(cmpMask);
labels  = am13x.blocks.pwm.getPortNames(cmpMask, usePeriod);

try
    if nargin < 4, modelOrBlock = gcs; end
    pwm = am13x.blocks.pwm.getInstance(pwmName, modelOrBlock);
    pinFields = {'A1', 'B1', 'A2', 'B2', 'A3', 'B3'};
    idx = find(cmpMask);
    for portIdx = 1:numel(idx)
        pin = pwm.pinNames.(pinFields{idx(portIdx)});
        if ~isempty(pin)
            labels{portIdx} = [labels{portIdx} '/' pin];
        end
    end
catch
    % keep the plain labels
end
end
