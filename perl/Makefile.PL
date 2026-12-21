use strict;
use warnings;
use ExtUtils::MakeMaker;
WriteMakefile(
  NAME => 'Text::CSV::WidthCheck',
  VERSION_FROM => 'lib/Text/CSV/WidthCheck.pm',
  ABSTRACT_FROM => 'lib/Text/CSV/WidthCheck.pm',
  AUTHOR => 'Peyman GhaderKourehpaz',
  LICENSE => 'mit',
  MIN_PERL_VERSION => '5.010',
  EXE_FILES => ['bin/csv-width-check'],
  PREREQ_PM => { 'Text::CSV' => 1.00, 'JSON::PP' => 0, 'Getopt::Long' => 0 },
  TEST_REQUIRES => { 'Test::More' => 0 },
  META_MERGE => { 'meta-spec' => { version => 2 },
    resources => { repository => { type => 'git',url => 'https://github.com/poyeshsoftware/tabular-workbench.git',web => 'https://github.com/poyeshsoftware/tabular-workbench/tree/main/perl' } } }
);
