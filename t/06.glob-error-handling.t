use strict;
use warnings;

use Test::More;
use File::Temp;
use File::Copy::Recursive qw(rcopy_glob rmove_glob);

# Test that rcopy_glob() and rmove_glob() propagate individual failures.
#
# Bug: the $glob closure (Recursive.pm ~line 94) wrapped $do->() results
# in an anonymous array ref before the "or return" check:
#
#   my @call = [ $do->( $path, @args ) ] or return;
#
# Since an array ref (even []) is always truthy, "or return" never fires
# and individual copy/move failures are silently swallowed.

sub _make_tmpdir {
    my $tmpd = File::Temp->newdir();
    mkdir "$tmpd/src" or die "mkdir: $!";
    _touch("$tmpd/src/alpha.txt", "alpha");
    _touch("$tmpd/src/beta.txt",  "beta");
    return $tmpd;
}

sub _touch {
    my ($path, $content) = @_;
    open my $fh, '>', $path or die "open $path: $!";
    print $fh ($content // '');
    close $fh;
}

note "rcopy_glob() returns results for each matched file";
{
    my $tmpd = _make_tmpdir();
    my @results = rcopy_glob("$tmpd/src/*.txt", "$tmpd/dst");
    is(scalar @results, 2, "rcopy_glob returns one entry per matched file");

    # Each entry should be an array ref containing the rcopy return values
    for my $i (0 .. $#results) {
        ok(ref $results[$i] eq 'ARRAY', "result[$i] is an array ref");
        # The inner array ref should contain (files, dirs, depth) or (1, 0, 0)
        ok(ref $results[$i]->[0] ne 'ARRAY',
            "result[$i]->[0] is a value, not another array ref (no double-wrapping)");
    }
}

note "rcopy_glob() returns empty list when a copy fails";
{
    my $tmpd = _make_tmpdir();

    # Make destination a plain file so dircopy/fcopy into it will fail
    _touch("$tmpd/bad_dst", "not a dir");
    chmod 0444, "$tmpd/bad_dst";

    # rcopy_glob should return false/empty when individual rcopy fails
    my @results = rcopy_glob("$tmpd/src/*.txt", "$tmpd/bad_dst");
    is(scalar @results, 0, "rcopy_glob returns empty on copy failure")
        or diag("got " . scalar(@results) . " results instead of 0");

    chmod 0755, "$tmpd/bad_dst";    # cleanup
}

note "rmove_glob() returns empty list when a move fails";
{
    my $tmpd = _make_tmpdir();

    _touch("$tmpd/bad_dst", "not a dir");
    chmod 0444, "$tmpd/bad_dst";

    my @results = rmove_glob("$tmpd/src/*.txt", "$tmpd/bad_dst");
    is(scalar @results, 0, "rmove_glob returns empty on move failure")
        or diag("got " . scalar(@results) . " results instead of 0");

    chmod 0755, "$tmpd/bad_dst";
}

done_testing();
