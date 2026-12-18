function onAfterCodegenHook(hCS,buildInfo)
%ONAFTERCODEGENHOOK Creates an archive of Embedded Coder Generated Files
%
%This function generates an archive of all the Simulink generated files
%This file generates a bat file to create a library of Simulink generated C
%files. The Makefiles link command will be replaced by a call to the bat
%file generated here.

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

% Generate SysConfig files if .syscfg file exists
try
    am13x.generateSyscfgFiles(hCS, buildInfo);
catch ME
    error(['SysConfig generation failed: %s. '], ME.message);
end

% Series specific SDK folders of the selected hardware board
series = am13x.internal.seriesInfo(get_param(hCS, 'HardwareBoard'));
if isempty(series.sdkRoot)
    error('am13x:onAfterCodegen:sdkNotSet', ...
        '%s environment variable is not set (needed for %s). Run hsp_am13x_setup.', ...
        series.sdkEnvVar, series.hardwareBoard);
end

% Linker command directory, forward slashes
linkerCmdDir = series.linkerCmdDir;

toolchain = buildInfo.getBuildToolInfo('ToolchainInfo');
toolchainName = toolchain.Name;
isIARToolchain = contains(toolchainName, 'IAR',     'IgnoreCase', true);
isGCCToolchain = contains(toolchainName, 'GCC ARM', 'IgnoreCase', true);
isTIClangToolchain = contains(toolchainName, 'TI ARM Clang', 'IgnoreCase', true);

% root source dir
rootDir = am13x.internal.getRootDir;

if isIARToolchain
    % IAR: linker config is specified in the toolchain with --config flag;
    % do not add it again here to avoid duplicate --config flags.
    buildInfo.addIncludePaths(fullfile(getenv('MCUSDK_INCLUDE'), 'compiler', 'm33_iar_arm'));
    % Suppress warnings that Embedded Coder periodic scheduler triggers
    buildInfo.addCompileFlags({'--diag_suppress=Pe550', '--diag_suppress=Pe177'});
elseif isGCCToolchain
    % GCC ARM: uses a GNU ld linker script (.ld), specified in the toolchain
    % linker flags. No extra linker cmd file needed here.
    % The GCC toolchain linker flags already include:
    %   -T"$(LINKER_CMD_DIR)/linker_m33_gcc_arm.ld"
    % Adding the TI ARM Clang .cmd file here would inject clang-specific
    % syntax (-Wl,-i, --rom_model etc.) that GCC cannot parse and would
    % pull in crt0.o / libg.a via the broken flag sequence.
    buildInfo.addIncludePaths(fullfile(getenv('MCUSDK_INCLUDE'), 'compiler', 'm33_gcc_arm'));
    buildInfo.addCompileFlags('-Wno-unused-variable');
    buildInfo.addSourceFiles({'gcc_arm_syscalls.c'}, fullfile(rootDir, 'src'));
elseif isTIClangToolchain
    % TI ARM Clang: the toolchain is shared by all series. SDK folders and
    % libraries of the board are added here, then the .cmd file (-Wl prefix).
    addTIClangLinkFlags(hCS, buildInfo, series);
    linkerCmdFile = ['"', linkerCmdDir, '/linker_m33_ti_arm_clang.cmd"'];
    buildInfo.addLinkFlags(['-Wl,', linkerCmdFile]);
    buildInfo.addIncludePaths(fullfile(getenv('MCUSDK_INCLUDE'), 'compiler', 'm33_ti_arm_clang'));
    buildInfo.addCompileFlags('-Wno-unused-variable');
else
    % TI ARM Clang: default case
    addTIClangLinkFlags(hCS, buildInfo, series);
    linkerCmdFile = ['"', linkerCmdDir, '/linker_m33_ti_arm_clang.cmd"'];
    buildInfo.addLinkFlags(['-Wl,', linkerCmdFile]);
    buildInfo.addIncludePaths(fullfile(getenv('MCUSDK_INCLUDE'), 'compiler', 'm33_ti_arm_clang'));
    buildInfo.addCompileFlags('-Wno-unused-variable');
end

% Add include paths
buildInfo.addIncludePaths(getenv('TMU_INCLUDE'));
buildInfo.addIncludePaths(getenv('CMSISDSP_INCLUDE'));
buildInfo.addIncludePaths(getenv('CMSISCORE_INCLUDE'));
buildInfo.addIncludePaths(series.halInclude);
buildInfo.addIncludePaths(series.halCfgInclude);

