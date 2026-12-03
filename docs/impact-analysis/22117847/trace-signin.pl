#!/usr/bin/env perl
# trace-signin.pl - static reverse call graph for the password sign-in path.
#
# Parses every Catalyst controller under perllib/FixMyStreet/App/Controller
# with PPI (no code is executed), resolves $c->forward / $c->detach targets to
# Catalyst private action paths, and walks the graph backwards from the
# starting impact set (auth/sign_in, auth/authenticate) to show which actions
# depend on it, level by level. Comments and POD are ignored because PPI
# tokenises them separately, so commented-out calls are not counted.
#
# Usage (from the repository root):
#   perl docs/impact-analysis/22117847/trace-signin.pl [max_level]

use strict;
use warnings;
use File::Find;
use PPI;

my $max_level = shift // 3;
my @seeds     = ('auth/sign_in', 'auth/authenticate');
my $root      = 'perllib/FixMyStreet/App/Controller';

my (%edges_in, %sub_loc, %entry, $files);

find({ no_chdir => 1, wanted => sub {
    return unless /\.pm$/;
    my $path = $File::Find::name;
    $files++;
    my $doc = PPI::Document->new($path) or return;
    my ($pkg) = map { $_->namespace } @{ $doc->find('PPI::Statement::Package') || [] };
    return unless $pkg && $pkg =~ /^FixMyStreet::App::Controller::(.+)$/;
    my $ns = lc join '/', split /::/, $1;

    for my $sub (@{ $doc->find('PPI::Statement::Sub') || [] }) {
        next unless $sub->name;
        my $action = "$ns/" . $sub->name;
        $sub_loc{$action} = sprintf '%s:%d', $path, $sub->line_number;
        # Public URL entry points carry :Path / :Local / :Chained attributes
        my $attrs = join ' ', map { $_->content } @{ $sub->find('PPI::Token::Attribute') || [] };
        $entry{$action} = $attrs if $attrs =~ /\b(Path|Local|Chained|Global)\b/;

        for my $word (@{ $sub->find('PPI::Token::Word') || [] }) {
            next unless $word->content =~ /^(forward|detach|go|visit)$/;
            my $op = $word->previous_sibling or next;
            next unless $op->isa('PPI::Token::Operator') && $op->content eq '->';
            my $list = $word->snext_sibling or next;
            next unless $list->isa('PPI::Structure::List');
            my $q = $list->find_first('PPI::Token::Quote') or next;
            my $target = $q->string;
            $target = $target =~ m{^/} ? substr($target, 1) : "$ns/$target";
            push @{ $edges_in{$target} }, {
                from => $action, how => $word->content,
                at   => sprintf('%s:%d', $path, $word->line_number),
            };
        }
    }
}}, $root);

printf "PPI %s parsed %d controller files under %s\n", $PPI::VERSION, $files, $root;
printf "Starting impact set: %s\n\n", join ', ', @seeds;

my %level = map { $_ => 0 } @seeds;
my @frontier = @seeds;
for my $lvl (1 .. $max_level) {
    my @next;
    for my $target (@frontier) {
        for my $e (sort { $a->{at} cmp $b->{at} } @{ $edges_in{$target} || [] }) {
            next if exists $level{ $e->{from} };
            $level{ $e->{from} } = $lvl;
            push @next, $e->{from};
            printf "L%d  %-34s --%-7s--> %-22s %s%s\n", $lvl, $e->{from}, $e->{how},
                $target, $e->{at}, $entry{ $e->{from} } ? "  [entry $entry{$e->{from}}]" : '';
        }
    }
    last unless @next;
    @frontier = @next;
}

print "\nSeed definitions:\n";
printf "    %-22s %s\n", $_, $sub_loc{$_} // '?' for @seeds;
