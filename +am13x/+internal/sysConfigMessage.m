function [title, body] = sysConfigMessage(key, label, varargin)
%SYSCONFIGMESSAGE Title and text for SysConfig data problems shown to the user.
%
%   [title, body] = am13x.internal.sysConfigMessage(key, label, varargin)
%
%   key    one of (varargin in brackets):
%            'noData'            [status, model]  no usable SysConfig data
%            'noInstance'        no entry for label
%            'stillEmpty'        build ran, still no entry for label
%            'buildFailed'       [error text]     SysConfig build threw
%            'stale'             [link]           .syscfg newer than its build
%            'notInitialized'    [value, validNames]
%            'noRoot'            SYSCFG_ROOT not set
%            'wrongVersion'      [registered, required, installed path of required]
%            'guiNotFound'       [executable]
%            'percentPath'       [path]
%            'launchFailed'      [command output]
%            'noFileSelected'
%            'fileNotFound'      [path]
%            'noSyscfgLinked'    no .syscfg set for the model
%            'linkedFileMissing' linked .syscfg does not exist
%            'jsonUnreadable'    [error text, link]
%            'jsonMissing'       [json path, link]
%   label  name of the peripheral shown to the user, e.g. 'GPIO output pin'.
%          Pass '' when the key does not use it.
%
%   Keep all SysConfig problem text here so every block selector says the
%   same thing. Add new keys here, not in the callers.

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

switch key
    case 'noData'
        status = varargin{1};
        model = varargin{2};
        title = 'SysConfig data not found';
        switch status
            case 'noJson'
                body = ['The SysConfig export has not been created for this ' ...
                    'model yet. Click Run SysConfig build to create it.'];
            case 'noSyscfg'
                body = sprintf(['No SysConfig file is linked to model %s. ' ...
                    'Link one with am13x.setSyscfgPath(model, ''file.syscfg'') first.'], model);
            case 'noFile'
                body = ['The SysConfig file linked to this model does not exist. ' ...
                    'Check the path with am13x.getSyscfgPath, or link the file again ' ...
                    'with am13x.setSyscfgPath.'];
            case 'noModel'
                body = 'The model is not loaded. Open the model and try again.';
            otherwise
                body = sprintf('The SysConfig data could not be read (status: %s).', status);
        end
    case 'noInstance'
        title = 'SysConfig data not found';
        body = sprintf(['The SysConfig file has no %s. Add it in SysConfig, ' ...
            'save the file, then click Run SysConfig build.'], label);
    case 'buildFailed'
        title = 'SysConfig build failed';
        body = sprintf(['The SysConfig build did not complete:\n%s\n\n' ...
            'Check the SysConfig Project File in Hardware Settings > Hardware ' ...
            'Implementation > Target Hardware Resources > SysConfig.'], varargin{1});
    case 'stillEmpty'
        title = 'SysConfig data not found';
        body = sprintf(['The build finished, but the SysConfig output still has ' ...
            'no %s. Check that the .syscfg file contains it.'], label);
    case 'stale'
        % varargin: link text from am13x.internal.syscfgBuildLink
        title = 'SysConfig output is out of date';
        body = sprintf(['The .syscfg file is newer than its build, so the block ' ...
            'uses the old SysConfig output. Rebuild it: %s'], varargin{1});
    case 'notInitialized'
        % varargin: value, validNames (cellstr or string)
        title = 'Instance not initialized';
        body = sprintf(['%s "%s" is not initialized in the model''s SysConfig file.\n' ...
            'Valid names: %s\nOpen the .syscfg file linked to this model, add or ' ...
            'rename the peripheral instance, then click Run SysConfig build.'], ...
            label, varargin{1}, varargin{2});
    case 'noRoot'
        title = 'SysConfig not configured';
        body = ['The SYSCFG_ROOT environment variable is not set. Run ' ...
            'hsp_am13x_setup to configure the SysConfig path.'];
    case 'wrongVersion'
        % varargin: registered version, required version, installed path of required ('' if none)
        title = 'SysConfig version mismatch';
        if isempty(varargin{3})
            fix = sprintf(['SysConfig %s is not installed.\n' ...
                '1) Install SysConfig %s (or a newer 1.29.x).\n' ...
                '2) Run hsp_am13x_setup and select it as the SysConfig path.\n' ...
                '3) Restart MATLAB so the new SYSCFG_ROOT takes effect.'], ...
                varargin{2}, varargin{2});
        else
            fix = sprintf(['SysConfig %s is already installed at:\n%s\n\n' ...
                '1) Run hsp_am13x_setup and select it as the SysConfig path.\n' ...
                '2) Restart MATLAB so the new SYSCFG_ROOT takes effect.'], ...
                varargin{2}, varargin{3});
        end
        body = sprintf(['This AM13x SDK needs SysConfig %s, but SysConfig %s is ' ...
            'registered.\n\nVersions must match exactly, otherwise SysConfig reads ' ...
            'the wrong .syscfg schema and generated code breaks.\n\n%s'], ...
            varargin{2}, varargin{1}, fix);
    case 'guiNotFound'
        % varargin: executable path
        title = 'SysConfig not found';
        body = sprintf(['SysConfig GUI not found at:\n%s\n\n' ...
            'Verify that SYSCFG_ROOT is set correctly.'], varargin{1});
    case 'percentPath'
        % varargin: path
        title = 'Launch failed';
        body = sprintf(['Paths containing ''%%'' cannot be passed to the ' ...
            'Windows command line:\n%s'], varargin{1});
    case 'launchFailed'
        % varargin: command output
        title = 'Launch failed';
        body = sprintf('Failed to launch SysConfig GUI:\n%s', varargin{1});
    case 'noFileSelected'
        title = 'No file selected';
        body = 'No SysConfig file selected. Browse or create a file first.';
    case 'fileNotFound'
        % varargin: path
        title = 'File not found';
        body = sprintf('SysConfig file not found:\n%s\n\nSelect a valid file.', varargin{1});
    case 'noSyscfgLinked'
        title = 'SysConfig file not set';
        body = ['No SysConfig file is set for this model yet. Set it in ' ...
            'Hardware Implementation > Target hardware resources > ' ...
            'SysConfig > SysConfig Project File.'];
    case 'linkedFileMissing'
        title = 'SysConfig file not found';
        body = ['The SysConfig file set for this model does not exist. Set an ' ...
            'existing file in Hardware Implementation > Target hardware ' ...
            'resources > SysConfig > SysConfig Project File.'];
    case 'jsonUnreadable'
        % varargin: error message, link text
        title = 'SysConfig output not readable';
        body = sprintf('The parsed SysConfig JSON could not be read: %s. Build it: %s', ...
            varargin{1}, varargin{2});
    case 'jsonMissing'
        % varargin: json path, link text
        title = 'SysConfig output not found';
        body = sprintf(['The parsed SysConfig JSON does not exist yet:\n    %s\n' ...
            '  Build it: %s'], varargin{1}, varargin{2});
    otherwise
        error('am13x:internal:sysConfigMessage:UnknownKey', ...
            'Unknown SysConfig message key: %s', key);
end
end
