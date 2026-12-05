package AOC::2026::05::Solve;

use strict;
use warnings;

require Exporter;

use AOC::Math qw(sum);

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

sub process {
	my ($lines) = @_;

	my @ins = $lines->[0] =~ /\[([^\]]+)\]/g;

	my @infs;
	for my $in (@ins) {
		if (my ($app) = $in =~ /^(\d+)$/) {
			push @infs, sub {
				my ($v) = @_;

				if ($v == 0) {
					#return $app;
				}

				return "$v$app" + 0;
			};

		} elsif (my ($mul) = $in =~ /^\*(\d+)$/) {
			push @infs, sub {
				my ($v) = @_;
				return $v * $mul;
			};

		} elsif (my ($div) = $in =~ /^\/(\d+)$/) {
			push @infs, sub {
				my ($v) = @_;
				return int($v / $div);
			};

		} elsif (my ($from, $to) = $in =~ /^(\d+)->(\d+)$/) {
			push @infs, sub {
				my ($v) = @_;
				(my $new = $v) =~ s/$from/$to/g;
				return $new + 0;
			};

		} elsif ($in =~ /^oct$/) {
			push @infs, sub {
				my ($v) = @_;
				return sprintf('%o', $v) + 0;
			};

		} elsif ($in =~ /^bksp$/) {
			push @infs, sub {
				my ($v) = @_;
				chop $v;
				return $v || 0;
			};

		} else {
			die "unknown instruction: $in\n";
		}
	}

	return \@infs;
}

sub partOne {
	my ($lines) = @_;

	my $instructions = process($lines);

	my %seen;
	my @explore = ([0, 0]);

	while (scalar @explore) {
		my ($count, $total) = @{shift @explore};
		my $key = "$count;$total";
		next if (exists $seen{$key});
		$seen{$key} = undef;

		if (++$count > 3) {
			next;
		}

		for my $ins (@$instructions) {
			push @explore, [$count, $ins->($total)];
		}
	}

	my %uniq = map { (split /;/)[1] => undef } keys %seen;
	return sum(keys %uniq);
}

sub partTwo {
	my ($lines) = @_;

	my $instructions = process($lines);

	my %seen;
	my @explore = (0);

	while (scalar @explore) {
		my $total = shift @explore;
		next if (exists $seen{$total});
		$seen{$total} = undef;

		for my $ins (@$instructions) {
			my $next = $ins->($total);

			if (length($next) <= 4) {
				push @explore, $next;
			}
		}
	}

	return sum(keys %seen);
}

1;
