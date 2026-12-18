function info = seriesInfo(hardwareBoard)
%SERIESINFO Facts about one AM13x hardware board (device series)
%
%  info = am13x.internal.seriesInfo(hardwareBoard)
%
%  hardwareBoard is the Simulink 'HardwareBoard' value, for example
%  'AM13E230x' or 'AM13E232x' (case-insensitive). An empty value returns the
%  first board, AM13E230x. 'all' returns the static fields of every board
%  (struct array). This is the one place that maps a board to its SDK
%  folders, SDK environment variable, debug configuration and SysConfig
%  device. To add a series, append a row to the table below and register the
%  board in the target registry (registry/targethardware).
%
%  Static fields:
%    hardwareBoard  - registered board name
%    sdkEnvVar      - SDK root variable exported by the SDK product
%    sdkDevicePath  - SDK sub-folder of the series (source/device/<path>, ...)
%    sdkLibPrefix   - SDK device library name without 'lib' and '_m33_<toolchain>.a'
%    cDefine        - macro that am13x_main.h uses to pick the device headers
%    ccxml          - debug configuration file in +am13x/+internal
%    syscfgDevice   - SysConfig --device value
%    syscfgPackage  - SysConfig --package value
%    defaultSyscfg  - file in examples/ that a new model of the board links
%    defaultPart    - part the board carries
%    parts          - parts of the series
%    pwmInstances   - number of MCPWM instances
%
%  Resolved from the SDK variable of the series (empty when it is not set):
%    sdkRoot        - SDK root, forward slashes
%    linkerCmdDir   - folder with linker_m33_ti_arm_clang.cmd
%    halInclude     - HAL include folder
%    halCfgInclude  - HAL configuration include folder
%    libDir         - SDK library folder, holds the Debug and Release folders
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

table = struct( ...
    'hardwareBoard', {'AM13E230x', 'AM13E232x'}, ...
    'sdkEnvVar',     {'COM_TI_AM13E230X_SDK_INSTALL_DIR', 'COM_TI_AM13E232X_SDK_INSTALL_DIR'}, ...
    'sdkDevicePath', {'am13e230x', 'am13e232x'}, ...
    'sdkLibPrefix',  {'am13e230x', 'am13e232x'}, ...
    'cDefine',       {'AM13X_SERIES_AM13E230X', 'AM13X_SERIES_AM13E232X'}, ...
    'ccxml',         {'AM13E230X.ccxml', 'AM13E232X.ccxml'}, ...
    'syscfgDevice',  {'AM13E23019', 'AM13E232N9'}, ...
    'syscfgPackage', {'LQFP64_G', 'LQFP128'}, ...
    'defaultSyscfg', {'default.syscfg', 'default_am13e232x.syscfg'}, ...
    'defaultPart',   {'AM13E23019', 'AM13E232N9'}, ...
    'parts',         {{'AM13E23017', 'AM13E23018', 'AM13E23019'}, ...
                      {'AM13E23218', 'AM13E23219', 'AM13E232N9'}}, ...
    'pwmInstances',  {5, 3});

if nargin < 1 || isempty(hardwareBoard)
    hardwareBoard = table(1).hardwareBoard;
end

if strcmpi(char(hardwareBoard), 'all')
    info = table;
    return;
end

idx = find(strcmpi({table.hardwareBoard}, char(hardwareBoard)), 1);
if isempty(idx)
    error('am13x:internal:unknownBoard', ...
        'Unknown AM13x hardware board ''%s''. Supported: %s.', ...
        char(hardwareBoard), strjoin({table.hardwareBoard}, ', '));
end
info = table(idx);

root = strrep(getenv(info.sdkEnvVar), '\', '/');
info.sdkRoot       = root;
info.linkerCmdDir  = '';
info.halInclude    = '';
info.halCfgInclude = '';
info.libDir        = '';
if ~isempty(root)
    series = info.sdkDevicePath;
    info.linkerCmdDir  = [root '/ti_sdk_config/' series '/default'];
    info.halInclude    = [root '/source/hal/' series '/include'];
    info.halCfgInclude = [root '/ti_sdk_config/' series '/default/Hal_Cfg'];
    info.libDir        = [root '/build/' series '/lib'];
end
end
