function onCodeGenEntryHook(hCS)
%ONCODEGENENTRYHOOK Rebuild the parsed SysConfig JSON at the start of every build.
%
%   The GPIO and UART blocks look up their pins in
%   <syscfg name>_syscfg_out\syscfg_all_params.json while code is generated.
%   Rebuilding it here means that file always matches the model's .syscfg, also
%   on a clean checkout where it does not exist (it is not under version
%   control). Registered as <oncodegenentryhook> in
%   registry\attributes\AM13XDeployerAM13E230x.xml
%   and AM13E232XDeployerAM13E232x.xml.
%
%   A failure to build the JSON is only a warning. Models that do not use
%   those blocks, such as a SysConfig file without the export module, do not
%   need the JSON. A model that does gets the block's own error afterwards.
%
%   Then the ADC Read and PWM blocks of the model are checked against the
%   SysConfig file (am13x.blocks.adc.checkModel, am13x.blocks.pwm.checkModel).
%   Their problems fail the build here, with all of one kind listed in one
%   error, before any code is generated. Both checks always run, so a model
%   with problems in both kinds of block reports both.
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

model = bdroot(getfullname(hCS.getModel()));

exportError = '';
[jsonPath, status] = am13x.blocks.getSyscfgJsonPath(model);
% With no usable SysConfig file there is no JSON to build, generateSyscfgFiles
% reports it; the block checks below also report it for models with ADC or PWM blocks.
if ~ismember(status, {'noModel', 'noSyscfg', 'noFile'})
    % <dir>\<name>_syscfg_out\syscfg_all_params.json  ->  <dir>\<name>.syscfg
    [syscfgDir, outName] = fileparts(fileparts(jsonPath));
    syscfgFile = fullfile(syscfgDir, [erase(outName, '_syscfg_out') '.syscfg']);

    try
        fprintf('### Building SysConfig JSON for %s\n', model);
        am13x.syscfgExport.build(syscfgFile);
    catch ME
        exportError = ME.message;
        warning('am13x:onCodeGenEntryHook:SyscfgJson', ...
            'Could not build the SysConfig JSON for %s: %s', model, ME.message);
    end
end

checks = {@am13x.blocks.adc.checkModel, @am13x.blocks.pwm.checkModel};
failures = {};
for idx = 1:numel(checks)
    try
        checks{idx}(model, exportError);
    catch ME
        failures{end + 1} = ME; %#ok<AGROW>
    end
end
if isscalar(failures)
    rethrow(failures{1});
elseif numel(failures) > 1
    error('am13x:onCodeGenEntryHook:BlockChecksFailed', '%s', ...
        strjoin(cellfun(@(ME) ME.message, failures, 'UniformOutput', false), newline));
end
end
