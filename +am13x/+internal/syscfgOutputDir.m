function folder = syscfgOutputDir(modelName)
%SYSCFGOUTPUTDIR Folder where SysConfig output (ti_sdk_*.c, ti_sdk_*.h) is written
%
%  folder = am13x.internal.syscfgOutputDir(modelName)
%
%  Returns the MATLAB build folder of the model. generateSyscfgFiles runs the
%  SysConfig CLI into this folder, and createProjectSpecFile passes the same
%  folder to CCS as the SysConfig output of its build, so both use one
%  definition.
%
%  For a model reference (ModelReferenceTargetType 'RTW') the folder is the
%  model reference build folder under the code generation folder. Otherwise it
%  is the BuildDirectory of the model.
%
%  modelName is the name of the loaded model. The folder uses the separators
%  of the platform (fullfile style).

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

BuildDir = RTW.getBuildDir(modelName);
folder = BuildDir.BuildDirectory;
if isequal('RTW', get_param(modelName, 'ModelReferenceTargetType'))
    folder = fullfile(BuildDir.CodeGenFolder, BuildDir.ModelRefRelativeBuildDir);
end
end
