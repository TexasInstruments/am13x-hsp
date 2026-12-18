function buildGpioLibraryBlocks()
%BUILDGPIOLIBRARYBLOCKS Add 'GPIO Out AM13x' and 'GPIO In AM13x' to the library.
%
%   buildGpioLibraryBlocks()
%
%   Developer tool, run once (safe to rerun, it replaces the two blocks).
%   Each block is a bare MATLAB System block with no mask: the dialog is the
%   System object class (am13xDigitalOut, am13xDigitalIn), so a new parameter
%   is a new property and needs no change here. The pin name is a plain text
%   property that is checked against the SysConfig JSON at build time.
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

addSystemBlock(libName, 'GPIO Out AM13x', 'am13xDigitalOut', [20, 20, 220, 95]);
addSystemBlock(libName, 'GPIO In AM13x', 'am13xDigitalIn', [290, 20, 490, 95]);

set_param(libName, 'EnableLBRepository', 'on');
set_param(libName, 'Lock', 'on');
% The library is kept in R2024b format. Export cannot overwrite its own file.
libFile = which(libName);
tmpFile = [tempname '.slx'];
save_system(libName, tmpFile, 'ExportToVersion', 'R2024B_SLX');
close_system(libName, 0);
movefile(tmpFile, libFile, 'f');
end

function addSystemBlock(libName, blockName, systemName, pos)
blk = [libName '/' blockName];
try
    delete_block(blk);      % rerun: replace an existing block
catch
end
add_block('simulink/User-Defined Functions/MATLAB System', blk, ...
    'Position', pos);
set_param(blk, 'System', systemName);
end
