function envVars = getEnvironmentVariables(mcusdkPath, syscfgPath, ccsPath, tiArmClangPath, iarRootPath, gccArmPath)
%GETENVIRONMENTVARIABLES Environment variables the AM13x HSP needs.
%
%   envVars = am13x.setup.getEnvironmentVariables(mcusdkPath, syscfgPath, ...
%       ccsPath, tiArmClangPath, iarRootPath, gccArmPath)
%   returns an N-by-2 cell array of {name, value}. Pass "" for a tool that
%   is not installed. Used by hsp_am13x_setup_cli (to set and persist the
%   variables) and by am13x.agent.refreshSession (to set them in a session
%   that was started before setup ran). Values use forward slashes.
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
    mcusdkPath     (1,1) string
    syscfgPath     (1,1) string
    ccsPath        (1,1) string = ""
    tiArmClangPath (1,1) string = ""
    iarRootPath    (1,1) string = ""
    gccArmPath     (1,1) string = ""
end

normalize = @(p) convertStringsToChars(strrep(string(p), '\', '/'));

sdkPath        = normalize(mcusdkPath);
syscfgPathNorm = normalize(syscfgPath);

linkerPath  = normalize(fullfile(sdkPath, 'ti_sdk_config', 'am13e230x', 'default'));
tmuPath     = normalize(fullfile(sdkPath, 'source', 'mathlib', 'fastrts'));
halUARTPath = normalize(fullfile(sdkPath, 'source', 'hal', 'am13e230x', 'include'));
halCfgPath  = normalize(fullfile(sdkPath, 'ti_sdk_config', 'am13e230x', 'default', 'Hal_Cfg'));

% The SDK exports one root variable per series (same folder). The build hooks
% resolve linker, HAL and device folders from the model's board through
% am13x.internal.seriesInfo. TI_BUILD ... LINKER_CMD_DIR below keep pointing
% at AM13E230x for scripts and projects that read them directly.
envVars = {
    'MCUSDKINSTALLDIR',                 sdkPath;
    'COM_TI_AM13E230X_SDK_INSTALL_DIR', sdkPath;
    'COM_TI_AM13E232X_SDK_INSTALL_DIR', sdkPath;
    'TI_BUILD',                         normalize(fullfile(sdkPath, 'build', 'am13e230x', 'lib', 'Release'));
    'MCUSDK_INCLUDE',                   normalize(fullfile(sdkPath, 'source'));
    'CMSISCORE_INCLUDE',                normalize(fullfile(sdkPath, 'source', 'cmsis', 'Core', 'Include'));
    'CMSISDSP_INCLUDE',                 normalize(fullfile(sdkPath, 'source', 'cmsis', 'DSP', 'Include'));
    'DEVICE_HW_INCLUDE',                normalize(fullfile(sdkPath, 'source', 'device', 'am13e230x', 'include', 'hw'));
    'DRIVERLIB_INCLUDE',                normalize(fullfile(sdkPath, 'source', 'driverlib', 'am13e230x'));
    'TMU_INCLUDE',                      tmuPath;
    'HAL_INCLUDE',                      halUARTPath;
    'HALCFG_INCLUDE',                   halCfgPath;
    'LINKERCMDDIR',                     linkerPath;
    'LINKER_CMD_DIR',                   linkerPath;
    'SYSCFG_ROOT',                      syscfgPathNorm;
    };

if tiArmClangPath ~= ""
    tiClang = normalize(tiArmClangPath);
    tiVars = {
        'CCSARMINSTALLDIR', tiClang;
        'TI_TOOLS',         normalize(fullfile(tiClang, 'bin'));
        'TI_INCLUDE',       normalize(fullfile(tiClang, 'include'));
        'TI_LIB',           normalize(fullfile(tiClang, 'lib'));
        };
    if ccsPath ~= ""
        tiVars = [{'CCSROOT', normalize(ccsPath)}; tiVars];
    end
    envVars = [envVars; tiVars];
end

if iarRootPath ~= ""
    envVars = [envVars; {
        'IARROOT',          normalize(iarRootPath);
        'IARARMINSTALLDIR', normalize(fullfile(iarRootPath, 'arm'));
        }];
end

if gccArmPath ~= ""
    envVars = [envVars; {'GCCARMINSTALLDIR', normalize(gccArmPath)}];
end
end
