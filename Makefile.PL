use strict;
use warnings;
use ExtUtils::MakeMaker;

my %test_requires = (
    'Test::More'       => '0.88',
    'Test::Deep'       => 0,
    'Test::File'       => 0,
    'File::Temp'       => 0,
    'Test::Warnings'   => 0,
    'Path::Tiny'       => 0,
    'Test::Fatal'      => 0,
);

my %prereq_pm = (
    'File::Copy' => 0,
    'File::Spec' => 0,
    'File::Glob' => 0,
    'Cwd'        => 0,
);

my %write_makefile_args = (
    NAME          => 'File::Copy::Recursive',
    VERSION_FROM  => 'lib/File/Copy/Recursive.pm',
    ABSTRACT_FROM => 'lib/File/Copy/Recursive.pm',
    AUTHOR        => 'Daniel Muey <http://drmuey.com/cpan_contact.pl>',
    LICENSE       => 'perl_5',
    PREREQ_PM     => \%prereq_pm,
    TEST_REQUIRES => \%test_requires,
    CONFIGURE_REQUIRES => {
        'ExtUtils::MakeMaker' => '6.64',
    },
    META_ADD => {
        'meta-spec'    => { version => 2 },
        dynamic_config => 0,
        resources      => {
            repository => {
                url  => 'https://github.com/drmuey/p5-File-Copy-Recursive.git',
                web  => 'https://github.com/drmuey/p5-File-Copy-Recursive',
                type => 'git',
            },
            bugtracker => {
                web    => 'https://github.com/drmuey/p5-File-Copy-Recursive/issues',
            },
        },
    },
);

# Fallback for older ExtUtils::MakeMaker that doesn't understand TEST_REQUIRES
unless (eval { ExtUtils::MakeMaker->VERSION('6.64') }) {
    $write_makefile_args{PREREQ_PM} = {
        %prereq_pm,
        %test_requires,
    };
    delete $write_makefile_args{TEST_REQUIRES};
}

WriteMakefile(%write_makefile_args);
