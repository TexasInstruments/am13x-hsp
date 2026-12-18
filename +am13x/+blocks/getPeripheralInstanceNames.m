function [names, status] = getPeripheralInstanceNames(peripheralKey, h, filterFcn)
%GETPERIPHERALINSTANCENAMES Names of the instances of one SysConfig peripheral.
%
%   [names, status] = am13x.blocks.getPeripheralInstanceNames(peripheralKey, h, filterFcn)
%
%   peripheralKey  key as parsed by am13x.syscfgExport.parsePeripheral,
%                  e.g. 'gpioPin' or 'uart'
%   h              model name, block path or handle
%   filterFcn      optional, filterFcn(instance) returns true for the
%                  instances to list (default: all)
%
%   names is a cellstr of SysConfig instance names for that peripheral,
%   e.g. {'APP_UART_0', 'APP_UART_1'} for peripheralKey 'uart', or
%   {'LED4', 'LED5'} for peripheralKey 'gpioPin' filtered to OUTPUT pins.
%   Empty if the JSON is unavailable (see status from
%   am13x.blocks.getSyscfgJsonPath). Never throws.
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

names = {};
status = 'noJson';
if nargin < 3
    filterFcn = [];
end
try
    [jsonPath, status] = am13x.blocks.getSyscfgJsonPath(h);
    if strcmp(status, 'stale')
        [title, body] = am13x.internal.sysConfigMessage('stale', '', am13x.internal.syscfgBuildLink(h));
        warning('am13x:blocks:getPeripheralInstanceNames:Stale', '%s: %s', title, body);
    end
    if ~ismember(status, {'ok', 'stale'})
        return;
    end
    instances = am13x.syscfgExport.parsePeripheral(jsonPath, peripheralKey);
    if isempty(instances)
        return;
    end
    keep = selectInstances(instances, filterFcn);
    names = {instances(keep).name};
catch
    % Never throws: an unreadable JSON gives an empty list, as for a missing one
    names = {};
end
end

function keep = selectInstances(instances, filterFcn)
keep = true(1, numel(instances));
if ~isempty(filterFcn)
    for idx = 1:numel(instances)
        keep(idx) = logical(filterFcn(instances(idx)));
    end
end
end
