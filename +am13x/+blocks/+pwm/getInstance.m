function pwm = getInstance(name, modelOrBlock)
%GETINSTANCE Look up one initialized MCPWM instance of the model's SysConfig.
%
%   pwm = am13x.blocks.pwm.getInstance(name, modelOrBlock)
%
%   name          SysConfig MCPWM instance name, e.g. 'MTR1_MCPWM_BASE'
%   modelOrBlock  model name, block path or handle (default: gcs)
%
%   Returns a struct with the C macro and values SysConfig generates in
%   ti_sdk_dl_config.h and the outputs it enables:
%     .name          SysConfig instance name
%     .instDefine    e.g. 'MTR1_MCPWM_BASE_INST' (the MCPWM_Regs* to pass to driverlib)
%     .periodValue   period in counts as a double, e.g. 5000
%     .enabled       struct with the logical fields A1 B1 A2 B2 A3 B3, true
%                    where SysConfig enables that output pin
%     .pinNames      struct with the same fields, device pin names such as
%                    'PB3' ('' if SysConfig names none)
%     .loadMode      struct with one field per compare register of
%                    am13x.blocks.pwm.compareNames plus .period: the shadow to
%                    active load mode SysConfig sets, as the driverlib enum
%                    name, e.g. 'DL_MCPWM_COMP_LOAD_FREEZE' ('' if the JSON
%                    has no load mode for it)
%   Errors with the list of valid instances if name is not found. Reads the
%   JSON written by am13x.syscfgExport.build, never rebuilds it.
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

opts.label      = 'MCPWM instance';
opts.plural     = 'MCPWM instances';
opts.emptyLabel = 'MCPWM instances';
opts.id         = 'am13x:blocks:pwm:getInstance';
opts.emptyId    = 'NoMcpwm';
opts.notFoundId = 'InstanceNotFound';
inst = am13x.blocks.getPeripheralInstance('mcpwm', name, modelOrBlock, opts);

pwm.name        = inst.name;
pwm.instDefine  = inst.instDefine;
pwm.periodValue = str2double(inst.periodValue);
pwm.enabled     = struct();
pwm.pinNames    = struct();
for phase = 1:3
    for out = 'AB'
        key = sprintf('%c%d', out, phase);
        pwm.enabled.(key)  = isequal(inst.(sprintf('enablePWM%d%c', phase, out)), true);
        pwm.pinNames.(key) = pinName(inst, phase, out);
    end
end

names = [am13x.blocks.pwm.compareNames(), {'period'}];
pwm.loadMode = struct();
for nameIdx = 1:numel(names)
    pwm.loadMode.(names{nameIdx}) = loadModeName(inst, [names{nameIdx} '_loadMode']);
end
end

function mode = loadModeName(inst, field)
mode = '';
if isstruct(inst.loadMode) && isfield(inst.loadMode, field) ...
        && ~isempty(inst.loadMode.(field))
    mode = char(inst.loadMode.(field));
end
end

function name = pinName(inst, phase, out)
name  = '';
field = sprintf('x%d%c', phase, out);
if isstruct(inst.pins) && isfield(inst.pins, field) ...
        && isfield(inst.pins.(field), 'devicePinName')
    name = char(inst.pins.(field).devicePinName);
end
end
