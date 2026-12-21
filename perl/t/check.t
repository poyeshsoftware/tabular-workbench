use strict;
use warnings;
use Test::More;
use Text::CSV;
use Text::CSV::WidthCheck;
my $csv = Text::CSV->new({binary => 1,auto_diag => 2});
my $text = qq{"a,b","two\nlines"\n1\n2,3,4\n4,\n};
open my $fh, '<', \$text or die $!;
my $c = Text::CSV::WidthCheck->new(width=>2,start=>2,limit=>1);
my @ok;
while(my $r=$csv->getline($fh)){ push @ok,$c->check($r) }
is_deeply(\@ok,[1,0,0,1],'parsed widths');
my $r = $c->report;
is_deeply($r,{width=>2,ok=>2,short=>1,long=>1,errors=>[{row=>3,actual=>1,kind=>'short'}]},'bounded sample');
$r->{errors}[0]{row}=99;
is($c->report->{errors}[0]{row},3,'independent snapshot');
my $counts=Text::CSV::WidthCheck->new(width=>1,limit=>0);
$counts->check([]) for 1..1000;
is_deeply($counts->report->{errors},[],'no samples');
is($counts->report->{short},1000,'all counted');
for my $bad (0,-1,undef,'x'){ eval {Text::CSV::WidthCheck->new(width=>$bad)};ok($@,'reject invalid width') }
eval { $c->check('not parsed') };ok($@,'reject string');
my @calls;
my $tool = Text::CSV::WidthCheck->new(width=>2, start=>2, limit=>1, histogram_limit=>2,
    on_error=>sub { push @calls, [@_] });
my @batch = ([1,2],[1],[1,2,3],[4,5],[]);
my $stats = $tool->scan(sub { shift @batch });
is_deeply(\@calls,[[3,1,'short'],[4,3,'long'],[6,0,'short']],'all errors delivered');
is_deeply($tool->histogram,{widths=>{2=>2,1=>1},other=>2},'bounded distribution');
is(scalar @{$stats->{errors}},1,'bounded independently');
my $copy=$tool->histogram;
$copy->{widths}{2}=90;
is($tool->histogram->{widths}{2},2,'detached histogram');
eval { $tool->scan(sub { die "reader error" }) };
like($@,qr/reader error/,'reader errors propagate');
eval { $c->histogram };
like($@,qr/histogram_limit/,'disabled histogram');
done_testing;
