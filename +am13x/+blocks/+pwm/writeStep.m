function writeStep(pwmName, units, cmpMask, usePeriod, varargin)
%WRITESTEP Write the compare values (and period) of one PWM instance.
%
%   pwmName    SysConfig MCPWM instance name
%   units      'Counts' (compare inputs are timer counts) or 'Duty' (0..1 of
%              the period)
%   cmpMask    1x6 logical, the compare registers this block writes, in the
%              order of am13x.blocks.pwm.compareNames
%   usePeriod  true if the block has a Period input
%   varargin   inputs in port order: one per ticked compare, then the period
%
%   Emits the driverlib calls. The period input is in counts (saturated to
%   0..65535) and is written first, so a new period is in the shadow register
%   before the compares that depend on it. Compares that are not ticked are
%   not touched: they keep the SysConfig value. In Duty units each compare is
%   multiplied by the period (the Period input if there is one, else the
%   SysConfig period). The block has no load mode of its own: it uses the
%   one SysConfig sets for each register (am13x.blocks.pwm.useActiveWrite).
%   Freeze writes the active register, which takes effect at once (the output
%   can change in the middle of a period). Any other load mode writes the
%   shadow register, which the hardware loads at the load event.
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

instDefine = coder.const(feval('am13x.blocks.pwm.getInstanceDefine', pwmName));
inst = coder.opaque('MCPWM_Regs*', instDefine);

% Period in counts: the input, or the SysConfig value known at build time.
if usePeriod
    period = toCounts(varargin{end});
    if coder.const(feval('am13x.blocks.pwm.useActiveWrite', pwmName, 'period'))
        coder.ceval('DL_MCPWM_setTimeBasePeriodActive', inst, period);
    else
        coder.ceval('DL_MCPWM_setTimeBasePeriodShadow', inst, period);
    end
    periodScale = single(period);
else
    periodScale = single(coder.const(feval('am13x.blocks.pwm.getPeriodValue', pwmName)));
end

port = 0;
for cmpIdx = coder.unroll(1:6)
    if cmpMask(cmpIdx)
        port = port + 1;
        if strcmp(units, 'Duty')
            countValue = toCounts(single(varargin{port}) * periodScale);
        else
            countValue = toCounts(varargin{port});
        end
        enumName = coder.const(feval('am13x.blocks.pwm.compareEnum', cmpIdx));
        module = coder.opaque('DL_MCPWM_COUNTER_COMPARE_MODULE', enumName);
        if coder.const(feval('am13x.blocks.pwm.useActiveWrite', pwmName, cmpIdx))
            coder.ceval('DL_MCPWM_setCounterCompareActiveValue', inst, module, countValue);
        else
            coder.ceval('DL_MCPWM_setCounterCompareShadowValue', inst, module, countValue);
        end
    end
end
end

function countsOut = toCounts(inputValue)
% Saturate any numeric input to the 16-bit compare/period range.
countsOut = uint16(min(max(single(inputValue), single(0)), single(65535)));
end
