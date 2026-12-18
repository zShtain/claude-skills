# Unattended runs: across usage resets, overnight, on a laptop

Read this before scheduling a review you won't watch. Each section is one
way the source run lost hours.

## 1. Agree the budget first

- Estimate from the first window: tokens per call × calls per unit × units.
  Tell the user how many usage windows that is.
- Ask for a ceiling (for example "pause at 80% of the weekly limit"). Before
  launching any run or re-run, read current usage; at or over the ceiling,
  launch nothing, stop running runs, and tell the user. If the run spans
  hours, put that check on a timer.
- Long runs also use up the user's daytime windows. Say so when proposing
  an overnight start.

## 2. Keep the machine awake, display included

A sleep-blocking hold is not enough on a Modern Standby laptop. In the
source run, the app's keep-awake hold (kept alive by a background timer)
blocked deep sleep, but the display still timed out at 23:45 and the
machine entered screen-off standby. The prompt scheduled for 02:00 fired
and ran its local steps, but the agents it launched started only at 06:51,
68 seconds after the user woke the machine (as the session reported; the
cause, new agent processes suspended in standby, is a hypothesis).

On Windows, run `scripts/keep_awake.ps1` as a background process that
outlives your turn. It holds a display-required request
(`ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED`) until a
deadline or a stop file, then releases it:

```
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/keep_awake.ps1 -Until "<YYYY-MM-DD HH:MM>" -StopFile <run dir>\stop_awake.txt
```

Verify it once it has started: the check in the script's header must read
`0x00000003` while it holds. (`powercfg /requests` needs admin rights.) On
other systems, use the OS's display-and-idle inhibitor for the run's
duration, and verify it the same way.

Tell the user that closing the lid still sleeps most laptops, whatever the
hold says.

## 3. Check the night the next morning

Before blaming a late start on the usage limit, read the run's own log for
an actual wait. Then read the standby record:

```powershell
Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-Kernel-Power'; Id=506,507; StartTime=(Get-Date).AddHours(-16)} -ErrorAction SilentlyContinue |
  Sort-Object TimeCreated | ForEach-Object {
    $d = @{}; ([xml]$_.ToXml()).Event.EventData.Data | ForEach-Object { $d[$_.Name] = $_.'#text' }
    '{0:yyyy-MM-dd HH:mm}  {1,-13}  Reason={2}  minutes={3}  NonDripsTimeActivatedInUs={4}' -f $_.TimeCreated, @{506='enter standby';507='exit standby'}[$_.Id], $d.Reason, $(if ($d.DurationInUs) { [math]::Round([double]$d.DurationInUs / 6e7, 1) }), $d.NonDripsTimeActivatedInUs
  }
```

An "enter standby" line inside the run's window means the machine went into
standby during the run. The matching "exit standby" line gives how long.
Set those times beside the times the agents actually started. Treat
`NonDripsTimeActivatedInUs` as a hint only. The source session read 0 as
"nothing kept the machine active". On another machine the field exceeded
the standby's own duration, so its meaning is not documented well enough
to rely on.

## 4. Know how the runtime fails, then plan a re-run pass

As observed in one workflow runtime (check yours with a deliberate failure
if you can):

- **Usage limit**: the runtime waited for the reset and re-ran the agent
  from its prompt. After two waits the unit failed. Checkpoint files are
  what make those re-runs cheap.
- **Network error right after wake** (for example a DNS failure in the
  first seconds after the lid opens): final, not retried. In the source run
  it failed 16 of 26 units at once.
- **Dead units can vanish** from the result instead of appearing as
  failures. Derive "did not finish" from the expected unit list.

So plan a re-run pass from the start: a second run over only the missing
units, reusing their work dirs so they resume from `progress.md`. Merge
runs in order, later records replacing earlier ones for the units they ran.

## 5. Don't rely on being woken

Notifications that arrive while the usage limit is exhausted can fail to
wake the orchestrating session, and a scheduler does not retry a scheduled
run that failed. A registered schedule or a launched task proves only that
something was started.

- Make the scheduled prompt's first step cheap: write `started <time>` to
  the run dir. That distinguishes "fired and failed" from "never fired".
- Schedule a safety-net check just after each usage reset. It reads every
  run's actual outcome (finished, waiting, failed and why), re-launches
  missing units if the budget allows, and records what it did.
- At the end, the report says when each pause, failure and re-run happened.
