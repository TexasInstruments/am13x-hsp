function generateSyscfgFiles(hCS, buildInfo)
%GENERATESYSCFGFILES Generate configuration files from .syscfg file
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
%   This function searches for a .syscfg file in the example directory
%   and generates the corresponding ti_sdk_dl_config.c and .h files
%   using the SysConfig CLI tool.

fprintf('\n### SysConfig File Generation\n');

% Get model name from configuration set handle
modelName = get_param(getModel(hCS), 'Name');

% Get build directory (same folder createProjectSpecFile gives CCS)
buildDirectory = am13x.internal.syscfgOutputDir(modelName);

fprintf('Model Name: %s\n', modelName);
fprintf('Build Directory: %s\n', buildDirectory);

fprintf('\nLocating .slx model file...\n');

% Get the .slx file location
% Try to get the model file path from the model itself
slxFile = '';
try
    slxFile = get_param(modelName, 'FileName');
    fprintf('### Model file: %s\n', slxFile);
catch
    fprintf('Warning: Could not determine model file location.\n');
end

% Determine the model directory (where the .slx file is located)
modelDir = '';
if ~isempty(slxFile)
    [modelDir, ~, ~] = fileparts(slxFile);
    fprintf('### Model directory: %s\n', modelDir);
end

fprintf('\nRetrieving SysConfig file path from Build options...\n');

% Get the SysConfig file path from the model parameter
cs = getActiveConfigSet(modelName);
syscfgFile = codertarget.data.getParameterValue(cs, 'SysConfig.ProjectFile');

fprintf('### Using SysConfig file: %s\n', syscfgFile);

% The syscfgFile might be relative (e.g., "./config.syscfg")
% Resolve the potentially relative path to the absolute path before passing to SysConfig CLI
if ~isempty(modelDir)
    try
        resolvedSyscfgFile = am13x.parameters.resolveSyscfgPath(syscfgFile, modelName);
        if ~strcmp(syscfgFile, resolvedSyscfgFile)
            fprintf('### Resolved to absolute path: %s\n', resolvedSyscfgFile);
        end
        syscfgFile = resolvedSyscfgFile;
    catch ME
        fprintf('Warning: Could not resolve SysConfig path: %s\n', ME.message);
        fprintf('Using path as-is: %s\n', syscfgFile);
    end
end
% The .syscfg is not copied. The CCS project links to the source file
% (createCCSproject passes it to printProjectSpec).


fprintf('\n### Locating Tools\n');

% Get required environment variables and paths
series = am13x.internal.seriesInfo(get_param(hCS, 'HardwareBoard'));
sdkPath = getenv(series.sdkEnvVar);
if isempty(sdkPath)
    error('%s environment variable is not set.', series.sdkEnvVar);
end
fprintf('### SDK Path: %s\n', sdkPath);

% Find SysConfig installation
syscfgRoot = getenv('SYSCFG_ROOT');
if isempty(syscfgRoot)
    error('SYSCFG_ROOT environment variable is not set. Please run hsp_am13x_setup to configure the SysConfig path.');
end
fprintf('### SysConfig Root: %s\n', syscfgRoot);

% Derive Node.js path from SysConfig root directory
syscfgNodePath = fullfile(syscfgRoot, 'nodejs', 'node.exe');

% Verify Node.js executable exists
if ~exist(syscfgNodePath, 'file')
    error('Node.js executable not found at: %s\nPlease verify your SysConfig installation includes the nodejs subdirectory.', syscfgNodePath);
end
fprintf('### Node.js: %s\n', syscfgNodePath);

% Construct SysConfig CLI path
syscfgCliPath = fullfile(syscfgRoot, 'dist', 'cli.js');
if ~exist(syscfgCliPath, 'file')
    error('SysConfig CLI not found at: %s\nPlease verify your SysConfig installation.', syscfgCliPath);
end
fprintf('### SysConfig CLI: %s\n', syscfgCliPath);

% Construct product.json path
productJsonPath = fullfile(sdkPath, '.metadata', 'product.json');
if ~exist(productJsonPath, 'file')
    error('product.json not found at: %s', productJsonPath);
end
fprintf('### Product JSON: %s\n', productJsonPath);

