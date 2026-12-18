function sdkRoot = getSdkRoot(hardwareBoard)
%GETSDKROOT SDK root folder for a hardware board, forward slashes
%
%  sdkRoot = am13x.internal.getSdkRoot(hardwareBoard) returns the value of
%  the SDK variable of that board (see am13x.internal.seriesInfo).
%
%  sdkRoot = am13x.internal.getSdkRoot() is for code that has no board, for
%  example SysConfig export. All series ship in one SDK, so the first SDK
%  variable that is set is used.
%
%  Returns '' when no SDK variable is set.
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

if nargin > 0 && ~isempty(hardwareBoard)
    sdkRoot = am13x.internal.seriesInfo(hardwareBoard).sdkRoot;
    return;
end

sdkRoot = '';
for board = {am13x.internal.seriesInfo('all').hardwareBoard}
    sdkRoot = am13x.internal.seriesInfo(board{1}).sdkRoot;
    if ~isempty(sdkRoot)
        return;
    end
end
end
