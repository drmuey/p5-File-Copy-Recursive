#!/usr/bin/perl -T

#
# Test for Github Issue #29
# Taint mode causes "Insecure dependency in chdir" in pathempty/pathrmdir
#

use strict;
use warnings;

use Test::More;

use File::Temp;
use File::Copy::Recursive qw(fcopy rcopy dircopy rmove pathempty pathrmdir);

# Create temp directory and untaint its path
my $tmpd = File::Temp->newdir;
my ($tmpd_ut) = "$tmpd" =~ m{(.*)};
note("Temp Dir: $tmpd_ut");

# Test pathempty under taint mode
{
    my $dir = "$tmpd_ut/empty_test";
    mkdir $dir or die "mkdir $dir: $!";
    open my $fh, '>', "$dir/file.txt" or die $!;
    print $fh "test\n";
    close $fh;

    my $rv = pathempty($dir);
    ok( $rv, "pathempty works under taint mode" );
    ok( -d $dir, "directory still exists after pathempty" );
    ok( !-e "$dir/file.txt", "file was removed by pathempty" );
}

# Test pathrmdir under taint mode
{
    my $dir = "$tmpd_ut/rmdir_test";
    mkdir $dir or die "mkdir $dir: $!";
    open my $fh, '>', "$dir/file.txt" or die $!;
    print $fh "test\n";
    close $fh;

    my $rv = pathrmdir($dir);
    ok( $rv, "pathrmdir works under taint mode" );
    ok( !-d $dir, "directory removed by pathrmdir" );
}

# Test dircopy + rmove under taint mode (reproduces reported issue)
{
    my $src = "$tmpd_ut/src_dir";
    my $dst = "$tmpd_ut/dst_dir";
    mkdir $src or die "mkdir $src: $!";
    open my $fh, '>', "$src/file.txt" or die $!;
    print $fh "hello\n";
    close $fh;

    my $rv = dircopy($src, $dst);
    ok( $rv, "dircopy works under taint mode" );
    ok( -f "$dst/file.txt", "file was copied" );
}

# Test rmove under taint mode (exact reproduction from issue)
{
    my $src = "$tmpd_ut/a";
    my $dst = "$tmpd_ut/c";
    mkdir $src or die "mkdir $src: $!";
    mkdir "$src/b" or die "mkdir $src/b: $!";

    my $rv = rmove($src, $dst);
    ok( $rv, "rmove works under taint mode" );
    ok( -d "$dst/b", "subdirectory was moved" );
    ok( !-d $src, "source was removed" );
}

done_testing;
