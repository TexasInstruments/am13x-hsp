function useActive = useActiveWrite(pwmName, key, modelOrBlock)
%USEACTIVEWRITE True if a register must be written through the active API.
%
%   useActive = am13x.blocks.pwm.useActiveWrite(pwmName, key)
%   useActive = am13x.blocks.pwm.useActiveWrite(pwmName, key, modelOrBlock)
%
%   pwmName  SysConfig MCPWM instance name
%   key      a name of am13x.blocks.pwm.compareNames, its index 1..6, or 'period'
%
%   Reads the shadow to active load mode SysConfig sets for that register.
%   Freeze (DL_MCPWM_COMP_LOAD_FREEZE, DL_MCPWM_PERIOD_SHADOW_LOAD_DISABLE)
%   never copies the shadow register to the active one, so the block has to
%   write the active register (DL_MCPWM_set...Active...). With the other load
%   modes (zero, period, zero and period, period shadow load enabled) it
%   writes the shadow register and the hardware loads it at the load event.
%   Errors if SysConfig has no load mode for the register.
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
if isnumeric(key)
    names = am13x.blocks.pwm.compareNames();
    key = names{key};
end
pwm = am13x.blocks.pwm.getInstance(pwmName, modelOrBlock);
mode = pwm.loadMode.(key);
if isempty(mode)
    error('am13x:blocks:pwm:NoLoadMode', ...
        ['SysConfig has no load mode for %s of "%s". Re-export the .syscfg ' ...
         'with am13x.syscfgExport.build.'], key, pwmName);
end
useActive = strcmp(mode, 'DL_MCPWM_COMP_LOAD_FREEZE') ...
    || strcmp(mode, 'DL_MCPWM_PERIOD_SHADOW_LOAD_DISABLE');
end
