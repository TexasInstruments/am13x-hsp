function result = captureSerial(options)
%CAPTURESERIAL Capture the board's UART output and check it against expectations.
%
%   result = am13x.agent.captureSerial() reads the LaunchPad application UART
%   (the XDS110 "Application/User UART") for 3 s at 115200 baud and prints
%   what arrived.
%
%   result = am13x.agent.captureSerial(Seconds=5, ExpectedLinesPerSecond=1000, ...
%       ValueRange=[0 4095])
%   also checks the line rate and the value range, and prints PASS or FAIL
%   for each.
%
%   Options:
%       Port                    "COMn". Default: the XDS110 application UART.
%       Baud                    115200
%       Seconds                 3
%       LinePattern             regular expression every complete line must
%                               match. Default '^-?\d+(\.\d+)?$' (one number
%                               per line).
%       ExpectedLinesPerSecond  NaN (not checked)
%       RateTolerance           0.1 (fraction of the expected rate)
%       ValueRange              [] (not checked), or [min max] for lines that
%                               are numbers
%
%   The first and last line of the capture are dropped, they can be partial.
%
%   Returns a struct with fields: ok, port, bytes, bytesPerSecond, lines,
%   linesPerSecond, values, malformed, checks (table of Name, Status, Detail).
%
%   Zero bytes means the application is not sending. Causes in order of
%   likelihood: the core is halted or did not start after loading (reset the
%   board), the wrong port, another program holding the port, or the UART pins
%   not matching the model's .syscfg.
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
    options.Port (1,1) string = ""
    options.Baud (1,1) double = 115200
    options.Seconds (1,1) double {mustBePositive} = 3
    options.LinePattern (1,1) string = "^-?\d+(\.\d+)?$"
    options.ExpectedLinesPerSecond (1,1) double = NaN
    options.RateTolerance (1,1) double = 0.1
    options.ValueRange (1,:) double = []
end

result = struct('ok', false, 'port', "", 'bytes', 0, 'bytesPerSecond', 0, ...
    'lines', {{}}, 'linesPerSecond', 0, 'values', [], 'malformed', {{}}, ...
    'checks', table());
rows = {};

% --- port ----------------------------------------------------------------------
port = options.Port;
if port == ""
    found = am13x.internal.findXdsPorts();
    app = found([found.IsApplicationUart]);
    if isempty(app)
        rows = add(rows, 'Port', 'FAIL', 'no XDS110 application UART found. Connect the LaunchPad, or pass Port=' + port);
        result = finish(result, rows);
        return
    end
    port = app(1).Port;
end
result.port = port;

% --- capture -----------------------------------------------------------------------
try
    s = serialport(port, options.Baud, 'Timeout', 1);
catch ME
    rows = add(rows, 'Port', 'FAIL', sprintf('cannot open %s: %s. Another program may hold it, or a previous serialport object is still open (clear s).', port, ME.message));
    result = finish(result, rows);
    return
end
cleanup = onCleanup(@() delete(s));
flush(s);

raw = uint8([]);
t0 = tic;
while toc(t0) < options.Seconds
    n = s.NumBytesAvailable;
    if n > 0
        raw = [raw, read(s, n, 'uint8')]; %#ok<AGROW>
    else
        pause(0.01);
    end
end
elapsed = toc(t0);

result.bytes = numel(raw);
result.bytesPerSecond = numel(raw) / elapsed;

if isempty(raw)
    rows = add(rows, 'Data received', 'FAIL', sprintf('0 bytes from %s in %.1f s at %d baud', port, elapsed, options.Baud));
    result = finish(result, rows);
    return
end
rows = add(rows, 'Data received', 'PASS', sprintf('%d bytes from %s in %.1f s (%.0f B/s)', numel(raw), port, elapsed, result.bytesPerSecond));

% --- parse lines ------------------------------------------------------------------------
txt = char(raw);
parts = regexp(txt, '\r?\n', 'split');
if numel(parts) >= 3
    parts = parts(2:end-1);          % drop partial first and last
else
    parts = {};
end
parts = parts(~cellfun(@isempty, parts));
result.lines = parts;
result.linesPerSecond = numel(parts) / elapsed;

if isempty(parts)
    rows = add(rows, 'Line format', 'FAIL', 'bytes arrived but no complete line. Check the baud rate and the line ending.');
    result = finish(result, rows);
    return
end

ok = ~cellfun(@isempty, regexp(parts, options.LinePattern, 'once'));
result.malformed = parts(~ok);
if all(ok)
    rows = add(rows, 'Line format', 'PASS', sprintf('%d lines match %s', numel(parts), options.LinePattern));
else
    rows = add(rows, 'Line format', 'FAIL', sprintf('%d of %d lines do not match, for example "%s"', ...
        sum(~ok), numel(parts), parts{find(~ok, 1)}));
end

% --- rate -----------------------------------------------------------------------------------
if ~isnan(options.ExpectedLinesPerSecond)
    exp_ = options.ExpectedLinesPerSecond;
    err = abs(result.linesPerSecond - exp_) / exp_;
    detail = sprintf('%.0f lines/s, expected %.0f (tolerance %.0f%%)', result.linesPerSecond, exp_, 100*options.RateTolerance);
    rows = add(rows, 'Line rate', statusOf(err <= options.RateTolerance), detail);
end

% --- values ---------------------------------------------------------------------------------------
vals = str2double(parts(ok));
result.values = vals(~isnan(vals));
if ~isempty(result.values)
    rows = add(rows, 'Values', 'PASS', sprintf('min %g, max %g, mean %.1f, %d distinct', ...
        min(result.values), max(result.values), mean(result.values), numel(unique(result.values))));
    if ~isempty(options.ValueRange)
        inRange = all(result.values >= options.ValueRange(1) & result.values <= options.ValueRange(2));
        rows = add(rows, 'Value range', statusOf(inRange), ...
            sprintf('expected [%g %g]', options.ValueRange(1), options.ValueRange(2)));
    end
end

result = finish(result, rows);
end

function s = statusOf(tf)
if tf, s = 'PASS'; else, s = 'FAIL'; end
end

function rows = add(rows, name, status, detail)
rows(end+1, :) = {name, status, detail};
end

function result = finish(result, rows)
T = cell2table(rows, 'VariableNames', {'Name', 'Status', 'Detail'});
for k = 1:height(T)
    fprintf('[%s] %s: %s\n', T.Status{k}, T.Name{k}, T.Detail{k});
end
result.checks = T;
result.ok = all(strcmp(T.Status, 'PASS'));
fprintf('[captureSerial] %s\n', ternary(result.ok, 'OK', 'FAILED'));
end

function out = ternary(tf, a, b)
if tf, out = a; else, out = b; end
end