% Add defines
% Selects the device headers in am13x_main.h
addDefines(buildInfo, ['-D' series.cDefine]);
% Since we are use semi-hosting (libsysbm.a)
addDefines(buildInfo, '-D_DLIB_FILE_DESCRIPTOR', 'SkipForSil');


% Create CCS project only for normal target builds with TI ARM Clang toolchain.
% Skip for:
%   PIL      : xil_info.IsPil  (MathWorks build-framework flag)
%   SIL      : xil_info.IsSil  (MathWorks build-framework flag)
%   Model-ref: isRefModel - slprj/ert sub-builds carry host-side MATLAB
%              include paths and are not standalone target executables
%   Ext Mode : XCP serial transport, no standalone CCS project needed
%   IAR      : uses IAR Embedded Workbench, not CCS
modelName  = get_param(getModel(hCS), 'Name');
h          = coder.internal.ModelCodegenMgr.getInstance(getModel(hCS));
xil_info   = h.MdlRefBuildArgs.XilInfo;
isRefModel = ~strcmpi(get_param(modelName, 'ModelReferenceTargetType'), 'NONE');
isExternalMode = false;
isExternalModeAny = strcmpi(get_param(modelName, 'SimulationMode'), 'external');

if isIARToolchain
    skipCCSProject = true;
else
    isExternalMode = isExternalModeAny;
    skipCCSProject = xil_info.IsPil || xil_info.IsSil || isRefModel || isExternalMode;
end

% External mode requires Debug build configuration to generate DWARF debug
% symbols. Without them the XCP server cannot resolve variable addresses at
% runtime. Fail early with a clear message rather than producing a silent
% mis-build.
if isExternalMode
    validateExternalModeBuildConfig(hCS, buildInfo);
end

% The serial port of the XCP link is a HAL UART of the SysConfig file
if isExternalModeAny
    am13x.internal.configureHostLinkUart(modelName, buildInfo);
end

if ~skipCCSProject
    am13x.createCCSproject(hCS, buildInfo);
end
end

%% -----------------------------------------------------------------------
function addTIClangLinkFlags(hCS, buildInfo, series)
% ADDTICLANGLINKFLAGS  Add the SDK library folders and libraries of the board.
%
% The TI ARM Clang toolchain is shared by all device series and has no SDK
% paths or libraries. They depend on the board, so they are added here.
% 'Debug' build configuration links the Debug SDK libraries, every other
% configuration links the Release ones.

libConfig = 'Release';
try
    if strcmpi(get_param(hCS.getModel, 'BuildConfiguration'), 'Debug')
        libConfig = 'Debug';
    end
catch
    % Build configuration not readable, keep the Release libraries
end
buildInfo.addLinkFlags(am13x.internal.sdkLinkFlags(series, libConfig));
end

%% -----------------------------------------------------------------------
function validateExternalModeBuildConfig(hCS, buildInfo)
% VALIDATEEXTERNALMODEBUILDCONFIG  Enforce Debug build for External mode.
%
% External mode uses XCP over serial to tune parameters and log signals on
% the running target. The XCP server resolves variable addresses by reading
% DWARF debug symbols from the ELF. Only the 'Debug' build configuration
% emits full DWARF information; 'Faster builds' and 'Faster runs' omit or
% strip debug symbols, so the connection would fail silently at runtime.

REQUIRED_CONFIG = 'Debug';

% Read the active build configuration from the model
try
    buildConfig = get_param(hCS.getModel, 'BuildConfiguration');
catch
    % If the model handle is not accessible fall back to buildInfo name
    try
        buildConfig = get_param(buildInfo.getBuildName, 'BuildConfiguration');
    catch ME
        warning(ME.identifier, ...
            'Could not verify BuildConfiguration for External mode: %s', ME.message);
        return;
    end
end

if ~strcmpi(buildConfig, REQUIRED_CONFIG)
    error('am13x:externalMode:wrongBuildConfig', ...
        ['External mode requires the ''%s'' build configuration because ' ...
        'XCP uses DWARF debug symbols to resolve variable addresses on ' ...
        'the target.\n' ...
        'Current configuration: ''%s''\n' ...
        'Change it in: Configuration Parameters > Code Generation > ' ...
        'Build configuration, then rebuild.'], ...
        REQUIRED_CONFIG, buildConfig);
end
end
