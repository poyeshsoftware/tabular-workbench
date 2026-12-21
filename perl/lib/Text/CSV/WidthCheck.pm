package Text::CSV::WidthCheck;
use strict;
use warnings;
use Carp qw(croak);
our $VERSION = '0.01';

sub new {
    my ($class, %args) = @_;
    my $width = delete $args{width};
    my $limit = exists $args{limit} ? delete $args{limit} : 10;
    my $start = exists $args{start} ? delete $args{start} : 1;
    croak 'unknown option' if keys %args;
    for my $n ($width, $start, $limit) {
        croak 'expected integer' unless defined $n && !ref($n) && $n =~ /\A[0-9]+\z/;
    }
    croak 'width and start must be positive' unless $width > 0 && $start > 0;
    return bless { width => $width, limit => $limit, next => $start,
                   ok => 0, short => 0, long => 0, errors => [] }, $class;
}

sub check {
    my ($self, $row) = @_;
    croak 'expected an array reference' unless ref($row) eq 'ARRAY';
    my $number = $self->{next}++;
    my $size = scalar @$row;
    my $kind = $size == $self->{width} ? 'ok' : $size < $self->{width} ? 'short' : 'long';
    ++$self->{$kind};
    return 1 if $kind eq 'ok';
    push @{$self->{errors}}, { row => $number, actual => $size, kind => $kind }
        if @{$self->{errors}} < $self->{limit};
    return 0;
}

sub report {
    my ($self) = @_;
    return { (map { $_ => $self->{$_} } qw(width ok short long)),
             errors => [ map { +{%$_} } @{$self->{errors}} ] };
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

=head1 EXAMPLE

For a L<chess tournament|https://boardgammon.com/chess/> export with
event, round, board and result, expect four fields. A blank result with
a trailing delimiter is still four fields. Omitting that delimiter
produces a short record. Validate the result separately.

=head1 LICENSE

MIT. See LICENSE in the distribution.

=cut
