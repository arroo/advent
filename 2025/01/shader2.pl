#!/usr/bin/perl
use strict;
use warnings;
use POSIX qw(fmod);
use Math::Trig qw(pi tanh);

###############
# vec2 object #
###############
package vec2;
sub new {
    my ($class, $x, $y) = @_;
    bless { x => $x // 0.0, y => $y // 0.0 }, $class;
}
sub yx {
    my ($a) = @_;
    return vec2->new($a->{y}, $a->{x});
}
sub xyyx {
    my ($a) = @_;
    return vec4->new($a->{x}, $a->{y}, $a->{y}, $a->{x});
}

###############
# vec4 object #
###############
package vec4;
sub new {
    my ($class, $x, $y, $z, $w) = @_;
    bless { x => $x // 0.0, y => $y // 0.0, z => $z // 0.0, w => $w // 0.0 }, $class;
}

############################
# Vector operation helpers #
############################
package main;

sub v2_add_s  { vec2->new($_[0]->{x}+$_[1], $_[0]->{y}+$_[1]) }
sub v2_mul_s  { vec2->new($_[0]->{x}*$_[1], $_[0]->{y}*$_[1]) }
sub v2_mul_v  { vec2->new($_[0]->{x}*$_[1]->{x}, $_[0]->{y}*$_[1]->{y}) }
sub v2_add_v  { vec2->new($_[0]->{x}+$_[1]->{x}, $_[0]->{y}+$_[1]->{y}) }
sub v2_sub_v  { vec2->new($_[0]->{x}-$_[1]->{x}, $_[0]->{y}-$_[1]->{y}) }
sub v2_div_s  { vec2->new($_[0]->{x}/$_[1], $_[0]->{y}/$_[1]) }
sub v2_abs    { vec2->new(abs($_[0]->{x}), abs($_[0]->{y})) }
sub v2_dot    { $_[0]->{x}*$_[1]->{x} + $_[0]->{y}*$_[1]->{y} }
sub v2_cos    { vec2->new(cos($_[0]->{x}), cos($_[0]->{y})) }


# vec4 ops
sub v4_add_s  { vec4->new($_[0]->{x}+$_[1], $_[0]->{y}+$_[1], $_[0]->{z}+$_[1], $_[0]->{w}+$_[1]) }
sub v4_mul_s  { vec4->new($_[0]->{x}*$_[1], $_[0]->{y}*$_[1], $_[0]->{z}*$_[1], $_[0]->{w}*$_[1]) }
sub v4_add_v  { vec4->new($_[0]->{x}+$_[1]->{x}, $_[0]->{y}+$_[1]->{y}, $_[0]->{z}+$_[1]->{z}, $_[0]->{w}+$_[1]->{w}) }
sub v4_sub_s  { vec4->new($_[1]-$_[0]->{x}, $_[1]-$_[0]->{y}, $_[1]-$_[0]->{z}, $_[1]-$_[0]->{w}) }
sub v4_div_v  {
	return vec4->new(
		$_[1]->{x} == 0 ? 255 : $_[0]->{x}/$_[1]->{x},
		$_[1]->{y} == 0 ? 255 : $_[0]->{y}/$_[1]->{y},
		$_[1]->{z} == 0 ? 255 : $_[0]->{z}/$_[1]->{z},
		$_[1]->{w} == 0 ? 255 : $_[0]->{w}/$_[1]->{w}
	);
}

sub v4_sin { vec4->new(sin($_[0]->{x}), sin($_[0]->{y}), sin($_[0]->{z}), sin($_[0]->{w})) }
sub v4_exp { vec4->new(exp($_[0]->{x}), exp($_[0]->{y}), exp($_[0]->{z}), exp($_[0]->{w})) }
sub v4_tanh { vec4->new(tanh($_[0]->{x}), tanh($_[0]->{y}), tanh($_[0]->{z}), tanh($_[0]->{w})) }


#################
# Main program  #
#################
for my $i (0 .. 239) {

    my $path = sprintf("output-%03d.ppm", $i);
    open my $f, ">", $path or die $!;

    my $w = 16 * 60;
    my $h = 9 * 60;

    print $f "P6\n$w $h\n255\n";

    my $r = vec2->new($w, $h);
    my $t = ($i / 240) * 2 * pi;

    for my $y (0 .. $h-1) {
        for my $x (0 .. $w-1) {

            my $o = vec4->new(0,0,0,0);
            my $FC = vec2->new($x, $y);

            #### port of the tweet code ####

            my $p = v2_div_s(
                        v2_sub_v(
                            v2_mul_s($FC, 2.0),
                            $r
                        ),
                        $r->{y}
                    );

            my $l = vec2->new(0,0);
            my $i_v = vec2->new($l->{x}, $l->{y});

            my $tmp = v2_abs($p);
            my $d = 0.7 - v2_dot($p, $p);
            $d *= 4.0;
            $i_v = v2_mul_v($p, v2_add_s($l, $d));

            while ((++$i_v->{y}) < 8.0) {
                my $t1 = $i_v->{y};
                my $v = $i_v;

                my $xyyx = $v->xyyx();
                my $sin4 = v4_sin($xyyx);
                my $term = v4_mul_s(v4_add_s($sin4, 1.0),
                                     abs($v->{x} - $v->{y}));

                $o = v4_add_v($o, $term);

                my $vx = vec2->new($v->{x}, $v->{y});
                my $vyx = $vx->yx();

                my $add = v2_div_s(
                            v2_add_v(
                                v2_cos(
                                   v2_add_s(
                                       v2_mul_s($vyx, $t1),
                                       $i_v->{x} + $t
                                   )
                                ),
                                vec2->new(0.7, 0.7)
                            ),
                            $t1
                        );

                $i_v = v2_add_v($i_v, $add);
            }

            my $expv = v4_exp(v4_sub_s(vec4->new($l->{x},$l->{x},$l->{x},$l->{x}),4.0));
            my $scale = v4_mul_s($expv, 5.0);
            my $shift = vec4->new(-1,1,2,0);
            my $py_shift = v4_mul_s($shift, $p->{y});
            my $num = v4_add_v($scale, $py_shift);

            $o = v4_tanh(v4_div_v($num, $o));

            #############################

            print $f chr(int($o->{x}*255)),
                       chr(int($o->{y}*255)),
                       chr(int($o->{z}*255));
        }
    }

    close $f;
    print "Generated $path (", $i+1, "/240)\n";
}

