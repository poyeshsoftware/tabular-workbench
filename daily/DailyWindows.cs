using System;
using System.Collections.Generic;

namespace Poyesh.Tabular;

/// <summary>One output date and the trailing window ending on that date.</summary>
public readonly record struct DailyWindow(
    DateOnly Date, decimal? DailyTotal, decimal WindowTotal, int Days, int ObservedDays)
{
    public int MissingDays => Days - ObservedDays;
    public decimal CalendarAverage => WindowTotal / Days;
    public decimal? ObservedAverage => ObservedDays == 0 ? null : WindowTotal / ObservedDays;
}

/// <summary>Build trailing windows over a date-sorted sequence without storing the full export.</summary>
public static class DailyWindows
{
    /// <summary>Sum repeated dates and emit every day between the first and last observation, inclusive.</summary>
    public static IEnumerable<DailyWindow> Calculate(
        IEnumerable<(DateOnly Date, decimal Value)> input, int days = 7)
    {
        ArgumentNullException.ThrowIfNull(input);
        if (days < 1) throw new ArgumentOutOfRangeException(nameof(days));
        return Iterate(input, days);
    }

    private static IEnumerable<DailyWindow> Iterate(
        IEnumerable<(DateOnly Date, decimal Value)> input, int days)
    {
        using var source = input.GetEnumerator();
        if (!source.MoveNext()) yield break;
        DateOnly current = source.Current.Date;
        decimal? daily = source.Current.Value;
        var window = new Queue<decimal?>();
        decimal sum = 0;
        int observed = 0;

        DailyWindow Emit()
        {
            if (window.Count == days)
            {
                decimal? oldest = window.Dequeue();
                if (oldest.HasValue)
                {
                    sum -= oldest.Value;
                    observed--;
                }
            }
            window.Enqueue(daily);
            if (daily.HasValue)
            {
                sum += daily.Value;
                observed++;
            }
            return new DailyWindow(current, daily, sum, window.Count, observed);
        }

        while (source.MoveNext())
        {
            var (date, amount) = source.Current;
            if (date < current)
                throw new ArgumentException("Dates must be in ascending order.", nameof(input));
            while (current < date)
            {
                yield return Emit();
                current = current.AddDays(1);
                daily = null;
            }
            daily = (daily ?? 0m) + amount;
        }
        yield return Emit();
    }
}
