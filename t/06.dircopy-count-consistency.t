use strict;
use warnings;

use Test::More;
use File::Temp;
use File::Spec;
use Path::Tiny;

use File::Copy::Recursive qw(dircopy);

# Regression test for https://github.com/drmuey/p5-File-Copy-Recursive/issues/30
# dircopy() returned different counts on different systems because the
# top-level directory counting relied on a fragile string comparison
# ($end eq $baseend) that could fail when path representations differed.

umask 022;

note "dircopy() counts are consistent regardless of trailing slash in target";
{
    my $tmpd = File::Temp->newdir;

    # Create a simple source tree: dir with 2 files and 1 subdir containing 1 file
    mkdir "$tmpd/src" or die "mkdir: $!";
    path("$tmpd/src/file1")->spew("a");
    path("$tmpd/src/file2")->spew("b");
    mkdir "$tmpd/src/sub" or die "mkdir: $!";
    path("$tmpd/src/sub/file3")->spew("c");

    # Copy without trailing slash on target
    my @rv1 = dircopy( "$tmpd/src", "$tmpd/dst1" );

    # Copy with trailing slash on target
    my @rv2 = dircopy( "$tmpd/src", "$tmpd/dst2/" );

    is_deeply( \@rv1, \@rv2, "dircopy() returns same counts with and without trailing slash on target" );

    # Verify the actual counts:
    # top-level dir (1 dir, 1 filen) + sub dir (1 dir, 1 filen) + 3 files = 5 filen, 2 dirn
    is( $rv1[0], 5, "filen count: 3 files + 2 dirs (including top-level)" );
    is( $rv1[1], 2, "dirn count: top-level dir + 1 subdir" );
    is( $rv1[2], 0, "level returns to 0" );
}

note "dircopy() counts top-level directory consistently when target exists";
{
    my $tmpd = File::Temp->newdir;

    mkdir "$tmpd/src" or die "mkdir: $!";
    path("$tmpd/src/file1")->spew("a");

    # Target does not exist
    my @rv1 = dircopy( "$tmpd/src", "$tmpd/new" );

    # Target exists
    mkdir "$tmpd/existing" or die "mkdir: $!";
    my @rv2 = dircopy( "$tmpd/src", "$tmpd/existing" );

    is_deeply( \@rv1, \@rv2, "dircopy() returns same counts whether target exists or not" );
    is( $rv1[0], 2, "filen count: 1 file + 1 dir (top-level)" );
    is( $rv1[1], 1, "dirn count: top-level dir" );
}

done_testing;
