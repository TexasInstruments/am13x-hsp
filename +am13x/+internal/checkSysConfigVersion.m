function info = checkSysConfigVersion(syscfgRoot, sdkPath)
%CHECKSYSCONFIGVERSION Compare the registered SysConfig with the one the SDK needs
%
%   info = am13x.internal.checkSysConfigVersion(syscfgRoot, sdkPath)
%
%   syscfgRoot  registered SysConfig folder (SYSCFG_ROOT), folder name sysconfig_<version>
%   sdkPath     AM13x SDK root; its .metadata/.tirex/package.tirex.json names
%               the SysConfig version it was validated with
%
%   info fields:
%       ok            true when the versions match, or when either one is unknown
%       registered    version of syscfgRoot, '' if its folder name has no version
%       required      version the SDK asks for, '' if the SDK does not say
%       installedPath folder of the required version when it is installed, else ''
%
%   Used by the SysConfig launch callback to say what to install or run.
%
%   See also: am13x.internal.sysConfigMessage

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

info = struct('ok', true, 'registered', '', 'required', '', 'installedPath', '');

if isempty(syscfgRoot) || isempty(sdkPath)
    return
end

% Not fileparts: it would cut 'sysconfig_1.29.1' at the last dot
folder = regexp(regexprep(char(syscfgRoot), '[\\/]+$', ''), '[^\\/]+$', 'match', 'once');
tok = regexp(folder, '^sysconfig_(\d+(?:\.\d+)+)$', 'tokens', 'once');
if ~isempty(tok), info.registered = tok{1}; end

[~, info.required] = am13x.setup.getEmbeddedTools().readSdkRecommendedVersions(sdkPath);

if isempty(info.registered) || isempty(info.required) || strcmp(info.registered, info.required)
    return
end
info.ok = false;

% Is the required version installed? Same registry and folder scan as setup.
if ispc()
    try
        entries = am13x.setup.detectEmbeddedTools().detectSysConfigOnly();
        hit = find(strcmp({entries.version}, info.required), 1);
        if ~isempty(hit), info.installedPath = entries(hit).location; end
    catch
    end
end
end
