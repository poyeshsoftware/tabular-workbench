use strict;
use warnings;
use Test::More;
use JSON::PP;
use IPC::Open3;
use Symbol 'gensym';
sub run_cli {
    my ($input, @args) = @_;
    my $err = gensym;
    my $pid = open3(my $in, my $out, $err, $^X, '-Ilib', 'bin/csv-width-check', @args);
    print $in $input;
    close $in;
    my $line = <$out>;
    waitpid($pid, 0);
    return ($? >> 8, defined $line ? decode_json($line) : undef);
}
open my $fh,'<','examples/orders.csv' or die $!;
my ($status,$report)=run_cli(join('',<$fh>),'--limit',1);
is($status,1,'width discrepancies');
is_deeply([@$report{qw(ok short long)}],[3,1,1],'mixed records');
is_deeply($report->{errors},[{actual=>2,row=>4,kind=>'short'}],'quoted newline');
is((run_cli("a\tb\n1\t2\n",'--tab'))[0],0,'TSV');
is((run_cli("a,b\n",'--width',3))[0],1,'no implicit header');
is((run_cli(""))[0],2,'header required');
is((run_cli("a,b\n\"broken\n"))[0],2,'bad quotes');
is((run_cli("a,b\n",'--width',0))[0],2,'invalid width');
done_testing;
