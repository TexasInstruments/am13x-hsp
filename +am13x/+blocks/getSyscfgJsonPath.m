function [jsonPath, status] = getSyscfgJsonPath(h, model)
%GETSYSCFGJSONPATH Locate the parsed SysConfig JSON of a model (no rebuild).
%
%   [jsonPath, status] = am13x.blocks.getSyscfgJsonPath(h)
%   [jsonPath, status] = am13x.blocks.getSyscfgJsonPath(h, model)
%
%   h      model name, block path or block handle (default: gcs)
%   model  optional root model name. When provided it is used directly,
%          bypassing the bdroot(getfullname(h)) derivation. Pass it when
%          the caller already knows the root model to avoid extra work.
%
%   The .syscfg linked to the model is the starting point. The JSON is where
%   am13x.syscfgExport.build writes it by default:
%       <syscfg dir>\<syscfg name>_syscfg_out\syscfg_all_params.json
%   Pass jsonPath to am13x.syscfgExport.parsePeripheral.
%
%   This function is silent and never throws for the cases below, so masks
%   and System objects can decide what to do. It never runs build
%   (slow, wipes its output folder).
%
%   status  'ok'        jsonPath exists and is newer than the .syscfg
%           'stale'     jsonPath exists but the .syscfg is newer
%           'noModel'   the model is not loaded
%           'noSyscfg'  no .syscfg set (placeholder), or not an AM13x model
%           'noFile'    the .syscfg file does not exist
%           'noJson'    build has not been run yet (jsonPath is set)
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

if nargin < 1
    h = gcs;
end

jsonPath = '';
if nargin < 2 || isempty(model)
    model = bdroot(getfullname(h));
end
if ~bdIsLoaded(model)
    status = 'noModel';
    return;
end

% Stored path: absolute, or relative to the .slx folder. am13x.getSyscfgPath
% returns '' for the placeholder and throws for non-AM13x models (libraries).
try
    syscfgPath = am13x.getSyscfgPath(model);
catch
    syscfgPath = '';
end
if isempty(syscfgPath)
    status = 'noSyscfg';
    return;
end

% Same resolution as am13x.parameters.resolveSyscfgPath, without its prints
if ~isAbsolutePath(syscfgPath)
    slxFile = get_param(model, 'FileName');
    if isempty(slxFile)
        status = 'noFile';
        return;
    end
    syscfgPath = fullfile(fileparts(slxFile), syscfgPath);
end
if ~isfile(syscfgPath)
    status = 'noFile';
    return;
end

% Resolve any '..' components to get a clean absolute path.
% dir() returns the actual folder and filename as seen by the OS, which
% normalises the path without requiring Java (R2026b dropped the bundled JRE).
d = dir(syscfgPath);
syscfgPath = fullfile(d.folder, d.name);
[syscfgDir, syscfgName] = fileparts(syscfgPath);
jsonPath = fullfile(syscfgDir, [syscfgName '_syscfg_out'], ...
    'syscfg_all_params.json');

if ~isfile(jsonPath)
    status = 'noJson';
elseif dir(jsonPath).datenum < dir(syscfgPath).datenum
    status = 'stale';
else
    status = 'ok';
end
end

function tf = isAbsolutePath(p)
% Return true if p is an absolute path on Windows or POSIX.
% Avoids java.io.File so the code works in R2026b without a JRE.
%   Windows absolute: starts with <letter>:\ or <letter>:/
%   UNC absolute:     starts with \\ or //
%   POSIX absolute:   starts with /
tf = ~isempty(regexp(p, '^([A-Za-z]:[/\\]|[/\\]{2}|/)', 'once'));
end
