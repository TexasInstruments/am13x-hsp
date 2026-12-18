function result = doctor(options)
%DOCTOR Check that this MATLAB session is ready to use the AM13x HSP.
%
%   result = am13x.agent.doctor() runs a fixed list of checks, prints one
%   PASS, WARN or FAIL line per check with the exact fix for each problem,
%   and returns a struct. Run it first in any new session, and after any
%   unexpected "toolchain is not registered" or "System object ... cannot be
%   found" error.
%
%   Checks: MATLAB version, one HSP root on the path, all HSP folders on the
%   path, config file and tool folders, environment variables, toolchain and
%   target registration, working folder, stray build folders in the HSP repo,
%   Simulink code generation folders, XDS110 COM ports.
%
%   Options:
%       Detect (false)   also scan for installed tools (registry scan)
%
%   Returns a struct with fields:
%       ok       true when no check FAILed
%       checks   table with Name, Status, Detail, Fix
%
%   Nothing is modified. To repair a stale session use
%   am13x.agent.refreshSession, to install tools use am13x.agent.setupAuto.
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
    options.Detect (1,1) logical = false
end

rows = {};
root = am13x.internal.getRootDir();

% --- MATLAB -----------------------------------------------------------------
rows = add(rows, 'MATLAB version', 'PASS', version, '');

% --- one HSP root on the path -----------------------------------------------
p = strsplit(path, pathsep);
isHsp = cellfun(@(d) isfile(fullfile(d, 'hsp_am13x_setup_cli.m')), p);
roots = p(isHsp);
if numel(roots) > 1
    rows = add(rows, 'Single HSP root', 'FAIL', ...
        sprintf('%d HSP copies on the path: %s', numel(roots), strjoin(roots, '; ')), ...
        'Remove the extra copies (rmpath(strjoin(am13x.setup.hspPathList(<extra root>), pathsep))) and run am13x.agent.refreshSession. Two copies cause "toolchain already registered" warnings.');
else
    rows = add(rows, 'Single HSP root', 'PASS', root, '');
end

% --- all HSP folders on the path ----------------------------------------------
need = am13x.setup.hspPathList(root);
missing = need(~ismember(need, p));
if isempty(missing)
    rows = add(rows, 'HSP folders on path', 'PASS', sprintf('%d of %d', numel(need), numel(need)), '');
else
    rows = add(rows, 'HSP folders on path', 'FAIL', ...
        sprintf('%d of %d missing, first: %s', numel(missing), numel(need), missing{1}), ...
        'Run am13x.agent.refreshSession (this session) or hsp_am13x_setup_cli (also saves the path).');
end

% --- config and tool folders -----------------------------------------------------
cfg = [];
try
    cfg = am13x.setup.getConfig();
    rows = add(rows, 'Config file', 'PASS', 'hsp_am13x_config.json read', '');
catch ME
    rows = add(rows, 'Config file', 'FAIL', ME.message, ...
        'Run am13x.agent.setupAuto, or hsp_am13x_setup_cli with the tool paths.');
end
if ~isempty(cfg)
    tools = {'mcusdk_install_path', true; 'syscfg_install_path', true; ...
        'ccs_install_path', false; 'ti_arm_clang_path', false; ...
        'iar_root_path', false; 'gcc_arm_path', false};
    for k = 1:size(tools, 1)
        f = tools{k,1};
        v = char(cfg.(f));
        if isempty(v)
            if tools{k,2}
                rows = add(rows, ['Tool ' f], 'FAIL', 'not configured', ...
                    'Run am13x.agent.setupAuto, or hsp_am13x_setup_cli with the tool paths.');
            end
        elseif isfolder(v)
            rows = add(rows, ['Tool ' f], 'PASS', v, '');
        else
            rows = add(rows, ['Tool ' f], 'FAIL', ['folder not found: ' v], ...
                'The tool moved or was removed. Run am13x.agent.setupAuto, or hsp_am13x_setup_cli with the new path.');
        end
    end

    % --- environment variables -------------------------------------------------
    ev = am13x.setup.getEnvironmentVariables(cfg.mcusdk_install_path, ...
        cfg.syscfg_install_path, cfg.ccs_install_path, ...
        cfg.ti_arm_clang_path, cfg.iar_root_path, cfg.gcc_arm_path);
    wrong = {};
    for k = 1:size(ev, 1)
        if ~strcmp(getenv(ev{k,1}), ev{k,2}), wrong{end+1} = ev{k,1}; end %#ok<AGROW>
    end
    if isempty(wrong)
        rows = add(rows, 'Environment variables', 'PASS', sprintf('%d set and matching the config', size(ev,1)), '');
    else
        rows = add(rows, 'Environment variables', 'FAIL', ...
            sprintf('%d missing or different, for example %s', numel(wrong), wrong{1}), ...
            'Run am13x.agent.refreshSession. setx values only reach MATLAB processes started after setup.');
    end

    % --- toolchain registration -------------------------------------------------
    try
        registered = coder.make.getToolchains();
    catch
        registered = {};
    end
    want = {'ti_arm_clang_path', 'TI ARM Clang Compiler AM13x | gmake'; ...
            'iar_root_path',     'IAR ARM Compiler AM13x | gmake'; ...
            'gcc_arm_path',      'GCC ARM Compiler AM13x | gmake'};
    for k = 1:size(want, 1)
        if isempty(char(cfg.(want{k,1}))), continue, end
        if ismember(want{k,2}, registered)
            rows = add(rows, ['Toolchain ' want{k,2}], 'PASS', 'registered', '');
        else
            rows = add(rows, ['Toolchain ' want{k,2}], 'FAIL', 'not registered in this session', ...
                'Run am13x.agent.refreshSession.');
        end
    end
