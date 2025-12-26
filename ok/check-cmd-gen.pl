use strict;
use JSON::PP;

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
    my ($template_lines, $icon_info) = @_;

    my $w = $icon_info->{lineWidth} / 2;
    my $v = $icon_info->{verticalLength};
    my $h = $icon_info->{horizontalLength};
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

my $template_lines = load_cmd_tmplate './check-cmd-tmp.txt';
my $icon_info = load_icon_info './icon-info.json';

my $icon_cmds = generate_icon_commands $template_lines, $icon_info; 

print join("", @$icon_cmds);

# vi: se ts=4 sw=4 et:
