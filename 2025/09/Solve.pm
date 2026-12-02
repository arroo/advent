package AOC::2025::09::Solve;


use warnings;
use strict;

require Exporter;

our @ISA = qw(Exporter);
our @EXPORT_OK = qw(partOne partTwo);

use AOC::Base qw(:all);
use AOC::Math qw(:all);
use AOC::Utils qw(:all);

use AOC::Image::Canvas;

use Data::Dumper;
$Data::Dumper::Sortkeys = 1;

sub parseInput {
	my ($lines) = @_;

	my %grid = map {$_=>undef} @$lines;

	return \%grid;
}

sub dist {
	my ($from, $to) = @_;

	return euclideanDistance([split /,/, $from], [split /,/, $to]);
}

sub partOne {
	my ($lines) = @_;

	my $grid = parseInput($lines);
	my %distances;
	for my $src (@$lines) {
		for my $dst (@$lines) {
			next if ($src eq $dst);
			next if (defined $distances{"$dst:$src"});

			$distances{"$src:$dst"} = dist($src, $dst);
		}
	}

	print Dumper(\%distances);

	my $pair = (reverse sort {$distances{$a}<=>$distances{$b}} keys %distances)[0];

	my ($from, $to) = split /:/, $pair;
	my ($x1, $y1) = split /,/, $from;
	my ($x2, $y2) = split /,/, $to;

	my $length = abs($x1-$x2)+1;
	my $width = abs($y1-$y2)+1;
	my $area = $length * $width;

	print "$length x $width = $area\n";

	return $area;
}

sub corners {
	my ($one, $two) = @_;

	my ($x1, $y1) = @$one;
	my ($x2, $y2) = @$two;

	my $loX = min($x1, $x2);
	my $hiX = max($x1, $x2);

	my $loY = min($y1, $y2);
	my $hiY = max($y1, $y2);

	return (
		[$loX, $loY],
		[$hiX, $loY],
		[$loX, $hiY],
		[$hiX, $hiY],
	);
}

sub lineSegmentInsideBox1 {
	my ($box, $segment) = @_;

	my ($b1, $b2) = @$box;
	my ($bx1, $by1) = @$b1;
	my ($bx2, $by2) = @$b2;

	my $loX = min($bx1, $bx2);
	my $hiX = max($bx1, $bx2);
	my $loY = min($by1, $by2);
	my $hiY = max($by1, $by2);

	my ($p1, $p2) = @$segment;
	my ($px1, $py1) = @$p1;
	my ($px2, $py2) = @$p2;

	# first check if either point is entirely contained within the bounding box
	for my $pt (@$segment) {
		my ($x, $y) = @$pt;
		if ($loX < $x and $x < $hiX and $loY < $y and $y < $hiY) {
			print "box: ($bx1,$by1)-($bx2,$by2) contains $pt\n";
			return 1;
		}
	}

	my ($topLeft, $topRight, $botLeft, $botRight) = corners(@$box);
	my ($lft, $top) = @$topLeft;
	my ($rit, $bot) = @$botRight;

	# check if entirely outside box
	if (0
		or $py1 < $top and $py2 < $top # above
		or $py1 > $bot and $py2 > $bot # below
		or $px1 < $lft and $px2 < $lft # left
		or $px1 > $rit and $px2 > $rit # right
	) {
		print "box: ($bx1,$by1)-($bx2,$by2) does not contain ($px1,$py1)-($px2,$py2)\n";

		return 0;
	}

	# check if segment on box side
	if (0
		or $py1 == $py2 and ($py1 == $top or $py1 == $bot)
		or $px1 == $px2 and ($px1 == $lft or $px1 == $rit)
	) {
		print "box: ($bx1,$by1)-($bx2,$by2) does not line with entire ($px1,$py1)-($px2,$py2)\n";

		return 0;
	}

	# segment intersects box
	#print "box: ($bx1,$by1)-($bx2,$by2) TEST ($px1,$py1)-($px2,$py2)\n";
	my $plox = min($px1, $px2);
	my $phix = max($px1, $px2);
	my $ploy = min($py1, $py2);
	my $phiy = max($py1, $py2);

	# at this point, we know that at least 1 point of the line segment is coincident with the box
	# if both are, they are on opposite sides of the box and cut it in half
	# if only 1 is, it is not in the box
	if (0
		or $ploy < $top
		or $phiy > $bot
		or $plox < $lft
		or $phix > $rit
	) {
		return 0;
	}

	return 1;
}

sub lineSegmentInsideBox2 {
	my ($box, $segment) = @_;

	my ($b1, $b2) = @$box;
	my ($bx1, $by1) = @$b1;
	my ($bx2, $by2) = @$b2;

	my $loX = min($bx1, $bx2);
	my $hiX = max($bx1, $bx2);
	my $loY = min($by1, $by2);
	my $hiY = max($by1, $by2);

	my ($p1, $p2) = @$segment;
	my ($px1, $py1) = @$p1;
	my ($px2, $py2) = @$p2;

	# check each within bounding box
	my ($topLeft, $topRight, $botLeft, $botRight) = corners(@$box);
	my ($lft, $top) = @$topLeft;
	my ($rit, $bot) = @$botRight;

	# not in bounding box at all
	unless (1
		and $lft <= $px1 and $px1 <= $rit and $top <= $py1 and $py1 <= $bot
		and $lft <= $px2 and $px2 <= $rit and $top <= $py2 and $py2 <= $bot
	) {
		return 0;
	}

	


	return 1;
}