end

% --- target hardware registration ----------------------------------------------------
try
    names = codertarget.targethardware.getRegisteredTargetHardwareNames();
catch
    names = {};
end
for board = {am13x.internal.seriesInfo('all').hardwareBoard}
    if any(strcmp(names, board{1}))
        rows = add(rows, ['Target hardware ' board{1}], 'PASS', 'registered', '');
    else
        rows = add(rows, ['Target hardware ' board{1}], 'FAIL', 'not registered in this session', ...
            'Run am13x.agent.refreshSession.');
    end
end

% --- working folder ----------------------------------------------------------------------
here = pwd;
if startsWith(here, root, 'IgnoreCase', true)
    rows = add(rows, 'Working folder', 'WARN', 'inside the HSP repo, builds would leave slprj/ and *_ert_rtw there', ...
        'cd to your own model folder, and use absolute paths when calling tools.');
else
    rows = add(rows, 'Working folder', 'PASS', here, '');
end

% --- stray build folders in the HSP repo ---------------------------------------------------
stray = strayBuildFolders(root);
if isempty(stray)
    rows = add(rows, 'No build output in HSP repo', 'PASS', '', '');
else
    rows = add(rows, 'No build output in HSP repo', 'WARN', ...
        sprintf('%d found, first: %s', numel(stray), stray{1}), ...
        'Delete them. Build from your own folder, or redirect with Simulink.fileGenControl.');
end

% --- Simulink code generation folders -------------------------------------------------------
try
    cache = Simulink.fileGenControl('get', 'CacheFolder');
    code  = Simulink.fileGenControl('get', 'CodeGenFolder');
    if any(startsWith({cache, code}, root, 'IgnoreCase', true))
        rows = add(rows, 'Simulink cache and codegen folders', 'WARN', ...
            ['inside the HSP repo: ' strjoin({cache, code}, ', ')], ...
            'Simulink.fileGenControl(''set'', ''CacheFolder'', <your folder>, ''CodeGenFolder'', <your folder>, ''createDir'', true)');
    else
        rows = add(rows, 'Simulink cache and codegen folders', 'PASS', code, '');
    end
catch ME
    rows = add(rows, 'Simulink cache and codegen folders', 'WARN', ME.message, '');
end

% --- XDS110 COM ports ---------------------------------------------------------------------------
ports = am13x.internal.findXdsPorts();
if ~isempty(ports)
    rows = add(rows, 'XDS110 LaunchPad', 'PASS', strjoin([ports.Caption], '; '), '');
else
    rows = add(rows, 'XDS110 LaunchPad', 'WARN', 'no XDS110 COM port found', ...
        'Connect the LaunchPad over USB if you want to flash or read the UART.');
end

% --- optional tool scan ----------------------------------------------------------------------------
if options.Detect
    det = am13x.setup.detectEmbeddedTools();
    det.detect();
    det.printSummary();
end

% --- report -------------------------------------------------------------------------------------------
T = cell2table(rows, 'VariableNames', {'Name', 'Status', 'Detail', 'Fix'});
for k = 1:height(T)
    fprintf('[%s] %s', T.Status{k}, T.Name{k});
    if ~isempty(T.Detail{k}), fprintf(': %s', T.Detail{k}); end
    fprintf('\n');
    if ~strcmp(T.Status{k}, 'PASS') && ~isempty(T.Fix{k})
        fprintf('       Fix: %s\n', T.Fix{k});
    end
end
nFail = sum(strcmp(T.Status, 'FAIL'));
nWarn = sum(strcmp(T.Status, 'WARN'));
fprintf('[doctor] %d FAIL, %d WARN, %d PASS\n', nFail, nWarn, sum(strcmp(T.Status, 'PASS')));

result = struct('ok', nFail == 0, 'checks', T);
end

function rows = add(rows, name, status, detail, fix)
rows(end+1, :) = {name, status, detail, fix};
end

function stray = strayBuildFolders(root)
% slprj, *_ert_rtw, *_syscfg_out and *.slxc outside examples/ and test/ are
% build output that should not live in the HSP repo.
stray = {};
d = dir(fullfile(root, '**', 'slprj'));
d = d([d.isdir]);
stray = [stray, fullfile({d.folder}, {d.name})];
d = dir(fullfile(root, '**', '*_ert_rtw'));
d = d([d.isdir]);
stray = [stray, fullfile({d.folder}, {d.name})];
d = dir(fullfile(root, '**', '*_syscfg_out'));
d = d([d.isdir]);
if ~isempty(d)
    keep = ~contains({d.folder}, [filesep 'examples']) & ~contains({d.folder}, [filesep 'test']);
    d = d(keep);
    stray = [stray, fullfile({d.folder}, {d.name})];
end
end
