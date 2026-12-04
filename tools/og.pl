#!/usr/bin/env perl
# Renders social preview cards and app icons with headless Chromium.
#
#   perl tools/og.pl            (or: nix run .#og)
#
# Writes, into src/assets/ (commit them; the normal build only copies them):
#   og/default.png          1200x630 card for every page without its own
#   og/<post-slug>.png      1200x630 card per blog post
#   icons/icon-{180,192,512}.png   apple-touch-icon and web manifest icons
#
# Run it after adding a post or changing a title. Set CHROMIUM to the browser
# binary if `chromium` is not on PATH. tools/build.pl falls back to
# og/default.png for posts without a card, so forgetting is not fatal.
use strict; use warnings; use utf8;
use File::Basename qw(dirname);
use File::Path qw(make_path);
use File::Temp qw(tempdir);
use Cwd qw(abs_path);

my $ROOT   = dirname(dirname(abs_path($0)));
my $ASSETS = "$ROOT/src/assets";
my $CHROME = $ENV{CHROMIUM} || 'chromium';
delete $ENV{LD_LIBRARY_PATH};   # foreign libs here break Nix-built Chromium
my $TMP = tempdir(CLEANUP => 1);
binmode STDOUT, ':utf8';

my %TILE = (clay => '#d97757', oat => '#e3dacc', sky => '#6a9bcc', olive => '#788c5d', heather => '#cbcadb',
            cactus => '#bcd1ca', kraft => '#d4a27f', manilla => '#ebdbbc', fig => '#c46686');
my @MONTH = qw(January February March April May June July August September October November December);

