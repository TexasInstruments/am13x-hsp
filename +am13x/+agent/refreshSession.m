function result = refreshSession(hspRoot, options)
%REFRESHSESSION Make this MATLAB session see the installed AM13x HSP.
%
%   result = am13x.agent.refreshSession() adds the HSP folders to the path,
%   sets the tool environment variables from hsp_am13x_config.json, and runs
%   sl_refresh_customizations so the toolchain and target are registered.
%
%   Why: setup run in another MATLAB (for example the user's) does not change
%   this session. savepath only writes pathdef.m for future sessions, and
%   setx environment variables are only read by new processes.
%
%   Nothing is saved. pathdef.m, preferences and the config file are not
%   touched. Errors if models are open and options.Force is false, because a
%   refresh can invalidate open models.
%
%   Options:
%       Force (false)   refresh even when Simulink models are open
%
%   Returns a struct with fields: ok, hspRoot, pathAdded, envSet, message.
%   Run am13x.agent.doctor afterwards to confirm.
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

arguments
    hspRoot (1,:) char = am13x.internal.getRootDir()
    options.Force (1,1) logical = false
end

result = struct('ok', false, 'hspRoot', hspRoot, 'pathAdded', 0, ...
    'envSet', 0, 'message', '');

openModels = find_system('SearchDepth', 0, 'Type', 'block_diagram');
if ~isempty(openModels) && ~options.Force
    result.message = sprintf(['Models are open (%s). Close them or call ' ...
        'am13x.agent.refreshSession(Force=true).'], strjoin(openModels, ', '));
    fprintf('[refreshSession] FAIL: %s\n', result.message);
    return
end

% 1. Path (shared list, session only)
before = numel(strsplit(path, pathsep));
am13x.setup.addPaths(hspRoot);
result.pathAdded = numel(strsplit(path, pathsep)) - before;

% 2. Environment variables for this process
try
    cfg = am13x.setup.getConfig();
    ev = am13x.setup.getEnvironmentVariables(cfg.mcusdk_install_path, ...
        cfg.syscfg_install_path, cfg.ccs_install_path, ...
        cfg.ti_arm_clang_path, cfg.iar_root_path, cfg.gcc_arm_path);
    for i = 1:size(ev, 1)
        setenv(ev{i,1}, ev{i,2});
    end
    result.envSet = size(ev, 1);
catch ME
    result.message = sprintf(['Could not read tool paths: %s. Run ' ...
        'am13x.agent.setupAuto or hsp_am13x_setup first.'], ME.message);
    fprintf('[refreshSession] FAIL: %s\n', result.message);
    return
end

% 3. Registration (toolchain + target hardware)
warning('off', 'RTW:targetRegistry:errEvalrtwTargetInfo');
cleanup = onCleanup(@() warning('on', 'RTW:targetRegistry:errEvalrtwTargetInfo'));
sl_refresh_customizations;

result.ok = true;
result.message = sprintf('%d path entries added, %d environment variables set, registration refreshed.', ...
    result.pathAdded, result.envSet);
fprintf('[refreshSession] OK: %s\n', result.message);
fprintf('[refreshSession] Nothing was saved. Run am13x.agent.doctor to verify.\n');
end
