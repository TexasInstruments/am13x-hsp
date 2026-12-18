function result = checkModel(model, options)
%CHECKMODEL Check an AM13x model for configuration errors and leftovers.
%
%   result = am13x.agent.checkModel(model) checks a model (name of a loaded
%   model, or path of an .slx file), prints one PASS, WARN or FAIL line per
%   check with the fix, and returns a struct. Run it after creating or
%   editing a model and before building.
%
%   Checks:
%       Diagram update      the model compiles (set_param SimulationCommand update)
%       Configuration       system target file, hardware board, toolchain,
%                           fixed-step solver, C language
%       SysConfig link      a .syscfg is linked and exists, its _syscfg_out
%                           export exists
%       Block instances     every Instance or Pin mask value is defined in
%                           the .syscfg
%       Unconnected ports   input or output ports without a line
%       Dangling lines      lines missing a source or a destination
%       Library links       broken or unresolved library links
%       Annotations         empty annotations, and annotations on top of blocks
%       Block placement     blocks far away from the main cluster
%       Sample time         the fixed step equals ExpectedSampleTime
%
%   Options:
%       ExpectedSampleTime  NaN (not checked), or the sample time in seconds
%                           the requirements imply (for example 0.001 for
%                           1 kHz)
%
%   Returns a struct with fields ok (no FAIL) and checks (table of Name,
%   Status, Detail, Fix). A model that was not loaded before the call is
%   closed again without saving. Nothing in the model is changed. The diagram
%   update also builds referenced models, so run it from your own folder
%   (am13x.agent.doctor warns when the Simulink cache is inside the HSP).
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
    model (1,1) string
    options.ExpectedSampleTime (1,1) double = NaN
end

rows = {};

% --- load -------------------------------------------------------------------------
[~, ~, ext] = fileparts(model);
if strcmpi(ext, '.slx') || strcmpi(ext, '.mdl')
    if ~isfile(model)
        rows = add(rows, 'Model file', 'FAIL', ['not found: ' char(model)], 'Pass the full path of an existing .slx file.');
        result = finish(rows);
        return
    end
    info = dir(char(model));
    folder = info(1).folder;
    [~, name] = fileparts(info(1).name);
else
    name = char(model);
    folder = '';
end
name = char(name);

wasLoaded = bdIsLoaded(name);
if ~wasLoaded
    try
        if isempty(folder)
            load_system(name);
        else
            load_system(char(model));
        end
    catch ME
        rows = add(rows, 'Model load', 'FAIL', ME.message, 'Check the model name or path, and run am13x.agent.doctor.');
        result = finish(rows);
        return
    end
    closeIt = onCleanup(@() close_system(name, 0));
end
rows = add(rows, 'Model load', 'PASS', name, '');

% --- configuration ----------------------------------------------------------------
boards = am13x.internal.seriesInfo('all');
try
    board = get_param(name, 'HardwareBoard');
catch
    board = '<unreadable>';
end
if ismember(board, {boards.hardwareBoard})
    series = am13x.internal.seriesInfo(board);
else
    series = boards(1);   % unknown board is reported below
end
want = {'SystemTargetFile', 'ert.tlc'; ...
        'HardwareBoard',    series.hardwareBoard; ...
        'Toolchain',        'TI ARM Clang Compiler AM13x | gmake'; ...
        'SolverType',       'Fixed-step'; ...
        'TargetLang',       'C'};
bad = {};
for k = 1:size(want, 1)
    try
        v = get_param(name, want{k,1});
    catch
        v = '<unreadable>';
    end
    if ~strcmp(v, want{k,2})
        bad{end+1} = sprintf('%s is "%s", expected "%s"', want{k,1}, v, want{k,2}); %#ok<AGROW>
    end
end
if isempty(bad)
    rows = add(rows, 'Configuration', 'PASS', sprintf('ert.tlc, %s, TI ARM Clang toolchain, fixed-step, C', series.hardwareBoard), '');
else
    rows = add(rows, 'Configuration', 'FAIL', strjoin(bad, '; '), ...
        'Copy the config set from an example model, or follow .agents/skills/am13x-model-config/SKILL.md.');
end

% --- SysConfig link -------------------------------------------------------------------
syscfg = '';
linkError = '';
try
    syscfg = char(am13x.getSyscfgPath(name));
catch ME
    linkError = ME.message;
end
if ~isempty(linkError)
    rows = add(rows, 'SysConfig link', 'FAIL', linkError, ...
        'Link a .syscfg with am13x.setSyscfgPath(model, ''file.syscfg'').');
elseif isempty(syscfg)
    rows = add(rows, 'SysConfig link', 'FAIL', 'no .syscfg linked', ...
        'Run am13x.setSyscfgPath(model, ''file.syscfg'') from the model folder.');
