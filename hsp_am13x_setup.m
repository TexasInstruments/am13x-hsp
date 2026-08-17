function hsp_am13x_setup
% Function to install AM13x Target, peripheral device driver blocks and
% toolchain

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

% Load default paths from configuration file (create if doesn't exist)

try
    config = am13x.setup.getConfig();
    useDefaults = false;
    fprintf('Loaded default paths from configuration file\n');
catch
    useDefaults = true;
    fprintf('INFO: hsp_am13x_config.json file that stores recently used paths not found.\n');
end

% Auto-detect installed tools if no config exists or paths are missing
detectedPaths = struct();
if useDefaults
    fprintf('Scanning system for installed tools...\n');
    try
        detected = am13x.setup.getEmbeddedTools().run();

        % Extract detected paths for each tool (if available)
        if isfield(detected, 'ccs') && ~isempty(detected.ccs)
            detectedPaths.ccs = detected.ccs;
            fprintf('  Found CCS: %s\n', detectedPaths.ccs);
        end

        if isfield(detected, 'tiClang') && ~isempty(detected.tiClang)
            detectedPaths.tiClang = detected.tiClang;
            fprintf('  Found TI ARM CLANG: %s\n', detectedPaths.tiClang);
        end

        if isfield(detected, 'iar') && ~isempty(detected.iar)
            detectedPaths.iar = detected.iar;
            fprintf('  Found IAR: %s\n', detectedPaths.iar);
        end

        if isfield(detected, 'gcc') && ~isempty(detected.gcc)
            detectedPaths.gcc = detected.gcc;
            fprintf('  Found GCC: %s\n', detectedPaths.gcc);
        end

        if isfield(detected, 'am13sdk') && ~isempty(detected.am13sdk)
            detectedPaths.am13x = detected.am13sdk;
            fprintf('  Found AM13x SDK: %s\n', detectedPaths.am13x);
        end

        if isfield(detected, 'sysconfig') && ~isempty(detected.sysconfig)
            detectedPaths.sysconfig = detected.sysconfig;
            fprintf('  Found SysConfig: %s\n', detectedPaths.sysconfig);
        end

        fprintf('Auto-detection complete.\n');
    catch ME
        fprintf('Warning: Auto-detection failed: %s\n', ME.message);
        fprintf('Using hardcoded default paths as fallback.\n');
    end
end

% Set default values for each path with priority:
% 1. Config file (if exists and not empty)
% 2. Auto-detected paths (if available)
% 3. Hardcoded fallback paths

if useDefaults || isempty(config.ccs_install_path) || config.ccs_install_path == ""
    if isfield(detectedPaths, 'ccs')
        defaultCCS = detectedPaths.ccs;
    else
        defaultCCS = 'C:\ti\ccs2100';
    end
else
    defaultCCS = config.ccs_install_path;
end

if useDefaults || isempty(config.ti_arm_clang_path) || config.ti_arm_clang_path == ""
    if isfield(detectedPaths, 'tiClang')
        defaultClang = detectedPaths.tiClang;
    else
        defaultClang = 'C:\ti\ccs2100\ccs\tools\compiler\ti-cgt-armllvm_5.1.1.LTS';
    end
else
    defaultClang = config.ti_arm_clang_path;
end

if useDefaults || isempty(config.gcc_arm_path) || config.gcc_arm_path == ""
    if isfield(detectedPaths, 'gcc')
        defaultGCCRoot = detectedPaths.gcc;
    else
        defaultGCCRoot = 'C:\arm-gnu-toolchain-15.2.rel1-mingw-w64-x86_64-arm-none-eabi';
    end
else
    defaultGCCRoot = config.gcc_arm_path;
end

if useDefaults || isempty(config.iar_root_path) || config.iar_root_path == ""
    if isfield(detectedPaths, 'iar')
        defaultIARRoot = detectedPaths.iar;
    else
        defaultIARRoot = 'C:\iar\ewarm-9.70.1';
    end
else
    defaultIARRoot = config.iar_root_path;
end

if useDefaults || isempty(config.mcusdk_install_path) || config.mcusdk_install_path == ""
    if isfield(detectedPaths, 'am13x')
        defaultSDK = detectedPaths.am13x;
    else
        defaultSDK = 'C:\ti\am13e230x_sdk_26_01_00_00';
    end
else
    defaultSDK = config.mcusdk_install_path;
end

if useDefaults || isempty(config.syscfg_install_path) || config.syscfg_install_path == ""
    if isfield(detectedPaths, 'sysconfig')
        defaultSyscfg = detectedPaths.sysconfig;
    else
        defaultSyscfg = 'C:\ti\sysconfig_1.28.0';
    end
else
    defaultSyscfg = config.syscfg_install_path;
end

% Get tool paths and save as mat file inside target folder
prompt =   {'Enter CCS installated path (e.g. C:\ti\ccs2100):',...
    'Enter TI ARM CLANG compiler installated path (e.g. C:\ti\ccs2100\ccs\tools\compiler\ti-cgt-armllvm_5.1.1.LTS):',...
    'Enter ARM GNU Compiler Collection (GCC) installated path (e.g. C:\arm-gnu-toolchain-15.2.rel1-mingw-w64-x86_64-arm-none-eabi):',...
    'Enter IAR Embedded Workbench root path (e.g. C:\iar\ewarm-9.70.1):',...
    'Enter AM13E230x MCUSDK installated path (e.g. C:\ti\am13e230x_sdk_26_01_00_00):',...
    'Enter SysConfig installated path (e.g. C:\ti\sysconfig_1.28.0):',...
    ' '};
dlgtitle = 'Setup AM13x HSP';
fieldsize = [1 100; 1 100; 1 100; 1 100; 1 100; 1 100; 6 100];
definput = {defaultCCS, ...
    defaultClang, ...
    defaultGCCRoot, ...
    defaultIARRoot, ...
    defaultSDK,...
    defaultSyscfg,...
    'Note: Upon first setup, an hsp_am13x_config.json configuration file will be created containing your specified installation paths. For subsequent use, you can customize this file to match your device paths and tool versions. For automated setup without prompts, use hsp_am13x_setup_cli.m.'};
tool_install_path = inputdlg(prompt,dlgtitle,fieldsize,definput);

if isempty(tool_install_path)
    disp('Setup cancelled by user.');
else

    % Call the CLI setup function with the provided paths
    % This handles validation, saving config, setting env vars, adding paths, etc.
    try
        hsp_am13x_setup_cli('CCSPath', tool_install_path{1}, ...
            'TIARMClangPath', tool_install_path{2}, ...
            'GCCARMPath', tool_install_path{3}, ...
            'IARRootPath', tool_install_path{4}, ...
            'MCUSDKPath', tool_install_path{5}, ...
            'SysConfigPath', tool_install_path{6});
    catch ME
        error('Setup failed: %s\n you need to re run the hsp_am13x_setup.m or hsp_am13x_setup_cli.m again to use the HSP\n', ME.message);
    end
end

end