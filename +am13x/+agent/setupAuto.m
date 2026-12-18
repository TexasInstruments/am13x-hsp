function result = setupAuto(options)
%SETUPAUTO Detect installed tools and run HSP setup when nothing is ambiguous.
%
%   result = am13x.agent.setupAuto() runs am13x.setup.detectEmbeddedTools.
%   If the MCU SDK, SysConfig and at least one compiler each have exactly one
%   candidate (or the existing hsp_am13x_config.json already names one of the
%   candidates), it calls hsp_am13x_setup_cli with those paths, then
%   am13x.agent.doctor. Otherwise it changes nothing and returns the
%   candidates, so the caller can ask the user which one to use.
%
%   Setup writes hsp_am13x_config.json, the toolchain tool_install_paths
%   files, mwsetenv.bat, user environment variables (setx), and calls
%   savepath. That is what a user running hsp_am13x_setup gets too.
%
%   Options:
%       DryRun (false)   only detect and report what would be passed to setup
%
%   Returns a struct with fields:
%       status       "done", "dryRun", "needsInput" or "missing"
%       chosen       struct of the paths selected (empty if none)
%       candidates   struct with the detected paths per tool
%       message      what to do next
%
%   Tools:  MCU SDK (required), SysConfig (required), TI ARM Clang (default
%   toolchain), CCS (needed to flash and debug), IAR and GCC ARM (optional).
%   Optional tools with more than one candidate are skipped and listed.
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
    options.DryRun (1,1) logical = false
end

det = am13x.setup.detectEmbeddedTools();
found = det.detect();

% tool key, detector field, setup_cli option, required
spec = {
    'mcusdk',    'am13x',     'MCUSDKPath',     true;
    'syscfg',    'sysconfig', 'SysConfigPath',  true;
    'tiClang',   'tiClang',   'TIARMClangPath', false;
    'ccs',       'ccs',       'CCSPath',        false;
    'iar',       'iar',       'IARRootPath',    false;
    'gcc',       'gcc',       'GCCARMPath',     false};
cfgField = struct('mcusdk', 'mcusdk_install_path', 'syscfg', 'syscfg_install_path', ...
    'tiClang', 'ti_arm_clang_path', 'ccs', 'ccs_install_path', ...
    'iar', 'iar_root_path', 'gcc', 'gcc_arm_path');

try
    cfg = am13x.setup.getConfig();
catch
    cfg = struct();
end

candidates = struct();
chosen = struct();
ambiguous = {};
missingRequired = {};
optionalSkipped = {};

for k = 1:size(spec, 1)
    key = spec{k,1};
    entries = found.(spec{k,2});
    locs = {};
    for e = 1:numel(entries)
        if ~isempty(entries(e).location), locs{end+1} = char(entries(e).location); end %#ok<AGROW>
    end
    candidates.(key) = locs;

    if isscalar(locs)
        chosen.(key) = locs{1};
    elseif numel(locs) > 1
        % Keep the user's earlier choice when it is still one of the candidates.
        prev = '';
        if isfield(cfg, cfgField.(key)), prev = char(cfg.(cfgField.(key))); end
        hit = find(strcmpi(strrep(locs, '/', '\'), strrep(prev, '/', '\')), 1);
        if ~isempty(hit)
            chosen.(key) = locs{hit};
        elseif spec{k,4}
            ambiguous{end+1} = key; %#ok<AGROW>
        else
            optionalSkipped{end+1} = key; %#ok<AGROW>
        end
    elseif spec{k,4}
        missingRequired{end+1} = key; %#ok<AGROW>
    end
end

if ~isfield(chosen, 'tiClang') && ~isfield(chosen, 'iar') && ~isfield(chosen, 'gcc')
    missingRequired{end+1} = 'a compiler (tiClang, iar or gcc)';
end

result = struct('status', "", 'chosen', chosen, 'candidates', candidates, 'message', '');

% --- report what was found ------------------------------------------------------
fprintf('[setupAuto] Detected tools:\n');
for k = 1:size(spec, 1)
    key = spec{k,1};
    c = candidates.(key);
    if isempty(c)
        fprintf('  %-8s none\n', key);
    else
        fprintf('  %-8s %s\n', key, strjoin(c, '  |  '));
    end
end

% --- decide -----------------------------------------------------------------------------
if ~isempty(missingRequired)
    result.status = "missing";
    result.message = ['Not found: ' strjoin(missingRequired, ', ') ...
        '. Ask the user to install it, or for its folder, then run hsp_am13x_setup_cli with the paths.'];
    fprintf('[setupAuto] MISSING: %s\n', result.message);
    return
end
if ~isempty(ambiguous)
    result.status = "needsInput";
    parts = cellfun(@(k) sprintf('%s: %s', k, strjoin(candidates.(k), ' or ')), ambiguous, 'UniformOutput', false);
    result.message = ['More than one install found. Ask the user which one to use. ' strjoin(parts, '; ')];
    fprintf('[setupAuto] NEEDS INPUT: %s\n', result.message);
    return
end
if ~isempty(optionalSkipped)
    fprintf('[setupAuto] Skipping optional tools with several candidates: %s\n', strjoin(optionalSkipped, ', '));
end

args = {};
for k = 1:size(spec, 1)
    if isfield(chosen, spec{k,1})
        args = [args, {spec{k,3}, chosen.(spec{k,1})}]; %#ok<AGROW>
    end
end
fprintf('[setupAuto] Chosen:\n');
for k = 1:2:numel(args)
    fprintf('  %-16s %s\n', args{k}, args{k+1});
end

if options.DryRun
    result.status = "dryRun";
    result.message = 'Dry run: nothing was changed. Call am13x.agent.setupAuto() to apply.';
    fprintf('[setupAuto] %s\n', result.message);
    return
end

hsp_am13x_setup_cli(args{:});
am13x.agent.refreshSession(Force=true);
am13x.agent.doctor();

result.status = "done";
result.message = 'Setup applied. Review the doctor output above.';
fprintf('[setupAuto] %s\n', result.message);
end
