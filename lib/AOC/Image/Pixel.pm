package AOC::Image::Pixel

sub new {
	my $class = shift;
	my ($r, $g, $b) = @_;

	my $pixel = '';
	vec($pixel, 0, 16) = $r & 65535;
	vec($pixel, 16, 16) = $g & 65535;
	vec($pixel, 32, 16) = $b & 65535;

	my $self = bless $pixel, $class;

	return $self;
};

sub copy {
	my ($self) = @_;
}

1;
