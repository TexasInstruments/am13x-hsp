function choice = messageWindow(title, body, buttons)
%MESSAGEWINDOW Resizable, modal message window with a scrollable text area.
%
%   choice = am13x.internal.messageWindow(title, body, buttons)
%
%   title    window title
%   body     plain text, may be long; the text area scrolls and the window
%            can be resized
%   buttons  cellstr of button labels, for example {'OK'} or
%            {'Run SysConfig build', 'Cancel'}
%
%   Returns the index of the button pressed (1 for the first). Returns 0 when
%   the window is closed with its title-bar button. Blocks until the window is
%   closed. Used for every dialog of the peripheral blocks that can be long.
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

fig = uifigure('Name', title, 'Resize', 'on', 'WindowStyle', 'modal', ...
    'Position', [300 200 680 420]);
cleanup = onCleanup(@() delete(fig));
fig.UserData = 0;
fig.CloseRequestFcn = @(~, ~) setChoice(fig, 0);

grid = uigridlayout(fig, [2 1]);
grid.RowHeight = {'1x', 'fit'};
grid.Padding = [12 12 12 12];

area = uitextarea(grid, 'Value', strsplit(body, newline), 'Editable', 'off');
area.Layout.Row = 1;

buttonGrid = uigridlayout(grid, [1 numel(buttons) + 1]);
buttonGrid.Layout.Row = 2;
buttonGrid.ColumnWidth = [{'1x'}, repmat({'fit'}, 1, numel(buttons))];
buttonGrid.Padding = [0 0 0 0];
for idx = 1:numel(buttons)
    button = uibutton(buttonGrid, 'Text', buttons{idx}, ...
        'ButtonPushedFcn', @(~, ~) setChoice(fig, idx));
    button.Layout.Column = idx + 1;
end

uiwait(fig);
choice = fig.UserData;
end

function setChoice(fig, choice)
fig.UserData = choice;
uiresume(fig);
end
