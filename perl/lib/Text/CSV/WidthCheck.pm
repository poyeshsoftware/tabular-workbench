package Text::CSV::WidthCheck;
use strict;
use warnings;
use Carp qw(croak);
our $VERSION = '0.02';

sub new {
    my ($class, %args) = @_;
    my $width = delete $args{width};
    my $hist = delete $args{histogram_limit} // 0;
    my $callback = delete $args{on_error};
    croak 'expected a code reference' if defined $callback && ref($callback) ne 'CODE';
    my $limit = exists $args{limit} ? delete $args{limit} : 10;
    my $start = exists $args{start} ? delete $args{start} : 1;
    croak 'unknown option' if keys %args;
    for my $n ($width, $start, $limit, $hist) {
        croak 'expected integer' unless defined $n && !ref($n) && $n =~ /\A[0-9]+\z/;
    }
    croak 'width and start must be positive' unless $width > 0 && $start > 0;
    return bless { width => $width, limit => $limit, next => $start,
                   histogram_limit => $hist, widths => {}, other => 0, on_error => $callback,
                   ok => 0, short => 0, long => 0, errors => [] }, $class;
}

sub check {
    my ($self, $row) = @_;
    croak 'expected an array reference' unless ref($row) eq 'ARRAY';
    my $number = $self->{next}++;
    my $size = scalar @$row;
    my $kind = $size == $self->{width} ? 'ok' : $size < $self->{width} ? 'short' : 'long';
    ++$self->{$kind};
    if ($self->{histogram_limit}) {
        if (exists $self->{widths}{$size} ||
            scalar(keys %{$self->{widths}}) < $self->{histogram_limit}) {
            ++$self->{widths}{$size};
        } else {
            ++$self->{other};
        }
    }
    return 1 if $kind eq 'ok';
    push @{$self->{errors}}, { row => $number, actual => $size, kind => $kind }
        if @{$self->{errors}} < $self->{limit};
    $self->{on_error}->($number, $size, $kind) if $self->{on_error};
    return 0;
}

sub report {
    my ($self) = @_;
    return { (map { $_ => $self->{$_} } qw(width ok short long)),
             errors => [ map { +{%$_} } @{$self->{errors}} ] };
}
sub histogram {
    my ($self) = @_;
    croak 'enable histogram_limit first' unless $self->{histogram_limit};
    return { widths => { %{$self->{widths}} }, other => $self->{other} };
}

sub scan {
    my ($self, $reader) = @_;
    croak 'expected a reader callback' unless ref($reader) eq 'CODE';
    while (defined(my $row = $reader->())) {
        $self->check($row);
    }
    return $self->report;
}
1;
__END__

=head1 NAME

Text::CSV::WidthCheck - Count short and long records in parsed table data

=head1 SYNOPSIS

    use Text::CSV;
    use Text::CSV::WidthCheck;
    my $csv = Text::CSV->new({binary => 1, auto_diag => 2});
    my $header = $csv->getline(*STDIN) or die "Expected a header";
    my $check = Text::CSV::WidthCheck->new(
        width => scalar(@$header), start => 2, limit => 5
    );
    while (my $row = $csv->getline(*STDIN)) {
        next unless $check->check($row);
        # Route the valid record to the next import step.
    }
    my $report = $check->report;
    printf "%d short, %d long\n", $report->{short}, $report->{long};

=head1 DESCRIPTION

A streaming shape check for parsed rows. It keeps counts and a bounded
sample of positions without retaining cell values. Parsing errors, field
types and column order belong to separate checks. Use a CSV parser to
handle quoted separators, escaped quotes and embedded newlines.

=head1 METHODS

=head2 new(width => N, start => 1, limit => 10)

Width is required. Start is the first logical record number. Both must be
positive integers. Set limit to zero to collect counts only.

=head2 check($arrayref)

Returns 1 when the number of cells matches and 0 otherwise. An empty
string or an undefined cell still occupies a column. Embedded newlines
do not advance the record number. A non-array argument raises an exception.

=head2 report

Returns a snapshot with width, ok, short, long and errors. Each sampled
error has row, actual and kind. Later calls continue the same counts.

=head2 scan($reader)

Invoke a zero-argument reader until it returns undef. The reader must
return an array reference, including for an empty record. The method returns
a report. Configure the parser to throw on malformed data so a parse error
cannot masquerade as end of input. Reader exceptions propagate.

=head2 histogram

Enable with C<histogram_limit> in new. The snapshot has a C<widths> hash
and an C<other> count. The first N distinct widths get their own counters.
The remaining observations of untracked widths contribute to other.
This is a first-seen sample, not a ranking of the most common widths.

=head2 on_error constructor option

An optional callback receives the record number, actual field count and
the string short or long. The callback runs after counting each mismatch
even when the saved sample is full. It receives no field values.

=head1 COMMAND LINE

    csv-width-check --limit 3 < orders.csv
    csv-width-check --tab --width 4 < rows.tsv

The default uses the first record as the header. Supplying a width checks
every record. Exit status 0 indicates consistent width, 1 indicates a
completed scan with mismatches and 2 indicates bad options or a parse
failure. The JSON report contains a histogram of up to 16 distinct widths.
Never use the shape check alone to certify business data. A valid width
does not guarantee a valid timestamp, amount or identifier.

=head1 EXAMPLE

For a L<chess tournament|https://boardgammon.com/chess/> export with
event, round, board and result, expect four fields. A blank result with
a trailing delimiter is still four fields. Omitting that delimiter
produces a short record. Validate the result separately.

=head1 LICENSE

MIT. See LICENSE in the distribution.

=cut
