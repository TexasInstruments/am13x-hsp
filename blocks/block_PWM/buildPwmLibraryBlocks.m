function buildPwmLibraryBlocks()
%BUILDPWMLIBRARYBLOCKS Add 'PWM AM13x' to the peripheral block library.
%
%   buildPwmLibraryBlocks()
%
%   Developer tool, run once (safe to rerun). The block is a bare MATLAB
%   System block with no mask: the dialog and the input ports come from the
%   System object class am13xPwm (properties Instance, Cmp1A .. Cmp3B,
%   PeriodPort, Units and StartPwm; one input port per ticked
%   compare, then Period, at most 7). A new parameter is a new property, so
%   nothing here changes. None of the properties depends on SysConfig, so a
%   model can be built before its SysConfig file exists; the build reports
%   mismatches as errors (am13x.blocks.pwm.checkModel).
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

libName = 'peripheral_library_blocks_am13x';
load_system(libName);
set_param(libName, 'Lock', 'off');

blk = [libName '/PWM AM13x'];
try
    delete_block(blk);      % rerun: replace an existing block
catch
end
add_block('simulink/User-Defined Functions/MATLAB System', blk, ...
    'Position', [560, 120, 760, 195]);
set_param(blk, 'System', 'am13xPwm');

set_param(libName, 'EnableLBRepository', 'on');
set_param(libName, 'Lock', 'on');
% The library is kept in R2024b format. Export cannot overwrite its own file.
libFile = which(libName);
tmpFile = [tempname '.slx'];
save_system(libName, tmpFile, 'ExportToVersion', 'R2024B_SLX');
close_system(libName, 0);
movefile(tmpFile, libFile, 'f');
end
