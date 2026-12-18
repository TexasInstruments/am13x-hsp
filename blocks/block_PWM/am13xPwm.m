classdef am13xPwm < matlab.System & coder.ExternalDependency
%am13xPwm Write the compare values of one SysConfig MCPWM instance.
%
%   One MCPWM instance, chosen on the block dialog. The block writes the
%   compare registers whose checkboxes are ticked (at least one of PWM1_CMPA,
%   PWM1_CMPB, PWM2_CMPA, PWM2_CMPB, PWM3_CMPA, PWM3_CMPB) and optionally the
%   time base period. Inputs, in this order:
%     1..n  one per ticked compare, in the order listed above
%     n+1   Period (counts), only when PeriodPort is on
%   So there are at most 7 inputs. There are no outputs. Compares that are
%   not ticked keep their SysConfig value. Everything else (time base, action
%   qualifier, dead band, trip zone, pins, ...) comes from SysConfig. The
%   block has no load mode setting: for each register it reads the shadow to
%   active load mode from SysConfig. Freeze writes the active register (the
%   value takes effect at once, even in the middle of a period). Any other
%   load mode writes the shadow register, which the hardware loads at the
%   load event (am13x.blocks.pwm.useActiveWrite). In simulation the block
%   does nothing.
%
%   The block dialog is this class: each public property below is one dialog
%   field, and the input ports follow the compare and Period properties
%   (getNumInputsImpl, getInputNamesImpl), so there is no mask and no port
%   callback. Instance is checked against the model's SysConfig file at build
%   time (am13x.blocks.pwm.checkModel).
%     Instance    SysConfig MCPWM instance name, e.g. 'MTR1_MCPWM_BASE'
%     Cmp1A..Cmp3B  tick = the block writes that compare (PWM1_CMPA ..
%                 PWM3_CMPB), in the order of am13x.blocks.pwm.compareNames
%     PeriodPort  tick = extra last input with the period in counts
%     Units       Counts (inputs are timer counts) or Duty (compares are 0..1)
%     StartPwm    tick = enable the time base clock (TBCLK) at start-up
%
%   Compatibility rule: only ADD properties, each with a default that gives
%   the old behaviour. Never rename, remove or retype one, and keep the
%   number and order of ports for the same property values (see
%   blocks/AGENTS.md).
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

%#codegen

    properties (Nontunable)
        % SysConfig MCPWM instance name, e.g. 'MTR1_MCPWM_BASE'.
        Instance = 'APP_MCPWM'

        % Compare input units (the period input is always in counts).
        Units = 'Counts'
    end

    % One input port per ticked compare, in this order. At least one of the
    % six must be ticked.
    properties (Nontunable, Logical)
        % Write PWM1 compare A (PWM1_CMPA)
        Cmp1A = true

        % Write PWM1 compare B (PWM1_CMPB)
        Cmp1B = false

        % Write PWM2 compare A (PWM2_CMPA)
        Cmp2A = false

        % Write PWM2 compare B (PWM2_CMPB)
        Cmp2B = false

        % Write PWM3 compare A (PWM3_CMPA)
        Cmp3A = false

        % Write PWM3 compare B (PWM3_CMPB)
        Cmp3B = false

        % Add a period input port (counts, always the last port).
        PeriodPort = false

        % Start PWM (enable the time base clock TBCLK) at start-up.
        StartPwm = true
    end

    properties (Constant, Hidden)
        UnitsSet = matlab.system.StringSet({'Counts', 'Duty'})
    end

    methods (Access = protected)
        function setupImpl(obj)
            % Enable the time base clock. SYSCFG_DL_init leaves TBCLK off
            % (it is one global bit for all MCPWM instances), so without
            % this no MCPWM output toggles. Enabling it again is harmless.
            % Runs once during model initialization, after SYSCFG_DL_init.
            if isempty(coder.target)
                return;
            end
            coder.cinclude('dl_mcpwm.h');
            coder.cinclude('ti_sdk_dl_config.h');
            if coder.const(logical(obj.StartPwm))
                coder.ceval('DL_MCPWM_enableTBCLK');
            end
        end

        function stepImpl(obj, varargin)
            if isempty(coder.target)
                % Simulation: nothing to drive.
                return;
            end
            coder.cinclude('dl_mcpwm.h');
            coder.cinclude('ti_sdk_dl_config.h');
            cmpMask = coder.const(am13xPwm.compareFlags(obj));
            am13x.blocks.pwm.writeStep(coder.const(obj.Instance), ...
                coder.const(obj.Units), cmpMask, ...
                coder.const(logical(obj.PeriodPort)), varargin{:});
        end

        function validatePropertiesImpl(obj)
            if ~any(am13xPwm.compareFlags(obj))
                error('am13x:pwm:NoCompare', ...
                    'No compare is ticked. Tick at least one of the six compares.');
            end
        end

        function num = getNumInputsImpl(obj)
            num = sum(am13xPwm.compareFlags(obj)) + logical(obj.PeriodPort);
        end

        function varargout = getInputNamesImpl(obj)
            % Compare names plus the pin from SysConfig, e.g. PWM1_CMPA/PB3.
            varargout = am13x.blocks.pwm.getPortLabels(obj.Instance, ...
                am13xPwm.compareFlags(obj), logical(obj.PeriodPort));
        end

        function icon = getIconImpl(obj)
            icon = sprintf('PWM\n%s', obj.Instance);
        end

        function num = getNumOutputsImpl(~)
            num = 0;
        end

        function validateInputsImpl(~, varargin)
            for inputIdx = 1:numel(varargin)
                if ~isnumeric(varargin{inputIdx}) || ~isreal(varargin{inputIdx}) ...
                        || ~isscalar(varargin{inputIdx})
                    error('am13x:pwm:BadInput', ...
                        'PWM block input %d must be a real numeric scalar.', inputIdx);
                end
            end
        end
    end

    methods (Static, Access = protected)
        function groups = getPropertyGroupsImpl()
            % All properties plus a 'Select...' button for Instance.
            groups = am13x.blocks.getSelectGroup(mfilename('class'), 'Instance', ...
                @(b) am13x.blocks.pwm.getInstanceNames(b), ...
                'MCPWM instance');
        end

        function header = getHeaderImpl()
            header = matlab.system.display.Header('am13xPwm', ...
                'Title', 'PWM AM13x', ...
                'Text', ['Writes the selected compare values (and optionally ' ...
                    'the period) of a SysConfig MCPWM instance. ' ...
                    'No outputs.'], ...
                'ShowSourceLink', false);
        end

        function simMode = getSimulateUsingImpl(~)
            simMode = 'Interpreted execution';
        end

        function isVisible = showSimulateUsingImpl()
            isVisible = false;
        end
    end

    methods (Static)
        function cmpFlags = compareFlags(obj)
            % 1x6 logical of the ticked compares, in the order of
            % am13x.blocks.pwm.compareNames.
            cmpFlags = logical([obj.Cmp1A obj.Cmp1B obj.Cmp2A obj.Cmp2B ...
                obj.Cmp3A obj.Cmp3B]);
        end

        function name = getDescriptiveName(~)
            name = 'PWM AM13x';
        end

        function supported = isSupportedContext(context)
            supported = context.isCodeGenTarget('rtw');
        end

        function updateBuildInfo(~, ~)
            % Header-only driverlib calls; include paths come from the target.
        end
    end
end