else
    full = char(syscfg);
    if ~isAbsolute(full)
        base = folder;
        if isempty(base), base = fileparts(get_param(name, 'FileName')); end
        full = fullfile(base, full);
    end
    if isfile(full)
        rows = add(rows, 'SysConfig link', 'PASS', full, '');
        [sf, sn] = fileparts(full);
        jsonFile = fullfile(sf, [sn '_syscfg_out'], 'syscfg_all_params.json');
        if isfile(jsonFile)
            rows = add(rows, 'SysConfig export', 'PASS', jsonFile, '');
        else
            rows = add(rows, 'SysConfig export', 'WARN', 'no _syscfg_out/syscfg_all_params.json next to the .syscfg', ...
                'Run am13x.syscfgExport.build(<syscfg file>). Block masks read their values from it.');
        end
        rows = checkInstances(rows, name, fileread(full));
    else
        rows = add(rows, 'SysConfig link', 'FAIL', ['file not found: ' full], ...
            'Keep the .syscfg next to the model and link it with a relative path.');
    end
end

% --- diagram update ---------------------------------------------------------------------
if numel(find_system(name, 'SearchDepth', 1, 'Type', 'Block')) <= 1
    rows = add(rows, 'Diagram update', 'WARN', 'the model has no blocks yet', ...
        'Add blocks (see .agents/skills/am13x-peripheral-blocks/SKILL.md), then run checkModel again.');
else
    try
        set_param(name, 'SimulationCommand', 'update');
        rows = add(rows, 'Diagram update', 'PASS', 'compiles', '');
    catch ME
        rows = add(rows, 'Diagram update', 'FAIL', strtrim(ME.message), ...
            'Fix the first error, then run checkModel again.');
    end
end

% --- ports and lines ---------------------------------------------------------------------
blocks = find_system(name, 'SearchDepth', 1, 'Type', 'Block');
blocks = blocks(~strcmp(blocks, name));
openIn = {};
openOut = {};
for k = 1:numel(blocks)
    ph = get_param(blocks{k}, 'PortHandles');
    for j = 1:numel(ph.Inport)
        if get_param(ph.Inport(j), 'Line') == -1
            openIn{end+1} = sprintf('%s input %d', get_param(blocks{k}, 'Name'), j); %#ok<AGROW>
        end
    end
    for j = 1:numel(ph.Outport)
        if get_param(ph.Outport(j), 'Line') == -1
            openOut{end+1} = sprintf('%s output %d', get_param(blocks{k}, 'Name'), j); %#ok<AGROW>
        end
    end
end
if isempty(openIn)
    rows = add(rows, 'Unconnected inputs', 'PASS', 'none', '');
else
    rows = add(rows, 'Unconnected inputs', 'FAIL', ...
        sprintf('%d: %s', numel(openIn), strjoin(openIn(1:min(5, end)), ', ')), ...
        'Connect them, or delete the block if it is a leftover. Use a Ground block only on purpose.');
end
if isempty(openOut)
    rows = add(rows, 'Unconnected outputs', 'PASS', 'none', '');
else
    rows = add(rows, 'Unconnected outputs', 'WARN', ...
        sprintf('%d: %s', numel(openOut), strjoin(openOut(1:min(5, end)), ', ')), ...
        'Fine for blocks such as UART Write (status output). If it is a leftover, delete the block or line.');
end

lines = find_system(name, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'line');
dangling = 0;
for k = 1:numel(lines)
    if get_param(lines(k), 'SrcPortHandle') == -1 || ...
            any(get_param(lines(k), 'DstPortHandle') == -1)
        dangling = dangling + 1;
    end
end
if dangling == 0
    rows = add(rows, 'Dangling lines', 'PASS', 'none', '');
else
    rows = add(rows, 'Dangling lines', 'FAIL', sprintf('%d line(s) without source or destination', dangling), ...
        'Delete them (delete_line) or connect them.');
end

% --- library links --------------------------------------------------------------------------
broken = {};
for k = 1:numel(blocks)
    st = get_param(blocks{k}, 'LinkStatus');
    if any(strcmp(st, {'unresolved', 'broken'}))
        broken{end+1} = get_param(blocks{k}, 'Name'); %#ok<AGROW>
    end
end
if isempty(broken)
    rows = add(rows, 'Library links', 'PASS', 'none broken', '');
else
    rows = add(rows, 'Library links', 'FAIL', strjoin(broken, ', '), ...
        'Run am13x.agent.doctor (the library must be on the path), then restore the link.');
end

