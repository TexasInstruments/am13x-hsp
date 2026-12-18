function [issues, msg] = checkToolVersions(mcusdkPath, syscfgPath, ccsPath, tiArmClangPath, iarRootPath)
%CHECKTOOLVERSIONS Compare chosen tool paths with the latest recommended versions
%
%   [issues, msg] = am13x.setup.checkToolVersions(mcusdkPath, syscfgPath, ...
%       ccsPath, tiArmClangPath, iarRootPath)
%
%   The reference is the newest AM13x SDK installed next to mcusdkPath (and
%   not older than the SDK this HSP release was built for). That SDK names the
%   CCS, TI ARM Clang, SysConfig and IAR versions it was validated with. A tool
%   whose path is empty is skipped; CCS, TI ARM Clang and IAR are optional.
%   GCC ARM is not checked.
%
%   Returns:
%       issues - struct array, one element per tool that is not the latest:
%                key (mcusdk|syscfg|ccs|tiClang|iar), tool, selected, recommended
%       msg    - text for the user, '' when everything is the latest
%
%   Nothing is printed. The caller decides how to show msg.
%
%   See also: hsp_am13x_setup, hsp_am13x_setup_cli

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
    mcusdkPath     (1,1) string
    syscfgPath     (1,1) string
    ccsPath        (1,1) string = ""
    tiArmClangPath (1,1) string = ""
    iarRootPath    (1,1) string = ""
end

% SDK release this HSP was built for (first one with AM13E232x support)
HSP_SDK_VERSION = '26_02_00_06';

issues = struct('key', {}, 'tool', {}, 'selected', {}, 'recommended', {});

% --- SDK: newest installed next to the chosen one ------------------------------
refSdkPath = char(mcusdkPath);
selVer = sdkVersion(refSdkPath);
if ~isempty(selVer)
    newestVer = HSP_SDK_VERSION;
    parent = fileparts(stripSep(refSdkPath));
    sibs = dir(fullfile(parent, 'am13*'));
    for i = 1 : numel(sibs)
        v = sdkVersion(sibs(i).name);
        if sibs(i).isdir && ~isempty(v) && isOlder(newestVer, v)
            newestVer = v;
            refSdkPath = fullfile(parent, sibs(i).name);
        end
    end
    if isOlder(selVer, newestVer)
        issues(end+1) = makeIssue('mcusdk', 'AM13x SDK', char(mcusdkPath), ...
            ['SDK ' strrep(newestVer, '_', '.')]);
    else
        refSdkPath = char(mcusdkPath);
    end
end

% --- tools: versions named by the reference SDK ---------------------------------
tools = am13x.setup.getEmbeddedTools();
[recClang, recSyscfg] = tools.readSdkRecommendedVersions(refSdkPath);
[recCcs, recIar]      = tools.readSDKDependencyVersionFromMakefile(refSdkPath);

tok = regexp(lastFolder(syscfgPath), '^sysconfig_(\d+(?:\.\d+)+)$', 'tokens', 'once');
if ~isempty(tok) && ~isempty(recSyscfg) && ~strcmp(tok{1}, recSyscfg)
    issues(end+1) = makeIssue('syscfg', 'SysConfig', char(syscfgPath), recSyscfg);
end

if strlength(ccsPath) > 0 && ~isempty(recCcs) && ~strcmpi(lastFolder(ccsPath), recCcs)
    issues(end+1) = makeIssue('ccs', 'Code Composer Studio', char(ccsPath), recCcs);
end

if strlength(tiArmClangPath) > 0 && ~isempty(recClang) && ~contains(tiArmClangPath, recClang)
    issues(end+1) = makeIssue('tiClang', 'TI ARM Clang', char(tiArmClangPath), recClang);
end

if strlength(iarRootPath) > 0 && ~isempty(recIar) && ~contains(iarRootPath, recIar)
    issues(end+1) = makeIssue('iar', 'IAR Embedded Workbench', char(iarRootPath), recIar);
end

% --- message ----------------------------------------------------------------------
msg = '';
if ~isempty(issues)
    lines = arrayfun(@(s) sprintf('  - %s: %s\n      latest: %s', ...
        s.tool, s.selected, s.recommended), issues, 'UniformOutput', false);
    msg = sprintf(['You are not using the latest tool versions:\n%s\n\n' ...
        'New features and devices (for example AM13E232x) only work with the ' ...
        'latest releases. Install the versions above, then run hsp_am13x_setup ' ...
        'again and select them.'], strjoin(lines, newline));
end

end

function issue = makeIssue(key, tool, selected, recommended)
issue = struct('key', key, 'tool', tool, 'selected', selected, 'recommended', recommended);
end

function p = stripSep(p)
p = regexprep(char(p), '[\\/]+$', '');
end

function name = lastFolder(p)
% Not fileparts: it would cut 'sysconfig_1.29.1' at the last dot
parts = regexp(stripSep(p), '[^\\/]+$', 'match', 'once');
if isempty(parts), name = ''; else, name = parts; end
end

function v = sdkVersion(pathOrName)
% '...\am13e2x_sdk_26_02_00_06' -> '26_02_00_06', '' when there is no version
tok = regexp(lastFolder(pathOrName), '[_-](\d+(?:_\d+)+)$', 'tokens', 'once');
if isempty(tok), v = ''; else, v = tok{1}; end
end

function tf = isOlder(a, b)
% true when underscore version a is older than b
aNums = cellfun(@str2double, strsplit(a, '_'));
bNums = cellfun(@str2double, strsplit(b, '_'));
n = max(numel(aNums), numel(bNums));
aNums(end+1:n) = 0;
bNums(end+1:n) = 0;
d = find(aNums ~= bNums, 1);
tf = ~isempty(d) && aNums(d) < bNums(d);
end
