local report = require("groupstats").new(2)
local lines = io.lines("shipments.tsv")
assert(lines() == "batch\troute\tordered\tsent\tminutes")
for line in lines do
  local _, route, ordered, sent, duration =
    line:match("^(%d+)\t(%a+)\t(%d+)\t(%d+)\t([^\t]+)$")
  assert(route, "invalid shipment")
  if tonumber(sent) <= tonumber(ordered) then
    local minutes
    if duration ~= "NA" then minutes = assert(tonumber(duration)) end
    report:add(route, minutes)
  end
end
assert(report:get("N").mean == 15 and report:get("N").sample_stddev == 3)
assert(report:get("S").count == 1 and report:get("S").missing_rate == 0.5)
for row in report:rows() do
  print(row.key, row.count, row.missing, row.mean)
end
