function jsonPath = build(syscfgFilePath, outputDirPath)
%BUILD Run SysConfig CLI on a .syscfg file.
%
%   jsonPath = am13x.syscfgExport.build(syscfgFilePath)
%   jsonPath = am13x.syscfgExport.build(syscfgFilePath, outputDirPath)
%
%   Runs the SysConfig CLI, keeps syscfg_all_params.json (deletes everything else), and returns the JSON path.
%   Requires the syscfg file to have the export module included
%
%  Copyright (C) 2025-2026 Texas Instruments Incorporated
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

% syscfgFilePath exists check
if ~exist(syscfgFilePath, 'file')
    error('am13x:syscfgExport:build:FileNotFound', ...
        'syscfg file not found: %s', syscfgFilePath);
end

% Resolve any '..' or '.' in the path so exist() checks work reliably.
% dir() returns the actual folder and filename as seen by the OS, which
% normalises the path without requiring Java (R2026b dropped the bundled JRE).
d = dir(syscfgFilePath);
if isempty(d) || d(1).isdir
    error('am13x:syscfgExport:build:FileNotFound', ...
        'syscfg file not found: %s', syscfgFilePath);
end
syscfgFilePath = fullfile(d.folder, d.name);

% If no output dir, create one on the location of the syscfg
if nargin < 2
    [d, n, ~] = fileparts(syscfgFilePath);
    outputDirPath = fullfile(d, [n '_syscfg_out']);
end
if ~exist(outputDirPath, 'dir'), mkdir(outputDirPath); end

% Clear any existing files in the output directory before running SysConfig
existingFiles = dir(outputDirPath);
for i = 1:numel(existingFiles)
    if ~existingFiles(i).isdir
        delete(fullfile(outputDirPath, existingFiles(i).name));
    end
end

% Read environment variables. If not present, throw error and request for hsp_am13x_setup
sdkPath    = am13x.internal.getSdkRoot();
syscfgRootPath = getenv('SYSCFG_ROOT');
if isempty(sdkPath) || isempty(syscfgRootPath)
    error('am13x:syscfgExport:build:EnvNotSet', ...
        'Required environment variables are not set. Run hsp_am13x_setup first.');
end

% Build SysConfig CLI command:
% node.exe cli.js --product product.json --output outputDirPath syscfgFilePath
syscfgCLICommand = sprintf('"%s" "%s" --product "%s" --output "%s" "%s"', ...
    fullfile(syscfgRootPath, 'nodejs', 'node.exe'), ...
    fullfile(syscfgRootPath, 'dist',   'cli.js'), ...
    fullfile(sdkPath,    '.metadata', 'product.json'), ...
    outputDirPath, syscfgFilePath);

% Run command and check status
[status, out] = system(syscfgCLICommand);
if status ~= 0
    error('am13x:syscfgExport:build:Failed', ...
        'SysConfig failed (status %d):\n%s', status, out);
end

% Form paths and check if successfully generated.
jsonPath = fullfile(outputDirPath, 'syscfg_all_params.json');
if ~exist(jsonPath, 'file')
    error('am13x:syscfgExport:build:NoJson', ...
        ['syscfg_all_params.json not found in %s. Include the export module in your .syscfg to use it with HSP. ' ...
         'You should see this line inside the .syscfg file:\n' ...
         '    const exportParams = scripting.addModule("/export/v0/exportParams");'], ...
        outputDirPath);
end

% Strip noise fields from the JSON to keep it compact and parseable
am13x.syscfgExport.cleanJson(jsonPath);

% Keep only JSON and header; delete everything else
keep    = {'syscfg_all_params.json'};
listing = dir(outputDirPath);
for i = 1:numel(listing)
    if ~listing(i).isdir && ~any(strcmp(listing(i).name, keep))
        delete(fullfile(outputDirPath, listing(i).name));
    end
end

fprintf('%s\n', jsonPath);
end