sub slurp { my $p = shift; local $/; open my $f, '<:utf8', $p or die "$p: $!\n"; <$f> }
sub esc { my $s = shift // ''; $s =~ s/&(?!\w+;|#)/&amp;/g; $s =~ s/</&lt;/g; $s }
# Never break a title inside a hyphenated word such as "us-freedom-1".
sub title { my $t = esc(shift); $t =~ s{(\S*-\S*)}{<span class="nw">$1</span>}g; $t }

my $css = <<"CSS";
\@font-face { font-family: Serif; src: url("file://$ASSETS/fonts/source-serif-4-latin.woff2"); font-weight: 200 900; }
\@font-face { font-family: Sans; src: url("file://$ASSETS/fonts/hanken-grotesk-latin.woff2"); font-weight: 100 900; }
\@font-face { font-family: Mono; src: url("file://$ASSETS/fonts/jetbrains-mono-latin.woff2"); font-weight: 100 900; }
* { box-sizing: border-box; margin: 0; }
html, body { width: 1200px; height: 630px; overflow: hidden; }
body { background: #faf9f5; color: #141413; font-family: Sans; display: grid; grid-template-columns: 1fr auto; gap: 56px; padding: 64px; }
.text { display: flex; flex-direction: column; justify-content: space-between; min-width: 0; }
.mark { display: flex; align-items: center; gap: 14px; font: 600 26px/1 Sans; letter-spacing: 0.16em; }
.mark img { width: 40px; height: 40px; }
.mark .slash { font-weight: 400; letter-spacing: 0; }
h1 { font: 400 58px/1.08 Serif; letter-spacing: -0.02em; text-wrap: balance; }
h1.long { font-size: 50px; }
.nw { white-space: nowrap; }
.meta { font: 400 22px/1 Mono; color: #5e5d59; display: flex; gap: 18px; }
.meta b { font-weight: 400; color: #9c4526; }
.tile { align-self: center; width: 512px; height: 384px; border-radius: 24px; overflow: hidden; display: grid; place-items: center; }
.tile img { width: 100%; height: 100%; object-fit: cover; }
.tile.wide img { object-fit: contain; }
body.solo { grid-template-columns: 1fr; }
body.solo h1 { font-size: 80px; max-width: 16ch; }
body.solo .rule { position: absolute; right: 64px; top: 64px; width: 120px; height: 120px; border-radius: 24px; background: #d97757; display: grid; place-items: center; }
body.solo .rule img { width: 76px; height: 76px; }
CSS

sub shoot {
  my ($html, $out, $w, $h) = @_;
  my $file = "$TMP/card.html";
  open my $o, '>:utf8', $file or die $!; print $o $html; close $o;
  make_path(dirname($out));
  unlink $out;
  open my $err, '>&', \*STDERR; open STDERR, '>', '/dev/null';   # Chromium is chatty
  my $rc = system($CHROME, '--headless=new', '--disable-gpu', '--no-sandbox', '--hide-scrollbars', '--force-device-scale-factor=1',
         "--window-size=$w,$h", '--virtual-time-budget=2000', "--screenshot=$out", "file://$file");
  open STDERR, '>&', $err;
  $rc == 0 && -s $out or die "Chromium failed for $out. Is it installed? Set CHROMIUM=/path/to/chromium.\n";
  print "wrote ", substr($out, length($ROOT) + 1), "\n";
}

sub card {
  my (%c) = @_;
  my $mark = qq{<div class="mark"><img src="file://$ASSETS/ant.svg" alt=""><span>ANTSLOPP<span class="slash">\\</span>C</span></div>};
  my $h1cls = length($c{title}) > 60 ? ' class="long"' : '';
  my $meta = $c{meta} // '<span>antsloppic.com</span>';
  my $body;
  if ($c{img}) {
    my $bg = $TILE{$c{colour} // 'clay'} or die "Unknown tile colour '$c{colour}'\n";
    my $wide = $c{wide} ? ' wide' : '';
    $body = qq{<body><div class="text">$mark<h1$h1cls>} . title($c{title}) . qq{</h1><p class="meta">$meta</p></div>}
          . qq{<div class="tile$wide" style="background:$bg"><img src="file://$ASSETS/$c{img}" alt=""></div></body>};
  } else {
    $body = qq{<body class="solo"><div class="rule"><img src="file://$ASSETS/ant.svg" alt=""></div><div class="text">$mark<h1>}
          . title($c{title}) . qq{</h1><p class="meta">$meta</p></div></body>};
  }
  return qq{<!doctype html><html><head><meta charset="utf-8"><style>$css</style></head>$body</html>};
}

# Default card for pages
shoot(card(title => 'Cloud infrastructure that puts sovereignty at every frontier',
           img => 'ill/hero-ant-cloud.svg', colour => 'clay', wide => 1,
           meta => '<span>Sovereign cloud for everything</span>'),
      "$ASSETS/og/default.png", 1200, 630);

# One card per post
for my $file (sort glob "$ROOT/src/posts/*.html") {
  my ($slug) = $file =~ m#/([a-z0-9-]+)\.html$#;
  my $s = slurp($file); my %m;
  while ($s =~ /^<!--(\w+): (.*?)-->$/mg) { $m{$1} = $2 }
  my ($y, $mo, $d) = split /-/, $m{DATE};
  my $meta = qq{<b>} . esc($m{CAT}) . qq{</b><span>$MONTH[$mo-1] } . ($d + 0) . qq{, $y</span>};
  my ($src, $colour) = split /\|/, ($m{TILE} // '');
  $src =~ s#^assets/## if $src;
  shoot(card(title => $m{TITLE}, meta => $meta, img => $src, colour => $colour), "$ASSETS/og/$slug.png", 1200, 630);
}

# Icons: the ant on ivory, for platforms that want a raster icon
for my $size (180, 192, 512) {
  my $pad = int($size * 0.16);
  my $html = qq{<!doctype html><html><head><style>html,body{margin:0;width:${size}px;height:${size}px;background:#faf9f5;overflow:hidden}}
           . qq{img{display:block;width:100%;height:100%;padding:${pad}px;box-sizing:border-box}</style></head>}
           . qq{<body><img src="file://$ASSETS/ant.svg" alt=""></body></html>};
  shoot($html, "$ASSETS/icons/icon-$size.png", $size, $size);
}
