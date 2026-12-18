function modelFile = newModel(name, folder, options)
%NEWMODEL Create an empty AM13x model with the required configuration.
%
%   modelFile = am13x.agent.newModel(name, folder) creates folder/name.slx
%   and folder/name.syscfg. The model has the configuration every shipped
%   example uses (ert.tlc, AM13E230x, TI ARM Clang toolchain, fixed-step,
%   build and run) and is linked to its own copy of the .syscfg. It has no
%   blocks, lines or annotations, so nothing is left over from the template.
%   The model is open and saved. Returns the full path of the .slx file.
%
%   modelFile = am13x.agent.newModel(name, folder, Template="adc_uart_print_am13x")
%   starts from another shipped example. The template decides which
%   peripherals the .syscfg defines, because a block does not create its
%   peripheral, SysConfig does. Default template: led_toggle_1Hz_am13e230x (GPIO
%   LEDs). Templates: the models under examples/ that are not top models of
%   a PIL setup, for example led_toggle_1Hz_am13e230x, adc_uart_print_am13x,
%   pwm_basic_am13x, uart_echo_am13x.
%
%   modelFile = am13x.agent.newModel(name, folder, Board="AM13E232x") makes the
%   model for another board. The model gets the board, its TI Clang toolchain
%   and a copy of the default .syscfg of that board (examples/default_*.syscfg,
%   LED and clock only) instead of the template's .syscfg. Add the peripherals
%   in SysConfig before using their blocks. Boards: see am13x.internal.seriesInfo.
%
%   Options:
%       Template   name of a shipped example model (see above)
%       Board      board of the model. Default "" keeps the board of Template.
%       Overwrite  false. Replace an existing model of that name in folder.
%
%   Next: add blocks (see .agents/skills/am13x-peripheral-blocks/SKILL.md),
%   set the Instance or Pin of each block to a $name in the .syscfg, then run
%   am13x.agent.checkModel(name).
%
%   The .syscfg header says: do not edit directly. Change peripherals through
%   the SysConfig MCP server or the SysConfig GUI (.agents/skills/am13x-syscfg).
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
    name (1,1) string
    folder (1,1) string
    options.Template (1,1) string = "led_toggle_1Hz_am13e230x"
    options.Board (1,1) string = ""
    options.Overwrite (1,1) logical = false
end

if ~isvarname(name)
    error('am13x:agent:badName', '"%s" is not a valid model name. Use letters, digits and underscores, starting with a letter.', name);
end
if bdIsLoaded(name)
    error('am13x:agent:modelLoaded', 'A model named "%s" is already loaded. Close it first (close_system).', name);
end

% --- find the template -----------------------------------------------------------------
root = am13x.internal.getRootDir();
hits = dir(fullfile(root, 'examples', '**', options.Template + ".slx"));
if isempty(hits)
    all = dir(fullfile(root, 'examples', '**', '*.slx'));
    error('am13x:agent:noTemplate', 'No shipped example model "%s". Available: %s', ...
        options.Template, strjoin(unique(erase({all.name}, '.slx')), ', '));
end
tplSlx = fullfile(hits(1).folder, hits(1).name);
tplSyscfg = fullfile(hits(1).folder, options.Template + ".syscfg");
if ~isfile(tplSyscfg)
    error('am13x:agent:noTemplateSyscfg', 'Template "%s" has no %s next to it.', options.Template, tplSyscfg);
end

% --- target files ----------------------------------------------------------------------------
if ~isfolder(folder), mkdir(folder); end
startDir = pwd;
cd(folder);
folder = pwd;
cd(startDir);
newSlx = fullfile(folder, name + ".slx");
newSyscfg = fullfile(folder, name + ".syscfg");
if startsWith(folder, root, 'IgnoreCase', true)
    error('am13x:agent:insideHsp', 'Do not create models inside the HSP folder (%s). Use your own folder.', root);
end
if (isfile(newSlx) || isfile(newSyscfg)) && ~options.Overwrite
    error('am13x:agent:exists', '%s or %s already exists. Pass Overwrite=true to replace them.', newSlx, newSyscfg);
end

copyfile(tplSlx, newSlx);
if options.Board == ""
    copyfile(tplSyscfg, newSyscfg);
    syscfgSource = options.Template + ".syscfg";
else
    series = am13x.internal.seriesInfo(options.Board);
    syscfgSource = fullfile(root, 'examples', series.defaultSyscfg);
    copyfile(syscfgSource, newSyscfg);
end
fileattrib(newSlx, '+w');
fileattrib(newSyscfg, '+w');

% --- strip everything but the configuration --------------------------------------------------------
load_system(newSlx);
if options.Board ~= ""
    set_param(name, 'HardwareBoard', series.hardwareBoard);
end
Simulink.BlockDiagram.deleteContents(name);
ann = find_system(name, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'annotation');
if ~isempty(ann), delete(ann); end

% Callbacks of the template may name the template.
for cb = {'PreLoadFcn', 'PostLoadFcn', 'InitFcn', 'StartFcn', 'StopFcn', 'CloseFcn'}
    if ~isempty(strtrim(get_param(name, cb{1})))
        set_param(name, cb{1}, '');
    end
end
set_param(name, 'Description', '');

% --- link the model's own .syscfg ------------------------------------------------------------------
restore = onCleanup(@() cd(startDir));
cd(folder);
am13x.setSyscfgPath(name, char(name + ".syscfg"));
cd(startDir);

save_system(name, newSlx);
modelFile = char(newSlx);

fprintf('[newModel] created %s\n', modelFile);
fprintf('           SysConfig: %s (copy of %s, defines the peripherals the blocks can use)\n', newSyscfg, syscfgSource);
end
