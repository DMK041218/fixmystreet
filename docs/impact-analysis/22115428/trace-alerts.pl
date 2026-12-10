#!/usr/bin/env perl
# trace-alerts.pl - WIF3005 impact analysis, Heng Wen Yang (22115428)
#
# Static analysis with PPI (it parses Perl, it does not run it).
# Reports where the alert-related subs/relationships are DEFINED and where they
# are CALLED, in the files that the CR "show and unsubscribe email alerts on
# /my" could ripple into. Comments and POD are pruned before searching, so
# only real code is reported.
#
# Run from the repo root:
#     perl docs/impact-analysis/22115428/trace-alerts.pl
# (needs PPI: cpanm PPI)

use strict;
use warnings;
use PPI;

my @files = @ARGV ? @ARGV : qw(
    perllib/FixMyStreet/App/Controller/My.pm
    perllib/FixMyStreet/App/Controller/Alert.pm
    perllib/FixMyStreet/App/Controller/Tokens.pm
    perllib/FixMyStreet/App/Controller/Admin/Users.pm
    perllib/FixMyStreet/App/Controller/Report/Update.pm
    perllib/FixMyStreet/App/Controller/Auth.pm
    perllib/FixMyStreet/DB/Result/Alert.pm
    perllib/FixMyStreet/DB/Result/User.pm
    perllib/FixMyStreet/Script/Alerts.pm
    perllib/FixMyStreet/Script/Inactive.pm
);

# Method names we care about (called as ->name)
my %methods = map { $_ => 1 } qw(disable confirm alerts);
# Column/data name we care about (bareword hash key, method or inside a string)
my $column = 'whendisabled';
# Catalyst forward/detach targets we care about
my $forward_re = qr{^/?(alert/confirm|my/|auth/(get|check)_csrf_token|confirm$|get_problems|get_updates|setup_page_data|update_alerts|user_alert_details)};

my (@defs, @calls, @data, @actions);

for my $file (@files) {
    my $doc = PPI::Document->new($file) or do { warn "cannot parse $file\n"; next };
    $doc->index_locations;
    $doc->prune('PPI::Token::Comment');
    $doc->prune('PPI::Token::Pod');
    (my $short = $file) =~ s{^perllib/FixMyStreet/}{};

    # 1. Definitions: named subs
    for my $sub (@{ $doc->find('PPI::Statement::Sub') || [] }) {
        next if $sub->isa("PPI::Statement::Scheduled");   # BEGIN/END blocks
        my $name = $sub->name or next;
        if ($methods{$name}) {
            push @defs, [ "$short:" . $sub->line_number, "sub $name" ];
        }
        # Catalyst actions in My.pm (any sub with attributes : Path / Local / Private)
        if ($file =~ m{Controller/My\.pm$}) {
            my @attrs = map { $_->content } grep { $_->isa('PPI::Token::Attribute') } $sub->children;
            push @actions, [ "$short:" . $sub->line_number, $name, join(' ', @attrs) || '(plain sub)' ];
        }
    }

    # 2. Definitions: DBIx::Class relationships, e.g. __PACKAGE__->has_many("alerts", ...)
    for my $w (@{ $doc->find(sub { $_[1]->isa('PPI::Token::Word') && $_[1]->content =~ /^(has_many|belongs_to|might_have)$/ }) || [] }) {
        my $list = $w->snext_sibling or next;
        next unless $list->isa('PPI::Structure::List');
        my $first = $list->find_first('PPI::Token::Quote') or next;
        my $rel = $first->string;
        next unless $rel =~ /^(alerts|alert_type|user)$/;
        push @defs, [ "$short:" . $first->line_number, $w->content . " '$rel' (relationship)" ];
    }

    # 3. Calls: ->disable / ->confirm / ->alerts
    for my $op (@{ $doc->find(sub { $_[1]->isa('PPI::Token::Operator') && $_[1]->content eq '->' }) || [] }) {
        my $m = $op->snext_sibling or next;
        next unless $m->isa('PPI::Token::Word') && $methods{ $m->content };
        my $recv = $op->sprevious_sibling;
        push @calls, [ "$short:" . $m->line_number, enclosing_sub($m),
                       ($recv ? $recv->content : '?') . '->' . $m->content ];
    }

    # 4. Calls: $c->forward / detach to an alert, csrf or My.pm action
    for my $w (@{ $doc->find(sub { $_[1]->isa('PPI::Token::Word') && $_[1]->content =~ /^(forward|detach)$/ }) || [] }) {
        my $list = $w->snext_sibling or next;
        next unless $list->isa('PPI::Structure::List');
        my $q = $list->find_first('PPI::Token::Quote') or next;
        next unless $q->string =~ $forward_re;
        push @calls, [ "$short:" . $w->line_number, enclosing_sub($w), $w->content . "('" . $q->string . "')" ];
    }

    # 5. Data dependency on the whendisabled column (code, hash keys and SQL strings)
    for my $t (@{ $doc->find(sub { ($_[1]->isa('PPI::Token::Word') || $_[1]->isa('PPI::Token::Quote')) && $_[1]->content =~ /\b$column\b/ }) || [] }) {
        my $kind = $t->isa('PPI::Token::Quote') ? ($t->content =~ /\bselect\b|\bwhere\b|\band\b/i ? 'raw SQL string' : 'string') : 'bareword/method';
        # a multi-line SQL string starts earlier than the match, so count newlines
        my $line = $t->line_number;
        $line += () = substr($t->content, 0, $-[0]) =~ /\n/g if $t->content =~ /\b$column\b/;
        push @data, [ "$short:$line", enclosing_sub($t), $kind ];
    }
}

sub by_loc {
    my ($fa, $la) = $a->[0] =~ /(.*):(\d+)$/;
    my ($fb, $lb) = $b->[0] =~ /(.*):(\d+)$/;
    return $fa cmp $fb || $la <=> $lb;
}

sub enclosing_sub {
    my $el = shift;
    while ($el = $el->parent) {
        return 'sub ' . ($el->name || '(anon)') if $el->isa('PPI::Statement::Sub');
    }
    return '(file scope)';
}

sub table {
    my ($title, $head, $rows) = @_;
    print "\n", '=' x 78, "\n $title (" . scalar(@$rows) . ")\n", '=' x 78, "\n";
    my @w = map { length } @$head;
    for my $r (@$rows) { $w[$_] = length $r->[$_] > $w[$_] ? length $r->[$_] : $w[$_] for 0..$#$r }
    my $fmt = join('  ', map { "%-${_}s" } @w) . "\n";
    printf $fmt, @$head;
    printf $fmt, map { '-' x $_ } @w;
    printf $fmt, @$_ for @$rows;
}

print "PPI $PPI::VERSION - alert trace over ", scalar(@files), " files (comments + POD pruned)\n";
table('DEFINITIONS of disable / confirm / alerts', [qw(location definition)], \@defs);
table('CATALYST ACTIONS in Controller/My.pm', [qw(location sub attributes)], \@actions);
table('CALLS (->method and forward/detach)', [qw(location in call)], [ sort { by_loc() } @calls ]);
table("DATA uses of '$column'", [qw(location in kind)], \@data);