% --- annotations ------------------------------------------------------------------------------
ann = find_system(name, 'SearchDepth', 1, 'FindAll', 'on', 'Type', 'annotation');
emptyAnn = 0;
overlap = 0;
bpos = cell2mat(cellfun(@(b) get_param(b, 'Position'), blocks, 'UniformOutput', false));
for k = 1:numel(ann)
    % Area annotations are group boxes, they are meant to sit under blocks.
    if strcmp(get_param(ann(k), 'AnnotationType'), 'area_annotation')
        continue
    end
    txt = strtrim(regexprep(get_param(ann(k), 'PlainText'), '\s+', ' '));
    if isempty(txt)
        emptyAnn = emptyAnn + 1;
    end
    p = get_param(ann(k), 'Position');          % [l t r b] or [x y]
    if numel(p) == 4 && ~isempty(bpos)
        hit = bpos(:,1) < p(3) & bpos(:,3) > p(1) & bpos(:,2) < p(4) & bpos(:,4) > p(2);
        if any(hit), overlap = overlap + 1; end
    end
end
if emptyAnn == 0 && overlap == 0
    rows = add(rows, 'Annotations', 'PASS', sprintf('%d, none empty or on top of blocks', numel(ann)), '');
else
    rows = add(rows, 'Annotations', 'WARN', ...
        sprintf('%d empty, %d on top of blocks', emptyAnn, overlap), ...
        'Delete leftover annotations, or move them clear of the blocks.');
end

% --- block placement -----------------------------------------------------------------------------
if size(bpos, 1) >= 3
    ctr = [(bpos(:,1) + bpos(:,3)) / 2, (bpos(:,2) + bpos(:,4)) / 2];
    d = sqrt(sum((ctr - median(ctr, 1)).^2, 2));
    far = blocks(d > 1500);
    if isempty(far)
        rows = add(rows, 'Block placement', 'PASS', 'one cluster', '');
    else
        names = cellfun(@(b) get_param(b, 'Name'), far, 'UniformOutput', false);
        rows = add(rows, 'Block placement', 'WARN', ['far from the other blocks: ' strjoin(names, ', ')], ...
            'Move them next to the rest, or delete them if they are leftovers.');
    end
end

% --- sample time ------------------------------------------------------------------------------------
if ~isnan(options.ExpectedSampleTime)
    try
        fs = str2double(get_param(name, 'FixedStep'));
    catch
        fs = NaN;
    end
    if abs(fs - options.ExpectedSampleTime) <= 1e-12 + 1e-9 * options.ExpectedSampleTime
        rows = add(rows, 'Sample time', 'PASS', sprintf('FixedStep %g s', fs), '');
    else
        rows = add(rows, 'Sample time', 'FAIL', ...
            sprintf('FixedStep is %g s, expected %g s', fs, options.ExpectedSampleTime), ...
            'Set the model fixed step and the block sample times to the expected value.');
    end
end

result = finish(rows);
end

function rows = checkInstances(rows, name, syscfgText)
% Every Instance or Pin mask value must be a $name in the .syscfg.
names = regexp(syscfgText, '\$name\s*=\s*["'']([^"'']+)["'']', 'tokens');
defined = cellfun(@(t) t{1}, names, 'UniformOutput', false);
all = find_system(name, 'LookUnderMasks', 'none', 'Type', 'Block');
missing = {};
checked = 0;
for k = 1:numel(all)
    try
        mn = get_param(all{k}, 'MaskNames');
    catch
        continue
    end
    for f = {'Instance', 'Pin'}
        if ismember(f{1}, mn)
            v = get_param(all{k}, f{1});
            checked = checked + 1;
            if ~ismember(v, defined)
                missing{end+1} = sprintf('%s: %s "%s"', get_param(all{k}, 'Name'), f{1}, v); %#ok<AGROW>
            end
        end
    end
end
if isempty(missing)
    rows = add(rows, 'Block instances', 'PASS', sprintf('%d Instance/Pin value(s) found in the .syscfg', checked), '');
else
    rows = add(rows, 'Block instances', 'FAIL', strjoin(missing, '; '), ...
        'Use a $name that exists in the linked .syscfg, or add the peripheral to the .syscfg (see .agents/skills/am13x-syscfg/SKILL.md).');
end
end

function tf = isAbsolute(p)
tf = ~isempty(regexp(p, '^([A-Za-z]:[\\/]|[\\/]{2}|/)', 'once'));
end

function rows = add(rows, name, status, detail, fix)
rows(end+1, :) = {name, status, detail, fix};
end

function result = finish(rows)
T = cell2table(rows, 'VariableNames', {'Name', 'Status', 'Detail', 'Fix'});
for k = 1:height(T)
    fprintf('[%s] %s', T.Status{k}, T.Name{k});
    if ~isempty(T.Detail{k}), fprintf(': %s', T.Detail{k}); end
    fprintf('\n');
    if ~strcmp(T.Status{k}, 'PASS') && ~isempty(T.Fix{k})
        fprintf('       Fix: %s\n', T.Fix{k});
    end
end
nFail = sum(strcmp(T.Status, 'FAIL'));
fprintf('[checkModel] %d FAIL, %d WARN, %d PASS\n', nFail, sum(strcmp(T.Status, 'WARN')), sum(strcmp(T.Status, 'PASS')));
result = struct('ok', nFail == 0, 'checks', T);
end
