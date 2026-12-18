function flags = sdkLinkFlags(series, libConfig, sdkRoot)
%SDKLINKFLAGS Linker flags that depend on the device series
%
%  flags = am13x.internal.sdkLinkFlags(series, libConfig)
%  flags = am13x.internal.sdkLinkFlags(series, libConfig, sdkRoot)
%
%  The TI ARM Clang toolchain is shared by all series and holds nothing that
%  depends on the device. The SDK folders and the device libraries are added
%  here, per board, from am13x.internal.seriesInfo.
%
%  series     - struct from am13x.internal.seriesInfo
%  libConfig  - SDK library folder, 'Debug' or 'Release'. A CCS project
%               passes '${ConfigName}'.
%  sdkRoot    - optional SDK root to use instead of series.sdkRoot. A CCS
%               project passes the SDK variable of the series, '${<var>}'.
%
%  Returns a cell array of -Wl flags: SDK root and library folder as library
%  search paths, then the device library and the generic SDK libraries.
%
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

if nargin < 3
    sdkRoot = series.sdkRoot;
end
libDir = [sdkRoot '/build/' series.sdkDevicePath '/lib/' libConfig];
flags = { ...
    ['-Wl,-i"' sdkRoot '"'], ...
    ['-Wl,-i"' libDir '"'], ...
    ['-Wl,-llib' series.sdkLibPrefix '_m33_ti_arm_clang.a'], ...
    '-Wl,-llibarch_ti_sdk_cfg_default_m33_ti_arm_clang.a', ...
    '-Wl,-llibdriverlib_ti_sdk_cfg_default_m33_ti_arm_clang.a', ...
    '-Wl,-llibhal_ti_sdk_cfg_default_m33_ti_arm_clang.a', ...
    '-Wl,-llibutils_nortos_ti_sdk_cfg_default_m33_ti_arm_clang.a', ...
    '-Wl,-llibti_sdk_cfg_default_m33_ti_arm_clang.a'};
end
