use strict;

use Area::PathParser;
use Math::Trig qw(:pi);
use JSON::PP;

sub create_svg_path {
    my ($path, $view_box) = @_;
    $view_box = "0 0 100 100" if !defined $view_box;
    my $res = <<~EOS;
    <svg xmlns="http://www.w3.org/2000/svg"
      viewBox="$view_box">
      <path
        fill-rule="evenodd"
        d="M 0 50
          A 50 50 0 0 0 100 50
          A 50 50 0 0 0 0 50
          Z
          $path"/>
    </svg>
    EOS
    $res; 
}

sub load_strs_from_file {
    my $file_path = shift;
    open (FH, '<', $file_path) or die "can not open $file_path";

    my @lines;
    while (<FH>) {
        chomp;
        push @lines, $_;
    }
    close FH;
    \@lines;
}


sub save_as_file {
    my ($data, $file_path) = @_;
    open (FH, '>', $file_path) or die "can not open $file_path";
    print FH $data;
    close FH;
}

sub load_path {
    my $lines = shift;    

    my $path_str = join ' ', @$lines;

    my $lexer = Area::PathParser->lexer($path_str);
    my $parser = Area::PathParser->new;
    $parser->YYParse(yylex => $lexer);
}

sub load_cmd_tmplate {
    my $file_path = $_[0];
    open (FH, '<', $file_path) or die "can not open $file_path";
    my @lines;
    while (<FH>) {
        push @lines, $_;
    }
    \@lines;
}


sub load_icon_info {
    my $file_path = shift;
    open (FH, '<', $file_path) or die "can not open $file_path";

    my $lines;
    while (<FH>) {
        $lines .= $_;
    }
    decode_json $lines;
}

sub generate_icon_commands {
    my ($template_lines, $icon_info, $scale) = @_;

    $scale = 1 if !defined $scale;

    my $w = ($icon_info->{lineWidth} * $scale) / 2;
    my $v = $icon_info->{verticalLength} * $scale;
    my $h = $icon_info->{horizontalLength} * $scale;
    my $r = $icon_info->{cornerRadius};
    my $p_w = $w;
    my $p_v = $v;
    my $p_v_m_r = $v - $r;
    my $m_w_p_r = - $w + $r;
    my $p_w_m_r = $w - $r;
    my $m_w = - $w;
    my $m_h_p_r = - $h + $r;
    my $m_h = - $h;
    my $m_v_p_r = - $v + $r;
    my $m_w_p_r = - $w + $r;
    
    my @lines;
    for (@$template_lines) {
        my $line = eval '"' . $_ . '";';
        push @lines, $line;
    }
    
    \@lines; 
}


sub create_svg {
    my $path = shift;

    my @command_lines;
    for (0 .. $path->command_count - 1) {
        push @command_lines, $path->command_str($_);
    }
    my $path_str = join " ", @command_lines;

    my $svg_path = create_svg_path $path_str;

    save_as_file $svg_path, './checked.svg';
}

sub move_to_origin {
    my $path = shift;
    my $bounds = shift;
    my $res = $path->clone;
    $res->translate(-$bounds->[0], -$bounds->[1]);
    $res;
}

sub calculate_scale_to_fit_0 {
    my ($path_width, $path_height, $diameter) = @_;

    my $diagonal = ($path_width ** 2 + $path_height ** 2) ** 0.5;
    $diameter / $diagonal;
}


sub scale {
    my ($path, $scale) = @_;

    my $res = $path->clone;
    $res->scale($scale, $scale);
    $res;
}


sub calculate_path_bounds {
    my $path = shift;
    my $path_elems = $path->polygons_and_svg_elements;
    my $poly = $path_elems->[0]->{polygon};
    my $svg_elements = $path_elems->[0]->{svg_elements};
    my $bounds = $poly->bounds;
    for (@$svg_elements) {
        my $element_bounds = $_->bounds;
        for (0 .. 1) {
            $bounds->[$_] = $element_bounds->[$_]
                if $bounds->[$_] > $element_bounds->[$_];
        }
        for (2 .. 3) {
            $bounds->[$_] = $element_bounds->[$_]
                if $bounds->[$_] < $element_bounds->[$_];
        }
    }
    $bounds; 
}

sub calculate_scale {
    my ($cmd_tmpl, $icon_info, $diameter, $tolerance) = @_;
    my %icon_info = %$icon_info;

    my $path_lines = generate_icon_commands $cmd_tmpl, \%icon_info;

    my $path = load_path $path_lines;
    my $path_bounds = calculate_path_bounds($path);


    my $scale = calculate_scale_to_fit_0(
        $path_bounds->[2] - $path_bounds->[0],
            $path_bounds->[3] - $path_bounds->[1],
            $diameter);
    my $actual_line_width = $icon_info{lineWidth} * $scale;
    if (abs($actual_line_width - $icon_info{idealLineWidth}) > $tolerance) { 
        my $original_line_width = $icon_info{idealLineWidth} / $scale;
        $icon_info{lineWidth} = $original_line_width;
        $scale = calculate_scale(
            $cmd_tmpl, \%icon_info, $diameter, $tolerance);
    }
    $scale;
}


my $cmd_tmpl = load_cmd_tmplate './check-cmd-tmp.txt';
my $icon_info = load_icon_info './icon-info.json';


my $scale = calculate_scale $cmd_tmpl, $icon_info, 100 - 10, 1e-2; 
$icon_info->{lineWidth} = $icon_info->{idealLineWidth} / $scale;

my $path_lines = generate_icon_commands $cmd_tmpl, $icon_info, $scale;
my $path = load_path $path_lines;

$path->rotate(pip4 * 3);

my $path_bounds = calculate_path_bounds($path);
my ($path_width, $path_height) = (
    $path_bounds->[2] - $path_bounds->[0],
    $path_bounds->[3] - $path_bounds->[1]);

$path->translate(
    - $path_bounds->[0] + 50 - ($path_width / 2),
    - $path_bounds->[1] + 50 - ($path_height / 2));

create_svg $path;

# vi: se ts=4 sw=4 et:
