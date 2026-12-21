import column_span;
import std.stdio : File, writeln;
import std.string : split;
import std.conv : to;

void main() {
    auto outbox = Layout([Field("id", 0, 2), Field("route", 3, 1), Field("sent", 5, 3)]);
    size_t count;
    foreach (line; File("shipments.tsv").byLineCopy()) {
        auto cells = line.split("\t");
        if (cells[0] == "batch") continue;
        assert(cells.length == 5);
        if (to!int(cells[3]) > to!int(cells[2])) continue;
        auto bytes = outbox.formatRecord(["id":cells[0], "route":cells[1], "sent":cells[3]]);
        assert(bytes.length == 8 && outbox.parse(bytes)["id"] == cells[0]);
        writeln(bytes);
        count++;
    }
    assert(count == 5);
}
