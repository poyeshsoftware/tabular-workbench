using System;
using System.Linq;
using Poyesh.Tabular;

static void Check(bool condition) {
    if (!condition) throw new Exception("Unexpected result");
}
var start = new DateOnly(2024, 2, 28);
var points = new[] {(start, 10m), (start, 5m), (start.AddDays(2), 0m), (start.AddDays(3), 30m)};
var w = DailyWindows.Calculate(points,3).ToArray();
Check(w.Length == 4 && w[0].CalendarAverage == 15m && w[0].Days == 1);
Check(w[1].Date.Day == 29 && w[1].DailyTotal == null && w[1].ObservedDays == 1);
Check(w[2].MissingDays == 1 && w[2].ObservedAverage == 7.5m && w[2].CalendarAverage == 5m);
Check(w[3].WindowTotal == 30m && w[3].ObservedAverage == 15m && w[3].CalendarAverage == 10m);
Check(!DailyWindows.Calculate(Array.Empty<(DateOnly,decimal)>()).Any());
Check(DailyWindows.Calculate(points,1).ElementAt(1).ObservedAverage == null);
Check(DailyWindows.Calculate(new[]{(DateOnly.MaxValue, -1m)}).Single().WindowTotal == -1m);
try { DailyWindows.Calculate(points,0); throw new Exception(); } catch(ArgumentOutOfRangeException) {}
try { DailyWindows.Calculate(points.Reverse()).ToList(); throw new Exception(); } catch(ArgumentException) {}
var random = new Random(123);
for(int i=0;i<50;i++){
    var data=Enumerable.Range(0,30).Select(_=>(start.AddDays(random.Next(30)),(decimal)random.Next(-9,19))).OrderBy(x=>x.Item1).ToList();
    foreach(int size in new[]{1,2,7,31}){
        foreach(var actual in DailyWindows.Calculate(data,size)){
            var baseline=data.Where(x=>x.Item1<=actual.Date && x.Item1>actual.Date.AddDays(-size)).ToList();
            Check(actual.WindowTotal==baseline.Sum(x=>x.Item2));
            Check(actual.ObservedDays==baseline.Select(x=>x.Item1).Distinct().Count());
        }
    }
}
Console.WriteLine("DailyWindows checks passed");