sub axisAlignedBoundingBox {
	my ($box1, $box2) = @_;

	my ($x1, $y1, $w1, $h1) = @$box1;
	my ($x2, $y2, $w2, $h2) = @$box2;

	return (1
		and $x1 < $x2 + $w2
		and $x1 + $w1 > $x2
		and $y1 < $y2 + $h2
		and $y1 + $h1 > $y2

	);
}

sub lineSegmentInsideBox {
	my ($box, $segment) = @_;

	my ($b1, $b2) = @$box;
	my ($bx1, $by1) = @$b1;
	my ($bx2, $by2) = @$b2;

	my $loX = min($bx1, $bx2);
	my $hiX = max($bx1, $bx2);
	my $loY = min($by1, $by2);
	my $hiY = max($by1, $by2);

	my ($p1, $p2) = @$segment;
	my ($px1, $py1) = @$p1;
	my ($px2, $py2) = @$p2;

	my $loPX = min($px1, $px2);
	my $hiPX = max($px1, $px2);
	my $loPY = min($py1, $py2);
	my $hiPY = max($py1, $py2);

	return axisAlignedBoundingBox(
		[$loX, $loY, $hiX-$loX, $hiY-$loY],
		[$loPX, $loPY, $hiPX-$loPX, $hiPY-$loPY],
	);
}

sub partTwo {
	my ($lines) = @_;

	my $grid = parseInput($lines);
	my %distances;
	for my $src (@$lines) {
		for my $dst (@$lines) {
			next if ($src eq $dst);
			next if (defined $distances{"$dst:$src"});

			$distances{"$src:$dst"} = dist($src, $dst);
		}
	}

	# prep canvas
	my ($maxX, $maxY) = (-1, -1);
	my ($minX, $minY) = (10000000000000000, 10000000000000000);
	for my $line (@$lines) {
		my ($x, $y) = split /,/, $line;
		$maxX = max($maxX, $x);
		$maxY = max($maxY, $y);

		$minX = min($minX, $x);
		$minY = min($minY, $y);
	}

	$maxX++;
	$maxY++;
	$minX--;
	$minY--;


	if (0) {
		my $canvas = AOC::Image::Canvas->new($maxX-$minX+1, $maxY-$minY+1, 255);
		print "writing canvas...\n";
		for my $i (0 .. $#$lines) {
			my $src = $lines->[$i];
			my $dst = $lines->[($i+1)%(scalar @$lines)];

			my ($sx, $sy) = split /,/, $src;
			my ($dx, $dy) = split /,/, $dst;

			# green paths
			if ($sx == $dx) {
				for my $y (min($sy,$dy) .. max($sy,$dy)) {
					$canvas->setPixel($sx-$minX, $y-$minY, 0, 255, 0);
				}
			} else {
				for my $x (min($sx,$dx) .. max($sx,$dx)) {
					$canvas->setPixel($x-$minX, $sy-$minY, 0, 255, 0);
				}
			}

			# red corners
			$canvas->setPixel($sx-$minX, $sy-$minY, 255, 0, 0);
			$canvas->setPixel($dx-$minX, $dy-$minY, 255, 0, 0);
		}

		{
			open (my $fh, '>:raw', 'image.ppm') or die "cannot open: $!\n";
			print $fh $canvas->streamPPM($fh);
			close($fh);
		}
	}

	#print Dumper(\%distances);

	my ($from, $to) = ('', '');
	my @sorted = reverse sort {$distances{$a}<=>$distances{$b}} keys %distances;
PAIR: for (my $i = 0; $i < scalar @sorted; $i++) {
		($from, $to) = split /:/, $sorted[$i];

		my ($x1, $y1) = split /,/, $from;
		my ($x2, $y2) = split /,/, $to;

		my $loX = min($x1, $x2);
		my $hiX = max($x1, $x2);
		my $loY = min($y1, $y2);
		my $hiY = max($y1, $y2);

		for my $j (0 .. $#$lines) {
			my $pt = $lines->[$j];
			next if ($pt eq $from or $pt eq $to);

			my $next = $lines->[($j+1)% (scalar @$lines)];
			next if ($next eq $from or $next eq $to);


			my ($x, $y) = split /,/, $pt;
			if (lineSegmentInsideBox([[$x1, $y1],[$x2,$y2]],[[split /,/, $pt], [split /,/, $next]])) {
				next PAIR;
			}
		}

		last;
	}

	my ($x1, $y1) = split /,/, $from;
	my ($x2, $y2) = split /,/, $to;

	my $length = abs($x1-$x2)+1;
	my $width = abs($y1-$y2)+1;
	my $area = $length * $width;

	# wrong
	# 88136592 (low)
	# 31839552

	print "($from:$to) $length x $width = $area\n";

	return $area;
}

1;
