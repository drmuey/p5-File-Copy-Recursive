use strict;
use warnings;

use Test::More 0.88;
use Test::Warnings 'warnings';
use Test::Deep;
use File::Temp;
use File::Copy::Recursive 'dircopy';

if ( $^O eq 'MSWin32' ) {
    plan skip_all => "test uses chmod which may or may not do what we want here, patches welcome!";
}

my $dir = File::Temp->newdir;
for my $pth (qw(src/ src/top src/top/sub1 src/top/sub2)) {
    mkdir "$dir/$pth";
}

_spew("$dir/src/top/sub1/file1.2", "hello-1.2");
_spew("$dir/src/top/sub2/file2.2", "hello-2.2");
_spew("$dir/src/top/sub2/file2.1", "");
`chmod -w $dir/src/top/sub2`;

SKIP: {
    skip "test read only", 3, if -w "$dir/src/top/sub2";
    my @warnings = warnings { dircopy( "$dir/src", "$dir/dest" ) };
    is( scalar( _children("$dir/src/top/sub2") ), 2, "readonly direct0ry contents are copied" );
    is( scalar( _children("$dir/src/top/sub1") ), 1, "writable directory contents are copied" );
}

`chmod +w $dir/src/top/sub2`;

done_testing;

sub _spew {
    my ( $file, $content ) = @_;
    open my $fh, '>', $file or die "Cannot write $file: $!";
    print $fh $content;
    close $fh;
}

sub _children {
    my ($dir) = @_;
    opendir my $dh, $dir or die "Cannot opendir $dir: $!";
    my @entries = grep { $_ ne '.' && $_ ne '..' } readdir $dh;
    closedir $dh;
    return @entries;
}
