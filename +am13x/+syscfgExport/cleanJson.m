function cleanJson(jsonPath)
%CLEANJSON Remove unneeded content from syscfg_all_params.json in-place.
%
%   am13x.syscfgExport.cleanJson(jsonPath)
%
%   Two kinds of content are removed:
%     1. Whole top-level modules with no peripheral settings:
%          x_clocktree_*     clock-tree node names only (empty configs)
%          x_drivers_config  driver init-order list (not a peripheral)
%     2. Noise keys, at every level of the JSON tree:
%          options, description, displayName, longDescription, default,
%          hidden, type, collapsed, readOnly, range, minSelections
%
%   The file is overwritten with the cleaned, pretty-printed JSON.
%
%  Copyright (C) 2025-2026 Texas Instruments Incorporated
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

% Top-level module names starting with any of these are deleted entirely.
DROP_MODULE_PREFIXES = {'x_clocktree_', 'x_drivers_config'};

% Keys deleted wherever they appear in the tree.
STRIP_KEYS = {'options', 'description', 'displayName', 'longDescription', ...
              'default', 'hidden', 'type', 'collapsed', 'readOnly', ...
              'range', 'minSelections'};

% Read JSON into MATLAB structs/cells, clean it, and write it back.
data = jsondecode(fileread(jsonPath));
data = dropModules(data, DROP_MODULE_PREFIXES);
data = stripKeys(data, STRIP_KEYS);

fid = fopen(jsonPath, 'w');
if fid == -1
    error('am13x:syscfgExport:cleanJson:CannotWrite', ...
          'Cannot open for writing: %s', jsonPath);
end
fprintf(fid, '%s', jsonencode(data, 'PrettyPrint', true));   % needs R2021a+
fclose(fid);
end

% -------------------------------------------------------------------------
function data = dropModules(data, prefixes)
% Delete top-level fields whose name starts with any of the given prefixes.

names = fieldnames(data);
isDropped = cellfun(@(n) any(startsWith(n, prefixes)), names);
data = rmfield(data, names(isDropped));
end

% -------------------------------------------------------------------------
function node = stripKeys(node, keys)
% Recursively delete the given keys from every struct in the tree.

if isstruct(node)
    % Remove from the whole struct array at once; removing element by element
    % would leave the array with mismatched fields and raise an error.
    node = rmfield(node, intersect(fieldnames(node), keys));

    % Clean the children of every field that is left.
    names = fieldnames(node);
    for k = 1:numel(names)
        fld = names{k};
        for i = 1:numel(node)
            node(i).(fld) = stripKeys(node(i).(fld), keys);
        end
    end
elseif iscell(node)
    % jsondecode returns arrays of mixed objects as cell arrays.
    for i = 1:numel(node)
        node{i} = stripKeys(node{i}, keys);
    end
end
% Strings, numbers and logicals have nothing to strip and are returned as-is.
end
