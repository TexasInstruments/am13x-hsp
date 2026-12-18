function built = offerSysConfigBuild(model, title, body)
%OFFERSYSCONFIGBUILD Dialog with a "Run SysConfig build" button.
%
%   built = am13x.internal.offerSysConfigBuild(model, title, body)
%
%   model  model name or handle, whose linked .syscfg is built
%   title  dialog title
%   body   plain text shown above the buttons
%
%   Shows the Run SysConfig build / Cancel question. If the user runs the
%   build, returns true when it completed, otherwise false. A build error is
%   shown in its own dialog. Shared by the Select dialog and the PWM checks,
%   so both offer the same button.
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

built = false;
syscfgPath = am13x.getSyscfgPath(model);
if isempty(syscfgPath)
    [title2, body2] = am13x.internal.sysConfigMessage('noSyscfgLinked', '', model);
    am13x.internal.alertDialog(title2, body2);
    return;
end
syscfgPath = am13x.parameters.resolveSyscfgPath(syscfgPath, model);

choice = am13x.internal.messageWindow(title, ...
    sprintf('%s\n\nSysConfig file: %s', body, syscfgPath), ...
    {'Run SysConfig build', 'Cancel'});
if choice ~= 1
    return;
end

try
    am13x.syscfgExport.build(syscfgPath);
catch ME
    [title2, body2] = am13x.internal.sysConfigMessage('buildFailed', '', ME.message);
    am13x.internal.alertDialog(title2, body2);
    return;
end
built = true;
end