% Create output directory in the build folder
outputDir = buildDirectory;

% Construct the SysConfig command
% Format: node cli.js --product <product.json> --output <output_dir> <input.syscfg>
syscfgCommand = sprintf('"%s" "%s" --product "%s" --output "%s" "%s"', ...
    syscfgNodePath, ...
    syscfgCliPath, ...
    productJsonPath, ...
    outputDir, ...
    syscfgFile);

fprintf('\n### Generating Configuration Files\n');
fprintf('Command: %s\n\n', syscfgCommand);

% Execute the SysConfig command
[status, cmdout] = system(syscfgCommand);

if status ~= 0
    fprintf('ERROR: SysConfig generation failed!\n');
    fprintf('Status: %d\n', status);
    fprintf('Output:\n%s\n', cmdout);
    error('SysConfig generation failed with status %d', status);
end

fprintf('SysConfig Output:\n%s\n', cmdout);

% Verify that the expected files were generated
expectedConfigC = fullfile(outputDir, 'ti_sdk_dl_config.c');
expectedConfigH = fullfile(outputDir, 'ti_sdk_dl_config.h');

fprintf('\n### Verification\n');
if ~exist(expectedConfigC, 'file')
    error('Expected file not found: %s', expectedConfigC);
else
    fprintf('### Generated: %s\n', expectedConfigC);
end

if ~exist(expectedConfigH, 'file')
    error('Expected file not found: %s', expectedConfigH);
else
    fprintf('### Generated: %s\n', expectedConfigH);
end

% Add the generated files to the build.
% ti_sdk_dl_config.c is always present (clocks, power, DL pinmux).
% ti_sdk_hal_config.c is generated when any /hal_drivers/* module is used;
% it defines SYSCFG_HAL_Init() which configures HAL peripheral instances
% (baud rate, word length, pinmux) that SYSCFG_DL_init() leaves empty.
% Always add it when present so HAL UART blocks work without extra steps.
% ti_sdk_sysconfig.c is the top-level wrapper; it defines SYSCFG_Init(),
% which calls SYSCFG_DL_init() followed by SYSCFG_HAL_Init().
fprintf('\n### Adding to Build\n');

% Headers: add each generated header by its full path, so the build uses
% exactly the files generated for this model. The include folder is the
% codegen folder only; no other folder (for example another example's
% _syscfg_out) is searched for ti_sdk_*.h.
% MATLAB limitation due to path: include folders are searched in list order,
% and addIncludePaths only appends. A stale include folder that already holds
% ti_sdk_*.h (for example another example's _syscfg_out, picked up from the
% MATLAB path) would be searched before this model's folder and its header
% would win. Remove those folders here; the codegen folder itself is kept.
if ~isempty(buildInfo.Inc)
    incPaths = {buildInfo.Inc.Paths.Value};
    staleFolders = {};
    for p = 1:numel(incPaths)
        if strcmpi(fullfile(incPaths{p}), fullfile(outputDir))
            continue;
        end
        if ~isempty(dir(fullfile(incPaths{p}, 'ti_sdk_*.h')))
            staleFolders{end+1} = incPaths{p}; %#ok<AGROW>
        end
    end
    if ~isempty(staleFolders)
        fprintf('### Removing include folders with other ti_sdk headers: %s\n', strjoin(staleFolders, ', '));
        buildInfo.removeIncludePaths(staleFolders);
    end
end

generatedHeaders = dir(fullfile(outputDir, 'ti_sdk_*.h'));
for k = 1:numel(generatedHeaders)
    buildInfo.addIncludeFiles(fullfile(outputDir, generatedHeaders(k).name));
end
buildInfo.addIncludePaths(outputDir);

% Other generated sources (ti_sdk_hal_config.c, ti_sdk_sysconfig.c, ...).
generatedSources = dir(fullfile(outputDir, 'ti_sdk_*.c'));
for k = 1:numel(generatedSources)
    buildInfo.addSourceFiles(generatedSources(k).name, outputDir);
    fprintf('### Added generated source: %s\n', fullfile(outputDir, generatedSources(k).name));
end

fprintf('### SysConfig files added to build successfully.\n');
fprintf('### SysConfig Generation Complete\n\n');
end