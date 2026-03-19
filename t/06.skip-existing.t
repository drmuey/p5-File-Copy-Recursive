#!/usr/bin/perl

#
# Test for Github Issue #28
# Ability to skip existing files and hook into copy processing
#

use strict;
use warnings;

use Test::More;
use File::Temp;
use Path::Tiny;

use File::Copy::Recursive qw(fcopy rcopy dircopy);

umask 022;    # for consistent testing

note "SkipExisting - fcopy()";
{
    my $tmpd = File::Temp->newdir;
    path("$tmpd/source.txt")->spew("new content");
    path("$tmpd/dest.txt")->spew("old content");

    {
        local $File::Copy::Recursive::SkipExisting = 1;
        my $rv = fcopy( "$tmpd/source.txt", "$tmpd/dest.txt" );
        ok( $rv, "fcopy() returns true when skipping existing file" );
        is( path("$tmpd/dest.txt")->slurp, "old content", "fcopy() did not overwrite existing file when SkipExisting is true" );
    }

    # Without SkipExisting, it should overwrite
    {
        my $rv = fcopy( "$tmpd/source.txt", "$tmpd/dest.txt" );
        ok( $rv, "fcopy() returns true when overwriting" );
        is( path("$tmpd/dest.txt")->slurp, "new content", "fcopy() overwrites when SkipExisting is false (default)" );
    }
}

note "SkipExisting - fcopy() to non-existing target";
{
    my $tmpd = File::Temp->newdir;
    path("$tmpd/source.txt")->spew("content");

    local $File::Copy::Recursive::SkipExisting = 1;
    my $rv = fcopy( "$tmpd/source.txt", "$tmpd/new.txt" );
    ok( $rv, "fcopy() returns true for new file with SkipExisting" );
    is( path("$tmpd/new.txt")->slurp, "content", "fcopy() copies new file even with SkipExisting" );
}

note "SkipExisting - fcopy() target is a directory";
{
    my $tmpd = File::Temp->newdir;
    mkdir "$tmpd/destdir";
    path("$tmpd/source.txt")->spew("new content");
    path("$tmpd/destdir/source.txt")->spew("old content");

    local $File::Copy::Recursive::SkipExisting = 1;
    my $rv = fcopy( "$tmpd/source.txt", "$tmpd/destdir" );
    ok( $rv, "fcopy() returns true when skipping existing file in dir" );
    is( path("$tmpd/destdir/source.txt")->slurp, "old content", "fcopy() did not overwrite existing file in dir when SkipExisting is true" );
}

note "SkipExisting - dircopy()";
{
    my $tmpd = File::Temp->newdir;

    # Create source tree
    mkdir "$tmpd/src";
    mkdir "$tmpd/src/sub";
    path("$tmpd/src/a.txt")->spew("new a");
    path("$tmpd/src/b.txt")->spew("new b");
    path("$tmpd/src/sub/c.txt")->spew("new c");

    # Create dest with some existing files
    mkdir "$tmpd/dst";
    mkdir "$tmpd/dst/sub";
    path("$tmpd/dst/a.txt")->spew("old a");
    path("$tmpd/dst/sub/c.txt")->spew("old c");

    {
        local $File::Copy::Recursive::SkipExisting = 1;
        my $rv = dircopy( "$tmpd/src", "$tmpd/dst" );
        ok( $rv, "dircopy() returns true with SkipExisting" );
        is( path("$tmpd/dst/a.txt")->slurp, "old a", "dircopy() skipped existing file a.txt" );
        is( path("$tmpd/dst/b.txt")->slurp, "new b", "dircopy() copied new file b.txt" );
        is( path("$tmpd/dst/sub/c.txt")->slurp, "old c", "dircopy() skipped existing file sub/c.txt" );
    }
}

note "SkipExisting - rcopy()";
{
    my $tmpd = File::Temp->newdir;
    path("$tmpd/source.txt")->spew("new content");
    path("$tmpd/dest.txt")->spew("old content");

    local $File::Copy::Recursive::SkipExisting = 1;
    my $rv = rcopy( "$tmpd/source.txt", "$tmpd/dest.txt" );
    ok( $rv, "rcopy() returns true when skipping existing file" );
    is( path("$tmpd/dest.txt")->slurp, "old content", "rcopy() skipped existing file" );
}

note "CopyHandler callback";
{
    my $tmpd = File::Temp->newdir;

    mkdir "$tmpd/src";
    mkdir "$tmpd/src/sub";
    path("$tmpd/src/a.txt")->spew("aaa");
    path("$tmpd/src/sub/b.txt")->spew("bbb");

    my @processed;
    {
        local $File::Copy::Recursive::CopyHandler = sub {
            my ($info) = @_;
            push @processed, $info;
        };
        dircopy( "$tmpd/src", "$tmpd/dst" );
    }

    ok( scalar @processed > 0, "CopyHandler was called" );

    # Check that we got info about each item
    my @sources = map { $_->{src} } @processed;
    ok( ( grep { /a\.txt$/ } @sources ), "CopyHandler received a.txt" );
    ok( ( grep { /b\.txt$/ } @sources ), "CopyHandler received b.txt" );

    # Check info structure
    for my $info (@processed) {
        ok( exists $info->{src},  "CopyHandler info has 'src' key" );
        ok( exists $info->{dst},  "CopyHandler info has 'dst' key" );
        ok( exists $info->{type}, "CopyHandler info has 'type' key" );
        like( $info->{type}, qr/^(file|dir|symlink)$/, "CopyHandler type is valid" );
    }
}

note "CopyHandler callback with fcopy";
{
    my $tmpd = File::Temp->newdir;
    path("$tmpd/source.txt")->spew("content");

    my @processed;
    {
        local $File::Copy::Recursive::CopyHandler = sub {
            my ($info) = @_;
            push @processed, $info;
        };
        fcopy( "$tmpd/source.txt", "$tmpd/dest.txt" );
    }

    is( scalar @processed, 1, "CopyHandler called once for fcopy" );
    is( $processed[0]->{type}, "file", "CopyHandler type is 'file' for fcopy" );
    like( $processed[0]->{src}, qr/source\.txt$/, "CopyHandler src is correct for fcopy" );
    like( $processed[0]->{dst}, qr/dest\.txt$/, "CopyHandler dst is correct for fcopy" );
}

note "SkipExisting default is false";
{
    ok( !$File::Copy::Recursive::SkipExisting, "SkipExisting default is false" );
}

note "CopyHandler default is empty";
{
    ok( !$File::Copy::Recursive::CopyHandler, "CopyHandler default is false/undef" );
}

done_testing;
