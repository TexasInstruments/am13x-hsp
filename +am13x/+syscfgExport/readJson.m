function params = readJson(jsonPath)
%READJSON Parse syscfg_all_params.json into a simple params struct.
%
%   params = am13x.syscfgExport.readJson(jsonPath)
%
%   Layout:  params.<peripheral>(i).<config>
%
%     params.gpioPin(3).name                   % 'GATE_GAIN_GPIO'
%     params.gpioPin(3).direction              % 'INPUT'
%     params.gpioPin(3).pin.packagePinName     % '54'
%     params.mcpwm(1).pins.x1A.devicePinName   % 'PB3'
%     params.adcSoc(2).ownedBy                 % 'ADC_1'
%     params.static.sysctl.<config>            % modules with a static part
%
%   Peripheral names are derived from the SysConfig module path, so any
%   module in the JSON is handled (no hard-coded list):
%     /drivers/gpio                  -> gpio
%     /drivers/gpio/v0/gpioPin       -> gpioPin
%     /drivers/adc/v0/adc_soc.js     -> adcSoc
%     /drivers/mcpwm/v0/mcpwm_timeBase.js -> mcpwmTimeBase
%
%   Every instance (always a struct array, also for a single instance) has:
%     .name            SysConfig instance name
%     .ownedBy         owning instance name        (if the module has one)
%     .peripheral      allocated peripheral        (e.g. 'MCPWM4', 'ANALOG')
%     .pin             single pin solution         (e.g. gpioPin)
%     .pins            struct of pin solutions     (keyed by signal name)
%     .<config>        every config value, group nesting flattened; a name
%                      repeated in another group is prefixed with its group,
%                      e.g. GROUP_SEQ_enableSEQs. Fields missing on some
%                      instances are [] so all instances share one layout.
%   Pin solutions have .peripheralPinName, .packagePinName, .devicePinName.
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

if ~exist(jsonPath, 'file')
    error('am13x:syscfgExport:readJson:NotFound', ...
        'JSON file not found: %s', jsonPath);
end
rawParams = jsondecode(fileread(jsonPath));

moduleKeys = fieldnames(rawParams);
instancesByPeripheral = struct();   % peripheral name -> cell array of instance structs
staticByPeripheral    = struct();   % peripheral name -> static config struct

for moduleIdx = 1:numel(moduleKeys)
    moduleKey  = moduleKeys{moduleIdx};
    moduleData = rawParams.(moduleKey);
    if ~isstruct(moduleData), continue; end
    peripheralName = peripheralNameFromKey(moduleKey);

    [hasInstances, rawInstances] = getKey(moduleData, 'instances');
    if hasInstances
        instanceList = toCell(rawInstances);
        if ~isempty(instanceList)
            if ~isfield(instancesByPeripheral, peripheralName)
                instancesByPeripheral.(peripheralName) = {};
            end
            for instanceIdx = 1:numel(instanceList)
                instancesByPeripheral.(peripheralName){end+1} = ...
                    parseInstance(instanceList{instanceIdx}); %#ok<AGROW>
            end
        end
    end

    [hasStatic, rawStatic] = getKey(moduleData, 'static');
    if hasStatic && isstruct(rawStatic)
        staticByPeripheral.(peripheralName) = parseInstance(rawStatic);
    end
end

params = struct();
peripheralNames = fieldnames(instancesByPeripheral);
for peripheralIdx = 1:numel(peripheralNames)
    peripheralName = peripheralNames{peripheralIdx};
    params.(peripheralName) = toStructArray(instancesByPeripheral.(peripheralName));
end
params.static = staticByPeripheral;
end

% =========================================================================
% Local helpers
% =========================================================================

function peripheralName = peripheralNameFromKey(moduleKey)
% Module key -> short peripheral name (see help for the rules).
path = regexprep(moduleKey, '^(x_|x0x2F_|_)+', '');   % leading mangled '/'
path = regexprep(path, 'x0x2F_', '_');                % remaining mangled '/'
path = regexprep(path, '^drivers_', '');
childToken = regexp(path, '_v\d+_(.*)$', 'tokens', 'once');
if ~isempty(childToken), path = childToken{1}; end    % child module: drop parent/version
path = regexprep(path, '_js$', '');
words = strsplit(path, '_');
words = words(~cellfun(@isempty, words));
peripheralName = words{1};
peripheralName(1) = lower(peripheralName(1));
for wordIdx = 2:numel(words)
    word = words{wordIdx};
    peripheralName = [peripheralName upper(word(1)) word(2:end)]; %#ok<AGROW>
