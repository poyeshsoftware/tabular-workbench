# DailyWindows for .NET 8

A time sheet has two entries on Monday, no row on Tuesday and a recorded zero on Wednesday. If you average the last three rows, Monday counts twice and Tuesday disappears. DailyWindows builds a calendar timeline so the difference between a missing day and a recorded zero stays visible.

Feed the library date-sorted amounts from a CSV reader, spreadsheet or database cursor. It combines repeated dates, inserts missing dates and keeps a trailing window in memory. No external dependencies are required.

## Install

```sh
dotnet add package Poyesh.Tabular.DailyWindows --version 0.1.0
```

## Compare two ways to average a week

```csharp
using System;
using Poyesh.Tabular;

var monday = new DateOnly(2026, 12, 7);
var entries = new[] {
    (monday, 10m),             // two separate sessions
    (monday, 5m),
    (monday.AddDays(2), 0m),  // Wednesday was recorded
    (monday.AddDays(3), 30m)
};

foreach (var day in DailyWindows.Calculate(entries, days: 3))
{
    Console.WriteLine($"{day.Date:ddd} {day.WindowTotal} {day.ObservedAverage} {day.CalendarAverage}");
}
```

| Day | Daily total | Window total | Days with data | Observed average | Calendar average |
|---|---:|---:|---:|---:|---:|
| Monday | 15 | 15 | 1 | 15 | 15 |
| Tuesday | missing | 15 | 1 | 15 | 7.5 |
| Wednesday | 0 | 15 | 2 | 7.5 | 5 |
| Thursday | 30 | 30 | 2 | 15 | 10 |

On Thursday the three-day window starts on Tuesday. Monday's 15 minutes have expired. The observed average uses Wednesday and Thursday. The calendar average uses all three days.

For example, a [backgammon](https://boardgammon.com/) practice journal might track minutes per calendar day to measure consistency. If the goal is to estimate time per recorded day, use the observed average instead. Neither value is the average session length because multiple sessions on one day are combined first.

## Use the result in a dashboard

- DailyTotal is a nullable decimal. Show a gap for null and a real zero for a recorded zero.
- WindowTotal includes the current day. Days grows from one to the configured size, which defaults to seven.
- MissingDays counts dates with no record. ObservedAverage returns null if the entire window has no entries.
- To plot only complete seven-day windows, filter on Days equal to seven. To require data on every date as well, check MissingDays equal to zero.

## Input and performance

Use one series at a time. Convert timestamps to the reporting time zone before taking DateOnly. Dates must be nondecreasing. Sort unsorted input first. Equal dates are combined, including negative adjustments. Empty input produces no output. No dates are added outside the first and last observations.

Calculation is lazy. Decreasing dates throw ArgumentException during enumeration, possibly after earlier results have been returned. A window size below one is rejected immediately. Decimal arithmetic can overflow. Each calendar day is emitted even across long gaps, so check for implausible dates in the source.

Memory scales with the window size. Processing takes one pass through the input plus one step per output date. Run `dotnet run --project tests` from the daily directory to exercise repeated dates, leap days, missing windows and comparison with a reference calculation.
