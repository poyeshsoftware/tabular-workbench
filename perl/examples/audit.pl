use strict;
use warnings;
use Text::CSV;
use Text::CSV::WidthCheck;

my $csv = Text::CSV->new({binary => 1, auto_diag => 2});
my $header = $csv->getline(*STDIN) or die "Expected a header";
my $check = Text::CSV::WidthCheck->new(
    width => scalar(@$header), start => 2, limit => 1, histogram_limit => 8,
    on_error => sub {
        my ($record, $actual, $kind) = @_;
        print STDERR "record $record: $kind ($actual fields)\n";
    },
);
my $report = $check->scan(sub { $csv->getline(*STDIN) });
printf "%d valid, %d short, %d long\n", @$report{qw(ok short long)};