end
peripheralName = matlab.lang.makeValidName(peripheralName);
end

function instance = parseInstance(rawInstance)
% One instance (or static block) -> flat struct.
instance = struct();

[hasName, instanceName] = getKey(rawInstance, 'name');
if hasName, instance.name = instanceName; end

[hasPinmux, pinmux] = getKey(rawInstance, 'pinmux');
if hasPinmux && isstruct(pinmux)
    for pinmuxField = {'ownedBy', 'peripheral', 'pin', 'pins'}
        fieldName = pinmuxField{1};
        if isfield(pinmux, fieldName), instance.(fieldName) = pinmux.(fieldName); end
    end
end

[hasConfig, rawConfig] = getKey(rawInstance, 'config');
if hasConfig
    instance = flattenConfig(toCell(rawConfig), instance, {});
end
end

function instance = flattenConfig(configItems, instance, groupPath)
% Leaves become fields of instance; groups are flattened into the same struct.
reservedNames = {'name', 'ownedBy', 'peripheral', 'pin', 'pins'};
for itemIdx = 1:numel(configItems)
    item = configItems{itemIdx};
    if ~isstruct(item) || ~isfield(item, 'name'), continue; end
    if isfield(item, 'config')
        instance = flattenConfig(toCell(item.config), instance, [groupPath, {item.name}]);
    elseif isfield(item, 'value')
        if strcmp(item.name, '$name')
            if ~isfield(instance, 'name'), instance.name = item.value; end
            continue;
        end
        fieldName = matlab.lang.makeValidName(item.name);
        if ismember(fieldName, reservedNames), fieldName = ['cfg_' fieldName]; end
        if isfield(instance, fieldName) && ~isempty(groupPath)
            fieldName = matlab.lang.makeValidName( ...
                strjoin([groupPath, {item.name}], '_'));
        end
        suffix = 2; baseFieldName = fieldName;
        while isfield(instance, fieldName)
            fieldName = sprintf('%s_%d', baseFieldName, suffix); suffix = suffix + 1;
        end
        instance.(fieldName) = item.value;
    end
    % entries with only a name are enum option lists, not properties
end
end

function instanceArray = toStructArray(instanceList)
% Give all instances the same fields (missing -> []) and stack them.
allFieldNames = {};
for instanceIdx = 1:numel(instanceList)
    allFieldNames = [allFieldNames; fieldnames(instanceList{instanceIdx})]; %#ok<AGROW>
end
allFieldNames = unique(allFieldNames, 'stable');
emptyInstance = cell2struct(cell(size(allFieldNames)), allFieldNames, 1);
instanceArray = repmat(emptyInstance, 1, numel(instanceList));
for instanceIdx = 1:numel(instanceList)
    instanceFields = fieldnames(instanceList{instanceIdx});
    for fieldIdx = 1:numel(instanceFields)
        fieldName = instanceFields{fieldIdx};
        instanceArray(instanceIdx).(fieldName) = instanceList{instanceIdx}.(fieldName);
    end
end
end

function [found, value] = getKey(structure, baseName)
% Field 'x_<baseName>' (or jsondecode-mangled 'x0x24_<baseName>' or plain '<baseName>').
found = false; value = [];
candidates = {['x_' baseName], ['x0x24_' baseName], baseName};
for candidateIdx = 1:numel(candidates)
    candidate = candidates{candidateIdx};
    if isfield(structure, candidate)
        found = true; value = structure.(candidate); return;
    end
end
end

function items = toCell(input)
% Normalize bare object / struct array / cell array / [] to a cell row.
if isempty(input), items = {};
elseif iscell(input), items = input(:).';
elseif isstruct(input), items = num2cell(input(:).');
else, items = {input};
end
end
