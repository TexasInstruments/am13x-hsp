# registry/

XML that defines the AM13x target inside Embedded Coder. Edit only when changing the HSP itself, not a customer model.

| File | What it defines |
|---|---|
| `targethardware/AM13E230x.xml`, `targethardware/AM13E232x.xml` | Board name, supported release, toolchains, loader `am13x.internal.loadAndRun` (it opens `+am13x/+internal/<board>.ccxml`) |
| `parameters/AM13E230x.xml`, `parameters/AM13E232x.xml` | Hardware Settings panel: `SysConfig.ProjectFile` (Browse, Create, Launch), serial settings |
| `attributes/AM13XDeployerAM13E230x.xml`, `attributes/AM13E232XDeployerAM13E232x.xml` | Deploy transport: serial, 115200 baud, default `COM1`; profiler and pre-connect settings |
| `attributes/XCPonSerial_ExternalModeBuildConfig.xml` | Files added for External Mode: `rtiostream_serial_am13x.c`, `xcp_platform_custom.c` |
| `attributes/AM13X*DebugBuildConfiguration.xml` | Debug build flags: `AM13XDebug...` (no prefix), `AM13XGCCDebug...`, `AM13XIARDebug...`, `AM13E232XDebug...` |
| `schedulers/MyBaseRateTrigger.xml`, `resources/target_description.xml` | Scheduler and target description |

Rules:

- Names set here (`SysConfig.ProjectFile`, `Connection.Serialport`) are the names to use with `codertarget.data.setParameterValue`.
- Do not copy these XML files into a customer project.
- The profiler in the deployer XML sets `TimerTicksPerS="1000000000"` (line 24). Whether that matches the 250 MHz core clock is unverified; do not present profiling times as calibrated.
