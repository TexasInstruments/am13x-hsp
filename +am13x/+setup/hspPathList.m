function dirs = hspPathList(hspRoot)
%HSPPATHLIST Folders the AM13x HSP needs on the MATLAB path.
%
%   dirs = am13x.setup.hspPathList(hspRoot) returns a cell column of folders.
%   This is the single list used by setup, removal, refreshSession and doctor.
%   hspRoot defaults to the root of the installed HSP.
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
    hspRoot (1,:) char = am13x.internal.getRootDir()
end

dirs = [ ...
    {hspRoot; fullfile(hspRoot, 'registry'); fullfile(hspRoot, 'src')}; ...
    split(string(genpath(fullfile(hspRoot, 'blocks'))), pathsep); ...
    split(string(genpath(fullfile(hspRoot, 'examples'))), pathsep); ...
    split(string(genpath(fullfile(hspRoot, 'toolchain'))), pathsep); ...
    split(string(genpath(fullfile(hspRoot, 'doc'))), pathsep); ...
    {fullfile(hspRoot, 'code_replacement')}];
dirs = cellstr(string(dirs));
dirs = dirs(~cellfun(@isempty, dirs));
end
