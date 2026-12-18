function group = getSelectGroup(className, paramName, listFcn, label)
%GETSELECTGROUP Dialog property group with a 'Select...' button for a block class.
%
%   group = am13x.blocks.getSelectGroup(className, paramName, listFcn, label)
%
%   className  class of the System object, mfilename('class')
%   paramName  property the button sets, 'Instance' or 'Pin'
%   listFcn    listFcn(blk) returns [names, status] like
%              am13x.blocks.getPeripheralInstanceNames
%   label      text for the dialogs, e.g. 'ADC instance'
%
%   Use it from getPropertyGroupsImpl of a block class. The group holds all
%   public properties of the class (so a property added later shows up
%   without touching this call) plus a button, right below paramName, that
%   opens am13x.blocks.selectInstance for the block the dialog belongs to.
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

group = matlab.system.display.Section(className);

% Place the button right below paramName: a Placement that names a property
% puts the button before that property, so name the next one shown.
props = group.PropertyList;
next = props(find(strcmp(props, paramName), 1) + 1:end);
if isempty(next)
    placement = 'last';
else
    placement = next{1};
end
group.Actions = matlab.system.display.Action( ...
    @(actionData, ~) am13x.blocks.selectInstance(actionData.SystemHandle, ...
        paramName, listFcn, label), ...
    'Label', 'Select...', 'Placement', placement, ...
    'Description', 'Pick one of the instances initialized in SysConfig.');
end
