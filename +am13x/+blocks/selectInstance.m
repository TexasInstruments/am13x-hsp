function selectInstance(blk, paramName, listFcn, label)
%SELECTINSTANCE Let the user pick one of the instances initialized in SysConfig.
%
%   am13x.blocks.selectInstance(blk, paramName, listFcn, label)
%
%   blk        block path or handle
%   paramName  block parameter that stores the choice, e.g. 'Pin'
%   listFcn    listFcn(blk) returns [names, status] like
%              am13x.blocks.getPeripheralInstanceNames
%   label      text for the dialogs, e.g. 'GPIO output pin'
%
%   Callback of the 'Select...' button on the block dialogs (see
%   am13x.blocks.getSelectGroup). Lists only the instances found in the
%   SysConfig JSON of the block's model and stores the choice in paramName.
%   If the JSON does not exist yet, or is older than the .syscfg, it runs
%   am13x.syscfgExport.build first (a few seconds, needs SYSCFG_ROOT).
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

% The list comes from the SysConfig JSON. Create it when it was never built,
% and refresh it when the .syscfg is newer, so the button needs no prior build.
[jsonPath, jsonStatus] = am13x.blocks.getSyscfgJsonPath(blk);
if ismember(jsonStatus, {'noJson', 'stale'})
    % jsonPath is <syscfg dir>/<syscfg name>_syscfg_out/syscfg_all_params.json
    outDir = fileparts(jsonPath);
    [syscfgDir, outName] = fileparts(outDir);
    syscfgFile = fullfile(syscfgDir, [erase(outName, '_syscfg_out') '.syscfg']);
    wait = waitbar(0.5, 'Running SysConfig to read the instances...', ...
        'Name', label);
    try
        am13x.syscfgExport.build(syscfgFile, outDir);
        delete(wait);
    catch err
        delete(wait);
        errordlg(sprintf('Could not run SysConfig for %s.\n%s', ...
            label, err.message), label);
        return;
    end
end

[names, status] = listFcn(blk);
if isempty(names)
    errordlg(sprintf(['No %s found in SysConfig (%s).\n' ...
        'Link a SysConfig file to the model (Model Settings, SysConfig) ' ...
        'that has this peripheral.'], label, status), label);
    return;
end

initial = find(strcmp(names, get_param(blk, paramName)), 1);
if isempty(initial)
    initial = 1;
end
[choice, ok] = listdlg('PromptString', 'Initialized in SysConfig:', ...
    'SelectionMode', 'single', 'ListString', names, ...
    'InitialValue', initial, 'Name', label);
if ok
    set_param(blk, paramName, names{choice});
end
end
