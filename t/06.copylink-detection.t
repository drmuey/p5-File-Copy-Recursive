use strict;
use warnings;

use Test::More tests => 3;
use File::Temp;
use File::Spec;

use File::Copy::Recursive;

# $CopyLink should reflect whether symlinks actually work at runtime,
# not just whether Perl's symlink() built-in compiles.
# See: https://github.com/drmuey/p5-File-Copy-Recursive/issues/36

my $tmpd = File::Temp->newdir();
my $target = File::Spec->catfile( $tmpd, "real_file" );
my $link   = File::Spec->catfile( $tmpd, "test_link" );

# Create a real file to symlink to
open my $fh, ">", $target or die "Cannot create temp file: $!";
print {$fh} "test\n";
close $fh;

my $can_symlink = eval { symlink( $target, $link ) };

if ($can_symlink) {
    ok( $File::Copy::Recursive::CopyLink, "CopyLink is true when symlinks actually work" );
    ok( -l $link, "sanity: symlink was actually created" );
}
else {
    ok( !$File::Copy::Recursive::CopyLink, "CopyLink is false when symlinks do not actually work" );
    ok( 1, "skipped symlink sanity (symlinks not supported)" );
}

# Verify CopyLink was determined by a runtime filesystem test, not just eval { symlink '', '' }
# On systems where symlink() compiles but doesn't work (e.g., unprivileged Windows),
# CopyLink must be false.
my $symlink_compiles = eval { local $SIG{'__DIE__'}; symlink '', ''; 1 } || 0;
if ( $symlink_compiles && !$can_symlink ) {
    ok( !$File::Copy::Recursive::CopyLink,
        "CopyLink is false even though symlink() compiles (runtime check works)" );
}
else {
    is( $File::Copy::Recursive::CopyLink, $can_symlink ? 1 : 0,
        "CopyLink matches actual symlink capability" );
}
